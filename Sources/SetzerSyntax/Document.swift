/// A stable node name. Custom kinds should use a namespace such as `math.block`.
public struct NodeKind: Hashable, Sendable, CustomStringConvertible {
    public let name: String
    public init(_ name: String) { self.name = name }
    public var description: String { name }

    public static let document = NodeKind("document")
    public static let paragraph = NodeKind("paragraph")
    public static let heading = NodeKind("heading")
    public static let text = NodeKind("text")
    public static let softBreak = NodeKind("softBreak")
    public static let hardBreak = NodeKind("hardBreak")
    public static let code = NodeKind("code")
    public static let emphasis = NodeKind("emphasis")
    public static let strong = NodeKind("strong")
    public static let link = NodeKind("link")
    public static let image = NodeKind("image")
    public static let htmlInline = NodeKind("htmlInline")
    public static let thematicBreak = NodeKind("thematicBreak")
    public static let codeBlock = NodeKind("codeBlock")
    public static let referenceDefinition = NodeKind("referenceDefinition")
    public static let blockQuote = NodeKind("blockQuote")
    public static let list = NodeKind("list")
    public static let listItem = NodeKind("listItem")
    public static let htmlBlock = NodeKind("htmlBlock")
    public static let table = NodeKind("table")
    public static let tableRow = NodeKind("tableRow")
    public static let tableCell = NodeKind("tableCell")
    public static let strikethrough = NodeKind("strikethrough")
    public static let taskListItem = NodeKind("taskListItem")

    public static let builtins: Set<NodeKind> = [
        .document, .paragraph, .heading, .text, .softBreak, .hardBreak,
        .code, .emphasis, .strong, .link, .image, .htmlInline,
        .thematicBreak, .codeBlock, .referenceDefinition, .blockQuote, .list, .listItem, .htmlBlock,
        .table, .tableRow, .tableCell, .strikethrough, .taskListItem,
    ]
}

/// The structural category used when validating parent-child relationships.
public enum NodeRole: Hashable, Sendable { case block, inline }

/// Portable extension attributes, independent of a parser or renderer module.
public indirect enum SyntaxValue: Hashable, Sendable {
    case string(String)
    case integer(Int)
    case boolean(Bool)
    case array([SyntaxValue])
    case object([String: SyntaxValue])
}

/// Source-spelled definition. The inline phase decodes destinations/titles and
/// folds labels for lookup; the retained payload itself is never rewritten.
public struct ReferenceDefinition: Hashable, Sendable {
    public let rawLabel: String
    public let rawDestination: String
    public let rawTitle: String?

    public init(rawLabel: String, rawDestination: String, rawTitle: String? = nil) {
        self.rawLabel = rawLabel
        self.rawDestination = rawDestination
        self.rawTitle = rawTitle
    }
}

/// Opt-in source-spelled components, not offsets in decoded label/title text.
/// Empty components retain a zero-length source range for insertion markers.
public struct ReferenceSyntax: Hashable, Sendable {
    public let label: [SourceRange]
    public let destination: [SourceRange]
    public let title: [SourceRange]
    public let markers: [SourceRange]

    public init(label: [SourceRange], destination: [SourceRange], title: [SourceRange], markers: [SourceRange]) {
        self.label = label
        self.destination = destination
        self.title = title
        self.markers = markers
    }
}

/// Original list marker style, separate from HTML tightness.
public enum ListStyle: Hashable, Sendable {
    case bullet(marker: UInt8)
    case ordered(start: Int, delimiter: UInt8)
}

/// List marker semantics and whether paragraph wrappers are omitted in items.
public struct ListAttributes: Hashable, Sendable {
    public let style: ListStyle
    public let isTight: Bool

    public init(style: ListStyle, isTight: Bool = true) {
        self.style = style
        self.isTight = isTight
    }
}

/// Column alignment from a GFM table delimiter row.
public enum TableAlignment: Hashable, Sendable { case none, left, center, right }

/// GFM table column layout; document validation checks rows against this count.
public struct TableAttributes: Hashable, Sendable {
    /// One entry per column; the header row defines the column count.
    public let alignments: [TableAlignment]
    public init(alignments: [TableAlignment]) { self.alignments = alignments }
}

