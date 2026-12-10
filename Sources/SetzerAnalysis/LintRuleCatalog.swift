import SetzerSyntax

/// Import vocabulary and effective rule behavior. Open set.
///
/// A bare name such as `MD001` resolves only inside the matching profile,
/// never globally by whichever catalogue happens to know it. Canonical native
/// selectors retain native behavior; markdownlint selectors choose its separately
/// implemented compatibility profile.
public struct LintImportProfile: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let native = LintImportProfile(rawValue: "native")
    public static let markdownlint = LintImportProfile(rawValue: "markdownlint")
}

/// How a configuration selector was understood. Open set.
public struct LintSelectorStatus: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// A canonical rule ID in the catalogue.
    public static let canonical = LintSelectorStatus(rawValue: "canonical")
    /// A foreign reference whose mapping is verified and may run.
    public static let alias = LintSelectorStatus(rawValue: "alias")
    /// A tag shared by the listed rules.
    public static let tag = LintSelectorStatus(rawValue: "tag")
    /// A bare foreign name outside its import profile; qualify it.
    public static let ambiguous = LintSelectorStatus(rawValue: "ambiguous")
    /// Nothing in the catalogue matches.
    public static let unknown = LintSelectorStatus(rawValue: "unknown")
    /// A known foreign reference whose mapping is not yet verified; the listed
    /// rules are informative and must not run under this selector.
    public static let unvalidatedAlias = LintSelectorStatus(rawValue: "unvalidated-alias")
    /// A rule of the import profile's catalogue without a native equivalent
    /// in the selected catalogue. Nothing runs.
    public static let unavailable = LintSelectorStatus(rawValue: "unavailable")
}

/// Result of resolving one configuration selector.
public struct LintSelectorResolution: Hashable, Sendable {
    public let selector: String
    /// Matching rules, sorted by ID. Empty for `unknown` and `ambiguous`.
    public let rules: [LintRuleID]
    public let status: LintSelectorStatus
}

/// A rule the catalogue can describe and the analyzer can run. Built-in rules
/// conform internally. The descriptor and findings use public types only, and
/// shared traversal state is reached through `LintWalk`/`LintSink`, so a public
/// custom-rule form remains possible later without changing public types.
protocol LintRule: Sendable {
    var descriptor: LintRuleDescriptor { get }
    /// English/German templates for every message key the rule uses: its
    /// display name, explanation, option explanations, findings and fix titles.
    /// The 1.0 rules' finding and fix keys stay with `NativeAnalysisMessages`.
    var messages: [LintMessageTemplate] { get }
    /// Emits findings for one enabled setting. Must not mutate the document,
    /// reparse or consult anything outside `walk`.
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws
}

/// Rejected catalogue construction: a programming error in rule definitions.
struct LintCatalogError: Error, Hashable, Sendable {
    let rule: String
    let detail: String
}

/// The set of rules a configuration can select, with their descriptors.
public struct LintRuleCatalog: Sendable {
    /// Descriptors sorted by ID.
    public let descriptors: [LintRuleDescriptor]
    let rules: [any LintRule]
    /// Message templates of all rules, by key.
    let messages: [String: LintMessageTemplate]
    private let index: [LintRuleID: Int]

    /// All rules that ship with GMSetzer, including the three 1.0 rules.
    public static let builtIn: LintRuleCatalog = {
        do {
            // An explicitly typed list of groups: a long `+` chain exceeds the
            // Swift 6.2 type checker's time limit.
            let groups: [[any LintRule]] = [
                LegacyLintRules.all, [UnusedSuppressionRule()], RecommendedRule.all,
                RecommendedRule.whitespace, RecommendedRule.hygiene, RecommendedRule.length, RecommendedRule.headingSpacing,
                RecommendedRule.headingStructure, RecommendedRule.lists, RecommendedRule.inlineStyle, RecommendedRule.codeHTML,
                RecommendedRule.linkDetails, RecommendedRule.tablesFootnotes, RecommendedRule.footnoteRules, RecommendedRule.frontmatter,
                RecommendedRule.metricRules, ProjectRule.all, CompletionRule.all,
            ]
            return try LintRuleCatalog(rules: groups.flatMap { $0 })
        } catch {
            preconditionFailure("invalid built-in lint catalogue: \(error)")
        }
    }()

