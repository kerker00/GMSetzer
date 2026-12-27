import GMSetzer
import Testing

struct DestinationCompletionContextTests {
    private func context(_ text: String) throws -> MarkdownDestinationCompletionContext? {
        let bytes = Array(text.utf8), document = MarkdownParser(collectSyntaxDetails: true).parse(bytes: bytes)
        return try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: bytes.count)
    }
    @Test func incompleteInlineAngleImageAndContainerContextsRemainSourceBound() throws {
        for text in ["[x](b", "[x](<b", "![x](b", "> [x](b"] {
            let value = try #require(try context(text))
            #expect(value.isIncomplete && value.destination == "b")
            #expect(Array(text.utf8)[value.range.lowerBound..<value.range.upperBound].elementsEqual("b".utf8))
        }
        let document = MarkdownParser(collectSyntaxDetails: true).parse("[x](#here)\n")
        let complete = try #require(try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: 6))
        #expect(!complete.isIncomplete && complete.destination == "#here")
    }
    @Test func codeHTMLAndEscapedSyntaxNeverGainDestinationCompletions() throws {
        for text in ["`[x](b`", "```\n[x](b", "<script>\n[x](b", "\\[x](b", "ordinary text", "[x][missing"] {
            #expect(try context(text) == nil)
        }
    }
    @Test func invalidPositionsCancellationAndAdmissionBoundsRefuse() throws {
        let document = MarkdownParser(collectSyntaxDetails: true).parse("😀 [x](b")
        #expect(throws: DestinationCompletionContextError.self) { try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: 1) }
        #expect(throws: DestinationCompletionContextError.self) { try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: document.source.count, control: .init(isCancelled: { true })) }
        #expect(throws: DestinationCompletionContextError.self) { try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: document.source.count, control: .init(maximumSourceBytes: document.source.count)) }
        #expect(try MarkdownDestinationCompletion.context(in: document, atUTF8Offset: document.source.count,
            control: .init(maximumSourceBytes: document.source.count + 1))?.destination == "b")
    }
    @Test func replacementSpellingRetainsLiteralEntitiesAndDelimiters() throws {
        let destination = "a(b).md?x=1&literal=&amp;#h"
        let spelling = try MarkdownDestinationCompletion.sourceSpelling(for: destination)
        for source in ["[x](" + spelling + ")", "[x](<" + spelling + ">)"] {
            #expect(MarkdownParser().parse(source).nodes.contains { if case .link(let d, _) = $0.data { return d == destination }; return false })
        }
        #expect(try MarkdownDestinationCompletion.sourceSpelling(for: "a", maximumOutputBytes: 1) == "a")
        #expect(throws: DestinationCompletionContextError.self) { try MarkdownDestinationCompletion.sourceSpelling(for: "a", maximumOutputBytes: 0) }
        #expect(throws: DestinationCompletionContextError.self) { try MarkdownDestinationCompletion.sourceSpelling(for: "a b") }
    }
}
