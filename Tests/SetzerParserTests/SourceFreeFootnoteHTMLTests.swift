import GMSetzer
import SetzerExtensionsHTML
import Testing

struct SourceFreeFootnoteHTMLTests {
    @Test(arguments: ["copy", "headings", "destinations", "combination"])
    func transformedReferencesKeepNumbersUniqueIDsAndBacklinks(operation: String) throws {
        let source = "A[^a] twice[^a] and B[^b].\n\n[^a]: First.\n\n[^b]: Second.\n"
        let original = FootnoteTests.parser().parse(source)
        let input = DocumentServices(original), transformer = DocumentTransformer()
        let document: Document
        switch operation {
        case "copy": document = try #require(transformer.copy(input).value).document
        case "headings": document = try #require(transformer.adjustHeadings(input, using: .shift(by: 1)).value).document
        case "destinations": document = try #require(transformer.mapDestinations(input) { _ in .keep }.value).document
        default: document = try #require(transformer.combine([.init(input)]).value).document
        }
        #expect(document.source.isEmpty && document.nodes.allSatisfy { $0.range == SourceRange(0, 0) })
        let expected = GMSetzer.FootnotesHTMLRenderer().render(original)
        // Independent expected targets/IDs: wrapper equality alone could hide a shared bug.
        for (number, occurrence) in [(1, 1), (1, 2), (2, 1)] {
            let id = "fn-ref-\(number)-\(occurrence)"
            #expect(expected.contains("href=\"#fn-note-\(number)\" id=\"\(id)\" data-footnote-ref=\"\">\(number)</a>"))
            #expect(expected.components(separatedBy: "id=\"\(id)\"").count == 2)
            #expect(expected.contains("href=\"#\(id)\" data-footnote-backref"))
        }
        try checkBothAPIs(document, expected: expected)
    }

    @Test func sourceFreeCalloutTitlesAndCyclicNoteBodiesShareNodeIdentity() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let original = parser.parse("> [!note]- Title[^a]\n> Body[^b] again[^a].\n\n[^a]: Alpha[^b].\n\n[^b]: Beta[^a].\n")
        let document = try #require(DocumentTransformer().copy(DocumentServices(original)).value).document
        let renderer = GMSetzer.AdmonitionHTML.renderer()
        let expected = GMSetzer.FootnotesHTMLRenderer(renderer: renderer).render(original)
        #expect(expected.contains("Title<sup>"))
        #expect(expected.contains("id=\"fn-ref-1-3\""))
        #expect(expected.contains("id=\"fn-ref-2-2\""))
        try checkBothAPIs(document, renderer: renderer, expected: expected)
    }

    @Test func unboundCallsKeepFallbackWithoutInvokingReplacedCallerHooks() throws {
        var builder = GeneratedDocumentBuilder()
        let paragraph = try builder.append(.paragraph)
        try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline,
                                   attributes: ["label": .string("missing")]), to: paragraph, fallbackLiteral: "<missing>")
        let definition = try builder.append(.custom(kind: Footnotes.definitionKind, role: .block,
                                                    attributes: ["label": .string("uncited")]))
        let body = try builder.append(.paragraph, to: definition)
        try builder.append(.text("Uncited note"), to: body)
        let renderer = HTMLRenderer(hooks: [
            Footnotes.referenceKind: { _, _ in .replace("WRONG plain call") },
            Footnotes.definitionKind: { _, _ in .replace("WRONG plain definition") },
        ], contextualHooks: [
            Footnotes.referenceKind: { _ in .replace("WRONG contextual call") },
            Footnotes.definitionKind: { _ in .replace("WRONG contextual definition") },
        ])
        try checkBothAPIs(try builder.build(), renderer: renderer, expected: "<p>&lt;missing&gt;</p>\n")
        try checkBothAPIs(try GeneratedDocumentBuilder().build(), expected: "")
    }

    private func checkBothAPIs(_ document: Document, renderer: HTMLRenderer = HTMLRenderer(), expected: String) throws {
        let old = GMSetzer.FootnotesHTMLRenderer(renderer: renderer)
        let direct = SetzerExtensionsHTML.FootnotesHTMLRenderer(renderer: renderer)
        #expect(old.render(document) == expected)
        #expect(direct.render(document) == expected)
        for plan in [try old.prepare(document, maximumSourceBytesPerGroup: 1),
                     try direct.prepare(document, maximumSourceBytesPerGroup: 1)] {
            // Pull in reverse order, including the appendix first, then assemble in document order.
            var groups: [Int: String] = [:]
            for group in plan.groups.reversed() { groups[group.ordinal] = try plan.renderGroup(at: group.ordinal) }
            #expect(plan.groups.map { groups[$0.ordinal]! }.joined() == expected)
        }
    }
}
