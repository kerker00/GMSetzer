public import SetzerSyntax

/// Resource limits and cancellation for one analysis run.
///
/// Callers can lower the limits; values above the defaults are clamped to
/// them. Exceeding a limit or cancelling is never reported as a clean pass.
/// Rule code is trusted compiled code: limits cannot interrupt a rule in the
/// middle of its work and establish no hard total time or memory guarantee.
public struct LintRunControl: Sendable {
    public static let defaultMaximumFindings = 10_000
    public static let defaultMaximumDocuments = 10_000
    public static let defaultMaximumWorkspaceBytes = 256 << 20
    public static let defaultMaximumDirectives = 10_000

    /// Findings kept per document.
    public var maximumFindings = defaultMaximumFindings
    /// Documents in one workspace snapshot.
    public var maximumDocuments = defaultMaximumDocuments
    /// Total supplied source bytes in one workspace snapshot.
    public var maximumWorkspaceBytes = defaultMaximumWorkspaceBytes
    /// Inline directive comments interpreted per document.
    public var maximumDirectives = defaultMaximumDirectives
    /// Polled between rules and on every emitted finding.
    public var isCancelled: @Sendable () -> Bool = { false }

    public init() {}

    var findingLimit: Int { max(0, min(maximumFindings, Self.defaultMaximumFindings)) }
    var directiveLimit: Int { max(0, min(maximumDirectives, Self.defaultMaximumDirectives)) }
}

/// Whether a report covers everything that was requested. Open set.
public struct LintCompleteness: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Every enabled, runnable rule ran to completion.
    public static let complete = LintCompleteness(rawValue: "complete")
    /// More findings existed than `maximumFindings`; later ones are missing.
    public static let findingLimitReached = LintCompleteness(rawValue: "finding-limit-reached")
    /// The run was cancelled; findings are partial.
    public static let cancelled = LintCompleteness(rawValue: "cancelled")
    /// At least one enabled rule was skipped; see `skippedRules`.
    public static let incompleteContext = LintCompleteness(rawValue: "incomplete-context")
    /// A workspace source, document or supplied-fact preflight limit was reached.
    public static let workspaceLimitReached = LintCompleteness(rawValue: "workspace-limit-reached")
    /// A fix-planning selection, edit, source or collision allowance was reached.
    public static let fixLimitReached = LintCompleteness(rawValue: "fix-limit-reached")
    /// Too many inline directives; rules did not run with a partial suppression map.
    public static let directiveLimitReached = LintCompleteness(rawValue: "directive-limit-reached")
}

/// Why an enabled rule did not run. Open set.
public struct LintSkipReason: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// A required context fact is missing; `detail` names it.
    public static let missingRequirement = LintSkipReason(rawValue: "missing-requirement")
    /// A required parser extension is not listed in the context; `detail` names it.
    public static let missingExtension = LintSkipReason(rawValue: "missing-extension")
    /// The rule needs a workspace snapshot.
    public static let workspaceScope = LintSkipReason(rawValue: "workspace-scope")
    /// The configuration names a rule the catalogue does not contain.
    public static let unknownRule = LintSkipReason(rawValue: "unknown-rule")
    /// The rule encountered a declared, unsupported source grammar.
    public static let unsupportedSyntax = LintSkipReason(rawValue: "unsupported-syntax")
    /// Suppression auditing could not start because ordinary analysis or
    /// directive preparation was incomplete. `detail` is the run's
    /// `LintCompleteness.rawValue`.
    public static let incompleteRun = LintSkipReason(rawValue: "incomplete-run")
}

public struct LintSkippedRule: Hashable, Sendable {
    public let rule: LintRuleID
    public let reason: LintSkipReason
    /// Legacy detail; also retained verbatim as `message.defaultText`.
    public let detail: String
    /// Localise with `LintMessages`. The default text is exactly `detail`;
    /// reason identifiers and host-supplied values remain structured arguments.
    public let message: DiagnosticMessage

    init(rule: LintRuleID, reason: LintSkipReason, detail: String, message: DiagnosticMessage? = nil) {
        self.rule = rule
        self.reason = reason
        self.detail = detail
        self.message = message ?? LintMessages.skipMessage(reason: reason, detail: detail)
    }
}

/// One finding with its rule identity and fix metadata.
public struct LintFinding: Hashable, Sendable {
    public let rule: LintRuleID
    /// The portable finding; its `code` is `rule.rawValue`.
    public let diagnostic: DocumentDiagnostic
    /// Stable tie-breaker between findings of one rule at one location.
    public let discriminator: String
    /// Safety metadata, parallel to `diagnostic.fixes`.
    public let fixes: [LintFixDescriptor]

