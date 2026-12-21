import SetzerSyntax

/// A bounded shared prose/outline pass. Prefix sums and binary searches make
/// section queries independent of nested section depth and body size.
struct MetricFacts: Sendable {
    struct Block: Sendable { let node: Int; let range: SourceRange; let kind: NodeKind; let text: MetricText }
    typealias Section = MetricSectionFacts.Section
    let blocks: [Block]
    let sections: [Section]
    private let words: [Int]

#if GMSETZER_METRIC_FACTS_PROTOTYPE
    init(prototypeBlocks: [Block], structure: MetricSectionFacts) {
        blocks = prototypeBlocks; sections = structure.sections
        var prefix = [0]
        prefix.reserveCapacity(prototypeBlocks.count + 1)
        for block in prototypeBlocks {
            prefix.append(prefix.last! + (block.kind == .heading ? 0 : block.text.words.count))
        }
        words = prefix
    }
#endif

    init(_ facts: RecommendedFacts, isCancelled: @escaping @Sendable () -> Bool) throws {
        let document = facts.document
        let roots = (facts.nodes(.paragraph) + facts.nodes(.heading) + facts.nodes(.tableCell)).sorted {
            let a = document.nodeRange(at: $0).lowerBound, b = document.nodeRange(at: $1).lowerBound
            return a == b ? $0 < $1 : a < b
        }
        guard roots.count <= 100_000 else { throw LintUnsupportedSyntax(.metricBlockLimit) }
        var blocks: [Block] = [], bytes = 0, words = [0]
        for root in roots {
            if isCancelled() { throw LintStop.cancelled }
            let node = document.nodes[root]
            // Before allocating a projection, bound its contributing source.
            let size = node.sourceSegments.reduce(0, { $0 + $1.count })
            guard size <= 1_000_000 - bytes else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
            let text = try facts.metricText(root, isCancelled: isCancelled)
            bytes += max(size, text.text.utf8.count)
            guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
            blocks.append(.init(node: root, range: node.range, kind: node.kind, text: text))
            words.append(words.last! + (node.kind == .heading ? 0 : text.words.count))
        }
        let structure = try facts.metricSections(isCancelled: isCancelled)
        self.blocks = blocks; self.sections = structure.sections; self.words = words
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
}

extension RecommendedFacts {
    func metricLexicon(_ name: String) throws -> [String] {
        guard !name.isEmpty else { return [] }
        guard let values = context.lexicons[name] else { throw LintUnsupportedSyntax(.missingMetricLexicon, arguments: ["name": .string(name)]) }
        return values
    }
}
