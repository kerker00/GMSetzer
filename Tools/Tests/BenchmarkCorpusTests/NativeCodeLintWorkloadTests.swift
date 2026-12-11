import BenchmarkCorpus
import GMSetzer
import Testing

struct NativeCodeLintWorkloadTests {
    @Test(arguments: [100_000, 1_000_000, 5_000_000])
    func allNativeRulesCompleteOnTheSeparateCodeScope(_ bytes: Int) throws {
        let input = NativeCodeLintWorkload.input(minimumBytes: bytes)
        #expect(input.source.utf8.count == [100_000: 100_048, 1_000_000: 1_000_036, 5_000_000: 5_000_032][bytes])
        #expect(input.source == NativeCodeLintWorkload.input(minimumBytes: bytes).source)
        #expect(input.source.utf8.count >= bytes && input.source.utf8.count < bytes + NativeCodeLintWorkload.codeLine.utf8.count)
        #expect(input.codePayloadBytes == input.codeLines * NativeCodeLintWorkload.codeLine.utf8.count)
        #expect(input.codePayloadBytes * 100 > input.source.utf8.count * 80)
        let document = try NativeLintWorkload.parser().parse(input.source)
        #expect(document.diagnostics.isEmpty && document.source == Array(input.source.utf8))
        let compiled = NativeLintWorkload.configuration()
        #expect(document.nodes.contains { $0.kind == .codeBlock && $0.range.count >= input.codePayloadBytes })
        #expect(compiled.issues.isEmpty)
        #expect(compiled.configuration.effectiveRules(for: NativeLintWorkload.key).count == 168)
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document), configuration: compiled.configuration)
        #expect(result.completeness == .complete)
        #expect(result.documents.count == 1)
        #expect(result.documents[0].report.skippedRules.isEmpty)
        #expect(result.documents[0].report.directiveIssues.isEmpty)
        #expect(result.documents[0].report.findings.count == 174)
        #expect(result.codedIssues.isEmpty && result.crossDocumentFindings.isEmpty)
        #expect(result.documents[0].report.findings.count < LintRunControl.defaultMaximumFindings)
    }
}
