import Foundation

/// The optional same-input CommonMark comparison; timing runs need the owner's authorization.
public enum ParserComparison {
    // MARK: Canonical HTML

    /// One structural event of generated HTML.
    public enum Event: Equatable, Sendable {
        case start(String, [(String, String?)])
        case end(String)
        case text(String)
        case comment(String)

        /// Exact comparison: Swift `String` equality treats canonically
        /// equivalent spellings (NFC and NFD) as equal, which would hide
        /// normalisation differences between parsers.
        public static func == (lhs: Event, rhs: Event) -> Bool {
            func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }
            func same(_ a: String?, _ b: String?) -> Bool {
                switch (a, b) {
                case let (a?, b?): same(a, b)
                case (nil, nil): true
                default: false
                }
            }
            switch (lhs, rhs) {
            case let (.start(a, x), .start(b, y)):
                return same(a, b) && x.count == y.count && zip(x, y).allSatisfy { same($0.0, $1.0) && same($0.1, $1.1) }
            case let (.end(a), .end(b)), let (.text(a), .text(b)), let (.comment(a), .comment(b)):
                return same(a, b)
            default:
                return false
            }
        }

        /// The event as recorded in receipts: `["start", "a", [["href", "x"]]]`.
        var json: JSON {
            switch self {
            case let .start(tag, attributes):
                ["start", .string(tag), .array(attributes.map { [.string($0.0), $0.1.map(JSON.string) ?? .null] })]
            case let .end(tag): ["end", .string(tag)]
            case let .text(text): ["text", .string(text)]
            case let .comment(text): ["comment", .string(text)]
            }
        }
    }

    static let voidElements: Set = ["br", "hr", "img", "input", "meta", "link", "area", "base", "col", "embed", "param", "source", "track", "wbr"]
    static let structural: Set = ["root", "ul", "ol", "blockquote", "table", "thead", "tbody", "tr"]
    static let rawText: Set = ["script", "style"]

    /// Structural events of generated HTML, ignoring structural formatting and
    /// void-element spelling while preserving inline and preformatted text.
    public static func canonicalHTML(_ input: [UInt8]) throws -> [Event] {
        guard let html = String(validating: input, as: UTF8.self) else { throw ToolError("generated HTML is not valid UTF-8") }
        var events: [Event] = []
        var stack = ["root"]

        func data(_ text: String) {
            guard !text.isEmpty else { return }
            if text.allSatisfy(\.isWhitespace), structural.contains(stack.last!) { return }
            if case .text(let previous)? = events.last { events[events.count - 1] = .text(previous + text) } else { events.append(.text(text)) }
        }
        func start(_ tag: String, _ attributes: [(String, String?)]) {
            // Some renderers put a formatting newline between tight-item text
            // and a nested block list. Preserve spaces before inline tags.
            if stack.last == "li", tag == "ul" || tag == "ol", case .text(let previous)? = events.last, previous.allSatisfy(\.isWhitespace) {
                events.removeLast()
            }
            events.append(.start(tag, attributes.sorted { ($0.0, $0.1 ?? "") < ($1.0, $1.1 ?? "") }))
            if !voidElements.contains(tag) { stack.append(tag) }
        }
        func end(_ tag: String) throws {
            if voidElements.contains(tag) { return }
            guard stack.last == tag else { throw ToolError("unexpected generated HTML close tag: " + tag) }
            stack.removeLast()
            events.append(.end(tag))
        }

        let scalars = Array(html.unicodeScalars)
        var index = 0, text = String.UnicodeScalarView()
        func flush() { data(unescape(String(text))); text = String.UnicodeScalarView() }
        func isLetter(_ scalar: Unicode.Scalar) -> Bool { ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) }
        func starts(_ needle: String, at position: Int) -> Bool {
            let target = Array(needle.unicodeScalars)
            return position + target.count <= scalars.count && Array(scalars[position..<position + target.count]) == target
        }
        func find(_ needle: String, from start: Int) -> Int? {
            let target = Array(needle.unicodeScalars)
            var position = start
            while position + target.count <= scalars.count {
                if Array(scalars[position..<position + target.count]) == target { return position }
                position += 1
            }
            return nil
        }
        while index < scalars.count {
            let scalar = scalars[index]
            guard scalar == "<", index + 1 < scalars.count else { text.append(scalar); index += 1; continue }
            let next = scalars[index + 1]
            if next == "!", starts("<!--", at: index) {
                guard let close = find("-->", from: index + 4) else { text.append(contentsOf: scalars[index...]); break }
                flush()
                events.append(.comment(String(String.UnicodeScalarView(scalars[(index + 4)..<close]))))
                index = close + 3
            } else if next == "!", starts("<![", at: index) {
                // A marked section ends at `]]>` and carries no content.
                guard let close = find("]]>", from: index + 3) else { text.append(contentsOf: scalars[index...]); break }
                flush()
                index = close + 3
            } else if next == "!" || next == "?" {
                guard let close = find(">", from: index) else { text.append(contentsOf: scalars[index...]); break }
                flush()
                // Doctypes and processing instructions carry no content; any
                // other `<!...>` is a bogus comment.
                let body = String(String.UnicodeScalarView(scalars[(index + 2)..<close]))
                if next == "!", !body.lowercased().hasPrefix("doctype") {
                    events.append(.comment(body))
                }
                index = close + 1
            } else if next == "/", index + 2 < scalars.count, isLetter(scalars[index + 2]) {
                guard let close = find(">", from: index) else { text.append(contentsOf: scalars[index...]); break }
                flush()
                let name = String(String.UnicodeScalarView(scalars[(index + 2)..<close])).prefix { !$0.isWhitespace }.lowercased()
                try end(name)
                index = close + 1
            } else if isLetter(next), let (tag, attributes, selfClosing, after) = startTag(scalars, from: index) {
                flush()
                start(tag, attributes)
                if selfClosing { try end(tag) }
                index = after
                if rawText.contains(tag), !selfClosing {
                    let close = find("</", from: index).flatMap { _ in
                        (index..<scalars.count).first { position in
                            String(String.UnicodeScalarView(scalars[position..<min(scalars.count, position + tag.count + 2)])).lowercased() == "</" + tag
                        }
                    } ?? scalars.count
                    data(String(String.UnicodeScalarView(scalars[index..<close])))
                    index = close
                }
            } else {
                text.append(scalar)
                index += 1
            }
        }
        flush()
        guard stack == ["root"] else { throw ToolError("unclosed generated HTML") }
        return events
    }

    /// A start tag at `start`: name, attributes, self-closing flag and the index after `>`.
    static func startTag(_ scalars: [Unicode.Scalar], from start: Int) -> (String, [(String, String?)], Bool, Int)? {
        var index = start + 1
        func isSpace(_ scalar: Unicode.Scalar) -> Bool { [" ", "\t", "\n", "\r", "\u{C}"].contains(scalar) }
        func take(while include: (Unicode.Scalar) -> Bool) -> String {
            var result = String.UnicodeScalarView()
            while index < scalars.count, include(scalars[index]) { result.append(scalars[index]); index += 1 }
            return String(result)
        }
        let tag = take { !isSpace($0) && $0 != "/" && $0 != ">" }.lowercased()
        var attributes: [(String, String?)] = []
        while index < scalars.count {
            _ = take(while: isSpace)
            guard index < scalars.count else { return nil }
            if scalars[index] == ">" { return (tag, attributes, false, index + 1) }
            if scalars[index] == "/", index + 1 < scalars.count, scalars[index + 1] == ">" { return (tag, attributes, true, index + 2) }
            if scalars[index] == "/" { index += 1; continue }
            let name = take { !isSpace($0) && $0 != "/" && $0 != ">" && $0 != "=" }.lowercased()
            _ = take(while: isSpace)
            var value: String?
            if index < scalars.count, scalars[index] == "=" {
                index += 1
                _ = take(while: isSpace)
                if index < scalars.count, scalars[index] == "\"" || scalars[index] == "'" {
                    let quote = scalars[index]
                    index += 1
                    let raw = take { $0 != quote }
                    guard index < scalars.count else { return nil }
                    index += 1
                    value = unescape(raw)
                } else {
                    value = unescape(take { !isSpace($0) && $0 != ">" })
                }
            }
            if name.isEmpty { index += 1; continue }
            attributes.append((name, value))
        }
        return nil
    }

    static let namedReferences: [String: String] = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}"]

    /// Decodes numeric and basic named character references. Renderers emit
    /// only these; other references are kept verbatim on every side.
    static func unescape(_ text: String) -> String {
        guard text.contains("&") else { return text }
        let pattern = /&(#[0-9]{1,8}|#[xX][0-9a-fA-F]{1,7}|[A-Za-z]+);/
        return text.replacing(pattern) { match -> String in
            let body = String(match.output.1)
            if body.hasPrefix("#x") || body.hasPrefix("#X") {
                return UInt32(body.dropFirst(2), radix: 16).flatMap(Unicode.Scalar.init).map { String($0) } ?? "\u{FFFD}"
            }
            if body.hasPrefix("#") {
                return UInt32(body.dropFirst()).flatMap(Unicode.Scalar.init).map { String($0) } ?? "\u{FFFD}"
            }
            return namedReferences[body] ?? String(match.output.0)
        }
    }

    /// The SHA-256 of the canonical events, as recorded in receipts.
    public static func canonicalDigest(_ events: [Event]) -> String {
        SHA256.hex(Array(JSON.array(events.map(\.json)).compact().utf8))
    }

    // MARK: Adapter metrics

    /// Validated `{"elapsed_ns", "iterations", "observed"}` adapter output.
    public static func metric(_ raw: String, expectedIterations: Int) throws -> JSON {
        let result = try JSON.parse(raw)
        guard let members = result.object, Set(members.keys) == ["elapsed_ns", "iterations", "observed"] else {
            throw ToolError("invalid adapter metrics")
        }
        guard members.members.allSatisfy({ $0.value.isInteger && ($0.value.int ?? 0) > 0 }) else {
            throw ToolError("adapter metrics must be positive integers")
        }
        guard members["iterations"]?.int == expectedIterations else { throw ToolError("adapter iteration mismatch") }
        return result
    }

    // MARK: Running

    public static func run(swiftProbe: String, md4cProbe: String, pulldownProbe: String, externalReceipt: String,
                           output requested: String, runAll: Bool) throws {
        let output = try BenchmarkRunners.makeOutput(requested)
        let environment = ChildProcess.cleanEnvironment()
        let swift = Paths.resolved(swiftProbe)
        let programs: [(String, String)] = [("gmsetzer", swift), ("cmark", swift), ("md4c", Paths.resolved(md4cProbe)),
                                            ("pulldown", Paths.resolved(pulldownProbe))]
        let root = try Repository.root()
        let comparison = "Tools/ParserComparison"
        let sources = ["Package.swift"] + Files.sources(root, below: "Sources")
            + ["Tools/Package.swift", "Tools/Package.resolved", "Tools/Sources/BenchmarkCorpus/Corpus.swift",
               "Tools/Sources/ParserComparisonProbe/main.swift"]
            + (try Files.list(Paths.join(root, comparison))).filter { $0.hasSuffix(".c") }.map { "\(comparison)/\($0)" }
            + ["\(comparison)/pulldown/Cargo.toml", "\(comparison)/pulldown/Cargo.lock", "\(comparison)/pulldown/src/main.rs",
               "Tools/SetzerTools/Sources/SetzerToolsCore/ParserComparison.swift"]
        var receipt: JSON = [
            "schema": 1, "profile": "CommonMark (no optional extensions)",
            "scope": "AST construction/destruction versus consumed callback/offset events; HTML includes fresh output allocation. Not equivalent-work parser or C-parity evidence.",
            "started_utc": .string(Host.utcNow()), "load_before": Host.loadAverage(),
            "external_build": try Files.json(externalReceipt),
            "source_sha256": try Files.digests(root, sources),
            "binary_sha256": .object(JSONObject(try programs.map { ($0.0, JSON.string(try Files.digest($0.1))) })),
            "html_verification": [], "calibration": [], "cases": [],
        ]
        func save() throws { try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json")) }
        func execute(_ command: [String]) throws -> [UInt8] {
            let result = try ChildProcess.capture(command, environment: environment, timeout: 30)
            guard result.stderr.isEmpty else { throw ToolError("unexpected adapter stderr: " + String(decoding: result.stderr, as: UTF8.self)) }
            return result.stdout
        }
        func append(_ key: String, _ value: JSON) { receipt[key] = .array((receipt[key]?.array ?? []) + [value]) }

        try save()
        let corpus = Paths.join(output, "corpus")
        _ = try execute([swift, "corpus", corpus])
        let inputs = try Files.list(corpus).filter { $0.hasSuffix(".md") }.map { Paths.join(corpus, $0) }
            .sorted { (try? Files.bytes($0).count) ?? 0 < (try? Files.bytes($1).count) ?? 0 }
        guard inputs.count == 3 else { throw ToolError("expected three original mixed-v1 corpora") }
        for source in inputs {
            let name = Paths.name(source), stem = String(name.dropLast(3)), bytes = try Files.bytes(source)
            var expected: [Event]?
            for (parser, executable) in programs {
                let html = try execute([executable, parser, "emit", source, "commonmark", "1"])
                try Data(html).write(to: URL(fileURLWithPath: Paths.join(output, "\(stem)-\(parser).html")))
                let normalized = try canonicalHTML(html)
                if expected == nil { expected = normalized }
                guard normalized == expected else { throw ToolError("HTML structure/text mismatch: \(name)/\(parser)") }
                append("html_verification", ["parser": .string(parser), "input": .string(name), "input_bytes": JSON(bytes.count),
                                             "input_sha256": .string(SHA256.hex(bytes)), "html_bytes": JSON(html.count),
                                             "html_sha256": .string(SHA256.hex(html)), "canonical_sha256": .string(canonicalDigest(normalized))])
            }
        }
        try save()
        if runAll {
            for source in inputs {
                let name = Paths.name(source), size = try Files.bytes(source).count
                for mode in ["parse", "html"] {
                    var rows: [JSON] = []
                    for (parser, executable) in programs {
                        let base = [executable, parser, mode, source, "commonmark"]
                        let trial = try metric(String(decoding: try execute(base + ["1"]), as: UTF8.self), expectedIterations: 1)
                        let iterations = min(100_000, max(1, Int((200_000_000 / Double(trial["elapsed_ns"]!.int!)).rounded(.up))))
                        append("calibration", ["parser": .string(parser), "input": .string(name), "mode": .string(mode),
                                               "trial": trial, "iterations": JSON(iterations)])
                        rows.append(["parser": .string(parser), "input": .string(name), "bytes": JSON(size), "mode": .string(mode),
                                     "command": .array((base + [String(iterations)]).map(JSON.string)), "samples": []])
                    }
                    let first = receipt["cases"]!.array!.count
                    receipt["cases"] = .array(receipt["cases"]!.array! + rows)
                    for turn in 0..<8 {
                        for position in 0..<4 {
                            let index = first + (position + turn) % 4
                            var row = receipt["cases"]![index]
                            let command = row["command"]!.array!.map { $0.string! }
                            let sample = try metric(String(decoding: try execute(command), as: UTF8.self), expectedIterations: Int(command.last!)!)
                            row["samples"] = .array(row["samples"]!.array! + [sample])
                            receipt["cases"]![index] = row
                            try save()
                        }
                    }
                    for index in first..<first + 4 {
                        var row = receipt["cases"]![index]
                        let values = row["samples"]!.array!.map { Double($0["elapsed_ns"]!.int!) / Double($0["iterations"]!.int!) / 1_000_000 }.sorted()
                        let median = (values[3] + values[4]) / 2
                        row["milliseconds_p50"] = JSON(median)
                        receipt["cases"]![index] = row
                        print(name, mode, row["parser"]!.string!, String(format: "%.3f", median))
                    }
                }
            }
        }
        for (parser, path) in programs where try Files.digest(path) != receipt["binary_sha256"]?[parser]?.string {
            throw ToolError("binary changed during comparison: " + parser)
        }
        try Files.verifyDigests(root, receipt["source_sha256"], message: "source changed during comparison")
        receipt["status"] = "passed"
        receipt["load_after"] = Host.loadAverage()
        receipt["finished_utc"] = .string(Host.utcNow())
        try save()
    }
}
