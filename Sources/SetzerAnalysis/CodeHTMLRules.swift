import SetzerSyntax

extension LintRuleID {
    public static let blankLinesAroundFences = Self("gmsetzer.lint.blank-lines-around-fences")!
    public static let blankLinesAroundMath = Self("gmsetzer.lint.blank-lines-around-math")!
    public static let calloutType = Self("gmsetzer.lint.callout-type")!
    public static let codeBlockStyle = Self("gmsetzer.lint.code-block-style")!
    public static let codeFenceMarker = Self("gmsetzer.lint.code-fence-marker")!
    public static let fencedCodeLanguage = Self("gmsetzer.lint.fenced-code-language")!
    public static let flavorCompatibility = Self("gmsetzer.lint.flavor-compatibility")!
    public static let inlineHTML = Self("gmsetzer.lint.inline-html")!
    public static let markdownInHTML = Self("gmsetzer.lint.markdown-in-html")!
    public static let mathBlockDelimiterLines = Self("gmsetzer.lint.math-block-delimiter-lines")!
    public static let nestedCodeFence = Self("gmsetzer.lint.nested-code-fence")!
    public static let shellPromptWithoutOutput = Self("gmsetzer.lint.shell-prompt-without-output")!
    public static let spaceInCodeSpan = Self("gmsetzer.lint.space-in-code-span")!
    public static let tocDirectiveLiteral = Self("gmsetzer.lint.toc-directive-literal")!
    public static let unclosedCodeFence = Self("gmsetzer.lint.unclosed-code-fence")!
}

