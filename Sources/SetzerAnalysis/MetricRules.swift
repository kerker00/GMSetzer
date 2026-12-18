import SetzerSyntax

extension LintRuleID {
    public static let blankLinesAroundParagraphs = Self("gmsetzer.lint.blank-lines-around-paragraphs")!
    public static let emptySection = Self("gmsetzer.lint.empty-section")!
    public static let forbiddenParagraphStarts = Self("gmsetzer.lint.forbidden-paragraph-starts")!
    public static let forbiddenTerms = Self("gmsetzer.lint.forbidden-terms")!
    public static let maxFileLength = Self("gmsetzer.lint.max-file-length")!
    public static let maxSectionLength = Self("gmsetzer.lint.max-section-length")!
    public static let paragraphConciseness = Self("gmsetzer.lint.paragraph-conciseness")!
    public static let paragraphIndentation = Self("gmsetzer.lint.paragraph-indentation")!
    public static let paragraphReadability = Self("gmsetzer.lint.paragraph-readability")!
    public static let paragraphStructure = Self("gmsetzer.lint.paragraph-structure")!
    public static let properNames = Self("gmsetzer.lint.proper-names")!
    public static let requiredHeadings = Self("gmsetzer.lint.required-headings")!
    public static let sectionRequiredContent = Self("gmsetzer.lint.section-required-content")!
    public static let tableReadability = Self("gmsetzer.lint.table-readability")!
    public static let termOccurrence = Self("gmsetzer.lint.term-occurrence")!
    public static let tokenBudget = Self("gmsetzer.lint.token-budget")!
    public static let wordRepetition = Self("gmsetzer.lint.word-repetition")!
}