/// Document-level HTML behaviours selected by the parse profile. They change
/// only rendering, never the tree: a renderer applies them when relevant.
public struct RenderingPolicy: OptionSet, Hashable, Sendable {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    /// GFM tag filter: when raw HTML is emitted, `<` of title, textarea,
    /// style, xmp, iframe, noembed, noframes, script and plaintext tags is escaped.
    public static let filtersDisallowedRawHTML = RenderingPolicy(rawValue: 1)
    /// GitHub's renderer omits the tags of a strong node whose parent is strong.
    public static let collapsesNestedStrong = RenderingPolicy(rawValue: 2)
}

/// Semantic data determines the kind, avoiding mismatched kind/payload pairs.
/// Literal strings are semantic text; original spelling stays in the source
/// and optional tokens. Custom payloads declare their structural role explicitly.
public enum NodeData: Hashable, Sendable {
    case document
    case paragraph
    case heading(level: Int)
    case text(String)
    case softBreak
    case hardBreak
    case code(String)
    case emphasis
    case strong
    case link(destination: String, title: String?)
    case image(destination: String, title: String?)
    case htmlInline(String)
    case thematicBreak
    case codeBlock(info: String?, literal: String)
    case referenceDefinition(ReferenceDefinition)
    case blockQuote
    case list(ListAttributes)
    case listItem
    case htmlBlock(HTMLBlock)
    /// GFM table; children are rows, the first row is the header.
    case table(TableAttributes)
    case tableRow(isHeader: Bool)
    /// Cells contain inlines; the alignment repeats the column's alignment.
    case tableCell(alignment: TableAlignment)
    case strikethrough
    /// GFM task list item: a list item with a checkbox state.
    case taskListItem(checked: Bool)
    case custom(kind: NodeKind, role: NodeRole, attributes: [String: SyntaxValue])

    public var kind: NodeKind {
        switch self {
        case .document: .document
        case .paragraph: .paragraph
        case .heading: .heading
        case .text: .text
        case .softBreak: .softBreak
        case .hardBreak: .hardBreak
        case .code: .code
        case .emphasis: .emphasis
        case .strong: .strong
        case .link: .link
        case .image: .image
        case .htmlInline: .htmlInline
        case .thematicBreak: .thematicBreak
        case .codeBlock: .codeBlock
        case .referenceDefinition: .referenceDefinition
        case .blockQuote: .blockQuote
        case .list: .list
        case .listItem: .listItem
        case .htmlBlock: .htmlBlock
        case .table: .table
        case .tableRow: .tableRow
        case .tableCell: .tableCell
        case .strikethrough: .strikethrough
        case .taskListItem: .taskListItem
        case .custom(let kind, _, _): kind
        }
    }

    public var role: NodeRole {
        switch self {
        case .text, .softBreak, .hardBreak, .code, .emphasis, .strong, .link, .image, .htmlInline, .strikethrough: .inline
        case .custom(_, let role, _): role
        default: .block
        }
    }

    /// Custom kinds never use built-in names (validated before traversal),
    /// so matching cases is equivalent to comparing kind names.
    fileprivate func permits(_ child: NodeData) -> Bool {
        switch self {
        case .document, .blockQuote, .listItem, .taskListItem:
            child.role == .block && !child.isDocumentOrListItem && !child.isTablePart
        case .list: child.isListItem
        case .table: if case .tableRow = child { true } else { false }
        case .tableRow: if case .tableCell = child { true } else { false }
        case .paragraph, .heading, .emphasis, .strong, .link, .image, .tableCell, .strikethrough: child.role == .inline
        case .custom(_, .block, _): !child.isDocumentOrListItem && !child.isTablePart
        case .custom(_, .inline, _): child.role == .inline
        default: false
        }
    }

    private var isDocumentOrListItem: Bool {
        switch self {
        case .document, .listItem, .taskListItem: true
        default: false
        }
    }

    private var isListItem: Bool {
        switch self {
        case .listItem, .taskListItem: true
        default: false
        }
    }

