import SetzerSyntax

extension LintRuleID {
    public static let atxHeadingMissingSpace = Self("gmsetzer.lint.atx-heading-missing-space")!
    public static let atxHeadingMultipleSpaces = Self("gmsetzer.lint.atx-heading-multiple-spaces")!
    public static let closedATXHeadingMissingSpace = Self("gmsetzer.lint.closed-atx-heading-missing-space")!
    public static let closedATXHeadingMultipleSpaces = Self("gmsetzer.lint.closed-atx-heading-multiple-spaces")!
    public static let blankLinesAroundHeadings = Self("gmsetzer.lint.blank-lines-around-headings")!
    public static let headingIndentation = Self("gmsetzer.lint.heading-indentation")!
}

/// Packet C3a (WP13a). Suspected malformed headings are a source spelling
/// check; they do not change the parser's literal Markdown fallback.
extension RecommendedRule {
    static let headingBlankLineMessages = [
        LintMessageTemplate(LintRuleID.blankLinesAroundHeadings.rawValue + ".finding.above",
            english: "Expected at least {expected} blank lines above the heading; found {actual}.",
            german: "Mindestens {expected} Leerzeilen vor der Überschrift erwartet; {actual} gefunden."),
        LintMessageTemplate(LintRuleID.blankLinesAroundHeadings.rawValue + ".finding.below",
            english: "Expected at least {expected} blank lines below the heading; found {actual}.",
            german: "Mindestens {expected} Leerzeilen nach der Überschrift erwartet; {actual} gefunden."),
    ]

    static let headingSpacing: [any LintRule] = [
        Self(id: .atxHeadingMissingSpace, name: ("Missing ATX heading space", "Fehlendes Leerzeichen nach Überschriftenzeichen"),
             explanation: ("Report a suspected open ATX heading at the start of a physical line without whitespace after its hashes, outside code, HTML and opaque content.",
                           "Meldet eine vermutete offene ATX-Überschrift am physischen Zeilenanfang ohne Leerraum nach den Rauten, außerhalb von Code, HTML und undurchsichtigen Inhalten."),
             finding: ("Missing space after the heading marker.", "Leerzeichen nach dem Überschriftenzeichen fehlt."),
             category: .whitespace, tags: ["atx", "headings", "spaces"], foreign: ("MD018", "no-missing-space-atx"), fixes: .reviewRequired),
        Self(id: .atxHeadingMultipleSpaces, name: ("Multiple ATX heading spaces", "Mehrfache Leerzeichen nach Überschriftenzeichen"),
             explanation: ("Use one whitespace character after an open ATX heading's hashes.", "Nach den Rauten einer offenen ATX-Überschrift steht ein Leerraumzeichen."),
             finding: ("Extra whitespace after the heading marker.", "Zusätzlicher Leerraum nach dem Überschriftenzeichen."),
             category: .whitespace, tags: ["atx", "headings", "spaces"], foreign: ("MD019", "no-multiple-space-atx"), fixes: .safe),
        Self(id: .closedATXHeadingMissingSpace, name: ("Missing closed ATX heading space", "Fehlendes Leerzeichen in geschlossener Überschrift"),
             explanation: ("Report missing whitespace inside the hashes of a suspected closed ATX heading at the start of a physical line.",
                           "Meldet fehlenden Leerraum innerhalb der Rauten einer vermuteten geschlossenen ATX-Überschrift am physischen Zeilenanfang."),
             finding: ("Missing space inside the heading markers.", "Leerzeichen innerhalb der Überschriftenzeichen fehlt."),
             category: .whitespace, tags: ["atx_closed", "headings", "spaces"], foreign: ("MD020", "no-missing-space-closed-atx"), fixes: .reviewRequired),
        Self(id: .closedATXHeadingMultipleSpaces, name: ("Multiple closed ATX heading spaces", "Mehrfache Leerzeichen in geschlossener Überschrift"),
             explanation: ("Use one whitespace character on each side inside a closed ATX heading's hashes.", "Innerhalb der Rauten einer geschlossenen ATX-Überschrift steht auf jeder Seite ein Leerraumzeichen."),
             finding: ("Extra whitespace inside the heading markers.", "Zusätzlicher Leerraum innerhalb der Überschriftenzeichen."),
             category: .whitespace, tags: ["atx_closed", "headings", "spaces"], foreign: ("MD021", "no-multiple-space-closed-atx"), fixes: .safe),
        Self(id: .blankLinesAroundHeadings, name: ("Blank lines around headings", "Leerzeilen um Überschriften"),
             explanation: ("Require blank lines above and below headings, except at document boundaries. Arrays select levels 1–6; omitted levels use 1; -1 permits any count.",
                           "Verlangt Leerzeilen vor und nach Überschriften, außer an Dokumentgrenzen. Listen wählen Ebenen 1–6; ausgelassene Ebenen verwenden 1; -1 erlaubt jede Anzahl."),
             finding: ("Expected at least {expected} blank lines {side} the heading; found {actual}.", "Mindestens {expected} Leerzeilen {side} der Überschrift erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["blank_lines", "headings"], foreign: ("MD022", "blanks-around-headings"),
             options: [
                ("include_front_matter", .boolean, .boolean(false), "Require separation from selected front matter.", "Abstand zu ausgewähltem Front Matter verlangen."),
                ("lines_above", .oneOf([.integer(in: -1...Int.max), .list(of: .integer(in: -1...Int.max))]), .integer(1),
                 "Minimum blank lines above, globally or per heading level; -1 disables the check.", "Mindestzahl Leerzeilen davor, global oder je Überschriftenebene; -1 deaktiviert die Prüfung."),
                ("lines_below", .oneOf([.integer(in: -1...Int.max), .list(of: .integer(in: -1...Int.max))]), .integer(1),
                 "Minimum blank lines below, globally or per heading level; -1 disables the check.", "Mindestzahl Leerzeilen danach, global oder je Überschriftenebene; -1 deaktiviert die Prüfung."),
             ]),
        Self(id: .headingIndentation, name: ("Heading indentation", "Überschrifteneinrückung"),
             explanation: ("Headings start without extra indentation after required list or quote prefixes. Only the first text line of a setext heading is checked.",
                           "Überschriften beginnen ohne zusätzliche Einrückung nach erforderlichen Listen- oder Zitatpräfixen. Bei Setext-Überschriften wird nur die erste Textzeile geprüft."),
             finding: ("Unexpected heading indentation.", "Unerwartete Einrückung einer Überschrift."),
             category: .whitespace, tags: ["headings", "spaces"], foreign: ("MD023", "heading-start-left"), fixes: .safe),
    ]

    func headingSpacing(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .atxHeadingMissingSpace, .closedATXHeadingMissingSpace:
            try missingHeadingSpace(facts, setting, &sink)
        case .atxHeadingMultipleSpaces, .closedATXHeadingMultipleSpaces, .headingIndentation:
            try parsedHeadingSpaces(facts, setting, &sink)
        case .blankLinesAroundHeadings:
            try headingBlankLines(facts, setting, &sink)
        default: break
        }
    }