    init(rule: LintRuleID, diagnostic: DocumentDiagnostic, discriminator: String = "",
         fixes: [LintFixDescriptor] = []) {
        precondition(diagnostic.code == rule.rawValue, "finding code must be its rule ID")
        precondition(fixes.map(\.fix) == diagnostic.fixes, "fix metadata must parallel the diagnostic's fixes")
        self.rule = rule
        self.diagnostic = diagnostic
        self.discriminator = discriminator
        self.fixes = fixes
    }
}

/// Findings of one analysis over an exact source snapshot.
public struct LintReport: Sendable {
    public let source: [UInt8]
    public let configurationIdentity: String
    /// Ordered by location (document-level first, then start offset, line
    /// before range, end offset), rule ID, discriminator and emission order.
    public let findings: [LintFinding]
    public let completeness: LintCompleteness
    /// Enabled rules that did not run, sorted by rule ID.
    public let skippedRules: [LintSkippedRule]
    /// Invalid or unsupported inline comments in original document coordinates.
    /// These are never suppressed and are not part of `diagnosticReport`.
    public let directiveIssues: [LintDirectiveIssue]
    /// The same findings as a validated 1.0 report, in its own order.
    public let diagnosticReport: DiagnosticReport
}

/// Pure single-document analysis of an existing parse.
public enum LintAnalyzer {
    public static let provider = "gmsetzer.lint"
    public static let version = GMSetzerVersion.current