    /// Rows and cells exist only inside their table and row.
    private var isTablePart: Bool {
        switch self {
        case .tableRow, .tableCell: true
        default: false
        }
    }
}

/// Source segments of one node. Most nodes have none or exactly one, so
/// those are stored inline instead of in a heap-allocated array.
package enum SourceSegments: Hashable, Sendable {
    case none
    case one(SourceRange)
    case many([SourceRange])

    @inline(__always)
    package init(_ ranges: [SourceRange]) {
        switch ranges.count {
        case 0: self = .none
        case 1: self = .one(ranges[0])
        default: self = .many(ranges)
        }
    }

    package var array: [SourceRange] {
        switch self {
        case .none: []
        case .one(let range): [range]
        case .many(let ranges): ranges
        }
    }

    /// Checks containment in `range` and source order without allocating.
    @inline(__always)
    fileprivate func ordered(within range: SourceRange) -> Bool {
        switch self {
        case .none: return true
        case .one(let segment): return range.contains(segment)
        case .many(let segments):
            var previousEnd = range.lowerBound
            for segment in segments {
                guard range.contains(segment), segment.lowerBound >= previousEnd else { return false }
                previousEnd = segment.upperBound
            }
            return true
        }
    }
}

/// Flat tree node. Ranges include syntax; source segments identify contributing
/// content in the original byte buffer and may exclude prefixes or delimiters.
public struct Node: Hashable, Sendable {
    /// Semantic payload that determines this node's kind and structural role.
    public let data: NodeData
    private var linkPresence: UInt8
    /// Stable kind derived from the payload, including namespaced custom kinds.
    public var kind: NodeKind { data.kind }
    /// Complete original-byte span, including syntax delimiters and prefixes.
    public let range: SourceRange
    package let segments: SourceSegments
    /// Contributing original-byte content spans; may exclude container prefixes.
    public var sourceSegments: [SourceRange] { segments.array }
    private var firstChildIndex: Int
    private var nextSiblingIndex: Int
    /// First child's index in the owning document, or nil for a leaf.
    public var firstChild: Int? { linkPresence & 1 == 0 ? nil : firstChildIndex }
    /// Next sibling in tree order, or nil at the end of the sibling chain.
    public var nextSibling: Int? { linkPresence & 2 == 0 ? nil : nextSiblingIndex }

    internal mutating func setFirstChild(_ index: Int) {
        firstChildIndex = index; linkPresence |= 1
    }
    internal mutating func setNextSibling(_ index: Int) {
        nextSiblingIndex = index; linkPresence |= 2
    }

    /// Creates a node value. Topology, source ranges and payload invariants are
    /// checked when the value becomes part of a `Document`, not at this step.
    public init(data: NodeData, range: SourceRange, sourceSegments: [SourceRange] = [],
                firstChild: Int? = nil, nextSibling: Int? = nil) {
        self.init(data: data, range: range, segments: SourceSegments(sourceSegments),
                  firstChild: firstChild, nextSibling: nextSibling)
    }

    @inline(__always)
    package init(data: consuming NodeData, range: SourceRange, segments: SourceSegments,
                 firstChild: Int? = nil, nextSibling: Int? = nil) {
        self.data = data
        self.range = range
        self.segments = segments
        self.firstChildIndex = firstChild ?? 0
        self.nextSiblingIndex = nextSibling ?? 0
        self.linkPresence = (firstChild == nil ? 0 : 1) | (nextSibling == nil ? 0 : 2)
    }
}

/// A rejected tree, payload, range, token or diagnostic invariant. Integer
/// associated values identify node/table indices in the attempted snapshot.
public enum DocumentError: Error, Equatable, Sendable {
    case invalidRoot
    case invalidRange(node: Int)
    case invalidSegments(node: Int)
    case invalidIndex(node: Int, target: Int)
    case repeatedNode(Int)
    case unreachableNode(Int)
    case invalidPayload(node: Int)
    case invalidChild(parent: Int, child: Int)
    case unorderedSiblings(node: Int)
    case invalidParent(Int)
    case invalidFallback(node: Int)
    case invalidToken(Int)
    case invalidDiagnostic(Int)
}