extension RecommendedRule {
    static let calloutTypes = ["note", "abstract", "summary", "tldr", "info", "todo", "tip", "hint", "important", "success", "check", "done", "question", "help", "faq", "warning", "caution", "attention", "failure", "fail", "missing", "danger", "error", "bug", "example", "quote", "cite"]
    static let codeHTML: [any LintRule] = [
        Self(id: .shellPromptWithoutOutput, name: ("Shell prompts without output", "Shell-Eingabezeichen ohne Ausgabe"),
             explanation: ("When every nonblank code-block line starts with a dollar prompt and whitespace, report each prompt. Any other nonblank line counts as output; no command is executed and the language label is not guessed.",
                           "Beginnt jede nichtleere Codeblockzeile mit Dollar-Eingabezeichen und Leerraum, wird jedes Eingabezeichen gemeldet. Jede andere nichtleere Zeile gilt als Ausgabe; kein Befehl wird ausgeführt und keine Sprache erraten."),
             finding: ("Shell prompt is unnecessary in a block without output.", "Shell-Eingabezeichen ist in einem Block ohne Ausgabe unnötig."), category: .code, tags: ["code"], foreign: ("MD014", "commands-show-output"), fixes: .reviewRequired),
        Self(id: .blankLinesAroundFences, name: ("Blank lines around code fences", "Leerzeilen um Codezäune"),
             explanation: ("Require blank lines at sibling boundaries around parsed fenced code. Parent/document edges and selected front matter are exempt.",
                           "Verlangt Leerzeilen an Geschwistergrenzen um erkannte eingezäunte Codeblöcke. Eltern-/Dokumentränder und ausgewähltes Front Matter sind ausgenommen."),
             finding: ("Missing blank line at the code-fence boundary.", "Leerzeile an der Codezaungrenze fehlt."), category: .whitespace, tags: ["blank_lines", "code"], foreign: ("MD031", "blanks-around-fences"),
             options: [("list_items", .boolean, .boolean(true), "Check fences in list items too.", "Auch Codezäune in Listenelementen prüfen.")]),
        Self(id: .inlineHTML, name: ("Raw HTML policy", "Regeln für rohes HTML"),
             explanation: ("Report parsed opening HTML elements outside allowed sets. Names ignore ASCII case; table-specific allowances apply only inside parsed tables. Comments, attributes and raw-text bodies are protected.",
                           "Meldet erkannte öffnende HTML-Elemente außerhalb der erlaubten Mengen. ASCII-Groß-/Kleinschreibung wird ignoriert; Tabellenausnahmen gelten nur in erkannten Tabellen. Kommentare, Attribute und Rohtextinhalte sind geschützt."),
             finding: ("Raw HTML element {element} is not allowed here.", "Rohes HTML-Element {element} ist hier nicht erlaubt."), category: .code, tags: ["html"], foreign: ("MD033", "no-inline-html"),
             options: [("allowed_elements", .stringList, .array([]), "HTML element names allowed everywhere.", "Überall erlaubte HTML-Elementnamen."),
                       ("table_allowed_elements", .stringList, .array([]), "Additional names allowed in parsed tables.", "Zusätzlich in erkannten Tabellen erlaubte Namen.")]),
        Self(id: .spaceInCodeSpan, name: ("Spaces inside code spans", "Leerzeichen innerhalb von Code-Spannen"),
             explanation: ("Report excess ASCII edge spaces in parsed code spans. One space on both sides and all-space content are preserved. Corrections can change visible code and need review.",
                           "Meldet überzählige ASCII-Leerzeichen am Rand erkannter Code-Spannen. Ein Leerzeichen auf beiden Seiten und vollständig leerer Inhalt bleiben erhalten. Korrekturen können sichtbaren Code ändern und müssen geprüft werden."),
             finding: ("Unnecessary edge spaces in the code span.", "Unnötige Leerzeichen am Rand der Code-Spanne."), category: .whitespace, tags: ["code", "whitespace"], foreign: ("MD038", "no-space-in-code"), fixes: .reviewRequired),
        Self(id: .fencedCodeLanguage, name: ("Fenced code language", "Sprache eingezäunten Codes"),
             explanation: ("Fenced code needs a language from the optional case-sensitive allowed set. language_only disallows additional info words; surrounding info whitespace is ignored. A missing language gets a correction only when default_language is explicitly configured and valid.",
                           "Eingezäunter Code benötigt eine Sprache aus der optionalen Menge mit genauer Groß-/Kleinschreibung. language_only verbietet zusätzliche Info-Wörter; äußerer Leerraum wird ignoriert. Für fehlende Sprachen wird nur bei ausdrücklich eingestelltem gültigem default_language eine Korrektur angeboten."),
             finding: ("Missing or disallowed fenced-code language/info string.", "Fehlende oder nicht erlaubte Sprache/Info-Zeichenfolge am Codezaun."), category: .code, tags: ["code", "language"], foreign: ("MD040", "fenced-code-language"),
             options: [("allowed_languages", .stringList, .array([]), "Allowed language names; empty allows all.", "Erlaubte Sprachnamen; leer erlaubt alle."),
                       ("language_only", .boolean, .boolean(false), "Require only a language word in the info string.", "Nur ein Sprachwort in der Info-Zeichenfolge verlangen."),
                       ("default_language", .string, .string(""), "Explicit language for missing-language proposals; empty offers no fix. Native-only option, not a markdownlint alias.", "Ausdrückliche Sprache für Korrekturvorschläge bei fehlender Sprache; leer bietet keine Korrektur. Native Option, kein markdownlint-Alias.")], fixes: .reviewRequired),
        Self(id: .codeBlockStyle, name: ("Code block style", "Codeblockstil"),
             explanation: ("Code blocks use fences, indentation or the style of the first parsed code block. Opaque extension blocks do not establish the style.",
                           "Codeblöcke verwenden Zäune, Einrückung oder den Stil des ersten erkannten Codeblocks. Undurchsichtige Erweiterungsblöcke legen den Stil nicht fest."),
             finding: ("Expected code block style {expected}; found {actual}.", "Codeblockstil {expected} erwartet; {actual} gefunden."), category: .consistency, tags: ["code"], foreign: ("MD046", "code-block-style"),
             options: [("style", .choice(["consistent", "fenced", "indented"]), .string("consistent"), "Required code block style.", "Verlangter Codeblockstil.")]),
        Self(id: .codeFenceMarker, name: ("Code fence marker", "Codezaunmarker"),
             explanation: ("Fences use backticks, tildes or the first fence marker. Paired corrections retain source prefixes and use a longer delimiter when needed to protect body fences; unsafe info strings get no proposal.",
                           "Codezäune verwenden Backticks, Tilden oder den ersten Zaunmarker. Gekoppelte Korrekturen erhalten Quellpräfixe und verlängern Marker bei Bedarf zum Schutz innerer Zäune; unsichere Info-Zeichenfolgen erhalten keinen Vorschlag."),
             finding: ("Expected code fence marker {expected}; found {actual}.", "Codezaunmarker {expected} erwartet; {actual} gefunden."), category: .consistency, tags: ["code"], foreign: ("MD048", "code-fence-style"),
             options: [("style", .choice(["consistent", "backtick", "tilde"]), .string("consistent"), "Required fence marker.", "Verlangter Zaunmarker.")], fixes: .reviewRequired),
        Self(id: .unclosedCodeFence, name: ("Unclosed code fence", "Nicht geschlossener Codezaun"),
             explanation: ("Every parsed fenced code block has an explicit closing fence, including at a parent boundary. CommonMark permits implicit closure; this opt-in check does not alter parsing.",
                           "Jeder erkannte eingezäunte Codeblock hat einen ausdrücklichen schließenden Zaun, auch an einer Elterngrenze. CommonMark erlaubt implizites Schließen; diese optionale Prüfung ändert die Erkennung nicht."),
             finding: ("Code fence has no explicit closing delimiter.", "Codezaun hat keinen ausdrücklichen schließenden Marker."), category: .code, tags: ["code"]),
        Self(id: .nestedCodeFence, name: ("Potential nested code fence", "Möglicher verschachtelter Codezaun"),
             explanation: ("Report a body line that looks like an inner opener with info, using the outer marker at least as many times within the three-column fence indentation limit. Tab-ambiguous candidates are excluded. Its later closing line could terminate the outer block early; intent is not guessed.",
                           "Meldet eine Inhaltszeile, die wie ein innerer Anfang mit Info und mindestens gleich vielen äußeren Markern innerhalb der Drei-Spalten-Grenze für Zäune aussieht. Bei unklarer Tab-Einrückung wird nicht gewarnt. Deren spätere Schlusszeile könnte den äußeren Block vorzeitig beenden; die Absicht wird nicht erraten."),
             finding: ("Possible inner fence can terminate the enclosing block early.", "Möglicher innerer Zaun kann den umgebenden Block vorzeitig beenden."), category: .code, tags: ["code"]),
        Self(id: .markdownInHTML, name: ("Markdown inside HTML blocks", "Markdown in HTML-Blöcken"),
             explanation: ("Conservatively report standalone Markdown-looking content lines in parsed non-raw-text HTML blocks, where Markdown renders literally. Tags, attributes, comments and script/style/pre bodies are excluded; no second Markdown parse is performed.",
                           "Meldet vorsichtig eigenständige Markdown-ähnliche Inhaltszeilen in erkannten HTML-Blöcken ohne Rohtext, wo Markdown wörtlich erscheint. Tags, Attribute, Kommentare und Script-/Style-/Pre-Inhalte sind ausgenommen; es erfolgt keine zweite Markdown-Erkennung."),
             finding: ("Markdown-looking text renders literally inside this HTML block.", "Markdown-ähnlicher Text erscheint in diesem HTML-Block wörtlich."), category: .code, tags: ["html"]),
        Self(id: .tocDirectiveLiteral, name: ("Literal TOC directive", "Wörtliche Inhaltsverzeichnisanweisung"),
             explanation: ("Report a configured standalone renderer-specific TOC token only when it remains literal paragraph text, outside code, HTML and resolved links. No TOC is generated.",
                           "Meldet ein eingestelltes eigenständiges rendererabhängiges Inhaltsverzeichnis-Token nur als verbleibenden wörtlichen Absatztext, außerhalb von Code, HTML und aufgelösten Links. Kein Inhaltsverzeichnis wird erzeugt."),
             finding: ("TOC directive {directive} renders as literal text.", "Inhaltsverzeichnisanweisung {directive} erscheint als wörtlicher Text."), category: .structure, tags: ["extensions"],
             options: [("directives", .stringList, .array(["[TOC]", "[[TOC]]", "[[_TOC_]]", "{:toc}"].map(LintValue.string)), "Standalone literal tokens, ignoring ASCII case.", "Eigenständige wörtliche Token ohne ASCII-Groß-/Kleinschreibung.")]),
        Self(id: .calloutType, name: ("Callout type", "Callout-Typ"),
             explanation: ("Parsed callout types must belong to the configured set, ignoring ASCII case. Built-in styles and aliases are accepted by default; unknown callouts remain valid parser syntax.",
                           "Erkannte Callout-Typen gehören zur eingestellten Menge ohne ASCII-Groß-/Kleinschreibung. Eingebaute Stile und Aliase sind standardmäßig erlaubt; unbekannte Callouts bleiben gültige Syntax."),
             finding: ("Callout type {type} is not allowed.", "Callout-Typ {type} ist nicht erlaubt."), category: .consistency, tags: ["extensions", "callouts"],
             options: [("allowed_types", .stringList, .array(calloutTypes.map(LintValue.string)), "Allowed parsed callout names, including aliases.", "Erlaubte erkannte Callout-Namen einschließlich Aliasnamen.")], extensions: ["callouts"]),
        Self(id: .blankLinesAroundMath, name: ("Blank lines around math", "Leerzeilen um Mathematik"),
             explanation: ("Parsed display/fenced math blocks need blank lines at sibling boundaries; document/parent edges and selected front matter are exempt. TeX contents stay opaque.",
                           "Erkannte Anzeige-/eingezäunte Mathematikblöcke benötigen Leerzeilen an Geschwistergrenzen; Dokument-/Elternränder und ausgewähltes Front Matter sind ausgenommen. TeX-Inhalte bleiben undurchsichtig."),
             finding: ("Missing blank line at the math-block boundary.", "Leerzeile an der Mathematikblockgrenze fehlt."), category: .whitespace, tags: ["math", "blank_lines"], extensions: ["math"]),
        Self(id: .mathBlockDelimiterLines, name: ("Math delimiter lines", "Mathematik-Markerzeilen"),
             explanation: ("Parsed single-line dollar display blocks should put their delimiters on separate lines. Inline and fenced math are excluded; TeX is not interpreted or rewritten.",
                           "Erkannte einzeilige Dollar-Anzeigeblöcke sollen ihre Marker auf eigene Zeilen setzen. Inline- und eingezäunte Mathematik sind ausgenommen; TeX wird nicht interpretiert oder umgeschrieben."),
             finding: ("Display-math delimiters should be on separate lines.", "Anzeigemathematik-Marker sollen auf eigenen Zeilen stehen."), category: .consistency, tags: ["math"], extensions: ["math"]),
        Self(id: .flavorCompatibility, name: ("Target flavour compatibility", "Kompatibilität zum Zielformat"),
             explanation: ("Report parsed constructs unavailable in a declared CommonMark or GFM target, with explicit extension allowances. This checks known syntax features, not renderer fidelity; foreign grammars are reported as unsupported syntax.",
                           "Meldet erkannte Konstrukte, die ein festgelegtes CommonMark- oder GFM-Ziel ohne ausdrückliche Erweiterungsausnahmen nicht unterstützt. Prüft bekannte Syntaxmerkmale, keine Renderertreue; fremde Grammatiken werden als nicht unterstützte Syntax gemeldet."),
             finding: ("Feature {feature} is unavailable in target {target}.", "Merkmal {feature} ist im Ziel {target} nicht verfügbar."), category: .structure, tags: ["extensions"],
             options: [("target", .choice(["commonmark", "gfm"]), .string("commonmark"), "Declared target grammar.", "Festgelegte Zielgrammatik."),
                       ("allowed_extensions", .stringList, .array([]), "Additional allowed feature identifiers: table, tasklist, strikethrough, autolink, frontmatter, footnotes, math, alerts, callouts.", "Zusätzlich erlaubte Merkmalkennungen: table, tasklist, strikethrough, autolink, frontmatter, footnotes, math, alerts, callouts.")]),
    ]
    private static let codeHTMLIDs = Set(codeHTML.map { $0.descriptor.id })
    static let foreignGrammars: Set<String> = ["mdx", "jsx", "directives", "quarto", "slidev", "dataview", "obsidian-tags"]

