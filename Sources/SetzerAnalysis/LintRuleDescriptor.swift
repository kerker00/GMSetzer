public import SetzerSyntax

/// Verification state of one parity dimension between a native rule and a
/// foreign reference. Open set: later releases may add values.
public struct LintParity: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Mapped from documentation only; no executed comparison yet.
    public static let unverified = LintParity(rawValue: "unverified")
    /// An executed comparison over the retained corpus matched.
    public static let verified = LintParity(rawValue: "verified")
    /// A deliberate, documented difference with fixtures.
    public static let differs = LintParity(rawValue: "differs")
    /// The dimension does not exist for this pair, e.g. no upstream options.
    public static let notApplicable = LintParity(rawValue: "not-applicable")
}

/// Option, finding and fix parity are tracked separately; nothing is assumed.
public struct LintEquivalence: Hashable, Sendable {
    public let optionParity: LintParity
    public let findingParity: LintParity
    public let fixParity: LintParity

    /// Documentation-only mapping in every dimension.
    public static let unverified = LintEquivalence(optionParity: .unverified,
        findingParity: .unverified, fixParity: .unverified)

    init(optionParity: LintParity, findingParity: LintParity, fixParity: LintParity) {
        self.optionParity = optionParity
        self.findingParity = findingParity
        self.fixParity = fixParity
    }

    /// A foreign selector may run this rule only once options and findings are
    /// verified (or options do not apply).
    public var isExecutableAlias: Bool {
        (optionParity == .verified || optionParity == .notApplicable) && findingParity == .verified
    }
}

/// A qualified foreign rule reference such as `markdownlint/MD001`.
///
/// Several references can describe one native rule; that never creates
/// several findings or proves identical behaviour on its own.
public struct LintForeignRuleReference: Hashable, Sendable {
    /// Catalogue key, e.g. `markdownlint` or `remark-lint`.
    public let catalogue: String
    /// Upstream identifier, e.g. `MD001` or `remark-lint-heading-increment`.
    public let identifier: String
    /// Further upstream names, e.g. `heading-increment` for `MD001`.
    public let names: [String]
    /// Pinned 40-hex upstream commit.
    public let revision: String
    /// Named option profile the mapping reproduces, if not the defaults.
    public let profile: String?
    public let equivalence: LintEquivalence

    init(catalogue: String, identifier: String, names: [String] = [], revision: String,
         profile: String? = nil, equivalence: LintEquivalence = .unverified) {
        self.catalogue = catalogue
        self.identifier = identifier
        self.names = names
        self.revision = revision
        self.profile = profile
        self.equivalence = equivalence
    }

    /// `catalogue/identifier`, e.g. `markdownlint/MD001`.
    public var qualifiedName: String { catalogue + "/" + identifier }
}

/// Thematic rule group. Open set: rule packets add values.
public struct LintCategory: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let structure = LintCategory(rawValue: "structure")
    public static let consistency = LintCategory(rawValue: "consistency")
    public static let whitespace = LintCategory(rawValue: "whitespace")
    public static let accessibility = LintCategory(rawValue: "accessibility")
    public static let links = LintCategory(rawValue: "links")
    public static let tables = LintCategory(rawValue: "tables")
    public static let code = LintCategory(rawValue: "code")
    public static let metadata = LintCategory(rawValue: "metadata")
    public static let metrics = LintCategory(rawValue: "metrics")
    public static let content = LintCategory(rawValue: "content")
    public static let project = LintCategory(rawValue: "project")

    /// The portable 1.0 category used for `DocumentDiagnostic` findings.
    public var diagnosticCategory: DiagnosticCategory {
        self == .accessibility ? .accessibility : .style
    }
}

/// A caller-supplied fact a rule needs. Without it, the rule is skipped and
/// the report says why; it never guesses. Open set.
public struct LintContextRequirement: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let documentKey = LintContextRequirement(rawValue: "document-key")
    public static let workspace = LintContextRequirement(rawValue: "workspace")
    public static let resourceFacts = LintContextRequirement(rawValue: "resource-facts")
    public static let clock = LintContextRequirement(rawValue: "clock")
    public static let documentTitle = LintContextRequirement(rawValue: "document-title")
    public static let documentSchema = LintContextRequirement(rawValue: "document-schema")
    public static let tokenizer = LintContextRequirement(rawValue: "tokenizer")
    public static let lexicon = LintContextRequirement(rawValue: "lexicon")
    public static let linkReceipts = LintContextRequirement(rawValue: "link-receipts")
    public static let generatedContent = LintContextRequirement(rawValue: "generated-content")
    public static let pasteFragment = LintContextRequirement(rawValue: "paste-fragment")
}