/// A located parser/runtime finding. These differ from source-free configuration
/// issues and from optional native analysis findings over legal Markdown.
public struct ParseDiagnostic: Hashable, Sendable {
    /// Runtime extension/depth conditions, separate from grammar configuration.
    public enum Code: Hashable, Sendable {
        case invalidExtensionResult(String)
        case extensionFinding(owner: String, code: String, message: String)
        case nestingLimitExceeded(Int)
    }
    public let code: Code
    public let range: SourceRange

    public init(_ code: Code, range: SourceRange) {
        self.code = code
        self.range = range
    }
}

/// Immutable, validated source snapshot and syntax tree. Root index is zero.
public struct Document: Sendable {
#if GMSETZER_SNAPSHOT_PROTOTYPE
    // Only this type can invalidate the marker. Arrays/metadata have value
    // semantics; every public construction validates and gets a fresh marker.
    private final class SnapshotIdentity: Sendable {}
    private var snapshotIdentity = SnapshotIdentity()
    package func sameSnapshot(as other: Document) -> Bool { snapshotIdentity === other.snapshotIdentity }
#endif
    /// Exact original UTF-8 bytes, including BOM, invalid sequences and line endings.
    public let source: [UInt8]
    /// Validated flat storage. Follow child/sibling links for tree order; array
    /// indices are snapshot-local and are not a persistent document identity.
    public let nodes: [Node]
    // Keep scalar inspection in the syntax module so callers need not own a
    // whole Node and its payload merely to read its metadata. Array indexing
    // retains the same bounds checks; no unchecked storage is exposed.
    package func nodeKind(at index: Int) -> NodeKind { nodes[index].kind }
    package func nodeRange(at index: Int) -> SourceRange { nodes[index].range }
    package func firstChild(of index: Int) -> Int? { nodes[index].firstChild }
    package func nextSibling(of index: Int) -> Int? { nodes[index].nextSibling }

    /// Source-located runtime/depth findings accumulated while parsing/transformation.
    public private(set) var diagnostics: [ParseDiagnostic]
    /// nil means syntax collection was disabled; [] is a collected empty table.
    public let tokens: [SyntaxToken]?
    /// Projected, replacement-decoded text for unknown custom leaves. Kept
    /// separately so built-in nodes and semantic source segments do not grow.
    /// Values are plain text; renderers must escape them.
    public let customLeafFallbacks: [Int: String]
    /// HTML behaviours of the parse profile; empty for CommonMark.
    public private(set) var renderingPolicy: RenderingPolicy = []

