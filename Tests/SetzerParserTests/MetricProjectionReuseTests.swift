import GMSetzer
import Testing
@testable import SetzerAnalysis

struct MetricProjectionReuseTests {
    private func facts(_ source: String) -> RecommendedFacts {
        RecommendedFacts(document: lintParser().parse(source), context: .init())
    }

    @Test func reusedProjectionPreservesDecodedTextAndProvenance() throws {
        let view = facts("Cafe&#769; **words** [label](/path) `opaque`\nnext 😀\n")
        let node = try #require(view.nodes(.paragraph).first)
        let direct = try MetricText.build(view, node: node, isCancelled: { false })
        let first = try view.metricText(node, isCancelled: { false })
        let second = try view.metricText(node, isCancelled: { false })
        #expect(first.text.utf8.elementsEqual("Cafe\u{301} words label \0 next 😀".utf8))
        #expect(first.text.utf8.elementsEqual(direct.text.utf8))
        #expect(second.words.map(\.text) == direct.words.map(\.text))
        #expect(second.units.map(\.range) == direct.units.map(\.range))
        #expect(second.units.map(\.exact) == direct.units.map(\.exact))
        #expect(second.characters == direct.characters && second.sentences == direct.sentences)
        #expect(throws: LintStop.self) { try view.metricText(node, isCancelled: { true }) }
        let other = facts("Different source\n")
        let otherNode = try #require(other.nodes(.paragraph).first)
        #expect(try other.metricText(otherNode, isCancelled: { false }).text == "Different source")
    }

    @Test func cacheAdmissionLimitNeverTruncatesAnalysis() throws {
        let view = facts((0..<4100).map { "Paragraph \($0).\n\n" }.joined())
        let nodes = view.nodes(.paragraph)
        #expect(nodes.count == 4100)
        for (index, node) in nodes.enumerated() {
            #expect(try view.metricText(node, isCancelled: { false }).text == "Paragraph \(index).")
        }
        let last = try #require(nodes.last)
        #expect(try view.metricText(last, isCancelled: { false }).text == "Paragraph 4099.")
    }
}
