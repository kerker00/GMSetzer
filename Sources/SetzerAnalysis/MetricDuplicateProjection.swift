#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
import SetzerSyntax

extension MetricText {
    /// A diagnostic copy of the original projection semantics. The full-unit
    /// implementation remains the independent oracle. Exact contiguous leaves
    /// copy UTF-8 once; changed spellings retain the original mapping walk.
    private struct DuplicateTextBuilder {
        var bytes: [UInt8] = []
        var previous: SourceRange?
        var ordered = true

        mutating func observe(_ range: SourceRange) {
            if let previous {
                ordered = ordered && previous.lowerBound <= range.lowerBound
                    && previous.upperBound <= range.upperBound
            }
            previous = range
        }
        mutating func append(_ scalar: Unicode.Scalar, range: SourceRange) {
            observe(range)
            bytes.append(contentsOf: scalar.utf8)
        }
        mutating func appendExact(_ text: String, range: SourceRange) {
            let scalars = text.unicodeScalars
            guard let first = scalars.first, let last = scalars.last else { return }
            // Valid UTF-8 byte equality proves all interior ranges increase.
            // Compare the first scalar to the preceding leaf, then retain the
            // final scalar's exact bounds for the following leaf/barrier.
            observe(SourceRange(range.lowerBound, range.lowerBound + first.utf8.count))
            previous = SourceRange(range.upperBound - last.utf8.count, range.upperBound)
            bytes.append(contentsOf: text.utf8)
        }
        func finish() throws -> String {
            // Defer this rejection until after traversal, as the oracle does:
            // cancellation or an append budget failure can take precedence.
            guard ordered else { throw LintUnsupportedSyntax(.missingMetricProvenance) }
            return String(decoding: bytes, as: UTF8.self)
        }
    }

    static func projectDuplicateText(_ facts: RecommendedFacts, node: Int, raw: Bool = false,
                        isCancelled: @Sendable () -> Bool) throws -> String {
        let document = facts.document
        var builder = DuplicateTextBuilder(), pending = [node], remaining = 1_000_000
        func append(_ text: String, ranges: [SourceRange], fallback: SourceRange) throws {
            let count = text.utf8.count
            guard count <= remaining else { throw LintUnsupportedSyntax(.metricTextProjectionLimit) }
            remaining -= count
            if ranges.count == 1, let range = ranges.first, range.count == count,
               document.source[range.lowerBound..<range.upperBound].elementsEqual(text.utf8) {
                // Byte equality with String proves valid UTF-8 and a contiguous
                // mapping, so scalar widths give exact provenance directly.
                builder.appendExact(text, range: range)
                return
            }
            let source = ranges.flatMap { Array(document.source[$0.lowerBound..<$0.upperBound]) }
            let exact = source.elementsEqual(text.utf8)
            let mapped = exact || String(decoding: source, as: UTF8.self).utf8.elementsEqual(text.utf8)
            var segment = 0, offset = ranges.first?.lowerBound ?? fallback.lowerBound, rawAt = 0
            for scalar in text.unicodeScalars {
                let (size, _) = mapped && rawAt < source.count ? LintUTF8.sequence(source, at: rawAt, end: source.count) : (scalar.utf8.count, false)
                if mapped {
                    while segment < ranges.count, offset == ranges[segment].upperBound {
                        segment += 1; if segment < ranges.count { offset = ranges[segment].lowerBound }
                    }
                }
                if mapped, segment < ranges.count, size <= ranges[segment].upperBound - offset {
                    builder.append(scalar, range: SourceRange(offset, offset + size))
                } else { builder.append(scalar, range: fallback) }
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
                    builder.append(" ", range: value.range)
                case .code, .codeBlock, .htmlInline, .htmlBlock, .custom, .image:
                    // A barrier prevents matches/words from joining across an
                    // excluded region. Image alternative text is excluded too.
                    builder.append("\0", range: value.range)
                case .link where value.range.isEmpty || document.source[value.range.lowerBound] != 91:
                    builder.append("\0", range: value.range)
                default:
                    let start = pending.count
                    var child = value.firstChild
                    while let item = child { pending.append(item); child = document.nodes[item].nextSibling }
                    pending[start...].reverse()
                }
            }
        }
        return try builder.finish()
    }
}
#endif
