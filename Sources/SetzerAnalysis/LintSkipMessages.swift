public import SetzerSyntax

/// Built-in unsupported-input messages. Explicit cases keep keys independent
/// of English wording; structured arguments preserve host-supplied spelling.
enum LintUnsupportedCode: String, CaseIterable {
    case metricBlockLimit = "metric-block-limit"
    case metricProjectionLimit = "metric-projection-limit"
    case metricBodyBlockLimit = "metric-body-block-limit"
    case emptyFilenameStem = "empty-filename-stem"
    case unknownInlineHeadingFormat = "unknown-inline-heading-format"
    case headingParagraphProjectionLimit = "heading-paragraph-projection-limit"
    case headingCapitalizationLimit = "heading-capitalization-limit"
    case invalidRelativeDirectory = "invalid-relative-directory"
    case invalidExtensionSuffix = "invalid-extension-suffix"
    case emptyArticles = "empty-articles"
    case projectOptionListLimit = "project-option-list-limit"
    case unsupportedLinkSpelling = "unsupported-link-spelling"
    case linkEscapesRoot = "link-escapes-root"
    case emptyWorkspaceLinkKey = "empty-workspace-link-key"
    case malformedLocalPercentEncoding = "malformed-local-percent-encoding"
    case encodedPathSeparator = "encoded-path-separator"
    case invalidLocalDestination = "invalid-local-destination"
    case invalidMetadataPointer = "invalid-metadata-pointer"
    case foreignMetricGrammar = "foreign-metric-grammar"
    case duplicateMetadataDefault = "duplicate-metadata-default"
    case requiredMetadataRoot = "required-metadata-root"
    case titleTimestampMetadataRoot = "title-timestamp-metadata-root"
    case missingHostTitleTimestamp = "missing-host-title-timestamp"
    case nonStringAliases = "non-string-aliases"
    case invalidAliasType = "invalid-alias-type"
    case nonStringTags = "non-string-tags"
    case invalidTagType = "invalid-tag-type"
    case metricPatternLimit = "metric-pattern-limit"
    case invalidMetricPatterns = "invalid-metric-patterns"
    case metricMatchLimit = "metric-match-limit"
    case metricWorkLimit = "metric-work-limit"
    case unsupportedMetricGlob = "unsupported-metric-glob"
    case foreignLinkGrammar = "foreign-link-grammar"
    case emptyFootnoteReferenceRange = "empty-footnote-reference-range"
    case footnoteQuoteProjection = "footnote-quote-projection"
    case generatedRegionLimit = "generated-region-limit"
    case generatedRegionInputLimit = "generated-region-input-limit"
    case generatedMarkerProjectionLimit = "generated-marker-projection-limit"
    case generatedMarkerCommentLimit = "generated-marker-comment-limit"
    case nestedTocMarkers = "nested-toc-markers"
    case unopenedTocMarker = "unopened-toc-marker"
    case unclosedTocMarker = "unclosed-toc-marker"
    case foreignTableGrammar = "foreign-table-grammar"
    case metricTextProjectionLimit = "metric-text-projection-limit"
    case metricRawProjectionLimit = "metric-raw-projection-limit"
    case missingMetricProvenance = "missing-metric-provenance"
    case missingCalloutType = "missing-callout-type"
    case unknownDisplayMathFormat = "unknown-display-math-format"
    case duplicateMetadataPriority = "duplicate-metadata-priority"
    case nonScalarArrayOrder = "non-scalar-array-order"
    case tomlBlockArray = "toml-block-array"
    case missingNavigationEntries = "missing-navigation-entries"
    case nonDistinctWorkspaceSelectors = "non-distinct-workspace-selectors"
    case workspaceSelectorRoot = "workspace-selector-root"
    case foreignMetadataGrammar = "foreign-metadata-grammar"
    case invalidTocLevels = "invalid-toc-levels"
    case generatedBodyLimit = "generated-body-limit"
    case unexpectedTocInputs = "unexpected-toc-inputs"
    case repeatedGeneratedInput = "repeated-generated-input"
    case generatedInputVisitLimit = "generated-input-visit-limit"
    case invalidCatalogInputs = "invalid-catalog-inputs"
    case catalogOutputLimit = "catalog-output-limit"
    case invalidIncludeInputs = "invalid-include-inputs"
    case includeSliceLimit = "include-slice-limit"
    case invalidBuildInputs = "invalid-build-inputs"
    case buildOutputLimit = "build-output-limit"
    case generatedComparisonLimit = "generated-comparison-limit"
    case declinedTocSlug = "declined-toc-slug"
    case emptyTocSlug = "empty-toc-slug"
    case tocOutputLimit = "toc-output-limit"
    case generatedLabelLimit = "generated-label-limit"
    case invalidGeneratedLabel = "invalid-generated-label"
    case generatedPathControls = "generated-path-controls"
    case footnoteListProjection = "footnote-list-projection"
    case workspaceLinkLimit = "workspace-link-limit"
    case workspaceDependencyLimit = "workspace-dependency-limit"
    case workspaceSelectorLimit = "workspace-selector-limit"
    case workspaceEqualityLimit = "workspace-equality-limit"
    case workspaceParagraphLimit = "workspace-paragraph-limit"
    case workspaceParagraphProjectionLimit = "workspace-paragraph-projection-limit"
    case bracedFenceInfo = "braced-fence-info"
    case unsupportedFleschWord = "unsupported-flesch-word"
    case invalidOccurrenceBounds = "invalid-occurrence-bounds"
    case replacementPairLimit = "replacement-pair-limit"
    case ambiguousReplacementTerms = "ambiguous-replacement-terms"
    case documentAnchorLimit = "document-anchor-limit"
    case missingNamedTokenizer = "missing-named-tokenizer"
    case negativeTokenizerCount = "negative-tokenizer-count"
    case requiredHeadingPatternLimit = "required-heading-pattern-limit"
    case invalidRequiredHeadingSyntax = "invalid-required-heading-syntax"
    case footnoteParagraphProjection = "footnote-paragraph-projection"
    case missingListMarkerSpelling = "missing-list-marker-spelling"
    case missingListMarkerSeparator = "missing-list-marker-separator"
    case invalidMarkdownlintHeadingPattern = "invalid-markdownlint-heading-pattern"
    case unsupportedMarkdownlintHeadingRegex = "unsupported-markdownlint-heading-regex"
    case unpairedHeadingLoop = "unpaired-heading-loop"
    case invalidFrontmatterPayload = "invalid-frontmatter-payload"
    case tabIndentedYamlKey = "tab-indented-yaml-key"
    case invalidTomlHeader = "invalid-toml-header"
    case unsupportedFrontmatterLine = "unsupported-frontmatter-line"
    case unsupportedFrontmatterConstruct = "unsupported-frontmatter-construct"
    case tomlMultilineString = "toml-multiline-string"
    case escapedMetadataKey = "escaped-metadata-key"
    case unclosedMetadataKey = "unclosed-metadata-key"
    case complexMetadataKey = "complex-metadata-key"
    case emptyMetadataKey = "empty-metadata-key"
    case metadataKeyDelimiter = "metadata-key-delimiter"
    case emptyDottedMetadataKey = "empty-dotted-metadata-key"
    case foreignMarkdownlintGrammar = "foreign-markdownlint-grammar"
    case foreignCodeGrammar = "foreign-code-grammar"
    case missingMetricLexicon = "missing-metric-lexicon"
    case schemaValidationStopped = "schema-validation-stopped"
    case missingCatalogParse = "missing-catalog-parse"
    case missingCatalogTitle = "missing-catalog-title"
    case missingIncludeParse = "missing-include-parse"
    case missingBuildParse = "missing-build-parse"
    case staleBuildInput = "stale-build-input"
    case missingBuildOutput = "missing-build-output"
    case missingWorkspaceFrontmatter = "missing-workspace-frontmatter"
    case unsupportedWorkspaceMetadata = "unsupported-workspace-metadata"
    case workspaceDerivedLimit = "workspace-derived-limit"
    case unknownWorkspaceTarget = "unknown-workspace-target"
    case missingTargetAnchors = "missing-target-anchors"
    case declinedTargetSlug = "declined-target-slug"
    case uncheckedLinkReceipt = "unchecked-link-receipt"
    case unknownLinkOutcome = "unknown-link-outcome"

