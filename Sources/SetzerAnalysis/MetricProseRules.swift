import SetzerSyntax

extension RecommendedRule {
    func metricProse(_ facts: RecommendedFacts, _ metrics: MetricFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        switch id {
        case .paragraphStructure, .paragraphConciseness, .paragraphReadability, .wordRepetition:
            let ignores = id == .wordRepetition ? setting.options.strings("ignore") : setting.options.strings("stop_words")
            try MetricMatcher.checkSize(ignores)
            let ignored = Set(ignores.map { MetricMatcher.scalars($0, sensitive: false) })
            for block in metrics.blocks where block.kind == .paragraph {
                try budget.step()
                let text = block.text, count = text.words.count
                switch id {
                case .paragraphStructure:
                    for (option, unit, count) in [("maximum_words", "words", count), ("maximum_sentences", "sentences", text.sentences)] {
                        let maximum = setting.options.integer(option)
                        if maximum > 0, count > maximum { try emit(block.range, setting: setting, sink: &sink,
                            arguments: ["actual": .integer(count), "maximum": .integer(maximum), "unit": .string(unit)]) }
                    }
                case .paragraphConciseness:
                    guard count >= setting.options.integer("minimum_words") else { continue }
                    let kept = text.words.reduce(0) { $0 + (ignored.contains(MetricMatcher.scalars($1.text, sensitive: false)) ? 0 : 1) }
                    let score = 100.0 * Double(kept) / Double(count), minimum = setting.options.integer("minimum")
                    if score < Double(minimum) { try emit(block.range, setting: setting, sink: &sink,
                        arguments: ["score": .string(Self.metricScore(score)), "minimum": .integer(minimum)]) }
                case .paragraphReadability:
                    guard count >= setting.options.integer("minimum_words") else { continue }
                    guard let syllables = text.englishSyllables else { throw LintUnsupportedSyntax(detail: "English Flesch syllable estimates support ASCII alphabetic words only.") }
                    let score = 206.835 - 1.015 * Double(count) / Double(max(1, text.sentences)) - 84.6 * Double(syllables) / Double(count)
                    let minimum = setting.options.integer("minimum")
                    if score < Double(minimum) { try emit(block.range, setting: setting, sink: &sink,
                        arguments: ["score": .string(Self.metricScore(score)), "minimum": .integer(minimum), "words": .integer(count), "sentences": .integer(text.sentences), "syllables": .integer(syllables)]) }
                default:
                    var seen: [[UInt32]: (Int, SourceRange)] = [:]
                    let maximum = setting.options.integer("maximum"), minimum = setting.options.integer("minimum_length")
                    for word in text.words {
                        try budget.step()
                        guard word.text.count >= minimum else { continue }
                        let key = MetricMatcher.scalars(word.text, sensitive: false)
                        guard !ignored.contains(key) else { continue }
                        let range = text.range(word.start, word.end), old = seen[key]
                        let count = (old?.0 ?? 0) + 1
                        seen[key] = (count, old?.1 ?? range)
                        if count > maximum { try emit(range, setting: setting, sink: &sink,
                            arguments: ["word": .string(word.text), "maximum": .integer(maximum)], related: [.init(.source(old!.1))]) }
                    }
                }
            }
            return
        default: break
        }
        if id == .termOccurrence, setting.options.integer("minimum") > setting.options.integer("maximum") {
            throw LintUnsupportedSyntax(detail: "Occurrence minimum exceeds maximum.")
        }
        let sensitive = id == .properNames ? false : setting.options.flag("match_case")
        var patterns = id == .properNames ? setting.options.strings("names")
            : id == .forbiddenParagraphStarts ? setting.options.strings("prefixes") : setting.options.strings("terms")
        try MetricMatcher.checkSize(patterns)
        let lexicon = try facts.metricLexicon(setting.options.text("lexicon"))
        try MetricMatcher.checkSize(lexicon)
        patterns += lexicon
        try MetricMatcher.checkSize(patterns)
        var replacements: [[UInt32]: String] = [:]
        if id == .forbiddenTerms, case .array(let pairs) = setting.options["replacements"] {
            guard pairs.count <= 256 else { throw LintUnsupportedSyntax(detail: "Replacement-pair allowance reached.") }
            var identities = Set(patterns.map { MetricMatcher.scalars($0, sensitive: sensitive) })
            for value in pairs {
                guard case .object(let pair) = value, case .string(let term) = pair["term"], case .string(let replacement) = pair["replacement"] else { continue }
                try MetricMatcher.checkSize([term])
                let key = MetricMatcher.scalars(term, sensitive: sensitive)
                guard !key.isEmpty, replacements[key] == nil else { throw LintUnsupportedSyntax(detail: "Replacement terms must be nonempty and unambiguous.") }
                replacements[key] = replacement
                if identities.insert(key).inserted { patterns.append(term); try MetricMatcher.checkSize(patterns) }
            }
        }
        let matcher = try MetricMatcher(patterns, sensitive: sensitive)
        guard !patterns.isEmpty else { return }
        let whole = id == .properNames || setting.options.flag("whole_words")
        if id == .termOccurrence { try metricOccurrences(facts, metrics, matcher, setting, &sink, &budget); return }
        let links = LintRanges(facts.nodes(.link).map { facts.document.nodes[$0].range })
        func check(_ text: MetricText, paragraph: Bool, proposals: Bool = true) throws {
            if id == .forbiddenParagraphStarts && !paragraph { return }
            let matches = try matcher.matches(text, wholeWords: whole, budget: &budget)
            let first = text.units.firstIndex { !$0.scalar.properties.isWhitespace }
            for match in matches {
                if id == .forbiddenParagraphStarts && match.start != first { continue }
                let term = patterns[match.pattern], range = text.range(match.start, match.end)
                let actual = String(String.UnicodeScalarView(text.units[match.start..<match.end].map(\.scalar)))
                if id == .properNames && actual.utf8.elementsEqual(term.utf8) { continue }
                let replacement = id == .properNames ? term : replacements[MetricMatcher.scalars(term, sensitive: sensitive)]
                var fix: (SourceRange, [UInt8], LintFixSafety)?, consent: Set<LintFixConsent> = []
                if proposals, let replacement, replacement.utf8.count <= 4096, !links.intersects(range) {
                    try budget.step(match.end - match.start)
                    if let literal = text.literalRange(match.start, match.end, source: facts.document.source) {
                        fix = (literal, Array(replacement.utf8), .reviewRequired)
                        if id == .properNames || MetricMatcher.scalars(actual, sensitive: false) == MetricMatcher.scalars(replacement, sensitive: false) { consent.insert(.caseChange) }
                        if replacement.utf8.contains(10) || replacement.utf8.contains(13) { consent.insert(.reflow) }
                    }
                }
                try emit(range, setting: setting, sink: &sink, arguments: [id == .properNames ? "name" : "term": .string(term)], fix: fix, consent: consent)
            }
        }
        for block in metrics.blocks { try check(block.text, paragraph: block.kind == .paragraph) }
        if id == .properNames {
            var extra: [Int] = []
            if setting.options.flag("code_blocks") { extra += facts.nodes(.code) + facts.nodes(.codeBlock) }
            if setting.options.flag("html_elements") { extra += facts.nodes(.htmlInline) + facts.nodes(.htmlBlock) }
            for node in extra {
                let text = try MetricText.build(facts, node: node, raw: true, isCancelled: sink.isCancelled)
                let kind = facts.document.nodes[node].kind
                try check(text, paragraph: false, proposals: kind != .htmlInline && kind != .htmlBlock)
            }
        }
    }

