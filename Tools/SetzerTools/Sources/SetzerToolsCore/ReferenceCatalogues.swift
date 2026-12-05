import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Compares the GMSetzer Lint reference ledger with the pinned upstream
/// catalogues. Each file is parsed as text only; every ledger entry, and
/// nothing else, must appear in the upstream list.
public enum ReferenceCatalogues {
    public static let receiptPath = "Docs/Validation/L11/reference-catalogues.json"
    public static let command = "swift run --package-path Tools/SetzerTools setzer-tools reference-catalogues --fetch <empty-directory>"
    static let obsidianPages = ["content", "footnote", "heading", "paste", "spacing", "yaml"]

    public struct Source: Equatable, Sendable {
        public let name: String
        public let url: String
    }

    /// The pinned files per reference key.
    public static func sources(_ references: [JSON]) throws -> [String: [Source]] {
        var byKey: [String: JSON] = [:]
        for reference in references { byKey[reference["key"]?.string ?? ""] = reference }
        func pin(_ key: String) throws -> (repository: String, revision: String) {
            guard let reference = byKey[key], let repository = reference["repository"]?.string,
                  let revision = reference["revision"]?.string
            else { throw ToolError("ledger has no pinned reference \(key)") }
            let prefix = "https://github.com/"
            return (repository.hasPrefix(prefix) ? String(repository.dropFirst(prefix.count)) : repository, revision)
        }
        func raw(_ key: String, _ path: String) throws -> String {
            let (repository, revision) = try pin(key)
            return "https://raw.githubusercontent.com/\(repository)/\(revision)/\(path)"
        }
        let mdsmith = try pin("mdsmith")
        return [
            "markdownlint": [Source(name: "markdownlint-Rules.md", url: try raw("markdownlint", "doc/Rules.md"))],
            "remark-lint": [Source(name: "remark-lint-readme.md", url: try raw("remark-lint", "readme.md"))],
            "rumdl": [Source(name: "rumdl-rules.json", url: try raw("rumdl", "rules.json"))],
            "mado": [Source(name: "mado-README.md", url: try raw("mado", "README.md"))],
            "gomarklint": [Source(name: "gomarklint-rules.md", url: try raw("gomarklint", "docs/content/docs/rules.md"))],
            "obsidian-linter": try obsidianPages.map { page in
                Source(name: "obsidian-\(page)-rules.md", url: try raw("obsidian-linter", "docs/docs/settings/\(page)-rules.md"))
            },
            "mdsmith": [Source(name: "mdsmith-rules-listing.json",
                               url: "https://api.github.com/repos/\(mdsmith.repository)/contents/internal/rules?ref=\(mdsmith.revision)")],
        ]
    }

