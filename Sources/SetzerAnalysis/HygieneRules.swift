import SetzerSyntax

extension LintRuleID {
    public static let characterSpacing = Self("gmsetzer.lint.character-spacing")!
    public static let cjkLatinSpacing = Self("gmsetzer.lint.cjk-latin-spacing")!
    public static let ellipsisCharacter = Self("gmsetzer.lint.ellipsis-character")!
    public static let hyphenatedLineBreak = Self("gmsetzer.lint.hyphenated-line-break")!
    public static let invalidUTF8 = Self("gmsetzer.lint.invalid-utf8")!
    public static let invisibleCharacters = Self("gmsetzer.lint.invisible-characters")!
    public static let mojibake = Self("gmsetzer.lint.mojibake")!
    public static let mergeConflictMarkers = Self("gmsetzer.lint.merge-conflict-markers")!
    public static let unclosedHTMLComment = Self("gmsetzer.lint.unclosed-html-comment")!
}

/// Packet C1 text-hygiene rules (WP11b). Detection is deliberately conservative;
/// every proposed edit changes visible text or bytes and therefore needs review.
extension RecommendedRule {
    static let hygiene: [any LintRule] = [
        Self(id: .characterSpacing, name: ("Spacing around characters", "Abstand um Zeichen"),
             explanation: ("Report spaces or tabs before or after configured characters in Markdown text.",
                           "Meldet Leerzeichen oder Tabulatoren vor oder nach eingestellten Zeichen im Markdown-Text."),
             finding: ("Unexpected whitespace next to “{character}”.", "Unerwarteter Leerraum neben „{character}“."),
             category: .whitespace, tags: ["whitespace", "typography"],
             options: [("no_space_before", .string, .string(",.;:!?)]’”"),
                        "Characters that take no whitespace before them.", "Zeichen ohne Leerraum davor."),
                       ("no_space_after", .string, .string("([‘“"),
                        "Characters that take no whitespace after them.", "Zeichen ohne Leerraum danach."),
                       ("fullwidth", .boolean, .boolean(true),
                        "No whitespace around fullwidth forms and CJK punctuation.", "Kein Leerraum um Vollbreitenformen und CJK-Satzzeichen."),
                       ("dashes", .boolean, .boolean(false),
                        "No whitespace around en and em dashes.", "Kein Leerraum um Halbgeviert- und Geviertstriche.")],
             fixes: .reviewRequired),
        Self(id: .cjkLatinSpacing, name: ("CJK and Latin spacing", "Abstand zwischen CJK und Latein"),
             explanation: ("A Chinese, Japanese or Korean letter must not touch an ASCII letter or digit in Markdown text.",
                           "Ein chinesischer, japanischer oder koreanischer Buchstabe darf im Markdown-Text keinen ASCII-Buchstaben und keine Ziffer berühren."),
             finding: ("Missing space between CJK and Latin text.", "Fehlendes Leerzeichen zwischen CJK- und lateinischem Text."),
             category: .whitespace, tags: ["whitespace", "typography"], fixes: .reviewRequired),
        Self(id: .ellipsisCharacter, name: ("Ellipsis character", "Auslassungszeichen"),
             explanation: ("Three dots in Markdown text should be the ellipsis character.",
                           "Drei Punkte im Markdown-Text sollten das Auslassungszeichen sein."),
             finding: ("Three dots instead of “…”.", "Drei Punkte statt „…“."),
             category: .consistency, tags: ["typography"], fixes: .reviewRequired),
        Self(id: .hyphenatedLineBreak, name: ("Hyphenated line break", "Silbentrennung am Zeilenende"),
             explanation: ("A word split by a hyphen at a soft line break, as left by pasted text.",
                           "Ein Wort, das an einem weichen Zeilenumbruch mit Bindestrich getrennt ist, etwa aus eingefügtem Text."),
             finding: ("Word hyphenated across a line break.", "Wort über einen Zeilenumbruch getrennt."),
             category: .consistency, tags: ["typography"], fixes: .reviewRequired),
        Self(id: .invalidUTF8, name: ("Invalid UTF-8", "Ungültiges UTF-8"),
             explanation: ("Report each maximal invalid UTF-8 byte sequence; the bytes are never rewritten.",
                           "Meldet jede maximale ungültige UTF-8-Bytefolge; die Bytes werden nie umgeschrieben."),
             finding: ("Invalid UTF-8 byte sequence {bytes}.", "Ungültige UTF-8-Bytefolge {bytes}."),
             category: .structure, tags: ["encoding"]),
        Self(id: .invisibleCharacters, name: ("Invisible characters", "Unsichtbare Zeichen"),
             explanation: ("Report control characters and, in suspicious positions, invisible format characters.",
                           "Meldet Steuerzeichen und an verdächtigen Stellen unsichtbare Formatzeichen."),
             finding: ("Invisible character {code}.", "Unsichtbares Zeichen {code}."),
             category: .structure, tags: ["encoding"],
             options: [("strict", .boolean, .boolean(false),
                        "Report every invisible character, not only suspicious positions.",
                        "Jedes unsichtbare Zeichen melden, nicht nur an verdächtigen Stellen."),
                       ("allowed", .stringList, .array([]),
                        "Code points to ignore, written as U+XXXX.", "Zu ignorierende Codepunkte in der Form U+XXXX.")],
             fixes: .reviewRequired),
        Self(id: .mojibake, name: ("Mojibake", "Zeichensalat"),
             explanation: ("Report text that reads like UTF-8 decoded as Windows-1252 or Latin-1.",
                           "Meldet Text, der wie als Windows-1252 oder Latin-1 gelesenes UTF-8 aussieht."),
             finding: ("Possible mojibake; probably “{text}”.", "Möglicher Zeichensalat; vermutlich „{text}“."),
             category: .structure, tags: ["encoding"],
             options: [("ignored", .stringList, .array([]), "Exact sequences to ignore.", "Genau diese Zeichenfolgen ignorieren."),
                       ("code_blocks", .boolean, .boolean(false), "Check code blocks and code spans too.", "Auch Codeblöcke und Inline-Code prüfen.")],
             fixes: .reviewRequired),
        Self(id: .mergeConflictMarkers, name: ("Merge conflict markers", "Merge-Konfliktmarker"),
             explanation: ("Report unresolved conflict markers at line start, also inside code.",
                           "Meldet ungelöste Konfliktmarker am Zeilenanfang, auch in Code."),
             finding: ("Unresolved merge conflict marker.", "Ungelöster Merge-Konfliktmarker."),
             category: .structure, tags: ["encoding"]),
        Self(id: .unclosedHTMLComment, name: ("Unclosed HTML comment", "Nicht geschlossener HTML-Kommentar"),
             explanation: ("An HTML comment opener without a closing “-->” hides or publishes text unexpectedly.",
                           "Ein HTML-Kommentaranfang ohne schließendes „-->“ verbirgt oder veröffentlicht Text unerwartet."),
             finding: ("HTML comment is not closed.", "HTML-Kommentar ist nicht geschlossen."),
             category: .structure, tags: ["html"]),
    ]

