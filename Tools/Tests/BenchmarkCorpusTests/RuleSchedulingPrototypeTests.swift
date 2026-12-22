#if GMSETZER_RULE_SCHEDULING_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Testing
@testable import SetzerAnalysis

@Suite(.serialized)
struct RuleSchedulingPrototypeTests {
    @Test func fullNativeReportsMatchBothSchedulersAcrossWorkerCounts() async throws {
        let document = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 1_000_000))
        let input = NativeLintWorkload.snapshot(document), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for workers in [1, 2, 4] {
            for shared in [false, true] {
                var options = LintPrototypeOptions(workers: workers)
                options.dynamicScheduling = shared; options.schedulingSeed = 17
                let report = try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: options)
                #expect(expected.firstDifference(from: .init(report)) == nil)
                #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
            }
        }
    }

    @Test func mixedPagedJobsFinishExactlyOnceInLogicalOrder() async throws {
        let document = MarkdownParser(profile: .gfm).parse(String(repeating:
            "word word word.  \nnext line\nmore words.\n\n~~change~~ and **bold**.\n\n", count: 40))
        let config = NativeLintWorkload.configuration(rules: [
            .flavorCompatibility, .lineContinuationBreak, .hardBreakSpaces,
            .paragraphStructure, .wordRepetition, .paragraphConciseness,
            .paragraphReadability, .multipleBlankLines, .multipleConsecutiveSpaces,
            .finalNewline, .hardTabs, .headingIncrement, .trailingSpaces,
            .blankLinesAroundParagraphs, .paragraphIndentation, .emptySection]).configuration
        let jobs = config.effectiveRules(for: nil).map { setting in
            LintBroadJob(rule: LintRuleCatalog.builtIn.rule(for: setting.id)! as! RecommendedRule, setting: setting)
        }
        let facts = RecommendedFacts(document: document, context: .init())
        var prepared = facts.preparePrototype()
        facts.seedPrototype(&prepared, jobs: jobs, isCancelled: { false })
        for workers in [1, 2, 4] {
            for bytes in [1, 64 << 10] {
                for shared in [false, true] {
                    var options = LintPrototypeOptions(workers: workers)
                    options.dynamicScheduling = shared; options.candidateLimit = 1
                    options.candidateBytes = bytes; options.schedulingSeed = 17
                    var finished: [LintRuleID] = [], pageIDs: [LintRuleID] = []
                    try await LintBroadPrototype.run(jobs, prepared: prepared, options: options, isCancelled: { false }) { job, page in
                        #expect(page.outcome.findings.count <= 1)
                        pageIDs.append(job.setting.id)
                        if page.finished { finished.append(job.setting.id) }
                    }
                    #expect(finished == jobs.map(\.setting.id))
                    #expect(pageIDs == pageIDs.sorted())
                    #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
                }
            }
        }
    }
}
#endif