    /// Runs every enabled rule over one shared walk of the document.
    /// No reparse, no rendering, no source mutation and no effects.
    ///
    /// - Throws: a diagnostic validation error if a constructed finding
    ///   violates its contract.
    public static func analyze(_ document: Document, context: LintContext = .init(),
                               configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> LintReport {
        try run(document, context: context, configuration: configuration, catalog: catalog, control: control).report
    }

    static func run(_ document: Document, context: LintContext, configuration: LintConfiguration,
                    catalog: LintRuleCatalog, control: LintRunControl, workspace: WorkspaceFacts? = nil)
        throws -> (report: LintReport, cross: [LintWorkspaceFinding]) {
#if GMSETZER_ANALYSIS_PROBE
        let runTimer = AnalysisProbeTimer("document-total-inclusive")
        defer { runTimer.stop() }
        let setupTimer = AnalysisProbeTimer("rule-selection")
#endif
        let enabled = configuration.effectiveRules(for: context.key)
        var skipped: [LintSkippedRule] = []
        var runnable: [(rule: any LintRule, setting: LintEffectiveRule)] = []
        for setting in enabled {
            guard let rule = catalog.rule(for: setting.id) else {
                skipped.append(LintSkippedRule(rule: setting.id, reason: .unknownRule, detail: ""))
                continue
            }
            if let reason = skipReason(rule.descriptor, context: context, options: setting.options, workspace: workspace) {
                // Preset members that need an absent extension simply do not apply.
                if reason.reason == .missingExtension && setting.whenExtensionsPresent { continue }
                skipped.append(LintSkippedRule(rule: setting.id, reason: reason.reason, detail: reason.detail))
            } else {
                runnable.append((rule, setting))
            }
        }

#if GMSETZER_ANALYSIS_PROBE
        setupTimer.stop()
#endif
        var completeness: LintCompleteness = skipped.isEmpty ? .complete : .incompleteContext
        var sink = LintSink(source: document.source, limit: control.findingLimit, isCancelled: control.isCancelled,
                            fixes: configuration.fixes)
        var directives: LintDirectives?
        if !runnable.isEmpty {
            let walk = LintWalk(document: document, context: context,
                                enabled: Set(runnable.map(\.setting.id)), workspace: workspace,
                                preferRecommendedIndex: runnable.contains { $0.rule is RecommendedRule })
            do {
#if GMSETZER_ANALYSIS_PROBE
                let directiveTimer = AnalysisProbeTimer("directives")
                defer { directiveTimer.stop() }
#endif
                directives = try LintDirectives(walk: walk, policy: configuration.directives,
                                               catalog: catalog, control: control)
                walk.directives = directives
                sink.directives = directives
            } catch LintStop.cancelled { completeness = .cancelled }
            catch LintStop.directiveLimit { completeness = .directiveLimitReached }
            // Unused suppressions can be judged only after all ordinary rules.
            let ordered = runnable.filter { $0.setting.id != .unusedSuppression }
                + runnable.filter { $0.setting.id == .unusedSuppression }
            var unusedSuppressionStarted = false
            for (rule, setting) in ordered {
                guard completeness != .cancelled && completeness != .directiveLimitReached else { break }
                if setting.id == .unusedSuppression && completeness != .complete { continue }
                do {
                    guard !control.isCancelled() else { throw LintStop.cancelled }
                    if setting.id == .unusedSuppression { unusedSuppressionStarted = true }
                    let before = sink.findings.count
                    defer { assertTranslated(sink.findings[before...], rule: rule, catalog: catalog) }
#if GMSETZER_ANALYSIS_PROBE
                    let ruleTimer = AnalysisProbeTimer("rule-inclusive", rule: setting.id.rawValue)
                    defer { ruleTimer.stop() }
#endif
                    try rule.check(walk, setting: setting, into: &sink)
                } catch LintStop.cancelled {
                    completeness = .cancelled
                    break
                } catch LintStop.findingLimit {
                    completeness = .findingLimitReached
                    break
                } catch let problem as LintUnsupportedSyntax {
                    skipped.append(LintSkippedRule(rule: setting.id, reason: .unsupportedSyntax,
                                                   detail: problem.detail, message: problem.message))
                    completeness = .incompleteContext
                }
            }
            // Early stops can bypass the final rule entirely. Report its
            // deferral once, without replacing an earlier prerequisite skip.
            if !unusedSuppressionStarted && completeness != .complete,
               runnable.contains(where: { $0.setting.id == .unusedSuppression }) {
                skipped.append(LintSkippedRule(rule: .unusedSuppression, reason: .incompleteRun,
                                               detail: completeness.rawValue))
            }
        }

#if GMSETZER_ANALYSIS_PROBE
        let finalTimer = AnalysisProbeTimer("final-assembly-inclusive")
        defer { finalTimer.stop() }
#endif
        let ordered = order(sink.findings)
        let findings = ordered.map { sink.findings[$0] }.filter { catalog.descriptor(for: $0.rule)?.scope != .workspace }
        let cross = ordered.compactMap { index -> LintWorkspaceFinding? in
            let finding = sink.findings[index]
            guard catalog.descriptor(for: finding.rule)?.scope == .workspace else { return nil }
            return LintWorkspaceFinding(finding: finding,
                location: .init(document: context.key!, location: finding.diagnostic.location),
                related: sink.workspaceRelated[index] ?? [])
        }
        let configurationIdentity = configuration.identity
#if GMSETZER_ANALYSIS_PROBE
        let reportTimer = AnalysisProbeTimer("diagnostic-report-inclusive")
#endif
        let diagnostics = try DiagnosticReport(source: document.source, provider: provider,
            providerVersion: version, dialect: context.dialect.identifier,
            configurationID: configurationIdentity, findings: findings.map(\.diagnostic))
#if GMSETZER_ANALYSIS_PROBE
        reportTimer.stop()
#endif
        return (LintReport(source: document.source, configurationIdentity: configurationIdentity,
                          findings: findings, completeness: completeness,
                          skippedRules: skipped.sorted { $0.rule < $1.rule },
                          directiveIssues: directives?.issues ?? [], diagnosticReport: diagnostics), cross)
    }

    /// Debug check: every message a new rule emits has English/German text.
    static func assertTranslated(_ findings: ArraySlice<LintFinding>, rule: any LintRule,
                                         catalog: LintRuleCatalog) {
        guard !rule.descriptor.id.isLegacy else { return }
        for finding in findings {
            let keys = [finding.diagnostic.message.key] + finding.diagnostic.fixes.map(\.message.key)
                + finding.diagnostic.related.compactMap(\.message?.key)
            for key in keys {
                assert(catalog.messages[key] != nil, "\(rule.descriptor.id) emits untranslated message \(key)")
            }
        }
    }

    static func skipReason(_ descriptor: LintRuleDescriptor,
                                   context: LintContext, options: LintObject = .empty, workspace: WorkspaceFacts? = nil) -> (reason: LintSkipReason, detail: String)? {
        if descriptor.scope != .document && workspace == nil { return (.workspaceScope, descriptor.scope.rawValue) }
        for extensionName in descriptor.requiredExtensions.sorted() where !context.extensions.contains(extensionName) {
            return (.missingExtension, extensionName)
        }
        for requirement in descriptor.requirements.sorted(by: { $0.rawValue < $1.rawValue })
        where !isAvailable(requirement, in: context) {
            if workspace != nil && [.workspace, .resourceFacts, .linkReceipts].contains(requirement) { continue }
            if descriptor.id == .tokenBudget, requirement == .tokenizer, options.text("mode") == "estimate" { continue }
            return (.missingRequirement, requirement.rawValue)
        }
        return nil
    }

    /// Facts a single-document context can supply. Workspace facts and facts
    /// whose context fields arrive with later packets are unavailable here.
    private static func isAvailable(_ requirement: LintContextRequirement, in context: LintContext) -> Bool {
        switch requirement {
        case .documentKey: context.key != nil
        case .tokenizer: context.tokenizer != nil
        case .lexicon: !context.lexicons.isEmpty
        case .pasteFragment: context.pasteFragment != nil
        case .clock: context.expectedTimestamp != nil
        case .documentTitle: context.expectedTitle != nil
        case .documentSchema: context.schema != nil
        case .generatedContent: context.generatedRegions != nil
        default: false
        }
    }

    static func order(_ findings: [LintFinding]) -> [Int] {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("lint-ordering")
        defer { timer.stop() }
#endif
        func key(_ location: DiagnosticLocation) -> (Int, Int, Int, Int) {
            switch location {
            case .document: (0, 0, 0, 0)
            case .line(let start): (1, start, 0, start)
            case .source(let range): (1, range.lowerBound, 1, range.upperBound)
            }
        }
        return findings.enumerated().sorted { a, b in
            let left = key(a.element.diagnostic.location), right = key(b.element.diagnostic.location)
            if left != right { return left < right }
            if a.element.rule != b.element.rule { return a.element.rule < b.element.rule }
            if !a.element.discriminator.utf8.elementsEqual(b.element.discriminator.utf8) {
                return a.element.discriminator.utf8.lexicographicallyPrecedes(b.element.discriminator.utf8)
            }
            return a.offset < b.offset
        }.map(\.offset)
    }
}

/// Internal stop signals; never escape `LintAnalyzer`.
enum LintStop: Error {
    case cancelled, findingLimit, directiveLimit
}

/// Collects findings, enforcing the finding limit and polling cancellation.
struct LintSink {
    let source: [UInt8]
    let limit: Int
    let isCancelled: @Sendable () -> Bool
    let fixes: LintFixOffer
    private(set) var findings: [LintFinding] = []
    var directives: LintDirectives?
#if GMSETZER_LINT_PROTOTYPE
    var recording: LintCandidateBudget?
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
    var preparedRuleMessages: LintPreparedRuleMessages?
#endif
#endif
#if GMSETZER_ANALYSIS_PROBE
    private let phaseProbe: AnalysisPhaseTrace?
    var streamProbe: LintStreamProbe?
#endif
    var workspaceRelated: [Int: [LintLocation]] = [:]
    init(source: [UInt8], limit: Int, isCancelled: @escaping @Sendable () -> Bool, fixes: LintFixOffer = .all) {
#if GMSETZER_ANALYSIS_PROBE
        let trace = AnalysisPhaseTrace.current
        self.phaseProbe = trace?.batchedStreamFindings == true ? nil : trace
#endif
        self.source = source
        self.limit = limit
        self.isCancelled = isCancelled
        self.fixes = fixes
    }

