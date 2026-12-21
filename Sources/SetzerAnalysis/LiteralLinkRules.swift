import SetzerSyntax

extension RecommendedRule {
    func literalLinks(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let parsed = LintRanges(facts.linkSource.media.map { facts.document.nodeRange(at: $0.node) })
        var references: LintRanges?
        func inReference(_ range: SourceRange) -> Bool {
            if let references { return references.intersects(range) }
            let value = LintRanges(facts.references.candidates.map(\.range))
            references = value
            return value.intersects(range)
        }
        if id == .bareURL {
            for value in facts.linkSource.media where value.style == "bare" {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let node = facts.document.nodes[value.node], text = Self.linkDestination(node.data)
                // The parser also links other schemes such as ftp://; the
                // profile covers HTTP(S), www and email addresses only.
                let spelled = Self.asciiLowercased(facts.sourceText(node.range))
                let email = !spelled.contains(":") && spelled.utf8.contains(64)
                guard Self.http(spelled) || spelled.hasPrefix("www.") || email,
                      !inReference(node.range) else { continue }
                try bareFinding(node.range, text, setting, &sink)
            }
        }
        let pattern = id == .reversedLink
            ? #"\([^()\[\]\r\n]+\)\[[^\[\]\r\n]+\]"#
            : #"(?i)(?:https?://|www\.)[^\s<>\[\]\x22\x27]+|[a-z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-z0-9](?:[a-z0-9.-]*\.[a-z]{2,})"#
        var regex: Regex<AnyRegexOutput>?
        let spans = setting.profile == .markdownlint && id == .reversedLink
            ? LintSpans.merged(facts.visibleTextSpans + facts.linkSource.media.filter { $0.style == "shortcut" }.map { facts.document.nodeRange(at: $0.node) })
            : facts.visibleTextSpans
        for span in spans {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            // Every alternative needs one of these ASCII markers. Avoid
            // Unicode regex search/backtracking in spans that cannot match.
            let bytes = source[span.lowerBound..<span.upperBound]
            if id == .reversedLink {
                guard bytes.contains(40), bytes.contains(93) else { continue }
            } else if !bytes.contains(64) && !bytes.contains(58) {
                var hasWWW = false
                if span.upperBound - span.lowerBound >= 4 {
                    for at in span.lowerBound..<(span.upperBound - 3) where
                        (source[at] | 32) == 119 && (source[at + 1] | 32) == 119
                            && (source[at + 2] | 32) == 119 && source[at + 3] == 46 {
                        hasWWW = true; break
                    }
                }
                guard hasWWW else { continue }
            }
            let matcher: Regex<AnyRegexOutput>
            if let prepared = regex { matcher = prepared }
            else { matcher = try Regex<AnyRegexOutput>(pattern); regex = matcher }
            let text = facts.sourceText(span)
            var previous = text.startIndex, offset = 0
            for match in text.matches(of: matcher) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                offset += text.utf8.distance(from: previous, to: match.range.lowerBound)
                let count = text.utf8.distance(from: match.range.lowerBound, to: match.range.upperBound)
                let lower = span.lowerBound + offset
                previous = match.range.lowerBound
                var upper = lower + count
                var backslashes = 0, before = lower
                while before > span.lowerBound, source[before - 1] == 92 { backslashes += 1; before -= 1 }
                guard backslashes % 2 == 0 else { continue }
                if id == .reversedLink {
                    let whole = SourceRange(lower, upper)
                    guard (setting.profile == .markdownlint || !parsed.intersects(whole)), let middle = source[lower..<upper].firstIndex(of: 41),
                          middle + 2 < upper, source[middle + 2] != 94 else { continue }
                    let target = source[(middle + 2)..<(upper - 1)]
                    let positions = [lower, middle, middle + 1, upper - 1], replacements: [UInt8] = [91, 93, 40, 41]
                    let edits = zip(positions, replacements).map { at, byte in
                        SuggestedEdit(range: SourceRange(at, at + 1), expected: [source[at]], replacement: [byte])
                    }
                    let canFix = !target.contains(where: LintLinkSource.white) && !target.contains(92)
                    try emit(whole, setting: setting, sink: &sink,
                        fix: canFix ? (edits[0].range, edits[0].replacement, .reviewRequired) : nil,
                        consent: canFix ? [.linkRewrite] : [], additionalEdits: canFix ? Array(edits.dropFirst()) : [])
                } else {
                    while upper > lower, [UInt8(46), 44, 33, 63, 59, 58].contains(source[upper - 1]) { upper -= 1 }
                    let raw = source[lower..<upper]
                    let opens = raw.filter { $0 == 40 }.count
                    var closes = raw.filter { $0 == 41 }.count
                    while upper > lower, source[upper - 1] == 41, closes > opens { upper -= 1; closes -= 1 }
                    // Counts are local to the candidate; no URL is opened or normalised.
                    let range = SourceRange(lower, upper)
                    guard !range.isEmpty, !parsed.intersects(range), !inReference(range) else { continue }
                    try bareFinding(range, facts.sourceText(range), setting, &sink)
                }
            }
        }
    }

    private func bareFinding(_ range: SourceRange, _ text: String, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let canFix = Self.http(text) || text.utf8.contains(64)
        try emit(range, setting: setting, sink: &sink, fix: canFix ? (range, Array(("<" + text + ">").utf8), .reviewRequired) : nil,
                 consent: canFix ? [.linkRewrite] : [])
    }
}
