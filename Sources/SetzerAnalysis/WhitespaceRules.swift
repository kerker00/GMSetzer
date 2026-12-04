import SetzerSyntax

extension LintRuleID {
    public static let hardTabs = Self("gmsetzer.lint.hard-tabs")!
    public static let multipleBlankLines = Self("gmsetzer.lint.multiple-blank-lines")!
    public static let finalNewline = Self("gmsetzer.lint.final-newline")!
    public static let lineEndingStyle = Self("gmsetzer.lint.line-ending-style")!
    public static let indentationCharacter = Self("gmsetzer.lint.indentation-character")!
    public static let multipleConsecutiveSpaces = Self("gmsetzer.lint.multiple-consecutive-spaces")!
}

/// Packet C1 core whitespace and line rules (WP11a). They read source lines
/// directly and protect code, HTML and opaque extension content as documented.
extension RecommendedRule {
    static let whitespace: [any LintRule] = [
        Self(id: .hardTabs, name: ("Hard tabs", "Tabulatorzeichen"),
             explanation: ("Report tab characters; code blocks are checked unless excluded.",
                           "Meldet Tabulatorzeichen; Codeblöcke werden geprüft, sofern nicht ausgenommen."),
             finding: ("Hard tab character.", "Tabulatorzeichen."),
             category: .whitespace, tags: ["whitespace"], foreign: ("MD010", "no-hard-tabs"),
             options: [("code_blocks", .boolean, .boolean(true), "Check code blocks too.", "Auch Codeblöcke prüfen."),
                       ("ignore_code_languages", .stringList, .array([]),
                        "Fenced code languages to skip, compared case insensitively.",
                        "Auszulassende Sprachen umzäunter Codeblöcke; Vergleich ohne Groß-/Kleinschreibung."),
                       ("spaces_per_tab", .integer(in: 0...16), .integer(1),
                        "Spaces that replace each tab in a proposed fix.", "Leerzeichen, die jeden Tabulator in einer vorgeschlagenen Korrektur ersetzen.")],
             fixes: .mixed),
        Self(id: .multipleBlankLines, name: ("Multiple blank lines", "Mehrere Leerzeilen"),
             explanation: ("Report blank lines beyond the permitted number of consecutive blank lines outside code and HTML blocks.",
                           "Meldet Leerzeilen jenseits der erlaubten Anzahl aufeinanderfolgender Leerzeilen außerhalb von Code- und HTML-Blöcken."),
             finding: ("More than {maximum} consecutive blank lines.", "Mehr als {maximum} aufeinanderfolgende Leerzeilen."),
             category: .whitespace, tags: ["whitespace", "blank_lines"], foreign: ("MD012", "no-multiple-blanks"),
             options: [("maximum", .integer(in: 1...Int.max), .integer(1), "Permitted consecutive blank lines.", "Erlaubte aufeinanderfolgende Leerzeilen.")],
             fixes: .safe),
        Self(id: .finalNewline, name: ("Final newline", "Zeilenumbruch am Dateiende"),
             explanation: ("A non-empty document ends with a line ending.", "Ein nicht leeres Dokument endet mit einem Zeilenumbruch."),
             finding: ("The document does not end with a line break.", "Das Dokument endet nicht mit einem Zeilenumbruch."),
             category: .whitespace, tags: ["whitespace", "blank_lines"], foreign: ("MD047", "single-trailing-newline"),
             fixes: .mixed),
        Self(id: .lineEndingStyle, name: ("Line ending style", "Zeilenende-Stil"),
             explanation: ("Line endings use the configured style; `consistent` follows the first line ending.",
                           "Zeilenenden folgen dem eingestellten Stil; `consistent` folgt dem ersten Zeilenende."),
             finding: ("Expected {expected} line ending; found {actual}.", "Zeilenende {expected} erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["whitespace"],
             options: [("style", .choice(["consistent", "lf", "crlf"]), .string("consistent"),
                        "Required line ending: consistent, lf or crlf.", "Verlangtes Zeilenende: consistent, lf oder crlf.")],
             fixes: .mixed),
        Self(id: .indentationCharacter, name: ("Indentation character", "Einrückungszeichen"),
             explanation: ("Leading indentation uses the configured character; tab style permits fewer than four alignment spaces after tabs.",
                           "Einrückung am Zeilenanfang verwendet das eingestellte Zeichen; im Tabulatorstil sind nach Tabulatoren weniger als vier Ausrichtungsleerzeichen erlaubt."),
             finding: ("Indentation does not match the “{style}” style.", "Einrückung entspricht nicht dem Stil „{style}“."),
             category: .whitespace, tags: ["whitespace", "indentation"],
             options: [("style", .choice(["consistent", "spaces", "tabs"]), .string("consistent"),
                        "Required indentation: consistent, spaces or tabs.", "Verlangte Einrückung: consistent, spaces oder tabs."),
                       ("code_blocks", .boolean, .boolean(false), "Check code blocks too.", "Auch Codeblöcke prüfen.")],
             fixes: .mixed),
        Self(id: .multipleConsecutiveSpaces, name: ("Multiple consecutive spaces", "Mehrfache Leerzeichen"),
             explanation: ("Report runs of two or more spaces between words in Markdown text; code, HTML, indentation and line ends are excluded.",
                           "Meldet zwei oder mehr Leerzeichen zwischen Wörtern im Markdown-Text; Code, HTML, Einrückung und Zeilenenden sind ausgenommen."),
             finding: ("Multiple consecutive spaces.", "Mehrere aufeinanderfolgende Leerzeichen."),
             category: .whitespace, tags: ["whitespace"], fixes: .safe),
    ]

    func whitespace(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .hardTabs: try hardTabs(facts, setting, &sink)
        case .multipleBlankLines: try blankLines(facts, setting, &sink)
        case .finalNewline: try finalNewline(facts, setting, &sink)
        case .lineEndingStyle: try lineEndings(facts, setting, &sink)
        case .indentationCharacter: try indentation(facts, setting, &sink)
        case .multipleConsecutiveSpaces: try consecutiveSpaces(facts, setting, &sink)
        default: break
        }
    }