    /// Validates the complete tree, payloads, ranges, tokens and diagnostics,
    /// including in optimized builds. Node zero must span the entire source
    /// as a document root and every other node must be reachable exactly once.
    ///
    /// - Throws: `DocumentError` for a rejected snapshot invariant.
    public init(source: [UInt8], nodes: [Node], diagnostics: [ParseDiagnostic] = [],
                customLeafFallbacks: [Int: String] = [:], tokens: [SyntaxToken]? = nil,
                renderingPolicy: RenderingPolicy = []) throws {
        self.renderingPolicy = renderingPolicy
        guard let root = nodes.first, root.data == .document,
              root.range == SourceRange(0, source.count), root.nextSibling == nil else {
            throw DocumentError.invalidRoot
        }
        // Read fields in place: binding whole nodes would copy and release
        // their payloads once per node in both passes.
        try nodes.withUnsafeBufferPointer { nodes in
            let count = nodes.count
            for index in 0..<count {
                let range = nodes[index].range
                guard range.upperBound <= source.count else {
                    throw DocumentError.invalidRange(node: index)
                }
                guard nodes[index].segments.ordered(within: range) else {
                    throw DocumentError.invalidSegments(node: index)
                }
                if let target = nodes[index].firstChild, !(0..<count).contains(target) {
                    throw DocumentError.invalidIndex(node: index, target: target)
                }
                if let target = nodes[index].nextSibling, !(0..<count).contains(target) {
                    throw DocumentError.invalidIndex(node: index, target: target)
                }
                switch nodes[index].data {
                case .paragraph, .text, .softBreak, .thematicBreak, .codeBlock, .referenceDefinition,
                     .blockQuote, .listItem, .htmlBlock, .tableRow, .tableCell, .strikethrough, .taskListItem:
                    break
                case .table(let attributes) where attributes.alignments.isEmpty:
                    throw DocumentError.invalidPayload(node: index)
                case .heading(let level) where !(1...6).contains(level):
                    throw DocumentError.invalidPayload(node: index)
                case .custom(let kind, _, _) where kind.name.isEmpty || NodeKind.builtins.contains(kind):
                    throw DocumentError.invalidPayload(node: index)
                case .document where index != 0:
                    throw DocumentError.invalidPayload(node: index)
                case .list(let attributes):
                    switch attributes.style {
                    case .bullet(let marker) where !(marker == 42 || marker == 43 || marker == 45):
                        throw DocumentError.invalidPayload(node: index)
                    case .ordered(let start, let delimiter)
                        where !(0...999_999_999).contains(start) || !(delimiter == 46 || delimiter == 41):
                        throw DocumentError.invalidPayload(node: index)
                    default: break
                    }
                default: break
                }
            }
            // Node indices are dense and have all been bounds-checked above.
            // Avoid hashing and per-node temporary arrays in this linear pass.
            var visited = [Bool](repeating: false, count: count)
            var pending: [(index: Int, parent: Int)] = []
            pending.reserveCapacity(64)
            visited[0] = true
            if let child = nodes[0].firstChild { pending.append((child, 0)) }
            while let (index, parent) = pending.popLast() {
                guard !visited[index] else { throw DocumentError.repeatedNode(index) }
                visited[index] = true
                let range = nodes[index].range
                guard nodes[parent].range.contains(range) else {
                    throw DocumentError.invalidRange(node: index)
                }
                guard nodes[parent].data.permits(nodes[index].data) else {
                    throw DocumentError.invalidChild(parent: parent, child: index)
                }
                if let sibling = nodes[index].nextSibling {
                    guard range.upperBound <= nodes[sibling].range.lowerBound else {
                        // Check repeated nodes first, so self-cycles have a precise error.
                        if visited[sibling] { throw DocumentError.repeatedNode(sibling) }
                        throw DocumentError.unorderedSiblings(node: index)
                    }
                    pending.append((sibling, parent))
                }
                if let child = nodes[index].firstChild { pending.append((child, index)) }
            }
            if let unreachable = visited.firstIndex(of: false) {
                throw DocumentError.unreachableNode(unreachable)
            }
        }
        for index in customLeafFallbacks.keys {
            guard nodes.indices.contains(index), case .custom = nodes[index].data,
                  nodes[index].firstChild == nil else { throw DocumentError.invalidFallback(node: index) }
        }
        self.source = source
        self.nodes = nodes
        self.diagnostics = diagnostics
        if let tokens {
            try tokens.withUnsafeBufferPointer { tokens in
                for index in 0..<tokens.count {
                    let owner = tokens[index].owner
                    guard !tokens[index].role.isEmpty, nodes.indices.contains(owner),
                          nodes[owner].range.contains(tokens[index].range) else {
                        throw DocumentError.invalidToken(index)
                    }
                }
            }
        }
        for (index, diagnostic) in diagnostics.enumerated() where diagnostic.range.upperBound > source.count {
            throw DocumentError.invalidDiagnostic(index)
        }
        self.tokens = tokens
        self.customLeafFallbacks = customLeafFallbacks
    }

    /// Preserve the already validated snapshot on a rejected runtime transform.
    package func reportingInvalidExtension(_ identifier: String) -> Document {
        var copy = self
        copy.appendRuntimeIssue(identifier)
        return copy
    }

    private mutating func appendRuntimeIssue(_ identifier: String) {
#if GMSETZER_SNAPSHOT_PROTOTYPE
        snapshotIdentity = SnapshotIdentity()
#endif
        diagnostics.append(ParseDiagnostic(.invalidExtensionResult(identifier), range: root.range))
    }

    /// The validated document root at index zero.
    public var root: Node { nodes[0] }

