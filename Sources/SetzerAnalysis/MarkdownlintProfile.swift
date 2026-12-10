import SetzerSyntax

/// The independently implemented compatibility profile. Import vocabulary and
/// behaviour travel together; canonical GMSetzer IDs always select native rules.
enum MarkdownlintProfile {
    static let name = "markdownlint-0.42.2"

    static func behaviour(for selector: String, importedAs profile: LintImportProfile) -> LintImportProfile {
        if selector.hasPrefix("gmsetzer.") { return .native }
        if selector.hasPrefix("markdownlint/") { return .markdownlint }
        return profile == .markdownlint ? .markdownlint : .native
    }

    static func selector(for id: LintRuleID, profile: LintImportProfile, catalog: LintRuleCatalog) -> String {
        guard profile == .markdownlint,
              let reference = catalog.descriptor(for: id)?.references.first(where: { $0.catalogue == "markdownlint" }) else {
            return id.rawValue
        }
        return reference.qualifiedName
    }

    private static let explanation = (
        "Checks source using the independently implemented markdownlint 0.42.2 compatibility profile, with that profile's options and defaults.",
        "Prüft Quelltext mit dem unabhängig implementierten Kompatibilitätsprofil für markdownlint 0.42.2 und dessen Optionen und Standardwerten.")

    private static func optionText(_ id: LintRuleID, _ name: String) -> (String, String)? {
        switch (id, name) {
        case (.lineLength, "line_length"):
            ("Maximum UTF-16 code units per physical source line.", "Höchstens erlaubte UTF-16-Codeeinheiten je physischer Quellzeile.")
        case (.lineLength, "heading_line_length"), (.lineLength, "code_block_line_length"):
            ("Maximum UTF-16 code units; an omitted value follows line_length.", "Höchstens erlaubte UTF-16-Codeeinheiten; ohne ausdrücklichen Wert gilt line_length.")
        case (.requiredHeadings, "headings"):
            ("Null disables the check; otherwise # literal headings, % regular expressions, *, +, ?, and paired ^ loop markers describe the required sequence.", "Null schaltet die Prüfung aus; sonst beschreiben wörtliche #-Überschriften, reguläre %-Ausdrücke, *, +, ? und gepaarte ^-Schleifenmarker die erforderliche Folge.")
        case (.properNames, "html_elements"):
            ("Check HTML tags, attributes and comments; HTML body text is checked independently.", "HTML-Tags, Attribute und Kommentare prüfen; HTML-Textinhalt wird unabhängig davon geprüft.")
        default: nil
        }
    }

    static func messages(_ descriptor: LintRuleDescriptor) -> [LintMessageTemplate] {
        guard descriptor.references.contains(where: { $0.catalogue == "markdownlint" }) else { return [] }
        return [LintMessageTemplate(descriptor.id.rawValue + ".markdownlint.explanation", english: explanation.0, german: explanation.1)]
            + descriptor.options.compactMap { option in
                optionText(descriptor.id, option.name).map {
                    LintMessageTemplate(descriptor.id.rawValue + ".markdownlint.option." + option.name, english: $0.0, german: $0.1)
                }
            }
    }

    static func descriptor(_ native: LintRuleDescriptor) -> LintRuleDescriptor? {
        guard native.references.contains(where: { $0.catalogue == "markdownlint" }) else { return nil }
        let options = native.options.compactMap { option -> LintOptionDescriptor? in
            if native.id == .fencedCodeLanguage && option.name == "default_language" { return nil }
            if native.id == .properNames && option.name == "lexicon" { return nil }
            var kind = option.kind, value = option.defaultValue
            let description = optionText(native.id, option.name)
            let explanation = description.map { DiagnosticMessage(native.id.rawValue + ".markdownlint.option." + option.name, defaultText: $0.0) } ?? option.explanation
            if native.id == .lineLength && ["heading_line_length", "code_block_line_length"].contains(option.name) {
                kind = .integer(in: 1...Int.max)
                value = .integer(80)
            }
            if native.id == .requiredHeadings && option.name == "headings" {
                kind = .oneOf([.null, .list(of: .matchingString(#"(?:[*+?]|\^+|[#%]{1,6}\s+\S.*)"#))])
                value = .null
            }
            if native.id == .properNames && ["code_blocks", "html_elements"].contains(option.name) { value = .boolean(true) }
            return LintOptionDescriptor(name: option.name, kind: kind, defaultValue: value, explanation: explanation)
        }
        return LintRuleDescriptor(id: native.id, displayName: native.displayName,
            explanation: DiagnosticMessage(native.id.rawValue + ".markdownlint.explanation", defaultText: explanation.0),
            category: native.category, tags: native.tags, scope: native.scope, defaultSeverity: .error,
            options: options, requirements: native.requirements, requiredExtensions: native.requiredExtensions,
            fixes: native.fixes, references: native.references)
    }
}

extension LintRuleCatalog {
    /// A rule's metadata for the selected behaviour. Native metadata and defaults
    /// stay unchanged. Unsupported rule/profile combinations return `nil`.
    public func descriptor(for id: LintRuleID, profile: LintImportProfile) -> LintRuleDescriptor? {
        guard let native = descriptor(for: id) else { return nil }
        if profile == .native { return native }
        if profile == .markdownlint { return MarkdownlintProfile.descriptor(native) }
        return nil
    }
}
