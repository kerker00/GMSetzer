import BenchmarkCorpus
import GMSetzer
import Testing

struct LintWorkloadTests {
    @Test(arguments: [100_000, 1_000_000, 5_000_000])
    func recommendedCoversTheWholeFrozenInput(_ bytes: Int) throws {
        let text = LintWorkload.document(minimumBytes: bytes)
        #expect(text == LintWorkload.document(minimumBytes: bytes))
        #expect(text.utf8.count == [100_000: 100_395, 1_000_000: 1_000_081, 5_000_000: 5_000_249][bytes])
        #expect(text.utf8.count >= bytes && text.utf8.count < bytes + 1024)
        let document = MarkdownParser(profile: .gfm).parse(text)
        #expect(document.source == Array(text.utf8) && document.diagnostics.isEmpty)
        let headings = DocumentIndex(document).outline().map(\.title)
        #expect(headings.count == Set(headings).count)
        let compiled = LintConfigurationCompiler.compile([.init(origin: "preflight", preset: .recommended)])
        #expect(compiled.issues.isEmpty)
        var context = LintContext()
        context.dialect = .gfm
        context.extensions = Set(Profile.gfm.extensions.map(\.identifier))
        let report = try LintAnalyzer.analyze(document, context: context, configuration: compiled.configuration)
        #expect(report.completeness == .complete && report.directiveIssues.isEmpty)
        #expect(!report.findings.isEmpty && report.findings.count < LintRunControl.defaultMaximumFindings)
        #expect(report.findings.count == [100_000: 1, 1_000_000: 18, 5_000_000: 91][bytes])
        #expect(report.findings.allSatisfy { $0.rule == .trailingSpaces && !$0.fixes.isEmpty })
        #expect(!context.extensions.contains("frontmatter") && !context.extensions.contains("footnotes"))
    }

    @Test func historicalMixedInputsKeepTheirByteSizes() {
        #expect([100_000, 1_000_000, 5_000_000].map { Corpus.document(bytes: $0).utf8.count }
            == [100_284, 1_000_100, 5_000_500])
    }
}