    /// Node indices remain valid for the lifetime of this document only.
    /// The parser applies its profile's policy after transforms rebuilt the tree.
    package func with(renderingPolicy: RenderingPolicy) -> Document {
        var copy = self
#if GMSETZER_SNAPSHOT_PROTOTYPE
        if copy.renderingPolicy != renderingPolicy { copy.snapshotIdentity = SnapshotIdentity() }
#endif
        copy.renderingPolicy = renderingPolicy
        return copy
    }

    /// Returns direct child indices in sibling/tree order, not flat-array order.
    ///
    /// - Precondition: `index` is a valid node index in this document.
    public func children(of index: Int) -> [Int] {
        var result: [Int] = []
        children(of: index, into: &result)
        return result
    }

    /// Reuse caller-owned scratch storage while walking this immutable tree.
    /// No node or document retains the buffer after this call.
    package func children(of index: Int, into result: inout [Int]) {
        precondition(nodes.indices.contains(index), "node index belongs to this document")
        result.removeAll(keepingCapacity: true)
        var child = nodes[index].firstChild
        while let current = child {
            result.append(current)
            child = nodes[current].nextSibling
        }
    }
}

/// O(1) append to an existing parent; one O(nodes + segments) validation at build.
/// Mutable construction never exposes an incomplete `Document` to other modules.
public struct DocumentBuilder: Sendable {
    private let source: [UInt8]
    private var nodes: [Node]
    private var lastChildren: [Int]
    private var diagnostics: [ParseDiagnostic] = []
    private var customLeafFallbacks: [Int: String] = [:]
    private var tokens: [SyntaxToken]?

    /// Starts an open root over the entire original snapshot. Token recording
    /// is disabled unless explicitly selected; `build()` validates the result.
    public init(source: [UInt8], collectSyntaxDetails: Bool = false) {
        self.tokens = collectSyntaxDetails ? [] : nil
        self.source = source
        self.nodes = [Node(data: .document, range: SourceRange(0, source.count))]
        self.lastChildren = [-1]
    }

    /// Capacity hint for parsers that can estimate the node count.
    package mutating func reserveCapacity(_ count: Int) {
        nodes.reserveCapacity(count)
        lastChildren.reserveCapacity(count)
    }

    /// Reserve a known batch while retaining amortized growth across small
    /// leaves. Reserving exactly each leaf's count can repeatedly copy the tree.
    package mutating func reserveAdditionalCapacity(_ count: Int) {
        let required = nodes.count + count
        let capacity = min(nodes.capacity, lastChildren.capacity)
        guard required > capacity else { return }
        reserveCapacity(max(required, capacity * 2))
    }

    /// A fallback literal is plain text for a custom leaf, independent of its
    /// semantic source segments. build() checks the owning node.
    @discardableResult
    public mutating func append(_ data: NodeData, range: SourceRange,
                                sourceSegments: [SourceRange] = [], fallbackLiteral: String? = nil,
                                to parent: Int = 0) throws -> Int {
        try append(data, range: range, segments: SourceSegments(sourceSegments), fallbackLiteral: fallbackLiteral, to: parent)
    }

    @discardableResult
    @inline(__always)
    package mutating func append(_ data: consuming NodeData, range: SourceRange, segments: SourceSegments,
                                 fallbackLiteral: String? = nil, to parent: Int = 0) throws -> Int {
        guard parent >= 0 && parent < nodes.count else { throw DocumentError.invalidParent(parent) }
        let index = nodes.count
        nodes.append(Node(data: data, range: range, segments: segments))
        lastChildren.append(-1)
        if lastChildren[parent] >= 0 { nodes[lastChildren[parent]].setNextSibling(index) }
        else { nodes[parent].setFirstChild(index) }
        lastChildren[parent] = index
        if let fallbackLiteral { customLeafFallbacks[index] = fallbackLiteral }
        return index
    }

    /// Appends a runtime finding; its range is validated at `build()`.
    public mutating func report(_ diagnostic: ParseDiagnostic) { diagnostics.append(diagnostic) }

    /// A no-op when collection is disabled. Ownership/ranges are checked at build.
    public mutating func record(_ token: SyntaxToken) { tokens?.append(token) }

    /// Explicit removal avoids finish() silently losing projected text.
    public mutating func clearFallback(for index: Int) { customLeafFallbacks[index] = nil }