    func codeHTML(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.codeHTMLIDs.contains(id) else { return }
        try codeHTMLPrerequisites(facts, setting)
        switch id {
        case .codeBlockStyle, .codeFenceMarker, .fencedCodeLanguage, .unclosedCodeFence, .nestedCodeFence,
             .shellPromptWithoutOutput, .blankLinesAroundFences: try codeBlocks(facts, setting, &sink)
        case .inlineHTML, .markdownInHTML: try htmlPolicy(facts, setting, &sink)
        case .spaceInCodeSpan: try codeSpanSpaces(facts, setting, &sink)
        default: try extensionBoundaries(facts, setting, &sink)
        }
    }

    func codeHTMLPrerequisites(_ facts: RecommendedFacts, _ setting: LintEffectiveRule) throws {
        let selected = Set(facts.context.extensions.map(Self.asciiLowercased)).union([Self.asciiLowercased(facts.context.dialect.identifier)])
        if let foreign = selected.intersection(Self.foreignGrammars).sorted().first {
            throw LintUnsupportedSyntax(.foreignCodeGrammar, arguments: ["grammar": .string(foreign)])
        }
        if setting.profile != .markdownlint && facts.code.foreignInfo { throw LintUnsupportedSyntax(.bracedFenceInfo) }
    }

