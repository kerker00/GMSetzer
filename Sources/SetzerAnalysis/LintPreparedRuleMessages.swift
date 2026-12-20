#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

/// Immutable, job-local constants. Logical page budgets still charge their
/// complete payload on every finding, regardless of shared String storage.
struct LintPreparedRuleMessages: Sendable {
    let rule: LintRuleID
    let finding: DiagnosticMessage?
    let fix: DiagnosticMessage
    let review: DiagnosticMessage

    init(_ rule: RecommendedRule) {
        self.rule = rule.id
        finding = LintMessageTemplate.render(rule.finding.0, arguments: [:]).map {
            rule.message("finding", $0)
        }
        fix = rule.message("fix", "Apply the proposed source correction.")
        review = rule.message("review", "This edit can change meaning or structure and needs review.")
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
        if arguments.isEmpty, let constant = prepared.finding { base = constant }
        else { base = message("finding", LintMessageTemplate.render(finding.0, arguments: arguments)!, arguments) }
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
        try sink.emit(LintFinding(rule: id, diagnostic: diagnostic, fixes: fixes))
    }
}
#endif
