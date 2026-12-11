import BenchmarkCorpus
import GMSetzer
import Testing

struct NativeLintWorkloadTests {
    @Test func explicitHostProfileSelectsEveryNativeRule() throws {
        let source = NativeLintWorkload.document(minimumBytes: 1024)
        #expect(source == NativeLintWorkload.document(minimumBytes: 1024))
        #expect(source.utf8.allSatisfy { $0 < 128 })
        let document = try NativeLintWorkload.parser().parse(source)
        #expect(document.diagnostics.isEmpty && document.tokens?.isEmpty == false)
        let compiled = NativeLintWorkload.configuration()
        #expect(compiled.issues.isEmpty)
        #expect(compiled.configuration.effectiveRules(for: NativeLintWorkload.key).count == 168)
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document), configuration: compiled.configuration)
        #expect(result.completeness == .complete)
        #expect(result.documents[0].report.skippedRules.isEmpty)
        #expect(!result.documents[0].report.findings.isEmpty)
    }
    @Test func unsupportedFootnoteProjectionStaysAnExplicitControl() throws {
        let document = try NativeLintWorkload.parser().parse(NativeLintWorkload.footnoteControl())
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document),
            configuration: NativeLintWorkload.configuration().configuration)
        #expect(result.completeness == .incompleteContext)
        #expect(result.documents[0].report.skippedRules.contains { $0.rule == .paragraphIndentation && $0.reason == .unsupportedSyntax })
        #expect(result.documents[0].report.skippedRules.contains { $0.rule == .unusedSuppression && $0.reason == .incompleteRun })
    }

    @Test(arguments: [100_000, 1_000_000, 5_000_000])
    func combinedSizesRetainTheirActualCoverage(_ bytes: Int) throws {
        let source = NativeLintWorkload.document(minimumBytes: bytes)
        #expect(source.utf8.count == [100_000: 100_324, 1_000_000: 1_000_130, 5_000_000: 5_000_167][bytes])
        let document = try NativeLintWorkload.parser().parse(source)
        #expect(document.diagnostics.isEmpty && document.source == Array(source.utf8))
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document),
            configuration: NativeLintWorkload.configuration().configuration)
        let report = result.documents[0].report
        #expect(report.findings.count == [100_000: 995, 1_000_000: 9739, 5_000_000: 10_000][bytes])
        if bytes < 5_000_000 {
            #expect(result.completeness == .complete && report.skippedRules.isEmpty)
        } else {
            #expect(result.completeness == .findingLimitReached)
            #expect(report.skippedRules.contains { $0.rule == .crossFileDuplicateContent && $0.reason == .unsupportedSyntax })
            #expect(report.skippedRules.contains { $0.rule == .documentSchema && $0.reason == .unsupportedSyntax })
            #expect(report.skippedRules.contains { $0.rule == .emptySection && $0.reason == .unsupportedSyntax })
            #expect(report.skippedRules.contains { $0.rule == .unusedSuppression && $0.reason == .incompleteRun })
        }
    }

}
