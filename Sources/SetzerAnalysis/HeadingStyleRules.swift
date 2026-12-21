import SetzerSyntax

extension LintRuleID {
    public static let headingStyle = Self("gmsetzer.lint.heading-style")!
    public static let singleTopLevelHeading = Self("gmsetzer.lint.single-top-level-heading")!
    public static let headingTrailingPunctuation = Self("gmsetzer.lint.heading-trailing-punctuation")!
    public static let emphasisAsHeading = Self("gmsetzer.lint.emphasis-as-heading")!
    public static let firstLineHeading = Self("gmsetzer.lint.first-line-heading")!
}

/// Packet C3b (WP13b): heading style and document structure. Every rule
/// reads parsed headings and blocks; none changes parser behaviour.
extension RecommendedRule {
    static let headingStyleChoices = ["consistent", "atx", "atx_closed", "setext", "setext_with_atx", "setext_with_atx_closed"]
    static let titlePattern = LintValue.string(#"^\s*title\s*[:=]"#)

    static let headingStructure: [any LintRule] = [
        Self(id: .headingStyle, name: ("Heading style", "Überschriftenstil"),
             explanation: ("Headings use one style: open ATX, closed ATX or setext. `consistent` follows the first heading; the `setext_with_atx` styles require setext for levels 1–2 and ATX from level 3.",
                           "Überschriften verwenden einen Stil: offenes ATX, geschlossenes ATX oder Setext. `consistent` folgt der ersten Überschrift; die `setext_with_atx`-Stile verlangen Setext für Ebene 1–2 und ATX ab Ebene 3."),
             finding: ("Expected heading style {expected}; found {actual}.", "Überschriftenstil {expected} erwartet; {actual} gefunden."),
             category: .consistency, tags: ["headings"], foreign: ("MD003", "heading-style"),
             options: [("style", .choice(headingStyleChoices), .string("consistent"),
                        "Required style: consistent, atx, atx_closed, setext, setext_with_atx or setext_with_atx_closed.",
                        "Verlangter Stil: consistent, atx, atx_closed, setext, setext_with_atx oder setext_with_atx_closed.")]),
        Self(id: .singleTopLevelHeading, name: ("Single top-level heading", "Eine Hauptüberschrift"),
             explanation: ("When the first block is a top-level heading or front matter has a title, no further heading may use that level.",
                           "Ist der erste Block eine Hauptüberschrift oder hat das Front Matter einen Titel, darf keine weitere Überschrift diese Ebene verwenden."),
             finding: ("Heading “{text}” repeats the document title level {level}.", "Überschrift „{text}“ wiederholt die Titelebene {level} des Dokuments."),
             category: .structure, tags: ["headings"], foreign: ("MD025", "single-title"),
             options: [("front_matter_title", .regularExpression, titlePattern,
                        "Swift regex matching metadata title lines, ignoring case; empty disables title inference.",
                        "Swift-Regulärausdruck für Metadatentitel, ohne Groß-/Kleinschreibung; leer schaltet die Ableitung aus."),
                       ("level", .integer(in: 1...6), .integer(1), "Level of the title heading.", "Ebene der Titelüberschrift.")]),
        Self(id: .headingTrailingPunctuation, name: ("Heading trailing punctuation", "Satzzeichen am Überschriftenende"),
             explanation: ("Headings do not end with a configured punctuation character. A final entity or character reference such as `&copy;` is not punctuation.",
                           "Überschriften enden nicht mit einem eingestellten Satzzeichen. Eine abschließende Entität oder Zeichenreferenz wie `&copy;` ist kein Satzzeichen."),
             finding: ("Heading ends with punctuation “{punctuation}”.", "Überschrift endet mit Satzzeichen „{punctuation}“."),
             category: .structure, tags: ["headings"], foreign: ("MD026", "no-trailing-punctuation"),
             options: [("punctuation", .string, .string(".,;:!。，；：！"),
                        "Characters that may not end a heading; empty allows all.",
                        "Zeichen, die eine Überschrift nicht beenden dürfen; leer erlaubt alle.")], fixes: .reviewRequired),
        Self(id: .emphasisAsHeading, name: ("Emphasis used as heading", "Hervorhebung statt Überschrift"),
             explanation: ("A top-level single-line paragraph consisting only of emphasised or strong plain text acts as a heading; text ending in configured punctuation is exempt.",
                           "Ein einzeiliger Absatz auf oberster Ebene, der nur aus hervorgehobenem oder fettem einfachem Text besteht, wirkt wie eine Überschrift; Text mit eingestelltem Satzzeichen am Ende ist ausgenommen."),
             finding: ("Emphasis “{text}” is used instead of a heading.", "Hervorhebung „{text}“ wird statt einer Überschrift verwendet."),
             category: .structure, tags: ["emphasis", "headings"], foreign: ("MD036", "no-emphasis-as-heading"),
             options: [("punctuation", .string, .string(".,;:!?。，；：！？"),
                        "Final characters that mark the emphasis as a sentence, not a heading.",
                        "Zeichen am Ende, die die Hervorhebung als Satz statt als Überschrift kennzeichnen.")]),
        Self(id: .firstLineHeading, name: ("First line heading", "Überschrift in der ersten Zeile"),
             explanation: ("The first block is a heading of the configured level, or an HTML block starting with that `<h1>`–`<h6>` element. HTML comments and front matter are skipped; a front-matter title satisfies the rule.",
                           "Der erste Block ist eine Überschrift der eingestellten Ebene oder ein HTML-Block, der mit diesem `<h1>`–`<h6>`-Element beginnt. HTML-Kommentare und Front Matter werden übersprungen; ein Titel im Front Matter erfüllt die Regel."),
             finding: ("The document should start with a level {level} heading.", "Das Dokument sollte mit einer Überschrift der Ebene {level} beginnen."),
             category: .structure, tags: ["headings"], foreign: ("MD041", "first-line-heading"),
             options: [("allow_preamble", .boolean, .boolean(false),
                        "Allow content before the first top-level heading block.",
                        "Inhalt vor dem ersten Überschriftenblock auf oberster Ebene erlauben."),
                       ("front_matter_title", .regularExpression, titlePattern,
                        "Swift regex matching metadata title lines, ignoring case; empty disables title inference.",
                        "Swift-Regulärausdruck für Metadatentitel, ohne Groß-/Kleinschreibung; leer schaltet die Ableitung aus."),
                       ("level", .integer(in: 1...6), .integer(1), "Level of the first heading.", "Ebene der ersten Überschrift.")]),
    ]

    func headingStructure(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .headingStyle: try headingStyles(facts, setting, &sink)
        case .singleTopLevelHeading: try singleTitle(facts, setting, &sink)
        case .headingTrailingPunctuation: try trailingPunctuation(facts, setting, &sink)
        case .emphasisAsHeading: try emphasisHeadings(facts, setting, &sink)
        case .firstLineHeading: try firstBlockHeading(facts, setting, &sink)
        default: break
        }
    }

