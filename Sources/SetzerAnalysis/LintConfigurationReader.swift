import SetzerSyntax

/// Serialization of a configuration file. Open set.
public struct LintConfigurationFormat: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Strict JSON (RFC 8259).
    public static let json = LintConfigurationFormat(rawValue: "json")
    /// JSON with `//` and `/* */` comments and trailing commas.
    public static let jsonc = LintConfigurationFormat(rawValue: "jsonc")
    /// The documented YAML subset; read for markdownlint configuration files.
    public static let yamlSubset = LintConfigurationFormat(rawValue: "yaml-subset")
}

/// Configuration bytes supplied by the host. The reader never touches the
/// file system; `origin` is only a name for explanations and issues.
public struct LintConfigurationSource: Hashable, Sendable {
    public var origin: String
    public var bytes: [UInt8]
    public var format: LintConfigurationFormat
    /// Schema of the file: `.native` for GMSetzer Lint configuration,
    /// `.markdownlint` for a `.markdownlint.json`, `.jsonc`, `.yaml` or `.yml` file.
    public var profile: LintImportProfile

    public init(origin: String, bytes: [UInt8], format: LintConfigurationFormat = .json,
                profile: LintImportProfile = .native) {
        self.origin = origin
        self.bytes = bytes
        self.format = format
        self.profile = profile
    }
}

/// One file read into a layer, plus its `extends` references for the host
/// to resolve, load and order before calling the compiler.
public struct LintConfigurationReadResult: Sendable {
    /// `nil` when the file could not be read at all.
    public let layer: LintConfigurationLayer?
    /// `extends` entries in written order, unresolved.
    public let extends: [String]
    public let issues: [LintConfigurationIssue]
}

/// Reads native and markdownlint configuration files.
///
/// Native top-level keys: `$schema` (ignored), `extends` (string or array of
/// strings), `preset`, `directives`, `fixes` (`"all"`, `"safe"` or `"none"`),
/// `rules` and `overrides` (array of
/// `{ "files": pattern or patterns, "rules": {…} }`). A rule value is `true`,
/// `false`, `"off"`, a severity (`"information"`, `"warning"`, `"error"`, which
/// also enables the rule) or an object with `enabled`, `severity` and
/// `options`. Problems become issues with byte ranges; the rest still applies.
///
/// A markdownlint file (JSON, JSONC or the YAML subset) keeps markdownlint's
/// meaning: `default`, then rule numbers, names and tags in written order,
/// compared ignoring case. A value is `true`, `false`, `null`, `"error"`,
/// `"warning"` or an object of options with optional `enabled` and `severity`;
/// each value replaces the rule's whole setting, and an enabled rule without an
/// explicit severity is an error, as in markdownlint. A file without `extends` is
/// a complete configuration and starts from the `.markdownlint` preset, or
/// from `.none` when `default` is false. The layer uses the markdownlint
/// profile and directive policy.
public enum LintConfigurationReader {
    public static func read(_ source: LintConfigurationSource,
                            limits: LintConfigurationLimits = .init()) -> LintConfigurationReadResult {
        var issues: [LintConfigurationIssue] = []
        func fail(_ code: LintConfigurationIssueCode, _ range: SourceRange?, _ subject: String) -> LintConfigurationReadResult {
            issues.append(.init(code, origin: source.origin, range: range, subject: subject))
            return LintConfigurationReadResult(layer: nil, extends: [], issues: issues)
        }
        guard source.profile == .native || source.profile == .markdownlint else {
            return fail(.unsupportedConstruct, nil, "\(source.profile.rawValue) configuration files")
        }
        let yaml = source.format == .yamlSubset
        guard source.format == .json || source.format == .jsonc || (yaml && source.profile == .markdownlint) else {
            return fail(.unsupportedConstruct, nil, "\(source.format.rawValue) \(source.profile.rawValue) configuration files")
        }
        guard source.bytes.count <= limits.maximumBytes else {
            return fail(.limitExceeded, nil, "\(source.bytes.count) bytes, at most \(limits.maximumBytes)")
        }
        let root: ConfigurationJSON.Node
        let duplicates: [(key: String, range: SourceRange)]
        do {
            if yaml {
                var parser = ConfigurationYAML(bytes: source.bytes, maximumDepth: limits.maximumDepth)
                root = try parser.parse()
                duplicates = parser.duplicates
            } else {
                var parser = ConfigurationJSON(bytes: source.bytes, relaxed: source.format == .jsonc,
                                               maximumDepth: limits.maximumDepth,
                                               lastValueWins: source.profile == .markdownlint)
                root = try parser.parse()
                duplicates = parser.duplicates
            }
        } catch {
            let end = min(error.offset + 1, source.bytes.count)
            return fail(error.code, SourceRange(min(error.offset, end), end), error.subject)
        }
        for duplicate in duplicates {
            issues.append(.init(.duplicateKey, origin: source.origin, range: duplicate.range, subject: duplicate.key))
        }
        var mapper = Mapper(origin: source.origin, issues: issues)
        let (layer, extends) = source.profile == .markdownlint ? mapper.markdownlintLayer(from: root)
            : mapper.layer(from: root, profile: source.profile)
        return LintConfigurationReadResult(layer: layer, extends: extends, issues: mapper.issues)
    }
}

