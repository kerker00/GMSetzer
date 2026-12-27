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
    /// Generated/paste and selected-document navigation ranges require refreshed
    /// context and are refused when candidate bytes change.
    /// With a supplied complete workspace, context.key selects the document;
    /// its captured workspace context supplies the authoritative host facts.
    /// Both original and candidate are checked in that same immutable scope.
    public static func applySelected(bytes: [UInt8], selections: [LintFixSelection],
                                     parser: MarkdownParser = MarkdownParser(),
                                     context: LintContext = .init(), configuration: LintConfiguration,
                                     workspace: LintWorkspaceSnapshot? = nil,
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
        var runContext = context
        if let workspace {
            guard workspace.isComplete, let key = context.key,
                  workspace.documents.filter({ $0.key == key }).count == 1,
                  workspace.documents.first(where: { $0.key == key })?.document.source == bytes else { throw failure(.invalidSelection, bytes) }
            runContext = workspace.documents.first(where: { $0.key == key })!.context
            runContext.key = key
        }
        func analyze(_ document: Document) throws -> LintReport {
            guard let workspace, let key = context.key else {
                return try LintAnalyzer.analyze(document, context: runContext, configuration: configuration, control: control)
            }
            let documents = workspace.documents.map { $0.key == key ? LintWorkspaceDocument(key: key, document: document, context: runContext) : $0 }
            let snapshot = LintWorkspaceSnapshot(documents: documents, resources: workspace.resources, linkReceipts: workspace.linkReceipts,
                generatedContent: workspace.generatedContent, isComplete: true, slugPolicy: workspace.slugPolicy, navigation: workspace.navigation)
            let native = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration, control: control)
            guard native.completeness == .complete, native.codedIssues.isEmpty,
                  let report = native.documents.first(where: { $0.key == key })?.report else { throw failure(.analysisIncomplete, document.source) }
            return report
        }
        let before = try analyze(original)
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
        let navigationNeedsRefresh = workspace?.navigation?.contains { entry in
            guard entry.source.document == context.key else { return false }
            if case .document = entry.source.location { return false }
            return true
        } ?? false
        guard runContext.pasteFragment == nil, runContext.generatedRegions?.isEmpty != false, !navigationNeedsRefresh else {
            throw failure(.contextNeedsRefresh, bytes)
        }
        try poll()
        let parsed = parser.parse(bytes: candidate)
        try poll()
        guard parsed.diagnostics.isEmpty else { throw failure(.parseDiagnostics, candidate, parsed.diagnostics) }
        guard LintFixSemantics.equal(original, parsed) else { throw failure(.semanticChange, candidate) }
        let after = try analyze(parsed)
        guard after.completeness == .complete, after.directiveIssues.isEmpty else { throw failure(.analysisIncomplete, candidate) }
        try poll()
        return .init(source: candidate, report: after, plan: plan)
    }
}