    func hygiene(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .characterSpacing: try characterSpacing(facts, setting, &sink)
        case .cjkLatinSpacing: try cjkSpacing(facts, setting, &sink)
        case .ellipsisCharacter: try ellipsis(facts, setting, &sink)
        case .hyphenatedLineBreak: try hyphenation(facts, setting, &sink)
        case .invalidUTF8: try invalidUTF8(facts, setting, &sink)
        case .invisibleCharacters: try invisible(facts, setting, &sink)
        case .mojibake: try mojibake(facts, setting, &sink)
        case .mergeConflictMarkers: try conflicts(facts, setting, &sink)
        case .unclosedHTMLComment: try unclosedComments(facts, setting, &sink)
        default: break
        }
    }

    // MARK: Typography

    private func characterSpacing(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let before = Set(setting.options.text("no_space_before").unicodeScalars)
        let after = Set(setting.options.text("no_space_after").unicodeScalars)
        let fullwidth = setting.options.flag("fullwidth"), dashes = setting.options.flag("dashes")
        func around(_ scalar: Unicode.Scalar) -> Bool {
            let value = scalar.value
            return fullwidth && ((0xFF01...0xFFEF).contains(value) || (0x3001...0x303F).contains(value))
                || dashes && (value == 0x2013 || value == 0x2014)
        }
        var reported: Set<Int> = []
        for span in facts.proseSpans {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            // ASCII cannot match fullwidth or dash options. Scan gaps rather
            // than allocating and classifying every scalar. Whitespace keys
            // retain the scalar path, which can report overlapping sub-runs.
            if !before.contains(" ") && !before.contains("\t")
                && !after.contains(" ") && !after.contains("\t")
                && source[span.lowerBound..<span.upperBound].allSatisfy({ $0 < 128 }) {
                var at = span.lowerBound
                while at < span.upperBound {
                    guard source[at] == 32 || source[at] == 9 else { at += 1; continue }
                    let start = at
                    while at < span.upperBound, source[at] == 32 || source[at] == 9 { at += 1 }
                    let left = start > span.lowerBound && at < span.upperBound
                        && after.contains(Unicode.Scalar(source[start - 1]))
                    let right = at < span.upperBound && start > 0
                        && source[start - 1] != 10 && source[start - 1] != 13
                        && before.contains(Unicode.Scalar(source[at]))
                    // The preceding character is visited first in the scalar
                    // path and owns the message when both ends match.
                    let character = left ? source[start - 1] : right ? source[at] : nil
                    if let character, reported.insert(start).inserted {
                        let run = SourceRange(start, at)
                        try emit(run, setting: setting, sink: &sink,
                                 arguments: ["character": .string(String(Unicode.Scalar(character)))],
                                 fix: (run, [], .reviewRequired))
                    }
                }
                continue
            }
            let scalars = LintUTF8.scalars(source, in: span)
            for item in scalars {
                var runs: [SourceRange] = []
                if before.contains(item.scalar) || around(item.scalar) {
                    var start = item.range.lowerBound
                    while start > span.lowerBound, source[start - 1] == 32 || source[start - 1] == 9 { start -= 1 }
                    // Whitespace that starts a line is indentation, not spacing.
                    if start < item.range.lowerBound, start > 0, source[start - 1] != 10, source[start - 1] != 13 {
                        runs.append(SourceRange(start, item.range.lowerBound))
                    }
                }
                if after.contains(item.scalar) || around(item.scalar) {
                    var end = item.range.upperBound
                    while end < span.upperBound, source[end] == 32 || source[end] == 9 { end += 1 }
                    if end > item.range.upperBound, end < span.upperBound { runs.append(SourceRange(item.range.upperBound, end)) }
                }
                for run in runs where reported.insert(run.lowerBound).inserted {
                    try emit(run, setting: setting, sink: &sink, arguments: ["character": .string(String(item.scalar))],
                             fix: (run, [], .reviewRequired))
                }
            }
        }
    }

    private func cjkSpacing(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        func latin(_ scalar: Unicode.Scalar) -> Bool {
            (48...57).contains(scalar.value) || (65...90).contains(scalar.value) || (97...122).contains(scalar.value)
        }
        for span in facts.proseSpans {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            // CJK letters are non-ASCII; an ASCII-only span cannot emit here.
            if facts.document.source[span.lowerBound..<span.upperBound].allSatisfy({ $0 < 128 }) { continue }
            let scalars = LintUTF8.scalars(facts.document.source, in: span)
            for (left, right) in zip(scalars, scalars.dropFirst()) {
                guard Self.isCJKLetter(left.scalar) && latin(right.scalar) || latin(left.scalar) && Self.isCJKLetter(right.scalar)
                else { continue }
                let boundary = SourceRange(right.range.lowerBound, right.range.lowerBound)
                try emit(SourceRange(left.range.lowerBound, right.range.upperBound), setting: setting, sink: &sink,
                         fix: (boundary, [32], .reviewRequired))
            }
        }
    }

    /// Han, Hiragana, Katakana and Hangul letters; punctuation and fullwidth
    /// forms are not letters here.
    static func isCJKLetter(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x3040...0x309F, 0x30A0...0x30FA, 0x30FC...0x30FF, 0x31F0...0x31FF, 0x3400...0x4DBF, 0x4E00...0x9FFF,
             0xF900...0xFAFF, 0x20000...0x323AF, 0x1100...0x11FF, 0x3131...0x318E, 0xAC00...0xD7A3:
            return true
        default:
            return false
        }
    }

    private func ellipsis(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for span in facts.proseSpans {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            var offset = span.lowerBound
            while offset < span.upperBound {
                guard source[offset] == 46 else { offset += 1; continue }
                var end = offset
                while end < span.upperBound, source[end] == 46 { end += 1 }
                defer { offset = end }
                // Exactly three dots; longer runs and escaped dots are deliberate.
                guard end - offset == 3, offset == 0 || source[offset - 1] != 92 else { continue }
                let range = SourceRange(offset, end)
                try emit(range, setting: setting, sink: &sink, fix: (range, Array("…".utf8), .reviewRequired))
            }
        }
    }

    private func hyphenation(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let prose = LintRanges(facts.proseSpans)
        for index in facts.nodes(.softBreak) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard let next = node.nextSibling, facts.document.nodes[next].kind == .text else { continue }
            let following = facts.document.nodes[next].range.lowerBound
            var end = node.range.lowerBound
            while end > 0, source[end - 1] == 32 || source[end - 1] == 9 { end -= 1 }
            let hyphen: Int
            if end >= 1, source[end - 1] == 45 { hyphen = end - 1 }
            else if end >= 3, source[(end - 3)..<end].elementsEqual([0xE2, 0x80, 0x90]) { hyphen = end - 3 }
            else { continue }
            guard prose.contains(SourceRange(hyphen, end)),
                  let previous = LintUTF8.scalar(endingAt: hyphen, in: source), previous.properties.isAlphabetic,
                  previous.value != 45,
                  let first = LintUTF8.scalars(source, in: SourceRange(following, min(following + 4, source.count))).first,
                  first.scalar.properties.isLowercase else { continue }
            try emit(SourceRange(hyphen, node.range.upperBound), setting: setting, sink: &sink,
                     fix: (SourceRange(hyphen, following), [], .reviewRequired))
        }
    }

    // MARK: Encoding and integrity

    private func invalidUTF8(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        var offset = 0
        while offset < source.count {
            let (length, valid) = LintUTF8.sequence(source, at: offset, end: source.count)
            defer { offset += length }
            guard !valid else { continue }
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let bytes = source[offset..<(offset + length)].map { "0x" + Self.hex($0, width: 2) }.joined(separator: " ")
            try emit(SourceRange(offset, offset + length), setting: setting, sink: &sink, arguments: ["bytes": .string(bytes)])
        }
    }

    private func invisible(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let strict = setting.options.flag("strict")
        let allowed = Set(setting.options.strings("allowed").compactMap(Self.codePoint))
        /// Hidden, ignoring the byte-order mark at the document start.
        func hidden(_ scalar: Unicode.Scalar?, at start: Int) -> Bool {
            guard let scalar else { return false }
            return Self.isInvisible(scalar) && !(start == 0 && scalar.value == 0xFEFF)
        }
        var offset = 0, checked = 0
        while offset < source.count {
            let (length, valid) = LintUTF8.sequence(source, at: offset, end: source.count)
            defer { offset += length }
            let lead = source[offset]
            guard valid, lead < 0x20 || lead >= 0x7F, let scalar = LintUTF8.decode(source, at: offset, length: length),
                  hidden(scalar, at: offset), !allowed.contains(scalar.value) else { continue }
            checked += 1
            if checked & 0xFF == 0, sink.isCancelled() { throw LintStop.cancelled }
            let previous = LintUTF8.scalar(endingAt: offset, in: source)
            let previousStart = offset - (previous.map { String($0).utf8.count } ?? 0)
            let nextOffset = offset + length
            var next: Unicode.Scalar?
            if nextOffset < source.count {
                let (nextLength, nextValid) = LintUTF8.sequence(source, at: nextOffset, end: source.count)
                if nextValid { next = LintUTF8.decode(source, at: nextOffset, length: nextLength) }
            }
            let blankBefore = offset == 0 || previous?.properties.isWhitespace == true
            let blankAfter = nextOffset == source.count || next?.properties.isWhitespace == true
            var report = strict || scalar.properties.generalCategory == .control
            if !report {
                let selector = (0xFE00...0xFE0F).contains(scalar.value) || (0xE0100...0xE01EF).contains(scalar.value)
                // A variation selector after a visible base forms one glyph.
                report = selector ? blankBefore || hidden(previous, at: previousStart)
                    : blankBefore || blankAfter || hidden(previous, at: previousStart) || hidden(next, at: nextOffset)
            }
            guard report else { continue }
            let range = SourceRange(offset, nextOffset)
            try emit(range, setting: setting, sink: &sink,
                     arguments: ["code": .string("U+" + Self.hex(scalar.value, width: 4))],
                     fix: (range, [], .reviewRequired))
        }
    }

    /// Controls other than tab and line endings, format characters and default-ignorable code points.
    static func isInvisible(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 9, 10, 13: return false
        default: break
        }
        let properties = scalar.properties
        return properties.generalCategory == .control || properties.generalCategory == .format
            || properties.isDefaultIgnorableCodePoint
    }

    private func mojibake(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let ignored = Set(setting.options.strings("ignored"))
        let excluded = setting.options.flag("code_blocks") ? LintRanges([]) : facts.protectedRegions.code
        var offset = 0, checked = 0
        while offset < source.count {
            guard source[offset] >= 0xC2 else { offset += 1; continue }
            var decoded: [UInt8] = [], end = offset
            // Join adjacent mis-decoded sequences into one finding.
            while let (next, bytes) = Self.misdecoded(source, at: end) { decoded += bytes; end = next }
            guard end > offset else {
                offset += LintUTF8.sequence(source, at: offset, end: source.count).length
                continue
            }
            checked += 1
            if checked & 0xFF == 0, sink.isCancelled() { throw LintStop.cancelled }
            let range = SourceRange(offset, end)
            offset = end
            if excluded.intersects(range) || ignored.contains(facts.sourceText(range)) { continue }
            try emit(range, setting: setting, sink: &sink,
                     arguments: ["text": .string(String(decoding: decoded, as: UTF8.self))],
                     fix: (range, decoded, .reviewRequired))
        }
    }

    /// A multi-byte UTF-8 sequence that was decoded byte by byte as
    /// Windows-1252 or Latin-1: the end offset of the mis-decoded scalars and
    /// the original bytes.
    static func misdecoded(_ source: [UInt8], at start: Int) -> (Int, [UInt8])? {
        var bytes: [UInt8] = [], offset = start
        while bytes.count < 4, offset < source.count {
            let (length, valid) = LintUTF8.sequence(source, at: offset, end: source.count)
            guard valid, length > 1, let scalar = LintUTF8.decode(source, at: offset, length: length),
                  let byte = legacyByte(scalar) else { return nil }
            if bytes.isEmpty ? byte < 0xC2 : !(0x80...0xBF).contains(byte) { return nil }
            bytes.append(byte)
            offset += length
            let (found, complete) = LintUTF8.sequence(bytes, at: 0, end: bytes.count)
            if complete && found == bytes.count && found > 1 { return (offset, bytes) }
            if !complete && found < bytes.count { return nil }
        }
        return nil
    }

    /// The single byte a scalar came from when bytes were read as Windows-1252,
    /// with Latin-1 for the five bytes Windows-1252 leaves undefined.
    static func legacyByte(_ scalar: Unicode.Scalar) -> UInt8? {
        let value = scalar.value
        if (0x80...0xFF).contains(value) { return UInt8(value) }
        return windows1252[value]
    }

    private static let windows1252: [UInt32: UInt8] = [
        0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87,
        0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91,
        0x2019: 0x92, 0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97, 0x02DC: 0x98,
        0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B, 0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F,
    ]

    private func conflicts(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        var open = false
        for line in facts.contentLines {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let bytes = source[line.start..<line.end]
            guard let first = bytes.first, [UInt8(60), 61, 62, 124].contains(first) else { continue }
            let width = bytes.prefix { $0 == first }.count
            guard width >= 7 else { continue }
            let rest = bytes.dropFirst(width)
            let labelled = rest.isEmpty || rest.first == 32 || rest.first == 9
            let marker: Bool
            switch first {
            case 60: marker = labelled; if marker { open = true }          // <<<<<<<
            case 124: marker = labelled && open                            // ||||||| base
            case 61: marker = open && rest.allSatisfy { $0 == 32 || $0 == 9 } // =======
            default: marker = labelled && open; if marker { open = false }  // >>>>>>>
            }
            if marker { try emit(line.range, setting: setting, sink: &sink) }
        }
    }

    private func unclosedComments(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let opener: [UInt8] = Array("<!--".utf8), closer: [UInt8] = Array("-->".utf8)
        var openers: [Int] = []
        for index in facts.nodes(.htmlBlock) {
            guard case .htmlBlock(let block) = facts.document.nodes[index].data, block.kind == .comment else { continue }
            let range = facts.document.nodes[index].range
            guard let start = Self.find(opener, in: source, from: range.lowerBound, to: range.upperBound) else { continue }
            // `<!-->` and `<!--->` close themselves: the closer may reuse the opener's dashes.
            if Self.find(closer, in: source, from: start + 2, to: range.upperBound) == nil { openers.append(start) }
        }
        for span in facts.proseSpans {
            var offset = span.lowerBound
            while let start = Self.find(opener, in: source, from: offset, to: span.upperBound) {
                if start == 0 || source[start - 1] != 92 { openers.append(start) }
                offset = start + opener.count
            }
        }
        for start in openers.sorted() {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            try emit(SourceRange(start, start + opener.count), setting: setting, sink: &sink)
        }
    }

    // MARK: Helpers

    private static func find(_ needle: [UInt8], in bytes: [UInt8], from start: Int, to end: Int) -> Int? {
        guard end - start >= needle.count else { return nil }
        var offset = start
        while offset + needle.count <= end {
            if bytes[offset] == needle[0], bytes[offset..<(offset + needle.count)].elementsEqual(needle) { return offset }
            offset += 1
        }
        return nil
    }

    static func hex<Value: BinaryInteger>(_ value: Value, width: Int) -> String {
        let digits = String(value, radix: 16, uppercase: true)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// `U+XXXX` (four to six hex digits) to a scalar value.
    static func codePoint(_ text: String) -> UInt32? {
        guard text.hasPrefix("U+") || text.hasPrefix("u+") else { return nil }
        let digits = text.dropFirst(2)
        guard (4...6).contains(digits.count) else { return nil }
        return UInt32(digits, radix: 16)
    }
}

