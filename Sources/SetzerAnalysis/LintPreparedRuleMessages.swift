#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

/// Immutable, job-local constants. Logical page budgets still charge their
/// complete payload on every finding, regardless of shared String storage.
struct LintPreparedRuleMessages: Sendable {
    let rule: LintRuleID
    let finding: DiagnosticMessage?
    let fix: DiagnosticMessage
    let review: DiagnosticMessage
    private let flavorTarget: String?
    private let flavorFindings: [String: DiagnosticMessage]

    init(_ rule: RecommendedRule, setting: LintEffectiveRule? = nil) {
        self.rule = rule.id
        finding = LintMessageTemplate.render(rule.finding.0, arguments: [:]).map {
            rule.message("finding", $0)
        }
        fix = rule.message("fix", "Apply the proposed source correction.")
        review = rule.message("review", "This edit can change meaning or structure and needs review.")
        var target: String?
        if rule.id == .flavorCompatibility, let setting, setting.id == rule.id, setting.profile == .native {
            let value = setting.options.text("target")
            if value == "commonmark" || value == "gfm" { target = value }
        }
        flavorTarget = target
        var messages: [String: DiagnosticMessage] = [:]
        if let target {
            // Fixed nine-feature bound; never cache arbitrary findings or arguments.
            for feature in ["table", "tasklist", "strikethrough", "autolink", "frontmatter", "footnotes", "math", "alerts", "callouts"] {
                let arguments: [String: SyntaxValue] = ["feature": .string(feature), "target": .string(target)]
                messages[feature] = rule.message("finding", LintMessageTemplate.render(rule.finding.0, arguments: arguments)!, arguments)
            }
        }
        flavorFindings = messages
    }

    func flavorFinding(arguments: [String: SyntaxValue]) -> DiagnosticMessage? {
        guard let flavorTarget, arguments.count == 2,
              case .string(let target) = arguments["target"], target == flavorTarget,
              case .string(let feature) = arguments["feature"] else { return nil }
        return flavorFindings[feature]
    }
}

extension RecommendedRule {
    /// Keep the original emitter intact as the independent oracle. Only its
    /// invariant messages are shared here; edits/diagnostics remain per finding.
    func emitPrepared(_ prepared: LintPreparedRuleMessages, _ range: SourceRange,
                      setting: LintEffectiveRule, sink: inout LintSink,
                      arguments: [String: SyntaxValue], related: [RelatedDiagnosticLocation],
                      fix: (SourceRange, [UInt8], LintFixSafety)?, consent: Set<LintFixConsent>,
                      findingMessage: DiagnosticMessage?, additionalEdits: [SuggestedEdit]) throws {
        let base: DiagnosticMessage
#if GMSETZER_ANALYSIS_PROBE
        let messageStart = sink.streamProbe == nil ? nil : ContinuousClock.now
#endif
        if arguments.isEmpty, let constant = prepared.finding { base = constant }
        else if let constant = prepared.flavorFinding(arguments: arguments) { base = constant }
        else { base = message("finding", LintMessageTemplate.render(finding.0, arguments: arguments)!, arguments) }
#if GMSETZER_ANALYSIS_PROBE
        sink.streamProbe?.message.record(since: messageStart)
#endif
        var fixes: [LintFixDescriptor] = []
        if let (edited, replacement, safety) = fix {
#if GMSETZER_ANALYSIS_PROBE
            let start = sink.streamProbe == nil ? nil : ContinuousClock.now
            defer { sink.streamProbe?.fix.record(since: start) }
#endif
            let proposal = try SuggestedFix(message: prepared.fix,
                edits: [SuggestedEdit(range: edited, expected: Array(sink.source[edited.lowerBound..<edited.upperBound]), replacement: replacement)] + additionalEdits)
            fixes = [LintFixDescriptor(fix: proposal, safety: safety,
                reason: safety == .reviewRequired ? prepared.review : nil, consent: consent)]
        }
        let diagnostic: DocumentDiagnostic
        do {
#if GMSETZER_ANALYSIS_PROBE
            let start = sink.streamProbe == nil ? nil : ContinuousClock.now
            defer { sink.streamProbe?.diagnostic.record(since: start) }
#endif
            diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: id.rawValue,
            category: category.diagnosticCategory, severity: setting.severity,
            message: findingMessage ?? base, location: .source(range), related: related, fixes: fixes.map(\.fix))
        }
#if GMSETZER_ANALYSIS_PROBE
        let findingStart = sink.streamProbe == nil ? nil : ContinuousClock.now
        let value = LintFinding(rule: id, diagnostic: diagnostic, fixes: fixes)
        sink.streamProbe?.finding.record(since: findingStart)
        try sink.emit(value)
#else
        try sink.emit(LintFinding(rule: id, diagnostic: diagnostic, fixes: fixes))
#endif
    }
}
#endif
