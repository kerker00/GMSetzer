public import SetzerSyntax

/// Where an effective setting came from, for explanations.
public struct LintSettingOrigin: Hashable, Sendable {
    /// Logical layer origin, e.g. `docs/.gmsetzerlint.json` or `host`.
    public let layer: String
    /// The selector as written, e.g. `markdownlint/MD001` or a preset name.
    public let selector: String
    /// Position of the assignment inside the configuration bytes.
    public let range: SourceRange?
}

/// One enabled rule with its resolved severity and options.
public struct LintEffectiveRule: Hashable, Sendable {
    public let id: LintRuleID
    public let severity: DiagnosticSeverity
    public let options: LintObject
    public let origins: [LintSettingOrigin]

    init(id: LintRuleID, severity: DiagnosticSeverity, options: LintObject = .empty,
         origins: [LintSettingOrigin] = []) {
        self.id = id
        self.severity = severity
        self.options = options
        self.origins = origins
    }
}

/// A validated, immutable selection of rules.
///
/// `off` is the API default. Compiled configurations come from
/// `LintConfigurationCompiler` (WP07); until then only `off` is public.
public struct LintConfiguration: Hashable, Sendable {
    /// Enabled rules sorted by ID.
    let rules: [LintEffectiveRule]

    /// No rule is enabled; analysis returns no findings and does no work.
    public static let off = LintConfiguration(rules: [])

    init(rules: [LintEffectiveRule]) {
        var unique: [LintRuleID: LintEffectiveRule] = [:]
        for rule in rules { unique[rule.id] = rule }
        self.rules = unique.values.sorted { $0.id < $1.id }
    }

    /// Canonical, process-hash independent identity of the behaviour:
    /// rule IDs, severities and options. Origins only explain and are excluded.
    public var identity: String {
        "lint-v1|" + rules.map { rule in
            rule.id.rawValue + ":" + Self.severityName(rule.severity) + ":"
                + LintValue.object(rule.options).canonicalJSON
        }.joined(separator: ",")
    }

    /// The rules that apply to the document with `key`. Path overrides are
    /// added with the configuration compiler; today every key gets all rules.
    public func effectiveRules(for key: LintDocumentKey?) -> [LintEffectiveRule] {
        rules
    }

    private static func severityName(_ severity: DiagnosticSeverity) -> String {
        switch severity {
        case .information: "information"
        case .warning: "warning"
        case .error: "error"
        }
    }
}

extension LintValue {
    /// Deterministic JSON text: object member order is kept, strings escape
    /// only `"`, `\` and control characters, numbers use Swift's shortest
    /// round-trip form.
    var canonicalJSON: String {
        var output = ""
        write(to: &output)
        return output
    }

    private func write(to output: inout String) {
        switch self {
        case .null: output += "null"
        case .boolean(let value): output += value ? "true" : "false"
        case .integer(let value): output += String(value)
        case .number(let value): output += value.description
        case .string(let value): Self.writeString(value, to: &output)
        case .array(let items):
            output += "["
            for (position, item) in items.enumerated() {
                if position > 0 { output += "," }
                item.write(to: &output)
            }
            output += "]"
        case .object(let object):
            output += "{"
            for (position, member) in object.enumerated() {
                if position > 0 { output += "," }
                Self.writeString(member.key, to: &output)
                output += ":"
                member.value.write(to: &output)
            }
            output += "}"
        }
    }

    private static func writeString(_ text: String, to output: inout String) {
        output += "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": output += "\\\""
            case "\\": output += "\\\\"
            case "\n": output += "\\n"
            case "\r": output += "\\r"
            case "\t": output += "\\t"
            case _ where scalar.value < 0x20:
                let hex = String(scalar.value, radix: 16)
                output += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
            default: output.unicodeScalars.append(scalar)
            }
        }
        output += "\""
    }
}