    private static func metricScore(_ value: Double) -> String { String((value * 10).rounded() / 10) }

    private func metricOccurrences(_ facts: RecommendedFacts, _ metrics: MetricFacts, _ matcher: MetricMatcher,
                                   _ setting: LintEffectiveRule, _ sink: inout LintSink, _ budget: inout MetricBudget) throws {
        let minimum = setting.options.integer("minimum"), maximum = setting.options.integer("maximum")
        guard minimum <= maximum else { throw LintUnsupportedSyntax(detail: "Occurrence minimum exceeds maximum.") }
        var occurrences = Array(repeating: [(Int, SourceRange)](), count: matcher.patterns.count)
        for (index, block) in metrics.blocks.enumerated() {
            for match in try matcher.matches(block.text, wholeWords: setting.options.flag("whole_words"), budget: &budget) {
                occurrences[match.pattern].append((index, block.text.range(match.start, match.end)))
            }
        }
        let positions = occurrences.map { $0.map(\.0) }
        let scopes: [(Range<Int>, SourceRange)]
        switch setting.options.text("scope") {
        case "paragraph": scopes = metrics.blocks.enumerated().filter { $0.element.kind == .paragraph }.map { ($0.offset..<($0.offset + 1), $0.element.range) }
        case "section": scopes = metrics.sections.map { (metrics.blockRange($0), facts.document.nodes[$0.heading].range) }
        default: scopes = [(0..<metrics.blocks.count, SourceRange(0, facts.document.source.count))]
        }
        for (scope, range) in scopes {
            for pattern in matcher.patterns.indices {
                try budget.step()
                let a = MetricFacts.lowerBound(positions[pattern], scope.lowerBound), b = MetricFacts.lowerBound(positions[pattern], scope.upperBound)
                let count = b - a
                if count < minimum || count > maximum {
                    let location = count > maximum ? occurrences[pattern][a + maximum].1 : range
                    try emit(location, setting: setting, sink: &sink,
                        arguments: ["term": .string(matcher.patterns[pattern]), "actual": .integer(count), "minimum": .integer(minimum), "maximum": .integer(maximum)])
                }
            }
        }
    }
}
