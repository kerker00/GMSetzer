import GMSetzer

/// Independently generated advisory-plan and parse-owning fix-all workloads.
public enum FixLintWorkload {
    public static let name = "fix-transactions-v1"
    public enum Failure: Error { case configuration, ineligible }
    public enum PlanKind: String, CaseIterable, Sendable { case clean, duplicate, conflict, stale }
    public enum AllKind: String, CaseIterable, Sendable { case whitespace, chain, cycle }

    public struct PlanInput: Sendable {
        public let count: Int
        public let selections: [LintFixSelection]
        public let snapshots: [LintDocumentKey?: [UInt8]]
        public let expected: [LintDocumentKey?: [UInt8]]
    }
    public struct AllInput: Sendable {
        public let kind: AllKind
        public let count: Int
        public let source: [UInt8]
        public let expected: [UInt8]
        public let configuration: LintConfiguration
        public let policy: LintFixPolicy
    }

    public static func key(_ index: Int) -> LintDocumentKey { LintDocumentKey(path: "fix-\(index).md")! }

    public static func whitespaceConfiguration() throws -> LintConfiguration {
        try configuration(.trailingSpaces)
    }
    private static func configuration(_ rule: LintRuleID, options: LintObject = .empty) throws -> LintConfiguration {
        let compiled = LintConfigurationCompiler.compile([.init(origin: name, assignments: [
            .init(selector: rule.rawValue, setting: .init(enabled: true, options: options))])])
        guard compiled.issues.isEmpty else { throw Failure.configuration }
        return compiled.configuration
    }

    /// Setup includes generation, parsing, analysis and selection fingerprints.
    public static func planInput(count: Int) throws -> PlanInput {
        precondition((1...1_000).contains(count))
        let parser = MarkdownParser(), configuration = try whitespaceConfiguration()
        var selections: [LintFixSelection] = []
        var snapshots: [LintDocumentKey?: [UInt8]] = [:], expected: [LintDocumentKey?: [UInt8]] = [:]
        for index in 0..<count {
            let source = Array("# Record \(index) \n\nBody \(index). ".utf8)
            let document = parser.parse(bytes: source)
            let report = try LintAnalyzer.analyze(document, configuration: configuration)
            guard document.diagnostics.isEmpty, report.completeness == .complete,
                  report.skippedRules.isEmpty, report.directiveIssues.isEmpty,
                  report.findings.count == 2, report.findings.allSatisfy({ $0.fixes.count == 1 }) else {
                throw Failure.ineligible
            }
            let identity = LintSnapshotIdentity(source), key = key(index)
            selections += report.findings.map { .init(document: key, snapshot: identity, finding: $0) }
            snapshots[key] = source
            expected[key] = Array("# Record \(index)\n\nBody \(index).".utf8)
        }
        return PlanInput(count: count, selections: selections, snapshots: snapshots, expected: expected)
    }

    /// Native final-newline conflicts with trailing-space deletion at EOF.
    /// The stale control deliberately supplies a mismatched host fingerprint.
    public static func selections(_ input: PlanInput, kind: PlanKind) throws -> [LintFixSelection] {
        guard let first = input.selections.first else { throw Failure.ineligible }
        switch kind {
        case .clean: return input.selections
        case .duplicate: return input.selections + [first]
        case .stale:
            var bytes = input.snapshots[first.document]!
            bytes[0] = 33
            return input.selections + [.init(document: first.document, snapshot: LintSnapshotIdentity(bytes), finding: first.finding)]
        case .conflict:
            let source = input.snapshots[first.document]!
            let report = try LintAnalyzer.analyze(MarkdownParser().parse(bytes: source),
                configuration: configuration(.finalNewline))
            guard report.completeness == .complete, report.findings.count == 1,
                  report.findings[0].fixes.count == 1 else { throw Failure.ineligible }
            return input.selections + [.init(document: first.document, snapshot: first.snapshot, finding: report.findings[0])]
        }
    }

    public static func eligible(_ plan: LintFixPlan, input: PlanInput, kind: PlanKind) -> Bool {
        let extra = kind == .clean ? 0 : 1
        guard plan.selectionCount == 2 * input.count + extra,
              plan.processedSelections == plan.selectionCount else { return false }
        switch kind {
        case .clean, .duplicate:
            return plan.isApplicable && plan.completeness == .complete && plan.conflicts.isEmpty
                && plan.targets.count == input.count && plan.targets.reduce(0, { $0 + $1.edits.count }) == 2 * input.count
                && plan.skipped.map(\.reason) == (kind == .duplicate ? [.duplicate] : [])
        case .conflict:
            return !plan.isApplicable && plan.completeness == .complete && plan.conflicts.count == 1
                && plan.skipped.count == 2 && plan.skipped.allSatisfy { $0.reason == .conflict }
                && plan.targets.reduce(0, { $0 + $1.edits.count }) == 2 * input.count - 1
        case .stale:
            return !plan.isApplicable && plan.completeness == .incompleteContext && plan.conflicts.isEmpty
                && plan.skipped.count == 3 && plan.skipped.allSatisfy { $0.reason == .stale }
                && plan.targets.count == input.count - 1
        }
    }

