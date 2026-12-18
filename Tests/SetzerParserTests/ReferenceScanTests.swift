import GMSetzer
import Testing
@testable import SetzerAnalysis

struct ReferenceScanTests {
    @Test func referenceCandidatesSurviveAlternatingProtectedAndResolvedRanges() {
        let pieces = (0..<24).map { index in
            "`[code]` [outer ![image][pic]](/url) <span data-x='[html]'> [shown\(index)][missing\(index)] </span>"
        }
        let source = "α " + pieces.joined(separator: " ") + "\n\n[pic]: /image\n"
        let document = lintParser().parse(source)
        let facts = RecommendedFacts(document: document, context: .init())
        for references in [facts.references, facts.markdownlintReferences] {
            #expect(references.candidates.map(\.spelling) == (0..<24).map { "missing\($0)" })
            #expect(references.candidates.map { candidate in
                String(decoding: document.source[candidate.range.lowerBound..<candidate.range.upperBound], as: UTF8.self)
            } == (0..<24).map { "[shown\($0)][missing\($0)]" })
            #expect(references.used.count == 1)
            #expect(references.definitions.map(\.spelling) == ["pic"])
        }
    }
}
