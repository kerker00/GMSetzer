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
    /// Behaviour selected by the native ID or the imported foreign selector.
    /// The markdownlint profile retains its own defaults and source semantics.
    public let profile: LintImportProfile
    public let origins: [LintSettingOrigin]
    /// Enabled only through a preset and needs parser extensions: when the
    /// document lacks them the rule does not apply and is not reported skipped.
    let whenExtensionsPresent: Bool

    init(id: LintRuleID, severity: DiagnosticSeverity, options: LintObject = .empty,
         origins: [LintSettingOrigin] = [], whenExtensionsPresent: Bool = false,
         profile: LintImportProfile = .native) {
        self.id = id
        self.severity = severity
        self.options = options
        self.profile = profile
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
        var profile: LintImportProfile = .native

        static func == (lhs: RuleDefaults, rhs: RuleDefaults) -> Bool {
            lhs.id == rhs.id && lhs.severity == rhs.severity && lhs.needsExtensions == rhs.needsExtensions
                && lhs.profile == rhs.profile
                && lhs.options.elementsEqual(rhs.options) { $0.name == $1.name && $0.value == $1.value }
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(id)
            hasher.combine(severity)
            hasher.combine(needsExtensions)
            hasher.combine(profile)
            for option in options { hasher.combine(option.name); hasher.combine(option.value) }
        }
    }

    /// Keep compiled patterns distinct even when Swift String equality would
    /// consider their Unicode spellings canonically equivalent.
    struct PathPattern: Hashable, Sendable {
        let text: String
        init(_ text: String) { self.text = text }
        static func == (lhs: Self, rhs: Self) -> Bool { lhs.text.utf8.elementsEqual(rhs.text.utf8) }
        func hash(into hasher: inout Hasher) { hasher.combine(Array(text.utf8)) }
    }

    /// One validated change, in application order.
    enum Step: Hashable, Sendable {
        /// Disable everything, then enable `members`.
        case preset(LintPreset, members: [RuleDefaults], origin: LintSettingOrigin)
        /// Change one rule; `patterns` restricts it to matching document keys.
        case set(RuleDefaults, enabled: Bool?, severity: DiagnosticSeverity?, options: LintObject,
                 origin: LintSettingOrigin, patterns: [PathPattern]?)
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
                              options: rule.options.map { ($0.key, $0.value) }, needsExtensions: false, profile: rule.profile),
                 enabled: true, severity: rule.severity, options: rule.options,
                 origin: rule.origins.first ?? LintSettingOrigin(layer: "internal", selector: rule.id.rawValue, range: nil),
                 patterns: nil)
        }
        directives = .native
        fixes = .all
    }

    /// Canonical, process-hash independent identity of the behaviour. Origins
    /// only explain and are excluded. Without path overrides it lists the
    /// effective rules; otherwise the ordered steps follow.
    /// Compare/store its UTF-8 bytes to retain exact Unicode spelling.
    public var identity: String {
        var text = "lint-v1|" + effectiveRules(for: nil).map(Self.canonical).joined(separator: ",")
        if steps.contains(where: { if case .set(_, _, _, _, _, let patterns) = $0 { patterns != nil } else { false } }) {
            text += "|steps:" + steps.map { step in
                switch step {
                case .preset(let preset, let members, _):
                    "preset=" + preset.rawValue + "[" + members.map(\.id.rawValue).joined(separator: ",") + "]"
                case .set(let defaults, let enabled, let severity, let options, _, let patterns):
                    "set=" + defaults.id.rawValue + (defaults.profile == .native ? "" : "@" + defaults.profile.rawValue)
                        + ":" + (enabled.map { $0 ? "on" : "off" } ?? "-") + ":"
                        + (severity.map(Self.severityName) ?? "-") + ":" + LintValue.object(options).canonicalJSON
                        + ":" + (patterns.map { LintValue.array($0.map { .string($0.text) }).canonicalJSON } ?? "*")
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
            var profile: LintImportProfile
            var explicitOptions: Set<String>
        }
        var states: [LintRuleID: State] = [:]
        func initial(_ defaults: RuleDefaults) -> State {
            State(enabled: false, severity: defaults.severity, options: defaults.options, origins: [], conditional: false,
                  profile: defaults.profile, explicitOptions: [])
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
                    guard let key, patterns.contains(where: { Self.matches(pattern: $0.text, key: key.rawValue) }) else { continue }
                }
                var state = states[defaults.id] ?? initial(defaults)
                if state.profile != defaults.profile || (defaults.profile == .markdownlint && enabled == true) {
                    let wasEnabled = state.enabled, origins = state.origins
                    state = initial(defaults)
                    state.enabled = wasEnabled
                    state.origins = origins
                }
                if let enabled {
                    state.enabled = enabled
                    if enabled { state.conditional = false }
                }
                if let severity { state.severity = severity }
                for (name, value) in options {
                    if let index = state.options.firstIndex(where: { $0.name == name }) { state.options[index].value = value }
                    state.explicitOptions.insert(name)
                }
                state.origins.append(origin)
                states[defaults.id] = state
            }
        }
        return states.filter(\.value.enabled).map { id, state in
            var options = state.options
            if state.profile == .markdownlint && id == .lineLength {
                let line = options.first { $0.name == "line_length" }?.value ?? .integer(80)
                for name in ["heading_line_length", "code_block_line_length"] where !state.explicitOptions.contains(name) {
                    if let index = options.firstIndex(where: { $0.name == name }) { options[index].value = line }
                }
            }
            return LintEffectiveRule(id: id, severity: state.severity,
                              options: LintObject(options.map { (key: $0.name, value: $0.value) }) ?? .empty,
                              origins: state.origins, whenExtensionsPresent: state.conditional, profile: state.profile)
        }.sorted { $0.id < $1.id }
    }

    private static func canonical(_ rule: LintEffectiveRule) -> String {
        var options = rule.options
        // The new opt-in gate is a no-op when false. Preserve the existing
        // filename policy's behavior identity; explicit ordered override steps
        // above still retain false because it can reset an earlier true value.
        if rule.profile == .native, rule.id == .fileNameCharacters, options["portable"] == .boolean(false),
           let legacy = LintObject(options.filter { $0.key != "portable" }) { options = legacy }
        return rule.id.rawValue + ":" + severityName(rule.severity) + ":" + LintValue.object(options).canonicalJSON
            + (rule.profile == .native ? "" : ":profile=" + rule.profile.rawValue)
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
        let bytes = Array(pattern.utf8)
        guard !bytes.isEmpty, bytes.first != 47, !bytes.contains(92) else { return false }
        return bytes.split(separator: 47, omittingEmptySubsequences: false).allSatisfy { segment in
            !segment.isEmpty && !segment.elementsEqual([46]) && !segment.elementsEqual([46, 46])
                && (segment.elementsEqual([42, 42]) || !zip(segment, segment.dropFirst()).contains { $0.0 == 42 && $0.1 == 42 })
        }
    }

    /// Exact scalar spelling is equivalent to exact UTF-8 for valid Strings.
    /// ASCII `/` separates segments; `**` spans zero or more whole segments.
    static func matches(pattern: String, key: String) -> Bool {
        let parts = pattern.unicodeScalars.split(separator: "/").map(Array.init)
        let segments = key.unicodeScalars.split(separator: "/").map(Array.init)
        var memo: [Int: Bool] = [:]
        func match(_ p: Int, _ s: Int) -> Bool {
            let slot = p * (segments.count + 1) + s
            if let known = memo[slot] { return known }
            let result: Bool
            if p == parts.count {
                result = s == segments.count
            } else if parts[p] == Array("**".unicodeScalars) {
                result = match(p + 1, s) || (s < segments.count && match(p, s + 1))
            } else {
                result = s < segments.count && segmentMatches(parts[p], segments[s]) && match(p + 1, s + 1)
            }
            memo[slot] = result
            return result
        }
        return match(0, 0)
    }

    private static func segmentMatches(_ pattern: [Unicode.Scalar], _ text: [Unicode.Scalar]) -> Bool {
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