/// Maps a parsed tree onto the native schema.
private struct Mapper {
    let origin: String
    var issues: [LintConfigurationIssue]

    mutating func issue(_ code: LintConfigurationIssueCode, _ range: SourceRange?, _ subject: String) {
        issues.append(.init(code, origin: origin, range: range, subject: subject))
    }

    mutating func layer(from root: ConfigurationJSON.Node,
                        profile: LintImportProfile) -> (LintConfigurationLayer?, [String]) {
        guard case .object(let members) = root.value else {
            issue(.invalidValue, root.range, "the configuration root (expected an object)")
            return (nil, [])
        }
        var layer = LintConfigurationLayer(origin: origin, profile: profile)
        var extends: [String] = []
        for member in members {
            switch member.key {
            case "$schema":
                if string(member.node) == nil { issue(.invalidValue, member.node.range, "$schema") }
            case "extends":
                extends = strings(member.node, name: "extends") ?? []
            case "preset":
                if let name = string(member.node) {
                    layer.preset = LintPreset(rawValue: name)
                } else {
                    issue(.invalidValue, member.node.range, "preset")
                }
            case "directives":
                if let name = string(member.node) {
                    layer.directives = LintDirectivePolicy(rawValue: name)
                } else {
                    issue(.invalidValue, member.node.range, "directives")
                }
            case "fixes":
                if let name = string(member.node) {
                    layer.fixes = LintFixOffer(rawValue: name)
                } else {
                    issue(.invalidValue, member.node.range, "fixes")
                }
            case "rules":
                layer.assignments = assignments(member.node)
            case "overrides":
                layer.pathOverrides = overrides(member.node)
            default:
                issue(.unknownKey, member.keyRange, member.key)
            }
        }
        return (layer, extends)
    }

    /// markdownlint's schema: `$schema`, `extends`, `default` and rule or tag keys.
    mutating func markdownlintLayer(from root: ConfigurationJSON.Node) -> (LintConfigurationLayer?, [String]) {
        let members: [ConfigurationJSON.Member]
        switch root.value {
        case .object(let values): members = values
        case .null: members = []    // an empty YAML file
        default:
            issue(.invalidValue, root.range, "the configuration root (expected an object)")
            return (nil, [])
        }
        var layer = LintConfigurationLayer(origin: origin, profile: .markdownlint)
        layer.directives = .markdownlint
        var extends: [String] = []
        var initial: LintRuleSetting?
        var initialRange: SourceRange?
        var assignments: [LintRuleAssignment] = []
        for member in members {
            let range = SourceRange(member.keyRange.lowerBound, member.node.range.upperBound)
            switch MarkdownlintNames.lowercased(member.key) {
            case "$schema":
                if string(member.node) == nil { issue(.invalidValue, member.node.range, "$schema") }
            case "extends":
                switch member.node.value {
                case .string(let text) where !text.isEmpty: extends = [text]
                case .null: break
                default: issue(.invalidValue, member.node.range, "extends")
                }
            case "default":
                // Applies before every rule and tag key, wherever it is written.
                if let setting = markdownlintSetting(member.node, selector: member.key, options: false) {
                    initial = setting; initialRange = range
                }
            default:
                let tag = MarkdownlintNames.byTag[MarkdownlintNames.lowercased(member.key)] != nil
                    && MarkdownlintNames.byName[MarkdownlintNames.lowercased(member.key)] == nil
                if let setting = markdownlintSetting(member.node, selector: member.key, options: !tag) {
                    assignments.append(LintRuleAssignment(selector: member.key, setting: setting, range: range))
                }
            }
        }
        if extends.isEmpty {
            // A complete configuration: markdownlint's implicit `default: true`,
            // applied as an assignment so that it carries markdownlint's severity.
            layer.preset = initial?.enabled == false ? LintPreset.none : .markdownlint
            if initial?.enabled != false {
                assignments.insert(LintRuleAssignment(selector: "default", setting: initial ?? LintRuleSetting(enabled: true),
                                                      range: initialRange), at: 0)
            }
        } else if let initial {
            assignments.insert(LintRuleAssignment(selector: "default", setting: initial, range: initialRange), at: 0)
        }
        layer.assignments = assignments
        return (layer, extends)
    }