    private func missingHeadingSpace(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, protected = facts.protectedRegions
        // This document-wide index is independent of the current heading.
        let code = setting.profile == .markdownlint
            ? LintRanges(facts.nodes(.codeBlock).map { facts.document.nodeRange(at: $0) }) : protected.code
        for line in facts.contentLines {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let start = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
            guard let atx = HeadingATX(source, start: start, end: line.end) else { continue }
            let marker = SourceRange(start, atx.openEnd)
            if code.intersects(marker) || protected.html.intersects(marker) || protected.opaque.intersects(marker) { continue }
            let leftMissing = atx.openEnd < atx.end && !HeadingATX.space(source[atx.openEnd])
            if id == .atxHeadingMissingSpace {
                guard leftMissing, !atx.endsInHash else { continue }
                let length = LintUTF8.sequence(source, at: atx.openEnd, end: atx.end).0
                try emit(SourceRange(start, atx.openEnd + length), setting: setting, sink: &sink,
                         fix: (SourceRange(atx.openEnd, atx.openEnd), [32], .reviewRequired))
            } else {
                guard let close = atx.closeStart else { continue }
                if setting.profile == .markdownlint && source[close - 1] == 92 { continue }
                let rightMissing = !HeadingATX.space(source[close - 1])
                guard leftMissing || rightMissing else { continue }
                var replacement = Array(source[start..<atx.end])
                if rightMissing { replacement.insert(32, at: close - start) }
                if leftMissing { replacement.insert(32, at: atx.openEnd - start) }
                // Include the complete character before the closing run.
                var previous = close - 1
                while previous > start, source[previous] & 0xC0 == 0x80 { previous -= 1 }
                let range = leftMissing
                    ? SourceRange(start, atx.openEnd + LintUTF8.sequence(source, at: atx.openEnd, end: atx.end).0)
                    : SourceRange(previous, atx.end)
                try emit(range, setting: setting, sink: &sink,
                         fix: (SourceRange(start, atx.end), replacement, .reviewRequired))
            }
        }
    }

