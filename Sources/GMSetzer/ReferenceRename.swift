public import SetzerSyntax
public import SetzerParser
public import SetzerMarkdown
import SetzerExtensions

/// Native comparison must admit the same explicitly selected footnote grammar.
/// Unknown custom syntax continues to refuse through the strict writer.
func renameWriterOptions(parser: MarkdownParser, flavor: MarkdownWriterOptions.Flavor) -> MarkdownWriterOptions {
    .init(flavor: flavor, extensions: parser.profile.extensions.contains { $0.identifier == Footnotes.identifier } ? [.footnotes] : [])
}

public enum ReferenceRenameError: Error, Sendable {
    case invalidName, invalidPosition, ambiguous, collision, unsupported, limited, cancelled, incomplete, semanticChange
}
public struct ReferenceRenameResult: Sendable {
    public let source: [UInt8]
    public let fix: SuggestedFix
}
public enum MarkdownReferenceRename {
    /// Renames one native reference identity within supplied bytes. Shortcut and
    /// collapsed uses become explicit references so visible text remains intact.
    /// This is a reviewed refactor, not a safe-only lint correction.
    public static func prepare(bytes: [UInt8], atUTF8Offset offset: Int, newName: String,
                               parser: MarkdownParser = .init(collectSyntaxDetails: true), flavor: MarkdownWriterOptions.Flavor = .commonMark,
                               control: DocumentServiceControl = .init()) throws -> ReferenceRenameResult {
        guard !control.isCancelled() else { throw ReferenceRenameError.cancelled }
        guard bytes.count <= min(8 << 20, control.maximumSourceBytes) else { throw ReferenceRenameError.limited }
        guard !newName.isEmpty, newName.utf8.count <= 4096, newName.unicodeScalars.count <= 999,
              !newName.unicodeScalars.contains(where: { $0.value < 32 || $0.value == 127 }),
              !newName.contains("["), !newName.contains("]"), !newName.contains("\\") else { throw ReferenceRenameError.invalidName }
        let newKey = InlineDecoding.label(newName).bytes
        guard !newKey.isEmpty else { throw ReferenceRenameError.invalidName }
        let parser = try parser.validated()
        let document = parser.parse(bytes: bytes)
        guard document.diagnostics.isEmpty, document.tokens != nil else { throw ReferenceRenameError.unsupported }
        let bounded = DocumentServiceControl(maximumSourceBytes: min(8 << 20, control.maximumSourceBytes),
            maximumVisitedNodes: min(200_000, control.maximumVisitedNodes), maximumEntries: min(4096, control.maximumEntries),
            maximumOutputBytes: control.maximumOutputBytes, maximumWork: control.maximumWork, isCancelled: control.isCancelled)
        let result = DocumentServices(document).references(control: bounded)
        guard result.status == .complete, let references = result.value else { throw ReferenceRenameError.incomplete }
        guard SourceIndex(bytes).utf16Offset(atUTF8Offset: offset) != nil,
              let selected = references.first(where: { $0.source.lowerBound <= offset && offset <= $0.source.upperBound }) else {
            throw ReferenceRenameError.invalidPosition
        }
        let matching = references.filter { $0.key == selected.key }
        guard matching.filter(\.isDefinition).count == 1 else { throw ReferenceRenameError.ambiguous }
        guard !references.contains(where: { $0.isDefinition && $0.key == newKey && $0.key != selected.key }) else { throw ReferenceRenameError.collision }
        var edits: [SuggestedEdit] = [], size = bytes.count
        let replacement = Array(newName.utf8)
        for occurrence in matching {
            guard !control.isCancelled() else { throw ReferenceRenameError.cancelled }
            guard let range = occurrence.renameRange else { throw ReferenceRenameError.unsupported }
            let inserted = occurrence.form == .shortcut ? Array(("[" + newName + "]").utf8) : replacement
            size += inserted.count - range.count
            guard size <= min(8 << 20, control.maximumOutputBytes) else { throw ReferenceRenameError.limited }
            edits.append(.init(range: range, expected: Array(bytes[range.lowerBound..<range.upperBound]), replacement: inserted))
        }
        let fix = try SuggestedFix(message: .init("reference.rename", defaultText: "Rename reference identifier"), edits: edits)
        let candidate = try fix.applying(to: bytes)
        let next = parser.parse(bytes: candidate)
        guard !control.isCancelled() else { throw ReferenceRenameError.cancelled }
        guard next.diagnostics.isEmpty else { throw ReferenceRenameError.incomplete }
        let nextResult = DocumentServices(next).references(control: bounded)
        guard nextResult.status == .complete, let nextReferences = nextResult.value,
              nextReferences.filter({ $0.key == newKey }).count == matching.count else { throw ReferenceRenameError.semanticChange }
        let writer = MarkdownWriter(options: renameWriterOptions(parser: parser, flavor: flavor), mode: .strict,
            limits: .init(maximumInputBytes: 8 << 20, maximumOutputBytes: 8 << 20))
        let before = writer.write(document, cancellation: control.isCancelled), after = writer.write(next, cancellation: control.isCancelled)
        guard !control.isCancelled() else { throw ReferenceRenameError.cancelled }
        guard before.status == .complete, after.status == .complete, before.report.lossCount == 0, after.report.lossCount == 0,
              let original = before.markdown, let changed = after.markdown,
              original.utf8.elementsEqual(changed.utf8) else { throw ReferenceRenameError.semanticChange }
        return .init(source: candidate, fix: fix)
    }
}
