import SetzerSyntax

extension LintRuleID {
    public static let lineLength = Self("gmsetzer.lint.line-length")!
    public static let headingLength = Self("gmsetzer.lint.heading-length")!
}

/// Packet C2 length rules (WP12). Lengths count visible characters: extended
/// grapheme clusters of the decoded text, so `é` is one character whether it
/// is stored precomposed or as `e` plus a combining accent. A tab and each
/// invalid UTF-8 sequence count as one character; a line ending and a leading
/// byte-order mark do not count.
extension RecommendedRule {
    static let length: [any LintRule] = [
        Self(id: .lineLength, name: ("Line length", "Zeilenlänge"),
             explanation: ("Report lines longer than the limit in visible characters. By default a line is reported only when it has a space or tab at or after the limit, so long words and URLs pass; reference definitions, front matter and, unless strict, lines of only links or images are exempt.",
                           "Meldet Zeilen, die mehr sichtbare Zeichen als erlaubt haben. Standardmäßig nur, wenn ab der Grenze ein Leerzeichen oder Tabulator folgt, sodass lange Wörter und URLs bestehen; Referenzdefinitionen, Front Matter und, außer im strikten Modus, Zeilen nur aus Links oder Bildern sind ausgenommen."),
             finding: ("Line is {actual} characters long; at most {maximum} are allowed.",
                       "Zeile ist {actual} Zeichen lang; erlaubt sind höchstens {maximum}."),
             category: .metrics, tags: ["line_length"], foreign: ("MD013", "line-length"),
             options: [
                ("line_length", .integer(in: 1...Int.max), .integer(80), "Maximum characters per line.", "Höchstzahl Zeichen pro Zeile."),
                ("heading_line_length", .integer(in: 0...Int.max), .integer(0), "Maximum characters per heading line; 0 uses line_length.", "Höchstzahl Zeichen pro Überschriftenzeile; 0 übernimmt line_length."),
                ("code_block_line_length", .integer(in: 0...Int.max), .integer(0), "Maximum characters per code block line, fences included; 0 uses line_length.", "Höchstzahl Zeichen pro Codeblockzeile, Zäune eingeschlossen; 0 übernimmt line_length."),
                ("code_blocks", .boolean, .boolean(true), "Check code blocks.", "Codeblöcke prüfen."),
                ("tables", .boolean, .boolean(true), "Check tables.", "Tabellen prüfen."),
                ("headings", .boolean, .boolean(true), "Check headings.", "Überschriften prüfen."),
                ("strict", .boolean, .boolean(false), "Report every long line, also without a space or tab after the limit and also lines of only links or images.", "Jede zu lange Zeile melden, auch ohne Leerzeichen oder Tabulator nach der Grenze und auch Zeilen nur aus Links oder Bildern."),
                ("stern", .boolean, .boolean(false), "Report a long line that has a space or tab anywhere; long lines without spaces still pass.", "Eine zu lange Zeile melden, die irgendwo ein Leerzeichen oder einen Tabulator enthält; zu lange Zeilen ohne Leerzeichen bestehen weiterhin."),
             ]),
        Self(id: .headingLength, name: ("Heading length", "Überschriftenlänge"),
             explanation: ("Report headings whose text is longer than the limit in visible characters; markup and link destinations do not count.",
                           "Meldet Überschriften, deren Text mehr sichtbare Zeichen als erlaubt hat; Auszeichnungen und Linkziele zählen nicht."),
             finding: ("Heading text is {actual} characters long; at most {maximum} are allowed.",
                       "Überschriftentext ist {actual} Zeichen lang; erlaubt sind höchstens {maximum}."),
             category: .metrics, tags: ["headings"],
             options: [("maximum", .integer(in: 1...Int.max), .integer(60), "Maximum characters of heading text.", "Höchstzahl Zeichen im Überschriftentext.")]),
    ]

