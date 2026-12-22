import GMSetzer
import Testing
@testable import SetzerAnalysis

struct LineLookupTests {
    @Test func mixedLineEndingsUseOriginalByteOffsets() {
        let facts = RecommendedFacts(document: lintParser().parse("é\r\nb\rc\n"), context: .init())
        let cases: [(offsets: [Int], start: Int, end: Int, next: Int)] = [
            ([-1, 0, 1, 2, 3], 0, 2, 4),
            ([4, 5], 4, 5, 6),
            ([6, 7], 6, 7, 8),
            ([8, 9], 8, 8, 8),
        ]
        for item in cases {
            for offset in item.offsets {
                let line = facts.line(containing: offset)
                #expect(line.start == item.start)
                #expect(line.end == item.end)
                #expect(line.next == item.next)
            }
        }
    }

    @Test func emptyAndUnterminatedDocumentsKeepTheirFinalLine() {
        for source in ["", "abc"] {
            let facts = RecommendedFacts(document: lintParser().parse(source), context: .init())
            for offset in [-1, 0, source.utf8.count, source.utf8.count + 1] {
                let line = facts.line(containing: offset)
                #expect(line.start == 0)
                #expect(line.end == source.utf8.count)
                #expect(line.next == source.utf8.count)
            }
        }
    }

    @Test func ownedLineViewsAndOtherDocumentsCannotChangeTheLookup() {
        let facts = RecommendedFacts(document: lintParser().parse("a\nb"), context: .init())
        var owned = facts.lines
        owned.removeAll()
        let other = RecommendedFacts(document: lintParser().parse("different"), context: .init())
        #expect(other.line(containing: 2).start == 0)
        #expect(facts.line(containing: 2).start == 2)
        #expect(facts.line(containing: 2).end == 3)
        #expect(facts.lines.count == 2)
    }
}