    private func codeBlocks(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        var firstStyle: String?, firstMarker: UInt8?
        for block in setting.profile == .markdownlint ? facts.markdownlintCode.blocks : facts.code.blocks {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let actual = block.fenced ? "fenced" : "indented"
            if id == .codeBlockStyle {
                if firstStyle == nil { firstStyle = actual }
                let expected = setting.options.text("style") == "consistent" ? firstStyle! : setting.options.text("style")
                if expected != actual { try emit(SourceRange(facts.document.nodeRange(at: block.node).lowerBound, block.first.end), setting: setting, sink: &sink,
                    arguments: ["expected": .string(expected), "actual": .string(actual)]) }
                continue
            }
            if id == .shellPromptWithoutOutput {
                var prompts: [SourceRange] = [], output = false
                for line in block.content {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    var at = line.lowerBound
                    while at < line.upperBound, HeadingATX.space(source[at]) { at += 1 }
                    if at == line.upperBound { continue }
                    if at + 2 < line.upperBound, source[at] == 36, HeadingATX.space(source[at + 1]) { prompts.append(SourceRange(at, at + 2)) }
                    else { output = true; break }
                }
                if !output { for range in prompts { try emit(range, setting: setting, sink: &sink, fix: (range, [], .reviewRequired)) } }
                continue
            }
            guard let opening = block.opening else { continue }
            switch id {
            case .unclosedCodeFence:
                if block.closing == nil { try emit(opening, setting: setting, sink: &sink) }
            case .blankLinesAroundFences:
                if !setting.options.flag("list_items"), Self.hasAncestor(facts, block.node, kinds: [.listItem, .taskListItem]) { continue }
                try codeBoundaries(facts, node: block.node, first: block.first, last: block.last, sink: &sink, setting: setting)
            case .fencedCodeLanguage:
                let words = block.info.split(whereSeparator: { $0.isWhitespace }), allowed = setting.options.strings("allowed_languages")
                if words.isEmpty || (!allowed.isEmpty && !allowed.contains(String(words[0]))) || (setting.options.flag("language_only") && words.count > 1) {
                    let fallback = setting.options.text("default_language")
                    let valid = !fallback.isEmpty && fallback.utf8.allSatisfy { (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || [UInt8(43), 35, 45, 46, 95].contains($0) }
                    let proposed = words.isEmpty && valid && (allowed.isEmpty || allowed.contains(fallback))
                    try emit(SourceRange(opening.lowerBound, block.first.end), setting: setting, sink: &sink,
                             fix: proposed && fallback.utf8.count <= 4096 ? (SourceRange(opening.upperBound, block.first.end), Array(fallback.utf8), .reviewRequired) : nil)
                }
            case .codeFenceMarker:
                let actual = source[opening.lowerBound]
                if firstMarker == nil { firstMarker = actual }
                let style = setting.options.text("style"), expected: UInt8 = style == "backtick" ? 96 : style == "tilde" ? 126 : firstMarker!
                if actual != expected { try fenceMarkerFix(facts, block, expected, setting, &sink) }
            case .nestedCodeFence:
                var prefix = facts.document.nodeRange(at: block.node).lowerBound
                if prefix == 0, source.starts(with: [0xEF, 0xBB, 0xBF]) { prefix = 3 }
                let indentation = source[prefix..<opening.lowerBound]
                // Body segments already remove the opening fence's indentation.
                // Count it again for closing-fence geometry. A partly consumed
                // tab has no exact column origin here; use the conservative bound.
                let removed = indentation.allSatisfy({ $0 == 32 }) ? indentation.count : 3
                for line in block.content {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    var start = line.lowerBound
                    while start < line.upperBound, source[start] == 32 { start += 1 }
                    guard start - line.lowerBound + removed <= 3 else { continue }
                    var end = start
                    while end < line.upperBound, source[end] == source[opening.lowerBound] { end += 1 }
                    if end - start >= opening.count, source[end..<line.upperBound].contains(where: { !HeadingATX.space($0) }) {
                        try emit(SourceRange(start, end), setting: setting, sink: &sink)
                    }
                }
            default: break
            }
        }
    }

    private func fenceMarkerFix(_ facts: RecommendedFacts, _ block: LintCodeBlock, _ marker: UInt8,
                                _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, opening = block.opening!
        var width = max(3, opening.count)
        for line in block.content {
            var at = line.lowerBound
            while at < line.upperBound, HeadingATX.space(source[at]) { at += 1 }
            let start = at
            while at < line.upperBound, source[at] == marker { at += 1 }
            if source[at..<line.upperBound].allSatisfy(HeadingATX.space) { width = max(width, at - start + 1) }
        }
        let canFix = block.closing != nil && width <= 4096 && (marker != 96 || !block.info.utf8.contains(96))
        let replacement = canFix ? Array(repeating: marker, count: width) : []
        let extra = canFix ? [SuggestedEdit(range: block.closing!, expected: Array(source[block.closing!.lowerBound..<block.closing!.upperBound]), replacement: replacement)] : []
        try emit(opening, setting: setting, sink: &sink,
                 arguments: ["expected": .string(String(decoding: [marker], as: UTF8.self)), "actual": .string(String(decoding: [source[opening.lowerBound]], as: UTF8.self))],
                 fix: canFix ? (opening, replacement, .reviewRequired) : nil, additionalEdits: extra)
    }

    static func hasAncestor(_ facts: RecommendedFacts, _ node: Int, kinds: Set<NodeKind>) -> Bool {
        var at = facts.parents[node]
        while at > 0 { if kinds.contains(facts.document.nodeKind(at: at)) { return true }; at = facts.parents[at] }
        return false
    }

    func codeBoundaries(_ facts: RecommendedFacts, node index: Int, first: LintLine, last: LintLine,
                        sink: inout LintSink, setting: LintEffectiveRule) throws {
        if let previous = facts.quotes.previous[index], facts.document.nodeKind(at: previous) != NodeKind("frontmatter.block"), first.start > 0,
           !LintListFacts.blank(facts, facts.line(containing: first.start - 1)) {
            try emit(first.range, setting: setting, sink: &sink)
        }
        if facts.document.nextSibling(of: index) != nil, last.next < facts.document.source.count,
           !LintListFacts.blank(facts, facts.line(containing: last.next)) {
            try emit(last.range, setting: setting, sink: &sink)
        }
    }

    private func codeSpanSpaces(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for index in facts.nodes(.code) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let projection = LintProjection(facts.document, node: index), bytes = projection.bytes
            var width = 0
            while width < bytes.count, bytes[width] == 96 { width += 1 }
            guard width > 0, bytes.count >= width * 2 else { continue }
            let end = bytes.count - width
            var left = width, right = end
            while left < end, bytes[left] == 32 { left += 1 }
            while right > left, bytes[right - 1] == 32 { right -= 1 }
            guard left < right, !(left - width == 1 && end - right == 1),
                  !bytes[width..<end].allSatisfy({ $0 == 32 || $0 == 10 || $0 == 13 }) else { continue }
            let leading = projection.range(width, left)
            let gaps = [leading, projection.range(right, end)].filter { !$0.isEmpty }
            let replacements = gaps.map { range -> SuggestedEdit in
                let keep = (range == leading ? bytes[left] == 96 : bytes[right - 1] == 96) ? [UInt8(32)] : []
                return SuggestedEdit(range: range, expected: Array(source[range.lowerBound..<range.upperBound]), replacement: keep)
            }.filter { $0.expected != $0.replacement }
            for edit in replacements {
                let finding = edit.replacement.isEmpty ? edit.range
                    : edit.range == leading ? SourceRange(edit.range.lowerBound + 1, edit.range.upperBound)
                    : SourceRange(edit.range.lowerBound, edit.range.upperBound - 1)
                try emit(finding, setting: setting, sink: &sink, fix: (edit.range, edit.replacement, .reviewRequired),
                         additionalEdits: replacements.filter { $0.range != edit.range })
            }
        }
    }
}
