public import SetzerSyntax

/// Whether a fix may be applied without review. Open set.
public struct LintFixSafety: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Preserves the declared Markdown/extension semantics and every
    /// unaffected original byte.
    public static let safe = LintFixSafety(rawValue: "safe")
    /// Changes meaning or presentation; a person must review it.
    public static let reviewRequired = LintFixSafety(rawValue: "review-required")
}

/// An explicit policy a fix needs before it may be applied. Open set.
public struct LintFixConsent: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let reflow = LintFixConsent(rawValue: "reflow")
    public static let keyReorder = LintFixConsent(rawValue: "key-reorder")
    public static let caseChange = LintFixConsent(rawValue: "case-change")
    public static let linkRewrite = LintFixConsent(rawValue: "link-rewrite")
    public static let clockEdit = LintFixConsent(rawValue: "clock-edit")
}

/// Safety metadata for one `SuggestedFix` of a finding.
public struct LintFixDescriptor: Hashable, Sendable {
    public let fix: SuggestedFix
    public let safety: LintFixSafety
    /// Why review is needed; present for every `reviewRequired` fix.
    public let reason: DiagnosticMessage?
    /// Policies the host must grant before applying the fix.
    public let consent: Set<LintFixConsent>

    init(fix: SuggestedFix, safety: LintFixSafety, reason: DiagnosticMessage? = nil,
         consent: Set<LintFixConsent> = []) {
        precondition(safety != .reviewRequired || reason != nil, "review-required fixes need a reason")
        self.fix = fix
        self.safety = safety
        self.reason = reason
        self.consent = consent
    }
}