/// Which fixes a rule can offer. Absence of a fix is normal. Open set.
public struct LintFixCapability: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let none = LintFixCapability(rawValue: "none")
    public static let safe = LintFixCapability(rawValue: "safe")
    public static let reviewRequired = LintFixCapability(rawValue: "review-required")
    public static let mixed = LintFixCapability(rawValue: "mixed")
}

/// Whether a rule analyses one document or a workspace snapshot. Open set.
public struct LintRuleScope: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let document = LintRuleScope(rawValue: "document")
    public static let workspace = LintRuleScope(rawValue: "workspace")
}

/// The control that edits one option. Open set: later rule packets may add
/// values, so a settings screen needs a fallback, such as a JSON text field
/// checked with `LintOptionKind.accepts(_:)`.
public struct LintOptionControl: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// The JSON null value, usually one alternative of an optional setting.
    public static let null = LintOptionControl(rawValue: "null")

    /// A toggle; values are `.boolean`.
    public static let boolean = LintOptionControl(rawValue: "boolean")
    /// A whole number within `LintOptionKind.integerRange`; values are `.integer`.
    public static let integer = LintOptionControl(rawValue: "integer")
    /// A finite number within `LintOptionKind.numberRange`; values are `.number` or `.integer`.
    public static let number = LintOptionControl(rawValue: "number")
    /// One of `LintOptionKind.choices`; values are `.string`.
    public static let choice = LintOptionControl(rawValue: "choice")
    /// Free text; values are `.string`.
    public static let string = LintOptionControl(rawValue: "string")
    /// A list of texts; values are `.array` of `.string`.
    public static let stringList = LintOptionControl(rawValue: "string-list")
    /// A Swift standard-library regular expression; values are `.string`.
    public static let regularExpression = LintOptionControl(rawValue: "regular-expression")
    /// A list whose elements have `LintOptionKind.element`; values are `.array`.
    public static let list = LintOptionControl(rawValue: "list")
    /// A group of `LintOptionKind.fields`; values are `.object` with a subset of them.
    public static let object = LintOptionControl(rawValue: "object")
    /// One of `LintOptionKind.alternatives`, each with its own control.
    public static let oneOf = LintOptionControl(rawValue: "one-of")
}

/// The shape of a typed rule option.
public struct LintOptionKind: Hashable, Sendable {
    indirect enum Shape: Hashable, Sendable {
        case null, boolean, string, stringList, regularExpression
        case matchingString(String)
        case integer(ClosedRange<Int>)
        case number(ClosedRange<Double>)
        case choice([String])
        case list(LintOptionKind)
        case object([LintOptionDescriptor])
        case oneOf([LintOptionKind])
    }

    let shape: Shape

    /// The JSON null value.
    public static let null = LintOptionKind(shape: .null)

    public static let boolean = LintOptionKind(shape: .boolean)
    public static let string = LintOptionKind(shape: .string)
    public static let stringList = LintOptionKind(shape: .stringList)
    /// A string whose entire value matches this Swift regular expression.
    public static func matchingString(_ pattern: String) -> LintOptionKind { .init(shape: .matchingString(pattern)) }
    /// The whole-value constraint of a matching string, otherwise `nil`.
    public var stringPattern: String? {
        if case .matchingString(let pattern) = shape { pattern } else { nil }
    }
    /// A valid Swift standard-library regex pattern. Empty patterns are allowed.
    public static let regularExpression = LintOptionKind(shape: .regularExpression)
    public static func integer(in range: ClosedRange<Int>) -> LintOptionKind { .init(shape: .integer(range)) }
    public static func number(in range: ClosedRange<Double>) -> LintOptionKind { .init(shape: .number(range)) }
    public static func choice(_ values: [String]) -> LintOptionKind { .init(shape: .choice(values)) }
    public static func list(of element: LintOptionKind) -> LintOptionKind { .init(shape: .list(element)) }
    public static func object(_ fields: [LintOptionDescriptor]) -> LintOptionKind { .init(shape: .object(fields)) }
    /// Accepts a value matching at least one of the supplied kinds.
    public static func oneOf(_ alternatives: [LintOptionKind]) -> LintOptionKind { .init(shape: .oneOf(alternatives)) }

    /// The control a settings screen renders for this option.
    public var control: LintOptionControl {
        switch shape {
        case .null: .null
        case .boolean: .boolean
        case .string, .matchingString: .string
        case .stringList: .stringList
        case .regularExpression: .regularExpression
        case .integer: .integer
        case .number: .number
        case .choice: .choice
        case .list: .list
        case .object: .object
        case .oneOf: .oneOf
        }
    }