    var template: LintMessageTemplate {
        let texts: (String, String) = switch self {
        case .metricBlockLimit: ("Metric block allowance reached.", "Grenze für Metrikblöcke erreicht.")
        case .metricProjectionLimit: ("Combined metric projection allowance reached.", "Gemeinsame Grenze für Metrikprojektionen erreicht.")
        case .metricBodyBlockLimit: ("Metric body-block allowance reached.", "Grenze für Metrik-Inhaltsblöcke erreicht.")
        case .emptyFilenameStem: ("Filename heading needs a nonempty filename stem.", "Für die Dateinamenüberschrift wird ein nicht leerer Dateinamenstamm benötigt.")
        case .unknownInlineHeadingFormat: ("Unknown inline heading formatting kind.", "Unbekannte Art der Inline-Überschriftenformatierung.")
        case .headingParagraphProjectionLimit: ("Heading-like paragraph projection limit reached.", "Projektionsgrenze für überschriftenähnliche Absätze erreicht.")
        case .headingCapitalizationLimit: ("Heading capitalization exceeds 1000000 decoded bytes.", "Die Großschreibung von Überschriften überschreitet 1000000 decodierte Bytes.")
        case .invalidRelativeDirectory: ("Expected a normalized relative directory or .", "Ein normalisiertes relatives Verzeichnis oder . wird erwartet.")
        case .invalidExtensionSuffix: ("Extensions must be nonempty suffixes without dots or slashes.", "Dateiendungen müssen nicht leere Suffixe ohne Punkte oder Schrägstriche sein.")
        case .emptyArticles: ("Articles must be nonempty.", "Artikel dürfen nicht leer sein.")
        case .projectOptionListLimit: ("Project option list exceeds 256 entries or 16384 bytes.", "Die Projektoptionsliste überschreitet 256 Einträge oder 16384 Bytes.")
        case .unsupportedLinkSpelling: ("Unsupported link spelling or destination over 4096 bytes.", "Nicht unterstützte Linkschreibweise oder Linkziel über 4096 Bytes.")
        case .linkEscapesRoot: ("Relative link escapes the workspace root.", "Der relative Link verlässt die Workspace-Wurzel.")
        case .emptyWorkspaceLinkKey: ("Link does not identify a nonempty workspace key.", "Der Link bezeichnet keinen nicht leeren Workspace-Schlüssel.")
        case .malformedLocalPercentEncoding: ("Malformed percent encoding in a local destination.", "Fehlerhafte Prozentcodierung in einem lokalen Linkziel.")
        case .encodedPathSeparator: ("Encoded path separators are unsupported.", "Codierte Pfadtrenner werden nicht unterstützt.")
        case .invalidLocalDestination: ("Invalid UTF-8 or control character in a local destination.", "Ungültiges UTF-8 oder Steuerzeichen in einem lokalen Linkziel.")
        case .invalidMetadataPointer: ("Invalid metadata JSON Pointer selector.", "Ungültiger JSON-Pointer-Selektor für Metadaten.")
        case .foreignMetricGrammar: ("Foreign grammar is outside the native metric profile.", "Die fremde Grammatik liegt außerhalb des nativen Metrikprofils.")
        case .duplicateMetadataDefault: ("Duplicate or root metadata default.", "Doppelter Metadaten-Standardwert oder Standardwert für die Metadatenwurzel.")
        case .requiredMetadataRoot: ("A required field cannot be the metadata root.", "Ein Pflichtfeld darf nicht die Metadatenwurzel sein.")
        case .titleTimestampMetadataRoot: ("A title/timestamp field cannot be the metadata root.", "Ein Titel- oder Zeitstempelfeld darf nicht die Metadatenwurzel sein.")
        case .missingHostTitleTimestamp: ("A nonempty host title/timestamp is required.", "Ein nicht leerer Titel oder Zeitstempel des Hosts wird benötigt.")
        case .nonStringAliases: ("Aliases must be strings.", "Aliase müssen Zeichenketten sein.")
        case .invalidAliasType: ("Aliases must be a string or string array.", "Aliase müssen eine Zeichenkette oder ein Zeichenkettenarray sein.")
        case .nonStringTags: ("Tags must be strings.", "Tags müssen Zeichenketten sein.")
        case .invalidTagType: ("Tags must be a string or string array.", "Tags müssen eine Zeichenkette oder ein Zeichenkettenarray sein.")
        case .metricPatternLimit: ("At most 256 metric patterns and 16384 combined UTF-8 bytes are supported.", "Höchstens 256 Metrikmuster und insgesamt 16384 UTF-8-Bytes werden unterstützt.")
        case .invalidMetricPatterns: ("Metric patterns must be nonempty, free of NUL and unique under the configured case policy.", "Metrikmuster müssen nicht leer, frei von NUL und gemäß der konfigurierten Groß-/Kleinschreibung eindeutig sein.")
        case .metricMatchLimit: ("Metric match allowance reached.", "Treffergrenze für Metriken erreicht.")
        case .metricWorkLimit: ("Metric work allowance reached.", "Arbeitsgrenze für Metriken erreicht.")
        case .unsupportedMetricGlob: ("Metric globs support only literals, * and ?; at most 256 bytes.", "Metrik-Globs unterstützen nur Literale, * und ?; höchstens 256 Bytes.")
        case .foreignLinkGrammar: ("Foreign grammar is outside the native link/reference source profile.", "Die fremde Grammatik liegt außerhalb des nativen Link-/Referenzprofils.")
        case .emptyFootnoteReferenceRange: ("Footnote punctuation checks require nonempty reference source ranges.", "Fußnoten-Interpunktionsprüfungen benötigen nicht leere Quellbereiche der Referenzen.")
        case .footnoteQuoteProjection: ("Quote prefix checks inside footnote definitions need projected container columns.", "Zitatpräfix-Prüfungen in Fußnotendefinitionen benötigen projizierte Containerspalten.")
        case .generatedRegionLimit: ("Document generated regions exceed 1000 entries.", "Die erzeugten Dokumentbereiche überschreiten 1000 Einträge.")
        case .generatedRegionInputLimit: ("Generated region inputs exceed 10000 entries.", "Die Eingaben erzeugter Bereiche überschreiten 10000 Einträge.")
        case .generatedMarkerProjectionLimit: ("Generated marker HTML projection exceeds 1000000 bytes.", "Die HTML-Projektion erzeugter Marker überschreitet 1000000 Bytes.")
        case .generatedMarkerCommentLimit: ("Generated marker comment limit reached.", "Kommentargrenze für erzeugte Marker erreicht.")
        case .nestedTocMarkers: ("Nested native TOC markers.", "Verschachtelte native Inhaltsverzeichnis-Marker.")
        case .unopenedTocMarker: ("Native TOC closing marker has no opening marker.", "Der schließende native Inhaltsverzeichnis-Marker hat keinen öffnenden Marker.")
        case .unclosedTocMarker: ("Native TOC opening marker has no closing marker.", "Der öffnende native Inhaltsverzeichnis-Marker hat keinen schließenden Marker.")
        case .foreignTableGrammar: ("Foreign grammar is outside the native table/footnote source profile.", "Die fremde Grammatik liegt außerhalb des nativen Tabellen-/Fußnotenprofils.")
        case .metricTextProjectionLimit: ("Metric projection exceeds its byte/scalar budget.", "Die Metrikprojektion überschreitet ihr Byte-/Skalarbudget.")
        case .metricRawProjectionLimit: ("Raw metric projection exceeds its byte budget.", "Die rohe Metrikprojektion überschreitet ihr Bytebudget.")
        case .missingMetricProvenance: ("Metric text needs source-ordered scalar provenance.", "Metriktext benötigt nach Quellposition geordnete Herkunftsangaben für Skalare.")
        case .missingCalloutType: ("Callout payload has no type string.", "Die Callout-Nutzdaten enthalten keine Typzeichenkette.")
        case .unknownDisplayMathFormat: ("Unknown display-math payload format.", "Unbekanntes Nutzdatenformat für abgesetzte Mathematik.")
        case .duplicateMetadataPriority: ("Duplicate metadata key-order priority.", "Doppelte Priorität in der Reihenfolge von Metadatenschlüsseln.")
        case .nonScalarArrayOrder: ("Array order requires scalar elements; select fields explicitly for mixed data.", "Die Array-Sortierung benötigt skalare Elemente; bei gemischten Daten Felder ausdrücklich auswählen.")
        case .tomlBlockArray: ("TOML has no block-array style.", "TOML hat keinen Blockarray-Stil.")
        case .missingNavigationEntries: ("Navigation entries were not supplied.", "Navigationseinträge wurden nicht übergeben.")
        case .nonDistinctWorkspaceSelectors: ("Workspace uniqueness selectors must identify distinct fields.", "Workspace-Eindeutigkeitsselektoren müssen unterschiedliche Felder bezeichnen.")
        case .workspaceSelectorRoot: ("Workspace uniqueness requires a field, not the metadata root.", "Workspace-Eindeutigkeit benötigt ein Feld statt der Metadatenwurzel.")
        case .foreignMetadataGrammar: ("Foreign grammar is outside the native metadata profile.", "Die fremde Grammatik liegt außerhalb des nativen Metadatenprofils.")
        case .invalidTocLevels: ("TOC minimum level exceeds maximum level.", "Die minimale Inhaltsverzeichnisebene überschreitet die maximale Ebene.")
        case .generatedBodyLimit: ("Generated body exceeds 1000000 source bytes.", "Der erzeugte Inhalt überschreitet 1000000 Quellbytes.")
        case .unexpectedTocInputs: ("TOC regions have no external inputs or output receipt.", "Inhaltsverzeichnisbereiche haben keine externen Eingaben oder Ausgabebelege.")
        case .repeatedGeneratedInput: ("Generated region repeats an input key.", "Ein erzeugter Bereich wiederholt einen Eingabeschlüssel.")
        case .generatedInputVisitLimit: ("Generated rule exceeds 100000 input visits.", "Die Erzeugungsregel überschreitet 100000 Eingabebesuche.")
        case .invalidCatalogInputs: ("Catalog regions take document keys only.", "Katalogbereiche akzeptieren nur Dokumentschlüssel.")
        case .catalogOutputLimit: ("Catalog output exceeds 1000000 bytes.", "Die Katalogausgabe überschreitet 1000000 Bytes.")
        case .invalidIncludeInputs: ("Include regions need exactly one current source input.", "Include-Bereiche benötigen genau eine aktuelle Quelleingabe.")
        case .includeSliceLimit: ("Included source slice exceeds 1000000 bytes.", "Der eingebundene Quellausschnitt überschreitet 1000000 Bytes.")
        case .invalidBuildInputs: ("Build regions require output and exact identities for every declared input.", "Build-Bereiche benötigen eine Ausgabe und genaue Identitäten für jede deklarierte Eingabe.")
        case .buildOutputLimit: ("Build output exceeds 1000000 bytes.", "Die Build-Ausgabe überschreitet 1000000 Bytes.")
        case .generatedComparisonLimit: ("Generated comparison exceeds 16 MiB per rule and document.", "Der Vergleich erzeugter Inhalte überschreitet 16 MiB je Regel und Dokument.")
        case .declinedTocSlug: ("TOC slug policy declined a heading.", "Die Inhaltsverzeichnis-Slug-Strategie hat eine Überschrift abgelehnt.")
        case .emptyTocSlug: ("TOC heading has no nonempty slug.", "Die Inhaltsverzeichnisüberschrift hat keinen nicht leeren Slug.")
        case .tocOutputLimit: ("TOC output exceeds 100000 entries or 1000000 bytes.", "Die Inhaltsverzeichnisausgabe überschreitet 100000 Einträge oder 1000000 Bytes.")
        case .generatedLabelLimit: ("Generated label exceeds 16384 bytes.", "Die erzeugte Beschriftung überschreitet 16384 Bytes.")
        case .invalidGeneratedLabel: ("Generated label is empty or contains controls.", "Die erzeugte Beschriftung ist leer oder enthält Steuerzeichen.")
        case .generatedPathControls: ("Generated paths cannot contain controls.", "Erzeugte Pfade dürfen keine Steuerzeichen enthalten.")
        case .footnoteListProjection: ("List indentation and boundary checks inside footnote definitions need projected container columns.", "Listeneinrückungs- und Grenzprüfungen in Fußnotendefinitionen benötigen projizierte Containerspalten.")
        case .workspaceLinkLimit: ("Workspace link index exceeds 100000 entries.", "Der Workspace-Linkindex überschreitet 100000 Einträge.")
        case .workspaceDependencyLimit: ("Workspace dependency index exceeds 100000 edges.", "Der Workspace-Abhängigkeitsindex überschreitet 100000 Kanten.")
        case .workspaceSelectorLimit: ("Workspace metadata selector index exceeds 256 fields.", "Der Workspace-Metadatenselektorindex überschreitet 256 Felder.")
        case .workspaceEqualityLimit: ("Workspace metadata equality index exceeds 1000000 bytes per field.", "Der Workspace-Metadatenvergleichsindex überschreitet 1000000 Bytes je Feld.")
        case .workspaceParagraphLimit: ("Workspace paragraph index exceeds 100000 paragraphs.", "Der Workspace-Absatzindex überschreitet 100000 Absätze.")
        case .workspaceParagraphProjectionLimit: ("Workspace paragraph projection exceeds 1000000 bytes.", "Die Workspace-Absatzprojektion überschreitet 1000000 Bytes.")
        case .bracedFenceInfo: ("Braced code-fence info is a foreign attribute/chunk grammar, not a native language word.", "Codezaun-Info in geschweiften Klammern ist eine fremde Attribut-/Chunk-Grammatik statt eines nativen Sprachworts.")
        case .unsupportedFleschWord: ("English Flesch syllable estimates support ASCII alphabetic words only.", "Englische Flesch-Silbenschätzungen unterstützen nur Wörter aus ASCII-Buchstaben.")
        case .invalidOccurrenceBounds: ("Occurrence minimum exceeds maximum.", "Das Vorkommensminimum überschreitet das Maximum.")
        case .replacementPairLimit: ("Replacement-pair allowance reached.", "Grenze für Ersetzungspaare erreicht.")
        case .ambiguousReplacementTerms: ("Replacement terms must be nonempty and unambiguous.", "Ersetzungsbegriffe müssen nicht leer und eindeutig sein.")
        case .documentAnchorLimit: ("Document anchor index exceeds 100000 entries or 1000000 bytes.", "Der Dokument-Ankerindex überschreitet 100000 Einträge oder 1000000 Bytes.")
        case .missingNamedTokenizer: ("Token budget requires a named host tokenizer.", "Das Tokenbudget benötigt einen benannten Host-Tokenizer.")
        case .negativeTokenizerCount: ("The host tokenizer returned a negative count.", "Der Host-Tokenizer hat eine negative Anzahl zurückgegeben.")
        case .requiredHeadingPatternLimit: ("Required heading pattern allowance reached.", "Mustergrenze für erforderliche Überschriften erreicht.")
        case .invalidRequiredHeadingSyntax: ("Required headings use # Title syntax, * or +.", "Erforderliche Überschriften verwenden die Syntax # Title, * oder +.")
        case .footnoteParagraphProjection: ("Paragraph indentation in footnotes needs projected container columns.", "Absatzeinrückung in Fußnoten benötigt projizierte Containerspalten.")
        case .missingListMarkerSpelling: ("Paragraph indentation needs an original list marker spelling.", "Absatzeinrückung benötigt die ursprüngliche Schreibweise des Listenmarkers.")
        case .missingListMarkerSeparator: ("Paragraph indentation needs a list marker separator.", "Absatzeinrückung benötigt einen Listenmarker-Trenner.")
        case .invalidMarkdownlintHeadingPattern: ("Invalid markdownlint heading pattern.", "Ungültiges markdownlint-Überschriftenmuster.")
        case .unsupportedMarkdownlintHeadingRegex: ("Unsupported markdownlint heading regular expression.", "Nicht unterstützter regulärer Ausdruck für markdownlint-Überschriften.")
        case .unpairedHeadingLoop: ("Heading loop markers must be paired.", "Überschriften-Schleifenmarker müssen paarweise auftreten.")
        case .invalidFrontmatterPayload: ("invalid front-matter payload", "ungültige Frontmatter-Nutzdaten")
        case .tabIndentedYamlKey: ("tab-indented YAML key", "mit Tab eingerückter YAML-Schlüssel")
        case .invalidTomlHeader: ("TOML array table or malformed header", "TOML-Arraytabelle oder fehlerhafter Header")
        case .unsupportedFrontmatterLine: ("front-matter line outside the mapping subset", "Frontmatter-Zeile außerhalb der unterstützten Mapping-Teilmenge")
        case .unsupportedFrontmatterConstruct: ("front-matter flow map, alias, anchor or tag", "Frontmatter-Flow-Mapping, Alias, Anker oder Tag")
        case .tomlMultilineString: ("TOML multiline string", "mehrzeilige TOML-Zeichenkette")
        case .escapedMetadataKey: ("escaped metadata key outside the portable subset", "maskierter Metadatenschlüssel außerhalb der portablen Teilmenge")
        case .unclosedMetadataKey: ("unclosed quoted metadata key", "nicht geschlossener zitierter Metadatenschlüssel")
        case .complexMetadataKey: ("complex metadata key", "komplexer Metadatenschlüssel")
        case .emptyMetadataKey: ("empty metadata key", "leerer Metadatenschlüssel")
        case .metadataKeyDelimiter: ("metadata key delimiter", "Metadatenschlüssel-Trenner")
        case .emptyDottedMetadataKey: ("empty dotted metadata key", "leerer punktgetrennter Metadatenschlüssel")
        case .foreignMarkdownlintGrammar: ("Foreign grammar {grammar} is outside the markdownlint compatibility profile.", "Die fremde Grammatik {grammar} liegt außerhalb des markdownlint-Kompatibilitätsprofils.")
        case .foreignCodeGrammar: ("Foreign grammar {grammar} is outside the native code/HTML/extension rule profile.", "Die fremde Grammatik {grammar} liegt außerhalb des nativen Code-/HTML-/Erweiterungsprofils.")
        case .missingMetricLexicon: ("Missing named metric lexicon: {name}", "Benanntes Metriklexikon fehlt: {name}")
        case .schemaValidationStopped: ("Native schema validation stopped: {status}", "Native Schemavalidierung angehalten: {status}")
        case .missingCatalogParse: ("Catalog input parse was not supplied: {document}", "Der Parse der Katalogeingabe wurde nicht übergeben: {document}")
        case .missingCatalogTitle: ("Catalog input has no top-level title outside generated regions: {document}", "Die Katalogeingabe hat keinen Titel auf oberster Ebene außerhalb erzeugter Bereiche: {document}")
        case .missingIncludeParse: ("Include input parse was not supplied: {document}", "Der Parse der Include-Eingabe wurde nicht übergeben: {document}")
        case .missingBuildParse: ("Build input parse was not supplied: {document}", "Der Parse der Build-Eingabe wurde nicht übergeben: {document}")
        case .staleBuildInput: ("Build receipt input is stale: {document}", "Die Eingabe des Build-Belegs ist veraltet: {document}")
        case .missingBuildOutput: ("Build output bytes were not supplied: {document}", "Die Bytes der Build-Ausgabe wurden nicht übergeben: {document}")
        case .missingWorkspaceFrontmatter: ("A workspace metadata target lacks frontmatter context: {document}", "Einem Workspace-Metadatenziel fehlt der Frontmatter-Kontext: {document}")
        case .unsupportedWorkspaceMetadata: ("Unsupported workspace metadata: {document}", "Nicht unterstützte Workspace-Metadaten: {document}")
        case .workspaceDerivedLimit: ("Workspace derived indexes exceed 100000 entries or 16 MiB.", "Abgeleitete Workspace-Indizes überschreiten 100000 Einträge oder 16 MiB.")
        case .unknownWorkspaceTarget: ("Unknown or unavailable target: {document}", "Unbekanntes oder nicht verfügbares Ziel: {document}")
        case .missingTargetAnchors: ("Target anchors were not supplied: {document}", "Zielanker wurden nicht übergeben: {document}")
        case .declinedTargetSlug: ("Slug policy declined a target heading: {policy}", "Die Slug-Strategie hat eine Zielüberschrift abgelehnt: {policy}")
        case .uncheckedLinkReceipt: ("Missing or unchecked HTTP(S) receipt: {destination}", "Fehlendes oder ungeprüftes HTTP(S)-Prüfergebnis: {destination}")
        case .unknownLinkOutcome: ("Unknown HTTP(S) receipt outcome: {outcome}", "Unbekanntes HTTP(S)-Prüfergebnis: {outcome}")
        }
        return LintMessageTemplate("gmsetzer.lint.skip.unsupported." + rawValue, english: texts.0, german: texts.1)
    }
}

