import SetzerSyntax

/// Mapping-key facts for a declared portable subset of YAML/TOML. Unsupported
/// flow maps, aliases, tags, array tables and quoted escapes are explicit skips;
/// the later metadata packet extends the grammar rather than guessing values.
enum LintMetadataKeys {
    struct Key: Hashable { let path: [[UInt8]] }
    struct Duplicate {
        let name: String
        let range: SourceRange
        let original: SourceRange
        let line: SourceRange
    }

    static func duplicates(_ facts: RecommendedFacts, node index: Int) throws -> [Duplicate] {
        let node = facts.document.nodes[index]
        guard case .custom(_, .block, let attributes) = node.data,
              case .string(let format) = attributes["format"], ["yaml", "toml"].contains(format),
              node.sourceSegments.count == 1, let content = node.sourceSegments.first else {
            throw LintUnsupportedSyntax(detail: "invalid front-matter payload")
        }
        let source = facts.document.source
        var seen: [Key: SourceRange] = [:], result: [Duplicate] = []
        var parents: [(indent: Int, path: [String])] = [], section: [String] = []
        var scalarIndent: Int?
        for line in facts.lines where content.lowerBound <= line.start && line.start < content.upperBound {
            var start = line.start
            while start < line.end, source[start] == 32 { start += 1 }
            if start == line.end || source[start] == 35 { continue }
            let indent = start - line.start
            if let scalarIndent {
                if indent > scalarIndent { continue }
            }
            scalarIndent = nil
            guard source[start] != 9 else { throw LintUnsupportedSyntax(detail: "tab-indented YAML key") }
            let raw = Array(source[start..<line.end])
            if format == "toml", raw.first == 91 {
                guard raw.count >= 2, raw[1] != 91, let end = raw.firstIndex(of: 93) else {
                    throw LintUnsupportedSyntax(detail: "TOML array table or malformed header")
                }
                section = try keyParts(Array(raw[1..<end]), dotted: true)
                continue
            }
            var quote: UInt8?, delimiter: Int?, offset = 0
            while offset < raw.count {
                let byte = raw[offset]
                if let active = quote {
                    if byte == 92 && active == 34 { offset += 2; continue }
                    if byte == active { quote = nil }
                } else if byte == 34 || byte == 39 { quote = byte }
                else if byte == (format == "yaml" ? 58 : 61) {
                    if format == "toml" || offset + 1 == raw.count || [UInt8(32), 9].contains(raw[offset + 1]) {
                        delimiter = offset; break
                    }
                }
                offset += 1
            }
            guard let delimiter else { throw LintUnsupportedSyntax(detail: "front-matter line outside the mapping subset") }
            let parts = try keyParts(Array(raw[..<delimiter]), dotted: format == "toml")
            var value = raw[(delimiter + 1)...].drop(while: { $0 == 32 || $0 == 9 })
            if value.first == 38 || value.first == 42 || value.first == 33 || hasFlowMap(value) {
                throw LintUnsupportedSyntax(detail: "front-matter flow map, alias, anchor or tag")
            }
            if format == "yaml", value.first == 124 || value.first == 62 { scalarIndent = indent }
            if format == "toml", value.starts(with: [34, 34, 34]) || value.starts(with: [39, 39, 39]) {
                throw LintUnsupportedSyntax(detail: "TOML multiline string")
            }
            while let last = parents.last, last.indent >= indent { parents.removeLast() }
            let path = (format == "toml" ? section : parents.last?.path ?? []) + parts
            let key = Key(path: path.map { Array($0.utf8) })
            var keyEnd = delimiter
            while keyEnd > 0, raw[keyEnd - 1] == 32 || raw[keyEnd - 1] == 9 { keyEnd -= 1 }
            let range = SourceRange(start, start + keyEnd)
            if let original = seen[key] {
                result.append(Duplicate(name: path.joined(separator: "."), range: range, original: original,
                                        line: SourceRange(line.start, line.next)))
            } else { seen[key] = range }
            value = value.drop(while: { $0 == 32 || $0 == 9 })
            if format == "yaml", value.isEmpty || value.first == 35 { parents.append((indent, path)) }
        }
        return result
    }

