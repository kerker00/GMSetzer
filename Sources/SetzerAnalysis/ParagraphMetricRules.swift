import SetzerSyntax

extension RecommendedRule {
    var isParagraphMetric: Bool {
        switch id {
        case .paragraphStructure, .paragraphConciseness, .paragraphReadability, .wordRepetition: true
        default: false
        }
    }

    /// Only immutable metric values and private scratch are needed here. This
    /// kernel never observes context callbacks or mutable fact/directive caches.
    func paragraphMetrics(_ metrics: MetricFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        let ignores = id == .wordRepetition ? setting.options.strings("ignore") : setting.options.strings("stop_words")
        try MetricMatcher.checkSize(ignores)
        let ignored = Set(ignores.map { MetricMatcher.scalars($0, sensitive: false) })
        var folds = MetricWordFoldCache()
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
                let kept = text.words.reduce(0) { $0 + (ignored.contains(folds.folded($1.text)) ? 0 : 1) }
                let score = 100.0 * Double(kept) / Double(count), minimum = setting.options.integer("minimum")
                if score < Double(minimum) { try emit(block.range, setting: setting, sink: &sink,
                    arguments: ["score": .string(Self.metricScore(score)), "minimum": .integer(minimum)]) }
            case .paragraphReadability:
                guard count >= setting.options.integer("minimum_words") else { continue }
                guard let syllables = text.englishSyllables else { throw LintUnsupportedSyntax(.unsupportedFleschWord) }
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
                    let key = folds.folded(word.text)
                    guard !ignored.contains(key) else { continue }
                    let range = text.range(word.start, word.end), old = seen[key]
                    let count = (old?.0 ?? 0) + 1
                    seen[key] = (count, old?.1 ?? range)
                    if count > maximum { try emit(range, setting: setting, sink: &sink,
                        arguments: ["word": .string(word.text), "maximum": .integer(maximum)], related: [.init(.source(old!.1))]) }
                }
            }
        }
    }
}
