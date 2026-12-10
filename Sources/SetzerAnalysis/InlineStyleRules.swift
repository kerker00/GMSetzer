import SetzerSyntax

extension LintRuleID {
    public static let ambiguousEmphasis = Self("gmsetzer.lint.ambiguous-emphasis")!
    public static let blankLineInBlockquote = Self("gmsetzer.lint.blank-line-in-blockquote")!
    public static let blankLinesAroundBlockquotes = Self("gmsetzer.lint.blank-lines-around-blockquotes")!
    public static let blankLinesAroundThematicBreaks = Self("gmsetzer.lint.blank-lines-around-thematic-breaks")!
    public static let blockquoteIndentation = Self("gmsetzer.lint.blockquote-indentation")!
    public static let blockquoteLazyContinuation = Self("gmsetzer.lint.blockquote-lazy-continuation")!
    public static let emphasisMarker = Self("gmsetzer.lint.emphasis-marker")!
    public static let excessiveEmphasis = Self("gmsetzer.lint.excessive-emphasis")!
    public static let hardBreakSpaces = Self("gmsetzer.lint.hard-break-spaces")!
    public static let lineContinuationBreak = Self("gmsetzer.lint.line-continuation-break")!
    public static let quoteAndDashStyle = Self("gmsetzer.lint.quote-and-dash-style")!
    public static let spaceInEmphasis = Self("gmsetzer.lint.space-in-emphasis")!
    public static let strikethroughMarker = Self("gmsetzer.lint.strikethrough-marker")!
    public static let strongMarker = Self("gmsetzer.lint.strong-marker")!
    public static let thematicBreakStyle = Self("gmsetzer.lint.thematic-break-style")!
}

