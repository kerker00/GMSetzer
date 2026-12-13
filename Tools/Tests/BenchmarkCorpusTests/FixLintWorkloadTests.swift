import BenchmarkCorpus
import GMSetzer
import Testing

struct FixLintWorkloadTests {
    @Test(arguments: FixLintWorkload.PlanKind.allCases)
    func plansHaveExpectedTransactionsAndRefusals(_ kind: FixLintWorkload.PlanKind) throws {
        let input = try FixLintWorkload.planInput(count: 7)
        let selections = try FixLintWorkload.selections(input, kind: kind)
        let plan = LintFixPlanner.plan(selections)
        #expect(FixLintWorkload.eligible(plan, input: input, kind: kind))
        let reversed = LintFixPlanner.plan(selections.reversed())
        #expect(plan.targets.map(\.edits) == reversed.targets.map(\.edits))
        #expect(plan.conflicts == reversed.conflicts)
        #expect(FixLintWorkload.planBytes(plan) == FixLintWorkload.planBytes(reversed))
        switch kind {
        case .clean, .duplicate:
            #expect(try plan.applying(to: input.snapshots) == input.expected)
        case .conflict, .stale:
            do {
                _ = try plan.applying(to: input.snapshots)
                Issue.record("Applied a rejected plan")
            } catch let error as LintFixPlanError {
                #expect(error.code == (kind == .conflict ? .conflict : .incompletePlan))
            }
        }
    }

    @Test func changedUneditedBytesRejectTheWholeApplication() throws {
        let input = try FixLintWorkload.planInput(count: 7)
        let plan = LintFixPlanner.plan(input.selections)
        var changed = input.snapshots
        changed[FixLintWorkload.key(6)]![0] = 33
        let before = changed
        do {
            _ = try plan.applying(to: changed)
            Issue.record("Applied a stale plan")
        } catch let error as LintFixPlanError { #expect(error.code == .staleSnapshot) }
        #expect(changed == before)
    }

    @Test(arguments: FixLintWorkload.AllKind.allCases)
    func fixAllOwnsFreshReportsAndBoundedHistory(_ kind: FixLintWorkload.AllKind) throws {
        let input = try FixLintWorkload.allInput(count: 7, kind: kind)
        let result = try FixLintWorkload.run(input)
        #expect(FixLintWorkload.eligible(result, input: input))
        #expect(result.history.first?.before == LintSnapshotIdentity(input.source))
        #expect(result.history.last?.after == LintSnapshotIdentity(input.expected))
        if kind != .cycle {
            let again = try MarkdownLint.fixAll(bytes: result.source, configuration: input.configuration, policy: input.policy)
            #expect(again.source == result.source && again.rounds == 0 && again.stopReason == .converged)
        }
    }

    @Test func roundLimitAndReviewPolicyCannotMasqueradeAsConvergence() throws {
        let input = try FixLintWorkload.allInput(count: 7, kind: .chain)
        let limited = try FixLintWorkload.run(input, maximumRounds: 1)
        #expect(limited.stopReason == .roundLimit && limited.rounds == 1 && limited.findings.count == 7)
        #expect(limited.report?.source == limited.source)
        #expect(!FixLintWorkload.eligible(limited, input: input))
        let denied = try MarkdownLint.fixAll(bytes: input.source, configuration: input.configuration)
        #expect(denied.stopReason == .noApplicableFixes && denied.rounds == 0)
        #expect(denied.source == input.source && denied.lastPlan?.skipped.count == 7)
        #expect(denied.lastPlan?.skipped.allSatisfy { $0.reason == .reviewRequired } == true)
        #expect(!FixLintWorkload.eligible(denied, input: input))
    }
}