    private func parsedHeadingSpaces(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index], line = facts.line(containing: node.range.lowerBound)
            let start = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
            var marker = start
            while marker < line.end, HeadingATX.space(source[marker]) { marker += 1 }
            if id == .headingIndentation {
                if marker > start {
                    let range = SourceRange(start, marker)
                    try emit(range, setting: setting, sink: &sink, fix: (range, [], .safe))
                }
                continue
            }
            guard let atx = HeadingATX(source, start: marker, end: line.end), atx.openEnd - marker <= 6 else { continue }
            let closed = atx.closeStart.map { HeadingATX.space(source[$0 - 1]) } == true
            guard (id == .closedATXHeadingMultipleSpaces) == closed else { continue }
            var leftEnd = atx.openEnd
            while leftEnd < atx.end, HeadingATX.space(source[leftEnd]) { leftEnd += 1 }
            // Unlike closing whitespace, an open heading's trailing whitespace
            // belongs to the opening run when the heading is empty.
            let openingEnd = leftEnd == atx.end && !closed ? line.end : leftEnd
            if openingEnd - atx.openEnd > 1 {
                try extraHeadingSpace(SourceRange(atx.openEnd, openingEnd), setting, &sink)
            }
            if closed, let close = atx.closeStart {
                var rightStart = close
                while rightStart > atx.openEnd, HeadingATX.space(source[rightStart - 1]) { rightStart -= 1 }
                if close - rightStart > 1 { try extraHeadingSpace(SourceRange(rightStart, close), setting, &sink) }
            }
        }
    }

    private func extraHeadingSpace(_ range: SourceRange, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        try emit(SourceRange(range.lowerBound + 1, range.upperBound), setting: setting, sink: &sink,
                 fix: (range, [32], .safe))
    }

    private func headingBlankLines(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, lines = facts.lines
        // A quote marker on an otherwise empty line is blank Markdown content.
        // Count only quote prefixes; arbitrary text containing '>' is not blank.
        func blank(_ line: LintLine) -> Bool {
            var at = line.start
            if at == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) { at = 3 }
            while at < line.end, HeadingATX.space(source[at]) || source[at] == 62 { at += 1 }
            return at == line.end
        }
        let first = setting.options.flag("include_front_matter") ? 0
            : facts.nodes(NodeKind("frontmatter.block")).first.map { facts.document.nodeRange(at: $0).upperBound } ?? 0
        // Prefix counts make checks independent of configured counts, even Int.max.
        var above = Array(repeating: 0, count: lines.count), below = above
        for i in lines.indices {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            if blank(lines[i]) { above[i] = (i > 0 ? above[i - 1] : 0) + 1 }
        }
        for i in lines.indices.reversed() {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            if blank(lines[i]) { below[i] = (i + 1 < lines.count ? below[i + 1] : 0) + 1 }
        }
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard case .heading(let level) = node.data else { continue }
            let firstLine = facts.line(containing: node.range.lowerBound)
            let lastLine = facts.line(containing: max(node.range.lowerBound, node.range.upperBound - 1))
            let a = Self.headingLineIndex(lines, firstLine.start), b = Self.headingLineIndex(lines, lastLine.start)
            let counts = [("lines_above", "above", a > 0 ? above[a - 1] : 0, a),
                          ("lines_below", "below", b + 1 < lines.count ? below[b + 1] : 0, b)]
            for (option, side, actual, line) in counts {
                let expected: Int
                if case .array(let values) = setting.options[option] {
                    if level <= values.count, case .integer(let value) = values[level - 1] { expected = value }
                    else { expected = 1 }
                } else { expected = setting.options.integer(option) }
                guard expected > actual else { continue }
                let boundary = side == "above" ? line - actual : line + actual
                if side == "above" {
                    if boundary == 0 || lines[boundary - 1].start < first { continue }
                } else if boundary >= lines.count - 1 { continue }
                let arguments: [String: SyntaxValue] = ["expected": .integer(expected), "actual": .integer(actual), "side": .string(side)]
                let template = Self.headingBlankLineMessages[side == "above" ? 0 : 1]
                let diagnosticMessage = DiagnosticMessage(template.key, arguments: arguments,
                    defaultText: LintMessageTemplate.render(template.english, arguments: arguments)!)
                try emit(SourceRange(node.range.lowerBound, firstLine.end), setting: setting, sink: &sink,
                         arguments: arguments, findingMessage: diagnosticMessage)
            }
        }
    }

    private static func headingLineIndex(_ lines: [LintLine], _ start: Int) -> Int {
        var low = 0, high = lines.count
        while low < high {
            let mid = (low + high) / 2
            if lines[mid].start < start { low = mid + 1 } else { high = mid }
        }
        return low
    }
}

/// Source spelling of one ATX-like line, independently of parser recognition.
struct HeadingATX {
    let openEnd: Int
    let end: Int
    let endsInHash: Bool
    let closeStart: Int?

    init?(_ source: [UInt8], start: Int, end: Int) {
        guard start < end, source[start] == 35 else { return nil }
        var open = start, trimmed = end
        while open < end, source[open] == 35 { open += 1 }
        while trimmed > open, Self.space(source[trimmed - 1]) { trimmed -= 1 }
        openEnd = open; self.end = trimmed
        endsInHash = trimmed > open && source[trimmed - 1] == 35
        var close = trimmed
        while close > open, source[close - 1] == 35 { close -= 1 }
        var escape = close
        while escape > open, source[escape - 1] == 92 { escape -= 1 }
        closeStart = close < trimmed && (close - escape) % 2 == 0 ? close : nil
    }

    static func space(_ byte: UInt8) -> Bool { byte == 32 || byte == 9 }
}
