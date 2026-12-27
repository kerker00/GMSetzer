import SetzerSyntax

extension LintRuleID {
    public static let allowedDirectories = Self("gmsetzer.lint.allowed-directories")!
    public static let fileExtension = Self("gmsetzer.lint.file-extension")!
    public static let fileNameArticles = Self("gmsetzer.lint.file-name-articles")!
    public static let fileNameCharacters = Self("gmsetzer.lint.file-name-characters")!
    public static let fileNameConsecutiveDashes = Self("gmsetzer.lint.file-name-consecutive-dashes")!
    public static let fileNameMixedCase = Self("gmsetzer.lint.file-name-mixed-case")!
    public static let fileNameOuterDashes = Self("gmsetzer.lint.file-name-outer-dashes")!
    public static let crossFileLinks = Self("gmsetzer.lint.cross-file-links")!
    public static let crossFileDuplicateContent = Self("gmsetzer.lint.cross-file-duplicate-content")!
    public static let crossFileUniqueFrontmatter = Self("gmsetzer.lint.cross-file-unique-frontmatter")!
    public static let externalLinkStatus = Self("gmsetzer.lint.external-link-status")!
    public static let siteNavigationTargets = Self("gmsetzer.lint.site-navigation-targets")!
}

/// Native project rules. Filenames are document context, never editable prose.
/// Foreign references stay classified by the ledger; no executable aliases.
struct ProjectRule: LintRule {
    let id: LintRuleID
    let title: (String, String)
    let explanation: (String, String)
    var scope: LintRuleScope = .document
    var options: [(String, LintOptionKind, LintValue, String, String)] = []
    var extensions: Set<String> = []
    var descriptor: LintRuleDescriptor {
        LintRuleDescriptor(id: id, displayName: message("name", title.0),
            explanation: message("explanation", explanation.0), category: .project,
            tags: [scope == .workspace ? "workspace" : "filenames"], scope: scope,
            options: options.map { .init(name: $0.0, kind: $0.1, defaultValue: $0.2, explanation: message("option." + $0.0, $0.3)) },
            requirements: scope == .workspace ? [.documentKey, .workspace] : [.documentKey],
            requiredExtensions: extensions)
    }
    var messages: [LintMessageTemplate] {
        [("name", title), ("explanation", explanation),
         ("finding", (title.0 + ": {detail}.", title.1 + ": {detail}."))].map { .init(id.rawValue + "." + $0.0, english: $0.1.0, german: $0.1.1) }
        + options.map { .init(id.rawValue + ".option." + $0.0, english: $0.3, german: $0.4) }
    }
    func message(_ suffix: String, _ text: String, _ arguments: [String: SyntaxValue] = [:]) -> DiagnosticMessage {
        .init(id.rawValue + "." + suffix, arguments: arguments, defaultText: text)
    }
    func emit(_ location: DiagnosticLocation, _ detail: String, setting: LintEffectiveRule,
              related: [LintLocation] = [], sink: inout LintSink) throws {
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: id.rawValue,
            category: .style, severity: setting.severity,
            message: message("finding", title.0 + ": " + detail + ".", ["detail": .string(detail)]), location: location)
        let finding = LintFinding(rule: id, diagnostic: diagnostic, discriminator: detail)
        let emission = sink.findings.count
        try sink.emit(finding)
        if !related.isEmpty && sink.findings.count > emission { sink.workspaceRelated[emission] = related }
    }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        if scope == .workspace {
            guard let workspace = walk.workspace, let key = walk.context.key else { return }
            try workspace.check(self, key: key, setting: setting, sink: &sink)
        } else { try filename(walk.context.key!, setting: setting, sink: &sink) }
    }
    static let all: [any LintRule] = [
        Self(id: .allowedDirectories, title: ("Allowed document directories", "Erlaubte Dokumentverzeichnisse"),
             explanation: ("The document parent is one of the configured relative directories. Empty disables this rule; . selects the root.", "Das übergeordnete Verzeichnis gehört zur konfigurierten Liste. Leer deaktiviert diese Regel; . bezeichnet die Wurzel."),
             options: [("directories", .stringList, .array([]), "Allowed relative parent directories; . is the root.", "Erlaubte relative Elternverzeichnisse; . ist die Wurzel."),
                       ("recursive", .boolean, .boolean(true), "Also allow descendants of each directory.", "Auch Unterverzeichnisse jedes Verzeichnisses erlauben.")]),
        Self(id: .fileExtension, title: ("Markdown filename extension", "Markdown-Dateiendung"),
             explanation: ("The last filename suffix matches an explicit allowed spelling, without a leading dot.", "Der letzte Dateinamenssuffix entspricht einer ausdrücklichen erlaubten Schreibweise ohne führenden Punkt."),
             options: [("extensions", .stringList, .array([.string("md")]), "Allowed case-sensitive suffixes, without a dot.", "Erlaubte Suffixe mit genauer Groß-/Kleinschreibung ohne Punkt.")]),
        Self(id: .fileNameArticles, title: ("Filename articles", "Artikel am Dateinamensanfang"),
             explanation: ("The stem does not begin with a configured article followed by space, dash or underscore. No language is detected.", "Der Stamm beginnt nicht mit einem konfigurierten Artikel gefolgt von Leerzeichen, Bindestrich oder Unterstrich. Keine Spracherkennung."),
             options: [("articles", .stringList, .array(["a", "an", "the"].map(LintValue.string)), "Articles compared using locale-free lowercase scalars.", "Artikel mit skalarer Kleinschreibung ohne Locale vergleichen.")]),
        Self(id: .fileNameCharacters, title: ("Filename characters", "Zeichen im Dateinamen"),
             explanation: ("The nonempty stem contains ASCII letters, digits, dot, underscore or dash; optional Unicode letters, numbers and marks are accepted.", "Der nichtleere Stamm enthält ASCII-Buchstaben, Ziffern, Punkt, Unterstrich oder Bindestrich; optional sind Unicode-Buchstaben, Zahlen und Marken erlaubt."),
             options: [("unicode", .boolean, .boolean(false), "Allow Unicode letters, numbers and combining marks.", "Unicode-Buchstaben, Zahlen und kombinierende Marken erlauben."),
                       ("portable", .boolean, .boolean(false), "Also reject reserved device names, Windows-forbidden characters and trailing spaces or periods in every logical path component.", "Zusätzlich reservierte Gerätenamen, unter Windows verbotene Zeichen und abschließende Leerzeichen oder Punkte in jedem logischen Pfadbestandteil melden.")]),
        Self(id: .fileNameConsecutiveDashes, title: ("Consecutive filename dashes", "Aufeinanderfolgende Bindestriche im Dateinamen"),
             explanation: ("The filename stem contains no consecutive ASCII dashes.", "Der Dateinamensstamm enthält keine aufeinanderfolgenden ASCII-Bindestriche.")),
        Self(id: .fileNameMixedCase, title: ("Filename letter case", "Groß-/Kleinschreibung im Dateinamen"),
             explanation: ("The stem follows the explicit scalar letter-case policy, independent of locale.", "Der Stamm folgt der ausdrücklichen skalaren Groß-/Kleinschreibung ohne Locale."),
             options: [("style", .choice(["lowercase", "uppercase", "either"]), .string("lowercase"), "Require lowercase, uppercase, or either uniform case.", "Kleinschreibung, Großschreibung oder eine der beiden einheitlichen Schreibweisen verlangen.")]),
        Self(id: .fileNameOuterDashes, title: ("Outer filename dashes", "Äußere Bindestriche im Dateinamen"),
             explanation: ("The filename stem starts and ends without an ASCII dash.", "Der Dateinamensstamm beginnt und endet ohne ASCII-Bindestrich.")),
        Self(id: .crossFileLinks, title: ("Workspace link targets", "Linkziele im Workspace"),
             explanation: ("Parsed Markdown links and images resolve against exact supplied keys and heading anchors. Unknown resources or anchors remain incomplete.", "Erkannte Markdown-Links und Bilder werden gegen genaue übergebene Schlüssel und Überschriftenanker aufgelöst. Unbekannte Ressourcen oder Anker bleiben unvollständig."), scope: .workspace),
        Self(id: .crossFileDuplicateContent, title: ("Repeated workspace paragraphs", "Wiederholte Absätze im Workspace"),
             explanation: ("Decoded prose-only paragraphs repeat in another supplied document; ASCII whitespace is collapsed, case and Unicode spelling preserved.", "Decodierte reine Fließtextabsätze wiederholen sich in einem anderen übergebenen Dokument; ASCII-Leerraum wird zusammengefasst, Groß-/Kleinschreibung und Unicode-Schreibweise bleiben erhalten."), scope: .workspace,
             options: [("minimum_bytes", .integer(in: 1...1_000_000), .integer(80), "Minimum UTF-8 bytes after whitespace collapse.", "Mindestens so viele UTF-8-Bytes nach dem Zusammenfassen von Leerraum.")]),
        Self(id: .crossFileUniqueFrontmatter, title: ("Unique workspace metadata", "Eindeutige Metadaten im Workspace"),
             explanation: ("Selected metadata values are unique across supplied documents. Missing fields are ignored; explicit null is a value. Semantic object equality ignores key order.", "Ausgewählte Metadatenwerte sind über Dokumente hinweg eindeutig. Fehlende Felder werden ignoriert; ausdrückliches null ist ein Wert. Semantische Objektgleichheit ignoriert die Schlüsselreihenfolge."), scope: .workspace,
             options: [("fields", .stringList, .array([.string("id")]), "Exact keys or JSON Pointers to compare independently.", "Genaue Schlüssel oder JSON-Pointer für unabhängige Vergleiche.")], extensions: ["frontmatter"]),
        Self(id: .externalLinkStatus, title: ("Supplied external link status", "Übergebener Status externer Links"),
             explanation: ("HTTP(S) destinations use exact supplied receipts. Missing or unchecked receipts remain incomplete; no request or freshness inference occurs.", "HTTP(S)-Ziele verwenden genaue übergebene Belege. Fehlende oder ungeprüfte Belege bleiben unvollständig; es erfolgen weder Anfragen noch Aktualitätsannahmen."), scope: .workspace),
        Self(id: .siteNavigationTargets, title: ("Supplied navigation targets", "Übergebene Navigationsziele"),
             explanation: ("Explicit supplied navigation destinations resolve using the workspace link policy and retain their original source location.", "Ausdrücklich übergebene Navigationsziele werden mit der Workspace-Linkrichtlinie aufgelöst und behalten ihren ursprünglichen Quellort."), scope: .workspace),
    ]
}
