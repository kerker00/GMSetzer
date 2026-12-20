#if GMSETZER_WORD_REPETITION_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

@Suite(.serialized)
struct WordRepetitionPrototypeTests {
    private func configuration(minimum: Int = 1, maximum: Int = 1, ignore: [String] = []) -> LintConfiguration {
        LintConfigurationCompiler.compile([.init(origin: "word-prototype", assignments: [
            .init(selector: LintRuleID.wordRepetition.rawValue, setting: .init(enabled: true,
                options: LintObject([("minimum_length", .integer(minimum)), ("maximum", .integer(maximum)),
                                    ("ignore", .array(ignore.map(LintValue.string)))])!))])]).configuration
    }
    @discardableResult
    private func compare(_ metrics: MetricFacts, source: [UInt8], config: LintConfiguration,
                         stop: Int = Int.max, findingLimit: Int = 10_000) throws -> String {
        let rule = LintRuleCatalog.builtIn.rule(for: .wordRepetition)! as! RecommendedRule
        let setting = config.effectiveRules(for: nil)[0]
        var outputs: [LintReportSnapshot] = [], errors: [String] = [], polls: [Int] = []
        for prototype in [false, true] {
            let calls = Mutex(0)
            var sink = LintSink(source: source, limit: findingLimit,
                isCancelled: { calls.withLock { $0 += 1; return $0 >= stop } })
            do {
                if prototype { try rule.wordRepetitionPrototype(metrics, setting, &sink) }
                else { try rule.paragraphMetrics(metrics, setting, &sink) }
                errors.append("success")
            } catch LintStop.cancelled { errors.append("cancelled") }
            catch LintStop.findingLimit { errors.append("finding-limit") }
            catch let e as LintUnsupportedSyntax { errors.append(e.message.key) }
            let report = try DiagnosticReport(source: source, provider: LintAnalyzer.provider,
                providerVersion: LintAnalyzer.version, dialect: "gfm", configurationID: "test",
                findings: sink.findings.map(\.diagnostic))
            outputs.append(.init(LintReport(source: source, configurationIdentity: "test", findings: sink.findings,
                completeness: .complete, skippedRules: [], directiveIssues: [], diagnosticReport: report)))
            polls.append(calls.withLock { $0 })
        }
        #expect(errors[0] == errors[1])
        #expect(polls[0] == polls[1])
        #expect(outputs[0].firstDifference(from: outputs[1]) == nil)
        return errors[0]
    }
    private func metrics(_ doc: Document) throws -> MetricFacts {
        try RecommendedFacts(document: doc, context: .init()).metrics(isCancelled: { false })
    }

    @Test func unicodeIgnoresCacheClosureAndParagraphGenerationsMatch() throws {
        let long = String(repeating: "K", count: 1500), short = String(repeating: "k", count: 1500)
        let unique = (0..<300).map { "token\($0)" }.joined(separator: " ")
        let inputs = [
            "É é e\u{301} E\u{301} K K k İ i\u{307} σ ς Σ foo’s FOO’S a a 12 12.\n\n" +
                String(repeating: "word Word word.\n\n", count: 30),
            unique + " token0 TOKEN0 token299 TOKEN299.\n\n" + unique + " token299 TOKEN299.\n",
            long + " " + short + " " + long + ".\n\n" + short + " " + long + ".\n"]
        for input in inputs {
            let document = MarkdownParser().parse(input), facts = try metrics(document)
            for minimum in [1, 3, 10_000] {
                for ignores in [[], ["word", "é", "K", "token299"]] {
                    try compare(facts, source: document.source, config: configuration(minimum: minimum, ignore: ignores))
                }
            }
        }
    }

    @Test func cancellationFindingAndPatternLimitsPreservePollOrderAndPrefixes() throws {
        let doc = MarkdownParser().parse(String(repeating: "word WORD word, other other.\n\n", count: 30))
        let facts = try metrics(doc)
        for stop in [1, 3, 7, 50, Int.max] {
            for limit in [0, 1, 7, 10_000] {
                try compare(facts, source: doc.source, config: configuration(), stop: stop, findingLimit: limit)
            }
        }
        #expect(try compare(facts, source: doc.source, config: configuration(ignore: Array(repeating: "word", count: 257)))
            == LintUnsupportedSyntax(.metricPatternLimit).message.key)
    }

#if GMSETZER_METRIC_FACTS_PROTOTYPE
    @Test func theOriginalTwoMillionStepBoundaryRemainsActive() throws {
        let doc = MarkdownParser().parse(String(repeating: "word ", count: 100) + "\n")
        let base = try metrics(doc), block = try #require(base.blocks.first)
        let structure = try RecommendedFacts(document: doc, context: .init()).metricSections(isCancelled: { false })
        let many = MetricFacts(prototypeBlocks: Array(repeating: block, count: 20_001), structure: structure)
        #expect(try compare(many, source: doc.source, config: configuration(maximum: Int.max))
            == LintUnsupportedSyntax(.metricWorkLimit).message.key)
    }
#endif

    @Test func theToolSwitchResolvesWithoutChangingFrozenReports() async throws {
        let operation = try ReleaseLintWorkload.make("native-prose.analysis.100000", wordRepetition: false)
        let original = try ReleaseLintWorkload.make(operation.id)
        #expect(operation.inventory == original.inventory)
        let run = try #require(operation.prototype), phases = Mutex<[String]>([])
        _ = try await run(2, { name, _ in phases.withLock { $0.append(name) } })
        #expect(phases.withLock { $0.contains("word-repetition:off") && !$0.contains("word-repetition:on") })
        for enabled in [false, true] {
            #expect(try ReleaseLintWorkload.wordRepetitionOverride(enabled ? "1" : "0") == enabled)
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.make("fix.plan.100", wordRepetition: enabled)
            }
        }
    }

    @Test func fullNativeReportsMatchEnabledDisabledAcrossWorkers() async throws {
        let document = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 1_000_000))
        let input = NativeLintWorkload.snapshot(document), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for workers in [1, 2, 4] {
            for enabled in [false, true] {
                var options = LintPrototypeOptions(workers: workers); options.wordRepetition = enabled
                let result = try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: options)
                #expect(expected.firstDifference(from: .init(result)) == nil)
            }
        }
        #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
    }
}
#endif
