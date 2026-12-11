public import SetzerAnalysis
public import SetzerParser
public import SetzerSyntax

/// Conflict handling for the fix-all facade. Unknown future values stop.
public struct LintFixAllConflictPolicy: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    /// Stop before applying any fix in a round with conflicts (the default).
    public static let stop = Self(rawValue: "stop")
    /// Re-plan only whole nonconflicting transactions and reconsider the
    /// deferred findings after an accepted source transformation.
    public static let deferConflicting = Self(rawValue: "defer-conflicting")
}

/// Explicit outcome of a bounded fix-all run. A stop never implies all findings
/// were fixed; inspect the final report and any rejected candidate report.
public struct LintFixAllStopReason: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let converged = Self(rawValue: "converged")
    public static let noApplicableFixes = Self(rawValue: "no-applicable-fixes")
    public static let roundLimit = Self(rawValue: "round-limit")
    public static let repeatedState = Self(rawValue: "repeated-state")
    public static let conflict = Self(rawValue: "conflict")
    public static let incomplete = Self(rawValue: "incomplete")
}
public struct LintFixAllIssueCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let cancelled = Self(rawValue: "cancelled")
    public static let sourceLimit = Self(rawValue: "source-limit")
    public static let parseDiagnostics = Self(rawValue: "parse-diagnostics")
    public static let analysisIncomplete = Self(rawValue: "analysis-incomplete")
    public static let contextNeedsRefresh = Self(rawValue: "context-needs-refresh")
    public static let contextKeyChanged = Self(rawValue: "context-key-changed")
    public static let semanticChange = Self(rawValue: "semantic-change")
    public static let planIncomplete = Self(rawValue: "plan-incomplete")
}
public struct LintFixAllIssue: Sendable {
    public let code: LintFixAllIssueCode
    /// Identity owning any parser diagnostic ranges; may identify an unaccepted
    /// candidate reconstructible from `lastPlan` and the returned source.
    public let snapshot: LintSnapshotIdentity?
    public let parseDiagnostics: [ParseDiagnostic]
}
public struct LintFixRound: Hashable, Sendable {
    public let before: LintSnapshotIdentity
    public let after: LintSnapshotIdentity
    public let fixesApplied: Int
    /// Whole fix transactions deferred due to conflicts in the `before`
    /// snapshot. Recomputed each round; not a cumulative count of findings.
    public let deferredFixes: Int
}
public struct LintFixAllResult: Sendable {
    public let source: [UInt8]
    /// Number of accepted source transformations, at most ten.
    public var rounds: Int { history.count }
    public let history: [LintFixRound]
    /// Analysis of `source`; nil if preflight/cancellation prevented analysis.
    public let report: LintReport?
    public var findings: [LintFinding] { report?.findings ?? [] }
    public let stopReason: LintFixAllStopReason
    public let issue: LintFixAllIssue?
    /// Most recent plan for `source`. When deferring conflicts this can be the
    /// nonconflicting remainder used for an attempted candidate. A `conflict`
    /// stop retains the original conflicting plan for that snapshot.
    public let lastPlan: LintFixPlan?
    /// A candidate that failed reanalysis, retained separately from `source`.
    public let rejectedReport: LintReport?
}