    /// One markdownlint rule, tag or `default` value. Options of tags and
    /// `default` are not part of markdownlint's model and are reported.
    private mutating func markdownlintSetting(_ node: ConfigurationJSON.Node, selector: String,
                                              options allowed: Bool) -> LintRuleSetting? {
        switch node.value {
        case .boolean(let enabled): return LintRuleSetting(enabled: enabled)
        case .null: return LintRuleSetting(enabled: false)
        case .string("error"): return LintRuleSetting(enabled: true, severity: .error)
        case .string("warning"): return LintRuleSetting(enabled: true, severity: .warning)
        case .object(let members):
            var setting = LintRuleSetting(enabled: true)
            var options: [(key: String, value: LintValue)] = []
            for member in members {
                switch (member.key, member.node.value) {
                case ("enabled", .boolean(let enabled)): setting.enabled = enabled
                case ("severity", .string("error")): setting.severity = .error
                case ("severity", .string("warning")): setting.severity = .warning
                case ("enabled", _), ("severity", _): issue(.invalidValue, member.node.range, selector + "." + member.key)
                default:
                    if allowed { options.append((member.key, member.node.lintValue)) }
                    else { issue(.unknownOption, member.keyRange, selector + ": " + member.key) }
                }
            }
            // Options of a disabled rule have no effect in markdownlint.
            if setting.enabled == true { setting.options = LintObject(options) ?? .empty }
            return setting
        default:
            issue(.invalidValue, node.range, selector)
            return nil
        }
    }

    private func string(_ node: ConfigurationJSON.Node) -> String? {
        if case .string(let text) = node.value { text } else { nil }
    }

    /// A non-empty string or array of non-empty strings.
    private mutating func strings(_ node: ConfigurationJSON.Node, name: String) -> [String]? {
        switch node.value {
        case .string(let text) where !text.isEmpty:
            return [text]
        case .array(let elements):
            var result: [String] = []
            for element in elements {
                if case .string(let text) = element.value, !text.isEmpty {
                    result.append(text)
                } else {
                    issue(.invalidValue, element.range, name)
                }
            }
            return result
        default:
            issue(.invalidValue, node.range, name)
            return nil
        }
    }

    private mutating func assignments(_ node: ConfigurationJSON.Node) -> [LintRuleAssignment] {
        guard case .object(let members) = node.value else {
            issue(.invalidValue, node.range, "rules (expected an object)")
            return []
        }
        return members.compactMap { member in
            setting(member.node, selector: member.key).map {
                LintRuleAssignment(selector: member.key, setting: $0,
                                   range: SourceRange(member.keyRange.lowerBound, member.node.range.upperBound))
            }
        }
    }

