public import SetzerSyntax

/// English and German text for one message key.
///
/// Templates contain literal text and `{name}` placeholders. A placeholder is
/// filled from the message's argument of the same name: strings verbatim,
/// integers in decimal. Both languages must use the same placeholders.
struct LintMessageTemplate: Hashable, Sendable {
    let key: String
    let english: String
    let german: String

    init(_ key: String, english: String, german: String) {
        self.key = key
        self.english = english
        self.german = german
    }

    /// Placeholder names, or `nil` when the template has unbalanced braces
    /// or an empty or nested placeholder.
    static func placeholders(in template: String) -> Set<String>? {
        var names = Set<String>()
        var current: String?
        for character in template {
            switch (character, current) {
            case ("{", nil): current = ""
            case ("}", let name?):
                guard !name.isEmpty else { return nil }
                names.insert(name)
                current = nil
            case ("{", _?), ("}", nil): return nil
            case (_, let name?): current = name + String(character)
            case (_, nil): break
            }
        }
        return current == nil ? names : nil
    }

    /// The filled template, or `nil` when an argument is missing or not text/integer.
    static func render(_ template: String, arguments: [String: SyntaxValue]) -> String? {
        var output = ""
        var start = template.startIndex
        // Keep Character-based delimiters, including their grapheme semantics,
        // but append literal runs instead of rebuilding them one character at a time.
        while let open = template[start...].firstIndex(of: "{") {
            output += template[start..<open]
            let nameStart = template.index(after: open)
            guard let close = template[nameStart...].firstIndex(of: "}") else { return output }
            switch arguments[String(template[nameStart..<close])] {
            case .string(let text): output += text
            case .integer(let number): output += String(number)
            default: return nil
            }
            start = template.index(after: close)
        }
        if start == template.startIndex { return template }
        output += template[start...]
        return output
    }
}

/// Optional English/German text for GMSetzer Lint findings, fix titles, rule
/// names, explanations and option explanations.
/// Workspace report issues and host-input errors use the same language lookup.
/// Rule skip explanations retain their legacy detail as the default text.
///
/// The caller chooses the language; analysis never reads a process locale and
/// changing the language never reruns analysis. Unknown languages or keys and
/// missing or invalid arguments return the message's `defaultText`. Messages
/// of the three 1.0 rules use `NativeAnalysisMessages` unchanged.
public enum LintMessages {
    /// Primary language subtags with built-in text.
    public static let supportedLanguages = ["de", "en"]

    /// Text for `message` in the language of the BCP 47 `languageTag`
    /// (primary subtag, case-insensitive, e.g. `de`, `de-AT`, `en-GB`).
    public static func text(for message: DiagnosticMessage, languageTag: String) -> String {
        text(for: message, languageTag: languageTag, catalog: .builtIn)
    }

    static func text(for message: DiagnosticMessage, languageTag: String, catalog: LintRuleCatalog) -> String {
        guard let template = catalog.messages[message.key] ?? configurationTemplatesByKey[message.key]
                ?? directiveTemplatesByKey[message.key] ?? LintDataMessages.byKey[message.key]
                ?? workspaceTemplatesByKey[message.key] ?? skipTemplatesByKey[message.key] else {
            return NativeAnalysisMessages.text(for: message, languageTag: languageTag)
        }
        let primary = languageTag.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
            .first?.lowercased()
        switch primary {
        case "de": return LintMessageTemplate.render(template.german, arguments: message.arguments) ?? message.defaultText
        case "en": return LintMessageTemplate.render(template.english, arguments: message.arguments) ?? message.defaultText
        default: return message.defaultText
        }
    }

    /// Texts for configuration issues; `{subject}` names the offending item.
    static let configurationTemplates: [LintMessageTemplate] = [
        ("invalid-syntax", "Invalid configuration syntax: {subject}.", "Ungültige Konfigurationssyntax: {subject}."),
        ("unknown-key", "Unknown configuration key “{subject}”.", "Unbekannter Konfigurationsschlüssel „{subject}“."),
        ("unknown-rule", "Unknown rule selector “{subject}”.", "Unbekannter Regelselektor „{subject}“."),
        ("unknown-option", "Unknown rule option {subject}.", "Unbekannte Regeloption {subject}."),
        ("unknown-preset", "Unknown preset “{subject}”.", "Unbekanntes Preset „{subject}“."),
        ("invalid-value", "Invalid value for {subject}.", "Ungültiger Wert für {subject}."),
        ("duplicate-key", "Duplicate key “{subject}”.", "Doppelter Schlüssel „{subject}“."),
        ("ambiguous-selector", "“{subject}” is a foreign rule name; qualify it with its catalogue, e.g. markdownlint/{subject}.",
         "„{subject}“ ist ein fremder Regelname; bitte mit Katalog angeben, z. B. markdownlint/{subject}."),
        ("unvalidated-alias", "“{subject}” maps to a rule whose equivalence is not verified yet; it is not applied.",
         "„{subject}“ verweist auf eine Regel, deren Gleichwertigkeit noch nicht geprüft ist; die Angabe wird nicht angewendet."),
        ("cycle", "Extended configurations form a cycle through “{subject}”.",
         "Die geerbten Konfigurationen bilden einen Zyklus über „{subject}“."),
        ("missing-origin", "Extended configuration “{subject}” was not supplied.",
         "Die geerbte Konfiguration „{subject}“ wurde nicht übergeben."),
        ("layer-order", "Extended configuration “{subject}” must be applied before this layer.",
         "Die geerbte Konfiguration „{subject}“ muss vor dieser Schicht angewendet werden."),
        ("unsupported-construct", "Unsupported configuration construct: {subject}.",
         "Nicht unterstütztes Konfigurationskonstrukt: {subject}."),
        ("limit-exceeded", "Configuration limit exceeded: {subject}.", "Konfigurationsgrenze überschritten: {subject}."),
        ("unavailable-rule", "“{subject}” names a rule that GMSetzer does not implement yet; it is not applied.",
         "„{subject}“ benennt eine Regel, die GMSetzer noch nicht umsetzt; die Angabe wird nicht angewendet."),
    ].map { LintMessageTemplate("gmsetzer.lint.configuration." + $0.0, english: $0.1, german: $0.2) }

    static let configurationTemplatesByKey = Dictionary(uniqueKeysWithValues: configurationTemplates.map { ($0.key, $0) })

    static let directiveTemplates: [LintMessageTemplate] = [
        ("invalid-syntax", "Invalid inline directive syntax: {subject}.", "Ungültige Inline-Anweisung: {subject}."),
        ("unknown-command", "Unknown inline directive “{subject}”.", "Unbekannte Inline-Anweisung „{subject}“."),
        ("unknown-rule", "Unknown inline rule selector “{subject}”.", "Unbekannter Inline-Regelselektor „{subject}“."),
        ("ambiguous-selector", "Qualify the inline selector “{subject}” with its catalogue.",
         "Inline-Regelselektor „{subject}“ bitte mit seinem Katalog angeben."),
        ("unvalidated-alias", "Inline alias “{subject}” has no verified mapping and is not applied.",
         "Inline-Alias „{subject}“ hat keine geprüfte Zuordnung und wird nicht angewendet."),
        ("unsupported-construct", "Inline directive “{subject}” is not supported yet.",
         "Inline-Anweisung „{subject}“ wird noch nicht unterstützt."),
    ].map { LintMessageTemplate("gmsetzer.lint.directive." + $0.0, english: $0.1, german: $0.2) }
    static let directiveTemplatesByKey = Dictionary(uniqueKeysWithValues: directiveTemplates.map { ($0.key, $0) })
}
