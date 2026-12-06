public import SetzerSyntax

/// Native metadata data, independently of YAML/TOML syntax or a consumer.
/// Object members retain order and source identity; readers reject duplicates.
public indirect enum LintMetadataValue: Hashable, Sendable {
    case null, boolean(Bool), integer(Int), number(Double), string(String)
    case array([LintMetadataNode]), object([LintMetadataMember])

    public static func == (left: Self, right: Self) -> Bool {
        switch (left, right) {
        case (.null, .null): true
        case (.boolean(let a), .boolean(let b)): a == b
        case (.integer(let a), .integer(let b)): a == b
        case (.number(let a), .number(let b)): a == b
        case (.string(let a), .string(let b)): a.utf8.elementsEqual(b.utf8)
        case (.array(let a), .array(let b)): a == b
        case (.object(let a), .object(let b)): a == b
        default: false
        }
    }
    public func hash(into hasher: inout Hasher) {
        switch self {
        case .null: hasher.combine(0)
        case .boolean(let v): hasher.combine(1); hasher.combine(v)
        case .integer(let v): hasher.combine(2); hasher.combine(v)
        case .number(let v): hasher.combine(3); hasher.combine(v)
        case .string(let v): hasher.combine(4); hasher.combine(Array(v.utf8))
        case .array(let v): hasher.combine(5); hasher.combine(v)
        case .object(let v): hasher.combine(6); hasher.combine(v)
        }
    }
}

/// Original spelling of a typed metadata value. Open set.
public struct LintMetadataStyle: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let plain = Self(rawValue: "plain")
    public static let singleQuoted = Self(rawValue: "single-quoted")
    public static let doubleQuoted = Self(rawValue: "double-quoted")
    public static let literalBlock = Self(rawValue: "literal-block")
    public static let foldedBlock = Self(rawValue: "folded-block")
    public static let flow = Self(rawValue: "flow")
    public static let block = Self(rawValue: "block")
}

/// One value and its original UTF-8 byte range. Programmatic data may use an
/// empty range; validating it never reads source bytes or follows references.
public struct LintMetadataNode: Hashable, Sendable {
    public let value: LintMetadataValue
    public let range: SourceRange
    public let style: LintMetadataStyle
    public init(_ value: LintMetadataValue, range: SourceRange = SourceRange(0, 0), style: LintMetadataStyle = .plain) {
        self.value = value; self.range = range; self.style = style
    }
    /// Exact UTF-8 key matching; no case folding or Unicode normalisation.
    public func member(named name: String) -> LintMetadataMember? {
        guard case .object(let members) = value else { return nil }
        return members.first { $0.name.utf8.elementsEqual(name.utf8) }
    }
}

public struct LintMetadataMember: Hashable, Sendable {
    public let name: String
    public let range: SourceRange
    public let node: LintMetadataNode
    public init(name: String, range: SourceRange = SourceRange(0, 0), node: LintMetadataNode) {
        self.name = name; self.range = range; self.node = node
    }
    public static func == (left: Self, right: Self) -> Bool {
        left.name.utf8.elementsEqual(right.name.utf8) && left.range == right.range && left.node == right.node
    }
    public func hash(into hasher: inout Hasher) { hasher.combine(Array(name.utf8)); hasher.combine(range); hasher.combine(node) }
}

/// Bounded native metadata/schema work. Callers can lower the defaults;
/// larger or negative values are clamped before use.
public struct LintDataLimits: Hashable, Sendable {
    public var maximumBytes = 65_536
    public var maximumDepth = 32
    public var maximumNodes = 10_000
    public var maximumFindings = 1_000
    public var maximumChecks = 100_000
    public init() {}
    var bytes: Int { max(0, min(maximumBytes, 65_536)) }
    var depth: Int { max(0, min(maximumDepth, 32)) }
    var nodes: Int { max(0, min(maximumNodes, 10_000)) }
    var findings: Int { max(0, min(maximumFindings, 1_000)) }
    var checks: Int { max(0, min(maximumChecks, 100_000)) }
}

/// Metadata/schema read or validation result code. Open set.
public struct LintDataIssueCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let invalidSyntax = Self(rawValue: "invalid-syntax")
    public static let unsupportedSyntax = Self(rawValue: "unsupported-syntax")
    public static let duplicateKey = Self(rawValue: "duplicate-key")
    public static let invalidSchema = Self(rawValue: "invalid-schema")
    public static let limitExceeded = Self(rawValue: "limit-exceeded")
    public static let cancelled = Self(rawValue: "cancelled")
    public static let type = Self(rawValue: "type")
    public static let required = Self(rawValue: "required")
    public static let additional = Self(rawValue: "additional")
    public static let enumeration = Self(rawValue: "enum")
    public static let range = Self(rawValue: "range")
    public static let count = Self(rawValue: "count")
    public static let pattern = Self(rawValue: "pattern")
    public static let agreement = Self(rawValue: "agreement")
}