    /// The accepted bounds of an `integer` option, otherwise `nil`.
    public var integerRange: ClosedRange<Int>? {
        if case .integer(let range) = shape { range } else { nil }
    }

    /// The accepted bounds of a `number` option, otherwise `nil`.
    public var numberRange: ClosedRange<Double>? {
        if case .number(let range) = shape { range } else { nil }
    }

    /// The accepted values of a `choice` option in documented order, otherwise `nil`.
    public var choices: [String]? {
        if case .choice(let values) = shape { values } else { nil }
    }

    /// The element kind of a `list` option, otherwise `nil`.
    public var element: LintOptionKind? {
        if case .list(let element) = shape { element } else { nil }
    }

    /// The fields of an `object` option in documented order, otherwise `nil`.
    public var fields: [LintOptionDescriptor]? {
        if case .object(let fields) = shape { fields } else { nil }
    }

    /// The accepted kinds of a `oneOf` option, otherwise `nil`.
    public var alternatives: [LintOptionKind]? {
        if case .oneOf(let alternatives) = shape { alternatives } else { nil }
    }

    /// Whether `value` has this shape, so a settings screen can validate input
    /// before compiling. Object options accept a subset of their fields;
    /// missing fields keep their defaults.
    public func accepts(_ value: LintValue) -> Bool {
        switch (shape, value) {
        case (.null, .null): return true
        case (.oneOf(let alternatives), _):
            return alternatives.contains { $0.accepts(value) }
        case (.boolean, .boolean), (.string, .string):
            return true
        case (.matchingString(let pattern), .string(let text)):
            return (try? Regex<AnyRegexOutput>(pattern).wholeMatch(in: text)) != nil
        case (.stringList, .array(let items)):
            return items.allSatisfy { if case .string = $0 { true } else { false } }
        case (.regularExpression, .string(let pattern)):
            return (try? Regex<AnyRegexOutput>(pattern)) != nil
        case (.integer(let range), .integer(let number)):
            return range.contains(number)
        case (.number(let range), .number(let number)):
            return number.isFinite && range.contains(number)
        case (.number(let range), .integer(let number)):
            return range.contains(Double(number))
        case (.choice(let values), .string(let text)):
            return values.contains(text)
        case (.list(let element), .array(let items)):
            return items.allSatisfy(element.accepts)
        case (.object(let fields), .object(let object)):
            return object.allSatisfy { member in
                fields.first { $0.name == member.key }?.kind.accepts(member.value) == true
            }
        default:
            return false
        }
    }
}

/// One typed option of a rule, with its documented default.
public struct LintOptionDescriptor: Hashable, Sendable {
    public let name: String
    public let kind: LintOptionKind
    public let defaultValue: LintValue
    public let explanation: DiagnosticMessage

    init(name: String, kind: LintOptionKind, defaultValue: LintValue, explanation: DiagnosticMessage) {
        self.name = name
        self.kind = kind
        self.defaultValue = defaultValue
        self.explanation = explanation
    }
}

/// Everything a host needs to present, configure and explain one rule.
/// Display names and explanations are localisable messages, never identifiers.
public struct LintRuleDescriptor: Hashable, Sendable {
    public let id: LintRuleID
    public let displayName: DiagnosticMessage
    public let explanation: DiagnosticMessage
    public let category: LintCategory
    public let tags: [String]
    public let scope: LintRuleScope
    public let defaultSeverity: DiagnosticSeverity
    /// Options in documented order.
    public let options: [LintOptionDescriptor]
    public let requirements: Set<LintContextRequirement>
    /// Parser extensions the rule needs, e.g. `footnotes`.
    public let requiredExtensions: Set<String>
    public let fixes: LintFixCapability
    public let references: [LintForeignRuleReference]

    init(id: LintRuleID, displayName: DiagnosticMessage, explanation: DiagnosticMessage,
         category: LintCategory, tags: [String] = [], scope: LintRuleScope = .document,
         defaultSeverity: DiagnosticSeverity = .warning, options: [LintOptionDescriptor] = [],
         requirements: Set<LintContextRequirement> = [], requiredExtensions: Set<String> = [],
         fixes: LintFixCapability = .none, references: [LintForeignRuleReference] = []) {
        self.id = id
        self.displayName = displayName
        self.explanation = explanation
        self.category = category
        self.tags = tags
        self.scope = scope
        self.defaultSeverity = defaultSeverity
        self.options = options
        self.requirements = requirements
        self.requiredExtensions = requiredExtensions
        self.fixes = fixes
        self.references = references
    }
}