    /// Builds a catalogue from rule values, validating every descriptor.
    init(rules: [any LintRule]) throws {
        let sorted = rules.sorted { $0.descriptor.id < $1.descriptor.id }
        var index: [LintRuleID: Int] = [:]
        var messages: [String: LintMessageTemplate] = [:]
        for (position, rule) in sorted.enumerated() {
            let descriptor = rule.descriptor
            guard index.updateValue(position, forKey: descriptor.id) == nil else {
                throw LintCatalogError(rule: descriptor.id.rawValue, detail: "duplicate rule ID")
            }
            try Self.validate(descriptor)
            for template in rule.messages {
                guard messages.updateValue(template, forKey: template.key) == nil else {
                    throw LintCatalogError(rule: descriptor.id.rawValue, detail: "duplicate message key \(template.key)")
                }
                guard let english = LintMessageTemplate.placeholders(in: template.english),
                      let german = LintMessageTemplate.placeholders(in: template.german), english == german,
                      !template.english.isEmpty, !template.german.isEmpty else {
                    throw LintCatalogError(rule: descriptor.id.rawValue, detail: "invalid templates for \(template.key)")
                }
            }
            let profile = descriptor.references.contains { $0.profile == MarkdownlintProfile.name } ? MarkdownlintProfile.descriptor(descriptor) : nil
            if let profile { try Self.validate(profile) }
            for message in Self.describedMessages(descriptor) + (profile.map(Self.describedMessages) ?? []) {
                guard let template = messages[message.key],
                      LintMessageTemplate.render(template.english, arguments: message.arguments) == message.defaultText else {
                    throw LintCatalogError(rule: descriptor.id.rawValue,
                        detail: "missing or mismatched English/German text for \(message.key)")
                }
            }
        }
        self.messages = messages
        self.rules = sorted
        self.descriptors = sorted.map(\.descriptor)
        self.index = index
    }

    public func descriptor(for id: LintRuleID) -> LintRuleDescriptor? {
        index[id].map { descriptors[$0] }
    }

    func rule(for id: LintRuleID) -> (any LintRule)? {
        index[id].map { rules[$0] }
    }

    /// Resolves a canonical ID, a qualified foreign alias, a tag or, inside the
    /// matching import profile, a bare foreign name.
    public func resolve(_ selector: String, profile: LintImportProfile = .native) -> LintSelectorResolution {
        if let id = LintRuleID(selector), index[id] != nil {
            return LintSelectorResolution(selector: selector, rules: [id], status: .canonical)
        }
        if let slash = selector.firstIndex(of: "/") {
            let catalogue = String(selector[..<slash])
            let name = String(selector[selector.index(after: slash)...])
            return foreign(selector, catalogue: catalogue) { reference in
                reference.identifier == name || reference.names.contains(name)
            }
        }
        if profile == .markdownlint {
            return markdownlint(selector)
        }
        let tagged = descriptors.filter { $0.tags.contains(selector) }.map(\.id)
        if !tagged.isEmpty {
            return LintSelectorResolution(selector: selector, rules: tagged, status: .tag)
        }
        let knownElsewhere = descriptors.contains { descriptor in
            descriptor.references.contains { $0.identifier == selector || $0.names.contains(selector) }
        }
        return LintSelectorResolution(selector: selector, rules: [], status: knownElsewhere ? .ambiguous : .unknown)
    }

