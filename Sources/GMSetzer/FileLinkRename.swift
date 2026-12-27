public import SetzerSyntax
public import SetzerParser
public import SetzerAnalysis
import SetzerMarkdown

public enum FileLinkRenameError: Error, Sendable {
    case collision, unsupported, limited, cancelled, incomplete, semanticChange
}
public struct FileLinkRenameDocument: Sendable {
    /// Identity before the caller's file move; edits apply before that move.
    public let key: LintDocumentKey
    public let source: [UInt8]
    public let fix: SuggestedFix
}
public enum MarkdownFileLinkRename {
    /// Prepare source-preserving Markdown destination edits for one logical file
    /// move. The caller supplies the complete admitted scope and owns filesystem
    /// identity, closed-file preconditions and application. No files are moved.
    public static func prepare(documents: [LintWorkspaceDocument], from old: LintDocumentKey, to new: LintDocumentKey,
                               parser: MarkdownParser = .init(collectSyntaxDetails: true),
                               flavor: MarkdownWriterOptions.Flavor = .commonMark,
                               control: DocumentServiceControl = .init()) throws -> [FileLinkRenameDocument] {
        guard !control.isCancelled() else { throw FileLinkRenameError.cancelled }
        guard documents.count <= 128, old.rawValue.utf8.count <= 4096, new.rawValue.utf8.count <= 4096 else { throw FileLinkRenameError.limited }
        let keys = Set(documents.map(\.key))
        guard keys.count == documents.count, old == new || !keys.contains(new) else { throw FileLinkRenameError.collision }
        let parser = try parser.validated()
        var sourceBytes = 0, nodes = 0, work = 0, entries = 0, outputBytes = 0
        func poll(_ cost: Int = 1) throws {
            guard !control.isCancelled() else { throw FileLinkRenameError.cancelled }
            guard cost <= control.maximumWork - work else { throw FileLinkRenameError.limited }
            work += cost
        }
        for item in documents {
            try poll()
            guard item.document.source.count <= 4 << 20,
                  item.document.source.count <= min(8 << 20, control.maximumSourceBytes) - sourceBytes,
                  item.document.nodes.count <= 65_536,
                  item.document.nodes.count <= min(262_144, control.maximumVisitedNodes) - nodes,
                  item.document.diagnostics.isEmpty, item.document.tokens != nil else { throw FileLinkRenameError.limited }
            sourceBytes += item.document.source.count; nodes += item.document.nodes.count
        }
        if old == new { return [] }
        var results: [FileLinkRenameDocument] = []
        for item in documents {
            try poll()
            let document = item.document, bytes = document.source
            var tokens: [Int: [SyntaxToken]] = [:]
            for token in document.tokens ?? [] { try poll(); tokens[token.owner, default: []].append(token) }
            var edits: [SuggestedEdit] = [], replacements: [[UInt8]: String] = [:]
            let relocated = item.key == old ? new : item.key
            var candidateSize = bytes.count
            for (index, node) in document.nodes.enumerated() {
                try poll()
                let destination: String, role: String
                switch node.data {
                case .link(let value, _), .image(let value, _): destination = value; role = "core.link.destination"
                case .referenceDefinition(let value): destination = InlineDecoding.decode(Array(value.rawDestination.utf8)); role = "core.reference.destination"
                default: continue
                }
                let replacement = try mapped(destination, source: item.key, relocated: relocated, old: old, new: new)
                guard !replacement.utf8.elementsEqual(destination.utf8) else { continue }
                replacements[Array(destination.utf8)] = replacement
                let components = (tokens[index] ?? []).filter { $0.role == role }
                if components.isEmpty, node.kind == .link || node.kind == .image { continue } // resolved reference use
                guard components.count == 1 else { throw FileLinkRenameError.unsupported }
                let range = components[0].range
                let spelling = replacement.utf8.flatMap { InlineDecoding.punctuation($0) ? [UInt8(92), $0] : [$0] }
                try poll(spelling.count)
                candidateSize += spelling.count - range.count
                guard entries < min(4096, control.maximumEntries), candidateSize <= 4 << 20 else { throw FileLinkRenameError.limited }
                entries += 1
                edits.append(.init(range: range, expected: Array(bytes[range.lowerBound..<range.upperBound]), replacement: spelling))
            }
            guard !edits.isEmpty else {
                // A changed semantic destination with no editable component is
                // not accepted silently (for example unsupported autolink facts).
                guard replacements.isEmpty else { throw FileLinkRenameError.unsupported }
                continue
            }
            guard candidateSize <= min(8 << 20, control.maximumOutputBytes) - outputBytes else { throw FileLinkRenameError.limited }
            outputBytes += candidateSize
            let fix = try SuggestedFix(message: .init("file.rename.links", defaultText: "Maintain Markdown links after file rename"), edits: edits)
            let candidate = try fix.applying(to: bytes), next = parser.parse(bytes: candidate)
            try poll()
            guard next.diagnostics.isEmpty, next.nodes.count <= 65_536 else { throw FileLinkRenameError.incomplete }
            let mapping = replacements
            let expected = DocumentTransformer().mapDestinations(DocumentServices(document), cancellation: control.isCancelled) {
                mapping[Array($0.destination.utf8)].map(DocumentDestinationDecision.replace) ?? .keep
            }
            guard expected.status == .complete, let transformed = expected.value else { throw FileLinkRenameError.unsupported }
            let writer = MarkdownWriter(options: renameWriterOptions(parser: parser, flavor: flavor), mode: .strict,
                limits: .init(maximumInputBytes: 8 << 20, maximumOutputBytes: 8 << 20))
            let wanted = writer.write(transformed.document, cancellation: control.isCancelled), actual = writer.write(next, cancellation: control.isCancelled)
            try poll()
            guard wanted.status == .complete, actual.status == .complete, wanted.report.lossCount == 0, actual.report.lossCount == 0,
                  let a = wanted.markdown, let b = actual.markdown, a.utf8.elementsEqual(b.utf8) else { throw FileLinkRenameError.semanticChange }
            results.append(.init(key: item.key, source: candidate, fix: fix))
        }
        return results
    }
    private static func mapped(_ destination: String, source: LintDocumentKey, relocated: LintDocumentKey,
                               old: LintDocumentKey, new: LintDocumentKey) throws -> String {
        let resolved = try LintWorkspaceDestination(destination, from: source)
        guard let target = resolved.target else { return destination }
        let moved = target == old ? new : target
        guard moved != target || relocated != source else { return destination }
        let bytes = Array(destination.utf8), suffix = bytes.firstIndex(where: { $0 == 63 || $0 == 35 }) ?? bytes.count
        // Fragment/query-only links retain their spelling when their own source
        // and target relocate together.
        if suffix == 0, target == source, moved == relocated { return destination }
        func encoded(_ bytes: [UInt8]) -> String {
            let hex = Array("0123456789ABCDEF".utf8)
            return String(decoding: bytes.flatMap { byte in
                if (65...90).contains(byte) || (97...122).contains(byte) || (48...57).contains(byte) || [45, 46, 95, 126].contains(byte) { return [byte] }
                return [37, hex[Int(byte >> 4)], hex[Int(byte & 15)]]
            }, as: UTF8.self)
        }
        let targetParts = moved.rawValue.utf8.split(separator: 47).map(Array.init)
        let path: String
        if bytes.first == 47 { path = "/" + targetParts.map(encoded).joined(separator: "/") }
        else {
            let directory = relocated.rawValue.utf8.split(separator: 47).dropLast().map(Array.init)
            var common = 0
            while common < min(directory.count, targetParts.count) && directory[common] == targetParts[common] { common += 1 }
            let parts = Array(repeating: "..", count: directory.count - common) + targetParts.dropFirst(common).map(encoded)
            path = parts.isEmpty ? "." : parts.joined(separator: "/")
        }
        return path + String(decoding: bytes[suffix...], as: UTF8.self)
    }
}