    func length(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .lineLength: try lineLength(facts, setting, &sink)
        case .headingLength: try headingLength(facts, setting, &sink)
        default: break
        }
    }

    private func lineLength(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let options = setting.options
        let strict = options.flag("strict"), stern = options.flag("stern")
        let lineLimit = options.integer("line_length")
        // 0, the default, follows `line_length`, as an unset value does in markdownlint.
        func limit(_ name: String) -> Int { options.integer(name) == 0 ? lineLimit : options.integer(name) }
        let source = facts.document.source
        let lines = facts.lines
        // A byte count is an upper bound for both character and UTF-16
        // length. No exemptions or link parsing are needed if every line fits.
        let smallestLimit = min(lineLimit, limit("heading_line_length"), limit("code_block_line_length"))
        if smallestLimit > 0 {
            var fits = true
            for line in lines {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                if line.end - line.start > smallestLimit { fits = false; break }
            }
            if fits { return }
        }
        // Line indices covered by each kind of block.
        func covered(_ kinds: [NodeKind]) -> Set<Int> {
            var result = Set<Int>()
            for kind in kinds {
                for index in facts.nodes(kind) {
                    let range = facts.document.nodeRange(at: index)
                    let first = lineIndex(facts, range.lowerBound)
                    let last = lineIndex(facts, max(range.lowerBound, range.upperBound - 1))
                    result.formUnion(first...last)
                }
            }
            return result
        }
        let code = covered([.codeBlock]), headings = covered([.heading]), tables = covered([.table])
        var exempt = covered([.referenceDefinition, NodeKind("frontmatter.block")])
        if setting.profile == .markdownlint {
            let definition = try! Regex<AnyRegexOutput>(#"^\s*\[[^\]]+\]:"#)
            for (index, line) in lines.enumerated() {
                let text = facts.sourceText(line.range)
                if text.contains(definition) { exempt.insert(index) }
            }
        }
        let linkLines = strict ? [] : linkOnlyLines(facts, markdownlint: setting.profile == .markdownlint)
        for (index, line) in lines.enumerated() where !exempt.contains(index) && !linkLines.contains(index) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let maximum: Int
            if code.contains(index) {
                guard options.flag("code_blocks") else { continue }
                maximum = limit("code_block_line_length")
            } else if headings.contains(index) {
                guard options.flag("headings") else { continue }
                maximum = limit("heading_line_length")
            } else {
                if tables.contains(index) && !options.flag("tables") { continue }
                maximum = lineLimit
            }
            let start = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? min(3, line.end) : line.start
            // Lines no longer than the limit in bytes cannot exceed it in characters.
            guard line.end - start > maximum else { continue }
            let starts = setting.profile == .markdownlint ? Self.utf16Starts(source, SourceRange(start, line.end))
                : Self.characterStarts(source, SourceRange(start, line.end))
            guard starts.count > maximum else { continue }
            let whitespace = { (from: Int) in source[from..<line.end].contains { $0 == 32 || $0 == 9 } }
            // A space or tab at or after the limit-th character is a break the author could use.
            guard strict || (stern ? whitespace(start) : whitespace(starts[maximum - 1])) else { continue }
            try emit(SourceRange(starts[maximum], line.end), setting: setting, sink: &sink,
                     arguments: ["actual": .integer(starts.count), "maximum": .integer(maximum)])
        }
    }

    private func headingLength(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let maximum = setting.options.integer("maximum")
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let count = facts.text(index).count
            guard count > maximum else { continue }
            // The heading without its trailing line ending.
            let range = facts.document.nodeRange(at: index)
            var end = range.upperBound
            let source = facts.document.source
            while end > range.lowerBound, source[end - 1] == 10 || source[end - 1] == 13 { end -= 1 }
            try emit(SourceRange(range.lowerBound, end), setting: setting, sink: &sink,
                     arguments: ["actual": .integer(count), "maximum": .integer(maximum)])
        }
    }

    /// Lines whose inline content is only bracketed links or images, possibly inside
    /// emphasis, strong or strikethrough: no text, code or inline HTML outside
    /// a link or image on the line. Container markers and table pipes are not
    /// inline content.
    private func linkOnlyLines(_ facts: RecommendedFacts, markdownlint: Bool = false) -> Set<Int> {
        let document = facts.document, source = document.source
        // Inline and reference links and images; autolinks and literal URLs are
        // text with a destination, as markdownlint treats them.
        var ranges: [SourceRange] = []
        for index in facts.nodes(.link) + facts.nodes(.image) {
            let range = document.nodeRange(at: index)
            guard source[range.lowerBound] == 91 || source[range.lowerBound] == 33 else { continue }
            var owner = index
            if markdownlint {
                var parent = facts.parents[index]
                while parent > 0 && [.emphasis, .strong].contains(document.nodeKind(at: parent)) {
                    owner = parent; parent = facts.parents[parent]
                }
            }
            ranges.append(document.nodeRange(at: owner))
        }
        let links = LintRanges(ranges)
        guard !links.values.isEmpty else { return [] }
        var candidates = Set<Int>()
        for range in links.values {
            candidates.formUnion(lineIndex(facts, range.lowerBound)...lineIndex(facts, max(range.lowerBound, range.upperBound - 1)))
        }
        // Lines with other inline content outside every link or image.
        var excluded = Set<Int>()
        for kind in [NodeKind.text, .code, .htmlInline] {
            for index in facts.nodes(kind) {
                let node = document.nodes[index]
                guard !links.contains(node.range) else { continue }
                for segment in kind == .text && !node.sourceSegments.isEmpty ? node.sourceSegments : [node.range] {
                    var offset = segment.lowerBound
                    while offset < segment.upperBound {
                        let byte = source[offset]
                        if byte != 32 && byte != 9 && byte != 10 && byte != 13
                            && !links.contains(SourceRange(offset, offset + 1)) {
                            excluded.insert(lineIndex(facts, offset))
                        }
                        offset += 1
                    }
                }
            }
        }
        return candidates.subtracting(excluded)
    }

    private func lineIndex(_ facts: RecommendedFacts, _ offset: Int) -> Int {
        let lines = facts.lines
        var low = 0, high = lines.count
        while low < high {
            let mid = (low + high) / 2
            if lines[mid].start <= offset { low = mid + 1 } else { high = mid }
        }
        return max(0, low - 1)
    }

    /// One source offset per UTF-16 code unit. Both surrogate units map to
    /// the complete source scalar, keeping diagnostic byte ranges valid.
    static func utf16Starts(_ source: [UInt8], _ range: SourceRange) -> [Int] {
        var starts: [Int] = [], at = range.lowerBound
        while at < range.upperBound {
            let (width, valid) = LintUTF8.sequence(source, at: at, end: range.upperBound)
            starts.append(at)
            if valid && width == 4 { starts.append(at) }
            at += width
        }
        return starts
    }

    /// Byte offsets at which the visible characters of `range` start. Valid
    /// runs are segmented into extended grapheme clusters; each maximal
    /// invalid UTF-8 subpart is one character.
    static func characterStarts(_ source: [UInt8], _ range: SourceRange) -> [Int] {
        var starts: [Int] = []
        var offset = range.lowerBound, runStart = offset
        func flush(_ end: Int) {
            guard runStart < end else { return }
            var position = runStart
            for character in String(decoding: source[runStart..<end], as: UTF8.self) {
                starts.append(position)
                position += character.utf8.count
            }
        }
        while offset < range.upperBound {
            let (length, valid) = LintUTF8.sequence(source, at: offset, end: range.upperBound)
            if !valid {
                flush(offset)
                starts.append(offset)
                runStart = offset + length
            }
            offset += length
        }
        flush(range.upperBound)
        return starts
    }
}