    private static func hasFlowMap(_ bytes: ArraySlice<UInt8>) -> Bool {
        var quote: UInt8?, escaped = false, previous: UInt8 = 32
        for byte in bytes {
            defer { previous = byte }
            if escaped { escaped = false; continue }
            if let active = quote {
                if byte == 92 && active == 34 { escaped = true }
                else if byte == active { quote = nil }
            } else if byte == 34 || byte == 39 { quote = byte }
            else if byte == 35 && (previous == 32 || previous == 9) { break }
            else if byte == 123 { return true }
        }
        return false
    }

    private static func keyParts(_ bytes: [UInt8], dotted: Bool) throws -> [String] {
        var result: [String] = [], at = 0
        while at < bytes.count {
            while at < bytes.count, bytes[at] == 32 || bytes[at] == 9 { at += 1 }
            guard at < bytes.count else { break }
            var value: [UInt8] = []
            if bytes[at] == 34 || bytes[at] == 39 {
                let quote = bytes[at]; at += 1
                var closed = false
                while at < bytes.count {
                    let byte = bytes[at]; at += 1
                    if byte == quote {
                        if quote == 39 && at < bytes.count && bytes[at] == 39 {
                            value.append(39); at += 1
                        } else { closed = true; break }
                    } else if byte == 92 && quote == 34 {
                        guard at < bytes.count, bytes[at] == 92 || bytes[at] == 34 else {
                            throw LintUnsupportedSyntax(detail: "escaped metadata key outside the portable subset")
                        }
                        value.append(bytes[at]); at += 1
                    } else { value.append(byte) }
                }
                guard closed else { throw LintUnsupportedSyntax(detail: "unclosed quoted metadata key") }
            } else {
                while at < bytes.count, bytes[at] != 32, bytes[at] != 9, !dotted || bytes[at] != 46 {
                    let byte = bytes[at]
                    guard byte != 91 && byte != 93 && byte != 123 && byte != 125 && byte != 38 && byte != 42 && byte != 33 else {
                        throw LintUnsupportedSyntax(detail: "complex metadata key")
                    }
                    value.append(byte); at += 1
                }
            }
            guard !value.isEmpty else { throw LintUnsupportedSyntax(detail: "empty metadata key") }
            result.append(String(decoding: value, as: UTF8.self))
            while at < bytes.count, bytes[at] == 32 || bytes[at] == 9 { at += 1 }
            if at < bytes.count {
                guard dotted && bytes[at] == 46 else { throw LintUnsupportedSyntax(detail: "metadata key delimiter") }
                at += 1
                guard at < bytes.count else { throw LintUnsupportedSyntax(detail: "empty dotted metadata key") }
            }
        }
        guard !result.isEmpty else { throw LintUnsupportedSyntax(detail: "empty metadata key") }
        return result
    }
}

extension RecommendedRule {
    func metadata(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        for node in facts.nodes(NodeKind("frontmatter.block")) {
            let duplicates: [LintMetadataKeys.Duplicate]
            do { duplicates = try LintMetadataKeys.duplicates(facts, node: node) }
            catch {
                // Preserve the established key-only profile and its proposals.
                // The typed reader adds nested sequences/flow mappings without
                // guessing a whole-line removal for a duplicate inside a value.
                let result = facts.metadata(isCancelled: sink.isCancelled)
                if result.issues.contains(where: { $0.code == .cancelled }) { throw LintStop.cancelled }
                guard result.isPresent, result.issues.allSatisfy({ $0.code == .duplicateKey }) else { throw error }
                for issue in result.issues {
                    guard let range = issue.range, let original = issue.original else { continue }
                    try emit(range, setting: setting, sink: &sink, arguments: ["key": .string(issue.path.joined(separator: "."))],
                             related: [.init(.source(original))])
                }
                continue
            }
            for duplicate in duplicates {
                try emit(duplicate.range, setting: setting, sink: &sink,
                    arguments: ["key": .string(duplicate.name)],
                    related: [RelatedDiagnosticLocation(.source(duplicate.original))],
                    fix: (duplicate.line, [], .reviewRequired))
            }
        }
    }
}
