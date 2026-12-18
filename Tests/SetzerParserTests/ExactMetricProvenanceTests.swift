import GMSetzer
import Testing
@testable import SetzerAnalysis

struct ExactMetricProvenanceTests {
    @Test func exactLeavesKeepUnicodeWidthsAndNonzeroSourceOffsets() throws {
        let prefix = "Intro.\n\n", body = "Cafe\u{301} é 😀 plain"
        let document = lintParser().parse(prefix + body)
        let facts = RecommendedFacts(document: document, context: .init())
        let node = try #require(facts.nodes(.paragraph).last)
        let value = try MetricText.build(facts, node: node, isCancelled: { false })
        #expect(value.text.utf8.elementsEqual(body.utf8))
        #expect(value.characters == body.count && value.units.count == body.unicodeScalars.count)
        var offset = prefix.utf8.count
        for (unit, scalar) in zip(value.units, body.unicodeScalars) {
            let end = offset + scalar.utf8.count
            #expect(unit.scalar == scalar && unit.range == SourceRange(offset, end) && unit.exact)
            offset = end
        }
        #expect(value.literalRange(0, value.units.count, source: document.source) == SourceRange(prefix.utf8.count, offset))
    }

    @Test func changedSpellingsAndInvalidRawBytesKeepFallbackProvenance() throws {
        let source = Array("A&amp;B".utf8), range = SourceRange(0, source.count)
        let document = try Document(source: source, nodes: [
            Node(data: .document, range: range, firstChild: 1),
            Node(data: .paragraph, range: range, firstChild: 2),
            Node(data: .text("A&B"), range: range)])
        let facts = RecommendedFacts(document: document, context: .init())
        let decoded = try MetricText.build(facts, node: 1, isCancelled: { false })
        #expect(decoded.text == "A&B" && decoded.units.count == 3)
        #expect(decoded.units.allSatisfy { !$0.exact && $0.range == range })
        #expect(decoded.literalRange(0, decoded.units.count, source: source) == nil)
        let raw = try MetricText.build(facts, node: 1, raw: true, isCancelled: { false })
        #expect(raw.text.utf8.elementsEqual(source) && raw.units.allSatisfy(\.exact))
        #expect(raw.literalRange(0, raw.units.count, source: source) == range)

        let invalid = lintParser().parse(bytes: [0x61, 0xF0, 0x9F, 0x62])
        let invalidFacts = RecommendedFacts(document: invalid, context: .init())
        let node = try #require(invalidFacts.nodes(.paragraph).first)
        let repaired = try MetricText.build(invalidFacts, node: node, raw: true, isCancelled: { false })
        #expect(repaired.text == "a\u{FFFD}b")
        #expect(repaired.units.map(\.range) == [SourceRange(0, 1), SourceRange(1, 3), SourceRange(3, 4)])
        #expect(repaired.units.map(\.exact) == [true, false, true])
    }
}