extension RecommendedFacts {
    /// Text spans that render as prose: Markdown text outside autolinks,
    /// whose visible text is a URL.
    var proseSpans: [SourceRange] {
        let source = document.source
        return LintSpans.merged(nodes(.text).filter { index in
            var parent = parents[index]
            while parent > 0 {
                let node = document.nodes[parent]
                if node.kind == .link, source[node.range.lowerBound] != 91 { return false }
                parent = parents[parent]
            }
            return true
        }.flatMap { index -> [SourceRange] in
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        })
    }
}

enum LintSpans {
    /// Sorted ranges with touching or overlapping ones joined.
    static func merged(_ ranges: [SourceRange]) -> [SourceRange] {
        var spans: [SourceRange] = []
        for segment in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) where !segment.isEmpty {
            if let last = spans.last, last.upperBound >= segment.lowerBound {
                spans[spans.count - 1] = SourceRange(last.lowerBound, max(last.upperBound, segment.upperBound))
            } else { spans.append(segment) }
        }
        return spans
    }
}

/// UTF-8 validation by maximal subparts (Unicode Table 3-7), independent of
/// Foundation, with original byte ranges for every decoded scalar.
enum LintUTF8 {
    struct Item {
        let scalar: Unicode.Scalar
        let range: SourceRange
    }