extension LintMessages {
    static let unsupportedTemplates = LintUnsupportedCode.allCases.map(\.template)
    static let skipReasonTemplates: [LintMessageTemplate] = [
        ("missing-requirement", "Erforderliche Eingabe fehlt: {detail}."),
        ("missing-extension", "Parser-Erweiterung fehlt: {detail}."),
        ("workspace-scope", "Für diesen Regelbereich wird ein Workspace benötigt: {detail}."),
        ("unknown-rule", "Unbekannte Regel. {detail}"),
        ("unsupported-syntax", "Nicht unterstützte Syntax: {detail}"),
        ("incomplete-run", "Die Unterdrückungsprüfung wurde wegen eines unvollständigen Laufs zurückgestellt: {detail}."),
    ].map { LintMessageTemplate("gmsetzer.lint.skip.reason." + $0.0, english: "{detail}", german: $0.1) }
    static let skipTemplatesByKey = Dictionary(uniqueKeysWithValues:
        (unsupportedTemplates + skipReasonTemplates).map { ($0.key, $0) })

    static func skipMessage(reason: LintSkipReason, detail: String) -> DiagnosticMessage {
        DiagnosticMessage("gmsetzer.lint.skip.reason." + reason.rawValue,
            arguments: ["detail": .string(detail)], defaultText: detail)
    }
}
