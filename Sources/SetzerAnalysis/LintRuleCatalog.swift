import SetzerSyntax

/// Import context for bare foreign selectors. Open set.
///
/// A bare name such as `MD001` resolves only inside the matching profile,
/// never globally by whichever catalogue happens to know it.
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
    private let index: [LintRuleID: Int]

    /// All rules that ship with GMSetzer, including the three 1.0 rules.
    public static let builtIn: LintRuleCatalog = {
        do {
            return try LintRuleCatalog(rules: LegacyLintRules.all)
        } catch {
            preconditionFailure("invalid built-in lint catalogue: \(error)")
        }
    }()

    /// Builds a catalogue from rule values, validating every descriptor.
    init(rules: [any LintRule]) throws {
        let sorted = rules.sorted { $0.descriptor.id < $1.descriptor.id }
        var index: [LintRuleID: Int] = [:]
        for (position, rule) in sorted.enumerated() {
            let descriptor = rule.descriptor
            guard index.updateValue(position, forKey: descriptor.id) == nil else {
                throw LintCatalogError(rule: descriptor.id.rawValue, detail: "duplicate rule ID")
            }
            try Self.validate(descriptor)
        }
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
            // markdownlint compares rule names and aliases case-insensitively.
            let folded = Self.asciiLowercased(selector)
            let resolution = foreign(selector, catalogue: "markdownlint") { reference in
                Self.asciiLowercased(reference.identifier) == folded
                    || reference.names.contains { Self.asciiLowercased($0) == folded }
            }
            if resolution.status != .unknown { return resolution }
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

    private static func asciiLowercased(_ text: String) -> String {
        String(decoding: text.utf8.map { (65...90).contains($0) ? $0 + 32 : $0 }, as: UTF8.self)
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
            if case .object(let fields) = option.kind.shape { try validate(options: fields, fail: fail) }
        }
    }
}

/// Descriptors of the three 1.0 rules. Their analysis semantics stay those of
/// `NativeAnalyzer`; no foreign reference is claimed, because the legacy
/// behaviour is deliberately not an upstream default.
enum LegacyLintRules {
    struct Rule: LintRule {
        let descriptor: LintRuleDescriptor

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
        Rule(descriptor: make(.headingLevel, name: "Heading level jump",
            explanation: "A heading is more than one level deeper than the previous heading.",
            category: .structure, tags: ["headings"])),
        Rule(descriptor: make(.duplicateHeading, name: "Duplicate heading",
            explanation: "A heading repeats the whitespace-collapsed text of an earlier heading in the document.",
            category: .structure, tags: ["headings"])),
        Rule(descriptor: make(.trailingWhitespace, name: "Trailing whitespace",
            explanation: "Spaces or tabs at the end of a prose or heading line that have no Markdown meaning; hard breaks, code and HTML are excluded.",
            category: .whitespace, tags: ["whitespace"], fixes: .safe)),
    ]

    private static func make(_ rule: NativeRule, name: String, explanation: String,
                             category: LintCategory, tags: [String],
                             fixes: LintFixCapability = .none) -> LintRuleDescriptor {
        LintRuleDescriptor(id: LintRuleID(rule),
            displayName: DiagnosticMessage(rule.rawValue + ".name", defaultText: name),
            explanation: DiagnosticMessage(rule.rawValue + ".explanation", defaultText: explanation),
            category: category, tags: tags, fixes: fixes)
    }
}