    private mutating func setting(_ node: ConfigurationJSON.Node, selector: String) -> LintRuleSetting? {
        switch node.value {
        case .boolean(let enabled):
            return LintRuleSetting(enabled: enabled)
        case .string("off"):
            return LintRuleSetting(enabled: false)
        case .string(let name):
            guard let severity = Self.severity(name) else {
                issue(.invalidValue, node.range, selector)
                return nil
            }
            return LintRuleSetting(enabled: true, severity: severity)
        case .object(let members):
            var setting = LintRuleSetting()
            for member in members {
                switch (member.key, member.node.value) {
                case ("enabled", .boolean(let enabled)):
                    setting.enabled = enabled
                case ("severity", .string(let name)) where Self.severity(name) != nil:
                    setting.severity = Self.severity(name)
                case ("options", .object):
                    if case .object(let options) = member.node.lintValue { setting.options = options }
                case ("enabled", _), ("severity", _), ("options", _):
                    issue(.invalidValue, member.node.range, selector + "." + member.key)
                default:
                    issue(.unknownKey, member.keyRange, selector + "." + member.key)
                }
            }
            return setting
        default:
            issue(.invalidValue, node.range, selector)
            return nil
        }
    }

    private static func severity(_ name: String) -> DiagnosticSeverity? {
        switch name {
        case "information": .information
        case "warning": .warning
        case "error": .error
        default: nil
        }
    }

    private mutating func overrides(_ node: ConfigurationJSON.Node) -> [LintPathOverride] {
        guard case .array(let elements) = node.value else {
            issue(.invalidValue, node.range, "overrides (expected an array)")
            return []
        }
        var result: [LintPathOverride] = []
        for element in elements {
            guard case .object(let members) = element.value else {
                issue(.invalidValue, element.range, "overrides entry (expected an object)")
                continue
            }
            var patterns: [String]?
            var assignments: [LintRuleAssignment] = []
            for member in members {
                switch member.key {
                case "files": patterns = strings(member.node, name: "overrides files")
                case "rules": assignments = self.assignments(member.node)
                default: issue(.unknownKey, member.keyRange, "overrides." + member.key)
                }
            }
            guard let patterns, !patterns.isEmpty else {
                issue(.invalidValue, element.range, "overrides files (missing)")
                continue
            }
            result.append(LintPathOverride(patterns: patterns, assignments: assignments, range: element.range))
        }
        return result
    }
}

/// A small JSON/JSONC parser that keeps byte ranges. Strict JSON unless
/// `relaxed`, which adds comments and trailing commas. A leading UTF-8 BOM is
/// skipped. Duplicate keys are recorded; the first value wins unless
/// `lastValueWins` selects replacement at the original member position.
struct ConfigurationJSON {
    indirect enum Value {
        case null, boolean(Bool), integer(Int), number(Double), string(String)
        case array([Node]), object([Member])
    }

    struct Node {
        var value: Value
        var range: SourceRange

        var lintValue: LintValue {
            switch value {
            case .null: .null
            case .boolean(let value): .boolean(value)
            case .integer(let value): .integer(value)
            case .number(let value): .number(value)
            case .string(let value): .string(value)
            case .array(let nodes): .array(nodes.map(\.lintValue))
            // Duplicate keys were resolved while parsing, so keys are unique.
            case .object(let members): .object(LintObject(members.map { (key: $0.key, value: $0.node.lintValue) }) ?? .empty)
            }
        }
    }

    struct Member {
        var key: String
        var keyRange: SourceRange
        var node: Node
    }

    struct Failure: Error {
        var code: LintConfigurationIssueCode
        var offset: Int
        var subject: String
    }

    let bytes: [UInt8]
    let relaxed: Bool
    let maximumDepth: Int
    let lastValueWins: Bool
    private var index = 0
    private var depth = 0
    private(set) var duplicates: [(key: String, range: SourceRange)] = []

    init(bytes: [UInt8], relaxed: Bool, maximumDepth: Int, lastValueWins: Bool = false) {
        self.bytes = bytes
        self.relaxed = relaxed
        self.maximumDepth = maximumDepth
        self.lastValueWins = lastValueWins
    }

    mutating func parse() throws(Failure) -> Node {
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { index = 3 }
        try skipTrivia()
        let node = try value()
        try skipTrivia()
        guard index == bytes.count else { throw syntax("unexpected content after the value") }
        return node
    }