    public static func allInput(count: Int, kind: AllKind) throws -> AllInput {
        precondition((1...1_000).contains(count))
        var source = "", expected = ""
        for index in 0..<count {
            source += kind == .whitespace ? "Record \(index). \n\n" : "Record \(index) foo.\n\n"
            expected += kind == .whitespace ? "Record \(index).\n\n" : "Record \(index) \(kind == .chain ? "baz" : "bar").\n\n"
        }
        var policy = LintFixPolicy()
        let configuration: LintConfiguration
        if kind == .whitespace { configuration = try whitespaceConfiguration() }
        else {
            policy.allowReviewRequired = true
            func replacement(_ a: String, _ b: String) -> LintValue {
                .object(LintObject([("term", .string(a)), ("replacement", .string(b))])!)
            }
            configuration = try self.configuration(.forbiddenTerms, options: LintObject([
                ("replacements", .array([replacement("foo", "bar"), replacement("bar", kind == .chain ? "baz" : "foo")]))])!)
        }
        return AllInput(kind: kind, count: count, source: Array(source.utf8), expected: Array(expected.utf8),
                        configuration: configuration, policy: policy)
    }

    /// Scope includes initial parse/analysis, every plan/application, semantic
    /// validation, candidate reparse/reanalysis and fresh final report.
    public static func run(_ input: AllInput, maximumRounds: Int = 3) throws -> LintFixAllResult {
        try MarkdownLint.fixAll(bytes: input.source, configuration: input.configuration,
                                policy: input.policy, maximumRounds: maximumRounds)
    }

    public static func eligible(_ result: LintFixAllResult, input: AllInput) -> Bool {
        result.source == input.expected && result.report?.source == result.source
            && result.report?.completeness == .complete && result.issue == nil && result.rejectedReport == nil
            && result.report?.skippedRules.isEmpty == true && result.report?.directiveIssues.isEmpty == true
            && result.rounds == (input.kind == .chain ? 2 : 1)
            && result.stopReason == (input.kind == .cycle ? .repeatedState : .converged)
            && result.findings.count == (input.kind == .cycle ? input.count : 0)
            && result.history.allSatisfy { $0.fixesApplied == input.count && $0.deferredFixes == 0 }
    }

    public static func digest(_ bytes: [UInt8]) -> String {
        let digits = Array("0123456789abcdef".utf8)
        return String(decoding: LintSnapshotIdentity(bytes).digest.flatMap {
            [digits[Int($0 >> 4)], digits[Int($0 & 15)]]
        }, as: UTF8.self)
    }
    /// Canonical length-prefixed UTF-8 fields; neither hash iteration nor
    /// platform JSON formatting determines these input/plan identities.
    public static func framed(_ fields: [String]) -> [UInt8] {
        fields.flatMap { Array("\($0.utf8.count):".utf8) + Array($0.utf8) }
    }
    public static func snapshotBytes(_ snapshots: [LintDocumentKey?: [UInt8]]) -> [UInt8] {
        framed(snapshots.keys.sorted { ($0?.rawValue ?? "") < ($1?.rawValue ?? "") }.flatMap {
            [$0?.rawValue ?? "@", String(decoding: snapshots[$0]!, as: UTF8.self)]
        })
    }
    public static func planBytes(_ plan: LintFixPlan) -> [UInt8] {
        func selection(_ value: LintFixSelection) -> [String] {
            [value.document?.rawValue ?? "@", String(value.snapshot.byteCount),
             value.snapshot.digest.map { String($0) }.joined(separator: ","),
             value.finding.rule.rawValue, String(value.fixIndex)]
        }
        var fields = ["fix-plan-v1", plan.completeness.rawValue, String(plan.selectionCount), String(plan.processedSelections)]
        for target in plan.targets {
            fields += ["target", target.document?.rawValue ?? "@", String(target.snapshot.byteCount),
                       target.snapshot.digest.map { String($0) }.joined(separator: ",")]
            for value in target.selections { fields += ["selection"] + selection(value) }
            for edit in target.edits {
                fields += ["edit", String(edit.range.lowerBound), String(edit.range.upperBound),
                           String(decoding: edit.expected, as: UTF8.self), String(decoding: edit.replacement, as: UTF8.self)]
            }
        }
        for skip in plan.skipped {
            fields += ["skip", skip.reason.rawValue] + selection(skip.selection)
                + skip.missingConsent.map(\.rawValue).sorted()
        }
        for conflict in plan.conflicts {
            fields += ["conflict", conflict.document?.rawValue ?? "@", String(conflict.range.lowerBound), String(conflict.range.upperBound)]
            for value in conflict.selections { fields += ["selection"] + selection(value) }
        }
        return framed(fields)
    }
}
