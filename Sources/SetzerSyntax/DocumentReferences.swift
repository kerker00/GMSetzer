/// A native reference-label occurrence in one immutable document view.
/// Normalized keys preserve the parser's exact byte identity. Components may be
/// discontinuous across containers; consumers must not replace their hull.
public struct DocumentReferenceOccurrence: Sendable {
    public enum Form: Sendable { case definition, explicit, collapsed, shortcut }
    public let node: DocumentNodeHandle
    public let key: [UInt8]
    public let source: SourceRange
    public let labelRanges: [SourceRange]
    public let isDefinition: Bool
    public let form: Form
    /// Exact replace/insert point for a contiguous reference identifier.
    /// nil means a discontinuous spelling requires a richer source transform.
    public let renameRange: SourceRange?
}

extension DocumentServices {
    /// Requires syntax-detail collection. Returns definitions and resolved
    /// reference uses using the parser's own label normalization. Inline links,
    /// autolinks and unresolved literal syntax are not reference occurrences.
    public func references(control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentReferenceOccurrence]> {
        run(control: control) { budget in
            budget.scope = wholeSource
            guard let tokens = document.tokens else {
                throw DocumentServiceIssue("references.syntaxDetailsRequired", "Reference components require syntax details.", status: .unsupported)
            }
            var byOwner: [Int: [SyntaxToken]] = [:]
            for token in tokens { try budget.visit(); byOwner[token.owner, default: []].append(token) }
            var definitions = Set<[UInt8]>()
            for node in document.nodes {
                try budget.visit()
                if case .referenceDefinition(let definition) = node.data { definitions.insert(InlineDecoding.label(definition.rawLabel).bytes) }
            }
            var result: [DocumentReferenceOccurrence] = []
            for (index, node) in document.nodes.enumerated() {
                try budget.visit()
                let owned = byOwner[index] ?? []
                let key: [UInt8], ranges: [SourceRange], definition: Bool
                let form: DocumentReferenceOccurrence.Form, renameRange: SourceRange?
                if case .referenceDefinition(let value) = node.data {
                    key = InlineDecoding.label(value.rawLabel).bytes
                    ranges = owned.filter { $0.role == "core.reference.label" }.map(\.range)
                    definition = true
                    form = .definition; renameRange = ranges.count == 1 ? ranges[0] : nil
                } else if node.kind == .link || node.kind == .image {
                    guard !owned.contains(where: { $0.role == "core.link.destination" }) else { continue }
                    let explicit = owned.filter { $0.role == "core.link.reference" && !$0.range.isEmpty }.map(\.range)
                    ranges = explicit.isEmpty ? owned.filter { $0.role == "core.link.label" }.map(\.range) : explicit
                    guard !ranges.isEmpty else { continue }
                    var spelling: [UInt8] = []
                    for range in ranges { try budget.write(range.count); spelling.append(contentsOf: document.source[range.lowerBound..<range.upperBound]) }
                    key = InlineDecoding.label(String(decoding: spelling, as: UTF8.self)).bytes
                    guard definitions.contains(key) else { continue }
                    definition = false
                    let components = owned.filter { $0.role == "core.link.reference" }.map(\.range)
                    if components.isEmpty {
                        form = .shortcut; renameRange = .init(node.range.upperBound, node.range.upperBound)
                    } else {
                        form = explicit.isEmpty ? .collapsed : .explicit
                        renameRange = components.count == 1 ? components[0] : nil
                    }
                } else { continue }
                try budget.emit(); try budget.write(key.count)
                result.append(.init(node: handle(index), key: key, source: node.range, labelRanges: ranges, isDefinition: definition, form: form, renameRange: renameRange))
            }
            return result
        }
    }
}