    private func hardTabs(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let regions = facts.protectedRegions
        let ignored = Set(setting.options.strings("ignore_code_languages").map(Self.asciiLowercased))
        let skippedCode = LintRanges(facts.nodes(.codeBlock).compactMap { index -> SourceRange? in
            guard case .codeBlock(let info, _) = facts.document.nodes[index].data else { return nil }
            if !setting.options.flag("code_blocks") { return facts.document.nodes[index].range }
            let language = info.map { Self.asciiLowercased(String($0.prefix { $0 != " " && $0 != "\t" })) }
            return language.map(ignored.contains) == true ? facts.document.nodes[index].range : nil
        })
        let spaces = Array(repeating: UInt8(32), count: setting.options.integer("spaces_per_tab"))
        let text = LintRanges(facts.textSpans)
        var offset = 0
        while offset < source.count {
            guard source[offset] == 9 else { offset += 1; continue }
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            var end = offset
            while end < source.count, source[end] == 9 { end += 1 }
            let range = SourceRange(offset, end)
            offset = end
            if regions.opaque.contains(range) || skippedCode.contains(range) { continue }
            // Only a tab inside Markdown text is prose; after a list or quote
            // marker or in indentation it sets block structure.
            let safe = text.contains(range) && !regions.code.intersects(range) && !regions.html.intersects(range)
            try emit(range, setting: setting, sink: &sink,
                     fix: (range, Array(repeatElement(spaces, count: range.count).joined()), safe ? .safe : .reviewRequired))
        }
    }

    private func blankLines(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let regions = facts.protectedRegions
        let maximum = setting.options.integer("maximum")
        var run = 0
        for line in facts.contentLines {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard facts.isBlank(line), !regions.excludesLine(line) else { run = 0; continue }
            run += 1
            if run > maximum {
                try emit(line.range, setting: setting, sink: &sink, arguments: ["maximum": .integer(maximum)],
                         fix: (SourceRange(line.start, line.next), [], .safe))
            }
        }
    }

    private func finalNewline(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        guard let last = source.last, last != 10, last != 13 else { return }
        let line = facts.lines[facts.lines.count - 1]
        let ending = facts.lines.first { $0.next > $0.end }.map { Array(source[$0.end..<$0.next]) } ?? [10]
        let end = SourceRange(source.count, source.count)
        try emit(line.range, setting: setting, sink: &sink,
                 fix: (end, ending, facts.protectedRegions.opaque.contains(line.range) ? .reviewRequired : .safe))
    }

    private func lineEndings(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let opaque = facts.protectedRegions.opaque
        var expected: [UInt8]?
        switch setting.options.text("style") {
        case "lf": expected = [10]
        case "crlf": expected = [13, 10]
        default: break
        }
        for line in facts.lines where line.next > line.end {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let actual = Array(source[line.end..<line.next])
            guard let wanted = expected else { expected = actual; continue }
            guard actual != wanted else { continue }
            let range = SourceRange(line.end, line.next)
            try emit(range, setting: setting, sink: &sink,
                     arguments: ["expected": .string(Self.endingName(wanted)), "actual": .string(Self.endingName(actual))],
                     fix: (range, wanted, opaque.contains(range) ? .reviewRequired : .safe))
        }
    }

