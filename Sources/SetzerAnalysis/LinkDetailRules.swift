import SetzerSyntax

extension LintRuleID {
    public static let bareURL = Self("gmsetzer.lint.bare-url")!
    public static let definitionCase = Self("gmsetzer.lint.definition-case")!
    public static let definitionSort = Self("gmsetzer.lint.definition-sort")!
    public static let definitionSpacing = Self("gmsetzer.lint.definition-spacing")!
    public static let duplicateDefinedURL = Self("gmsetzer.lint.duplicate-defined-url")!
    public static let duplicateDefinition = Self("gmsetzer.lint.duplicate-definition")!
    public static let finalDefinition = Self("gmsetzer.lint.final-definition")!
    public static let headingAnchorCollision = Self("gmsetzer.lint.heading-anchor-collision")!
    public static let linkConfusables = Self("gmsetzer.lint.link-confusables")!
    public static let linkDestinationWhitespace = Self("gmsetzer.lint.link-destination-whitespace")!
    public static let linkImageStyle = Self("gmsetzer.lint.link-image-style")!
    public static let linkTextWhitespace = Self("gmsetzer.lint.link-text-whitespace")!
    public static let linkTitleStyle = Self("gmsetzer.lint.link-title-style")!
    public static let referenceLikeURL = Self("gmsetzer.lint.reference-like-url")!
    public static let reversedLink = Self("gmsetzer.lint.reversed-link")!
    public static let shortcutReference = Self("gmsetzer.lint.shortcut-reference")!
    public static let unneededFullReference = Self("gmsetzer.lint.unneeded-full-reference")!
}

