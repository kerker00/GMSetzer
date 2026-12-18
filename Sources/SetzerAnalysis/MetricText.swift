import SetzerSyntax

/// Decoded prose with scalar provenance. Changed spellings (entities/escapes)
/// retain their whole contributing leaf range; only exact contiguous source
/// matches can receive replacement proposals.
struct MetricText: Sendable {
    struct Unit: Sendable { let scalar: Unicode.Scalar; let range: SourceRange; let exact: Bool }
    struct Word: Sendable {
        let text: String
        let start: Int
        let end: Int
    }
    let units: [Unit]
    let text: String
    let words: [Word]
    let sentences: Int
    let characters: Int

    struct Projection: Sendable { let units: [Unit]; let text: String }

    init(_ units: [Unit]) { self.init(Projection(units: units, text: Self.spelling(units))) }

    init(_ projection: Projection) {
        units = projection.units
        text = projection.text
        characters = text.count
        var words: [Word] = [], at = 0
        while at < units.count {
            guard Self.word(units[at].scalar) else { at += 1; continue }
            let start = at; at += 1
            while at < units.count {
                if Self.word(units[at].scalar) { at += 1 }
                else if [UInt32(39), 0x2019].contains(units[at].scalar.value), at + 1 < units.count, Self.word(units[at + 1].scalar) { at += 2 }
                else { break }
            }
            let value = Self.spelling(units[start..<at])
            words.append(.init(text: value, start: start, end: at))
        }
        self.words = words
        var count = 0, pending = false, wordAt = 0
        for index in units.indices {
            if wordAt < words.count, words[wordAt].start == index { pending = true; wordAt += 1 }
            let scalar = units[index].scalar.value
            if [UInt32(46), 33, 63, 0x3002, 0xFF01, 0xFF1F].contains(scalar) {
                let decimal = scalar == 46 && index > 0 && index + 1 < units.count
                    && units[index - 1].scalar.properties.numericType == .decimal
                    && units[index + 1].scalar.properties.numericType == .decimal
                if !decimal, pending { count += 1; pending = false }
            }
        }
        sentences = count + (pending ? 1 : 0)
    }

    /// Initialize String storage directly, without a temporary byte array per
    /// word. Capacity and written bytes come from the same immutable scalars.
    private static func spelling<C: Collection>(_ units: C) -> String where C.Element == Unit {
        let capacity = units.reduce(0) { $0 + ($1.scalar.value < 128 ? 1 : $1.scalar.utf8.count) }
        return String(unsafeUninitializedCapacity: capacity) { bytes in
            var at = 0
            for unit in units {
                if unit.scalar.value < 128 { bytes[at] = UInt8(unit.scalar.value); at += 1 }
                else { for byte in unit.scalar.utf8 { bytes[at] = byte; at += 1 } }
            }
            return at
        }
    }

    static func word(_ scalar: Unicode.Scalar) -> Bool {
        let value = scalar.value
        if value < 128 {
            return (value >= 65 && value <= 90) || (value >= 97 && value <= 122)
                || (value >= 48 && value <= 57) || value == 95
        }
        if scalar.value == 95 || scalar.properties.isAlphabetic { return true }
        switch scalar.properties.generalCategory {
        case .decimalNumber, .letterNumber, .otherNumber, .nonspacingMark, .spacingMark, .enclosingMark: return true
        default: return false
        }
    }
    func wordPosition(_ index: Int) -> Bool {
        let scalar = units[index].scalar
        return Self.word(scalar) || ([UInt32(39), 0x2019].contains(scalar.value) && index > 0 && index + 1 < units.count
            && Self.word(units[index - 1].scalar) && Self.word(units[index + 1].scalar))
    }

    func range(_ start: Int, _ end: Int) -> SourceRange {
        SourceRange(units[start].range.lowerBound, units[end - 1].range.upperBound)
    }
    func literalRange(_ start: Int, _ end: Int, source: [UInt8]) -> SourceRange? {
        guard start < end else { return nil }
        let values = units[start..<end]
        var next = values.first!.range.lowerBound
        for unit in values {
            guard unit.exact, unit.range.lowerBound == next else { return nil }
            next = unit.range.upperBound
        }
        let range = SourceRange(values.first!.range.lowerBound, next)
        let bytes = values.flatMap { Array(String($0.scalar).utf8) }
        return source[range.lowerBound..<range.upperBound].elementsEqual(bytes) ? range : nil
    }

    static func build(_ facts: RecommendedFacts, node: Int, raw: Bool = false,
                      isCancelled: @Sendable () -> Bool) throws -> Self {
        Self(try project(facts, node: node, raw: raw, isCancelled: isCancelled))
    }