    /// The length of the valid sequence at `offset`, or of its maximal invalid subpart.
    static func sequence(_ bytes: [UInt8], at offset: Int, end: Int) -> (length: Int, valid: Bool) {
        let lead = bytes[offset]
        if lead < 0x80 { return (1, true) }
        let needed: Int
        var low: UInt8 = 0x80, high: UInt8 = 0xBF
        switch lead {
        case 0xC2...0xDF: needed = 1
        case 0xE0: needed = 2; low = 0xA0
        case 0xE1...0xEC, 0xEE, 0xEF: needed = 2
        case 0xED: needed = 2; high = 0x9F
        case 0xF0: needed = 3; low = 0x90
        case 0xF1...0xF3: needed = 3
        case 0xF4: needed = 3; high = 0x8F
        default: return (1, false)
        }
        for position in 1...needed {
            guard offset + position < end else { return (position, false) }
            let byte = bytes[offset + position]
            let range: ClosedRange<UInt8> = position == 1 ? low...high : 0x80...0xBF
            guard range.contains(byte) else { return (position, false) }
        }
        return (needed + 1, true)
    }

    /// Valid scalars inside `range`; invalid bytes are skipped.
    static func scalars(_ bytes: [UInt8], in range: SourceRange) -> [Item] {
        var result: [Item] = [], offset = range.lowerBound
        while offset < range.upperBound {
            let (length, valid) = sequence(bytes, at: offset, end: range.upperBound)
            if valid, let scalar = decode(bytes, at: offset, length: length) {
                result.append(Item(scalar: scalar, range: SourceRange(offset, offset + length)))
            }
            offset += length
        }
        return result
    }

    /// The valid scalar that ends right before `offset`, if any.
    static func scalar(endingAt offset: Int, in bytes: [UInt8]) -> Unicode.Scalar? {
        for length in 1...4 where offset - length >= 0 {
            let start = offset - length
            let (found, valid) = sequence(bytes, at: start, end: offset)
            if valid && found == length { return decode(bytes, at: start, length: length) }
        }
        return nil
    }

    static func decode(_ bytes: [UInt8], at offset: Int, length: Int) -> Unicode.Scalar? {
        let lead = UInt32(bytes[offset])
        var value: UInt32
        switch length {
        case 1: return Unicode.Scalar(lead)
        case 2: value = lead & 0x1F
        case 3: value = lead & 0x0F
        default: value = lead & 0x07
        }
        for position in 1..<length { value = value << 6 | UInt32(bytes[offset + position] & 0x3F) }
        return Unicode.Scalar(value)
    }
}
