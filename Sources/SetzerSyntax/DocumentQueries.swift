/// Public structural metadata, independent of the tree's storage layout.
public struct DocumentNodeSummary: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Parent within the requested subtree, absent for its root.
    public let parent: DocumentNodeHandle?
    /// Public semantic node kind, independent of storage order.
    public let kind: NodeKind
    public let role: NodeRole
    /// Depth relative to the requested traversal/query root.
    public let depth: Int
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
}

public struct DocumentBlock: Sendable {
    /// Typed structural metadata for this block.
    public let summary: DocumentNodeSummary
    /// Heading level when this block is a heading.
    public let headingLevel: Int?
    /// Decoded code-block info, when applicable.
    public let codeInfo: String?
    /// Semantic code-block literal, when applicable; not its fenced source spelling.
    public let codeLiteral: String?
}

public struct DocumentLink: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Decoded link/image destination; original spelling remains in source.
    public let destination: String
    public let title: String?
    /// Link label under the shared semantic projection policy.
    public let label: DocumentTextProjection
}

public struct DocumentImage: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Decoded link/image destination; original spelling remains in source.
    public let destination: String
    public let title: String?
    /// Alternative text under the shared semantic projection policy.
    public let alternativeText: DocumentTextProjection
}

public struct DocumentTask: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Parsed GFM task checkbox state.
    public let isChecked: Bool
    /// Text under the shared semantic projection policy.
    public let content: DocumentTextProjection
}

public struct DocumentTableCell: Sendable {
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Parsed column alignment.
    public let alignment: TableAlignment
    /// Text under the shared semantic projection policy.
    public let content: DocumentTextProjection
}

public struct DocumentTableRow: Sendable {
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Whether this is the parsed header row.
    public let isHeader: Bool
    /// Source-ordered typed cells.
    public let cells: [DocumentTableCell]
}

public struct DocumentTable: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Parsed column alignments.
    public let alignments: [TableAlignment]
    /// Source-ordered typed table rows.
    public let rows: [DocumentTableRow]
}

extension DocumentServices {
    /// All structural nodes except the document root, in linked preorder.
    /// Custom payloads are opaque by default, but the custom block itself is listed.
    public func blocks(in subtree: DocumentNodeHandle? = nil, includeCustomContent: Bool = false,
                       control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentBlock]> {
        run(control: control) { budget in
            let start = try subtree.map(validate) ?? 0
            budget.scope = selection([document.nodes[start].range])
            var results: [DocumentBlock] = []
            try scan(from: start, budget: &budget) { index, parent, depth, budget in
                let node = document.nodes[index]
                if node.data.role == .block, node.kind != .document {
                    try budget.emit()
                    var level: Int?, info: String?, literal: String?
                    switch node.data {
                    case .heading(let value): level = value
                    case .codeBlock(let value, let text):
                        try budget.write(text.utf8.count); try budget.write(value?.utf8.count ?? 0)
                        info = value; literal = text
                    default: break
                    }
                    let summary = DocumentNodeSummary(node: handle(index), parent: parent.map(handle), kind: node.kind,
                                                      role: node.data.role, depth: depth, source: selection([node.range]))
                    results.append(.init(summary: summary, headingLevel: level, codeInfo: info, codeLiteral: literal))
                }
                if case .custom = node.data { return includeCustomContent }
                return node.data.role == .block && ![.paragraph, .heading, .tableCell].contains(node.kind)
            }
            return results
        }
    }

    func collect<Value: Sendable>(_ kind: NodeKind, subtree: DocumentNodeHandle?, control: DocumentServiceControl,
                                 _ transform: (Int, inout DocumentServiceBudget) throws -> Value) -> DocumentServiceResult<[Value]> {
        run(control: control) { budget in
            let start = try subtree.map(validate) ?? 0
            budget.scope = selection([document.nodes[start].range])
            var result: [Value] = []
            try scan(from: start, budget: &budget) { index, _, _, budget in
                let node = document.nodes[index]
                if node.kind == kind {
                    try budget.emit(); result.append(try transform(index, &budget))
                }
                if case .custom = node.data { return false }
                return true
            }
            return result
        }
    }

    public func links(in subtree: DocumentNodeHandle? = nil, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentLink]> {
        collect(.link, subtree: subtree, control: control) { index, budget in
            guard case .link(let destination, let title) = document.nodes[index].data else { preconditionFailure("Validated link kind") }
            try budget.write(destination.utf8.count); try budget.write(title?.utf8.count ?? 0)
            let source = selection([document.nodes[index].range])
            return DocumentLink(node: handle(index), source: source, destination: destination, title: title,
                                label: try project(from: index, selected: source, policy: .semantic, budget: &budget))
        }
    }

    public func images(in subtree: DocumentNodeHandle? = nil, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentImage]> {
        collect(.image, subtree: subtree, control: control) { index, budget in
            guard case .image(let destination, let title) = document.nodes[index].data else { preconditionFailure("Validated image kind") }
            try budget.write(destination.utf8.count); try budget.write(title?.utf8.count ?? 0)
            let source = selection([document.nodes[index].range])
            return DocumentImage(node: handle(index), source: source, destination: destination, title: title,
                                 alternativeText: try project(from: index, selected: source, policy: .semantic, budget: &budget))
        }
    }

    public func tasks(in subtree: DocumentNodeHandle? = nil, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentTask]> {
        collect(.taskListItem, subtree: subtree, control: control) { index, budget in
            guard case .taskListItem(let checked) = document.nodes[index].data else { preconditionFailure("Validated task kind") }
            let source = selection([document.nodes[index].range])
            return DocumentTask(node: handle(index), source: source, isChecked: checked,
                                content: try project(from: index, selected: source, policy: .semantic, budget: &budget))
        }
    }

    public func tables(in subtree: DocumentNodeHandle? = nil, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentTable]> {
        collect(.table, subtree: subtree, control: control) { index, budget in
            guard case .table(let attributes) = document.nodes[index].data else { preconditionFailure("Validated table kind") }
            var rows: [DocumentTableRow] = [], row = document.nodes[index].firstChild
            for _ in attributes.alignments { try budget.emit() }
            while let rowIndex = row {
                try budget.visit(); try budget.emit()
                let value = document.nodes[rowIndex]
                guard case .tableRow(let header) = value.data else { preconditionFailure("Validated table row") }
                var cells: [DocumentTableCell] = [], cell = value.firstChild
                while let cellIndex = cell {
                    try budget.visit(); try budget.emit()
                    let value = document.nodes[cellIndex]
                    guard case .tableCell(let alignment) = value.data else { preconditionFailure("Validated table cell") }
                    let source = selection([value.range])
                    cells.append(.init(source: source, alignment: alignment,
                                       content: try project(from: cellIndex, selected: source, policy: .semantic, budget: &budget)))
                    cell = value.nextSibling
                }
                rows.append(.init(source: selection([value.range]), isHeader: header, cells: cells))
                row = value.nextSibling
            }
            return DocumentTable(node: handle(index), source: selection([document.nodes[index].range]), alignments: attributes.alignments, rows: rows)
        }
    }
}