/// WP15: independently authored source-style checks. Foreign references become
/// executable only after recorded option and finding comparisons.
extension RecommendedRule {
    private static let emphasisStyleOption: [(String, LintOptionKind, LintValue, String, String)] = [
        ("style", .choice(["consistent", "asterisk", "underscore"]), .string("consistent"),
         "Delimiter style; consistent follows the first parsed occurrence.", "Markerstil; consistent folgt dem ersten erkannten Vorkommen.")]
    static let inlineStyle: [any LintRule] = [
        Self(id: .blockquoteIndentation, name: ("Blockquote indentation", "Einrückung von Blockzitaten"),
             explanation: ("Use at most one whitespace column after explicit quote markers. Code and required list continuation indentation are excluded; tabs use four-column stops.",
                           "Nach ausdrücklichen Zitatmarkern steht höchstens eine Leerraumspalte. Code und erforderliche Listenfortsetzungseinrückung sind ausgenommen; Tabstopps liegen alle vier Spalten."),
             finding: ("Extra whitespace after the blockquote marker.", "Zusätzlicher Leerraum nach dem Zitatmarker."), category: .whitespace,
             tags: ["blockquote", "indentation", "whitespace"], foreign: ("MD027", "no-multiple-space-blockquote"),
             options: [("list_items", .boolean, .boolean(true), "Check list-item opening lines too.", "Auch Anfangszeilen von Listenelementen prüfen.")], fixes: .reviewRequired),
        Self(id: .blankLineInBlockquote, name: ("Blank line between blockquotes", "Leerzeile zwischen Blockzitaten"),
             explanation: ("Adjacent sibling blockquotes must not be separated only by blank lines; add text or an explicit quote marker.",
                           "Benachbarte Blockzitate derselben Ebene dürfen nicht nur durch Leerzeilen getrennt sein; Text oder ausdrückliche Zitatmarker ergänzen."),
             finding: ("Blank line separates adjacent blockquotes.", "Leerzeile trennt benachbarte Blockzitate."), category: .whitespace,
             tags: ["blockquote", "whitespace"], foreign: ("MD028", "no-blanks-blockquote")),
        Self(id: .thematicBreakStyle, name: ("Thematic break style", "Trennlinienstil"),
             explanation: ("Thematic breaks match the first spelling, without leading indentation, or an explicit style string. Trailing whitespace counts as spelling.",
                           "Trennlinien entsprechen der ersten Schreibweise ohne führende Einrückung oder einer ausdrücklichen Stilzeichenfolge. Leerraum am Ende zählt zur Schreibweise."),
             finding: ("Expected thematic break {expected}; found {actual}.", "Trennlinie {expected} erwartet; {actual} gefunden."), category: .consistency,
             tags: ["hr"], foreign: ("MD035", "hr-style"),
             options: [("style", .string, .string("consistent"), "Exact spelling, or consistent.", "Genaue Schreibweise oder consistent.")], fixes: .reviewRequired),
        Self(id: .spaceInEmphasis, name: ("Whitespace inside emphasis", "Leerraum innerhalb von Hervorhebungsmarkern"),
             explanation: ("Conservatively detect same-line pairs of unparsed * or _ markers with whitespace just inside them in literal Markdown text. Parsed emphasis and protected content are excluded.",
                           "Erkennt vorsichtig einzeilige Paare nicht erkannter *- oder _-Marker mit innerem Leerraum im wörtlichen Markdown-Text. Erkannte Hervorhebungen und geschützte Inhalte sind ausgenommen."),
             finding: ("Whitespace inside suspected emphasis markers.", "Leerraum innerhalb vermuteter Hervorhebungsmarker."), category: .whitespace,
             tags: ["emphasis", "whitespace"], foreign: ("MD037", "no-space-in-emphasis"), fixes: .reviewRequired),
        Self(id: .emphasisMarker, name: ("Emphasis marker", "Hervorhebungsmarker"),
             explanation: ("Parsed emphasis uses asterisks, underscores or the first style. Intraword emphasis keeps asterisks.",
                           "Erkannte Hervorhebungen verwenden Sterne, Unterstriche oder den ersten Stil. Hervorhebungen innerhalb von Wörtern behalten Sterne."),
             finding: ("Expected emphasis marker {expected}; found {actual}.", "Hervorhebungsmarker {expected} erwartet; {actual} gefunden."), category: .consistency,
             tags: ["emphasis"], foreign: ("MD049", "emphasis-style"), options: emphasisStyleOption, fixes: .reviewRequired),
        Self(id: .strongMarker, name: ("Strong marker", "Marker für starke Hervorhebung"),
             explanation: ("Parsed strong emphasis uses asterisks, underscores or the first style. Intraword strong emphasis keeps asterisks.",
                           "Erkannte starke Hervorhebungen verwenden Sterne, Unterstriche oder den ersten Stil. Starke Hervorhebungen innerhalb von Wörtern behalten Sterne."),
             finding: ("Expected strong marker {expected}; found {actual}.", "Marker für starke Hervorhebung {expected} erwartet; {actual} gefunden."), category: .consistency,
             tags: ["emphasis"], foreign: ("MD050", "strong-style"), options: emphasisStyleOption, fixes: .reviewRequired),
        Self(id: .strikethroughMarker, name: ("Strikethrough marker", "Durchstreichungsmarker"),
             explanation: ("Parsed GFM strikethrough uses single or double tildes, or follows the first occurrence. This rule does not enable strikethrough grammar.",
                           "Erkannte GFM-Durchstreichungen verwenden einzelne oder doppelte Tilden oder folgen dem ersten Vorkommen. Diese Regel aktiviert keine Durchstreichungsgrammatik."),
             finding: ("Expected strikethrough marker {expected}; found {actual}.", "Durchstreichungsmarker {expected} erwartet; {actual} gefunden."), category: .consistency, tags: ["strikethrough"],
             options: [("style", .choice(["consistent", "single", "double"]), .string("consistent"), "Tilde width for parsed strikethrough.", "Tildenbreite erkannter Durchstreichungen.")], fixes: .reviewRequired),
        Self(id: .ambiguousEmphasis, name: ("Ambiguous emphasis", "Mehrdeutige Hervorhebung"),
             explanation: ("Report unconsumed runs of three or more asterisks or underscores in literal inline text. Valid parsed nested emphasis is not guessed to be erroneous.",
                           "Meldet nicht verwendete Folgen aus mindestens drei Sternen oder Unterstrichen in wörtlichem Inline-Text. Gültige erkannte verschachtelte Hervorhebungen gelten nicht als Fehler."),
             finding: ("Unconsumed emphasis delimiter run.", "Nicht verwendete Folge von Hervorhebungsmarkern."), category: .structure, tags: ["emphasis"]),
        Self(id: .hardBreakSpaces, name: ("Hard break spaces", "Leerzeichen am harten Zeilenumbruch"),
             explanation: ("Parsed space-based hard breaks use no more than the configured space count. Backslash breaks and ordinary trailing whitespace are excluded.",
                           "Erkannte harte Umbrüche aus Leerzeichen verwenden höchstens die eingestellte Anzahl. Backslash-Umbrüche und gewöhnlicher Leerraum am Zeilenende sind ausgenommen."),
             finding: ("Hard break has {actual} spaces; at most {expected} expected.", "Harter Umbruch hat {actual} Leerzeichen; höchstens {expected} erwartet."), category: .whitespace, tags: ["whitespace", "breaks"],
             options: [("spaces", .integer(in: 2...Int.max), .integer(2), "Maximum spaces in a parsed hard break.", "Höchstzahl Leerzeichen in einem erkannten harten Umbruch.")], fixes: .safe),
        Self(id: .lineContinuationBreak, name: ("Hard breaks for continued lines", "Harte Umbrüche für Fortsetzungszeilen"),
             explanation: ("Replace soft breaks in paragraph content with an explicit hard break. This changes rendering and always needs review.",
                           "Ersetzt weiche Umbrüche im Absatzinhalt durch ausdrückliche harte Umbrüche. Das ändert die Darstellung und muss immer geprüft werden."),
             finding: ("Paragraph continuation needs an explicit hard break.", "Absatzfortsetzung benötigt einen ausdrücklichen harten Umbruch."), category: .consistency, tags: ["breaks"],
             options: [("style", .choice(["spaces", "backslash"]), .string("spaces"), "Hard-break spelling to propose.", "Vorzuschlagende Schreibweise harter Umbrüche.")], fixes: .reviewRequired),
        Self(id: .excessiveEmphasis, name: ("Excessive emphasis", "Übermäßige Hervorhebung"),
             explanation: ("Limit the percentage of non-whitespace Unicode scalars in paragraph text under emphasis or strong, counting nested text once. Code and markup are excluded; this is a deterministic metric, not a linguistic judgement.",
                           "Begrenzt den Anteil nichtleerer Unicode-Skalarzeichen im Absatztext unter Hervorhebung oder starker Hervorhebung; verschachtelter Text zählt einmal. Code und Markup sind ausgenommen; dies ist eine feste Metrik, kein sprachliches Urteil."),
             finding: ("Emphasis covers {emphasized} of {total} text characters, above {maximum}%.", "Hervorhebung umfasst {emphasized} von {total} Textzeichen, über {maximum}%."), category: .structure, tags: ["emphasis", "metrics"],
             options: [("maximum_percentage", .integer(in: 0...100), .integer(50), "Maximum emphasized share of paragraph text.", "Höchster hervorgehobener Anteil am Absatztext."),
                       ("minimum_characters", .integer(in: 1...Int.max), .integer(20), "Minimum non-whitespace scalars before checking a paragraph.", "Mindestzahl nichtleerer Skalarzeichen vor der Absatzprüfung.")]),
        Self(id: .quoteAndDashStyle, name: ("Quote and dash style", "Anführungszeichen- und Strichstil"),
             explanation: ("ASCII style flags curly quotation marks and en/em dashes in visible text. Typographic style only flags isolated same-line pairs of straight quotes and spaced double/triple hyphens; apostrophes inside words are excluded.",
                           "ASCII-Stil meldet typografische Anführungszeichen und Halbgeviert-/Geviertstriche im sichtbaren Text. Typografischer Stil meldet nur freistehende einzeilige Paare gerader Anführungszeichen und doppelte/dreifache Bindestriche mit Abstand; Apostrophe in Wörtern sind ausgenommen."),
             finding: ("Text does not follow quote and dash style {style}.", "Text folgt nicht dem Anführungszeichen- und Strichstil {style}."), category: .consistency, tags: ["typography"],
             options: [("style", .choice(["ascii", "typographic"]), .string("ascii"), "ASCII or conservative typographic profile.", "ASCII- oder vorsichtiges typografisches Profil.")], fixes: .reviewRequired),
        Self(id: .blockquoteLazyContinuation, name: ("Explicit blockquote markers", "Ausdrückliche Blockzitatmarker"),
             explanation: ("Every paragraph content line inside blockquotes has all enclosing quote markers; legal lazy continuation is reported without changing parsing.",
                           "Jede Absatzinhaltszeile in Blockzitaten hat alle umgebenden Zitatmarker; erlaubte uneingerückte Fortsetzungen werden gemeldet, ohne die Erkennung zu ändern."),
             finding: ("Blockquote continuation is missing an explicit marker.", "Blockzitatfortsetzung fehlt ein ausdrücklicher Marker."), category: .structure, tags: ["blockquote"]),
        Self(id: .blankLinesAroundBlockquotes, name: ("Blank lines around blockquotes", "Leerzeilen um Blockzitate"),
             explanation: ("Require blank lines around outermost blockquotes at sibling boundaries; document edges and selected front matter are exempt.",
                           "Verlangt Leerzeilen um äußerste Blockzitate an Geschwistergrenzen; Dokumentränder und ausgewähltes Front Matter sind ausgenommen."),
             finding: ("Missing blank line at the blockquote boundary.", "Leerzeile an der Blockzitatgrenze fehlt."), category: .whitespace, tags: ["blockquote", "blank_lines"]),
        Self(id: .blankLinesAroundThematicBreaks, name: ("Blank lines around thematic breaks", "Leerzeilen um Trennlinien"),
             explanation: ("Require blank lines around parsed thematic breaks at sibling boundaries; document edges and selected front matter are exempt.",
                           "Verlangt Leerzeilen um erkannte Trennlinien an Geschwistergrenzen; Dokumentränder und ausgewähltes Front Matter sind ausgenommen."),
             finding: ("Missing blank line at the thematic break boundary.", "Leerzeile an der Trennliniengrenze fehlt."), category: .whitespace, tags: ["hr", "blank_lines"]),
    ]

