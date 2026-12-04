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
    /// Every option of the rule in documented order, defaults filled in.
    public let options: LintObject
    public let origins: [LintSettingOrigin]
    /// Enabled only through a preset and needs parser extensions: when the
    /// document lacks them the rule does not apply and is not reported skipped.
    let whenExtensionsPresent: Bool

    init(id: LintRuleID, severity: DiagnosticSeverity, options: LintObject = .empty,
         origins: [LintSettingOrigin] = [], whenExtensionsPresent: Bool = false) {
        self.id = id
        self.severity = severity
        self.options = options
        self.origins = origins
        self.whenExtensionsPresent = whenExtensionsPresent
    }
}

/// A validated, immutable rule selection, possibly varying by document key.
///
/// `off` is the API default. Other configurations come from
/// `LintConfigurationCompiler`.
public struct LintConfiguration: Hashable, Sendable {
    /// A rule's defaults, captured at compile time so that replaying needs
    /// no catalogue.
    struct RuleDefaults: Hashable, Sendable {
        let id: LintRuleID
        let severity: DiagnosticSeverity
        let options: [(name: String, value: LintValue)]
        let needsExtensions: Bool

        static func == (lhs: RuleDefaults, rhs: RuleDefaults) -> Bool {
            lhs.id == rhs.id && lhs.severity == rhs.severity && lhs.needsExtensions == rhs.needsExtensions
                && lhs.options.elementsEqual(rhs.options) { $0.name == $1.name && $0.value == $1.value }
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(id)
            hasher.combine(severity)
            hasher.combine(needsExtensions)
            for option in options { hasher.combine(option.name); hasher.combine(option.value) }
        }
    }

    /// One validated change, in application order.
    enum Step: Hashable, Sendable {
        /// Disable everything, then enable `members`.
        case preset(LintPreset, members: [RuleDefaults], origin: LintSettingOrigin)
        /// Change one rule; `patterns` restricts it to matching document keys.
        case set(RuleDefaults, enabled: Bool?, severity: DiagnosticSeverity?, options: LintObject,
                 origin: LintSettingOrigin, patterns: [String]?)
    }

    let steps: [Step]
    /// The nearest layer's directive policy.
    public let directives: LintDirectivePolicy
    /// The nearest layer's fix offer.
    public let fixes: LintFixOffer

    /// No rule is enabled; analysis returns no findings and does no work.
    public static let off = LintConfiguration(steps: [], directives: .native)

    init(steps: [Step], directives: LintDirectivePolicy, fixes: LintFixOffer = .all) {
        self.steps = steps
        self.directives = directives
        self.fixes = fixes
    }

    /// Enables exactly `rules` with their given settings (tests and adapters).
    init(rules: [LintEffectiveRule]) {
        steps = rules.map { rule in
            .set(RuleDefaults(id: rule.id, severity: rule.severity,
                              options: rule.options.map { ($0.key, $0.value) }, needsExtensions: false),
                 enabled: true, severity: rule.severity, options: .empty,
                 origin: rule.origins.first ?? LintSettingOrigin(layer: "internal", selector: rule.id.rawValue, range: nil),
                 patterns: nil)
        }
        directives = .native
        fixes = .all
    }

    /// Canonical, process-hash independent identity of the behaviour. Origins
    /// only explain and are excluded. Without path overrides it lists the
    /// effective rules; otherwise the ordered steps follow.
    public var identity: String {
        var text = "lint-v1|" + effectiveRules(for: nil).map(Self.canonical).joined(separator: ",")
        if steps.contains(where: { if case .set(_, _, _, _, _, let patterns) = $0 { patterns != nil } else { false } }) {
            text += "|steps:" + steps.map { step in
                switch step {
                case .preset(let preset, let members, _):
                    "preset=" + preset.rawValue + "[" + members.map(\.id.rawValue).joined(separator: ",") + "]"
                case .set(let defaults, let enabled, let severity, let options, _, let patterns):
                    "set=" + defaults.id.rawValue + ":" + (enabled.map { $0 ? "on" : "off" } ?? "-") + ":"
                        + (severity.map(Self.severityName) ?? "-") + ":" + LintValue.object(options).canonicalJSON
                        + ":" + (patterns.map { LintValue.array($0.map(LintValue.string)).canonicalJSON } ?? "*")
                }
            }.joined(separator: ";")
        }
        if directives != .native { text += "|directives:" + directives.rawValue }
        if fixes != .all { text += "|fixes:" + fixes.rawValue }
        return text
    }

