import SetzerSyntax

/// Section ranges and body presence do not require decoded paragraph text.
/// Shared with prose metrics, but cached independently of projection failures.
struct MetricSectionFacts: Sendable {
    struct Section: Sendable {
        let heading: Int
        let level: Int
        let title: String
        let bodyStart: Int
        var end: Int
        let directEnd: Int
    }
    let sections: [Section]
    private let contentStarts: [Int]

    init(_ facts: RecommendedFacts, isCancelled: @escaping @Sendable () -> Bool) throws {
        if isCancelled() { throw LintStop.cancelled }
        let document = facts.document
        let candidates = facts.nodes(.heading)
        // The old projection-root allowance also bounded heading count. Keep
        // that ceiling even though paragraphs/table cells are no longer roots.
        guard candidates.count <= 100_000 else { throw LintUnsupportedSyntax(.metricBlockLimit) }
        let headings = candidates.sorted {
            let a = document.nodeRange(at: $0).lowerBound, b = document.nodeRange(at: $1).lowerBound
            return a == b ? $0 < $1 : a < b
        }
        var budget = MetricBudget(isCancelled: isCancelled)
        var sections: [Section] = [], stack: [Int] = [], titleBytes = 0
        for (index, heading) in headings.enumerated() {
            try budget.step()
            let node = document.nodes[heading]
            guard case .heading(let level) = node.data else { continue }
            let size = node.sourceSegments.reduce(0, { $0 + $1.count })
            guard size <= 1_000_000 - titleBytes else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
            try budget.step(size)
            var available = 1_000_000 - titleBytes
            let title = try BoundedHeadingText.project(document, at: heading,
                remainingBytes: &available, isCancelled: isCancelled,
                onVisit: { try budget.step() }, limitExceeded: .init(.metricProjectionLimit))
            titleBytes += max(size, title.utf8.count)
            guard titleBytes <= 1_000_000 else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
            while let prior = stack.last, sections[prior].level >= level {
                try budget.step()
                sections[prior].end = node.range.lowerBound; stack.removeLast()
            }
            let directEnd = index + 1 < headings.count ? document.nodes[headings[index + 1]].range.lowerBound : document.source.count
            sections.append(.init(heading: heading, level: level, title: title,
                bodyStart: min(node.range.upperBound, directEnd), end: document.source.count, directEnd: directEnd))
            stack.append(sections.count - 1)
        }
        var starts: [Int] = []
        for index in facts.indices {
            try budget.step()
            let node = document.nodes[index]
            let contributes: Bool
            switch node.data {
            case .paragraph, .codeBlock, .table, .thematicBreak: contributes = true
            case .htmlBlock(let block): contributes = block.kind != .comment
            case .custom(_, let role, _): contributes = role == .block && node.kind != NodeKind("frontmatter.block")
            default: contributes = false
            }
            if contributes {
                guard starts.count < 100_000 else { throw LintUnsupportedSyntax(.metricBodyBlockLimit) }
                starts.append(node.range.lowerBound)
            }
        }
        starts.sort()
        // Reserve the empty-section rule's one step per section as well, so
        // preparation plus its queries share the same total work ceiling.
        try budget.step(sections.count + 1)
        self.sections = sections; contentStarts = starts
    }

    func hasContent(_ section: Section, subsections: Bool) -> Bool {
        var low = 0, high = contentStarts.count
        while low < high {
            let middle = (low + high) / 2
            if contentStarts[middle] < section.bodyStart { low = middle + 1 } else { high = middle }
        }
        return low < contentStarts.count && contentStarts[low] < (subsections ? section.end : section.directEnd)
    }
}
