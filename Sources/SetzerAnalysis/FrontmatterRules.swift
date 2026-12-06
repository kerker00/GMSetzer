import SetzerSyntax

extension LintRuleID {
    public static let blankLineAfterFrontmatter = Self("gmsetzer.lint.blank-line-after-frontmatter")!
    public static let documentSchema = Self("gmsetzer.lint.document-schema")!
    public static let frontmatterArrayOrder = Self("gmsetzer.lint.frontmatter-array-order")!
    public static let frontmatterArrayStyle = Self("gmsetzer.lint.frontmatter-array-style")!
    public static let frontmatterBlankLines = Self("gmsetzer.lint.frontmatter-blank-lines")!
    public static let frontmatterDuplicateArrayValue = Self("gmsetzer.lint.frontmatter-duplicate-array-value")!
    public static let frontmatterKeyOrder = Self("gmsetzer.lint.frontmatter-key-order")!
    public static let frontmatterRequiredFields = Self("gmsetzer.lint.frontmatter-required-fields")!
    public static let frontmatterTagFormat = Self("gmsetzer.lint.frontmatter-tag-format")!
    public static let frontmatterTimestamp = Self("gmsetzer.lint.frontmatter-timestamp")!
    public static let frontmatterTitle = Self("gmsetzer.lint.frontmatter-title")!
    public static let frontmatterTitleAlias = Self("gmsetzer.lint.frontmatter-title-alias")!
    public static let frontmatterValueEscaping = Self("gmsetzer.lint.frontmatter-value-escaping")!
}

