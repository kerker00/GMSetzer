public import SetzerAnalysis
public import SetzerParser
public import SetzerSyntax

/// A checked one-round selection. Both the report and candidate own `source`.
/// Returned only after fresh membership, byte, policy and semantic validation.
public struct LintSelectedFixResult: Sendable {
    public let source: [UInt8]
    public let report: LintReport
    public let plan: LintFixPlan
}

extension LintFixAllIssueCode {
    /// A selection was not a permitted finding of the freshly analyzed source.
    public static let invalidSelection = Self(rawValue: "invalid-selection")
}

extension MarkdownLint {
    /// Applies exactly the supplied safe native selections without filesystem
    /// effects. Old, foreign, policy-excluded or conflicting selections throw.
    /// Generated/paste ranges require a refreshed context and are refused here.
    public static func applySelected(bytes: [UInt8], selections: [LintFixSelection],
                                     parser: MarkdownParser = MarkdownParser(),
                                     context: LintContext = .init(), configuration: LintConfiguration,
                                     control: LintRunControl = .init()) throws -> LintSelectedFixResult {
        let parser = try parser.validated()
        func failure(_ code: LintFixAllIssueCode, _ source: [UInt8], _ diagnostics: [ParseDiagnostic] = []) -> MarkdownLintError {
            .init(issue: .init(code: code, snapshot: LintSnapshotIdentity(source), parseDiagnostics: diagnostics))
        }
        func poll() throws {
            if control.isCancelled() { throw failure(.cancelled, bytes) }
        }
        try poll()
        guard bytes.count <= max(0, min(control.maximumWorkspaceBytes, LintFixPlanner.maximumSourceBytes)) else {
            throw failure(.sourceLimit, bytes)
        }
        guard selections.count <= LintFixPlanner.maximumSelections else { throw failure(.planIncomplete, bytes) }
        let original = parser.parse(bytes: bytes)
        try poll()
        guard original.diagnostics.isEmpty else { throw failure(.parseDiagnostics, bytes, original.diagnostics) }
        let before = try LintAnalyzer.analyze(original, context: context, configuration: configuration, control: control)
        guard before.completeness == .complete, before.directiveIssues.isEmpty else { throw failure(.analysisIncomplete, bytes) }
        let identity = LintSnapshotIdentity(bytes), findings = Set(before.findings), policy = LintFixPolicy()
        for selection in selections {
            try poll()
            guard selection.document == context.key, selection.snapshot == identity,
                  findings.contains(selection.finding), selection.finding.fixes.indices.contains(selection.fixIndex),
                  policy.permits(selection.finding.fixes[selection.fixIndex]) else { throw failure(.invalidSelection, bytes) }
        }
        let plan = LintFixPlanner.plan(selections, policy: policy, control: control)
        try poll()
        guard plan.isApplicable else { throw failure(.planIncomplete, bytes) }
        let candidate = try plan.applying(to: [context.key: bytes])[context.key] ?? bytes
        if candidate == bytes { return .init(source: bytes, report: before, plan: plan) }
        guard context.pasteFragment == nil, context.generatedRegions?.isEmpty != false else { throw failure(.contextNeedsRefresh, bytes) }
        try poll()
        let parsed = parser.parse(bytes: candidate)
        try poll()
        guard parsed.diagnostics.isEmpty else { throw failure(.parseDiagnostics, candidate, parsed.diagnostics) }
        guard LintFixSemantics.equal(original, parsed) else { throw failure(.semanticChange, candidate) }
        let after = try LintAnalyzer.analyze(parsed, context: context, configuration: configuration, control: control)
        guard after.completeness == .complete, after.directiveIssues.isEmpty else { throw failure(.analysisIncomplete, candidate) }
        try poll()
        return .init(source: candidate, report: after, plan: plan)
    }
}