    func inlineStyle(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .emphasisMarker, .strongMarker, .strikethroughMarker: try inlineMarkers(facts, setting, &sink)
        case .thematicBreakStyle: try thematicStyles(facts, setting, &sink)
        case .spaceInEmphasis, .ambiguousEmphasis: try literalEmphasis(facts, setting, &sink)
        case .hardBreakSpaces, .lineContinuationBreak: try breakSpaces(facts, setting, &sink)
        case .excessiveEmphasis: try emphasisMetric(facts, setting, &sink)
        case .quoteAndDashStyle: try quotationStyle(facts, setting, &sink)
        case .blockquoteIndentation, .blankLineInBlockquote, .blockquoteLazyContinuation,
             .blankLinesAroundBlockquotes, .blankLinesAroundThematicBreaks: try quoteStyle(facts, setting, &sink)
        default: break
        }
    }

    private func inlineMarkers(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, kind: NodeKind = id == .emphasisMarker ? .emphasis : id == .strongMarker ? .strong : .strikethrough
        let style = setting.options.text("style")
        var first: [UInt8]?
        for index in facts.nodes(kind) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let range = facts.document.nodes[index].range
            let width = kind == .strong ? 2 : kind == .emphasis ? 1 : (range.count >= 4 && source[range.lowerBound + 1] == 126 ? 2 : 1)
            guard range.count >= width * 2 else { continue }
            let open = SourceRange(range.lowerBound, range.lowerBound + width), close = SourceRange(range.upperBound - width, range.upperBound)
            let actual = Array(source[open.lowerBound..<open.upperBound])
            guard actual.allSatisfy({ kind == .strikethrough ? $0 == 126 : $0 == 42 || $0 == 95 }),
                  source[close.lowerBound..<close.upperBound].elementsEqual(actual) else { continue }
            if first == nil { first = actual }
            let expected: [UInt8]
            if kind == .strikethrough { expected = style == "single" ? [126] : style == "double" ? [126, 126] : first! }
            else {
                let intraword: Bool
                if setting.profile == .markdownlint {
                    func asciiWord(_ byte: UInt8) -> Bool { (65...90).contains(byte) || (97...122).contains(byte) || (48...57).contains(byte) }
                    intraword = (range.lowerBound > 0 && asciiWord(source[range.lowerBound - 1]))
                        || (range.upperBound < source.count && asciiWord(source[range.upperBound]))
                } else { intraword = Self.wordBefore(source, range.lowerBound) || Self.wordAfter(source, range.upperBound) }
                expected = intraword ? Array(repeating: 42, count: width)
                    : style == "asterisk" ? Array(repeating: 42, count: width)
                    : style == "underscore" ? Array(repeating: 95, count: width) : first!
            }
            guard actual != expected else { continue }
            let arguments: [String: SyntaxValue] = ["expected": .string(String(decoding: expected, as: UTF8.self)), "actual": .string(String(decoding: actual, as: UTF8.self))]
            let second = SuggestedEdit(range: close, expected: actual, replacement: expected)
            for marker in [open, close] {
                try emit(marker, setting: setting, sink: &sink, arguments: arguments,
                         fix: (open, expected, .reviewRequired), additionalEdits: [second])
            }
        }
    }

    private func thematicStyles(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var expected = setting.options.text("style")
        if expected.isEmpty { expected = "consistent" }
        let source = facts.document.source
        for index in facts.nodes(.thematicBreak) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index], line = facts.line(containing: node.range.lowerBound)
            var start = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
            while start < line.end, HeadingATX.space(source[start]) { start += 1 }
            let range = SourceRange(start, line.end), actual = facts.sourceText(range)
            if expected == "consistent" { expected = actual }
            guard actual != expected else { continue }
            let bytes = Array(expected.utf8), marks = bytes.filter { !HeadingATX.space($0) }
            let valid = marks.count >= 3 && [UInt8(42), 45, 95].contains(marks[0]) && marks.allSatisfy { $0 == marks[0] }
            try emit(range, setting: setting, sink: &sink, arguments: ["expected": .string(expected), "actual": .string(actual)],
                     fix: valid && bytes.count <= 4096 ? (range, bytes, .reviewRequired) : nil)
        }
    }

    static func wordBefore(_ source: [UInt8], _ end: Int) -> Bool {
        guard end > 0, let (scalar, _) = scalar(source, before: end, floor: 0) else { return false }
        return scalar.properties.isAlphabetic || scalar.properties.numericType != nil
    }
    static func wordAfter(_ source: [UInt8], _ start: Int) -> Bool {
        guard start < source.count else { return false }
        let (width, valid) = LintUTF8.sequence(source, at: start, end: source.count)
        guard valid, let scalar = String(decoding: source[start..<(start + width)], as: UTF8.self).unicodeScalars.first else { return false }
        return scalar.properties.isAlphabetic || scalar.properties.numericType != nil
    }
    static func escaped(_ source: [UInt8], _ offset: Int) -> Bool {
        var at = offset
        while at > 0, source[at - 1] == 92 { at -= 1 }
        return (offset - at) % 2 == 1
    }

    private func breakSpaces(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for index in facts.nodes(id == .hardBreakSpaces ? .hardBreak : .softBreak) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let range = facts.document.nodes[index].range, line = facts.line(containing: range.lowerBound)
            if id == .hardBreakSpaces {
                let spaces = SourceRange(range.lowerBound, line.end), wanted = setting.options.integer("spaces")
                guard spaces.count > wanted, source[spaces.lowerBound..<spaces.upperBound].allSatisfy({ $0 == 32 }) else { continue }
                try emit(spaces, setting: setting, sink: &sink, arguments: ["expected": .integer(wanted), "actual": .integer(spaces.count)],
                         fix: (spaces, Array(repeating: 32, count: wanted), .safe))
            } else {
                var ancestor = facts.parents[index]
                while ancestor > 0, facts.document.nodes[ancestor].data.role == .inline { ancestor = facts.parents[ancestor] }
                guard ancestor > 0, facts.document.nodes[ancestor].kind == .paragraph else { continue }
                var start = line.end
                while start > line.start, HeadingATX.space(source[start - 1]) { start -= 1 }
                let gap = SourceRange(start, line.end)
                try emit(range, setting: setting, sink: &sink,
                         fix: (gap, setting.options.text("style") == "backslash" ? [92] : [32, 32], .reviewRequired))
            }
        }
    }

    private func literalEmphasis(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for span in facts.visibleTextSpans {
            var at = span.lowerBound, pending: [Int: SourceRange] = [:]
            while at < span.upperBound {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                if source[at] == 10 || source[at] == 13 { pending.removeAll(); at += 1; continue }
                guard source[at] == 42 || source[at] == 95 else { at += 1; continue }
                let start = at, marker = source[at]
                while at < span.upperBound, source[at] == marker { at += 1 }
                let run = SourceRange(start, at)
                if Self.escaped(source, start) { continue }
                if id == .ambiguousEmphasis {
                    if run.count >= 3 { try emit(run, setting: setting, sink: &sink) }
                    continue
                }
                guard run.count <= 2 else { continue }
                let key = Int(marker) * 3 + run.count
                guard let open = pending.removeValue(forKey: key) else { pending[key] = run; continue }
                var left = open.upperBound, right = run.lowerBound
                while left < right, HeadingATX.space(source[left]) { left += 1 }
                while right > left, HeadingATX.space(source[right - 1]) { right -= 1 }
                guard left < right else { continue }
                let gaps = [SourceRange(open.upperBound, left), SourceRange(right, run.lowerBound)].filter { !$0.isEmpty }
                for gap in gaps {
                    let others = gaps.filter { $0 != gap }.map { SuggestedEdit(range: $0, expected: Array(source[$0.lowerBound..<$0.upperBound]), replacement: []) }
                    try emit(gap, setting: setting, sink: &sink, fix: (gap, [], .reviewRequired), additionalEdits: others)
                }
            }
        }
    }

    private func emphasisMetric(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var metrics: [Int: (total: Int, marked: Int)] = [:]
        for index in facts.nodes(.text) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard case .text(let text) = facts.document.nodes[index].data else { continue }
            var at = facts.parents[index], marked = false
            while at > 0, facts.document.nodes[at].data.role == .inline {
                if [.emphasis, .strong].contains(facts.document.nodes[at].kind) { marked = true }
                at = facts.parents[at]
            }
            guard at > 0, facts.document.nodes[at].kind == .paragraph else { continue }
            let count = text.unicodeScalars.filter { !$0.properties.isWhitespace }.count
            metrics[at, default: (0, 0)].total += count
            if marked { metrics[at, default: (0, 0)].marked += count }
        }
        let limit = setting.options.integer("maximum_percentage")
        for paragraph in metrics.keys.sorted() {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let value = metrics[paragraph]!, threshold = value.total / 100 * limit + value.total % 100 * limit / 100
            if value.total >= setting.options.integer("minimum_characters"), value.marked > threshold {
                try emit(facts.document.nodes[paragraph].range, setting: setting, sink: &sink,
                         arguments: ["emphasized": .integer(value.marked), "total": .integer(value.total), "maximum": .integer(limit)])
            }
        }
    }
}

extension RecommendedFacts {
    /// Visible literal text, excluding URL-shaped autolinks. Merging adjacent
    /// source spans preserves delimiter runs split among parser text nodes.
    var visibleTextSpans: [SourceRange] {
        LintSpans.merged(nodes(.text).flatMap { index -> [SourceRange] in
            var at = parents[index]
            while at > 0, document.nodes[at].data.role == .inline {
                if document.nodes[at].kind == .link {
                    let start = document.nodes[at].range.lowerBound
                    if start >= document.source.count || document.source[start] != 91 { return [] }
                }
                at = parents[at]
            }
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        })
    }
}