    static func project(_ facts: RecommendedFacts, node: Int, raw: Bool = false,
                        isCancelled: @Sendable () -> Bool) throws -> Projection {
        let document = facts.document
        var units: [Unit] = [], pending = [node], remaining = 1_000_000
        func append(_ text: String, ranges: [SourceRange], fallback: SourceRange) throws {
            let count = text.utf8.count
            guard count <= remaining else { throw LintUnsupportedSyntax(.metricTextProjectionLimit) }
            remaining -= count
            if ranges.count == 1, let range = ranges.first, range.count == count,
               document.source[range.lowerBound..<range.upperBound].elementsEqual(text.utf8) {
                // Byte equality with String proves valid UTF-8 and a contiguous
                // mapping, so scalar widths give exact provenance directly.
                var offset = range.lowerBound
                for scalar in text.unicodeScalars {
                    let end = offset + scalar.utf8.count
                    units.append(.init(scalar: scalar, range: SourceRange(offset, end), exact: true))
                    offset = end
                }
                return
            }
            let source = ranges.flatMap { Array(document.source[$0.lowerBound..<$0.upperBound]) }
            let exact = source.elementsEqual(text.utf8)
            let mapped = exact || String(decoding: source, as: UTF8.self).utf8.elementsEqual(text.utf8)
            var segment = 0, offset = ranges.first?.lowerBound ?? fallback.lowerBound, rawAt = 0
            for scalar in text.unicodeScalars {
                let (size, valid) = mapped && rawAt < source.count ? LintUTF8.sequence(source, at: rawAt, end: source.count) : (scalar.utf8.count, false)
                if mapped {
                    while segment < ranges.count, offset == ranges[segment].upperBound {
                        segment += 1; if segment < ranges.count { offset = ranges[segment].lowerBound }
                    }
                }
                if mapped, segment < ranges.count, size <= ranges[segment].upperBound - offset {
                    units.append(.init(scalar: scalar, range: SourceRange(offset, offset + size), exact: valid))
                } else { units.append(.init(scalar: scalar, range: fallback, exact: false)) }
                if mapped {
                    rawAt += size
                    var left = size
                    while left > 0, segment < ranges.count {
                        let consumed = min(left, ranges[segment].upperBound - offset)
                        left -= consumed; offset += consumed
                        if left > 0 { segment += 1; if segment < ranges.count { offset = ranges[segment].lowerBound } }
                    }
                }
            }
        }
        if raw {
            let value = document.nodes[node]
            let ranges = value.sourceSegments.isEmpty ? [value.range] : value.sourceSegments
            guard ranges.reduce(0, { $0 + $1.count }) <= remaining else { throw LintUnsupportedSyntax(.metricRawProjectionLimit) }
            try append(String(decoding: ranges.flatMap { Array(document.source[$0.lowerBound..<$0.upperBound]) }, as: UTF8.self), ranges: ranges, fallback: value.range)
        } else {
            while let next = pending.popLast() {
                if isCancelled() { throw LintStop.cancelled }
                let value = document.nodes[next]
                switch value.data {
                case .text(let text):
                    try append(text, ranges: value.sourceSegments.isEmpty ? [value.range] : value.sourceSegments, fallback: value.range)
                case .softBreak, .hardBreak:
                    units.append(.init(scalar: " ", range: value.range, exact: false))
                case .code, .codeBlock, .htmlInline, .htmlBlock, .custom, .image:
                    // A barrier prevents matches/words from joining across an
                    // excluded region. Image alternative text is excluded too.
                    units.append(.init(scalar: "\0", range: value.range, exact: false))
                case .link where value.range.isEmpty || document.source[value.range.lowerBound] != 91:
                    units.append(.init(scalar: "\0", range: value.range, exact: false))
                default:
                    let start = pending.count
                    var child = value.firstChild
                    while let item = child { pending.append(item); child = document.nodes[item].nextSibling }
                    pending[start...].reverse()
                }
            }
        }
        for index in units.indices.dropFirst() {
            guard units[index - 1].range.lowerBound <= units[index].range.lowerBound,
                  units[index - 1].range.upperBound <= units[index].range.upperBound else {
                throw LintUnsupportedSyntax(.missingMetricProvenance)
            }
        }
        return Projection(units: units, text: Self.spelling(units))
    }

    /// Explicit English ASCII vowel-run heuristic, not a pronunciation model.
    /// Non-ASCII alphabetic words decline the Flesch estimate.
    var englishSyllables: Int? {
        var total = 0
        for word in words {
            var runs = 0, vowel = false, letters = 0
            var last: UInt32 = 0, previous: UInt32 = 0
            for scalar in word.text.lowercased().unicodeScalars {
                let letter = scalar.value
                if letter > 127 && Self.word(scalar) { return nil }
                guard (97...122).contains(letter) else { continue }
                letters += 1; previous = last; last = letter
                let next: Bool
                switch letter {
                case 97, 101, 105, 111, 117, 121: next = true
                default: next = false
                }
                if next && !vowel { runs += 1 }; vowel = next
            }
            if letters > 2, last == 101, runs > 1, previous != 108 { runs -= 1 }
            total += max(1, runs)
        }
        return total
    }
}
