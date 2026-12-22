#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

@Suite(.serialized)
struct CompletionHeadingsPrototypeTests {
    private let ids: [LintRuleID] = [.fileNameHeading, .firstHeadingLevel, .headingAfterThematicBreak,
        .headingCapitalization, .headingFormatting, .headingLikeParagraph]
    private func configuration(_ overrides: [(LintRuleID, [(String, LintValue)])] = []) -> LintConfiguration {
        let values = Dictionary(uniqueKeysWithValues: overrides)
        return LintConfigurationCompiler.compile([.init(origin: "heading-workers", assignments:
            (ids + [.unusedSuppression]).map { id in
                .init(selector: id.rawValue, setting: .init(enabled: true, options: LintObject(values[id] ?? [])!))
            })]).configuration
    }
    private func options(_ workers: Int) -> LintPrototypeOptions {
        var result = LintPrototypeOptions(workers: workers); result.minimumParallelBytes = 0
        return result
    }
    private func input(_ source: String) throws -> LintWorkspaceSnapshot {
        NativeLintWorkload.snapshot(try NativeLintWorkload.parser().parse(source))
    }
    private let source = """
    ## é é *lowercase* `code` [link](https://example.com)

    ---

    ### wrong Heading

    > ---
    >
    > ## lowercase

    - ---

      ## another

    ####### literal heading

    \\####### escaped prefix

    &#35;###### entity prefix

    ordinary line
    ####### continuation

    """

    @Test func eligibilityIsAnExplicitDocumentRuleAllowlist() throws {
        let settings = NativeLintWorkload.configuration().configuration.effectiveRules(for: nil)
        for setting in settings {
            let rule = try #require(LintRuleCatalog.builtIn.rule(for: setting.id))
            let selected = LintBroadJob.select(rule, setting: setting, options: options(4))
            if let rule = rule as? CompletionRule {
                #expect((selected != nil) == ids.contains(setting.id))
                var changed = rule; changed.scope = .workspace
                #expect(LintBroadJob.select(changed, setting: setting, options: options(4)) == nil)
                var off = options(4); off.completionHeadings = false
                #expect(LintBroadJob.select(rule, setting: setting, options: off) == nil)
            }
        }
    }

    @Test func positiveFindingsAndSmallPagesMatchTheEntireWorkspaceReport() async throws {
        let snapshot = try input(source), config = configuration()
        let original = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config)
        for id in ids { #expect(original.documents[0].report.findings.contains { $0.rule == id }, "Missing positive control: \(id)") }
        let expected = LintReportSnapshot(original)
        for workers in [1, 2, 4] {
            for window in [1, 4, 16] {
                for (cap, bytes) in [(0, 0), (1, 64 << 10), (256, 1), (256, 64 << 10)] {
                    var opt = options(workers); opt.windowSize = window; opt.candidateLimit = cap; opt.candidateBytes = bytes
                    let actual = try await LintWorkspaceAnalyzer.prototype(snapshot, configuration: config, options: opt)
                    #expect(expected.firstDifference(from: .init(actual)) == nil)
                }
            }
        }
        #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
    }

