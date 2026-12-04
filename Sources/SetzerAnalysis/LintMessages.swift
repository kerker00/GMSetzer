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
        var current: String?
        for character in template {
            switch (character, current) {
            case ("{", nil): current = ""
            case ("}", let name?):
                switch arguments[name] {
                case .string(let text): output += text
                case .integer(let number): output += String(number)
                default: return nil
                }
                current = nil
            case (_, let name?): current = name + String(character)
            case (_, nil): output.append(character)
            }
        }
        return output
    }
}

/// Optional English/German text for GMSetzer Lint findings, fix titles, rule
/// names, explanations and option explanations.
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
        guard let template = catalog.messages[message.key] else {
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
}