    private func indentation(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let regions = facts.protectedRegions
        let checkCode = setting.options.flag("code_blocks")
        var style = setting.options.text("style")
        for line in facts.contentLines {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let start = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
            var end = start
            while end < line.end, source[end] == 32 || source[end] == 9 { end += 1 }
            guard end > start, end < line.end else { continue }
            let range = SourceRange(start, end)
            if regions.opaque.contains(range) || regions.html.intersects(range) { continue }
            let inCode = regions.code.contains(range)
            if inCode && !checkCode { continue }
            let run = source[start..<end]
            if style == "consistent" { style = run.contains(9) ? "tabs" : "spaces" }
            var width = 0
            for byte in run { width = byte == 9 ? width + 4 - width % 4 : width + 1 }
            let wanted: [UInt8]
            if style == "tabs" {
                wanted = Array(repeating: 9, count: width / 4) + Array(repeating: 32, count: width % 4)
            } else {
                wanted = Array(repeating: 32, count: width)
            }
            guard !run.elementsEqual(wanted) else { continue }
            if style == "tabs", Self.isTabIndentation(run) { continue }
            try emit(range, setting: setting, sink: &sink, arguments: ["style": .string(style)],
                     fix: (range, wanted, inCode ? .reviewRequired : .safe))
        }
    }

    /// Tabs followed by fewer than four alignment spaces.
    private static func isTabIndentation(_ run: ArraySlice<UInt8>) -> Bool {
        let spaces = run.drop { $0 == 9 }
        return spaces.allSatisfy { $0 == 32 } && spaces.count < 4
    }

    private func consecutiveSpaces(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for span in facts.textSpans {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            var offset = span.lowerBound
            while offset < span.upperBound {
                guard source[offset] == 32 else { offset += 1; continue }
                var end = offset
                while end < span.upperBound, source[end] == 32 { end += 1 }
                defer { offset = end }
                guard end - offset >= 2, offset > span.lowerBound, end < span.upperBound,
                      ![UInt8(9), 10, 13].contains(source[offset - 1]),
                      ![UInt8(9), 10, 13].contains(source[end]) else { continue }
                let range = SourceRange(offset, end)
                try emit(range, setting: setting, sink: &sink, fix: (range, [32], .safe))
            }
        }
    }

    private static func endingName(_ bytes: [UInt8]) -> String {
        switch bytes {
        case [13, 10]: "CRLF"
        case [13]: "CR"
        default: "LF"
        }
    }

    static func asciiLowercased(_ text: String) -> String {
        String(decoding: text.utf8.map { (65...90).contains($0) ? $0 + 32 : $0 }, as: UTF8.self)
    }
}

/// Ranges that whitespace rules treat specially.
struct LintProtectedRegions {
    let code: LintRanges
    let html: LintRanges
    let opaque: LintRanges

    /// Whether a line lies inside code, an HTML block or opaque content.
    func excludesLine(_ line: LintLine) -> Bool {
        let range = SourceRange(line.start, line.next)
        return code.contains(range) || html.contains(range) || opaque.contains(range)
    }
}

extension RecommendedFacts {
    var protectedRegions: LintProtectedRegions {
        let all = document.nodes
        return LintProtectedRegions(
            code: LintRanges((nodes(.codeBlock) + nodes(.code)).map { document.nodes[$0].range }),
            html: LintRanges((nodes(.htmlBlock) + nodes(.htmlInline)).map { document.nodes[$0].range }),
            opaque: LintRanges(indices.compactMap { index -> SourceRange? in
                let node = all[index]
                if case .custom = node.data, node.kind != NodeKind("footnotes.definition") { return node.range }
                return nil
            }))
    }

    /// Source spans of Markdown text nodes; adjacent nodes form one span so
    /// that a run split between nodes is still found.
    var textSpans: [SourceRange] {
        var spans: [SourceRange] = []
        let segments = nodes(.text).flatMap { index -> [SourceRange] in
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        }.sorted { $0.lowerBound < $1.lowerBound }
        for segment in segments where !segment.isEmpty {
            if let last = spans.last, last.upperBound >= segment.lowerBound {
                spans[spans.count - 1] = SourceRange(last.lowerBound, max(last.upperBound, segment.upperBound))
            } else { spans.append(segment) }
        }
        return spans
    }

    /// Physical lines without the empty pseudo-line after a final line ending.
    var contentLines: ArraySlice<LintLine> {
        let values = lines
        if let last = values.last, last.start == document.source.count { return values.dropLast() }
        return values[...]
    }

    /// Only spaces or tabs, ignoring a leading byte-order mark.
    func isBlank(_ line: LintLine) -> Bool {
        let start = line.start == 0 && document.source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
        return document.source[min(start, line.end)..<line.end].allSatisfy { $0 == 32 || $0 == 9 }
    }
}
