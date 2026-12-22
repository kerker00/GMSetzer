#if GMSETZER_ANALYSIS_PROBE && GMSETZER_LINT_PROTOTYPE
import GMSetzer
import BenchmarkCorpus
import Testing
import Synchronization
@testable import SetzerAnalysis

@Suite(.serialized)
struct AnalysisPhaseProbeTests {
    @Test func batchedStreamCountersPreservePagesAndUncommittedRemainders() async throws {
        let doc = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 100_000))
        let input = NativeLintWorkload.snapshot(doc), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for bytes in [65_536, 0] {
            var options = LintPrototypeOptions(workers: 4)
            options.candidateLimit = 2; options.candidateBytes = bytes
            let result = try await LintAnalysisProbe.measureAsync(batchedStreams: true) {
                try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: options)
            }
            #expect(expected.firstDifference(from: .init(result.value)) == nil)
            #expect(!result.counts.keys.contains { $0.hasPrefix("sink-emit-inclusive:") })
            let emissions = result.counts.filter { $0.key.hasPrefix("stream-emit-inclusive:") }
            #expect(emissions.values.reduce(0, +) > 0)
            for (key, count) in emissions {
                let id = String(key.dropFirst("stream-emit-inclusive:".count))
                #expect(result.counts["stream-sink-inclusive:" + id] == count)
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
                #expect(result.counts["stream-diagnostic-build:" + id] == count)
                #expect(result.counts["stream-message-select:" + id] == count)
                #expect(result.counts["stream-finding-build:" + id] == count)
                #expect((result.counts["stream-fix-build:" + id] ?? 0) <= count)
#endif
            }
        }
        let plain = try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: LintPrototypeOptions(workers: 4))
        #expect(expected.firstDifference(from: .init(plain)) == nil)
    }
    @Test func phaseScopesPreserveCompleteReportsAndSeparateConcurrentCalls() async throws {
        let parser = try NativeLintWorkload.parser()
        let documents = (0..<8).map { parser.parse(NativeLintWorkload.document(minimumBytes: 1024) + "\n## Added \($0)\n\nwords words.\n") }
        let config = NativeLintWorkload.configuration().configuration
        let oracles = try documents.map { LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot($0), configuration: config)) }
        try await withThrowingTaskGroup(of: (Int, WorkspaceLintReport, [String:Int]).self) { group in
            for i in documents.indices {
                group.addTask {
                    let result = try await LintAnalysisProbe.measureAsync(batchedStreams: i.isMultiple(of: 2)) {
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
                if i.isMultiple(of: 2) { #expect(!counts.keys.contains { $0.hasPrefix("sink-emit-inclusive:") }) }
                else { #expect(!counts.keys.contains { $0.hasPrefix("stream-emit-inclusive:") }) }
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

#if GMSETZER_METRIC_FACTS_PROTOTYPE
    @Test func metricPreparationRecordsOnceAcrossFallbacksFailuresAndCacheHits() async throws {
        let doc = MarkdownParser().parse("word word.\n\nnext paragraph.\n")
        for workers in [1, 2, 4] {
            for enabled in [false, true] {
                for cancelled in [false, true] {
                    let facts = RecommendedFacts(document: doc, context: .init())
                    var options = LintPrototypeOptions(workers: workers)
                    options.metricFacts = enabled; options.metricMinimumRoots = 1
                    let result = await LintAnalysisProbe.measureAsync {
                        let first = try? await facts.metricsPrototype(options: options, isCancelled: { cancelled })
                        let second = try? await facts.metricsPrototype(options: options, isCancelled: { cancelled })
                        return first != nil && second != nil
                    }
                    #expect(result.value == !cancelled)
                    #expect(result.counts["facts-metrics"] == 1)
                }
            }
        }
    }
#endif

    @Test func namedWindowsAndChannelsPreserveReportsAndPairSuccessfulPages() async throws {
        let doc = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 100_000))
        let input = NativeLintWorkload.snapshot(doc), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        let result = try await LintAnalysisProbe.measureAsync {
            try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: LintPrototypeOptions(workers: 4))
        }
        #expect(expected.firstDifference(from: .init(result.value)) == nil)
        let windows = result.counts.filter { $0.key.hasPrefix("broad-window-first-rule-wall-inclusive:") }
        #expect(!windows.isEmpty)
        #expect(windows.values.reduce(0, +) == result.counts["broad-window-wall-inclusive"])
        let producers = result.counts.filter { $0.key.hasPrefix("rule-producer-wall-inclusive:") }
        #expect(!producers.isEmpty)
        let members = result.counts.filter { $0.key.hasPrefix("window-member:") }
        #expect(members.count == producers.count)
        #expect(members.values.allSatisfy { $0 == 1 })
        for (key, count) in producers {
            let id = String(key.dropFirst("rule-producer-wall-inclusive:".count))
            #expect(count == 1)
            #expect((result.counts["channel-send-inclusive:" + id] ?? 0) > 0)
            #expect(result.counts["channel-send-inclusive:" + id] == result.counts["channel-receive-inclusive:" + id])
        }
        #expect(result.counts["facts-metrics"] == 1)
        let commits = result.counts.filter { $0.key.hasPrefix("ordered-commit-inclusive:") }
        #expect(!commits.isEmpty)
        for (key, count) in commits {
            let id = String(key.dropFirst("ordered-commit-inclusive:".count))
            #expect(result.counts["page-translation-check-inclusive:" + id] == count)
        }
    }
}
#endif