    /// Complete an open block while retaining its topology. Validation occurs
    /// at build(), before an immutable Document can escape the builder.
    /// A supplied fallback replaces metadata; omission preserves it. Use
    /// clearFallback(for:) when changing a custom leaf into a container.
    public mutating func finish(_ index: Int, data: NodeData, range: SourceRange,
                                sourceSegments: [SourceRange] = [], fallbackLiteral: String? = nil) throws {
        guard index > 0 && nodes.indices.contains(index) else { throw DocumentError.invalidParent(index) }
        nodes[index] = Node(data: data, range: range, segments: SourceSegments(sourceSegments),
                            firstChild: nodes[index].firstChild, nextSibling: nodes[index].nextSibling)
        if let fallbackLiteral { customLeafFallbacks[index] = fallbackLiteral }
    }

    /// Document-level HTML policies to carry into the built snapshot.
    public var renderingPolicy: RenderingPolicy = []

    /// Produces an immutable validated document without consuming this builder.
    /// Later builder mutations cannot change the returned snapshot.
    ///
    /// - Throws: `DocumentError` for invalid topology, payloads or provenance.
    public func build() throws -> Document {
        try Document(source: source, nodes: nodes, diagnostics: diagnostics, customLeafFallbacks: customLeafFallbacks,
                     tokens: tokens, renderingPolicy: renderingPolicy)
    }
}

/// Package-private parser handoff. A validated view stays immutable; replacing
/// its nodes deliberately drops the snapshot and requires full build validation.
package struct ParserDraft {
    package let validatedSnapshot: Document?
    package let source: [UInt8]
    package let nodes: [Node]
    package let diagnostics: [ParseDiagnostic]
    package let customLeafFallbacks: [Int: String]
    package let tokens: [SyntaxToken]?
    package let renderingPolicy: RenderingPolicy
    package let deferredText: Bool

    package init(_ document: Document) {
        validatedSnapshot = document
        source = document.source; nodes = document.nodes
        diagnostics = document.diagnostics; customLeafFallbacks = document.customLeafFallbacks
        tokens = document.tokens; renderingPolicy = document.renderingPolicy
        deferredText = false
    }

    fileprivate init(source: [UInt8], nodes: [Node], diagnostics: [ParseDiagnostic],
                     customLeafFallbacks: [Int: String], tokens: [SyntaxToken]?,
                     renderingPolicy: RenderingPolicy, deferredText: Bool) {
        validatedSnapshot = nil
        self.source = source; self.nodes = nodes; self.diagnostics = diagnostics
        self.customLeafFallbacks = customLeafFallbacks; self.tokens = tokens
        self.renderingPolicy = renderingPolicy; self.deferredText = deferredText
    }

    package func replacingNodes(_ nodes: [Node]) -> ParserDraft {
        ParserDraft(source: source, nodes: nodes, diagnostics: diagnostics,
                    customLeafFallbacks: customLeafFallbacks, tokens: tokens,
                    renderingPolicy: renderingPolicy, deferredText: false)
    }

    package func children(of index: Int) -> [Int] {
        var result: [Int] = []; children(of: index, into: &result); return result
    }

    package func children(of index: Int, into result: inout [Int]) {
        precondition(nodes.indices.contains(index), "node index belongs to this parser draft")
        result.removeAll(keepingCapacity: true)
        var child = nodes[index].firstChild
        while let current = child { result.append(current); child = nodes[current].nextSibling }
    }

    package func build() throws -> Document {
        try Document(source: source, nodes: nodes, diagnostics: diagnostics,
                     customLeafFallbacks: customLeafFallbacks, tokens: tokens, renderingPolicy: renderingPolicy)
    }
}

extension DocumentBuilder {
    /// A draft is not exposed as a Document until full build validation.
    package func parserDraft(deferredText: Bool = false) -> ParserDraft {
        ParserDraft(source: source, nodes: nodes, diagnostics: diagnostics,
                    customLeafFallbacks: customLeafFallbacks, tokens: tokens,
                    renderingPolicy: renderingPolicy, deferredText: deferredText)
    }
}
