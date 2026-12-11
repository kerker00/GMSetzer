public import SetzerSyntax

/// A named starting set of rules. Open set.
///
/// A layer with a preset first disables every rule and then enables the
/// preset's members with their default severity and options; the layer's own
/// assignments follow. Members whose rule is not in the catalogue yet are
/// ignored, so presets grow as rule packets land.
public struct LintPreset: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// No rule. The API default.
    public static let none = LintPreset(rawValue: "none")
    /// Structural and accessibility checks with few false positives.
    public static let recommended = LintPreset(rawValue: "recommended")
    /// `recommended` plus consistent marker and block styles, each inferred
    /// from the first valid occurrence.
    public static let consistent = LintPreset(rawValue: "consistent")
    /// Exactly the rules with a markdownlint reference, with that reference's
    /// option profile; no project or extension checks are added.
    public static let markdownlint = LintPreset(rawValue: "markdownlint")
}

/// Which inline comment directives a document may use. Open set.
public struct LintDirectivePolicy: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let native = LintDirectivePolicy(rawValue: "native")
    public static let markdownlint = LintDirectivePolicy(rawValue: "markdownlint")
    public static let disabled = LintDirectivePolicy(rawValue: "disabled")
}

/// Which fixes findings offer. Open set.
///
/// Findings stay the same; only their proposals are filtered, so a host can
/// switch fixes off without switching rules off. Consents that individual
/// fixes need are granted when fixes are applied, not here.
public struct LintFixOffer: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Every fix a rule proposes. The default.
    public static let all = LintFixOffer(rawValue: "all")
    /// Only fixes whose safety is `.safe`.
    public static let safe = LintFixOffer(rawValue: "safe")
    /// No fix; findings carry no proposals.
    public static let none = LintFixOffer(rawValue: "none")
}

/// A change to one or more rules. `nil` members keep the inherited value.
public struct LintRuleSetting: Hashable, Sendable {
    public var enabled: Bool?
    public var severity: DiagnosticSeverity?
    /// Options to set; other options keep their inherited or default value.
    public var options: LintObject

    public init(enabled: Bool? = nil, severity: DiagnosticSeverity? = nil, options: LintObject = .empty) {
        self.enabled = enabled
        self.severity = severity
        self.options = options
    }
}

/// One selector with its setting, in the order it was written.
public struct LintRuleAssignment: Hashable, Sendable {
    /// Canonical ID, qualified foreign alias, tag or, in its import profile,
    /// a bare foreign name.
    public var selector: String
    public var setting: LintRuleSetting
    /// Position of the assignment inside the configuration bytes.
    public var range: SourceRange?

    public init(selector: String, setting: LintRuleSetting, range: SourceRange? = nil) {
        self.selector = selector
        self.setting = setting
        self.range = range
    }
}

/// Assignments that apply only to documents whose key matches a pattern.
///
/// Patterns are relative, with exact UTF-8 literal spelling including case.
/// ASCII `/` separates segments. Within a segment `*` spans zero or more
/// Unicode scalars and `?` consumes one; a whole `**` segment spans zero or
/// more path segments. Everything else is literal.
/// Equality and hashing retain exact pattern bytes as well as assignments,
/// source range and pattern order, including when nested in a layer.
public struct LintPathOverride: Hashable, Sendable {
    public var patterns: [String]
    public var assignments: [LintRuleAssignment]
    public var range: SourceRange?

    public init(patterns: [String], assignments: [LintRuleAssignment], range: SourceRange? = nil) {
        self.patterns = patterns
        self.assignments = assignments
        self.range = range
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.patterns.elementsEqual(rhs.patterns, by: { $0.utf8.elementsEqual($1.utf8) })
            && lhs.assignments == rhs.assignments && lhs.range == rhs.range
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(patterns.count)
        for pattern in patterns { hasher.combine(Array(pattern.utf8)) }
        hasher.combine(assignments)
        hasher.combine(range)
    }
}

/// One configuration layer. Layers are applied from outermost to nearest;
/// host overrides come last.
public struct LintConfigurationLayer: Hashable, Sendable {
    /// Logical origin for explanations and issues, e.g. `docs/.gmsetzerlint.json`.
    public var origin: String
    /// Context for bare foreign selectors.
    public var profile: LintImportProfile
    public var preset: LintPreset?
    public var assignments: [LintRuleAssignment]
    public var pathOverrides: [LintPathOverride]
    /// `nil` keeps the inherited policy; the default is `.native`.
    public var directives: LintDirectivePolicy?
    /// `nil` keeps the inherited offer; the default is `.all`.
    public var fixes: LintFixOffer?

