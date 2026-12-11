import Foundation
import GMSetzer
import Testing
import Synchronization
@testable import SetzerAnalysis

private struct FixPlanFixture: Decodable {
    struct Edit: Decodable { let lower: Int; let upper: Int; let replacement: String }
    struct Action: Decodable {
        let edits: [Edit]; let safety: String?; let consent: [String]?; let fixIndex: Int?; let identitySource: String?
    }
    let name: String; let source: String; let actions: [Action]; let expected: String
    let allowReview: Bool?; let consent: [String]?; let skipped: [String]?; let conflicts: Int?
    let snapshots: [String: String]?; let error: String?; let completeness: String?; let geometryOnly: Bool?
}

struct LintFixPlannerTests {
    private func selection(_ source: [UInt8], _ edits: [SuggestedEdit], rule: String = "fixture", key: LintDocumentKey? = nil,
                           safety: LintFixSafety = .safe, consent: Set<LintFixConsent> = [], snapshot: LintSnapshotIdentity? = nil,
                           discriminator: String = "") throws -> LintFixSelection {
        let id = LintRuleID("gmsetzer.lint." + rule)!
        let fix = try SuggestedFix(message: .init("test.fix", defaultText: "Fix"), edits: edits)
        let descriptor = LintFixDescriptor(fix: fix, safety: safety,
            reason: safety == .reviewRequired ? .init("test.review", defaultText: "Review") : nil, consent: consent)
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: id.rawValue, category: .style, severity: .warning,
            message: .init("test.finding", defaultText: "Finding"), location: .source(edits[0].range), fixes: [fix])
        let finding = LintFinding(rule: id, diagnostic: diagnostic, discriminator: discriminator, fixes: [descriptor])
        return .init(document: key, snapshot: snapshot ?? LintSnapshotIdentity(source), finding: finding)
    }
    private func edit(_ source: [UInt8], _ lower: Int, _ upper: Int, _ replacement: String) -> SuggestedEdit {
        .init(range: .init(lower, upper), expected: Array(source[lower..<upper]), replacement: Array(replacement.utf8))
    }
    @Test func independentlyAuthoredPlannerFixtures() throws {
        let url = try #require(Bundle.module.url(forResource: "fix-plan-cases", withExtension: "json", subdirectory: "LintFixtures"))
        let fixtures = try JSONDecoder().decode([FixPlanFixture].self, from: Data(contentsOf: url))
        #expect(fixtures.count == 56)
        for fixture in fixtures {
            let source = Array(fixture.source.utf8)
            let selections = try fixture.actions.enumerated().map { index, action in
                let selected = try selection(source, action.edits.map { edit(source, $0.lower, $0.upper, $0.replacement) },
                    rule: "fixture-" + String(index), safety: .init(rawValue: action.safety ?? "safe"),
                    consent: Set((action.consent ?? []).map { .init(rawValue: $0) }),
                    snapshot: action.identitySource.map { LintSnapshotIdentity(Array($0.utf8)) })
                return LintFixSelection(snapshot: selected.snapshot, finding: selected.finding, fixIndex: action.fixIndex ?? 0)
            }
            var policy = LintFixPolicy(); policy.allowReviewRequired = fixture.allowReview ?? false
            policy.consent = Set((fixture.consent ?? []).map { .init(rawValue: $0) })
            let plan = LintFixPlanner.plan(selections, policy: policy)
            #expect(plan.completeness.rawValue == (fixture.completeness ?? "complete"), "\(fixture.name)")
            #expect(plan.conflicts.count == (fixture.conflicts ?? 0), "\(fixture.name)")
            #expect(plan.skipped.map { $0.reason.rawValue }.sorted() == (fixture.skipped ?? []).sorted(), "\(fixture.name)")
            let snapshots: [LintDocumentKey?: [UInt8]] = fixture.snapshots.map { dictionary in
                Dictionary(uniqueKeysWithValues: dictionary.map { ($0.key == "@" ? nil : LintDocumentKey(path: $0.key), Array($0.value.utf8)) })
            } ?? [nil: source]
            if let expectedError = fixture.error {
                do { _ = try plan.applying(to: snapshots); Issue.record("Expected \(expectedError): \(fixture.name)") }
                catch let error as LintFixPlanError { #expect(error.code.rawValue == expectedError, "\(fixture.name)") }
            } else if plan.isApplicable {
                let output = try plan.applying(to: snapshots)
                if fixture.geometryOnly != true { #expect(output[nil] == Array(fixture.expected.utf8), "\(fixture.name)") }
            } else { #expect(throws: LintFixPlanError.self) { try plan.applying(to: snapshots) } }
        }
    }
    @Test func everyTargetValidatesBeforeAnyReturnedTransformation() throws {
        let source = Array("abc".utf8), a = LintDocumentKey(path: "a.md")!, b = LintDocumentKey(path: "b.md")!
        let plan = LintFixPlanner.plan([try selection(source, [edit(source, 0, 1, "A")], key: a), try selection(source, [edit(source, 1, 2, "B")], key: b)])
        let snapshots: [LintDocumentKey?: [UInt8]] = [a: source, b: Array("abX".utf8)]
        #expect(throws: LintFixPlanError.self) { try plan.applying(to: snapshots) }
        #expect(snapshots[a] == source && snapshots[b] == Array("abX".utf8))
        let valid = try plan.applying(to: [a: source, b: source, nil: [99]])
        #expect(valid[a] == Array("Abc".utf8) && valid[b] == Array("aBc".utf8) && valid[nil] == [99])
    }
    @Test func conflictedTransactionDoesNotLeaveAnUnrelatedEditBehind() throws {
        let source = Array("abcdef".utf8)
        let a = try selection(source, [edit(source, 0, 1, "A"), edit(source, 4, 5, "E")], rule: "one")
        let b = try selection(source, [edit(source, 0, 2, "B")], rule: "two")
        let c = try selection(source, [edit(source, 2, 3, "C")], rule: "three")
        let plan = LintFixPlanner.plan([a, b, c])
        #expect(plan.targets[0].fixes.count == 1 && plan.targets[0].edits.map(\.range) == [SourceRange(2, 3)])
        #expect(!plan.isApplicable && plan.conflicts.count == 1)
    }
    @Test func deterministicOrderUsesExactKeysAndIndependentSourceRanges() throws {
        let source = Array("ab".utf8), a = LintDocumentKey(path: "é.md")!, b = LintDocumentKey(path: "é.md")!
        let choices = [try selection(source, [edit(source, 0, 1, "A")], key: a), try selection(source, [edit(source, 0, 1, "B")], key: b), try selection(source, [edit(source, 1, 2, "C")])]
        let first = LintFixPlanner.plan(choices), second = LintFixPlanner.plan(choices.reversed())
        #expect(first.targets.map(\.document) == [nil, b, a])
        #expect(first.targets.map(\.document) == second.targets.map(\.document))
        #expect(first.targets.map(\.edits) == second.targets.map(\.edits))
        #expect(first.conflicts.isEmpty)
    }
    @Test func allEditPairsMatchIndependentDiscreteCollisionOracle() throws {
        let source = Array("abcd".utf8)
        var ranges: [SourceRange] = []
        for a in 0...4 { for b in a...4 { ranges.append(.init(a, b)) } }
        for a in ranges {
            for b in ranges {
                let one = try selection(source, [edit(source, a.lowerBound, a.upperBound, "X")], rule: "a")
                let two = try selection(source, [edit(source, b.lowerBound, b.upperBound, "Y")], rule: "b")
                let collision: Bool
                if a.isEmpty { collision = Array(b.lowerBound...b.upperBound).contains(a.lowerBound) }
                else if b.isEmpty { collision = Array(a.lowerBound...a.upperBound).contains(b.lowerBound) }
                else { collision = !Set(a.lowerBound..<a.upperBound).isDisjoint(with: Set(b.lowerBound..<b.upperBound)) }
                let plan = LintFixPlanner.plan([one, two])
                #expect(plan.conflicts.isEmpty == !collision, "\(a) / \(b)")
                #expect(plan.conflicts == LintFixPlanner.plan([two, one]).conflicts)
            }
        }
    }
    @Test func sourceFingerprintProtectsUneditedBytesAndExactUnicodeSpelling() throws {
        let source = Array("é a\n".utf8), changed = Array("é a\n".utf8)
        let plan = LintFixPlanner.plan([try selection(source, [edit(source, 3, 4, "A")])])
        #expect(throws: LintFixPlanError.self) { try plan.validate([nil: changed]) }
        #expect(throws: LintFixPlanError.self) { try plan.validate([nil: Array("é b\n".utf8)]) }
    }
    @Test func malformedSubpartsAreAddressableOnlyAtTheirBoundaries() throws {
        let source: [UInt8] = [0xF0, 0x9F, 0x92, 0x0A]
        let invalid = LintFixPlanner.plan([try selection(source, [edit(source, 1, 2, "x")])])
        #expect(throws: LintFixPlanError.self) { try invalid.validate([nil: source]) }
        let whole = LintFixPlanner.plan([try selection(source, [edit(source, 0, 3, "x")])])
        #expect(try whole.applying(to: [nil: source])[nil] == Array("x\n".utf8))
    }
    @Test func invalidExpectedBytesAreRejectedEvenWithTheRightFingerprint() throws {
        let source = Array("abc".utf8)
        let selection = try selection(source, [.init(range: .init(0, 1), expected: "X", replacement: "Y")])
        let plan = LintFixPlanner.plan([selection])
        do { try plan.validate([nil: source]); Issue.record("Expected stale bytes") }
        catch let error as LintFixPlanError { #expect(error.code == .staleEdit) }
    }
    @Test func limitsCancellationAndOutputGrowthNeverApplyPartialPlans() throws {
        let source = Array("a".utf8), choice = try selection(source, [edit(source, 0, 1, "longer")])
        #expect(LintFixPlanner.plan(Array(repeating: choice, count: 10_001)).completeness == .fixLimitReached)
        var control = LintRunControl(); control.isCancelled = { true }
        #expect(LintFixPlanner.plan([choice], control: control).completeness == .cancelled)
        control = .init(); control.maximumDocuments = 0
        #expect(LintFixPlanner.plan([choice], control: control).completeness == .fixLimitReached)
        control = .init(); control.maximumWorkspaceBytes = 2
        let plan = LintFixPlanner.plan([choice], control: control)
        do { try plan.validate([nil: source]); Issue.record("Expected output limit") }
        catch let error as LintFixPlanError { #expect(error.code == .outputLimitReached) }
    }

    @Test func duplicateTransactionsDoNotConsumeUniqueEditCount() throws {
        let count = LintFixPlanner.maximumEdits / 2 + 1
        let source = Array(String(repeating: "a ", count: count).utf8)
        let edits = (0..<count).map { edit(source, $0 * 2, $0 * 2 + 1, "b") }
        let choice = try selection(source, edits)
        let plan = LintFixPlanner.plan([choice, choice])
        #expect(plan.completeness == .complete && plan.processedSelections == 2)
        #expect(plan.skipped.map(\.reason) == [.duplicate])
        #expect(plan.targets.count == 1 && plan.targets.first?.edits.count == count)
        #expect(try plan.applying(to: [nil: source])[nil] == Array(String(repeating: "b ", count: count).utf8))
    }

    @Test func duplicateTransactionsDoNotConsumeUniqueEditBytes() throws {
        let source: [UInt8] = [97]
        let replacement = Array(repeating: UInt8(98), count: LintFixPlanner.maximumEditBytes / 2)
        let choice = try selection(source, [.init(range: .init(0, 1), expected: source, replacement: replacement)])
        let plan = LintFixPlanner.plan([choice, choice])
        #expect(plan.completeness == .complete && plan.processedSelections == 2)
        #expect(plan.skipped.map(\.reason) == [.duplicate])
        #expect(plan.targets.count == 1 && plan.targets.first?.fixes.count == 1)
        #expect(try plan.applying(to: [nil: source])[nil] == replacement)
    }

    @Test(arguments: ["edits", "bytes"])
    func repeatedTransactionsStillHaveABoundedPreflight(_ kind: String) throws {
        let source: [UInt8]
        let edits: [SuggestedEdit]
        if kind == "edits" {
            let count = LintFixPlanner.maximumEdits / 2 + 1
            source = Array(String(repeating: "a ", count: count).utf8)
            edits = (0..<count).map { edit(source, $0 * 2, $0 * 2 + 1, "b") }
        } else {
            source = [97]
            edits = [.init(range: .init(0, 1), expected: source,
                replacement: Array(repeating: 98, count: LintFixPlanner.maximumEditBytes / 2))]
        }
        let choice = try selection(source, edits)
        let plan = LintFixPlanner.plan(Array(repeating: choice, count: 4))
        #expect(plan.completeness == .fixLimitReached && plan.processedSelections == 0)
        #expect(plan.selectionCount == 4 && plan.targets.isEmpty && plan.skipped.isEmpty)
        #expect(!plan.isApplicable)
    }

    @Test(arguments: ["edits", "bytes"])
    func uniqueTransactionsStillRespectTheOriginalLimits(_ kind: String) throws {
        let source: [UInt8]
        let edits: [SuggestedEdit]
        if kind == "edits" {
            let count = LintFixPlanner.maximumEdits + 1
            source = Array(String(repeating: "a ", count: count).utf8)
            edits = (0..<count).map { edit(source, $0 * 2, $0 * 2 + 1, "b") }
        } else {
            source = [97]
            edits = [.init(range: .init(0, 1), expected: source,
                replacement: Array(repeating: 98, count: LintFixPlanner.maximumEditBytes))]
        }
        let plan = LintFixPlanner.plan([try selection(source, edits)])
        #expect(plan.completeness == .fixLimitReached && plan.processedSelections == 1)
        #expect(plan.targets.isEmpty && !plan.isApplicable)
    }

    @Test func policyChecksStillPrecedeDuplicateClassification() throws {
        let source: [UInt8] = [97], edits = [edit([97], 0, 1, "b")]
        let permitted = try selection(source, edits, rule: "a")
        let review = try selection(source, edits, rule: "b", safety: .reviewRequired)
        let consent = try selection(source, edits, rule: "c", consent: [.reflow])
        let plan = LintFixPlanner.plan([review, permitted, consent, permitted])
        #expect(plan.completeness == .complete && plan.processedSelections == 4)
        #expect(plan.skipped.map(\.reason) == [.duplicate, .reviewRequired, .consentRequired])
        #expect(plan.targets.first?.fixes.count == 1)
    }

    @Test func cancellationDuringEditPreflightReturnsNoProcessedSelections() throws {
        let source = Array("abcdef".utf8)
        let choice = try selection(source, [edit(source, 0, 1, "A"), edit(source, 2, 3, "C"), edit(source, 4, 5, "E")])
        let calls = Mutex(0)
        var control = LintRunControl()
        control.isCancelled = { calls.withLock { $0 += 1; return $0 >= 4 } }
        let plan = LintFixPlanner.plan([choice], control: control)
        #expect(plan.completeness == .cancelled && plan.processedSelections == 0)
        #expect(plan.targets.isEmpty && plan.skipped.isEmpty)
        #expect(calls.withLock { $0 } == 4)
    }
    @Test func rejectedVersionGroupsInvalidateTheWholeMultiDocumentPlan() throws {
        let source = Array("abc".utf8), a = LintDocumentKey(path: "a")!, b = LintDocumentKey(path: "b")!
        let one = try selection(source, [edit(source, 0, 1, "A")], key: a)
        let stale = try selection(source, [edit(source, 1, 2, "B")], key: a, snapshot: LintSnapshotIdentity(Array("abX".utf8)))
        let other = try selection(source, [edit(source, 0, 1, "C")], key: b)
        let plan = LintFixPlanner.plan([one, stale, other])
        #expect(plan.targets.map(\.document) == [b] && plan.completeness == .incompleteContext)
        #expect(throws: LintFixPlanError.self) { try plan.applying(to: [a: source, b: source]) }
    }
}