    private func syntax(_ subject: String, at offset: Int? = nil) -> Failure {
        Failure(code: .invalidSyntax, offset: offset ?? index, subject: subject)
    }

    private var current: UInt8? { index < bytes.count ? bytes[index] : nil }

    private mutating func skipTrivia() throws(Failure) {
        while let byte = current {
            switch byte {
            case 0x20, 0x09, 0x0A, 0x0D:
                index += 1
            case UInt8(ascii: "/") where relaxed && index + 1 < bytes.count && bytes[index + 1] == UInt8(ascii: "/"):
                while let next = current, next != 0x0A, next != 0x0D { index += 1 }
            case UInt8(ascii: "/") where relaxed && index + 1 < bytes.count && bytes[index + 1] == UInt8(ascii: "*"):
                let start = index
                index += 2
                while index + 1 < bytes.count, !(bytes[index] == UInt8(ascii: "*") && bytes[index + 1] == UInt8(ascii: "/")) {
                    index += 1
                }
                guard index + 1 < bytes.count else { throw syntax("unterminated comment", at: start) }
                index += 2
            default:
                return
            }
        }
    }

    private mutating func value() throws(Failure) -> Node {
        let start = index
        guard let byte = current else { throw syntax("a value is missing") }
        switch byte {
        case UInt8(ascii: "{"): return try container(start: start, object: true)
        case UInt8(ascii: "["): return try container(start: start, object: false)
        case UInt8(ascii: "\""): return Node(value: .string(try string()), range: SourceRange(start, index))
        case UInt8(ascii: "t"): try literal("true"); return Node(value: .boolean(true), range: SourceRange(start, index))
        case UInt8(ascii: "f"): try literal("false"); return Node(value: .boolean(false), range: SourceRange(start, index))
        case UInt8(ascii: "n"): try literal("null"); return Node(value: .null, range: SourceRange(start, index))
        case UInt8(ascii: "-"), UInt8(ascii: "0")...UInt8(ascii: "9"): return try number()
        default: throw syntax("unexpected character")
        }
    }

    private mutating func literal(_ word: String) throws(Failure) {
        let expected = Array(word.utf8)
        guard bytes[index...].starts(with: expected) else { throw syntax("unexpected character") }
        index += expected.count
    }

    private mutating func container(start: Int, object: Bool) throws(Failure) -> Node {
        depth += 1
        guard depth <= maximumDepth else {
            throw Failure(code: .limitExceeded, offset: start, subject: "nesting deeper than \(maximumDepth)")
        }
        defer { depth -= 1 }
        let close = object ? UInt8(ascii: "}") : UInt8(ascii: "]")
        index += 1
        var members: [Member] = []
        var elements: [Node] = []
        var memberIndices: [String: Int] = [:]
        try skipTrivia()
        if current == close {
            index += 1
        } else {
            while true {
                if object {
                    let keyStart = index
                    guard current == UInt8(ascii: "\"") else { throw syntax("expected a quoted key") }
                    let key = try string()
                    let keyRange = SourceRange(keyStart, index)
                    try skipTrivia()
                    guard current == UInt8(ascii: ":") else { throw syntax("expected “:”") }
                    index += 1
                    try skipTrivia()
                    let node = try value()
                    let member = Member(key: key, keyRange: keyRange, node: node)
                    if let previous = memberIndices[key] {
                        duplicates.append((key, keyRange))
                        if lastValueWins { members[previous] = member }
                    } else {
                        memberIndices[key] = members.count
                        members.append(member)
                    }
                } else {
                    elements.append(try value())
                }
                try skipTrivia()
                if current == close { index += 1; break }
                guard current == UInt8(ascii: ",") else { throw syntax(object ? "expected “,” or “}”" : "expected “,” or “]”") }
                index += 1
                try skipTrivia()
                if relaxed && current == close { index += 1; break }
            }
        }
        return Node(value: object ? .object(members) : .array(elements), range: SourceRange(start, index))
    }

