import GMSetzer
import Testing
@testable import GMSetzer
@testable import SetzerAnalysis

private func deferralEdit(_ bytes: [UInt8], _ lower: Int, _ upper: Int, _ replacement: String = "") -> SuggestedEdit {
    .init(range: .init(lower, upper), expected: Array(bytes[lower..<upper]), replacement: Array(replacement.utf8))
}

private struct DeferralRule: LintRule {
    let descriptor: LintRuleDescriptor
    let safety: LintFixSafety
    let consent: Set<LintFixConsent>
    let edits: @Sendable ([UInt8]) -> [SuggestedEdit]
    init(_ name: String, safety: LintFixSafety = .safe, consent: Set<LintFixConsent> = [],
         edits: @escaping @Sendable ([UInt8]) -> [SuggestedEdit]) {
        descriptor = .init(id: LintRuleID("gmsetzer.lint.deferral-" + name)!,
            displayName: .init("test.deferral.\(name).name", defaultText: name),
            explanation: .init("test.deferral.\(name).explanation", defaultText: name), category: .whitespace)
        self.safety = safety; self.consent = consent; self.edits = edits
    }
    var messages: [LintMessageTemplate] {
        testMessages(for: descriptor) + [
            .init(descriptor.id.rawValue + ".finding", english: "Finding", german: "Befund"),
            .init(descriptor.id.rawValue + ".fix", english: "Fix", german: "Korrektur"),
            .init(descriptor.id.rawValue + ".review", english: "Review", german: "Prüfen"),
        ]
    }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        let edits = edits(walk.document.source)
        guard !edits.isEmpty else { return }
        let fix = try SuggestedFix(message: .init(descriptor.id.rawValue + ".fix", defaultText: "Fix"), edits: edits)
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: descriptor.id.rawValue,
            category: .style, severity: .warning,
            message: .init(descriptor.id.rawValue + ".finding", defaultText: "Finding"), location: .document, fixes: [fix])
        let reason: DiagnosticMessage? = safety == .reviewRequired
            ? .init(descriptor.id.rawValue + ".review", defaultText: "Review") : nil
        try sink.emit(.init(rule: descriptor.id, diagnostic: diagnostic,
            fixes: [.init(fix: fix, safety: safety, reason: reason, consent: consent)]))
    }
}

struct LintFixDeferralTests {
    private func builtInConfiguration() -> LintConfiguration {
        LintConfigurationCompiler.compile([.init(origin: "deferral", assignments:
            [LintRuleID.trailingSpaces, .finalNewline].map { .init(selector: $0.rawValue, setting: .init(enabled: true)) })]).configuration
    }
    private func run(_ source: String, _ rules: [DeferralRule], policy: LintFixPolicy = .init(),
                     rounds: Int = 10, control: LintRunControl = .init()) throws -> LintFixAllResult {
        let catalog = try LintRuleCatalog(rules: rules)
        let configuration = LintConfiguration(rules: rules.map { .init(id: $0.descriptor.id, severity: .warning) })
        return try MarkdownLint.run(Array(source.utf8), parser: MarkdownParser(), context: { _ in .init() },
            refreshesContext: true, configuration: configuration, policy: policy, maximumRounds: rounds,
            control: control, catalog: catalog, conflictPolicy: .deferConflicting)
    }
    private func endConflicts() -> [DeferralRule] {
        [DeferralRule("a") { [deferralEdit($0, $0.count - 1, $0.count)] },
         DeferralRule("b") { [deferralEdit($0, $0.count, $0.count, "\n")] }]
    }

