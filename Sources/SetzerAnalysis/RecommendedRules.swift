import SetzerSyntax

extension LintRuleID {
    public static let headingIncrement = Self("gmsetzer.lint.heading-increment")!
    public static let trailingSpaces = Self("gmsetzer.lint.trailing-spaces")!
    public static let duplicateHeading = Self("gmsetzer.lint.duplicate-heading")!
    public static let emptyLink = Self("gmsetzer.lint.empty-link")!
    public static let imageAltText = Self("gmsetzer.lint.image-alt-text")!
    public static let linkFragments = Self("gmsetzer.lint.link-fragments")!
    public static let undefinedReference = Self("gmsetzer.lint.undefined-reference")!
    public static let unusedDefinition = Self("gmsetzer.lint.unused-definition")!
    public static let tableColumnCount = Self("gmsetzer.lint.table-column-count")!
    public static let descriptiveLinkText = Self("gmsetzer.lint.descriptive-link-text")!
    public static let footnoteUndefined = Self("gmsetzer.lint.footnote-undefined")!
    public static let frontmatterDuplicateKey = Self("gmsetzer.lint.frontmatter-duplicate-key")!
}

/// Independently implemented native rules. A foreign reference is verified only
/// where `markdownlintEquivalence` records an executed alias acceptance.
struct RecommendedRule: LintRule {
    let id: LintRuleID
    let name: (String, String)
    let explanation: (String, String)
    let finding: (String, String)
    let category: LintCategory
    let tags: [String]
    var foreign: (String, String)? = nil
    var options: [(String, LintOptionKind, LintValue, String, String)] = []
    var requirements: Set<LintContextRequirement> = []
    var extensions: [String] = []
    var fixes: LintFixCapability = .none

