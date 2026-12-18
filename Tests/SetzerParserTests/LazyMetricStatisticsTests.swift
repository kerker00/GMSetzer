import GMSetzer
import Testing
@testable import SetzerAnalysis

struct LazyMetricStatisticsTests {
    @Test func derivedValuesKeepUnicodeAndDecimalSemanticsAcrossCopies() throws {
        let document = lintParser().parse("é e\u{301} can't 3.14! 次？")
        let facts = RecommendedFacts(document: document, context: .init())
        let node = try #require(facts.nodes(.paragraph).first)
        let spelling = try facts.metricProjection(node, isCancelled: { false })
        let projection = try facts.metricText(node, isCancelled: { false })
        spelling.units.withUnsafeBufferPointer { first in
            projection.units.withUnsafeBufferPointer { second in
                #expect(first.baseAddress == second.baseAddress)
            }
        }
        #expect(projection.text == "é e\u{301} can't 3.14! 次？")
        let copy = projection
        #expect(copy.sentences == 2)
        #expect(projection.words.map(\.text) == ["é", "e\u{301}", "can't", "3", "14", "次"])
        let words = projection.words, copiedWords = copy.words
        words.withUnsafeBufferPointer { first in
            copiedWords.withUnsafeBufferPointer { second in
                #expect(first.baseAddress == second.baseAddress)
            }
        }
        #expect(projection.sentences == copy.sentences)
        let simple = lintParser().parse("e\u{301} 😀")
        let simpleFacts = RecommendedFacts(document: simple, context: .init())
        let simpleNode = try #require(simpleFacts.nodes(.paragraph).first)
        let value = try simpleFacts.metricText(simpleNode, isCancelled: { false })
        #expect(value.characters == 3 && value.words.count == 1 && value.sentences == 1)
    }
}