extension RecommendedRule {
    private static let metricCase: (String, LintOptionKind, LintValue, String, String) =
        ("match_case", .boolean, .boolean(false), "Match exact case; false uses locale-free scalar lowercasing.", "Groß-/Kleinschreibung genau vergleichen; false verwendet skalare Kleinschreibung ohne Locale.")
    private static let metricLexicon: (String, LintOptionKind, LintValue, String, String) =
        ("lexicon", .string, .string(""), "Optional name of a host-supplied term list; missing named data is an explicit skip.", "Optionaler Name einer Begriffsliste des Hosts; fehlende benannte Daten führen ausdrücklich zum Überspringen.")
    private static let metricWholeWords: (String, LintOptionKind, LintValue, String, String) =
        ("whole_words", .boolean, .boolean(true), "Require Unicode letter/number/mark/underscore boundaries.", "Unicode-Grenzen aus Buchstaben, Zahlen, Marken und Unterstrichen verlangen.")
    private static let metricSubsections: (String, LintOptionKind, LintValue, String, String) =
        ("include_subsections", .boolean, .boolean(true), "Include nested sections until the next heading of the same or a higher level.", "Unterabschnitte bis zur nächsten gleich- oder höherrangigen Überschrift einbeziehen.")
    static let metricReplacementMessages = [
        LintMessageTemplate("gmsetzer.lint.forbidden-terms.option.replacements.term", english: "Forbidden literal term.", german: "Verbotener wörtlicher Begriff."),
        LintMessageTemplate("gmsetzer.lint.forbidden-terms.option.replacements.replacement", english: "Explicit replacement text; no dictionary is inferred.", german: "Ausdrücklicher Ersatztext; kein Wörterbuch wird abgeleitet."),
    ]
    private static let replacementFields = metricReplacementMessages.enumerated().map { index, text in
        LintOptionDescriptor(name: index == 0 ? "term" : "replacement", kind: .string, defaultValue: .string(""), explanation: DiagnosticMessage(text.key, defaultText: text.english))
    }
    static let metricRules: [any LintRule] = [
        Self(id: .requiredHeadings, name: ("Required heading structure", "Erforderliche Überschriftenstruktur"),
             explanation: ("Heading levels and decoded titles follow the supplied sequence. * accepts zero or more headings and + exactly one. Empty requirements disable the check; no headings are invented.", "Ebenen und decodierte Titel folgen der übergebenen Folge. * erlaubt beliebig viele Überschriften, + genau eine. Leere Vorgaben schalten die Prüfung aus; Überschriften werden nie erfunden."),
             finding: ("Heading structure does not match {expected}.", "Überschriftenstruktur entspricht nicht {expected}."), category: .structure, tags: ["headings"], foreign: ("MD043", "required-headings"),
             options: [("headings", .stringList, .array([]), "Required # Title entries; * and + are whole-entry wildcards.", "Erforderliche Einträge # Titel; * und + gelten als ganze Platzhalter-Einträge."), metricCase]),
        Self(id: .emptySection, name: ("Empty section", "Leerer Abschnitt"),
             explanation: ("A heading has a parsed body block before its section ends. Heading-only subtrees and reference/comment-only bodies are empty; code, tables, images and opaque blocks count as content. Body presence is indexed structurally without decoded paragraph projection.", "Eine Überschrift hat vor dem Abschnittsende einen erkannten Inhaltsblock. Reine Überschriftenbäume und reine Referenz-/Kommentarkörper sind leer; Code, Tabellen, Bilder und opake Blöcke zählen als Inhalt. Die Inhaltsprüfung indexiert Blöcke ohne decodierte Absatzprojektion."),
             finding: ("Section {section} has no body content.", "Abschnitt {section} hat keinen Inhalt."), category: .structure, tags: ["headings"], options: [metricSubsections]),
        Self(id: .sectionRequiredContent, name: ("Required section content", "Erforderlicher Abschnittsinhalt"),
             explanation: ("Selected sections contain each supplied literal and whole-block glob in decoded prose. Own heading titles are excluded; patterns never span blocks or enter code, HTML or opaque content.", "Ausgewählte Abschnitte enthalten jeden übergebenen wörtlichen Text und Ganzblock-Glob im decodierten Fließtext. Der eigene Titel zählt nicht; Muster überbrücken keine Blöcke und betreten keinen Code, HTML oder opaken Inhalt."),
             finding: ("Section {section} is missing {required}.", "Abschnitt {section} enthält {required} nicht."), category: .structure, tags: ["headings", "content"],
             options: [("headings", .stringList, .array([]), "Decoded section titles to select; empty selects all headings.", "Auszuwählende decodierte Abschnittstitel; leer wählt alle Überschriften."),
                       ("required", .stringList, .array([]), "Literal text required in each selected section.", "In jedem ausgewählten Abschnitt erforderlicher wörtlicher Text."),
                       ("patterns", .stringList, .array([]), "Whole-block globs with literal scalars, * and ?; at most 256 bytes each.", "Ganzblock-Globs aus wörtlichen Skalaren, * und ?; höchstens je 256 Bytes."), metricCase, metricSubsections]),
        Self(id: .maxFileLength, name: ("Maximum file length", "Maximale Dateilänge"),
             explanation: ("Count physical source lines, including code, metadata and blanks. A final line ending creates no extra line; BOM alone is empty.", "Zählt physische Quellzeilen einschließlich Code, Metadaten und Leerzeilen. Ein letzter Umbruch erzeugt keine weitere Zeile; eine einzelne BOM ist leer."),
             finding: ("Document has {actual} source lines; at most {maximum} are allowed.", "Dokument hat {actual} Quellzeilen; erlaubt sind höchstens {maximum}."), category: .metrics, tags: ["length"],
             options: [("maximum", .integer(in: 0...Int.max), .integer(1000), "Maximum physical lines.", "Höchstzahl physischer Zeilen.")]),
        Self(id: .maxSectionLength, name: ("Maximum section length", "Maximale Abschnittslänge"),
             explanation: ("Limit body source lines and decoded prose words, excluding the owning heading; zero disables that limit. Word counts exclude headings, code, HTML and opaque regions.", "Begrenzt Quellzeilen des Inhalts und decodierte Fließtextwörter ohne die eigene Überschrift; Null deaktiviert die jeweilige Grenze. Wörter aus Überschriften, Code, HTML und opaken Bereichen zählen nicht."),
             finding: ("Section {section} has {actual} {unit}; at most {maximum} are allowed.", "Abschnitt {section} hat {actual} {unit}; erlaubt sind höchstens {maximum}."), category: .metrics, tags: ["length", "headings"],
             options: [("maximum_lines", .integer(in: 0...Int.max), .integer(200), "Maximum body source lines; zero disables.", "Höchstzahl Inhaltsquellzeilen; Null deaktiviert."),
                       ("maximum_words", .integer(in: 0...Int.max), .integer(2000), "Maximum body prose words; zero disables.", "Höchstzahl Fließtextwörter; Null deaktiviert."), metricSubsections]),
        Self(id: .paragraphStructure, name: ("Paragraph structure", "Absatzstruktur"),
             explanation: ("Limit decoded paragraph words and sentences. Unicode letter/number/mark runs form words, with internal apostrophes; .!? and 。！？ end sentences, decimal dots do not. This is a declared segmentation heuristic.", "Begrenzt decodierte Wörter und Sätze im Absatz. Unicode-Buchstaben-/Zahlen-/Markenfolgen mit inneren Apostrophen bilden Wörter; .!? und 。！？ beenden Sätze, Dezimalpunkte nicht. Dies ist eine deklarierte Segmentierungsheuristik."),
             finding: ("Paragraph has {actual} {unit}; at most {maximum} are allowed.", "Absatz hat {actual} {unit}; erlaubt sind höchstens {maximum}."), category: .metrics, tags: ["paragraphs"],
             options: [("maximum_words", .integer(in: 0...Int.max), .integer(150), "Maximum words; zero disables.", "Höchstzahl Wörter; Null deaktiviert."),
                       ("maximum_sentences", .integer(in: 0...Int.max), .integer(6), "Maximum sentences; zero disables.", "Höchstzahl Sätze; Null deaktiviert.")]),
        Self(id: .paragraphReadability, name: ("English readability estimate", "Englische Lesbarkeitsschätzung"),
             explanation: ("Estimate English Flesch Reading Ease: 206.835 - 1.015 words/sentences - 84.6 estimated syllables/words. Syllables use ASCII vowel runs with a final-e adjustment; non-ASCII alphabetic words are unsupported. No language detection or comprehension claim.", "Schätzt englischen Flesch Reading Ease: 206.835 - 1.015 Wörter/Sätze - 84.6 geschätzte Silben/Wörter. Silben nutzen ASCII-Vokalfolgen mit End-e-Anpassung; nicht-ASCII-alphabetische Wörter werden nicht unterstützt. Keine Spracherkennung oder Verständlichkeitsaussage."),
             finding: ("English Flesch estimate {score} is below {minimum} ({words} words, {sentences} sentences, {syllables} estimated syllables).", "Englische Flesch-Schätzung {score} liegt unter {minimum} ({words} Wörter, {sentences} Sätze, {syllables} geschätzte Silben)."), category: .metrics, tags: ["paragraphs", "readability"],
             options: [("minimum", .integer(in: -1000...121), .integer(60), "Minimum estimated English Flesch score.", "Minimaler geschätzter englischer Flesch-Wert."),
                       ("minimum_words", .integer(in: 1...Int.max), .integer(10), "Shorter paragraphs are exempt.", "Kürzere Absätze sind ausgenommen."),
                       ("language", .choice(["en"]), .string("en"), "Explicit language assumption; only English is implemented.", "Ausdrückliche Sprachannahme; nur Englisch ist implementiert.")]),
        Self(id: .paragraphConciseness, name: ("Paragraph lexical density", "Lexikalische Absatzdichte"),
             explanation: ("Report 100 * non-stop-word count / word count below the threshold. Only the explicit stop-word list defines content words; this score does not measure meaning or writing quality.", "Meldet 100 * Nicht-Stoppwörter / Wörter unter der Grenze. Nur die ausdrückliche Stoppwortliste definiert Inhaltswörter; der Wert misst weder Bedeutung noch Schreibqualität."),
             finding: ("Lexical-density estimate {score}% is below {minimum}%.", "Geschätzte lexikalische Dichte {score}% liegt unter {minimum}%."), category: .metrics, tags: ["paragraphs"],
             options: [("minimum", .integer(in: 0...100), .integer(50), "Minimum non-stop-word percentage.", "Minimaler Nicht-Stoppwortanteil in Prozent."),
                       ("minimum_words", .integer(in: 1...Int.max), .integer(10), "Shorter paragraphs are exempt.", "Kürzere Absätze sind ausgenommen."),
                       ("stop_words", .stringList, .array(["a", "an", "the", "and", "or", "but", "of", "to", "in", "on", "for", "with", "is", "are", "was", "were", "be", "been", "it", "this", "that", "as", "at", "by"].map(LintValue.string)), "Explicit locale-free stop-word list; defaults are a small English list.", "Ausdrückliche locale-freie Stoppwortliste; Standard ist eine kleine englische Liste.")]),
        Self(id: .tableReadability, name: ("Table complexity", "Tabellenkomplexität"),
             explanation: ("Limit parsed table columns, body rows and displayed cell characters. Grapheme counts include code and image alternative text; hidden source cells belong to hidden-table-cell. No comprehension claim.", "Begrenzt erkannte Tabellenspalten, Inhaltszeilen und sichtbare Zellzeichen. Grapheme umfassen Code und Bildalternativtext; verborgene Quellzellen gehören zu hidden-table-cell. Keine Verständlichkeitsaussage."),
             finding: ("Table has {actual} {unit}; at most {maximum} are allowed.", "Tabelle hat {actual} {unit}; erlaubt sind höchstens {maximum}."), category: .metrics, tags: ["table"],
             options: [("maximum_columns", .integer(in: 0...Int.max), .integer(8), "Maximum columns; zero disables.", "Höchstzahl Spalten; Null deaktiviert."),
                       ("maximum_rows", .integer(in: 0...Int.max), .integer(30), "Maximum body rows; zero disables.", "Höchstzahl Inhaltszeilen; Null deaktiviert."),
                       ("maximum_cell_length", .integer(in: 0...Int.max), .integer(80), "Maximum visible characters per cell; zero disables.", "Höchstzahl sichtbarer Zeichen pro Zelle; Null deaktiviert.")]),
        Self(id: .properNames, name: ("Proper-name spelling", "Schreibweise von Eigennamen"),
             explanation: ("Configured literal names use exact spelling, matched by locale-free scalar lowercase and word boundaries. No dictionary is bundled. Code and raw HTML are opt-in; decoded/noncontiguous matches and raw HTML receive no source rewrite.", "Konfigurierte wörtliche Namen verwenden die genaue Schreibweise; Vergleich über skalare Kleinschreibung ohne Locale und Wortgrenzen. Kein eingebautes Wörterbuch. Code und rohes HTML sind optional; decodierte/nichtzusammenhängende Treffer und rohes HTML erhalten keine Quellkorrektur."),
             finding: ("Use the configured spelling {name}.", "Konfigurierte Schreibweise {name} verwenden."), category: .consistency, tags: ["spelling"], foreign: ("MD044", "proper-names"),
             options: [("names", .stringList, .array([]), "Exact required name spellings.", "Genau verlangte Namensschreibweisen."), metricLexicon,
                       ("code_blocks", .boolean, .boolean(false), "Also inspect code spans and block bodies.", "Auch Code-Spans und Blockinhalte prüfen."),
                       ("html_elements", .boolean, .boolean(false), "Also inspect raw HTML nodes, including attributes.", "Auch rohe HTML-Knoten einschließlich Attribute prüfen.")], fixes: .reviewRequired),
        Self(id: .forbiddenTerms, name: ("Forbidden terms", "Verbotene Begriffe"),
             explanation: ("Match only configured terms or host lexicons in decoded prose. Explicit replacement pairs add their terms; no spelling dictionary or replacement is inferred. Replacements retain case only as supplied and need review.", "Prüft nur konfigurierte Begriffe oder Host-Lexika im decodierten Fließtext. Ausdrückliche Ersatzpaare ergänzen Begriffe; Wörterbuch und Ersetzung werden nie abgeleitet. Ersetzungen verwenden ausschließlich die übergebene Schreibweise und benötigen Prüfung."),
             finding: ("Term {term} is prohibited.", "Begriff {term} ist verboten."), category: .content, tags: ["spelling", "content"],
             options: [("terms", .stringList, .array([]), "Forbidden literal words or phrases.", "Verbotene wörtliche Wörter oder Phrasen."), metricLexicon, metricCase, metricWholeWords,
                       ("replacements", .list(of: .object(replacementFields)), .array([]), "Explicit term/replacement pairs; no guessed corrections.", "Ausdrückliche Begriff-/Ersatzpaare; keine geratenen Korrekturen.")], fixes: .reviewRequired),
        Self(id: .forbiddenParagraphStarts, name: ("Forbidden paragraph starts", "Verbotene Absatzanfänge"),
             explanation: ("Match configured literal prefixes at the first non-whitespace decoded prose scalar; code/HTML/image barriers do not disappear. No rewriting.", "Prüft konfigurierte wörtliche Präfixe am ersten decodierten Nicht-Leerraum-Skalar; Code-/HTML-/Bildbarrieren verschwinden nicht. Keine Umschreibung."),
             finding: ("Paragraph starts with forbidden prefix {term}.", "Absatz beginnt mit verbotenem Präfix {term}."), category: .content, tags: ["paragraphs", "content"],
             options: [("prefixes", .stringList, .array([]), "Forbidden literal prefixes.", "Verbotene wörtliche Präfixe."), metricCase, metricWholeWords]),
        Self(id: .termOccurrence, name: ("Term occurrence bounds", "Grenzen für Begriffsvorkommen"),
             explanation: ("Count configured literal occurrences in document prose, each paragraph or each heading section. Overlapping matches count; matches never span blocks. Missing required occurrences point to their scope.", "Zählt konfigurierte wörtliche Vorkommen im Dokumentfließtext, je Absatz oder je Überschriftenabschnitt. Überlappende Treffer zählen; Treffer überbrücken keine Blöcke. Fehlende Pflichtvorkommen zeigen auf ihren Geltungsbereich."),
             finding: ("Term {term} occurs {actual} times; required range is {minimum} to {maximum}.", "Begriff {term} kommt {actual}-mal vor; verlangt sind {minimum} bis {maximum}."), category: .content, tags: ["content"],
             options: [("terms", .stringList, .array([]), "Literal terms to count.", "Zu zählende wörtliche Begriffe."), metricLexicon, metricCase, metricWholeWords,
                       ("minimum", .integer(in: 0...Int.max), .integer(0), "Minimum occurrences.", "Mindestzahl Vorkommen."),
                       ("maximum", .integer(in: 0...Int.max), .integer(1), "Maximum occurrences.", "Höchstzahl Vorkommen."),
                       ("scope", .choice(["document", "section", "paragraph"]), .string("document"), "Occurrence scope; sections include descendants and omit their own heading.", "Geltungsbereich; Abschnitte enthalten Unterabschnitte, aber nicht ihre eigene Überschrift.")]),
        Self(id: .wordRepetition, name: ("Repeated paragraph words", "Wiederholte Absatzwörter"),
             explanation: ("Count locale-free lowercased prose words within each paragraph. Words at or above minimum_length warn after maximum; configured ignore words are excluded. No stemming or linguistic word classification.", "Zählt locale-frei kleingeschriebene Fließtextwörter je Absatz. Wörter ab minimum_length warnen nach maximum; konfigurierte Ausnahmen zählen nicht. Keine Stammreduktion oder linguistische Wortklassifikation."),
             finding: ("Word {word} occurs more than {maximum} times in this paragraph.", "Wort {word} kommt öfter als {maximum}-mal in diesem Absatz vor."), category: .content, tags: ["paragraphs"],
             options: [("maximum", .integer(in: 1...Int.max), .integer(3), "Allowed occurrences per paragraph.", "Erlaubte Vorkommen je Absatz."),
                       ("minimum_length", .integer(in: 1...Int.max), .integer(3), "Minimum word length in graphemes.", "Mindestwortlänge in Graphemen."),
                       ("ignore", .stringList, .array([]), "Ignored words, using the same scalar lowercase policy.", "Ausgenommene Wörter nach derselben skalaren Kleinschreibung.")]),
        Self(id: .tokenBudget, name: ("Token budget", "Token-Budget"),
             explanation: ("Count the complete original byte snapshot using the host's named tokenizer. Without it, skip unless estimate is explicitly selected; estimate is ceil(UTF-8 bytes / bytes_per_token), not a model count. No tokenizer/model is loaded.", "Zählt den vollständigen ursprünglichen Byte-Stand mit dem benannten Host-Tokenizer. Ohne ihn wird übersprungen, außer estimate ist ausdrücklich ausgewählt; die Schätzung ist ceil(UTF-8-Bytes / bytes_per_token), keine Modellzahl. Kein Tokenizer/Modell wird geladen."),
             finding: ("Token count {actual} from {counter} exceeds {maximum}.", "Token-Zahl {actual} aus {counter} überschreitet {maximum}."), category: .metrics, tags: ["tokens"],
             options: [("maximum", .integer(in: 0...Int.max), .integer(8192), "Maximum tokens or explicitly estimated tokens.", "Höchstzahl Tokens oder ausdrücklich geschätzter Tokens."),
                       ("mode", .choice(["tokenizer", "estimate"]), .string("tokenizer"), "Host tokenizer or explicit byte estimate.", "Host-Tokenizer oder ausdrückliche Byteschätzung."),
                       ("bytes_per_token", .integer(in: 1...Int.max), .integer(4), "Estimate divisor in original UTF-8 bytes.", "Schätzdivisor in ursprünglichen UTF-8-Bytes.")], requirements: [.tokenizer]),
        Self(id: .blankLinesAroundParagraphs, name: ("Blank lines around paragraphs", "Leerzeilen um Absätze"),
             explanation: ("Exactly one blank source line separates a paragraph and its adjacent sibling blocks. Document/container edges and front matter are exempt; list-item paragraphs are opt-in. Quote markers and EOL spelling are retained.", "Genau eine leere Quellzeile trennt einen Absatz von benachbarten Geschwisterblöcken. Dokument-/Containerränder und Front Matter sind ausgenommen; Listenabsätze sind optional. Zitatmarker und Zeilenendenschreibweise bleiben erhalten."),
             finding: ("Paragraph boundary has {actual} blank lines; expected one.", "Absatzgrenze hat {actual} Leerzeilen; genau eine erwartet."), category: .whitespace, tags: ["paragraphs", "blank_lines"],
             options: [("list_items", .boolean, .boolean(false), "Check paragraphs inside list items, where blank lines can change tightness.", "Absätze in Listeneinträgen prüfen, wo Leerzeilen die Kompaktheit ändern können.")], fixes: .reviewRequired),
        Self(id: .paragraphIndentation, name: ("Paragraph continuation indentation", "Einrückung fortgesetzter Absätze"),
             explanation: ("Continuation lines have no indentation beyond their quote/list/footnote container prefixes. Footnotes retain their four-column continuation padding; tabs use physical four-column stops. Unverified prefix geometry is unsupported and partial-tab fixes are withheld.", "Fortsetzungszeilen haben keine Einrückung jenseits ihrer Zitat-/Listen-/Fußnotenpräfixe. Fußnoten behalten ihre vier Einrückungsspalten; Tabulatoren nutzen physische Vier-Spalten-Stopps. Nicht belegbare Präfixgeometrie bleibt nicht unterstützt; Teil-Tab-Korrekturen entfallen."),
             finding: ("Paragraph continuation has {actual} extra indentation columns.", "Absatzfortsetzung hat {actual} zusätzliche Einrückungsspalten."), category: .whitespace, tags: ["paragraphs", "indentation"], fixes: .reviewRequired),
    ]

