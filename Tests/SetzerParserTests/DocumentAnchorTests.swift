import GMSetzer
import Testing

@Suite struct DocumentAnchorTests {
    @Test func nativeDuplicateHeadingsAndHTMLIDsCarrySourceLocations() throws {
        let source = "# Same\n\n# Same\n\n<a id=\"custom\"></a>\n\n# Explicit {#named}\n"
        let bytes = Array(source.utf8), document = MarkdownParser().parse(bytes: bytes)
        let anchors = try LintDocumentAnchors.collect(in: document)
        #expect(anchors.contains { $0.identifier == "same" })
        #expect(anchors.contains { $0.identifier == "same-1" })
        #expect(anchors.contains { $0.identifier == "custom" })
        #expect(anchors.contains { $0.identifier == "named" })
        for anchor in anchors { #expect(SourceIndex(bytes).utf16Range(for: anchor.source) != nil) }
    }
    @Test func sourceEntryAndCancellationLimitsRefuseInsteadOfReturningPrefixes() throws {
        let document = MarkdownParser().parse("# Heading\n")
        #expect(throws: (any Error).self) { try LintDocumentAnchors.collect(in: document, control: .init(maximumSourceBytes: 0)) }
        #expect(throws: (any Error).self) { try LintDocumentAnchors.collect(in: document, control: .init(maximumEntries: 0)) }
        #expect(throws: (any Error).self) { try LintDocumentAnchors.collect(in: document, control: .init(isCancelled: { true })) }
    }
}