/// A path is an array of literal member names/array indices, never a dotted
/// expression. Ranges belong to the supplied snapshot; a schema read has none.
public struct LintDataIssue: Hashable, Sendable {
    public let code: LintDataIssueCode
    public let path: [String]
    public let range: SourceRange?
    public let original: SourceRange?
    public let message: DiagnosticMessage
    init(_ code: LintDataIssueCode, path: [String] = [], range: SourceRange? = nil, original: SourceRange? = nil, detail: String) {
        self.code = code; self.path = path; self.range = range; self.original = original
        let template = LintDataMessages.templates.first { $0.key == "gmsetzer.lint.data." + code.rawValue }!
        let arguments: [String: SyntaxValue] = ["path": .string(Self.pointer(path)), "detail": .string(detail)]
        message = DiagnosticMessage(template.key, arguments: arguments,
            defaultText: LintMessageTemplate.render(template.english, arguments: arguments)!)
    }
    static func pointer(_ path: [String]) -> String {
        path.isEmpty ? "$" : "/" + path.map { part in
            String(decoding: part.utf8.flatMap { $0 == 126 ? [UInt8(126), 48] : $0 == 47 ? [UInt8(126), 49] : [$0] }, as: UTF8.self)
        }.joined(separator: "/")
    }
}

/// Decoded front matter. The parser still owns grammar selection; this value
/// supplies a declared data subset and original source locations only.
public struct LintMetadata: Hashable, Sendable {
    public let format: String
    public let range: SourceRange
    public let contentRange: SourceRange
    public let root: LintMetadataNode
}

public struct LintMetadataReadResult: Sendable {
    /// Absent metadata differs from a present block whose data is unsupported.
    public let isPresent: Bool
    /// Nil for absent, invalid, duplicate, cancelled or over-limit data.
    public let metadata: LintMetadata?
    public let issues: [LintDataIssue]
}

enum LintDataMessages {
    static let templates: [LintMessageTemplate] = [
        ("invalid-syntax", "Invalid metadata at {path}: {detail}.", "Ungültige Metadaten bei {path}: {detail}."),
        ("unsupported-syntax", "Unsupported metadata at {path}: {detail}.", "Nicht unterstützte Metadaten bei {path}: {detail}."),
        ("duplicate-key", "Duplicate metadata key at {path}: {detail}.", "Doppelter Metadatenschlüssel bei {path}: {detail}."),
        ("invalid-schema", "Invalid native schema at {path}: {detail}.", "Ungültiges natives Schema bei {path}: {detail}."),
        ("limit-exceeded", "Data limit reached at {path}: {detail}.", "Datengrenze erreicht bei {path}: {detail}."),
        ("cancelled", "Data validation cancelled at {path}: {detail}.", "Datenprüfung abgebrochen bei {path}: {detail}."),
        ("type", "Wrong field type at {path}; expected {detail}.", "Falscher Feldtyp bei {path}; erwartet: {detail}."),
        ("required", "Required field is missing at {path}: {detail}.", "Erforderliches Feld fehlt bei {path}: {detail}."),
        ("additional", "Field is not allowed at {path}: {detail}.", "Feld ist nicht erlaubt bei {path}: {detail}."),
        ("enum", "Value is outside the allowed set at {path}: {detail}.", "Wert gehört nicht zur erlaubten Menge bei {path}: {detail}."),
        ("range", "Value is outside the allowed range at {path}: {detail}.", "Wert liegt außerhalb des erlaubten Bereichs bei {path}: {detail}."),
        ("count", "Length/count is outside the allowed bounds at {path}: {detail}.", "Länge/Anzahl liegt außerhalb der erlaubten Grenzen bei {path}: {detail}."),
        ("pattern", "Text does not match the declared pattern at {path}: {detail}.", "Text entspricht nicht dem festgelegten Muster bei {path}: {detail}."),
        ("agreement", "Fields do not agree at {path}: {detail}.", "Felder stimmen nicht überein bei {path}: {detail}."),
    ].map { LintMessageTemplate("gmsetzer.lint.data." + $0.0, english: $0.1, german: $0.2) }
    static let byKey = Dictionary(uniqueKeysWithValues: templates.map { ($0.key, $0) })
}