    /// The rules that apply to the document with `key`, sorted by ID. Path
    /// overrides apply only when a key is given and matches.
    public func effectiveRules(for key: LintDocumentKey?) -> [LintEffectiveRule] {
        struct State {
            var enabled: Bool
            var severity: DiagnosticSeverity
            var options: [(name: String, value: LintValue)]
            var origins: [LintSettingOrigin]
            var conditional: Bool
        }
        var states: [LintRuleID: State] = [:]
        func initial(_ defaults: RuleDefaults) -> State {
            State(enabled: false, severity: defaults.severity, options: defaults.options, origins: [], conditional: false)
        }
        for step in steps {
            switch step {
            case .preset(_, let members, let origin):
                states = [:]
                for member in members {
                    var state = initial(member)
                    state.enabled = true
                    state.origins = [origin]
                    state.conditional = member.needsExtensions
                    states[member.id] = state
                }
            case .set(let defaults, let enabled, let severity, let options, let origin, let patterns):
                if let patterns {
                    guard let key, patterns.contains(where: { Self.matches(pattern: $0, key: key.rawValue) }) else { continue }
                }
                var state = states[defaults.id] ?? initial(defaults)
                if let enabled {
                    state.enabled = enabled
                    if enabled { state.conditional = false }
                }
                if let severity { state.severity = severity }
                for (name, value) in options {
                    if let index = state.options.firstIndex(where: { $0.name == name }) { state.options[index].value = value }
                }
                state.origins.append(origin)
                states[defaults.id] = state
            }
        }
        return states.filter(\.value.enabled).map { id, state in
            LintEffectiveRule(id: id, severity: state.severity,
                              options: LintObject(state.options.map { (key: $0.name, value: $0.value) }) ?? .empty,
                              origins: state.origins, whenExtensionsPresent: state.conditional)
        }.sorted { $0.id < $1.id }
    }

    private static func canonical(_ rule: LintEffectiveRule) -> String {
        rule.id.rawValue + ":" + severityName(rule.severity) + ":" + LintValue.object(rule.options).canonicalJSON
            + (rule.whenExtensionsPresent ? ":if-extensions" : "")
    }

    static func severityName(_ severity: DiagnosticSeverity) -> String {
        switch severity {
        case .information: "information"
        case .warning: "warning"
        case .error: "error"
        }
    }

    /// Whether `pattern` is a valid relative glob in the documented subset.
    static func isValidPattern(_ pattern: String) -> Bool {
        guard !pattern.isEmpty, !pattern.hasPrefix("/"), !pattern.contains("\\") else { return false }
        return pattern.split(separator: "/", omittingEmptySubsequences: false).allSatisfy { segment in
            !segment.isEmpty && segment != "." && segment != ".." && (segment == "**" || !segment.contains("**"))
        }
    }

    /// Segment-wise glob match; `**` spans zero or more whole segments.
    static func matches(pattern: String, key: String) -> Bool {
        let parts = pattern.split(separator: "/").map(Array.init)
        let segments = key.split(separator: "/").map(Array.init)
        var memo: [Int: Bool] = [:]
        func match(_ p: Int, _ s: Int) -> Bool {
            let slot = p * (segments.count + 1) + s
            if let known = memo[slot] { return known }
            let result: Bool
            if p == parts.count {
                result = s == segments.count
            } else if parts[p] == Array("**") {
                result = match(p + 1, s) || (s < segments.count && match(p, s + 1))
            } else {
                result = s < segments.count && segmentMatches(parts[p], segments[s]) && match(p + 1, s + 1)
            }
            memo[slot] = result
            return result
        }
        return match(0, 0)
    }

    private static func segmentMatches(_ pattern: [Character], _ text: [Character]) -> Bool {
        var p = 0, t = 0, star = -1, resume = 0
        while t < text.count {
            if p < pattern.count, pattern[p] == "?" || pattern[p] == text[t] {
                p += 1; t += 1
            } else if p < pattern.count, pattern[p] == "*" {
                star = p; resume = t; p += 1
            } else if star >= 0 {
                p = star + 1; resume += 1; t = resume
            } else {
                return false
            }
        }
        while p < pattern.count, pattern[p] == "*" { p += 1 }
        return p == pattern.count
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