    // MARK: - Heading style

    private func headingStyles(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let style = setting.options.text("style")
        var first: String?
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard case .heading(let level) = facts.document.nodes[index].data else { continue }
            let actual = Self.spelling(facts, heading: index)
            let expected: String
            switch style {
            case "consistent":
                guard let established = first else { first = actual; continue }
                expected = established
            case "setext_with_atx": expected = level <= 2 ? "setext" : "atx"
            case "setext_with_atx_closed": expected = level <= 2 ? "setext" : "atx_closed"
            default: expected = style
            }
            guard actual != expected else { continue }
            try emit(Self.firstLine(facts, of: index), setting: setting, sink: &sink,
                     arguments: ["expected": .string(expected), "actual": .string(actual)])
        }
    }

    /// `setext` when the heading spans its underline line, otherwise `atx`
    /// or `atx_closed` by its source spelling. Empty headings count too.
    static func spelling(_ facts: RecommendedFacts, heading index: Int) -> String {
        let source = facts.document.source, node = facts.document.nodes[index]
        let line = facts.line(containing: node.range.lowerBound)
        if node.range.upperBound > line.next { return "setext" }
        var marker = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
        while marker < line.end, HeadingATX.space(source[marker]) { marker += 1 }
        guard let atx = HeadingATX(source, start: marker, end: line.end) else { return "setext" }
        let closed = atx.closeStart.map { HeadingATX.space(source[$0 - 1]) } == true
        return closed ? "atx_closed" : "atx"
    }

    /// The first physical line of a node from its start, without a BOM or trailing whitespace.
    static func firstLine(_ facts: RecommendedFacts, of index: Int) -> SourceRange {
        let source = facts.document.source, node = facts.document.nodes[index]
        let start = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
        var end = facts.line(containing: start).end
        while end > start, HeadingATX.space(source[end - 1]) { end -= 1 }
        return SourceRange(start, max(start, end))
    }

    // MARK: - Title and first block

    /// Top-level blocks in order, without front matter and HTML blocks that hold only comments.
    private static func leadingBlocks(_ facts: RecommendedFacts) -> [Int] {
        facts.document.children(of: 0).filter { index in
            let node = facts.document.nodes[index]
            if node.kind == NodeKind("frontmatter.block") { return false }
            if case .htmlBlock(let block) = node.data, onlyComments(Array(block.literal.utf8)) { return false }
            return true
        }
    }

    static func onlyComments(_ bytes: [UInt8]) -> Bool {
        var at = 0
        while true {
            while at < bytes.count, [UInt8(32), 9, 10, 13].contains(bytes[at]) { at += 1 }
            if at == bytes.count { return true }
            guard bytes[at...].starts(with: Array("<!--".utf8)) else { return false }
            at += 4
            // An unterminated comment runs to the end of its HTML block.
            while at < bytes.count, !bytes[at...].starts(with: Array("-->".utf8)) { at += 1 }
            at = min(bytes.count, at + 3)
        }
    }

    /// The level of an HTML block that starts with an `<h1>`–`<h6>` start tag.
    static func htmlHeadingLevel(_ facts: RecommendedFacts, block index: Int) -> Int? {
        guard case .htmlBlock(let block) = facts.document.nodes[index].data else { return nil }
        let bytes = Array(block.literal.utf8)
        var at = 0
        while at < bytes.count, bytes[at] == 32 || bytes[at] == 9 { at += 1 }
        guard at + 3 <= bytes.count, bytes[at] == 60, bytes[at + 1] | 0x20 == 104,
              (49...54).contains(bytes[at + 2]) else { return nil }
        if at + 3 < bytes.count, ![UInt8(32), 9, 10, 13, 62, 47].contains(bytes[at + 3]) { return nil }
        return Int(bytes[at + 2] - 48)
    }

    private func singleTitle(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let level = setting.options.integer("level")
        var title: Int?
        if !facts.frontMatterHasTitle(setting.options.text("front_matter_title")) {
            guard let first = Self.leadingBlocks(facts).first,
                  case .heading(let firstLevel) = facts.document.nodes[first].data, firstLevel == level else { return }
            title = first
        }
        for index in facts.nodes(.heading) where index != title {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard case .heading(let current) = facts.document.nodes[index].data, current == level else { continue }
            try emit(Self.firstLine(facts, of: index), setting: setting, sink: &sink,
                     arguments: ["text": .string(facts.text(index)), "level": .integer(level)])
        }
    }

    private func firstBlockHeading(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        if facts.frontMatterHasTitle(setting.options.text("front_matter_title")) { return }
        let level = setting.options.integer("level"), preamble = setting.options.flag("allow_preamble")
        for index in Self.leadingBlocks(facts) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let found: Int?
            if case .heading(let value) = facts.document.nodes[index].data { found = value }
            else { found = Self.htmlHeadingLevel(facts, block: index) }
            if found == nil && preamble { continue }
            if found != level {
                try emit(Self.firstLine(facts, of: index), setting: setting, sink: &sink, arguments: ["level": .integer(level)])
            }
            return
        }
    }

    // MARK: - Punctuation

    private func trailingPunctuation(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let marks = Set(setting.options.text("punctuation").unicodeScalars)
        guard !marks.isEmpty else { return }
        let source = facts.document.source
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard let last = facts.document.nodes[index].sourceSegments.last else { continue }
            var end = last.upperBound
            while end > last.lowerBound, HeadingATX.space(source[end - 1]) { end -= 1 }
            if Self.endsWithCharacterReference(source, start: last.lowerBound, end: end) { continue }
            var start = end
            while start > last.lowerBound, let (scalar, from) = Self.scalar(source, before: start, floor: last.lowerBound),
                  marks.contains(scalar) { start = from }
            guard start < end else { continue }
            let punctuation = String(decoding: source[start..<end], as: UTF8.self)
            // Whitespace before the marks goes with them, so removal leaves no trailing space.
            while start > last.lowerBound, let (scalar, from) = Self.scalar(source, before: start, floor: last.lowerBound),
                  scalar.properties.isWhitespace || scalar == "\u{FEFF}" { start = from }
            let range = SourceRange(start, end)
            try emit(range, setting: setting, sink: &sink, arguments: ["punctuation": .string(punctuation)],
                     fix: (range, [], .reviewRequired))
        }
    }

    /// `&name;`, `&#digits;` or `&#xhex;` at the end, whether or not the name is known.
    static func endsWithCharacterReference(_ source: [UInt8], start: Int, end: Int) -> Bool {
        guard end > start, source[end - 1] == 59 else { return false }
        func alphanumeric(_ byte: UInt8) -> Bool { (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte) }
        var at = end - 1
        while at > start, alphanumeric(source[at - 1]) { at -= 1 }
        guard at < end - 1, at > start else { return false }
        if source[at - 1] == 38 { return true }
        guard source[at - 1] == 35, at - 1 > start, source[at - 2] == 38 else { return false }
        let body = source[at..<(end - 1)]
        if body.allSatisfy({ (48...57).contains($0) }) { return true }
        return body.count > 1 && body.first! | 0x20 == 120
            && body.dropFirst().allSatisfy { (48...57).contains($0) || (97...102).contains($0 | 0x20) }
    }

    /// The Unicode scalar ending at `offset`, decoded without crossing `floor`.
    static func scalar(_ source: [UInt8], before offset: Int, floor: Int) -> (Unicode.Scalar, Int)? {
        var start = offset - 1
        while start > floor, source[start] & 0xC0 == 0x80 { start -= 1 }
        guard start >= floor else { return nil }
        let (length, valid) = LintUTF8.sequence(source, at: start, end: offset)
        guard valid, start + length == offset,
              let scalar = String(decoding: source[start..<offset], as: UTF8.self).unicodeScalars.first else {
            return nil
        }
        return (scalar, start)
    }

    // MARK: - Emphasis as heading

    private func emphasisHeadings(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let marks = Set(setting.options.text("punctuation").unicodeScalars)
        let source = facts.document.source, document = facts.document
        for paragraph in facts.nodes(.paragraph) where facts.parents[paragraph] == 0 {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = document.nodes[paragraph]
            let lineStart = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
            let line = facts.line(containing: lineStart)
            guard node.range.upperBound <= line.next else { continue }
            // Only the emphasis and HTML comments may fill the line, without gaps or indentation.
            let children = document.children(of: paragraph)
            var position = lineStart, emphasis: Int?
            for child in children {
                let value = document.nodes[child]
                guard value.range.lowerBound == position else { emphasis = nil; position = -1; break }
                position = value.range.upperBound
                switch value.data {
                case .emphasis where emphasis == nil, .strong where emphasis == nil: emphasis = child
                case .htmlInline(let literal) where literal.hasPrefix("<!--"): break
                default: emphasis = nil; position = -1
                }
                if position < 0 { break }
            }
            guard let emphasis, position == line.end else { continue }
            let parts = document.children(of: emphasis)
            guard !parts.isEmpty else { continue }
            var text = "", contiguous = document.nodes[parts[0]].range.lowerBound
            for part in parts {
                let value = document.nodes[part]
                guard case .text(let literal) = value.data, value.range.lowerBound == contiguous else { text = ""; break }
                text += literal; contiguous = value.range.upperBound
            }
            let first = document.nodes[parts[0]].range.lowerBound
            // Escapes and references decode to different text: not plain data.
            guard !text.isEmpty, Array(text.utf8) == Array(source[first..<contiguous]) else { continue }
            if let final = text.unicodeScalars.last, marks.contains(final) { continue }
            try emit(document.nodeRange(at: emphasis), setting: setting, sink: &sink, arguments: ["text": .string(text)])
        }
    }
}