    @Test func optionsDirectivesTerminalErrorsAndFindingPrefixesMatch() async throws {
        let sources = [source, "", "<!-- gmsetzer-disable gmsetzer.lint.heading-capitalization -->\n\n" + source,
            "<!-- gmsetzer-disable-next-line gmsetzer.lint.heading-like-paragraph -->\n####### hidden\n\n" + source]
        let configs = [configuration(), configuration([(.firstHeadingLevel, [("required", .boolean(true))])]),
            configuration([(.headingCapitalization, [("style", .string("title")), ("exceptions", .array([.string("é")]))])]),
            configuration([(.headingCapitalization, [("style", .string("uppercase"))])]),
            configuration([(.headingCapitalization, [("style", .string("lowercase"))])]),
            configuration([(.headingFormatting, [("allowed", .array([.string("unknown")]))])])]
        for text in sources {
            let snapshot = try input(text)
            for config in configs {
                for limit in [0, 7, 10_000] {
                    var control = LintRunControl(); control.maximumFindings = limit
                    let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config, control: control))
                    for workers in [1, 2, 4] {
                        var opt = options(workers); opt.maximumFindings = limit; opt.candidateLimit = 1
                        let actual = try await LintWorkspaceAnalyzer.prototype(snapshot, configuration: config, options: opt)
                        #expect(expected.firstDifference(from: .init(actual)) == nil)
                    }
                }
            }
        }
    }

    @Test func unexpectedWorkspaceRelationsForceUncommittedRetryEvenWithATerminalError() {
        var sink = LintSink(source: [], limit: 0, isCancelled: { false })
        let outcome = LintRuleOutcome(findings: [], terminal: LintStop.cancelled, overflow: false)
        #expect(LintBroadPrototype.serialRetryIfRelated(outcome, sink: sink).terminal is LintStop)
        sink.workspaceRelated[0] = [.init(document: NativeLintWorkload.key, location: .document)]
        let retry = LintBroadPrototype.serialRetryIfRelated(outcome, sink: sink)
        #expect(retry.overflow && retry.findings.isEmpty && retry.terminal == nil)
    }

    @Test func projectionLimitsKeepTheOriginalUnsupportedResult() async throws {
        let large = String(repeating: "a", count: 1_000_001)
        for (text, id) in [("# " + large + "\n", LintRuleID.headingCapitalization),
                           (large + "\n", LintRuleID.headingLikeParagraph)] {
            let snapshot = try input(text)
            let config = NativeLintWorkload.configuration(rules: [id]).configuration
            let original = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config)
            #expect(original.documents[0].report.skippedRules.contains { $0.rule == id && $0.reason == .unsupportedSyntax })
            for workers in [1, 4] {
                let actual = try await LintWorkspaceAnalyzer.prototype(snapshot, configuration: config, options: options(workers))
                #expect(LintReportSnapshot(original).firstDifference(from: .init(actual)) == nil)
            }
        }
    }

    @Test func arbitraryCancellationObserversStaySerialWithIdenticalPolls() async throws {
        let snapshot = try input(source), config = configuration()
        for stop in [1, 7, 25, 100] {
            let a = Mutex(0), b = Mutex(0)
            var ca = LintRunControl(); ca.isCancelled = { a.withLock { $0 += 1; return $0 >= stop } }
            var cb = LintRunControl(); cb.isCancelled = { b.withLock { $0 += 1; return $0 >= stop } }
            let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config, control: ca))
            let actual = try await LintWorkspaceAnalyzer.prototype(snapshot, configuration: config, options: options(4), serialControl: cb)
            #expect(expected.firstDifference(from: .init(actual)) == nil)
            #expect(a.withLock { $0 } == b.withLock { $0 })
        }
    }

    @Test func theMeasuredControlReachesAllSixWorkersAndPreservesTheFrozenReport() async throws {
        for enabled: Bool? in [nil, false, true] {
            let operation = try ReleaseLintWorkload.make("native-prose.analysis.1000000", completionHeadings: enabled)
            let expected: LintReportSnapshot
            guard case .workspace(let original) = try operation.run() else { Issue.record("Expected workspace"); return }
            expected = .init(original)
            let run = try #require(operation.prototype)
            for workers in [1, 2, 4] {
                let names = Mutex<Set<String>>([])
                let value = try await run(workers, { name, _ in names.withLock { _ = $0.insert(name) } })
                guard case .workspace(let actual) = value else { Issue.record("Expected workspace"); return }
                #expect(expected.firstDifference(from: .init(actual)) == nil)
                let selected = enabled ?? true
                #expect(names.withLock { $0.contains(selected ? "completion-headings:on" : "completion-headings:off") })
                let executed = names.withLock { $0.filter { $0.hasPrefix("completion-heading-worker:") } }
                #expect(executed == (selected ? Set(ids.map { "completion-heading-worker:" + $0.rawValue }) : []))
            }
        }
        #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
    }
}
#endif