    /// markdownlint's own vocabulary, compared ignoring ASCII case: rule
    /// numbers and names, its tags with their markdownlint membership and
    /// `default` for every rule. Native tags do not apply in this profile.
    private func markdownlint(_ selector: String) -> LintSelectorResolution {
        let folded = MarkdownlintNames.lowercased(selector)
        func accepted(_ identifiers: Set<String>?) -> LintSelectorResolution {
            let rules = descriptors.filter { descriptor in
                descriptor.references.contains { reference in
                    reference.catalogue == "markdownlint" && reference.equivalence.isExecutableAlias
                        && identifiers.map { $0.contains(reference.identifier) } != false
                }
            }.map(\.id)
            return LintSelectorResolution(selector: selector, rules: rules, status: .tag)
        }
        if folded == "default" { return accepted(nil) }
        let resolution = foreign(selector, catalogue: "markdownlint") { reference in
            MarkdownlintNames.lowercased(reference.identifier) == folded
                || reference.names.contains { MarkdownlintNames.lowercased($0) == folded }
                || MarkdownlintNames.byName[folded] == reference.identifier
        }
        if resolution.status != .unknown { return resolution }
        if MarkdownlintNames.byName[folded] != nil {
            return LintSelectorResolution(selector: selector, rules: [], status: .unavailable)
        }
        if let members = MarkdownlintNames.byTag[folded] { return accepted(Set(members)) }
        return LintSelectorResolution(selector: selector, rules: [], status: .unknown)
    }

    private func foreign(_ selector: String, catalogue: String,
                         matches: (LintForeignRuleReference) -> Bool) -> LintSelectorResolution {
        var rules: [LintRuleID] = []
        var executable = true
        for descriptor in descriptors {
            let references = descriptor.references.filter { $0.catalogue == catalogue && matches($0) }
            guard !references.isEmpty else { continue }
            rules.append(descriptor.id)
            executable = executable && references.allSatisfy(\.equivalence.isExecutableAlias)
        }
        guard !rules.isEmpty else {
            return LintSelectorResolution(selector: selector, rules: [], status: .unknown)
        }
        return LintSelectorResolution(selector: selector, rules: rules,
                                      status: executable ? .alias : .unvalidatedAlias)
    }

    /// Messages every descriptor must translate: name, explanation and the
    /// explanation of every option, including nested object fields.
    static func describedMessages(_ descriptor: LintRuleDescriptor) -> [DiagnosticMessage] {
        var result = [descriptor.displayName, descriptor.explanation]
        var pending = descriptor.options
        while let option = pending.popLast() {
            result.append(option.explanation)
            pending += nestedFields(in: option.kind)
        }
        return result
    }

    private static func validate(_ descriptor: LintRuleDescriptor) throws {
        let id = descriptor.id.rawValue
        func fail(_ detail: String) -> LintCatalogError { LintCatalogError(rule: id, detail: detail) }
        guard !descriptor.displayName.key.isEmpty, !descriptor.explanation.key.isEmpty else {
            throw fail("missing display name or explanation key")
        }
        try validate(options: descriptor.options, fail: fail)
        var qualified = Set<String>()
        for reference in descriptor.references {
            guard !reference.catalogue.isEmpty, !reference.catalogue.contains("/"), !reference.identifier.isEmpty,
                  reference.revision.utf8.count == 40,
                  reference.revision.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else {
                throw fail("invalid foreign reference \(reference.qualifiedName)")
            }
            guard qualified.insert(reference.qualifiedName).inserted else {
                throw fail("duplicate foreign reference \(reference.qualifiedName)")
            }
        }
    }

    private static func validate(options: [LintOptionDescriptor],
                                 fail: (String) -> LintCatalogError) throws {
        var names = Set<String>()
        for option in options {
            guard !option.name.isEmpty, names.insert(option.name).inserted else {
                throw fail("empty or duplicate option \(option.name)")
            }
            guard option.kind.accepts(option.defaultValue) else {
                throw fail("default of option \(option.name) does not match its kind")
            }
            try validate(kind: option.kind, fail: fail)
        }
    }

