import Foundation

/// Checks the frozen 1.0 source API against Swift symbol graphs.
///
/// This catches removed declarations, changed signatures and lost
/// conformances. Defaults, raw identifier values and behavioural compatibility
/// still need review. The release baseline is not an assertion that 1.0 has
/// been published.
public enum PublicAPI {
    public static let modules = ["GMSetzer", "SetzerSyntax", "SetzerParser", "SetzerExtensions", "SetzerHTML", "SetzerAnalysis", "SetzerMarkdown", "SetzerExtensionsHTML"]
    public static let baselinePath = "Docs/API/1.0.0.json"

    public struct Entry: Equatable, Sendable {
        public var path: [String]
        public var kind: String
        public var declaration: String
        public var conformances: [String]
        /// The complete source header, recorded for declarations with `->`.
        public var sourceDeclaration: String?

        public init(path: [String], kind: String, declaration: String, conformances: [String] = [],
                    sourceDeclaration: String? = nil) {
            (self.path, self.kind, self.declaration, self.conformances, self.sourceDeclaration)
                = (path, kind, declaration, conformances, sourceDeclaration)
        }

        init(_ json: JSON) throws {
            guard let path = json["path"]?.array?.compactMap(\.string), let kind = json["kind"]?.string,
                  let declaration = json["declaration"]?.string
            else { throw ToolError("invalid API baseline entry") }
            self.init(path: path, kind: kind, declaration: declaration,
                      conformances: json["conformances"]?.array?.compactMap(\.string) ?? [],
                      sourceDeclaration: json["source_declaration"]?.string)
        }

        var json: JSON {
            var object: JSON = ["path": .array(path.map(JSON.string)), "kind": .string(kind),
                                "declaration": .string(declaration), "conformances": .array(conformances.map(JSON.string))]
            if let sourceDeclaration { object["source_declaration"] = .string(sourceDeclaration) }
            return object
        }

        var label: String { path.joined(separator: ".") }
    }

    /// Symbols per module, each in recorded order.
    public struct Symbols: Equatable, Sendable {
        public private(set) var keys: [String] = []
        public private(set) var entries: [String: Entry] = [:]

        public init(_ pairs: [(String, Entry)] = []) { for (key, entry) in pairs { self[key] = entry } }

        public subscript(key: String) -> Entry? {
            get { entries[key] }
            set {
                if let newValue {
                    if entries.updateValue(newValue, forKey: key) == nil { keys.append(key) }
                } else if entries.removeValue(forKey: key) != nil {
                    keys.removeAll { $0 == key }
                }
            }
        }

        public var count: Int { keys.count }
        var members: [(key: String, entry: Entry)] { keys.map { ($0, entries[$0]!) } }
        func filter(_ include: (Entry) -> Bool) -> Symbols { Symbols(members.filter { include($0.entry) }) }
    }

    public typealias API = [(module: String, symbols: Symbols)]

    // MARK: Source headers

    /// Reads a declaration header, excluding its body and any following member.
    public static func declarationSource(_ lines: [String], _ start: Int) -> String {
        var header = String.UnicodeScalarView()
        var parentheses = 0, brackets = 0
        var quoted = false, escaped = false
        for line in lines.dropFirst(start).prefix(100) {
            for character in line.unicodeScalars {
                if quoted {
                    header.append(character)
                    if escaped {
                        escaped = false
                    } else if character == "\\" {
                        escaped = true
                    } else if character == "\"" {
                        quoted = false
                    }
                    continue
                }
                switch character {
                case "\"": quoted = true
                case "{" where parentheses == 0 && brackets == 0: return Text.collapseWhitespace(String(header))
                case "(": parentheses += 1
                case ")": parentheses -= 1
                case "[": brackets += 1
                case "]": brackets -= 1
                default: break
                }
                header.append(character)
            }
            if parentheses == 0 && brackets == 0 { return Text.collapseWhitespace(String(header)) }
            header.append("\n")
        }
        return ""
    }

