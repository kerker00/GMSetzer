/// Explicit inclusion policy. Unknown/custom payloads stay opaque.
public struct DocumentTextPolicy: Hashable, Sendable {
    /// Include semantic heading text.
    public let includeHeadings: Bool
    /// Include inline code literals.
    public let includeCodeSpans: Bool
    /// Include code-block literals; block separators remain explicit.
    public let includeCodeBlocks: Bool
    /// Include image alternative text.
    public let includeImageLabels: Bool
    /// Include labels of links not spelled with an opening square bracket.
    public let includeAutolinks: Bool
    public init(includeHeadings: Bool = true, includeCodeSpans: Bool = true, includeCodeBlocks: Bool = false,
                includeImageLabels: Bool = true, includeAutolinks: Bool = true) {
        self.includeHeadings = includeHeadings; self.includeCodeSpans = includeCodeSpans
        self.includeCodeBlocks = includeCodeBlocks; self.includeImageLabels = includeImageLabels
        self.includeAutolinks = includeAutolinks
    }
    public static let semantic = Self()
    public static let prose = Self(includeCodeSpans: false, includeImageLabels: false, includeAutolinks: false)
}

/// A decoded text run and all contributing original source segments.
/// Exact runs equal concatenation of source ranges; decoded runs are conservative
/// whole-leaf mappings. Synthetic separators have no source ranges.
public struct DocumentTextRun: Sendable {
    public let text: String
    /// All original contributing ranges; empty for generated separators.
    public let sourceRanges: [SourceRange]
    /// Whether concatenating source ranges reproduces this run’s UTF-8 exactly.
    public let isExact: Bool
    /// Whether this run is a generated separator rather than original decoded content.
    public let isSynthetic: Bool
}

public struct DocumentTextProjection: Sendable {
    /// Whether the originating parse was incomplete; metrics retain this state.
    public let hasParserDiagnostics: Bool
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    /// Explicit inclusion policy used to produce this projection.
    public let policy: DocumentTextPolicy
    /// Ordered text/provenance runs; concatenating their text yields the projection.
    public let runs: [DocumentTextRun]
    public let text: String
}

extension DocumentServices {
    public func text(in selected: DocumentSelection? = nil, policy: DocumentTextPolicy = .semantic,
                     control: DocumentServiceControl = .init()) -> DocumentServiceResult<DocumentTextProjection> {
        run(control: control) { budget in
            let selected = selected ?? wholeSource
            try validate(selected)
            budget.scope = selected
            return try project(from: 0, selected: selected, policy: policy, budget: &budget)
        }
    }

    public func text(of node: DocumentNodeHandle, policy: DocumentTextPolicy = .semantic,
                     control: DocumentServiceControl = .init()) -> DocumentServiceResult<DocumentTextProjection> {
        run(control: control) { budget in
            let index = try validate(node)
            budget.scope = selection([document.nodes[index].range])
            return try project(from: index, selected: selection([document.nodes[index].range]), policy: policy, budget: &budget)
        }
    }

    func project(from root: Int, selected: DocumentSelection, policy: DocumentTextPolicy,
                 budget: inout DocumentServiceBudget) throws -> DocumentTextProjection {
        var runs: [DocumentTextRun] = [], output = "", separator: String?
        func append(_ text: String, ranges: [SourceRange], synthetic: Bool = false,
                    budget: inout DocumentServiceBudget) throws {
            guard !text.isEmpty else { return }
            try budget.emit(); try budget.write(text.utf8.count)
            var exact = !synthetic, at = text.utf8.startIndex
            for range in ranges {
                try budget.step(max(1, range.count))
                for byte in document.source[range.lowerBound..<range.upperBound] {
                    if at == text.utf8.endIndex || byte != text.utf8[at] { exact = false }
                    if at != text.utf8.endIndex { at = text.utf8.index(after: at) }
                }
            }
            if at != text.utf8.endIndex { exact = false }
            runs.append(.init(text: text, sourceRanges: ranges, isExact: exact, isSynthetic: synthetic))
            output += text
        }
        try scan(from: root, budget: &budget) { index, _, _, budget in
            let node = document.nodes[index]
            // Selections are ordered and minted at structural boundaries. A binary
            // search avoids scanning every selected section for every text leaf.
            var low = 0, high = selected.ranges.count
            while low < high {
                try budget.step()
                let middle = (low + high) / 2
                if selected.ranges[middle].upperBound <= node.range.lowerBound { low = middle + 1 } else { high = middle }
            }
            let overlaps = low < selected.ranges.count && selected.ranges[low].lowerBound < node.range.upperBound
            guard overlaps || node.range.isEmpty else { return false }
            var literal: String?, descend = false, excluded = false
            switch node.data {
            case .heading where !policy.includeHeadings: excluded = true
            case .text(let text): literal = text
            case .code(let text): if policy.includeCodeSpans { literal = text } else { excluded = true }
            case .codeBlock(_, let text): if policy.includeCodeBlocks { literal = text } else { excluded = true }
            case .softBreak, .hardBreak: literal = " "
            case .image where !policy.includeImageLabels: excluded = true
            case .link where !policy.includeAutolinks && (node.range.isEmpty || document.source[node.range.lowerBound] != 91): excluded = true
            case .htmlInline, .htmlBlock, .referenceDefinition, .custom: excluded = true
            default:
                descend = true
                if [.paragraph, .heading, .tableCell, .codeBlock].contains(node.kind), !output.isEmpty { separator = "\n" }
            }
            if excluded { if !output.isEmpty, separator == nil { separator = " " }; return false }
            if let literal, !literal.isEmpty {
                if node.kind == .codeBlock, !output.isEmpty { separator = "\n" }
                guard low < selected.ranges.count, selected.ranges[low].contains(node.range) else {
                    throw DocumentServiceIssue("text.partialLeaf", "Selection cuts a semantic text leaf.", status: .unsupported)
                }
                if let pending = separator { try append(pending, ranges: [], synthetic: true, budget: &budget); separator = nil }
                let ranges = node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
                try append(literal, ranges: ranges, budget: &budget)
            }
            return descend
        }
        return DocumentTextProjection(hasParserDiagnostics: !document.diagnostics.isEmpty, source: selected, policy: policy, runs: runs, text: output)
    }
}
