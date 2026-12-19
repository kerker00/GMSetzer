#if GMSETZER_ANALYSIS_PROBE && GMSETZER_LINT_PROTOTYPE
import GMSetzer
import BenchmarkCorpus
import Testing
import Synchronization
@testable import SetzerAnalysis

struct AnalysisPhaseProbeTests {
    @Test func phaseScopesPreserveCompleteReportsAndSeparateConcurrentCalls() async throws {
        let parser = try NativeLintWorkload.parser()
        let documents = (0..<8).map { parser.parse(NativeLintWorkload.document(minimumBytes: 1024) + "\n## Added \($0)\n\nwords words.\n") }
        let config = NativeLintWorkload.configuration().configuration
        let oracles = try documents.map { LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot($0), configuration: config)) }
        try await withThrowingTaskGroup(of: (Int, WorkspaceLintReport, [String:Int]).self) { group in
            for i in documents.indices {
                group.addTask {
                    let result = try await LintAnalysisProbe.measureAsync {
                        try await LintWorkspaceAnalyzer.prototype(NativeLintWorkload.snapshot(documents[i]), configuration: config,
                            options: LintPrototypeOptions(workers: 4, minimumParallelBytes: i.isMultiple(of: 2) ? 0 : Int.max))
                    }
                    return (i,result.value,result.counts)
                }
            }
            for try await (i, report, counts) in group {
                #expect(oracles[i].firstDifference(from: .init(report)) == nil)
                #expect(counts["workspace-indexing"] == 1)
                #expect(counts["document-total-inclusive"] == 1)
                #expect(counts["report-validation"] == 1)
            }
        }
    }
    @Test func nilRecorderAndExplicitSerialProbeKeepCancellationObserverCalls() throws {
        let doc = MarkdownParser().parse("word   \n")
        let config = LintConfigurationCompiler.compile([.init(origin:"probe", assignments:[.init(selector:LintRuleID.trailingSpaces.rawValue, setting:.init(enabled:true))])]).configuration
        let plainCalls = Mutex(0), measuredCalls = Mutex(0)
        var plainControl = LintRunControl(), measuredControl = LintRunControl()
        plainControl.isCancelled = { plainCalls.withLock { $0 += 1 }; return false }
        measuredControl.isCancelled = { measuredCalls.withLock { $0 += 1 }; return false }
        let plain = try LintAnalyzer.analyze(doc, configuration:config, control:plainControl)
        let measured = try LintAnalysisProbe.measure { try LintAnalyzer.analyze(doc, configuration:config, control:measuredControl) }
        #expect(plainCalls.withLock { $0 } == measuredCalls.withLock { $0 })
        #expect(LintReportSnapshot(plain).firstDifference(from:.init(measured.value)) == nil)
        #expect(measured.counts["document-total-inclusive"] == 1)
        #expect(measured.counts["report-validation"] == 1)
        let again = try LintAnalysisProbe.measure { try LintAnalyzer.analyze(doc, configuration:config) }
        #expect(again.counts == measured.counts)
    }
}
#endif
