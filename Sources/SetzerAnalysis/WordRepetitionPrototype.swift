#if GMSETZER_WORD_REPETITION_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

/// Same raw-spelling admission bounds as MetricWordFoldCache. Interned scalar
/// keys share COW buffers with entries; IDs and counters are capped at 256 too.
private struct RepetitionWordCache {
    private struct Key: Hashable {
        let text: String
        static func == (a: Self, b: Self) -> Bool { a.text.utf8.elementsEqual(b.text.utf8) }
        func hash(into hasher: inout Hasher) { text.hash(into: &hasher) }
    }
    struct Value { let folded: [UInt32]; let ignored: Bool; let id: Int? }
    private var values: [Key: Value] = [:]
    private var identifiers: [[UInt32]: Int] = [:]
    private var remaining = 16_384

    mutating func eligible(_ text: String, minimum: Int, ignored: Set<[UInt32]>) -> Value? {
        let key = Key(text: text)
        if let value = values[key] { return value }
        guard text.count >= minimum else { return nil }
        let folded = MetricMatcher.scalars(text, sensitive: false)
        let skip = ignored.contains(folded)
        var id = skip ? nil : identifiers[folded]
        let admit = values.count < 256 && text.utf8.count <= 4096 && folded.count <= remaining
        if admit, !skip, id == nil {
            id = identifiers.count
            identifiers[folded] = id!
        }
        let result = Value(folded: folded, ignored: skip, id: id)
        if admit { values[key] = result; remaining -= folded.count }
        return result
    }
}

extension RecommendedRule {
    func wordRepetitionPrototype(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let declared = Set(facts.context.extensions.map(Self.asciiLowercased))
            .union([Self.asciiLowercased(facts.context.dialect.identifier)])
        guard declared.isDisjoint(with: Self.foreignGrammars) else { throw LintUnsupportedSyntax(.foreignMetricGrammar) }
        let metrics = try facts.metrics(isCancelled: sink.isCancelled)
        try wordRepetitionPrototype(metrics, setting, &sink)
    }

    /// Original paragraphMetrics remains the oracle. Only pure lexical lookup
    /// and paragraph-local counting change; every original budget poll remains.
    func wordRepetitionPrototype(_ metrics: MetricFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        struct Counter { var generation: Int; var count: Int; var first: SourceRange }
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        let ignores = setting.options.strings("ignore")
        try MetricMatcher.checkSize(ignores)
        let ignored = Set(ignores.map { MetricMatcher.scalars($0, sensitive: false) })
        let maximum = setting.options.integer("maximum"), minimum = setting.options.integer("minimum_length")
        var cache = RepetitionWordCache(), counters: [Counter] = [], generation = 0
        for block in metrics.blocks where block.kind == .paragraph {
            try budget.step()
            generation += 1
            var fallback: [[UInt32]: (Int, SourceRange)] = [:]
            let text = block.text
            for word in text.words {
                try budget.step()
                guard let value = cache.eligible(word.text, minimum: minimum, ignored: ignored), !value.ignored else { continue }
                let range = text.range(word.start, word.end), count: Int, first: SourceRange
                if let id = value.id {
                    while counters.count <= id { counters.append(.init(generation: 0, count: 0, first: .init(0, 0))) }
                    if counters[id].generation != generation {
                        // A long, uncached spelling can precede a later admitted
                        // spelling with the same fold (e.g. Kelvin signs / k).
                        let previous = fallback.isEmpty ? nil : fallback.removeValue(forKey: value.folded)
                        counters[id] = .init(generation: generation, count: previous?.0 ?? 0, first: previous?.1 ?? range)
                    }
                    counters[id].count += 1
                    count = counters[id].count; first = counters[id].first
                } else {
                    let old = fallback[value.folded]
                    count = (old?.0 ?? 0) + 1; first = old?.1 ?? range
                    fallback[value.folded] = (count, first)
                }
                if count > maximum {
                    try emit(range, setting: setting, sink: &sink,
                        arguments: ["word": .string(word.text), "maximum": .integer(maximum)], related: [.init(.source(first))])
                }
            }
        }
    }
}
#endif