    mutating func emit(_ finding: LintFinding) throws {
#if GMSETZER_ANALYSIS_PROBE
        let streamStart = streamProbe == nil ? nil : ContinuousClock.now
        defer { streamProbe?.sink.record(since: streamStart) }
        let emitTimer = AnalysisProbeTimer("sink-emit-inclusive", rule: finding.rule.rawValue, recorder: phaseProbe)
        defer { emitTimer.stop() }
#endif
        guard !isCancelled() else { throw LintStop.cancelled }
#if GMSETZER_LINT_PROTOTYPE
        if var budget = recording {
#if GMSETZER_ANALYSIS_PROBE
            let timer = AnalysisProbeTimer("candidate-admission", rule: finding.rule.rawValue, recorder: phaseProbe)
            defer { timer.stop() }
#endif
            try budget.accept(finding)
            recording = budget
            findings.append(finding)
            return
        }
#endif
        // A directive must not conceal a malformed rule location or edit.
#if GMSETZER_ANALYSIS_PROBE
        do {
            let timer = AnalysisProbeTimer("sink-validation", rule: finding.rule.rawValue, recorder: phaseProbe)
            defer { timer.stop() }
            try finding.diagnostic.validate(in: source)
        }
        let suppressed: Bool
        do {
            let timer = AnalysisProbeTimer("sink-suppression", rule: finding.rule.rawValue, recorder: phaseProbe)
            defer { timer.stop() }
            suppressed = directives?.suppresses(finding) == true
        }
        if suppressed { return }
#else
        try finding.diagnostic.validate(in: source)
        if directives?.suppresses(finding) == true { return }
#endif
        guard findings.count < limit else { throw LintStop.findingLimit }
        findings.append(try offered(finding))
    }