    public init(origin: String, profile: LintImportProfile = .native, preset: LintPreset? = nil,
                assignments: [LintRuleAssignment] = [], pathOverrides: [LintPathOverride] = [],
                directives: LintDirectivePolicy? = nil, fixes: LintFixOffer? = nil) {
        self.origin = origin
        self.profile = profile
        self.preset = preset
        self.assignments = assignments
        self.pathOverrides = pathOverrides
        self.directives = directives
        self.fixes = fixes
    }
}

/// Category of a configuration problem. Open set.
public struct LintConfigurationIssueCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let invalidSyntax = LintConfigurationIssueCode(rawValue: "invalid-syntax")
    public static let unknownKey = LintConfigurationIssueCode(rawValue: "unknown-key")
    public static let unknownRule = LintConfigurationIssueCode(rawValue: "unknown-rule")
    public static let unknownOption = LintConfigurationIssueCode(rawValue: "unknown-option")
    public static let unknownPreset = LintConfigurationIssueCode(rawValue: "unknown-preset")
    public static let invalidValue = LintConfigurationIssueCode(rawValue: "invalid-value")
    public static let duplicateKey = LintConfigurationIssueCode(rawValue: "duplicate-key")
    public static let ambiguousSelector = LintConfigurationIssueCode(rawValue: "ambiguous-selector")
    public static let unvalidatedAlias = LintConfigurationIssueCode(rawValue: "unvalidated-alias")
    public static let cycle = LintConfigurationIssueCode(rawValue: "cycle")
    public static let missingOrigin = LintConfigurationIssueCode(rawValue: "missing-origin")
    public static let layerOrder = LintConfigurationIssueCode(rawValue: "layer-order")
    public static let unsupportedConstruct = LintConfigurationIssueCode(rawValue: "unsupported-construct")
    public static let limitExceeded = LintConfigurationIssueCode(rawValue: "limit-exceeded")
    /// An enabled rule of the import profile's catalogue that has no native
    /// equivalent yet; it is not applied.
    public static let unavailableRule = LintConfigurationIssueCode(rawValue: "unavailable-rule")
}

/// A configuration problem. It points into configuration bytes, never into
/// the analysed document, and is never reported as a document finding.
public struct LintConfigurationIssue: Hashable, Sendable {
    public let code: LintConfigurationIssueCode
    public let origin: String
    /// Range inside the configuration source, when known.
    public let range: SourceRange?
    /// Localisable text; its `subject` argument names the offending item.
    public let message: DiagnosticMessage
    /// The selector of the assignment the issue concerns, as written.
    public let selector: String?
    /// The rule the issue concerns, when one is known.
    public let rule: LintRuleID?
    /// The option name the issue concerns, for unknown options and invalid
    /// option values.
    public let option: String?

    init(_ code: LintConfigurationIssueCode, origin: String, range: SourceRange?, subject: String,
         selector: String? = nil, rule: LintRuleID? = nil, option: String? = nil) {
        self.code = code
        self.origin = origin
        self.range = range
        self.selector = selector
        self.rule = rule
        self.option = option
        message = DiagnosticMessage("gmsetzer.lint.configuration." + code.rawValue,
            arguments: ["subject": .string(subject)],
            defaultText: LintConfigurationIssue.englishTemplates[code.rawValue].map {
                LintMessageTemplate.render($0, arguments: ["subject": .string(subject)]) ?? $0
            } ?? subject)
    }

    /// English templates by code; German ones live in `LintMessages`.
    static let englishTemplates: [String: String] = Dictionary(uniqueKeysWithValues:
        LintMessages.configurationTemplates.map { ($0.key.dropFirst("gmsetzer.lint.configuration.".count).description, $0.english) })
}

/// Compiler output: a usable configuration plus every problem found.
public struct LintConfigurationResult: Sendable {
    /// Always usable; invalid parts were dropped and appear in `issues`.
    public let configuration: LintConfiguration
    public let issues: [LintConfigurationIssue]
}