    private static let metricIDs = Set(metricRules.map { $0.descriptor.id })
#if GMSETZER_LINT_PROTOTYPE
    func prototypeNeedsMetrics(_ setting: LintEffectiveRule) -> Bool {
        guard Self.metricIDs.contains(id) else { return false }
        if id == .requiredHeadings, setting.options.strings("headings").isEmpty { return false }
        return ![LintRuleID.maxFileLength, .tokenBudget, .paragraphIndentation, .blankLinesAroundParagraphs,
                 .tableReadability, .emptySection].contains(id)
    }
#endif
    func metricRules(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.metricIDs.contains(id) else { return }
        let declared = Set(facts.context.extensions.map(Self.asciiLowercased)).union([Self.asciiLowercased(facts.context.dialect.identifier)])
        guard declared.isDisjoint(with: Self.foreignGrammars) else { throw LintUnsupportedSyntax(.foreignMetricGrammar) }
        if id == .requiredHeadings, setting.options.strings("headings").isEmpty { return }
        if id == .maxFileLength { try metricFileLength(facts, setting, &sink); return }
        if id == .tokenBudget { try metricTokenBudget(facts, setting, &sink); return }
        if id == .paragraphIndentation { try metricParagraphIndent(facts, setting, &sink); return }
        if id == .blankLinesAroundParagraphs { try metricParagraphBoundaries(facts, setting, &sink); return }
        if id == .tableReadability { try metricTables(facts, setting, &sink); return }
        if id == .emptySection { try metricEmptySections(facts, setting, &sink); return }
        let metrics = try facts.metrics(isCancelled: sink.isCancelled)
        switch id {
        case .requiredHeadings, .sectionRequiredContent, .maxSectionLength: try metricSections(facts, metrics, setting, &sink)
        default: try metricProse(facts, metrics, setting, &sink)
        }
    }
}