extension RecommendedRule {
    /// A finite native warning profile, not a Unicode security verdict or a
    /// complete UTS #39 confusables table. Callers may replace this list.
    static let linkConfusableCharacters = ["\u{2024}", "\u{3002}", "\u{FF0E}", "\u{FF0F}", "\u{FF1A}", "\u{FF20}", "\u{2215}", "\u{2044}",
        "\u{200B}", "\u{200C}", "\u{200D}", "\u{202A}", "\u{202B}", "\u{202C}", "\u{202D}", "\u{202E}", "\u{2066}", "\u{2067}", "\u{2068}", "\u{2069}",
        "\u{0430}", "\u{0435}", "\u{043E}", "\u{0440}", "\u{0441}", "\u{0445}", "\u{0443}"]
    static let linkDetails: [any LintRule] = [
        Self(id: .bareURL, name: ("Bare URL", "URL ohne Linksyntax"),
             explanation: ("Report bare HTTP(S), www and email URLs in parsed autolinks or literal text. Code, HTML, link/image contents and possible reference labels are protected; no network access occurs.", "Meldet bloße HTTP(S)-, www- und E-Mail-URLs in erkannten Autolinks oder wörtlichem Text. Code, HTML, Link-/Bildinhalte und mögliche Referenzbezeichnungen sind geschützt; kein Netzwerkzugriff."),
             finding: ("URL needs explicit link syntax.", "URL benötigt ausdrückliche Linksyntax."), category: .links, tags: ["links", "url"], foreign: ("MD034", "no-bare-urls"), fixes: .reviewRequired),
        Self(id: .reversedLink, name: ("Reversed link syntax", "Vertauschte Linksyntax"),
             explanation: ("Report same-line literal (text)[destination] pairs without nested brackets/parentheses. Footnote-like labels, parsed links, code and HTML are excluded. This is a conservative authoring hint.", "Meldet einzeilige wörtliche Paare (Text)[Ziel] ohne verschachtelte Klammern. Fußnotenähnliche Bezeichnungen, erkannte Links, Code und HTML sind ausgenommen. Vorsichtiger Autorenhinweis."),
             finding: ("Link brackets and parentheses appear reversed.", "Eckige und runde Linkklammern scheinen vertauscht."), category: .links, tags: ["links"], foreign: ("MD011", "no-reversed-links"), fixes: .reviewRequired),
        Self(id: .linkTextWhitespace, name: ("Link text whitespace", "Leerraum im Linktext"),
             explanation: ("Report ASCII edge whitespace inside parsed Markdown link labels. Images and autolinks are excluded; an all-space label produces both edge findings. Each proposal removes the complete pair of gaps.", "Meldet ASCII-Leerraum am Rand erkannter Markdown-Linktexte. Bilder und Autolinks sind ausgenommen; vollständig leerer Inhalt erzeugt beide Randmeldungen. Jeder Vorschlag entfernt beide Lücken vollständig."),
             finding: ("Unnecessary whitespace at the edge of link text.", "Unnötiger Leerraum am Rand des Linktexts."), category: .whitespace, tags: ["links", "whitespace"], foreign: ("MD039", "no-space-in-links"), fixes: .reviewRequired),
        Self(id: .linkImageStyle, name: ("Link and image style", "Link- und Bildstil"),
             explanation: ("Select allowed parsed link/image forms independently. Bare GFM URLs are left to bare-url. URL-inline checks only absolute HTTP(S) links whose text equals their destination and which have no title.", "Wählt erlaubte erkannte Link-/Bildformen unabhängig. Bloße GFM-URLs gehören zu bare-url. URL-inline prüft nur absolute HTTP(S)-Links mit gleichem Text und Ziel ohne Titel."),
             finding: ("Link or image style {style} is disabled.", "Link- oder Bildstil {style} ist deaktiviert."), category: .consistency, tags: ["images", "links"], foreign: ("MD054", "link-image-style"),
             options: ["autolink", "collapsed", "full", "inline", "shortcut", "url_inline"].map { ($0, .boolean, .boolean(true), "Allow the " + $0 + " form.", "Form " + $0 + " erlauben.") }),
        Self(id: .shortcutReference, name: ("Shortcut reference", "Kurzreferenz"),
             explanation: ("Report resolved shortcut reference links and images. Literal unresolved brackets do not count.", "Meldet aufgelöste Kurzreferenzlinks und -bilder. Wörtliche unaufgelöste Klammern zählen nicht."),
             finding: ("Use an explicit reference form instead of a shortcut.", "Ausdrückliche Referenzform statt Kurzreferenz verwenden."), category: .consistency, tags: ["links", "images"]),
        Self(id: .unneededFullReference, name: ("Unneeded full reference", "Unnötige Vollreferenz"),
             explanation: ("A resolved full reference can be collapsed when its source label and explicit reference normalise to the same CommonMark label. As CommonMark requires, escapes and entities are compared as written, so collapsing never changes which definition resolves.", "Eine aufgelöste Vollreferenz kann verkürzt werden, wenn Quelltextbezeichnung und ausdrückliche Referenz dieselbe normalisierte CommonMark-Bezeichnung ergeben. Wie CommonMark verlangt, werden Maskierungen und Entitäten wie geschrieben verglichen; das Verkürzen ändert also nie die aufgelöste Definition."),
             finding: ("Repeated reference label can be collapsed.", "Wiederholte Referenzbezeichnung kann verkürzt werden."), category: .consistency, tags: ["links", "images"], fixes: .reviewRequired),
        Self(id: .linkTitleStyle, name: ("Link title delimiter", "Linktitel-Begrenzung"),
             explanation: ("Link/image and definition titles use double quotes, single quotes, parentheses or the first source-spelled title delimiter. Unsafe delimiter substitutions get no proposal.", "Link-/Bild- und Definitionstitel verwenden doppelte oder einfache Anführungszeichen, Klammern oder die erste Quelltextbegrenzung. Unsichere Begrenzungswechsel erhalten keinen Vorschlag."),
             finding: ("Title delimiter does not match {style}.", "Titelbegrenzung entspricht nicht {style}."), category: .consistency, tags: ["links", "images"],
             options: [("style", .choice(["consistent", "double", "single", "parenthesis"]), .string("consistent"), "Required title delimiter.", "Verlangte Titelbegrenzung.")], fixes: .reviewRequired),
        Self(id: .linkDestinationWhitespace, name: ("Link destination whitespace", "Leerraum im Linkziel"),
             explanation: ("Report leading/trailing whitespace in decoded link/image and definition destinations, including percent-encoded UTF-8. Only literal ASCII edge whitespace gets a trim proposal; targets are never resolved.", "Meldet äußeren Leerraum in decodierten Link-/Bild- und Definitionszielen, einschließlich prozentcodiertem UTF-8. Nur wörtlicher ASCII-Randleerraum erhält einen Kürzungsvorschlag; Ziele werden nie aufgelöst."),
             finding: ("Destination has leading or trailing whitespace.", "Ziel hat führenden oder abschließenden Leerraum."), category: .links, tags: ["links", "images"], fixes: .reviewRequired),
        Self(id: .linkConfusables, name: ("Potentially confusable destination", "Möglicherweise verwechselbares Ziel"),
             explanation: ("Warn when a decoded/percent-decoded destination contains a character from the finite configured list. Defaults cover selected delimiter lookalikes, invisible/bidi controls and Cyrillic lookalikes. This is not a complete Unicode confusables, IDNA or phishing check.", "Warnt bei Zeichen der endlichen eingestellten Liste im decodierten/prozentdecodierten Ziel. Vorgaben umfassen ausgewählte Trennzeichen-Doppelgänger, unsichtbare/Bidi-Steuerzeichen und kyrillische Doppelgänger. Keine vollständige Unicode-Verwechselbarkeits-, IDNA- oder Phishingprüfung."),
             finding: ("Destination contains a configured potentially confusable character.", "Ziel enthält ein eingestelltes möglicherweise verwechselbares Zeichen."), category: .links, tags: ["links", "images"],
             options: [("characters", .stringList, .array(linkConfusableCharacters.map(LintValue.string)), "Literal scalar sequences to warn about; an empty list disables findings.", "Wörtliche Zeichenfolgen für Warnungen; eine leere Liste deaktiviert Meldungen.")]),
        Self(id: .referenceLikeURL, name: ("Reference-like destination", "Referenzähnliches Ziel"),
             explanation: ("Report an inline destination that normalises to an existing definition label. No reference conversion or target inference is proposed.", "Meldet ein Inline-Ziel, das einer vorhandenen normalisierten Definitionsbezeichnung entspricht. Kein Vorschlag zur Referenzumwandlung oder Zielableitung."),
             finding: ("Destination matches a definition label; check the intended link form.", "Ziel entspricht einer Definitionsbezeichnung; beabsichtigte Linkform prüfen."), category: .links, tags: ["links", "images"]),
        Self(id: .definitionCase, name: ("Definition label case", "Groß-/Kleinschreibung von Definitionen"),
             explanation: ("Decoded definition labels use lowercase Unicode spelling. A proposal is offered only for a contiguous plain label whose replacement retains CommonMark label identity.", "Decodierte Definitionsbezeichnungen verwenden Unicode-Kleinschreibung. Nur zusammenhängende einfache Bezeichnungen erhalten einen Vorschlag, wenn die CommonMark-Identität erhalten bleibt."),
             finding: ("Definition label should use lowercase spelling.", "Definitionsbezeichnung soll Kleinschreibung verwenden."), category: .consistency, tags: ["links", "images"], fixes: .reviewRequired),
        Self(id: .definitionSpacing, name: ("Definition label spacing", "Leerraum in Definitionsbezeichnungen"),
             explanation: ("Decoded definition labels have no edge whitespace or repeated whitespace. Proposals collapse plain contiguous labels only when CommonMark identity is preserved.", "Decodierte Definitionsbezeichnungen haben keinen Rand- oder wiederholten Leerraum. Vorschläge vereinfachen nur einfache zusammenhängende Bezeichnungen bei gleicher CommonMark-Identität."),
             finding: ("Definition label has unnecessary whitespace.", "Definitionsbezeichnung hat unnötigen Leerraum."), category: .whitespace, tags: ["links", "images"], fixes: .reviewRequired),
        Self(id: .definitionSort, name: ("Definition order", "Definitionsreihenfolge"),
             explanation: ("Adjacent sibling definitions sort by their CommonMark-normalised label's UTF-8 bytes. Other siblings split groups; definitions are never moved automatically.", "Benachbarte Geschwisterdefinitionen werden nach UTF-8-Bytes ihrer normalisierten CommonMark-Bezeichnung sortiert. Andere Geschwister trennen Gruppen; Definitionen werden nie automatisch verschoben."),
             finding: ("Definition is out of alphabetical label order.", "Definition steht außerhalb der alphabetischen Bezeichnungsreihenfolge."), category: .consistency, tags: ["links", "images"]),
        Self(id: .duplicateDefinition, name: ("Duplicate definition", "Doppelte Definition"),
             explanation: ("Report later definitions of the same CommonMark label, with the first definition as a related location. First-definition resolution is unchanged.", "Meldet spätere Definitionen derselben CommonMark-Bezeichnung mit Verweis auf die erste Definition. Die Auflösung über die erste Definition bleibt unverändert."),
             finding: ("Definition label is already defined.", "Definitionsbezeichnung ist bereits definiert."), category: .links, tags: ["links", "images"]),
        Self(id: .duplicateDefinedURL, name: ("Duplicate defined URL", "Doppelt definiertes URL-Ziel"),
             explanation: ("Report distinct definition labels with the same decoded destination bytes. Case, percent spelling and Unicode normalisation remain distinct; no URL equivalence or network lookup is inferred.", "Meldet verschiedene Definitionsbezeichnungen mit denselben decodierten Zielbytes. Groß-/Kleinschreibung, Prozentschreibweise und Unicode-Normalisierung bleiben verschieden; keine URL-Gleichheit oder Netzwerkabfrage wird abgeleitet."),
             finding: ("Another definition uses the same destination.", "Eine andere Definition verwendet dasselbe Ziel."), category: .links, tags: ["links", "images"]),
        Self(id: .finalDefinition, name: ("Final definitions", "Abschließende Definitionen"),
             explanation: ("After a definition, only further sibling definitions, a heading or the container end may follow. This native section-boundary profile offers no automatic moves.", "Nach einer Definition dürfen nur weitere Geschwisterdefinitionen, eine Überschrift oder das Containerende folgen. Dieses native Abschnittsprofil verschiebt nichts automatisch."),
             finding: ("Definition is followed by section content.", "Auf die Definition folgt Abschnittsinhalt."), category: .structure, tags: ["links", "images"]),
        Self(id: .headingAnchorCollision, name: ("Heading anchor collision", "Kollision von Überschriftenankern"),
             explanation: ("Report repeated unsuffixed bases in the existing native GitHub-style slug profile. Actual generated suffixes remain valid; other renderers' anchor policies are not inferred.", "Meldet wiederholte Grundformen ohne Suffix im vorhandenen nativen GitHub-Slugprofil. Tatsächlich erzeugte Suffixe bleiben gültig; Ankerregeln anderer Renderer werden nicht abgeleitet."),
             finding: ("Heading shares an anchor base with an earlier heading.", "Überschrift teilt eine Ankergrundform mit einer früheren Überschrift."), category: .links, tags: ["headings", "links"]),
    ]
    private static let linkDetailIDs = Set(linkDetails.map { $0.descriptor.id })

    func linkDetails(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.linkDetailIDs.contains(id) else { return }
        let declared = Set(facts.context.extensions.map(Self.asciiLowercased)).union([Self.asciiLowercased(facts.context.dialect.identifier)])
        if !declared.isDisjoint(with: Self.foreignGrammars) { throw LintUnsupportedSyntax(detail: "Foreign grammar is outside the native link/reference source profile.") }
        if id == .bareURL || id == .reversedLink { try literalLinks(facts, setting, &sink); return }
        if id == .headingAnchorCollision {
            var first: [[UInt8]: SourceRange] = [:]
            for index in facts.nodes(.heading) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let key = Array(Self.slug(facts.text(index)).utf8), range = facts.document.nodes[index].range
                if let original = first[key] { try emit(range, setting: setting, sink: &sink, related: [.init(.source(original))]) }
                else { first[key] = range }
            }
            return
        }
        if [.definitionCase, .definitionSpacing, .definitionSort, .duplicateDefinition, .duplicateDefinedURL, .finalDefinition].contains(id) {
            try definitionDetails(facts, setting, &sink); return
        }
        try mediaDetails(facts, setting, &sink)
    }
}