    private static func validate(kind: LintOptionKind, fail: (String) -> LintCatalogError) throws {
        switch kind.shape {
        case .matchingString(let pattern):
            guard (try? Regex<AnyRegexOutput>(pattern)) != nil else { throw fail("invalid string constraint") }
        case .object(let fields): try validate(options: fields, fail: fail)
        case .list(let element): try validate(kind: element, fail: fail)
        case .oneOf(let alternatives):
            for alternative in alternatives { try validate(kind: alternative, fail: fail) }
        default: break
        }
    }

    private static func nestedFields(in kind: LintOptionKind) -> [LintOptionDescriptor] {
        switch kind.shape {
        case .object(let fields): fields
        case .list(let element): nestedFields(in: element)
        case .oneOf(let alternatives): alternatives.flatMap { nestedFields(in: $0) }
        default: []
        }
    }
}

/// Descriptors of the three 1.0 rules. Their analysis semantics stay those of
/// `NativeAnalyzer`; no foreign reference is claimed, because the legacy
/// behaviour is deliberately not an upstream default.
enum LegacyLintRules {
    struct Rule: LintRule {
        let descriptor: LintRuleDescriptor
        let messages: [LintMessageTemplate]

        /// Reuses the 1.0 findings unchanged except for provider and the
        /// configured severity. The existing trailing-whitespace fix only
        /// removes prose/heading trivia, so it stays safe.
        func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
            for legacy in try walk.legacyFindings(for: descriptor.id) {
                let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: legacy.code,
                    category: legacy.category, severity: setting.severity, message: legacy.message,
                    location: legacy.location, related: legacy.related, fixes: legacy.fixes)
                try sink.emit(LintFinding(rule: descriptor.id, diagnostic: diagnostic,
                    fixes: legacy.fixes.map { LintFixDescriptor(fix: $0, safety: .safe) }))
            }
        }
    }

    static let all: [any LintRule] = [
        rule(.headingLevel, category: .structure, tags: ["headings"],
             name: ("Heading level jump", "Sprung in der Überschriftenebene"),
             explanation: ("A heading is more than one level deeper than the previous heading.",
                           "Eine Überschrift liegt mehr als eine Ebene tiefer als die vorherige Überschrift.")),
        rule(.duplicateHeading, category: .structure, tags: ["headings"],
             name: ("Duplicate heading", "Doppelte Überschrift"),
             explanation: ("A heading repeats the whitespace-collapsed text of an earlier heading in the document.",
                           "Eine Überschrift wiederholt den Text einer früheren Überschrift im Dokument; Leerraum wird dabei zusammengefasst.")),
        rule(.trailingWhitespace, category: .whitespace, tags: ["whitespace"], fixes: .safe,
             name: ("Trailing whitespace", "Leerraum am Zeilenende"),
             explanation: ("Spaces or tabs at the end of a prose or heading line that have no Markdown meaning; hard breaks, code and HTML are excluded.",
                           "Leerzeichen oder Tabs am Ende einer Text- oder Überschriftenzeile ohne Markdown-Bedeutung; harte Zeilenumbrüche, Code und HTML sind ausgenommen.")),
    ]

    private static func rule(_ native: NativeRule, category: LintCategory, tags: [String],
                             fixes: LintFixCapability = .none,
                             name: (english: String, german: String),
                             explanation: (english: String, german: String)) -> Rule {
        Rule(descriptor: make(native, name: name.english, explanation: explanation.english,
                              category: category, tags: tags, fixes: fixes),
             messages: [
                LintMessageTemplate(native.rawValue + ".name", english: name.english, german: name.german),
                LintMessageTemplate(native.rawValue + ".explanation", english: explanation.english, german: explanation.german),
             ])
    }

    private static func make(_ rule: NativeRule, name: String, explanation: String,
                             category: LintCategory, tags: [String],
                             fixes: LintFixCapability = .none) -> LintRuleDescriptor {
        LintRuleDescriptor(id: LintRuleID(rule),
            displayName: DiagnosticMessage(rule.rawValue + ".name", defaultText: name),
            explanation: DiagnosticMessage(rule.rawValue + ".explanation", defaultText: explanation),
            category: category, tags: tags, fixes: fixes)
    }
}
