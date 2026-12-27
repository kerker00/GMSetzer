import GMSetzer
import Testing

struct FootnoteOccurrenceTests {
    private func spelling(_ ranges: [SourceRange], in document: Document) -> [String] {
        ranges.map { String(decoding: document.source[$0.lowerBound..<$0.upperBound], as: UTF8.self) }
    }

    @Test func nativeBindingIncludesUnusedAndDuplicateDefinitions() throws {
        let document = FootnoteTests.parser().parse("Use[^STRASSE] again[^straße].\n\n[^straße]: first\n[^STRASSE]: duplicate\n[^unused]: hidden\n")
        let facts = try Footnotes.occurrences(in: document)
        #expect(facts.count == 5)
        #expect(facts.filter(\.isDefinition).count == 3)
        #expect(facts.prefix(4).map(\.key).allSatisfy { $0 == Array("strasse".utf8) })
        let native = try #require(Footnotes.Index(document).notes.first)
        #expect(facts.prefix(4).allSatisfy { $0.definition == document.nodes[native.definition].range })
        #expect(facts.last?.definition == facts.last?.source)
        #expect(spelling(facts[0].labelRanges, in: document) == ["STRASSE"])
    }

    @Test func containersCRLFAndEscapedLabelsKeepOriginalByteComponents() throws {
        let document = FootnoteTests.parser().parse("> [^a\\]😀]: body\r\n>     continued\r\n\r\n- use[^a\\]😀]\r\n")
        let facts = try Footnotes.occurrences(in: document)
        #expect(facts.count == 2)
        #expect(facts[0].labelRanges == [SourceRange(4, 11)])
        #expect(facts.allSatisfy { spelling($0.labelRanges, in: document) == ["a\\]😀"] })
        #expect(facts[1].definition == facts[0].source)
        #expect(facts[0].key == facts[1].key)
    }

    @Test func opaqueEntitiesAndUnicodeNormalizationFollowTheNativeParser() throws {
        let document = FootnoteTests.parser().parse("[^a&b] [^a&amp;b] [^é] [^é]\n\n[^a&amp;b]: entity\n[^é]: accent\n")
        let facts = try Footnotes.occurrences(in: document)
        #expect(facts.count == 4)
        #expect(facts.filter { !$0.isDefinition }.map { spelling($0.labelRanges, in: document) } == [["a&amp;b"], ["é"]])
    }

    @Test func optInCodeAndUnresolvedSyntaxDoNotProduceFootnoteFacts() throws {
        let source = "`[^a]` \\[^a] [^missing]\n\n```\n[^a]\n```\n\n[^a]: body\n"
        let native = FootnoteTests.parser().parse(source)
        #expect(try Footnotes.occurrences(in: native).count == 1)
        let plain = MarkdownParser(collectSyntaxDetails: true).parse(source)
        #expect(try Footnotes.occurrences(in: plain).isEmpty)
    }

    private func expectStatus(_ document: Document, _ status: DocumentServiceStatus,
                              control: DocumentServiceControl = .init()) {
        do { _ = try Footnotes.occurrences(in: document, control: control); Issue.record("Expected refusal: \(status.rawValue)") }
        catch let issue as DocumentServiceIssue { #expect(issue.status == status) }
        catch { Issue.record("Unexpected error: \(error)") }
    }

    @Test func absentSourceDetailsAndEveryCallerBudgetRefuseWithoutPartialResults() {
        let document = FootnoteTests.parser().parse("Use[^a].\n\n[^a]: note\n")
        expectStatus(FootnoteTests.parser(collect: false).parse("[^a]: note\n"), .unsupported)
        for control in [DocumentServiceControl(maximumSourceBytes: 0), .init(maximumVisitedNodes: 0),
                        .init(maximumEntries: 0), .init(maximumOutputBytes: 0), .init(maximumWork: 0)] {
            expectStatus(document, .limited, control: control)
        }
        expectStatus(document, .cancelled, control: .init(isCancelled: { true }))
    }

    @Test func incompleteParsingAndMissingExactComponentsAreExplicitRefusals() throws {
        let document = FootnoteTests.parser().parse("Use[^a].\n\n[^a]: note\n")
        let noComponents = try Document(source: document.source, nodes: document.nodes, tokens: [])
        expectStatus(noComponents, .unsupported)
        let incomplete = try Document(source: document.source, nodes: document.nodes,
            diagnostics: [.init(.nestingLimitExceeded(4), range: SourceRange(0, 0))], tokens: document.tokens)
        expectStatus(incomplete, .incompleteParse)
    }

    @Test func occurrenceAdmissionCapIsIndependentOfLargeCallerBudgets() {
        let source = String(repeating: "[^a] ", count: 4096) + "\n\n[^a]: body\n"
        expectStatus(FootnoteTests.parser().parse(source), .limited)
    }
}