/// The parse-owning lint facade. The parser configuration is validated first;
/// context still declares the report dialect and selected extension facts.
public enum MarkdownLint {
    /// Parses once and analyzes without effects. Runtime parser diagnostics
    /// throw instead of being hidden by a potentially clean lint report.
    public static func lint(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                            context: LintContext = .init(), configuration: LintConfiguration,
                            control: LintRunControl = .init()) throws -> LintReport {
        let parser = try parser.validated()
        guard !control.isCancelled() else { throw MarkdownLintError(issue: .init(code: .cancelled, snapshot: nil, parseDiagnostics: [])) }
        let limit = max(0, min(control.maximumWorkspaceBytes, LintFixPlanner.maximumSourceBytes))
        guard bytes.count <= limit else { throw MarkdownLintError(issue: .init(code: .sourceLimit, snapshot: nil, parseDiagnostics: [])) }
        let document = parser.parse(bytes: bytes)
        guard document.diagnostics.isEmpty else { throw MarkdownLintError(issue: .init(code: .parseDiagnostics, snapshot: LintSnapshotIdentity(bytes), parseDiagnostics: document.diagnostics)) }
        return try LintAnalyzer.analyze(document, context: context, configuration: configuration, control: control)
    }
    /// Applies permitted fixes in bounded rounds; unsuccessful candidates are
    /// not accepted. Parser diagnostics and source/output limits return issues.
    /// Stops on conflicts; use the explicit conflict-policy overload to defer.
    ///
    /// - Throws: `ConfigurationError` for an invalid parser configuration;
    ///   `DiagnosticError` for malformed rule findings/fixes (including stale
    ///   expected bytes); `LintWorkspaceError` for invalid host ranges checked
    ///   during analysis; or `LintFixPlanError` for plan validation failures
    ///   other than `outputLimitReached`, which returns a `sourceLimit` issue.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              context: LintContext = .init(), configuration: LintConfiguration,
                              policy: LintFixPolicy = .init(), maximumRounds: Int = 10) throws -> LintFixAllResult {
        try fixAll(bytes: bytes, parser: parser, context: context, configuration: configuration,
                   policy: policy, maximumRounds: maximumRounds, control: .init())
    }
    /// Bounded fix-all with explicit cancellation and work controls.
    /// Uses the default stop-on-conflict policy.
    ///
    /// - Throws: `ConfigurationError`, `DiagnosticError`, `LintWorkspaceError`
    ///   or `LintFixPlanError` from parser configuration, rule/host validation or
    ///   plan application. `outputLimitReached` returns a `sourceLimit` issue.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              context: LintContext = .init(), configuration: LintConfiguration,
                              policy: LintFixPolicy = .init(), maximumRounds: Int = 10,
                              control: LintRunControl) throws -> LintFixAllResult {
        try run(bytes, parser: parser, context: { _ in context }, refreshesContext: false,
                configuration: configuration, policy: policy, maximumRounds: maximumRounds, control: control)
    }
    /// Refreshes source-bound ranges/facts for every candidate. nil declines an
    /// input; logical document identity must stay unchanged across the run.
    /// Uses the default stop-on-conflict policy.
    ///
    /// - Throws: `ConfigurationError`, `DiagnosticError`, `LintWorkspaceError`
    ///   or `LintFixPlanError` from parser configuration, rule/host validation or
    ///   plan application. `outputLimitReached` returns a `sourceLimit` issue.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              contextForSnapshot: @Sendable ([UInt8]) -> LintContext?,
                              configuration: LintConfiguration, policy: LintFixPolicy = .init(),
                              maximumRounds: Int = 10, control: LintRunControl = .init()) throws -> LintFixAllResult {
        try run(bytes, parser: parser, context: contextForSnapshot, refreshesContext: true,
                configuration: configuration, policy: policy, maximumRounds: maximumRounds, control: control)
    }
    /// Bounded fix-all with explicit conflict handling. Existing overloads stop
    /// on conflicts. Deferral re-plans only whole nonconflicting transactions;
    /// an empty remainder still stops with `conflict`.
    ///
    /// - Throws: `ConfigurationError`, `DiagnosticError`, `LintWorkspaceError`
    ///   or `LintFixPlanError`. `outputLimitReached` returns a `sourceLimit` issue.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              context: LintContext = .init(), configuration: LintConfiguration,
                              conflictPolicy: LintFixAllConflictPolicy, policy: LintFixPolicy = .init(),
                              maximumRounds: Int = 10, control: LintRunControl = .init()) throws -> LintFixAllResult {
        try run(bytes, parser: parser, context: { _ in context }, refreshesContext: false,
                configuration: configuration, policy: policy, maximumRounds: maximumRounds, control: control,
                conflictPolicy: conflictPolicy)
    }
    /// Explicit conflict handling while refreshing source-bound context for
    /// every candidate. nil declines the candidate; document identity must stay
    /// unchanged. All normal validation and semantic checks still apply.
    ///
    /// - Throws: `ConfigurationError`, `DiagnosticError`, `LintWorkspaceError`
    ///   or `LintFixPlanError`. `outputLimitReached` returns a `sourceLimit` issue.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              contextForSnapshot: @Sendable ([UInt8]) -> LintContext?,
                              configuration: LintConfiguration, conflictPolicy: LintFixAllConflictPolicy,
                              policy: LintFixPolicy = .init(), maximumRounds: Int = 10,
                              control: LintRunControl = .init()) throws -> LintFixAllResult {
        try run(bytes, parser: parser, context: contextForSnapshot, refreshesContext: true,
                configuration: configuration, policy: policy, maximumRounds: maximumRounds, control: control,
                conflictPolicy: conflictPolicy)
    }
    // The internal catalogue parameter lets focused tests exercise the shared
    // pipeline; public entry points use the built-in catalogue.
    static func run(_ bytes: [UInt8], parser: MarkdownParser, context: @Sendable ([UInt8]) -> LintContext?,
                            refreshesContext: Bool, configuration: LintConfiguration, policy: LintFixPolicy,
                            maximumRounds: Int, control: LintRunControl,
                            catalog: LintRuleCatalog = .builtIn,
                            conflictPolicy: LintFixAllConflictPolicy = .stop) throws -> LintFixAllResult {
        let parser = try parser.validated(), limit = max(0, min(control.maximumWorkspaceBytes, LintFixPlanner.maximumSourceBytes))
        let maximum = max(0, min(maximumRounds, 10))
        var source = bytes, history: [LintFixRound] = [], report: LintReport?, document: Document?, selectedContext: LintContext?
        var plan: LintFixPlan?, seen: Set<LintSnapshotIdentity> = []
        func result(_ stop: LintFixAllStopReason, _ code: LintFixAllIssueCode? = nil,
                    snapshot: LintSnapshotIdentity? = nil, diagnostics: [ParseDiagnostic] = [], rejected: LintReport? = nil) -> LintFixAllResult {
            .init(source: source, history: history, report: report, stopReason: stop,
                  issue: code.map { .init(code: $0, snapshot: snapshot, parseDiagnostics: diagnostics) },
                  lastPlan: plan, rejectedReport: rejected)
        }
        guard source.count <= limit else { return result(.incomplete, .sourceLimit) }
        while true {
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            if selectedContext == nil {
                guard let value = context(source) else { return result(.incomplete, .contextNeedsRefresh) }
                selectedContext = value
            }
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            let currentContext = selectedContext!
            if document == nil { document = parser.parse(bytes: source) }
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            if report == nil { report = try LintAnalyzer.analyze(document!, context: currentContext, configuration: configuration, catalog: catalog, control: control) }
            let identity = LintSnapshotIdentity(source)
            if !document!.diagnostics.isEmpty { return result(.incomplete, .parseDiagnostics, snapshot: identity, diagnostics: document!.diagnostics) }
            guard report!.completeness == .complete, report!.directiveIssues.isEmpty else { return result(.incomplete, .analysisIncomplete, snapshot: identity) }
            if report!.findings.isEmpty { return result(.converged) }
            seen.insert(identity)
            let selections = report!.findings.compactMap { finding -> LintFixSelection? in
                guard !finding.fixes.isEmpty else { return nil }
                let index = finding.fixes.firstIndex(where: policy.permits) ?? 0
                return .init(document: currentContext.key, snapshot: identity, finding: finding, fixIndex: index)
            }
            plan = LintFixPlanner.plan(selections, policy: policy, control: control)
            var deferredFixes = 0
            if conflictPolicy == .deferConflicting, plan!.completeness == .complete, !plan!.conflicts.isEmpty {
                // Targets already exclude every whole transaction involved in
                // any conflict. Re-plan their selections rather than applying
                // an otherwise inapplicable plan or choosing conflict winners.
                let remaining = plan!.targets.flatMap(\.selections)
                if !remaining.isEmpty {
                    deferredFixes = plan!.skipped.reduce(0) { $0 + ($1.reason == .conflict ? 1 : 0) }
                    plan = LintFixPlanner.plan(remaining, policy: policy, control: control)
                }
            }
            guard plan!.completeness == .complete else {
                let code: LintFixAllIssueCode = plan!.completeness == .cancelled ? .cancelled : .planIncomplete
                return result(.incomplete, code, snapshot: identity)
            }
            if !plan!.conflicts.isEmpty { return result(.conflict) }
            if plan!.targets.isEmpty { return result(.noApplicableFixes) }
            if history.count >= maximum { return result(.roundLimit) }
            if !refreshesContext && (currentContext.pasteFragment != nil || currentContext.generatedRegions?.isEmpty == false) {
                return result(.incomplete, .contextNeedsRefresh, snapshot: identity)
            }
            let next: [UInt8]
            do {
                next = try plan!.applying(to: [currentContext.key: source])[currentContext.key]!
            } catch let error as LintFixPlanError where error.code == .outputLimitReached {
                return result(.incomplete, .sourceLimit, snapshot: identity)
            }
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            let nextIdentity = LintSnapshotIdentity(next)
            if seen.contains(nextIdentity) { return result(.repeatedState) }
            guard let nextContext = context(next) else { return result(.incomplete, .contextNeedsRefresh, snapshot: nextIdentity) }
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            guard nextContext.key == currentContext.key else { return result(.incomplete, .contextKeyChanged, snapshot: nextIdentity) }
            let nextDocument = parser.parse(bytes: next)
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            guard nextDocument.diagnostics.isEmpty else { return result(.incomplete, .parseDiagnostics, snapshot: nextIdentity, diagnostics: nextDocument.diagnostics) }
            let safeOnly = plan!.targets.flatMap(\.selections).allSatisfy { $0.finding.fixes[$0.fixIndex].safety == .safe }
            if safeOnly && !LintFixSemantics.equal(document!, nextDocument) { return result(.incomplete, .semanticChange, snapshot: nextIdentity) }
            let nextReport = try LintAnalyzer.analyze(nextDocument, context: nextContext, configuration: configuration, catalog: catalog, control: control)
            guard nextReport.completeness == .complete, nextReport.directiveIssues.isEmpty else { return result(.incomplete, .analysisIncomplete, snapshot: nextIdentity, rejected: nextReport) }
            guard !control.isCancelled() else { return result(.incomplete, .cancelled) }
            history.append(.init(before: identity, after: nextIdentity,
                                 fixesApplied: plan!.targets.reduce(0) { $0 + $1.fixes.count }, deferredFixes: deferredFixes))
            source = next; selectedContext = nextContext; document = nextDocument; report = nextReport; plan = nil
        }
    }
}
public struct MarkdownLintError: Error, Sendable {
    public let issue: LintFixAllIssue
}
