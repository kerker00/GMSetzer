#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

extension CompletionRule {
    /// Generated checks and future completion families require a separate audit.
    private static let headingPrototypeIDs: Set<LintRuleID> = [
        .fileNameHeading, .firstHeadingLevel, .headingAfterThematicBreak,
        .headingCapitalization, .headingFormatting, .headingLikeParagraph]
    var isHeadingPrototypeRule: Bool { scope == .document && Self.headingPrototypeIDs.contains(id) }
}

extension LintBroadPrototype {
    /// Only findings/terminal state cross this transport. Never silently drop
    /// related workspace state, including state produced before a terminal error.
    static func serialRetryIfRelated(_ outcome: LintRuleOutcome, sink: LintSink) -> LintRuleOutcome {
        guard sink.workspaceRelated.isEmpty else {
            return .init(findings: [], terminal: nil, overflow: true)
        }
        return outcome
    }
}
#endif