    private mutating func string() throws(Failure) -> String {
        let start = index
        index += 1
        var text: [UInt8] = []
        while true {
            guard let byte = current else { throw syntax("unterminated string", at: start) }
            switch byte {
            case UInt8(ascii: "\""):
                index += 1
                // Round-tripping rejects invalid UTF-8 without Foundation.
                let decoded = String(decoding: text, as: UTF8.self)
                guard decoded.utf8.elementsEqual(text) else { throw syntax("invalid UTF-8 in a string", at: start) }
                return decoded
            case UInt8(ascii: "\\"):
                index += 1
                guard let escape = current else { throw syntax("unterminated string", at: start) }
                index += 1
                switch escape {
                case UInt8(ascii: "\""), UInt8(ascii: "\\"), UInt8(ascii: "/"): text.append(escape)
                case UInt8(ascii: "b"): text.append(0x08)
                case UInt8(ascii: "f"): text.append(0x0C)
                case UInt8(ascii: "n"): text.append(0x0A)
                case UInt8(ascii: "r"): text.append(0x0D)
                case UInt8(ascii: "t"): text.append(0x09)
                case UInt8(ascii: "u"): text += try unicodeEscape()
                default: throw syntax("invalid escape", at: index - 2)
                }
            case 0..<0x20:
                throw syntax("control character in a string")
            default:
                text.append(byte)
                index += 1
            }
        }
    }

    /// After `\u`: four hex digits, with a following low surrogate when needed.
    private mutating func unicodeEscape() throws(Failure) -> [UInt8] {
        let start = index - 2
        var unit = try hex4()
        if (0xD800...0xDBFF).contains(unit) {
            guard bytes[index...].starts(with: [UInt8(ascii: "\\"), UInt8(ascii: "u")]) else {
                throw syntax("unpaired surrogate", at: start)
            }
            index += 2
            let low = try hex4()
            guard (0xDC00...0xDFFF).contains(low) else { throw syntax("unpaired surrogate", at: start) }
            unit = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00)
        } else if (0xDC00...0xDFFF).contains(unit) {
            throw syntax("unpaired surrogate", at: start)
        }
        guard let scalar = Unicode.Scalar(unit) else { throw syntax("invalid escape", at: start) }
        return Array(String(Character(scalar)).utf8)
    }

    private mutating func hex4() throws(Failure) -> UInt32 {
        var result: UInt32 = 0
        for _ in 0..<4 {
            guard let byte = current else { throw syntax("invalid escape") }
            let digit: UInt8
            switch byte {
            case UInt8(ascii: "0")...UInt8(ascii: "9"): digit = byte - UInt8(ascii: "0")
            case UInt8(ascii: "a")...UInt8(ascii: "f"): digit = byte - UInt8(ascii: "a") + 10
            case UInt8(ascii: "A")...UInt8(ascii: "F"): digit = byte - UInt8(ascii: "A") + 10
            default: throw syntax("invalid escape")
            }
            result = result << 4 | UInt32(digit)
            index += 1
        }
        return result
    }

    private mutating func number() throws(Failure) -> Node {
        let start = index
        func digits() -> Int {
            let first = index
            while let byte = current, (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) { index += 1 }
            return index - first
        }
        if current == UInt8(ascii: "-") { index += 1 }
        if current == UInt8(ascii: "0") {
            index += 1
        } else if digits() == 0 {
            throw syntax("invalid number", at: start)
        }
        var integral = true
        if current == UInt8(ascii: ".") {
            index += 1
            integral = false
            guard digits() > 0 else { throw syntax("invalid number", at: start) }
        }
        if current == UInt8(ascii: "e") || current == UInt8(ascii: "E") {
            index += 1
            integral = false
            if current == UInt8(ascii: "+") || current == UInt8(ascii: "-") { index += 1 }
            guard digits() > 0 else { throw syntax("invalid number", at: start) }
        }
        let text = String(decoding: bytes[start..<index], as: UTF8.self)
        let range = SourceRange(start, index)
        if integral, let value = Int(text) { return Node(value: .integer(value), range: range) }
        guard let value = Double(text), value.isFinite else {
            throw Failure(code: .invalidValue, offset: start, subject: "number \(text) (not finite)")
        }
        if let exact = Int(exactly: value) { return Node(value: .integer(exact), range: range) }
        return Node(value: .number(value), range: range)
    }
}
