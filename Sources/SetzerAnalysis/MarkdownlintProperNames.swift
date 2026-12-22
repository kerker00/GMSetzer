import SetzerSyntax

extension RecommendedRule {
    /// Match source spellings, retaining all accepted capitalizations of a name.
    /// Markup separates names; link targets and unselected code are excluded.
    func markdownlintNames(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let names = setting.options.strings("names")
        try MetricMatcher.checkSize(names)
        guard !names.isEmpty else { return }
        var variants: [[UInt32]: [String]] = [:], patterns: [String] = []
        for name in names where !name.isEmpty {
            let key = MetricMatcher.scalars(name, sensitive: false)
            if variants[key] == nil { patterns.append(name) }
            variants[key, default: []].append(name)
        }
        let matcher = try MetricMatcher(patterns, sensitive: false)
        let document = facts.document, source = document.source
        var spans = facts.nodes(.text).compactMap { node -> [SourceRange]? in
            var at = facts.parents[node]
            while at > 0 {
                if document.nodeKind(at: at) == .link || document.nodeKind(at: at) == .image {
                    let start = document.nodeRange(at: at).lowerBound
                    if source[start] != 91 && source[start] != 33 { return nil }
                }
                at = facts.parents[at]
            }
            let value = document.nodes[node]
            return value.sourceSegments.isEmpty ? [value.range] : value.sourceSegments
        }.flatMap { $0 }
        if setting.options.flag("code_blocks") {
            spans += facts.nodes(.code).map { document.nodeRange(at: $0) }
            spans += facts.markdownlintCode.blocks.flatMap(\.content)
        }
        let html = facts.nodes(.htmlInline) + facts.nodes(.htmlBlock)
        spans += html.map { document.nodeRange(at: $0) }
        var excluded: [SourceRange] = []
        if !setting.options.flag("html_elements") {
            excluded += LintHTMLFacts.elements(facts, protectingRawText: false).map(\.range)
            for index in html {
                let node = document.nodes[index], text = facts.sourceText(node.range)
                if text.hasPrefix("<!--") || text.hasPrefix("<!") || text.hasPrefix("<?") { excluded.append(node.range); continue }
                let regex = try Regex<AnyRegexOutput>(#"</[A-Za-z][^>]*>"#)
                for match in text.matches(of: regex) {
                    let start = node.range.lowerBound + text.utf8.distance(from: text.startIndex, to: match.range.lowerBound)
                    excluded.append(SourceRange(start, start + match.output[0].substring!.utf8.count))
                }
            }
        }
        let protected = LintRanges(excluded)
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        func word(_ scalar: Unicode.Scalar) -> Bool {
            (65...90).contains(scalar.value) || (97...122).contains(scalar.value) || (48...57).contains(scalar.value)
        }
        for span in LintSpans.merged(spans) {
            var units: [MetricText.Unit] = [], at = span.lowerBound
            while at < span.upperBound {
                try budget.step()
                let (length, valid) = LintUTF8.sequence(source, at: at, end: span.upperBound)
                let scalar = String(decoding: source[at..<(at + length)], as: UTF8.self).unicodeScalars.first!
                units.append(.init(scalar: scalar, range: SourceRange(at, at + length), exact: valid))
                at += length
            }
            let text = MetricText(units)
            let matches = try matcher.matches(text, wholeWords: false, budget: &budget)
            let acceptedRanges = matches.compactMap { match -> SourceRange? in
                let actual = String(String.UnicodeScalarView(units[match.start..<match.end].map(\.scalar)))
                let accepted = variants[MetricMatcher.scalars(patterns[match.pattern], sensitive: false)] ?? []
                return accepted.contains(where: { $0.utf8.elementsEqual(actual.utf8) }) ? text.range(match.start, match.end) : nil
            }
            let canonical = LintRanges(acceptedRanges)
            for match in matches {
                if match.start > 0 && word(units[match.start - 1].scalar) { continue }
                if match.end < units.count && word(units[match.end].scalar) { continue }
                let range = text.range(match.start, match.end)
                guard !protected.intersects(range), !canonical.contains(range) else { continue }
                let actual = String(String.UnicodeScalarView(units[match.start..<match.end].map(\.scalar)))
                let name = patterns[match.pattern], accepted = variants[MetricMatcher.scalars(name, sensitive: false)] ?? []
                if accepted.contains(where: { $0.utf8.elementsEqual(actual.utf8) }) { continue }
                let fix = text.literalRange(match.start, match.end, source: source)
                try emit(range, setting: setting, sink: &sink, arguments: ["name": .string(name)],
                    fix: fix.map { ($0, Array(name.utf8), .reviewRequired) }, consent: [.caseChange])
            }
        }
    }
}