    static let all: [any LintRule] = [
        Self(id: .headingIncrement, name: ("Heading increment", "Überschriftenfolge"),
             explanation: ("Heading levels increase by at most one; the first heading is unrestricted without a metadata title.",
                           "Überschriften werden höchstens eine Ebene tiefer; ohne Metadatentitel ist die erste Ebene frei."),
             finding: ("Heading level {level} skips level {maximum}.", "Überschriftsebene {level} überspringt Ebene {maximum}."),
             category: .structure, tags: ["headings"], foreign: ("MD001", "heading-increment"),
             options: [("front_matter_title", .regularExpression, .string(#"^\s*title\s*[:=]"#),
                        "Swift regex matching metadata title lines, ignoring case; empty disables title inference.",
                        "Swift-Regulärausdruck für Metadatentitel, ohne Groß-/Kleinschreibung; leer schaltet die Ableitung aus.")], fixes: .reviewRequired),
        Self(id: .trailingSpaces, name: ("Trailing spaces", "Leerraum am Zeilenende"),
             explanation: ("Report trailing whitespace outside permitted hard breaks and selected exclusions.",
                           "Meldet Leerraum am Zeilenende außerhalb erlaubter Umbrüche und Ausnahmen."),
             finding: ("Unexpected trailing whitespace.", "Unerwarteter Leerraum am Zeilenende."),
             category: .whitespace, tags: ["whitespace"], foreign: ("MD009", "no-trailing-spaces"),
             options: [("br_spaces", .integer(in: 0...Int.max), .integer(2), "Permitted spaces for a hard break.", "Erlaubte Leerzeichen für einen harten Umbruch."),
                       ("code_blocks", .boolean, .boolean(false), "Check code blocks too.", "Auch Codeblöcke prüfen."),
                       ("list_item_empty_lines", .boolean, .boolean(false), "Allow indentation on empty list-item lines.", "Einrückung leerer Listenzeilen erlauben."),
                       ("strict", .boolean, .boolean(false), "Allow break spaces only when they form a hard break.", "Umbruchleerzeichen nur bei tatsächlichem hartem Umbruch erlauben.")], fixes: .mixed),
        Self(id: .duplicateHeading, name: ("Duplicate heading", "Doppelte Überschrift"),
             explanation: ("Heading content must be unique in the document or sibling scope.", "Überschrifteninhalt muss im Dokument oder unter demselben übergeordneten Titel eindeutig sein."),
             finding: ("Heading “{text}” is repeated.", "Überschrift „{text}“ ist mehrfach vorhanden."),
             category: .structure, tags: ["headings"], foreign: ("MD024", "no-duplicate-heading"),
             options: [("siblings_only", .boolean, .boolean(false), "Compare only headings with the same parent.", "Nur Überschriften mit demselben übergeordneten Titel vergleichen.")]),
        Self(id: .emptyLink, name: ("Empty link", "Leeres Linkziel"),
             explanation: ("Links need a destination other than an empty fragment.", "Links benötigen ein Ziel jenseits eines leeren Fragments."),
             finding: ("This link has an empty destination.", "Dieser Link hat kein Ziel."),
             category: .links, tags: ["links"], foreign: ("MD042", "no-empty-links")),
        Self(id: .imageAltText, name: ("Image alternative text", "Alternativtext für Bilder"),
             explanation: ("Markdown and visible HTML images need alternative text.", "Markdown-Bilder und sichtbare HTML-Bilder benötigen Alternativtext."),
             finding: ("This image has no alternative text.", "Dieses Bild hat keinen Alternativtext."),
             category: .accessibility, tags: ["accessibility", "images"], foreign: ("MD045", "no-alt-text")),
        Self(id: .linkFragments, name: ("Link fragments", "Link-Fragmente"),
             explanation: ("Same-document fragments must name a heading, explicit anchor or allowed special fragment.", "Fragmente im selben Dokument müssen eine Überschrift, einen ausdrücklichen Anker oder ein erlaubtes Sonderziel benennen."),
             finding: ("Fragment “{fragment}” has no matching anchor.", "Fragment „{fragment}“ hat keinen passenden Anker."),
             category: .links, tags: ["links"], foreign: ("MD051", "link-fragments"),
             options: [("ignore_case", .boolean, .boolean(false), "Compare fragment case insensitively.", "Groß-/Kleinschreibung des Fragments ignorieren."),
                       ("ignored_pattern", .regularExpression, .string(""), "Swift regex for ignored fragments; empty ignores none.", "Swift-Regulärausdruck für ignorierte Fragmente; leer ignoriert keines.")], fixes: .reviewRequired),
        Self(id: .undefinedReference, name: ("Undefined reference", "Undefinierte Referenz"),
             explanation: ("Reference links and images need matching definitions.", "Referenzlinks und -bilder benötigen passende Definitionen."),
             finding: ("Reference “{label}” has no definition.", "Referenz „{label}“ hat keine Definition."),
             category: .links, tags: ["links", "images"], foreign: ("MD052", "reference-links-images"),
             options: [("ignored_labels", .stringList, .array([.string("x")]), "Reference labels to ignore.", "Zu ignorierende Referenzbezeichnungen."),
                       ("shortcut_syntax", .boolean, .boolean(false), "Also check ambiguous shortcut references.", "Auch mehrdeutige Kurzreferenzen prüfen.")]),
        Self(id: .unusedDefinition, name: ("Unused definition", "Unbenutzte Definition"),
             explanation: ("Reference definitions must be used; later duplicate definitions are unnecessary.", "Referenzdefinitionen müssen benutzt werden; spätere gleiche Definitionen sind überflüssig."),
             finding: ("Reference definition “{label}” is not needed.", "Referenzdefinition „{label}“ wird nicht benötigt."),
             category: .links, tags: ["links", "images"], foreign: ("MD053", "link-image-reference-definitions"),
             options: [("ignored_definitions", .stringList, .array([.string("//")]), "Definition labels to ignore.", "Zu ignorierende Definitionsbezeichnungen.")], fixes: .mixed),
        Self(id: .tableColumnCount, name: ("Table column count", "Tabellenspaltenzahl"),
             explanation: ("Every parsed table row needs the same number of source cells as the header.", "Jede erkannte Tabellenzeile benötigt gleich viele Quellzellen wie die Kopfzeile."),
             finding: ("Expected {expected} table cells; found {actual}.", "{expected} Tabellenzellen erwartet; {actual} gefunden."),
             category: .tables, tags: ["table"], foreign: ("MD056", "table-column-count")),
        Self(id: .descriptiveLinkText, name: ("Descriptive link text", "Aussagekräftiger Linktext"),
             explanation: ("Markdown link text must not be a configured generic phrase.", "Markdown-Linktext darf keine konfigurierte allgemeine Floskel sein."),
             finding: ("Link text “{text}” is not descriptive.", "Linktext „{text}“ ist nicht aussagekräftig."),
             category: .accessibility, tags: ["accessibility", "links"], foreign: ("MD059", "descriptive-link-text"),
             options: [("prohibited_texts", .stringList, .array(["click here", "here", "link", "more"].map(LintValue.string)),
                        "Non-descriptive phrases, compared case insensitively.", "Nicht aussagekräftige Floskeln; Vergleich ohne Groß-/Kleinschreibung.")]),
        Self(id: .footnoteUndefined, name: ("Undefined footnote", "Undefinierte Fußnote"),
             explanation: ("Footnote calls need matching footnote definitions.", "Fußnotenverweise benötigen passende Fußnotendefinitionen."),
             finding: ("Footnote “{label}” has no definition.", "Fußnote „{label}“ hat keine Definition."),
             category: .links, tags: ["footnotes"], extensions: ["footnotes"]),
        Self(id: .frontmatterDuplicateKey, name: ("Duplicate metadata key", "Doppelter Metadatenschlüssel"),
             explanation: ("Keys must be unique within a supported YAML/TOML front-matter mapping.", "Schlüssel müssen innerhalb einer unterstützten YAML-/TOML-Metadatenzuordnung eindeutig sein."),
             finding: ("Metadata key “{key}” is repeated.", "Metadatenschlüssel „{key}“ ist mehrfach vorhanden."),
             category: .metadata, tags: ["frontmatter"], extensions: ["frontmatter"], fixes: .reviewRequired),
    ]

    var descriptor: LintRuleDescriptor {
        LintRuleDescriptor(id: id, displayName: message("name", name.0), explanation: message("explanation", explanation.0),
            category: category, tags: tags, options: options.map {
                LintOptionDescriptor(name: $0.0, kind: $0.1, defaultValue: $0.2,
                                    explanation: message("option." + $0.0, $0.3))
            }, requirements: requirements, requiredExtensions: Set(extensions), fixes: fixes,
            references: foreign.map { [LintForeignRuleReference(catalogue: "markdownlint", identifier: $0.0,
                names: Self.markdownlintNames($0.0, $0.1), revision: "92992da11c2da77f8c4261378563098f3dc77f80",
                equivalence: Self.markdownlintEquivalence(identifier: $0.0, hasOptions: !options.isEmpty))] } ?? [])
    }

    /// Every published name, so that `single-h1` selects MD025 like `single-title`.
    static func markdownlintNames(_ identifier: String, _ name: String) -> [String] {
        MarkdownlintNames.rules.first { $0.identifier == identifier }?.names ?? [name]
    }

    /// Parity with the pinned markdownlint release, established by the alias
    /// acceptance comparison of defaults, every option and normalised
    /// findings with their ranges. Fix parity is not compared yet.
    static func markdownlintEquivalence(identifier: String, hasOptions: Bool) -> LintEquivalence {
        let options: LintParity = hasOptions ? .verified : .notApplicable
        switch identifier {
        case "MD040":
            // The native default-language proposal is an additional option.
            // Default finding parity is recorded separately from option parity.
            return LintEquivalence(optionParity: .differs, findingParity: .verified, fixParity: .unverified)
        case "MD033":
            return LintEquivalence(optionParity: .verified, findingParity: .differs, fixParity: .unverified)
        case "MD011":
            // A resolved shortcut reference is a real link, so text in
            // parentheses before it is not reversed syntax; see WP17's receipt.
            return LintEquivalence(optionParity: .notApplicable, findingParity: .differs, fixParity: .unverified)
        case "MD027", "MD028", "MD037", "MD049", "MD050":
            // Native quote/text protection, nested quote separators and
            // Unicode intraword emphasis deliberately differ; see WP15's receipt.
            return LintEquivalence(optionParity: hasOptions ? .verified : .notApplicable,
                                   findingParity: .differs, fixParity: .unverified)
        case "MD005":
            return LintEquivalence(optionParity: .notApplicable, findingParity: .differs, fixParity: .unverified)
        case "MD007", "MD030":
            // Native list geometry uses four-column tab stops, while the
            // reference counts each tab as one character.
            return LintEquivalence(optionParity: options, findingParity: .differs, fixParity: .unverified)
        case "MD018", "MD020":
            // The native checks protect multiline code spans; MD020 also
            // respects even escape runs and complete Unicode scalar ranges.
            return LintEquivalence(optionParity: .notApplicable, findingParity: .differs, fixParity: .unverified)
        // MD052 is accepted with one documented deviation (owner decision,
        // 4 December 2026): labels match by Unicode case folding as CommonMark
        // requires, so `[x][STRASSE]` finds `[Straße]`; the reference lowercases only.
        case "MD001", "MD003", "MD004", "MD009", "MD010", "MD012", "MD014", "MD019", "MD021", "MD022", "MD023", "MD024", "MD025", "MD026", "MD029", "MD031", "MD032",
             "MD034", "MD035", "MD036", "MD038", "MD039", "MD041", "MD042", "MD045", "MD046", "MD047", "MD048", "MD051", "MD052", "MD053", "MD054", "MD055", "MD056", "MD058", "MD059", "MD060":
            return LintEquivalence(optionParity: options, findingParity: .verified, fixParity: .unverified)
        default:
            return .unverified
        }
    }

    var messages: [LintMessageTemplate] {
        [("name", name), ("explanation", explanation), ("finding", finding),
         ("fix", ("Apply the proposed source correction.", "Vorgeschlagene Quelltextkorrektur anwenden.")),
         ("review", ("This edit can change meaning or structure and needs review.", "Diese Änderung kann Bedeutung oder Struktur ändern und muss geprüft werden."))]
            .map { LintMessageTemplate(id.rawValue + "." + $0.0, english: $0.1.0, german: $0.1.1) }
        + options.map { LintMessageTemplate(id.rawValue + ".option." + $0.0, english: $0.3, german: $0.4) }
        + (id == .blankLinesAroundHeadings ? Self.headingBlankLineMessages : [])
        + (id == .documentSchema ? LintDataMessages.templates : [])
        + (id == .frontmatterRequiredFields ? Self.frontmatterDefaultMessages : [])
        + (id == .forbiddenTerms ? Self.metricReplacementMessages : [])
    }

    func message(_ suffix: String, _ text: String, _ arguments: [String: SyntaxValue] = [:]) -> DiagnosticMessage {
        DiagnosticMessage(id.rawValue + "." + suffix, arguments: arguments, defaultText: text)
    }

    func emit(_ range: SourceRange, setting: LintEffectiveRule, sink: inout LintSink,
              arguments: [String: SyntaxValue] = [:], related: [RelatedDiagnosticLocation] = [],
              fix: (SourceRange, [UInt8], LintFixSafety)? = nil, consent: Set<LintFixConsent> = [],
              findingMessage: DiagnosticMessage? = nil, additionalEdits: [SuggestedEdit] = []) throws {
        let text = LintMessageTemplate.render(finding.0, arguments: arguments)!
        var fixes: [LintFixDescriptor] = []
        if let (edited, replacement, safety) = fix {
            let proposal = try SuggestedFix(message: message("fix", "Apply the proposed source correction."),
                edits: [SuggestedEdit(range: edited, expected: Array(sink.source[edited.lowerBound..<edited.upperBound]), replacement: replacement)] + additionalEdits)
            fixes = [LintFixDescriptor(fix: proposal, safety: safety,
                reason: safety == .reviewRequired ? message("review", "This edit can change meaning or structure and needs review.") : nil,
                consent: consent)]
        }
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: id.rawValue,
            category: category.diagnosticCategory, severity: setting.severity,
            message: findingMessage ?? message("finding", text, arguments), location: .source(range), related: related,
            fixes: fixes.map(\.fix))
        try sink.emit(LintFinding(rule: id, diagnostic: diagnostic, fixes: fixes))
    }

    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        let facts = walk.recommended
        switch id {
        case .headingIncrement: try headings(facts, setting, &sink, duplicates: false)
        case .duplicateHeading: try headings(facts, setting, &sink, duplicates: true)
        case .trailingSpaces: try trailing(facts, setting, &sink)
        case .emptyLink, .imageAltText, .descriptiveLinkText, .linkFragments: try links(facts, setting, &sink)
        case .undefinedReference, .unusedDefinition, .footnoteUndefined: try references(facts, setting, &sink)
        case .tableColumnCount: try tables(facts, setting, &sink)
        case .frontmatterDuplicateKey: try metadata(facts, setting, &sink)
        default:
            try whitespace(facts, setting, &sink)
            try hygiene(facts, setting, &sink)
            try length(facts, setting, &sink)
            try headingSpacing(facts, setting, &sink)
            try headingStructure(facts, setting, &sink)
            try lists(facts, setting, &sink)
            try inlineStyle(facts, setting, &sink)
            try codeHTML(facts, setting, &sink)
            try linkDetails(facts, setting, &sink)
            try tablesFootnotes(facts, setting, &sink)
            try frontmatter(facts, setting, &sink)
            try metricRules(facts, setting, &sink)
        }
    }
}
