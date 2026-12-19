#if GMSETZER_LINT_PROTOTYPE
import GMSetzer
import Testing
import Synchronization
@testable import SetzerAnalysis
import BenchmarkCorpus

// These tests assert actual page execution against the process-wide worker cap.
@Suite(.serialized)
struct ParallelLintPrototypeTests {
    private func configuration(fixes: LintFixOffer = .all) -> LintConfiguration {
        let rules: [(LintRuleID, [(String, LintValue)])] = [
            (.paragraphStructure, [("maximum_words", .integer(2)), ("maximum_sentences", .integer(1))]),
            (.paragraphConciseness, [("minimum", .integer(100)), ("minimum_words", .integer(1))]),
            (.paragraphReadability, [("minimum", .integer(121)), ("minimum_words", .integer(1))]),
            (.wordRepetition, [("maximum", .integer(1)), ("minimum_length", .integer(1))]),
            (.unusedSuppression, []), (.trailingSpaces, [])]
        return LintConfigurationCompiler.compile([.init(origin: "parallel-tests", assignments: rules.map {
            .init(selector: $0.0.rawValue, setting: .init(enabled: true, options: LintObject($0.1)!))
        }, fixes: fixes)]).configuration
    }
    private func options(_ workers: Int, limit: Int = 10_000, cap: Int = 256, bytes: Int = 64 << 10, seed: UInt64 = 0) -> LintPrototypeOptions {
        var result = LintPrototypeOptions(workers: workers)
        result.minimumParallelBytes = 0
        result.maximumFindings = limit; result.candidateLimit = cap; result.candidateBytes = bytes; result.schedulingSeed = seed
        return result
    }
    @Test func exactReportsAcrossWorkersBudgetsAndCompletionOrders() async throws {
        let sources = ["", "word\n", "the word word word. The long sentence ends.   \n\nAnother paragraph has words.\n",
            "the word word.\n\n日本語 日本語.\n\nword word word.\n", "İ i\u{307} σ ς K K é e\u{301} 😀.\n",
            "<!-- gmsetzer-disable gmsetzer.lint.word-repetition -->\n\nthe word word word.\n\n<!-- gmsetzer-enable gmsetzer.lint.word-repetition -->\n\nword word word.\n",
            "<!-- gmsetzer-disable-next-line gmsetzer.lint.paragraph-structure -->\nthe word word.\n",
            "<!-- gmsetzer-invalid -->\n\nword word word.\n", "\u{feff}the word word.\r\n\r\nthe word word.\r\n"]
        let configuration = configuration()
        for source in sources {
            let document = MarkdownParser(profile: .gfm, collectSyntaxDetails: true).parse(source)
            for limit in [0, 1, 3, 10_000] {
                var control = LintRunControl(); control.maximumFindings = limit
                let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: configuration, control: control))
                for workers in [1, 2, 4] {
                    for seed: UInt64 in [0, 1, 17] {
                        let actual = try await LintAnalyzer.prototype(document, configuration: configuration, options: options(workers, limit: limit, seed: seed))
                        #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil, "\(workers) workers, limit \(limit), seed \(seed): \(source)")
                    }
                }
            }
        }
    }
    @Test func overflowRetriesOnlyUncommittedPureKernelsAndPreservesSuppressionAudit() async throws {
        let source = "<!-- gmsetzer-disable gmsetzer.lint.word-repetition -->\n\n" + String(repeating: "the word word word.\n\n", count: 30)
        let document = MarkdownParser().parse(source), configuration = configuration()
        let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: configuration))
        #expect(try LintAnalyzer.analyze(document, configuration: configuration).directiveIssues.isEmpty)
        for workers in [1, 2, 4] {
            for (cap, bytes) in [(0, 0), (1, 64 << 10), (256, 1)] {
                let result = try await LintAnalyzer.prototype(document, configuration: configuration, options: options(workers, cap: cap, bytes: bytes))
                #expect(oracle.firstDifference(from: LintReportSnapshot(result)) == nil)
            }
        }
    }
    @Test func candidateValidationPrecedesSuppressionAndTerminalErrors() throws {
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: LintRuleID.wordRepetition.rawValue,
            category: .style, severity: .warning, message: .init("test", defaultText: "bad"), location: .source(.init(0, 10)))
        let finding = LintFinding(rule: .wordRepetition, diagnostic: diagnostic)
        let outcome = LintRuleOutcome(findings: [finding], terminal: LintUnsupportedSyntax(.unsupportedFleschWord), overflow: false)
        var sink = LintSink(source: [], limit: 0, isCancelled: { false })
        #expect(throws: DiagnosticError.invalidLocation) { try outcome.commit(into: &sink) }
        #expect(sink.findings.isEmpty)
    }
    @Test func foreignMetricGrammarIsRejectedBeforePreparationOrWorkers() async throws {
        final class Trace: Sendable { let phases = Mutex<[String]>([]) }
        let document = MarkdownParser().parse("the word word word.\n")
        let config = configuration()
        for grammar in ["mdx", "MDX", "quarto", "jsx", "directives", "slidev", "dataview", "obsidian-tags"] {
            var context = LintContext(); context.extensions = [grammar]
            for limit in [0, 1, 10_000] {
                var control = LintRunControl(); control.maximumFindings = limit
                let expected = try LintAnalyzer.analyze(document, context: context, configuration: config, control: control)
                #expect(expected.completeness == .incompleteContext)
                for workers in [1, 2, 4] {
                    let trace = Trace()
                    var settings = options(workers, limit: limit)
                    settings.trace = { phase, _ in trace.phases.withLock { $0.append(phase) } }
                    let actual = try await LintAnalyzer.prototype(document, context: context, configuration: config, options: settings)
                    #expect(LintReportSnapshot(expected).firstDifference(from: LintReportSnapshot(actual)) == nil)
                    #expect(trace.phases.withLock { $0.isEmpty })
                }
            }
        }
    }
    @Test func customCancellationObserverRetainsSerialInvocationOrder() async throws {
        final class Counter: Sendable {
            let count = Mutex(0)
            func poll() -> Bool { count.withLock { $0 += 1; return $0 > 25 } }
        }
        let document = MarkdownParser().parse(String(repeating: "the word word.\n\n", count: 30))
        let config = configuration(), a = Counter(), b = Counter()
        var ca = LintRunControl(); ca.isCancelled = { a.poll() }
        var cb = LintRunControl(); cb.isCancelled = { b.poll() }
        let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: config, control: ca))
        let actual = try await LintAnalyzer.prototype(document, configuration: config, options: options(4), serialControl: cb)
        #expect(actual.completeness == .cancelled)
        #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil)
        #expect(a.count.withLock { $0 } == b.count.withLock { $0 })
    }
    @Test func concurrentDocumentsAndWorkspaceReportsDoNotLeakState() async throws {
        let config = configuration()
        let snapshots = (0..<12).map { index in
            LintWorkspaceSnapshot(documents: [.init(key: LintDocumentKey(path: "\(index).md")!,
                document: MarkdownParser().parse("the word word word.\n\nUnique \(index).\n"))], isComplete: true)
        }
        let expected = try snapshots.map { LintReportSnapshot(try LintWorkspaceAnalyzer.analyze($0, configuration: config)) }
        let options = options(4)
        try await withThrowingTaskGroup(of: (Int, WorkspaceLintReport).self) { group in
            for (index, snapshot) in snapshots.enumerated() {
                group.addTask { (index, try await LintWorkspaceAnalyzer.prototype(snapshot, configuration: config, options: options)) }
            }
            for try await (index, report) in group { #expect(expected[index].firstDifference(from: LintReportSnapshot(report)) == nil) }
        }
    }
    @Test func offAndCompatibilityPathsAndInvalidUTF8KeepTheirResults() async throws {
        let document = MarkdownParser(profile: .gfm).parse(bytes: [0xff, 13, 10, 0x61])
        let compat = LintConfigurationCompiler.compile([.init(origin: "test", preset: .markdownlint)]).configuration
        for config in [LintConfiguration.off, compat, configuration(fixes: .none), configuration(fixes: .safe)] {
            let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: config))
            let actual = try await LintAnalyzer.prototype(document, configuration: config, options: options(4))
            #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil)
        }
    }
    @Test func cancellationAtCommitBoundaryKeepsOnlyConsumedPrefix() throws {
        final class Counter: Sendable { let value = Mutex(0) }
        let source = Array("word word word.\n".utf8), document = MarkdownParser().parse(bytes: source)
        let report = try LintAnalyzer.analyze(document, configuration: configuration())
        let finding = try #require(report.findings.first), count = Counter()
        let outcome = LintRuleOutcome(findings: [finding, finding, finding], terminal: LintUnsupportedSyntax(.unsupportedFleschWord), overflow: false)
        var sink = LintSink(source: source, limit: 10, isCancelled: { count.value.withLock { $0 += 1; return $0 > 2 } })
        #expect(throws: LintStop.cancelled) { try outcome.commit(into: &sink) }
        #expect(sink.findings.count == 2)
    }
    @Test func taskCancellationDuringWorkersReturnsIncompleteWithinBound() async throws {
        final class State: Sendable { let value = Mutex((started: false, finished: false)) }
        let document = MarkdownParser().parse(String(repeating: "the word word word.\n\n", count: 10_000))
        let config = configuration()
        // Other suites share the worker cap. A serial admission fallback can
        // finish without a workers-start event; retry it instead of spinning.
        for _ in 0..<5 {
            let state = State()
            var settings = options(4)
            settings.trace = { phase, _ in if phase == "workers-start" { state.value.withLock { $0.started = true } } }
            let immutableSettings = settings
            let task = Task {
                defer { state.value.withLock { $0.finished = true } }
                return try await LintAnalyzer.prototype(document, configuration: config, options: immutableSettings)
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(2))
            while state.value.withLock({ !$0.started && !$0.finished }), ContinuousClock.now < deadline { await Task.yield() }
            let started = state.value.withLock { $0.started }
            let start = ContinuousClock.now
            task.cancel()
            let result = try await task.value
            if started {
                #expect(result.completeness == .cancelled)
                #expect(start.duration(to: .now) < .seconds(2))
                return
            }
        }
        Issue.record("No worker admission in five bounded attempts")
    }

    @Test func broadNativeReportsPreserveFixesLimitsAndPrerequisites() async throws {
        let parser = try NativeLintWorkload.parser()
        let sources = [NativeLintWorkload.footnoteControl(),
            "# skipped level\n\n```{.swift}\nx\n```\n\ntext\nnext\n\n~~changed~~\n",
            "<!-- gmsetzer-disable gmsetzer.lint.line-continuation-break -->\n\n" + String(repeating: "line\nnext\n\n~~change~~\n\n", count: 40)]
        for source in sources {
            let document = parser.parse(source), context = NativeLintWorkload.context(for: document)
            for fixes: LintFixOffer in [.all, .safe, .none] {
                let configuration = LintConfigurationCompiler.compile([.init(origin: "broad", assignments: NativeLintWorkload.ruleIDs.map {
                    .init(selector: $0.rawValue, setting: .init(enabled: true))
                }, fixes: fixes)]).configuration
                for limit in [1, 7, 10_000] {
                    var control = LintRunControl(); control.maximumFindings = limit
                    let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, context: context, configuration: configuration, control: control))
                    for workers in [1, 2, 4] {
                        for window in [1, 4, 16] {
                            var settings = options(workers, limit: limit, cap: 3, seed: UInt64(workers))
                            settings.windowSize = window
                            let actual = try await LintAnalyzer.prototype(document, context: context, configuration: configuration, options: settings)
                            #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil)
                        }
                    }
                }
            }
        }
    }

    @Test func streamedPagesAreBoundedAndOversizedItemsContinueWithoutReplay() async throws {
        let document = MarkdownParser(profile: .gfm).parse(String(repeating: "line\nnext\n\n~~change~~\n\n", count: 100))
        let ids: [LintRuleID] = [.flavorCompatibility, .lineContinuationBreak, .hardBreakSpaces]
        let configuration = NativeLintWorkload.configuration(rules: ids).configuration
        let facts = RecommendedFacts(document: document, context: .init())
        let prepared = facts.preparePrototype()
        let jobs = configuration.effectiveRules(for: nil).map { setting in
            LintBroadJob(rule: LintRuleCatalog.builtIn.rule(for: setting.id)! as! RecommendedRule, setting: setting)
        }
        let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: configuration))
        for workers in [1, 2, 4] {
            for bytes in [1, 64 << 10] {
                let settings = options(workers, cap: 7, bytes: bytes)
                let actual = try await LintAnalyzer.prototype(document, configuration: configuration, options: settings)
                #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil)
                var pages = 0, continuations = 0
                try await LintBroadPrototype.run(jobs, prepared: prepared, options: settings, isCancelled: { false }) { _, page in
                    #expect(page.outcome.findings.count <= 7)
                    #expect(!page.outcome.overflow)
                    #expect(page.outcome.terminal == nil)
                    pages += 1
                    if page.remainder != nil { continuations += 1 }
                }
                if bytes > 1 { #expect(pages > 20); #expect(continuations == 0) }
                else { #expect(continuations == 2) }
            }
        }
    }

    @Test func earlyCommitFailureReleasesBackpressuredWorkers() async throws {
        let document = MarkdownParser(profile: .gfm).parse(String(repeating: "line\nnext\n\n~~change~~\n\n", count: 500))
        let configuration = NativeLintWorkload.configuration(rules: [.flavorCompatibility, .lineContinuationBreak, .hardBreakSpaces]).configuration
        let prepared = RecommendedFacts(document: document, context: .init()).preparePrototype()
        let jobs = configuration.effectiveRules(for: nil).map { setting in
            LintBroadJob(rule: LintRuleCatalog.builtIn.rule(for: setting.id)! as! RecommendedRule, setting: setting)
        }
        for workers in [1, 2, 4] {
            let start = ContinuousClock.now
            do {
                try await LintBroadPrototype.run(jobs, prepared: prepared, options: options(workers, cap: 1), isCancelled: { false }) { _, _ in
                    throw LintStop.findingLimit
                }
                Issue.record("Expected commit failure")
            } catch LintStop.findingLimit {}
            #expect(start.duration(to: .now) < .seconds(2))
        }
    }

    @Test func oversizedTerminalMessageUsesUncommittedSerialFallback() async throws {
        let document = MarkdownParser().parse("words here.\n")
        let compiled = LintConfigurationCompiler.compile([.init(origin: "terminal", assignments: [
            .init(selector: LintRuleID.properNames.rawValue, setting: .init(enabled: true,
                options: LintObject([("lexicon", .string(String(repeating: "x", count: 100_000)))])!))])])
        #expect(compiled.issues.isEmpty)
        let configuration = compiled.configuration
        let setting = try #require(configuration.effectiveRules(for: nil).first)
        let job = LintBroadJob(rule: LintRuleCatalog.builtIn.rule(for: setting.id)! as! RecommendedRule, setting: setting)
        let prepared = RecommendedFacts(document: document, context: .init()).preparePrototype()
        for workers in [1, 4] {
            let settings = options(workers, bytes: 4096)
            try await LintBroadPrototype.run([job], prepared: prepared, options: settings, isCancelled: { false }) { _, page in
                #expect(page.finished)
                #expect(page.outcome.overflow)
                #expect(page.outcome.findings.isEmpty)
                #expect(page.outcome.terminal == nil)
            }
            let oracle = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: configuration))
            let actual = try await LintAnalyzer.prototype(document, configuration: configuration, options: settings)
            #expect(oracle.firstDifference(from: LintReportSnapshot(actual)) == nil)
        }
    }

}
#endif