    /// `## ` headings outside fenced code blocks.
    public static func levelTwoHeadings(_ text: String) -> [String] {
        var headings: [String] = []
        var fence: (marker: Character, length: Int)?
        for line in Text.lines(text) {
            let body = line.drop { $0.isWhitespace }
            if let marker = body.first, marker == "`" || marker == "~" {
                let length = body.prefix { $0 == marker }.count
                if length >= 3 {
                    if let open = fence {
                        if marker == open.marker && length >= open.length { fence = nil }
                    } else {
                        fence = (marker, length)
                    }
                    continue
                }
            }
            if fence == nil, line.hasPrefix("## ") {
                headings.append(String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces))
            }
        }
        return headings
    }

    /// Upstream entry names for one reference, from its downloaded files.
    public static func parse(_ key: String, _ files: [String: String]) throws -> [String] {
        func file(_ name: String) throws -> String {
            guard let text = files[name] else { throw ToolError("missing \(name)") }
            return text
        }
        func json(_ name: String) throws -> [JSON] {
            guard let list = try JSON.parse(try file(name)).array else { throw ToolError("\(name) is not a list") }
            return list
        }
        switch key {
        case "markdownlint":
            return Text.captures(Text.regex("^## `(MD\\d+)`", multiline: true), in: try file("markdownlint-Rules.md"))
        case "remark-lint":
            let readme = try file("remark-lint-readme.md")
            guard let start = readme.range(of: "<!--rules start-->"),
                  let end = readme[start.upperBound...].range(of: "<!--rules end-->")
            else { throw ToolError("remark-lint readme has no maintained-rules markers") }
            let section = String(readme[start.upperBound..<end.lowerBound])
            return Set(Text.captures(Text.regex("`(remark-lint-[a-z0-9-]+)`"), in: section)).sorted(by: Paths.precedes)
        case "mdsmith":
            return try json("mdsmith-rules-listing.json").compactMap { item in
                guard let name = item["name"]?.string else { throw ToolError("listing entry without name") }
                return item["type"]?.string == "dir" && name.hasPrefix("MDS") ? name : nil
            }
        case "rumdl":
            return try json("rumdl-rules.json").map { rule in
                guard let code = rule["code"]?.string, let name = rule["name"]?.string else {
                    throw ToolError("rule without code or name")
                }
                return "\(code) \(name)"
            }
        case "obsidian-linter":
            return try obsidianPages.flatMap { page in
                levelTwoHeadings(try file("obsidian-\(page)-rules.md")).map { "\(page): \($0)" }
            }
        case "mado":
            return Text.captures(Text.regex(#"^\| (MD\d+) \|"#, multiline: true), in: try file("mado-README.md"))
        case "gomarklint":
            // Rule tables precede the per-rule sections; later tables list slug options.
            let text = try file("gomarklint-rules.md")
            let tables = text.range(of: "\n## external-link").map { String(text[..<$0.lowerBound]) } ?? text
            return Text.captures(Text.regex("^\\| `([a-z0-9-]+)`", multiline: true), in: tables)
        default:
            throw ToolError("unknown reference \(key)")
        }
    }

    /// Results per reference, in ledger order, and the problems found.
    public static func compare(ledger: JSON, directory: String) throws -> (results: [JSON], problems: [String]) {
        let references = ledger["references"]?.array ?? []
        let pinned = try sources(references)
        var results: [JSON] = [], problems: [String] = []
        for reference in references {
            let key = reference["key"]?.string ?? ""
            var files: [String: String] = [:], hashes: [JSON] = []
            for source in pinned[key] ?? [] {
                let path = Paths.join(directory, source.name)
                let data = try Files.bytes(path)
                guard let text = String(validating: data, as: UTF8.self) else { throw ToolError("\(path) is not valid UTF-8") }
                files[source.name] = text
                hashes.append(["file": .string(source.name), "url": .string(source.url), "bytes": JSON(data.count),
                               "sha256": .string(SHA256.hex(data))])
            }
            var upstream: [String] = []
            do { upstream = try parse(key, files) } catch {
                problems.append("\(key): unreadable catalogue (\(error))")
            }
            let planned = (ledger["entries"]?.array ?? []).filter { $0["reference"]?.string == key }.compactMap { $0["entry"]?.string }
            let missing = Set(planned).subtracting(upstream).sorted(by: Paths.precedes)
            let extra = Set(upstream).subtracting(planned).sorted(by: Paths.precedes)
            let matches = missing.isEmpty && extra.isEmpty && upstream.count == Set(upstream).count
            if !matches { problems.append("\(key): ledger-only \(Text.list(missing)), upstream-only \(Text.list(extra))") }
            results.append(["reference": .string(key), "revision": reference["revision"] ?? .null,
                            "entries": JSON(upstream.count), "matches": .bool(matches), "files": .array(hashes)])
        }
        return (results, problems)
    }

    /// Downloads the pinned files into an empty directory.
    public static func fetch(ledger: JSON, directory: String) async throws {
        try Files.createDirectory(directory)
        guard try Files.list(directory).isEmpty else { throw ToolError("\(directory) must be empty for --fetch") }
        let pinned = try sources(ledger["references"]?.array ?? [])
        for key in pinned.keys.sorted() {
            for source in pinned[key]! {
                guard let url = URL(string: source.url) else { throw ToolError("invalid URL \(source.url)") }
                var request = URLRequest(url: url, timeoutInterval: 30)
                request.setValue("gmsetzer-ledger-check", forHTTPHeaderField: "User-Agent")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let status = (response as? HTTPURLResponse)?.statusCode, status == 200 else {
                    throw ToolError("\(source.url): HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                }
                try data.write(to: URL(fileURLWithPath: Paths.join(directory, source.name)))
            }
        }
    }

    public static func receipt(root: String, date: String, results: [JSON]) throws -> JSON {
        [
            "description": "Pinned upstream catalogues compared with the GMSetzer Lint reference ledger.",
            "date": .string(date),
            "command": .string(command),
            "ledger": .string(LintLedger.path),
            "ledgerSha256": .string(SHA256.hex(try Files.bytes(Paths.join(root, LintLedger.path)))),
            "result": "all seven catalogues match the ledger exactly",
            "references": .array(results),
        ]
    }
}
