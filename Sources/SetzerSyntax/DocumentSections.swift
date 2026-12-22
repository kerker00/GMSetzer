/// A source-ordered heading section. Hierarchy is scoped to the heading's
/// immediate structural container, not the global outline across containers.
public struct DocumentSection: Sendable {
    /// Opaque handle of the heading opening this section.
    public let heading: DocumentNodeHandle
    /// Immediate structural parent of the heading.
    public let container: DocumentNodeHandle
    /// Nearest preceding lower-level heading in the same structural container.
    public let parentHeading: DocumentNodeHandle?
    /// Actual heading level; skipped levels introduce no synthetic parents.
    public let level: Int
    public let title: String
    /// Original heading syntax span, not a section body.
    public let headingSource: DocumentSelection
    /// nil for container headings: exposing their enclosing span would leak bytes.
    public let range: SourceRange?
    /// Root-section body including descendant root sections; nil for unsupported containers.
    public let bodyRange: SourceRange?
    /// Body before the next top-level heading, excluding descendant sections.
    public let directBodyRange: SourceRange?
    /// Whether this section has the documented contiguous root extraction contract.
    public var supportsExtraction: Bool { range != nil }
}

public struct DocumentSections: Sendable {
    /// Original bytes before the first top-level heading, including BOM.
    public let preamble: DocumentSelection
    /// Source-ordered headings with container-scoped relationships and explicit extraction support.
    public let sections: [DocumentSection]
}

extension DocumentServices {
    /// Top-level section spans are contiguous. Container headings are listed but
    /// extraction is explicitly unsupported; their bytes remain in the outer body.
    public func sections(control: DocumentServiceControl = .init()) -> DocumentServiceResult<DocumentSections> {
        run(control: control) { budget in
            budget.scope = wholeSource
            struct Heading { let node: Int; let parent: Int; let level: Int; let title: String; let parentHeading: Int? }
            var headings: [Heading] = [], stacks: [Int: [(Int, Int)]] = [:]
            try scan(budget: &budget) { node, parent, _, budget in
                guard case .heading(let level) = document.nodes[node].data, let parent else { return true }
                let text = try project(from: node, selected: selection([document.nodes[node].range]), policy: .semantic, budget: &budget)
                var stack = stacks[parent] ?? []
                while let last = stack.last, last.1 >= level { stack.removeLast() }
                try budget.emit()
                headings.append(Heading(node: node, parent: parent, level: level, title: text.text, parentHeading: stack.last?.0))
                stack.append((node, level)); stacks[parent] = stack
                return false
            }
            // Compute root ends in one level-stack pass. Container boundaries do
            // not terminate a root section, nor leak into another container.
            let roots = headings.indices.filter { headings[$0].parent == 0 }
            var ends: [Int: Int] = [:], directEnds: [Int: Int] = [:], stack: [Int] = []
            for (offset, position) in roots.enumerated() {
                try budget.step()
                let heading = headings[position]
                directEnds[position] = offset + 1 < roots.count ? document.nodes[headings[roots[offset + 1]].node].range.lowerBound : document.source.count
                while let prior = stack.last, headings[prior].level >= heading.level {
                    ends[prior] = document.nodes[heading.node].range.lowerBound; stack.removeLast()
                }
                stack.append(position)
            }
            var result: [DocumentSection] = []
            for (position, heading) in headings.enumerated() {
                try budget.step()
                let node = document.nodes[heading.node], supported = heading.parent == 0
                let end = ends[position] ?? document.source.count
                let directEnd = directEnds[position] ?? end
                result.append(DocumentSection(heading: handle(heading.node), container: handle(heading.parent),
                                              parentHeading: heading.parentHeading.map(handle), level: heading.level,
                                              title: heading.title, headingSource: selection([node.range]),
                                              range: supported ? SourceRange(node.range.lowerBound, end) : nil,
                                              bodyRange: supported ? SourceRange(min(node.range.upperBound, end), end) : nil,
                                              directBodyRange: supported ? SourceRange(min(node.range.upperBound, directEnd), directEnd) : nil))
            }
            let first = roots.first.map { document.nodes[headings[$0].node].range.lowerBound } ?? document.source.count
            return DocumentSections(preamble: selection([SourceRange(0, first)]), sections: result)
        }
    }

    public func source(of section: DocumentSection, includeHeading: Bool = true, includeSubsections: Bool = true,
                       control: DocumentServiceControl = .init()) -> DocumentServiceResult<DocumentSelection> {
        run(control: control) { budget in
            _ = try validate(section.heading)
            guard let whole = section.range, let body = section.bodyRange, let direct = section.directBodyRange else {
                throw DocumentServiceIssue("section.containerUnsupported", "Container headings do not have an independent contiguous extraction contract.", status: .unsupported)
            }
            try budget.emit()
            let lower = includeHeading ? whole.lowerBound : body.lowerBound
            let upper = includeSubsections ? whole.upperBound : direct.upperBound
            let selected = selection([SourceRange(min(lower, upper), upper)])
            budget.scope = selected
            return selected
        }
    }
}
