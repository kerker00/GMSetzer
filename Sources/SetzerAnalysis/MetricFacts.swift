import SetzerSyntax

/// A bounded shared prose/outline pass. Prefix sums and binary searches make
/// section queries independent of nested section depth and body size.
struct MetricFacts {
    struct Block { let node: Int; let range: SourceRange; let kind: NodeKind; let text: MetricText }
    struct Section {
        let heading: Int
        let level: Int
        let title: String
        let bodyStart: Int
        var end: Int
        let directEnd: Int
    }
    let blocks: [Block]
    let sections: [Section]
    private let words: [Int]
    private let content: [Int]
    private let contentStarts: [Int]

    init(_ facts: RecommendedFacts, isCancelled: @Sendable () -> Bool) throws {
        let document = facts.document
        let roots = (facts.nodes(.paragraph) + facts.nodes(.heading) + facts.nodes(.tableCell)).sorted {
            let a = document.nodes[$0].range.lowerBound, b = document.nodes[$1].range.lowerBound
            return a == b ? $0 < $1 : a < b
        }
        guard roots.count <= 100_000 else { throw LintUnsupportedSyntax(detail: "Metric block allowance reached.") }
        var blocks: [Block] = [], bytes = 0, words = [0]
        for root in roots {
            if isCancelled() { throw LintStop.cancelled }
            let node = document.nodes[root]
            // Before allocating a projection, bound its contributing source.
            let size = node.sourceSegments.reduce(0, { $0 + $1.count })
            guard size <= 1_000_000 - bytes else { throw LintUnsupportedSyntax(detail: "Combined metric projection allowance reached.") }
            let text = try MetricText.build(facts, node: root, isCancelled: isCancelled)
            bytes += max(size, text.text.utf8.count)
            guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Combined metric projection allowance reached.") }
            blocks.append(.init(node: root, range: node.range, kind: node.kind, text: text))
            words.append(words.last! + (node.kind == .heading ? 0 : text.words.count))
        }
        var sections: [Section] = [], stack: [Int] = []
        let headings = facts.nodes(.heading).sorted {
            let a = document.nodes[$0].range.lowerBound, b = document.nodes[$1].range.lowerBound
            return a == b ? $0 < $1 : a < b
        }
        for (index, heading) in headings.enumerated() {
            if isCancelled() { throw LintStop.cancelled }
            let node = document.nodes[heading]
            guard case .heading(let level) = node.data else { continue }
            while let prior = stack.last, sections[prior].level >= level {
                sections[prior].end = node.range.lowerBound; stack.removeLast()
            }
            let directEnd = index + 1 < headings.count ? document.nodes[headings[index + 1]].range.lowerBound : document.source.count
            sections.append(.init(heading: heading, level: level, title: facts.text(heading),
                                  bodyStart: min(node.range.upperBound, directEnd), end: document.source.count, directEnd: directEnd))
            stack.append(sections.count - 1)
        }
        var content = [0], starts: [Int] = []
        for index in facts.indices {
            if isCancelled() { throw LintStop.cancelled }
            let node = document.nodes[index]
            let contributes: Bool
            switch node.data {
            case .paragraph, .codeBlock, .table, .thematicBreak: contributes = true
            case .htmlBlock(let block): contributes = block.kind != .comment
            case .custom(_, let role, _): contributes = role == .block && node.kind != NodeKind("frontmatter.block")
            default: contributes = false
            }
            if contributes {
                guard starts.count < 100_000 else { throw LintUnsupportedSyntax(detail: "Metric body-block allowance reached.") }
                starts.append(node.range.lowerBound)
            }
        }
        starts.sort()
        for _ in starts { content.append(content.last! + 1) }
        self.blocks = blocks; self.sections = sections; self.words = words
        self.content = content; contentStarts = starts
    }

    static func lowerBound(_ values: [Int], _ value: Int) -> Int {
        var a = 0, b = values.count
        while a < b { let mid = (a + b) / 2; if values[mid] < value { a = mid + 1 } else { b = mid } }
        return a
    }
    func blockIndex(_ offset: Int) -> Int {
        var a = 0, b = blocks.count
        while a < b { let mid = (a + b) / 2; if blocks[mid].range.lowerBound < offset { a = mid + 1 } else { b = mid } }
        return a
    }
    func blockRange(_ section: Section, subsections: Bool = true) -> Range<Int> {
        blockIndex(section.bodyStart)..<blockIndex(subsections ? section.end : section.directEnd)
    }
    func wordCount(_ range: Range<Int>) -> Int { words[range.upperBound] - words[range.lowerBound] }
    func hasContent(_ section: Section, subsections: Bool) -> Bool {
        let a = Self.lowerBound(contentStarts, section.bodyStart)
        let b = Self.lowerBound(contentStarts, subsections ? section.end : section.directEnd)
        return content[b] > content[a]
    }
}

extension RecommendedFacts {
    func metricLexicon(_ name: String) throws -> [String] {
        guard !name.isEmpty else { return [] }
        guard let values = context.lexicons[name] else { throw LintUnsupportedSyntax(detail: "Missing named metric lexicon: " + name) }
        return values
    }
}
