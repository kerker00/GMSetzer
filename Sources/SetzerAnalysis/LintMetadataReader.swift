public import SetzerSyntax

/// Decodes the native metadata subset of a selected frontmatter block. YAML
/// shares this package's existing ranged subset parser; TOML has a separate
/// bounded reader. Neither reader loads files, follows tags or executes code.
public enum LintMetadataReader {
    public static func read(_ document: Document, limits: LintDataLimits = .init(),
                            isCancelled: @Sendable () -> Bool = { false }) -> LintMetadataReadResult {
        let matches = document.nodes.indices.filter { document.nodeKind(at: $0) == NodeKind("frontmatter.block") }
        func failed(_ code: LintDataIssueCode, _ detail: String, _ range: SourceRange? = nil) -> LintMetadataReadResult {
            .init(isPresent: !matches.isEmpty, metadata: nil, issues: [.init(code, range: range, detail: detail)])
        }
        if isCancelled() { return failed(.cancelled, "metadata") }
        guard let index = matches.first else { return .init(isPresent: false, metadata: nil, issues: []) }
        guard matches.count == 1 else { return failed(.unsupportedSyntax, "several front-matter blocks") }
        let node = document.nodes[index]
        guard case .custom(_, .block, let attributes) = node.data, node.firstChild == nil,
              case .string(let format) = attributes["format"], ["yaml", "toml"].contains(format),
              node.sourceSegments.count == 1, let content = node.sourceSegments.first else {
            return failed(.unsupportedSyntax, "front-matter payload", node.range)
        }
        guard content.count <= limits.bytes, limits.nodes > 0 else { return failed(.limitExceeded, "metadata bytes/nodes", content) }
        let bytes = Array(document.source[content.lowerBound..<content.upperBound])
        guard String(validating: bytes, as: UTF8.self) != nil,
              !bytes.contains(where: { ($0 < 32 && ![UInt8(9), 10, 13].contains($0)) || $0 == 127 }) else {
            return failed(.invalidSyntax, "invalid UTF-8 or raw control character", content)
        }
        let raw: ConfigurationJSON.Node
        do {
            if format == "yaml" {
                var parser = ConfigurationYAML(bytes: bytes, maximumDepth: limits.depth, preserveMembers: true)
                raw = try parser.parse()
            } else {
                var parser = MetadataTOML(bytes: bytes, maximumDepth: limits.depth)
                raw = try parser.parse()
            }
        } catch {
            let offset = min(max(0, error.offset), bytes.count)
            let code: LintDataIssueCode = error.code == .unsupportedConstruct ? .unsupportedSyntax
                : error.code == .limitExceeded ? .limitExceeded : .invalidSyntax
            return failed(code, error.subject, SourceRange(content.lowerBound + offset, content.lowerBound + min(offset + 1, bytes.count)))
        }
        var issues: [LintDataIssue] = [], remaining = limits.nodes
        struct Stop: Error { let code: LintDataIssueCode }
        func convert(_ raw: ConfigurationJSON.Node, path: [String], depth: Int) throws -> LintMetadataNode {
            if isCancelled() { throw Stop(code: .cancelled) }
            guard remaining > 0, depth <= limits.depth else { throw Stop(code: .limitExceeded) }
            remaining -= 1
            var range = SourceRange(content.lowerBound + raw.range.lowerBound, content.lowerBound + raw.range.upperBound)
            let first = raw.range.lowerBound < bytes.count ? bytes[raw.range.lowerBound] : nil
            let value: LintMetadataValue, style: LintMetadataStyle
            switch raw.value {
            case .null:
                value = .null; style = .plain
                if raw.range.count == 1, first == 58 || first == 45 { range = SourceRange(range.upperBound, range.upperBound) }
            case .boolean(let v): value = .boolean(v); style = .plain
            case .integer(let v): value = .integer(v); style = .plain
            case .number(let v): value = .number(v); style = .plain
            case .string(let v):
                value = .string(v)
                style = first == 34 ? .doubleQuoted : first == 39 ? .singleQuoted : first == 124 ? .literalBlock : first == 62 ? .foldedBlock : .plain
            case .array(let array):
                value = .array(try array.enumerated().map { try convert($0.element, path: path + [String($0.offset)], depth: depth + 1) })
                style = first == 91 ? .flow : .block
            case .object(let members):
                var firstKeys: [[UInt8]: SourceRange] = [:], converted: [LintMetadataMember] = []
                for member in members {
                    let keyRange = SourceRange(content.lowerBound + member.keyRange.lowerBound, content.lowerBound + member.keyRange.upperBound)
                    let key = Array(member.key.utf8)
                    if let original = firstKeys[key] {
                        guard issues.count < limits.findings else { throw Stop(code: .limitExceeded) }
                        issues.append(.init(.duplicateKey, path: path + [member.key], range: keyRange, original: original, detail: member.key))
                    } else { firstKeys[key] = keyRange }
                    converted.append(.init(name: member.key, range: keyRange, node: try convert(member.node, path: path + [member.key], depth: depth + 1)))
                }
                value = .object(converted); style = first == 123 ? .flow : .block
            }
            return .init(value, range: range, style: style)
        }
        do {
            let root: LintMetadataNode
            if case .null = raw.value, raw.range.isEmpty {
                root = .init(.object([]), range: content, style: .block)
            } else { root = try convert(raw, path: [], depth: 0) }
            guard case .object = root.value else { return failed(.unsupportedSyntax, "metadata root must be a mapping", content) }
            return .init(isPresent: true, metadata: issues.isEmpty ? .init(format: format, range: node.range, contentRange: content, root: root) : nil, issues: issues)
        } catch let stop as Stop { return failed(stop.code, "metadata work budget", content) }
        catch { return failed(.invalidSyntax, "metadata conversion", content) }
    }
}