extension RecommendedRule {
    private static let selectedMetadataKeys: (String, LintOptionKind, LintValue, String, String) =
        ("keys", .stringList, .array([]), "Selected literal root names or JSON Pointer paths; empty selects all. $ selects the root mapping.", "Ausgewählte wörtliche Hauptschlüssel oder JSON-Pointer-Pfade; leer wählt alle. $ wählt die Hauptzuordnung.")
    static let frontmatterDefaultMessages = [
        LintMessageTemplate("gmsetzer.lint.frontmatter-required-fields.option.defaults.field", english: "Field name or JSON Pointer path.", german: "Feldname oder JSON-Pointer-Pfad."),
        LintMessageTemplate("gmsetzer.lint.frontmatter-required-fields.option.defaults.value", english: "Explicit supplied string value.", german: "Ausdrücklich übergebener Textwert."),
    ]
    private static let defaultFields: [LintOptionDescriptor] = frontmatterDefaultMessages.enumerated().map { index, text in
        .init(name: index == 0 ? "field" : "value", kind: .string, defaultValue: .string(""),
              explanation: DiagnosticMessage(text.key, defaultText: text.english))
    }
    static let frontmatter: [any LintRule] = [
        Self(id: .blankLineAfterFrontmatter, name: ("Blank line after front matter", "Leerzeile nach Front Matter"),
             explanation: ("Selected front matter needs a blank line before following Markdown content; EOF is exempt. The original line ending is retained.", "Ausgewähltes Front Matter benötigt eine Leerzeile vor folgendem Markdown-Inhalt; das Dateiende ist ausgenommen. Das ursprüngliche Zeilenende bleibt erhalten."),
             finding: ("Missing blank line after front matter.", "Leerzeile nach Front Matter fehlt."), category: .whitespace, tags: ["frontmatter", "blank_lines"], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterBlankLines, name: ("Blank lines inside front matter", "Leerzeilen innerhalb von Front Matter"),
             explanation: ("Limit blank lines at the metadata edges. Trailing lines of a final YAML block scalar are protected; comments are not blank lines.", "Begrenzt Leerzeilen an Metadatenrändern. Abschließende Zeilen eines letzten YAML-Blocktexts sind geschützt; Kommentare sind keine Leerzeilen."),
             finding: ("Excess blank line inside front matter.", "Überzählige Leerzeile innerhalb von Front Matter."), category: .whitespace, tags: ["frontmatter", "blank_lines"],
             options: [("maximum", .integer(in: 0...Int.max), .integer(0), "Permitted blank lines at each metadata edge.", "Erlaubte Leerzeilen an jedem Metadatenrand.")], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterKeyOrder, name: ("Front-matter key order", "Schlüsselreihenfolge im Front Matter"),
             explanation: ("Mapping keys follow the explicit priority list, then UTF-8 lexical order. The priority names apply within each selected mapping; no key is moved automatically.", "Zuordnungsschlüssel folgen der ausdrücklichen Prioritätsliste, danach der lexikalischen UTF-8-Reihenfolge. Prioritäten gelten innerhalb jeder ausgewählten Zuordnung; Schlüssel werden nie automatisch verschoben."),
             finding: ("Metadata key {field} is out of order.", "Metadatenschlüssel {field} steht außerhalb der Reihenfolge."), category: .consistency, tags: ["frontmatter"],
             options: [selectedMetadataKeys, ("order", .stringList, .array([]), "Key names before all other keys, in this order.", "Schlüsselnamen vor allen anderen Schlüsseln, in dieser Reihenfolge."),
                       ("case_sensitive", .boolean, .boolean(true), "Compare exact case; false uses Unicode lowercase without locale.", "Groß-/Kleinschreibung genau vergleichen; false verwendet Unicode-Kleinschreibung ohne Locale.")], extensions: ["frontmatter"]),
        Self(id: .frontmatterArrayOrder, name: ("Front-matter array order", "Arrayreihenfolge im Front Matter"),
             explanation: ("Selected scalar arrays sort by null, boolean, numeric and string type, then value. Integers compare exactly; strings use UTF-8 order after optional Unicode lowercasing. Collections inside a selected array are unsupported; no values are moved.", "Ausgewählte skalare Arrays werden nach Null-, Wahrheits-, Zahlen- und Texttyp und danach Wert sortiert. Ganzzahlen werden genau verglichen, Texte nach UTF-8 und optionaler Unicode-Kleinschreibung. Sammlungen in ausgewählten Arrays werden nicht unterstützt; Werte werden nie verschoben."),
             finding: ("Metadata array value is out of {order} order.", "Metadaten-Arraywert verletzt die Reihenfolge {order}."), category: .consistency, tags: ["frontmatter"],
             options: [selectedMetadataKeys, ("order", .choice(["ascending", "descending"]), .string("ascending"), "Required value order.", "Verlangte Wertreihenfolge."),
                       ("case_sensitive", .boolean, .boolean(false), "Compare strings with exact case.", "Texte mit genauer Groß-/Kleinschreibung vergleichen.")], extensions: ["frontmatter"]),
        Self(id: .frontmatterArrayStyle, name: ("Front-matter array style", "Arraystil im Front Matter"),
             explanation: ("Selected arrays use flow, YAML block style or the first selected array's style. TOML supports flow style only. Proposals preserve values and avoid source containing comments; empty arrays remain flow collections.", "Ausgewählte Arrays verwenden Flow-, YAML-Blockstil oder den Stil des ersten ausgewählten Arrays. TOML unterstützt nur Flow-Stil. Vorschläge erhalten Werte und meiden Quelltext mit Kommentaren; leere Arrays bleiben Flow-Sammlungen."),
             finding: ("Expected metadata array style {style}.", "Metadaten-Arraystil {style} erwartet."), category: .consistency, tags: ["frontmatter"],
             options: [selectedMetadataKeys, ("style", .choice(["consistent", "flow", "block"]), .string("consistent"), "Required array spelling.", "Verlangte Arrayschreibweise.")], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterDuplicateArrayValue, name: ("Duplicate metadata array value", "Doppelter Metadaten-Arraywert"),
             explanation: ("Selected arrays have no duplicate typed values. Object order and numeric spelling do not distinguish values; decoded string/key bytes do. Deduplication is never automatic.", "Ausgewählte Arrays haben keine doppelten typisierten Werte. Objekt- und Zahlenschreibreihenfolgen unterscheiden Werte nicht, decodierte Text-/Schlüsselbytes dagegen schon. Es wird nie automatisch dedupliziert."),
             finding: ("Metadata array value is repeated.", "Metadaten-Arraywert ist mehrfach vorhanden."), category: .metadata, tags: ["frontmatter"], options: [selectedMetadataKeys], extensions: ["frontmatter"]),
        Self(id: .frontmatterRequiredFields, name: ("Required metadata fields", "Erforderliche Metadatenfelder"),
             explanation: ("Require named fields and optionally nonempty values. Missing-field proposals use only explicitly configured string defaults, never guessed placeholders; nested containers are not created implicitly.", "Verlangt benannte Felder und optional nichtleere Werte. Vorschläge für fehlende Felder verwenden nur ausdrücklich konfigurierte Textvorgaben statt erratener Platzhalter; verschachtelte Container werden nie implizit erzeugt."),
             finding: ("Required metadata field {field} is missing or empty.", "Erforderliches Metadatenfeld {field} fehlt oder ist leer."), category: .metadata, tags: ["frontmatter"],
             options: [("fields", .stringList, .array([.string("title")]), "Required root names or JSON Pointer paths.", "Erforderliche Hauptschlüssel oder JSON-Pointer-Pfade."),
                       ("allow_empty", .boolean, .boolean(false), "Permit null, empty text and empty collections.", "Null, leere Texte und leere Sammlungen erlauben."),
                       ("defaults", .list(of: .object(defaultFields)), .array([]), "Explicit field/string-value pairs for proposals only.", "Ausdrückliche Feld-/Textwertpaare nur für Vorschläge.")], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterTagFormat, name: ("Metadata tag format", "Format von Metadaten-Tags"),
             explanation: ("Selected tag fields are strings or string arrays and use the configured hash-prefix style. Hash-only text gets no empty-tag proposal; other value types are unsupported.", "Ausgewählte Tag-Felder sind Texte oder Textarrays und verwenden den eingestellten Hash-Präfixstil. Reiner Hash-Text erhält keinen Vorschlag für leere Tags; andere Werttypen werden nicht unterstützt."),
             finding: ("Metadata tag has the wrong hash-prefix style.", "Metadaten-Tag hat den falschen Hash-Präfixstil."), category: .consistency, tags: ["frontmatter"],
             options: [("keys", .stringList, .array([.string("tags")]), "Tag root names or JSON Pointer paths.", "Tag-Hauptschlüssel oder JSON-Pointer-Pfade."),
                       ("style", .choice(["no_hash", "hash"]), .string("no_hash"), "Required hash prefix.", "Verlangtes Hash-Präfix.")], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterValueEscaping, name: ("Metadata string quoting", "Metadaten-Textbegrenzung"),
             explanation: ("Selected strings follow plain, single/double quotes or the first selected style. Quotes remain when plain spelling would change type or syntax; block scalars stay protected. TOML strings remain quoted.", "Ausgewählte Texte folgen unquoted, einfachen/doppelten Anführungszeichen oder dem ersten ausgewählten Stil. Anführungszeichen bleiben nötig, wenn unquoted Typ oder Syntax ändern würde; Blocktexte bleiben geschützt. TOML-Texte bleiben begrenzt."),
             finding: ("Metadata string does not use {style} quoting.", "Metadaten-Text verwendet nicht die Begrenzung {style}."), category: .consistency, tags: ["frontmatter"],
             options: [selectedMetadataKeys, ("style", .choice(["consistent", "plain", "single", "double"]), .string("consistent"), "Required scalar quote style.", "Verlangter Textbegrenzungsstil.")], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterTimestamp, name: ("Metadata timestamp", "Metadaten-Zeitstempel"),
             explanation: ("The selected field equals the host's expectedTimestamp text byte for byte. No clock, timezone or format is inferred. Every proposal needs clock-edit consent and review.", "Das ausgewählte Feld entspricht bytegenau dem vom Host übergebenen expectedTimestamp. Uhr, Zeitzone oder Format werden nie abgeleitet. Jeder Vorschlag benötigt clock-edit-Zustimmung und Prüfung."),
             finding: ("Metadata timestamp field {field} differs from the supplied value.", "Metadaten-Zeitstempelfeld {field} weicht vom übergebenen Wert ab."), category: .metadata, tags: ["frontmatter"],
             options: [("key", .string, .string("updated"), "Timestamp field name or JSON Pointer path.", "Zeitstempelfeldname oder JSON-Pointer-Pfad.")], requirements: [.clock], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterTitle, name: ("Metadata title", "Metadaten-Titel"),
             explanation: ("The selected field equals the host's expectedTitle, without filename or heading inference. Pure case changes need case-change consent.", "Das ausgewählte Feld entspricht dem expectedTitle des Hosts, ohne Dateinamen- oder Überschriftenableitung. Reine Groß-/Kleinschreibungsänderungen benötigen case-change-Zustimmung."),
             finding: ("Metadata title field {field} differs from the supplied value.", "Metadaten-Titelfeld {field} weicht vom übergebenen Wert ab."), category: .metadata, tags: ["frontmatter"],
             options: [("key", .string, .string("title"), "Title field name or JSON Pointer path.", "Titelfeldname oder JSON-Pointer-Pfad.")], requirements: [.documentTitle], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .frontmatterTitleAlias, name: ("Metadata title alias", "Metadaten-Titelalias"),
             explanation: ("The alias string/list contains the host's expectedTitle. Proposals retain existing aliases and add only that supplied title; no filename fallback is guessed.", "Der Aliastext bzw. die Aliasliste enthält den expectedTitle des Hosts. Vorschläge erhalten vorhandene Aliase und ergänzen nur den übergebenen Titel; kein Dateinamenersatz wird erraten."),
             finding: ("Alias field {field} does not contain the supplied title.", "Aliasfeld {field} enthält den übergebenen Titel nicht."), category: .metadata, tags: ["frontmatter"],
             options: [("key", .string, .string("aliases"), "Alias field name or JSON Pointer path.", "Aliasfeldname oder JSON-Pointer-Pfad."),
                       ("case_sensitive", .boolean, .boolean(true), "Match exact title case.", "Titelgroß-/Kleinschreibung genau vergleichen.")], requirements: [.documentTitle], extensions: ["frontmatter"], fixes: .reviewRequired),
        Self(id: .documentSchema, name: ("Document schema", "Dokumentschema"),
             explanation: ("Validate the native metadata/headings document instance with a compiled gmsetzer.schema.v1 schema supplied by the host. Unknown schema constructs reject compilation; no external schemas are loaded.", "Prüft die native Dokumentinstanz aus Metadaten/Überschriften mit einem vom Host übergebenen kompilierten gmsetzer.schema.v1-Schema. Unbekannte Konstrukte verhindern die Kompilierung; externe Schemas werden nie geladen."),
             finding: ("Document violates its supplied native schema.", "Dokument verletzt sein übergebenes natives Schema."), category: .metadata, tags: ["frontmatter", "schema"], requirements: [.documentSchema], extensions: ["frontmatter"]),
    ]
    private static let frontmatterIDs = Set(frontmatter.map { $0.descriptor.id })
    func frontmatter(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.frontmatterIDs.contains(id) else { return }
        let declared = Set(facts.context.extensions.map(Self.asciiLowercased)).union([Self.asciiLowercased(facts.context.dialect.identifier)])
        if !declared.isDisjoint(with: Self.foreignGrammars) { throw LintUnsupportedSyntax(detail: "Foreign grammar is outside the native metadata profile.") }
        let result = facts.metadata(isCancelled: sink.isCancelled)
        if result.issues.contains(where: { $0.code == .cancelled }) { throw LintStop.cancelled }
        if let issue = result.issues.first { throw LintUnsupportedSyntax(detail: issue.message.defaultText) }
        let view = facts.metadataView(result.metadata)
        switch id {
        case .blankLineAfterFrontmatter, .frontmatterBlankLines: try metadataBlankLines(facts, view, setting, &sink)
        case .frontmatterArrayOrder, .frontmatterArrayStyle, .frontmatterDuplicateArrayValue, .frontmatterKeyOrder:
            try metadataCollections(facts, view, setting, &sink)
        case .documentSchema: try metadataSchema(facts, view, setting, &sink)
        default: try metadataFields(facts, view, setting, &sink)
        }
    }
}