    /// The finding with only the fixes the configuration offers.
    private func offered(_ finding: LintFinding) throws -> LintFinding {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("sink-fix-offer", rule: finding.rule.rawValue, recorder: phaseProbe)
        defer { timer.stop() }
#endif
        let kept = finding.fixes.filter { fixes == .all || (fixes == .safe && $0.safety == .safe) }
        guard kept.count != finding.fixes.count else { return finding }
        let old = finding.diagnostic
        let diagnostic = try DocumentDiagnostic(provider: old.provider, code: old.code, category: old.category,
                                                severity: old.severity, message: old.message, location: old.location,
                                                related: old.related, fixes: kept.map(\.fix))
        return LintFinding(rule: finding.rule, diagnostic: diagnostic, discriminator: finding.discriminator, fixes: kept)
    }
}

/// Shared, lazily built views of one document for all rules of a run.
/// Each view is computed at most once, so rules never repeat a traversal.
final class LintWalk {
    let document: Document
    let context: LintContext
    let enabled: Set<LintRuleID>
    let workspace: WorkspaceFacts?
    var directives: LintDirectives?
    private var recommendedStorage: RecommendedFacts?
    private let preferRecommendedIndex: Bool

    var recommended: RecommendedFacts {
        if let recommendedStorage { return recommendedStorage }
        let value = workspace.flatMap { workspace in context.key.map { workspace.facts($0) } }
            ?? RecommendedFacts(document: document, context: context)
        recommendedStorage = value
        return value
    }

    init(document: Document, context: LintContext, enabled: Set<LintRuleID>, workspace: WorkspaceFacts? = nil,
         preferRecommendedIndex: Bool = false) {
        self.document = document
        self.context = context
        self.enabled = enabled
        self.workspace = workspace
        self.preferRecommendedIndex = preferRecommendedIndex
    }

#if GMSETZER_LINT_PROTOTYPE
    convenience init(prepared: RecommendedFacts.Prepared, enabled: Set<LintRuleID>) {
        self.init(document: prepared.document, context: prepared.context, enabled: enabled)
        recommendedStorage = RecommendedFacts(prepared: prepared)
    }
#endif

    private var nodesByKind: [NodeKind: [Int]]?

    /// Node indices of `kind` in source preorder. Custom subtrees are opaque:
    /// the custom node itself is listed, its content is not.
    func nodes(of kind: NodeKind) -> [Int] {
        if let cached = nodesByKind?[kind] { return cached }
        if preferRecommendedIndex || recommendedStorage != nil {
            let facts = recommended
            var values = facts.nodes(kind)
            if !facts.nodes(NodeKind("footnotes.definition")).isEmpty {
                // Recommended facts enter footnote bodies; directive views do
                // not. Other custom subtrees are already opaque in both views.
                var hiddenParents: [Int: Bool] = [:], path: [Int] = []
                values = values.filter { index in
                    path.removeAll(keepingCapacity: true)
                    var parent = facts.parents[index], hidden = false
                    while parent > 0 {
                        if let cached = hiddenParents[parent] { hidden = cached; break }
                        if document.nodeKind(at: parent) == NodeKind("footnotes.definition") {
                            hidden = true; hiddenParents[parent] = true; break
                        }
                        path.append(parent); parent = facts.parents[parent]
                    }
                    for ancestor in path { hiddenParents[ancestor] = hidden }
                    return !hidden
                }
            }
            if nodesByKind == nil { nodesByKind = [:] }
            nodesByKind?[kind] = values
            return values
        }
        if nodesByKind == nil {
            var table: [NodeKind: [Int]] = [:]
            for index in DocumentTraversal(document, includeCustomContent: false) {
                table[document.nodeKind(at: index), default: []].append(index)
            }
            nodesByKind = table
        }
        return nodesByKind?[kind] ?? []
    }

    private var legacy: [String: [DocumentDiagnostic]]?

    /// Findings of the enabled 1.0 rules from one shared `NativeAnalyzer` run.
    func legacyFindings(for id: LintRuleID) throws -> [DocumentDiagnostic] {
        if legacy == nil {
            let rules = Set(enabled.compactMap { NativeRule(rawValue: $0.rawValue) })
            let report = try NativeAnalyzer.analyze(document, dialect: context.dialect,
                                                    configuration: NativeAnalysisConfiguration(rules: rules))
            legacy = Dictionary(grouping: report.findings, by: \.code)
        }
        return legacy?[id.rawValue] ?? []
    }
}
