/// One base byte partition. Context is metadata and contributes no source bytes.
public struct DocumentPartition: Sendable {
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Whether an indivisible root block or source gap exceeds the requested byte budget.
    public let isOversized: Bool
    /// Root heading ancestry before the partition starts; metadata contributes no source bytes.
    public let headingContext: [DocumentNodeHandle]
}

extension DocumentServices {
    /// Greedy source-order packing of root blocks and gaps. Root containers are
    /// atomic: this conservatively protects every nested code/table/list item.
    /// An oversized block is emitted intact, never truncated or silently omitted.
    public func partitions(maximumBytes: Int, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentPartition]> {
        run(control: control) { budget in
            budget.scope = wholeSource
            guard maximumBytes > 0 else {
                throw DocumentServiceIssue("partition.invalidBudget", "maximumBytes must be positive.", status: .unsupported)
            }
            var parts: [DocumentPartition] = [], pending: SourceRange?, context: [DocumentNodeHandle] = []
            var headings: [(Int, Int)] = [], cursor = 0
            func flush(_ range: SourceRange, context: [DocumentNodeHandle], budget: inout DocumentServiceBudget) throws {
                try budget.emit()
                parts.append(.init(source: selection([range]), isOversized: range.count > maximumBytes, headingContext: context))
            }
            func append(_ unit: SourceRange, budget: inout DocumentServiceBudget) throws {
                guard !unit.isEmpty else { return }
                try budget.step()
                if let range = pending {
                    if unit.count <= maximumBytes, range.count <= maximumBytes - unit.count {
                        pending = SourceRange(range.lowerBound, unit.upperBound); return
                    }
                    try flush(range, context: context, budget: &budget)
                }
                pending = unit; context = headings.map { handle($0.0) }
            }
            var next = document.nodes[0].firstChild
            while let index = next {
                try budget.visit()
                let node = document.nodes[index], range = node.range
                guard range.lowerBound >= cursor,
                      SourceIndex.isBoundary(range.lowerBound, in: document.source),
                      SourceIndex.isBoundary(range.upperBound, in: document.source) else {
                    throw DocumentServiceIssue("partition.invalidBoundary", "Root blocks overlap or cut a scalar/CRLF boundary.", status: .unsupported)
                }
                try append(SourceRange(cursor, range.lowerBound), budget: &budget)
                if case .heading(let level) = node.data {
                    while let last = headings.last, last.1 >= level { headings.removeLast() }
                    try append(range, budget: &budget)
                    headings.append((index, level))
                } else { try append(range, budget: &budget) }
                cursor = range.upperBound; next = node.nextSibling
            }
            try append(SourceRange(cursor, document.source.count), budget: &budget)
            if let range = pending { try flush(range, context: context, budget: &budget) }
            return parts
        }
    }
}
