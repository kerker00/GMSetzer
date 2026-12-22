import GMSetzer
import Testing
@testable import SetzerAnalysis

struct DocumentProjectionServiceTests {
    @Test func semanticProjectionDecodesTextAndPreservesRunProvenance() throws {
        let document = MarkdownParser(profile: .gfm).parse("# A &amp; `code` ![alt](img)\n\nText\\* x  \nline.\n")
        let services = DocumentServices(document), result = services.text()
        #expect(result.isComplete)
        let projection = try #require(result.value)
        #expect(projection.text == "A & code alt\nText* x line.")
        #expect(projection.runs.contains { $0.text.contains("&") && !$0.isExact && !$0.sourceRanges.isEmpty })
        #expect(projection.runs.contains { $0.text == "\n" && $0.isSynthetic && $0.sourceRanges.isEmpty })
        for run in projection.runs where run.isExact {
            let raw = run.sourceRanges.flatMap { Array(document.source[$0.lowerBound..<$0.upperBound]) }
            #expect(raw == Array(run.text.utf8))
        }
        #expect(projection.runs.map(\.text).joined() == projection.text)
    }

    @Test func explicitPoliciesKeepExcludedWordsApartAndSelectSectionBodies() throws {
        let services = DocumentServices(MarkdownParser().parse("# H\n\nabc`secret`def ![hidden](x) <b>visible</b>\n\n```txt\nopaque\n```\n"))
        let prose = try #require(services.text(policy: .prose).value)
        #expect(prose.text.contains("abc def"))
        #expect(!prose.text.contains("secret"))
        #expect(!prose.text.contains("hidden"))
        #expect(!prose.text.contains("opaque"))
        let section = try #require(services.sections().value?.sections.first)
        let body = try #require(services.source(of: section, includeHeading: false).value)
        #expect(try #require(services.text(in: body).value).text.hasPrefix("abcsecretdef"))
        let code = try #require(services.text(policy: .init(includeHeadings: false, includeCodeBlocks: true)).value)
        #expect(!code.text.hasPrefix("H"))
        #expect(code.text.contains("\nopaque\n"))
    }

    @Test func malformedUTF8CombiningMarksAndMetricsUseExplicitNativePolicy() throws {
        let document = MarkdownParser().parse(bytes: Array("can't l’été café 42 _x 2.5 end! e\u{301} ".utf8) + [0xff])
        let projection = try #require(DocumentServices(document).text(policy: .prose).value)
        #expect(projection.text.hasSuffix("�"))
        let result = DocumentMetrics.measure(projection, wordsPerMinute: 60)
        let metrics = try #require(result.value)
        #expect(result.isComplete)
        #expect(metrics.words == 9)
        #expect(metrics.sentences == 2)
        #expect(metrics.readingSecondsEstimate == 9)
        #expect(metrics.unicodeScalars > metrics.graphemeClusters)
        #expect(metrics.countingPolicy == "gmsetzer.metric-words.v1")
        let facts = RecommendedFacts(document: document, context: .init())
        let paragraph = try #require(document.children(of: 0).first)
        let native = try MetricText.build(facts, node: paragraph, isCancelled: { false })
        #expect(metrics.words == native.words.count)
        #expect(metrics.sentences == native.sentences)
    }

    @Test func projectionAndMetricsCarryDiagnosticsAndCheckLimits() throws {
        let services = DocumentServices(MarkdownParser().parse(String(repeating: "> ", count: 260) + "x"))
        let incomplete = services.text()
        #expect(incomplete.status == .incompleteParse)
        let projection = try #require(incomplete.value)
        #expect(DocumentMetrics.measure(projection).status == .incompleteParse)
        let normal = DocumentServices(MarkdownParser().parse("one two"))
        #expect(normal.text(control: .init(maximumOutputBytes: 1)).status == .limited)
        let value = try #require(normal.text().value)
        #expect(DocumentMetrics.measure(value, control: .init(maximumEntries: 1)).status == .limited)
        #expect(DocumentMetrics.measure(value, control: .init(isCancelled: { true })).status == .cancelled)
        #expect(DocumentMetrics.measure(value, wordsPerMinute: 0).status == .unsupported)
        #expect(DocumentMetrics.measure(value, control: .init(maximumWork: 0)).value == nil)
    }
}
