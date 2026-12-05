import SetzerSyntax

extension RecommendedRule {
    func quotationStyle(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, style = setting.options.text("style")
        let ascii: [UInt8: [UInt8]] = [0x98: [39], 0x99: [39], 0x9A: [39], 0x9B: [39],
                                       0x9C: [34], 0x9D: [34], 0x9E: [34], 0x9F: [34], 0x93: [45], 0x94: [45]]
        for span in facts.visibleTextSpans {
            var at = span.lowerBound, pending: [UInt8: Int] = [:]
            while at < span.upperBound {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let start = at, byte = source[at]
                if byte == 10 || byte == 13 { pending.removeAll(); at += 1; continue }
                if style == "ascii" {
                    if at + 3 <= span.upperBound, source[at] == 0xE2, source[at + 1] == 0x80,
                       let replacement = ascii[source[at + 2]] {
                        let range = SourceRange(at, at + 3)
                        try emit(range, setting: setting, sink: &sink, arguments: ["style": .string(style)], fix: (range, replacement, .reviewRequired))
                        at += 3
                    } else { at += 1 }
                    continue
                }
                if byte == 34 || byte == 39, !Self.escaped(source, at) {
                    if let open = pending.removeValue(forKey: byte) {
                        if open + 1 < at, !Self.wordAfter(source, at + 1), !HeadingATX.space(source[at - 1]) {
                            let range = SourceRange(open, open + 1), close = SourceRange(at, at + 1)
                            let left = Array((byte == 34 ? "“" : "‘").utf8), right = Array((byte == 34 ? "”" : "’").utf8)
                            try emit(range, setting: setting, sink: &sink, arguments: ["style": .string(style)],
                                     fix: (range, left, .reviewRequired),
                                     additionalEdits: [SuggestedEdit(range: close, expected: [byte], replacement: right)])
                        }
                    } else if !Self.wordBefore(source, at), at + 1 < span.upperBound, Self.wordAfter(source, at + 1) {
                        pending[byte] = at
                    }
                    at += 1
                } else if byte == 45 {
                    while at < span.upperBound, source[at] == 45 { at += 1 }
                    if (2...3).contains(at - start), start > span.lowerBound, at < span.upperBound,
                       HeadingATX.space(source[start - 1]), HeadingATX.space(source[at]), !Self.escaped(source, start) {
                        let range = SourceRange(start, at), replacement = Array((at - start == 2 ? "–" : "—").utf8)
                        try emit(range, setting: setting, sink: &sink, arguments: ["style": .string(style)], fix: (range, replacement, .reviewRequired))
                    }
                } else { at += 1 }
            }
        }
    }
}