    /// Quoted literals, annotations, punctuation and all type names.
    static func declarationTokens(_ text: String) -> [String] {
        let token = Text.regex(#""(?:\\.|[^"\\])*"|`[^`]+`|[A-Za-z_][A-Za-z_0-9]*|\S"#)
        var tokens = text.matches(of: token).map { String(text[$0.range]) }
        if tokens.first == "public" { tokens.removeFirst() }
        return tokens
    }

    public static func sameDeclaration(_ old: Entry, _ new: Entry) -> Bool {
        if old.declaration == new.declaration { return true }
        // Swift 6.2 symbol graphs omit @Sendable on some closure types. Accept
        // only that display omission, backed by the *complete* actual source header.
        let expected = old.declaration
        guard expected.contains("@Sendable"), let source = new.sourceDeclaration else { return false }
        let withoutSendable = Text.collapseWhitespace(expected.replacing(Text.regex(#"@Sendable\s*"#), with: ""))
        return withoutSendable == new.declaration && declarationTokens(expected) == declarationTokens(source)
    }

    // MARK: Reading graphs

    /// The public declarations of the six library modules in `graphDirectory`.
    public static func publicAPI(graphDirectory: String, root: String) throws -> API {
        var result = Dictionary(uniqueKeysWithValues: modules.map { ($0, Symbols()) })
        var seen: Set<String> = []
        var sourceLines: [String: [String]] = [:]
        for relative in Files.find(below: graphDirectory, suffix: ".symbols.json") {
            let name = Paths.name(relative)
            let owner = String(name.split(separator: ".", omittingEmptySubsequences: false)[0]
                .split(separator: "@", omittingEmptySubsequences: false)[0])
            guard result[owner] != nil else { continue }
            let graph = try Files.json(Paths.join(graphDirectory, relative))
            if name == owner + ".symbols.json" { seen.insert(owner) }
            var conforms: [String: Set<String>] = [:]
            for relationship in graph["relationships"]?.array ?? [] where relationship["kind"]?.string == "conformsTo" {
                var target = JSONObject()
                for key in ["target", "swiftConstraints"] { if let value = relationship[key] { target[key] = value } }
                conforms[relationship["source"]?.string ?? "", default: []].insert(JSON.object(target).compact(sortedKeys: true))
            }
            let ownerSources = Paths.join(root, "Sources", owner)
            for symbol in graph["symbols"]?.array ?? [] {
                let source = Paths.fromFileURI(symbol["location"]?["uri"]?.string ?? "")
                guard ["public", "open"].contains(symbol["accessLevel"]?.string ?? ""), Paths.isWithin(source, ownerSources)
                else { continue }
                guard let key = symbol["identifier"]?["precise"]?.string,
                      let path = symbol["pathComponents"]?.array?.compactMap(\.string),
                      let kind = symbol["kind"]?["identifier"]?.string
                else { throw ToolError("invalid symbol in \(relative)") }
                let spelling = (symbol["declarationFragments"]?.array ?? []).map { $0["spelling"]?.string ?? "" }.joined()
                var entry = Entry(path: path, kind: kind, declaration: Text.collapseWhitespace(spelling),
                                  conformances: (conforms[key] ?? []).sorted(by: Paths.precedes))
                if entry.declaration.contains("->") {
                    if sourceLines[source] == nil { sourceLines[source] = Text.lines(try Files.text(source)) }
                    if let line = symbol["location"]?["position"]?["line"]?.int, line >= 0 {
                        entry.sourceDeclaration = declarationSource(sourceLines[source]!, line)
                    }
                }
                if let previous = result[owner]![key], previous != entry {
                    throw ToolError("conflicting symbol graphs for \(owner): \(Text.list(entry.path))")
                }
                result[owner]![key] = entry
            }
        }
        guard seen == Set(modules), result.values.allSatisfy({ $0.count > 0 }) else {
            throw ToolError("complete nonempty symbol graphs for all \(modules.count) library modules are required")
        }
        return modules.map { ($0, result[$0]!) }
    }

    /// Drops presentation-only extension blocks, retaining real declarations.
    ///
    /// Standalone extraction can repeat the extended type in its extension's
    /// graph as a `swift.extension` grouping node. Compile-time emission omits
    /// that node. The defining type and every member are still tracked. An
    /// extension block with recorded conformances is deliberately not discarded.
    public static func normaliseExtensionContexts(_ api: API) -> API {
        api.map { ($0.module, $0.symbols.filter { $0.kind != "swift.extension" || !$0.conformances.isEmpty }) }
    }

    static func changed(_ old: Entry, _ new: Entry) -> Bool {
        old.path != new.path || old.kind != new.kind || !sameDeclaration(old, new)
    }

    public static func incompatibilities(baseline: API, current: API) -> [String] {
        let baseline = normaliseExtensionContexts(baseline)
        let current = Dictionary(normaliseExtensionContexts(current).map { ($0.module, $0.symbols) }) { first, _ in first }
        var errors: [String] = []
        for (module, symbols) in baseline {
            for (key, old) in symbols.members {
                let label = module + "/" + old.label
                guard let new = current[module]?[key] else { errors.append("Removed: " + label); continue }
                if changed(old, new) {
                    errors.append("Changed: " + label)
                } else if !Set(old.conformances).isSubset(of: new.conformances) {
                    errors.append("Lost conformance: " + label)
                }
            }
            let enums = Set(symbols.members.filter { $0.entry.kind == "swift.enum" }.map(\.entry.path))
            for (key, new) in current[module]?.members ?? [] where symbols[key] == nil {
                if new.kind == "swift.enum.case", enums.contains(Array(new.path.dropLast())) {
                    errors.append("Added case to existing enum: " + module + "/" + new.label)
                }
            }
        }
        return errors
    }

    /// Baseline and current declarations for each changed symbol.
    public static func details(baseline: API, current: API) -> [String] {
        let current = Dictionary(current.map { ($0.module, $0.symbols) }) { first, _ in first }
        return normaliseExtensionContexts(baseline).flatMap { module, symbols in
            symbols.members.compactMap { key, old -> String? in
                guard let new = current[module]?[key], changed(old, new) else { return nil }
                return "\(module)/\(old.label)\n  baseline: \(old.declaration)\n  current:  \(new.declaration)"
            }
        }
    }

    // MARK: Baselines

    public static func readBaseline(_ path: String) throws -> API {
        let baseline = try Files.json(path)
        guard baseline["format"]?.int == 1 else { throw ToolError("unsupported API baseline format") }
        return try (baseline["modules"]?.object?.members ?? []).map { module, symbols in
            (module, Symbols(try (symbols.object?.members ?? []).map { ($0.key, try Entry($0.value)) }))
        }
    }

    public static func baselineJSON(_ api: API) -> JSON {
        let modules = JSONObject(api.map { module, symbols in
            (module, JSON.object(JSONObject(symbols.members.map { ($0.key, $0.entry.json) })))
        })
        return ["format": 1, "status": "API review snapshot; publication not implied", "modules": .object(modules)]
    }

    /// Checks the current graphs against `baseline`, or creates a new baseline
    /// file when `writeBaseline` is set; returns the report line.
    public static func check(root: String, graphDirectory: String, baseline: String, writeBaseline: Bool) throws -> String {
        let current = normaliseExtensionContexts(try publicAPI(graphDirectory: Paths.absolute(graphDirectory), root: root))
        if writeBaseline {
            try Files.createDirectory((Paths.absolute(baseline) as NSString).deletingLastPathComponent)
            try Files.create(baselineJSON(current).formatted(sortedKeys: true), at: baseline)
        } else {
            let recorded = try readBaseline(baseline)
            let errors = incompatibilities(baseline: recorded, current: current)
            if !errors.isEmpty {
                throw ToolError((errors + details(baseline: recorded, current: current)).joined(separator: "\n"))
            }
        }
        return "Public API check: \(current.reduce(0) { $0 + $1.symbols.count }) source declarations across \(modules.count) modules."
    }
}