    @Test(arguments: ["fixed", "refreshed"])
    func publicOverloadsApplyTheIndependentFixThenReportRemainingConflicts(_ kind: String) throws {
        let source = Array("alpha \nbeta ".utf8), configuration = builtInConfiguration()
        let result: LintFixAllResult
        if kind == "fixed" {
            result = try MarkdownLint.fixAll(bytes: source, configuration: configuration, conflictPolicy: .deferConflicting)
        } else {
            result = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { _ in .init() },
                configuration: configuration, conflictPolicy: .deferConflicting)
        }
        #expect(result.source == Array("alpha\nbeta ".utf8) && result.rounds == 1)
        #expect(result.stopReason == .conflict && result.findings.count == 2)
        #expect(result.history.first?.fixesApplied == 1 && result.history.first?.deferredFixes == 2)
        #expect(result.history.first?.before == LintSnapshotIdentity(source))
        #expect(result.history.first?.after == LintSnapshotIdentity(result.source))
        #expect(result.report?.source == result.source && result.lastPlan?.conflicts.count == 1)
        #expect(throws: LintFixPlanError.self) { _ = try result.lastPlan?.applying(to: [nil: result.source]) }
    }

    @Test func defaultExplicitAndUnknownStopPoliciesPreserveTheOriginalSource() throws {
        let source = Array("alpha \nbeta ".utf8), configuration = builtInConfiguration()
        let results = [
            try MarkdownLint.fixAll(bytes: source, configuration: configuration),
            try MarkdownLint.fixAll(bytes: source, configuration: configuration, conflictPolicy: .stop),
            try MarkdownLint.fixAll(bytes: source, configuration: configuration, conflictPolicy: .init(rawValue: "future")),
        ]
        for result in results {
            #expect(result.source == source && result.rounds == 0 && result.stopReason == .conflict)
            #expect(result.lastPlan?.conflicts.count == 1 && result.history.isEmpty)
        }
    }

    @Test func aConflictOnlyRemainderStopsWithoutChoosingAWinner() throws {
        let source = Array("a ".utf8)
        let result = try MarkdownLint.fixAll(bytes: source, configuration: builtInConfiguration(), conflictPolicy: .deferConflicting)
        #expect(result.source == source && result.rounds == 0 && result.stopReason == .conflict)
        #expect(result.lastPlan?.targets.isEmpty == true && result.lastPlan?.conflicts.count == 1)
    }

    @Test func deferredFindingsAreReevaluatedOnTheAcceptedSnapshot() throws {
        let rules = [
            DeferralRule("a") { $0.last == 32 ? [deferralEdit($0, $0.count - 1, $0.count)] : [] },
            DeferralRule("b") { $0.count > 1 && $0[1] == 32 ? [deferralEdit($0, $0.count, $0.count, "\n")] : [] },
            DeferralRule("c") { $0.count > 1 && $0[1] == 32 ? [deferralEdit($0, 1, 2)] : [] },
        ]
        let result = try run("a \nb ", rules)
        #expect(result.source == Array("a\nb".utf8) && result.stopReason == .converged)
        #expect(result.history.map(\.fixesApplied) == [1, 1])
        #expect(result.history.map(\.deferredFixes) == [2, 0])
        let second = try #require(result.history.dropFirst().first)
        #expect(second.before == result.history.first?.after)
        #expect(result.report?.source == result.source && result.findings.isEmpty)
    }

    @Test func conflictChainsDeferWholeTransactionsIncludingTheirIndependentEdits() throws {
        let rules = [
            DeferralRule("a") { [deferralEdit($0, 0, 1, "A"), deferralEdit($0, 3, 4, "X")] },
            DeferralRule("b") { [deferralEdit($0, 0, 2, "AB")] },
            DeferralRule("c") { [deferralEdit($0, 1, 2, "B")] },
            DeferralRule("d") { $0.last == 32 ? [deferralEdit($0, $0.count - 1, $0.count)] : [] },
        ]
        let result = try run("ab\nx \ny ", rules)
        #expect(result.source == Array("ab\nx \ny".utf8) && result.stopReason == .conflict)
        #expect(result.rounds == 1 && result.history.first?.deferredFixes == 3)
        #expect(result.history.first?.fixesApplied == 1 && result.lastPlan?.conflicts.count == 2)
        #expect(result.lastPlan?.targets.isEmpty == true)
    }

    @Test(arguments: ["review", "consent", "allowed"])
    func deferralDoesNotGrantReviewOrConsent(_ mode: String) throws {
        var policy = LintFixPolicy()
        policy.allowReviewRequired = mode != "review"
        if mode == "allowed" { policy.consent = [.caseChange] }
        let rules = [
            DeferralRule("a") { [deferralEdit($0, 1, 2, "B")] },
            DeferralRule("b") { [deferralEdit($0, 1, 2, "C")] },
            DeferralRule("c", safety: .reviewRequired, consent: [.caseChange]) {
                $0.first == 97 ? [deferralEdit($0, 0, 1, "A")] : []
            },
        ]
        let result = try run("ab", rules, policy: policy)
        #expect(result.stopReason == .conflict)
        if mode == "allowed" {
            #expect(result.source == Array("Ab".utf8) && result.rounds == 1)
            #expect(result.history.first?.deferredFixes == 2)
        } else {
            #expect(result.source == Array("ab".utf8) && result.rounds == 0)
            #expect(result.lastPlan?.skipped.contains { $0.reason == (mode == "review" ? .reviewRequired : .consentRequired) } == true)
        }
    }

    @Test func safeSemanticGuardUsesOnlyTheReplannedRemainder() throws {
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let rules = [
            DeferralRule("a", safety: .reviewRequired) { [deferralEdit($0, 1, 2, "B")] },
            DeferralRule("b", safety: .reviewRequired) { [deferralEdit($0, 1, 2, "C")] },
            DeferralRule("c") { [deferralEdit($0, 0, 1, "z")] },
        ]
        let result = try run("ab", rules, policy: policy)
        #expect(result.source == Array("ab".utf8) && result.rounds == 0)
        #expect(result.stopReason == .incomplete && result.issue?.code == .semanticChange)
        #expect(result.lastPlan?.conflicts.isEmpty == true)
        #expect(try result.lastPlan?.applying(to: [nil: result.source])[nil] == Array("zb".utf8))
    }

    @Test(arguments: [0, 1])
    func roundLimitsStillBoundAcceptedDeferralRounds(_ maximum: Int) throws {
        let rules = endConflicts() + [DeferralRule("c") { [deferralEdit($0, 0, 0, " ")] }]
        let result = try run("a ", rules, rounds: maximum)
        #expect(result.stopReason == .roundLimit && result.rounds == maximum)
        #expect(result.source == Array((String(repeating: " ", count: maximum) + "a ").utf8))
        #expect(result.history.allSatisfy { $0.deferredFixes == 2 })
    }

    @Test func repeatedStatesStillStopBeforeAcceptingADeferredCycle() throws {
        let rules = endConflicts() + [DeferralRule("c") {
            $0.first == 32 ? [deferralEdit($0, 0, 1)] : [deferralEdit($0, 0, 0, " ")]
        }]
        let result = try run("a ", rules)
        #expect(result.stopReason == .repeatedState && result.rounds == 1)
        #expect(result.source == Array(" a ".utf8) && result.history.first?.deferredFixes == 2)
    }

    @Test(arguments: ["cancelled", "plan", "output"])
    func cancellationAndLimitsPreventPartialAcceptance(_ mode: String) throws {
        var control = LintRunControl()
        if mode == "cancelled" { control.isCancelled = { true } }
        if mode == "plan" { control.maximumDocuments = 0 }
        if mode == "output" { control.maximumWorkspaceBytes = 2 }
        let rules = endConflicts() + [DeferralRule("c") { [deferralEdit($0, 0, 0, " ")] }]
        let result = try run("a ", rules, control: control)
        #expect(result.source == Array("a ".utf8) && result.rounds == 0 && result.stopReason == .incomplete)
        #expect(result.issue?.code == (mode == "cancelled" ? .cancelled : mode == "plan" ? .planIncomplete : .sourceLimit))
    }

    @Test func fixedSourceBoundContextStillRequiresRefreshDuringDeferral() throws {
        let source = Array("alpha \nbeta ".utf8)
        var context = LintContext(); context.pasteFragment = .init(0, source.count)
        let stopped = try MarkdownLint.fixAll(bytes: source, context: context,
            configuration: builtInConfiguration(), conflictPolicy: .deferConflicting)
        #expect(stopped.source == source && stopped.rounds == 0 && stopped.issue?.code == .contextNeedsRefresh)
        let refreshed = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { bytes in
            var value = LintContext(); value.pasteFragment = .init(0, bytes.count); return value
        }, configuration: builtInConfiguration(), conflictPolicy: .deferConflicting)
        #expect(refreshed.source == Array("alpha\nbeta ".utf8) && refreshed.rounds == 1)
        #expect(refreshed.stopReason == .conflict)
    }
}
