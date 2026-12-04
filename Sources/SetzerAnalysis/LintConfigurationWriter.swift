/// One layer written as configuration text.
public struct LintConfigurationWriteResult: Sendable {
    /// UTF-8 JSON ending in a line feed; `nil` when the layer cannot be
    /// written without changing its meaning.
    public let bytes: [UInt8]?
    public let issues: [LintConfigurationIssue]
}

/// Writes a layer as canonical native configuration, `.gmsetzerlint.json`.
///
/// Reading the bytes with `LintConfigurationReader` (format `.json`, profile
/// `.native`) gives the same layer apart from origin and ranges, so a host
/// can persist its settings and CLI or CI runs use the same file. The output
/// is deterministic: keys in a fixed order (`extends`, `preset`, `directives`,
/// `fixes`, `rules`, `overrides`), assignments in layer order, two-space
/// indentation, no comments. A number value with an integral value is read
/// back as `.integer`, as every JSON number is.
///
/// A layer cannot be written, and the result carries an issue instead of
/// bytes, when it uses another import profile, repeats a selector in one
/// rule list, has a path override without patterns or holds a non-finite
/// number.
public enum LintConfigurationWriter {
    /// - Parameters:
    ///   - layer: The layer; its origin names the issues.
    ///   - extends: References to write as `extends`, unresolved.
    public static func write(_ layer: LintConfigurationLayer, extends: [String] = []) -> LintConfigurationWriteResult {
        var issues: [LintConfigurationIssue] = []
        func issue(_ code: LintConfigurationIssueCode, _ subject: String, selector: String? = nil) {
            issues.append(.init(code, origin: layer.origin, range: nil, subject: subject, selector: selector))
        }
        if layer.profile != .native {
            issue(.unsupportedConstruct, "writing \(layer.profile.rawValue) configuration")
        }
        if extends.contains(where: \.isEmpty) { issue(.invalidValue, "extends") }
        for list in [layer.assignments] + layer.pathOverrides.map(\.assignments) {
            var seen = Set<String>()
            for assignment in list where !seen.insert(assignment.selector).inserted {
                issue(.duplicateKey, assignment.selector, selector: assignment.selector)
            }
            for assignment in list where !isFinite(.object(assignment.setting.options)) {
                issue(.invalidValue, assignment.selector + ": non-finite number", selector: assignment.selector)
            }
        }
        for override in layer.pathOverrides where override.patterns.isEmpty || override.patterns.contains(where: \.isEmpty) {
            issue(.invalidValue, "overrides files (missing)")
        }
        guard issues.isEmpty else { return LintConfigurationWriteResult(bytes: nil, issues: issues) }

        var root: [(key: String, value: LintValue)] = []
        if extends.count == 1 { root.append(("extends", .string(extends[0]))) }
        if extends.count > 1 { root.append(("extends", .array(extends.map(LintValue.string)))) }
        if let preset = layer.preset { root.append(("preset", .string(preset.rawValue))) }
        if let directives = layer.directives { root.append(("directives", .string(directives.rawValue))) }
        if let fixes = layer.fixes { root.append(("fixes", .string(fixes.rawValue))) }
        if !layer.assignments.isEmpty { root.append(("rules", rules(layer.assignments))) }
        if !layer.pathOverrides.isEmpty {
            root.append(("overrides", .array(layer.pathOverrides.map { override in
                .object(LintObject([("files", .array(override.patterns.map(LintValue.string))),
                                    ("rules", rules(override.assignments))]) ?? .empty)
            })))
        }
        var text = ""
        write(.object(LintObject(root) ?? .empty), indent: "", to: &text)
        text += "\n"
        return LintConfigurationWriteResult(bytes: Array(text.utf8), issues: [])
    }

    /// Selectors are unique here, checked by the caller.
    private static func rules(_ assignments: [LintRuleAssignment]) -> LintValue {
        .object(LintObject(assignments.map { (key: $0.selector, value: value(of: $0.setting)) }) ?? .empty)
    }

    /// The shortest native form that reads back as `setting`.
    private static func value(of setting: LintRuleSetting) -> LintValue {
        if setting.options.isEmpty {
            switch (setting.enabled, setting.severity) {
            case (true?, nil): return .boolean(true)
            case (false?, nil): return .boolean(false)
            case (true?, let severity?): return .string(LintConfiguration.severityName(severity))
            default: break
            }
        }
        var members: [(key: String, value: LintValue)] = []
        if let enabled = setting.enabled { members.append(("enabled", .boolean(enabled))) }
        if let severity = setting.severity { members.append(("severity", .string(LintConfiguration.severityName(severity)))) }
        if !setting.options.isEmpty { members.append(("options", .object(setting.options))) }
        return .object(LintObject(members) ?? .empty)
    }

    private static func isFinite(_ value: LintValue) -> Bool {
        switch value {
        case .number(let number): number.isFinite
        case .array(let items): items.allSatisfy(isFinite)
        case .object(let object): object.values.allSatisfy(isFinite)
        default: true
        }
    }

    /// Indented JSON; scalars use the canonical JSON form.
    private static func write(_ value: LintValue, indent: String, to text: inout String) {
        let inner = indent + "  "
        switch value {
        case .array(let items) where !items.isEmpty:
            text += "[\n"
            for (position, item) in items.enumerated() {
                text += inner
                write(item, indent: inner, to: &text)
                text += position + 1 < items.count ? ",\n" : "\n"
            }
            text += indent + "]"
        case .object(let object) where !object.isEmpty:
            text += "{\n"
            for (position, member) in object.enumerated() {
                text += inner + LintValue.string(member.key).canonicalJSON + ": "
                write(member.value, indent: inner, to: &text)
                text += position + 1 < object.count ? ",\n" : "\n"
            }
            text += indent + "}"
        default:
            text += value.canonicalJSON
        }
    }
}
