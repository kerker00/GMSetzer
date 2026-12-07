import SetzerSyntax

extension LintRuleID {
    public static let fileNameHeading = Self("gmsetzer.lint.file-name-heading")!
    public static let firstHeadingLevel = Self("gmsetzer.lint.first-heading-level")!
    public static let headingAfterThematicBreak = Self("gmsetzer.lint.heading-after-thematic-break")!
    public static let headingCapitalization = Self("gmsetzer.lint.heading-capitalization")!
    public static let headingFormatting = Self("gmsetzer.lint.heading-formatting")!
    public static let headingLikeParagraph = Self("gmsetzer.lint.heading-like-paragraph")!
    public static let tocSync = Self("gmsetzer.lint.toc-sync")!
    public static let catalogSync = Self("gmsetzer.lint.catalog-sync")!
    public static let includeSync = Self("gmsetzer.lint.include-sync")!
    public static let buildSectionSync = Self("gmsetzer.lint.build-section-sync")!
}

/// The remaining native profiles. These are independently specified checks;
/// no foreign alias or automatic source transformation is implied.
struct CompletionRule: LintRule {
    let id: LintRuleID
    let title: (String, String)
    let explanation: (String, String)
    var scope: LintRuleScope = .document
    var requirements: Set<LintContextRequirement> = []
    var options: [(String, LintOptionKind, LintValue, String, String)] = []
    var category: LintCategory { Self.generatedIDs.contains(id) ? .project : .structure }
    static let generatedIDs: Set<LintRuleID> = [.tocSync, .catalogSync, .includeSync, .buildSectionSync]
    var descriptor: LintRuleDescriptor {
        .init(id: id, displayName: message("name", title.0), explanation: message("explanation", explanation.0),
              category: category, tags: [Self.generatedIDs.contains(id) ? "generated" : "headings"], scope: scope,
              options: options.map { .init(name: $0.0, kind: $0.1, defaultValue: $0.2, explanation: message("option." + $0.0, $0.3)) },
              requirements: requirements)
    }
    var messages: [LintMessageTemplate] {
        [("name", title), ("explanation", explanation), ("finding", (title.0 + ": {detail}.", title.1 + ": {detail}."))]
            .map { .init(id.rawValue + "." + $0.0, english: $0.1.0, german: $0.1.1) }
        + options.map { .init(id.rawValue + ".option." + $0.0, english: $0.3, german: $0.4) }
    }
    func message(_ suffix: String, _ text: String, _ arguments: [String: SyntaxValue] = [:]) -> DiagnosticMessage {
        .init(id.rawValue + "." + suffix, arguments: arguments, defaultText: text)
    }
    func emit(_ location: DiagnosticLocation, _ detail: String, setting: LintEffectiveRule,
              related: [LintLocation] = [], sink: inout LintSink) throws {
        let finding = LintFinding(rule: id, diagnostic: try .init(provider: LintAnalyzer.provider, code: id.rawValue,
            category: category.diagnosticCategory, severity: setting.severity,
            message: message("finding", title.0 + ": " + detail + ".", ["detail": .string(detail)]), location: location), discriminator: detail)
        let emission = sink.findings.count
        try sink.emit(finding)
        if !related.isEmpty && sink.findings.count > emission { sink.workspaceRelated[emission] = related }
    }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        if Self.generatedIDs.contains(id) { try generated(walk, setting, &sink) }
        else { try headings(walk.recommended, setting, &sink) }
    }
    static let all: [any LintRule] = [
        Self(id: .fileNameHeading, title: ("Filename title heading", "Titelüberschrift zum Dateinamen"),
             explanation: ("The first top-level heading has the configured level and matches the supplied filename stem, with optional dash/underscore-to-space conversion. No title is inserted.", "Die erste Überschrift auf oberster Ebene hat die konfigurierte Ebene und entspricht dem übergebenen Dateinamensstamm, optional mit Leerzeichen statt Bindestrich/Unterstrich. Es wird kein Titel eingefügt."), requirements: [.documentKey],
             options: [("level", .integer(in: 1...6), .integer(1), "Expected title level.", "Erwartete Titelebene."),
                       ("separators", .boolean, .boolean(true), "Convert ASCII dashes and underscores to spaces; collapse ASCII whitespace.", "ASCII-Bindestriche und Unterstriche in Leerzeichen umwandeln; ASCII-Leerraum zusammenfassen."),
                       ("match_case", .boolean, .boolean(false), "Compare exact case; false uses locale-free scalar lowercase.", "Groß-/Kleinschreibung genau vergleichen; false nutzt skalare Kleinschreibung ohne Locale.")]),
        Self(id: .firstHeadingLevel, title: ("First heading level", "Ebene der ersten Überschrift"),
             explanation: ("The first top-level parsed heading uses the configured level. Preamble is allowed; absence is reported only when required.", "Die erste erkannte Überschrift auf oberster Ebene verwendet die konfigurierte Ebene. Vorspann ist erlaubt; das Fehlen wird nur bei ausdrücklicher Pflicht gemeldet."),
             options: [("level", .integer(in: 1...6), .integer(1), "Expected first heading level.", "Erwartete Ebene der ersten Überschrift."),
                       ("required", .boolean, .boolean(false), "Require at least one top-level heading.", "Mindestens eine Überschrift auf oberster Ebene verlangen.")]),
        Self(id: .headingAfterThematicBreak, title: ("Thematic break before heading", "Trennlinie vor Überschrift"),
             explanation: ("A heading must not immediately follow a thematic-break sibling. Blank lines are trivia; comments and other parsed siblings interrupt adjacency.", "Eine Überschrift darf nicht unmittelbar auf ein Trennlinien-Geschwister folgen. Leerzeilen zählen nicht; Kommentare und andere erkannte Geschwister unterbrechen die Nachbarschaft.")),
        Self(id: .headingCapitalization, title: ("Heading capitalization", "Groß-/Kleinschreibung der Überschrift"),
             explanation: ("Check decoded heading text using an explicit locale-free style. Sentence capitalizes the first cased scalar; title capitalizes the first cased scalar of each Unicode word; other letters stay unchanged. Exact configured words are exempt.", "Prüft decodierten Überschriftentext mit ausdrücklichem Stil ohne Locale. sentence schreibt den ersten groß-/kleinschreibbaren Skalar groß; title den ersten solchen Skalar jedes Unicode-Worts; andere Buchstaben bleiben unverändert. Ausdrücklich konfigurierte Wörter sind ausgenommen."),
             options: [("style", .choice(["sentence", "title", "lowercase", "uppercase"]), .string("sentence"), "Declared capitalization style; no language detection.", "Deklarierter Schreibstil; keine Spracherkennung."),
                       ("exceptions", .stringList, .array([]), "Exact words exempt from capitalization checks.", "Genaue Wörter, die von der Schreibungsprüfung ausgenommen sind.")]),
        Self(id: .headingFormatting, title: ("Inline heading formatting", "Inline-Formatierung in Überschriften"),
             explanation: ("Headings contain no selected inline emphasis, strong, strike, code, link, image or raw HTML nodes. Findings identify each outermost forbidden node; opaque extensions are not inspected.", "Überschriften enthalten keine ausgewählten Hervorhebungs-, Fett-, Durchstreichungs-, Code-, Link-, Bild- oder HTML-Knoten. Befunde markieren den jeweils äußersten verbotenen Knoten; opake Erweiterungen werden nicht untersucht."),
             options: [("allowed", .stringList, .array([]), "Allowed kinds: emphasis, strong, strikethrough, code, link, image, html.", "Erlaubte Arten: emphasis, strong, strikethrough, code, link, image, html.")]),
        Self(id: .headingLikeParagraph, title: ("Heading-like paragraph", "Überschriftenähnlicher Absatz"),
             explanation: ("A paragraph starts with at least seven literal ASCII # markers followed by whitespace or end of line, outside protected inline content. Escaped/entity markers and continuation lines are excluded.", "Ein Absatz beginnt mit mindestens sieben wörtlichen ASCII-#-Markern gefolgt von Leerraum oder Zeilenende, außerhalb geschützter Inline-Inhalte. Escapte/Entitäts-Marker und Fortsetzungszeilen sind ausgenommen.")),
        Self(id: .tocSync, title: ("Generated table of contents", "Generiertes Inhaltsverzeichnis"),
             explanation: ("Declared TOC regions match a deterministic Markdown list of selected headings outside generated regions. Native standalone TOC markers are recognized when no host regions are supplied.", "Deklarierte TOC-Bereiche entsprechen einer deterministischen Markdown-Liste ausgewählter Überschriften außerhalb generierter Bereiche. Ohne Host-Bereiche werden native eigenständige TOC-Marker erkannt."),
             options: [("minimum_level", .integer(in: 1...6), .integer(2), "Minimum included heading level.", "Kleinste enthaltene Überschriftsebene."),
                       ("maximum_level", .integer(in: 1...6), .integer(6), "Maximum included heading level.", "Größte enthaltene Überschriftsebene."),
                       ("required", .boolean, .boolean(false), "Require a TOC region.", "Einen TOC-Bereich verlangen.")]),
        Self(id: .catalogSync, title: ("Generated document catalog", "Generierter Dokumentkatalog"),
             explanation: ("Declared catalog regions match an ordered Markdown link list built from current supplied document titles and keys.", "Deklarierte Katalogbereiche entsprechen einer geordneten Markdown-Linkliste aus aktuellen übergebenen Dokumenttiteln und Schlüsseln."), scope: .workspace, requirements: [.workspace, .generatedContent]),
        Self(id: .includeSync, title: ("Included source content", "Eingefügter Quellinhalt"),
             explanation: ("Declared include regions equal an exact source slice of one supplied document. No file is loaded or transcluded by the library.", "Deklarierte Include-Bereiche entsprechen einem genauen Quelltextausschnitt eines übergebenen Dokuments. Die Bibliothek lädt oder integriert keine Datei."), scope: .workspace, requirements: [.workspace, .generatedContent]),
        Self(id: .buildSectionSync, title: ("Supplied build section", "Übergebener Build-Abschnitt"),
             explanation: ("Declared build regions equal supplied output bytes, with exact snapshot identities for every declared input. No command, clock or implicit freshness assumption is used.", "Deklarierte Build-Bereiche entsprechen übergebenen Ausgabebytes mit genauen Snapshot-Identitäten für jede deklarierte Eingabe. Keine Befehle, Uhr oder impliziten Aktualitätsannahmen."), scope: .workspace, requirements: [.workspace, .generatedContent]),
    ]
}
