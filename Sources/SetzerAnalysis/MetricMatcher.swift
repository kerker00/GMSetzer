import SetzerSyntax

/// A bounded multi-pattern scalar automaton. Locale-free scalar lowercasing
/// retains original indices even when one scalar expands. Word boundaries
/// are checked in the decoded, unfurled text, never in Markdown punctuation.
struct MetricMatcher {
    struct State { var edges: [UInt32: Int] = [:]; var failure = 0; var output: [Int] = [] }
    struct Match { let pattern: Int; let start: Int; let end: Int }
    let patterns: [String]
    let sensitive: Bool
    private let lengths: [Int]
    private let states: [State]
    static func scalars(_ text: String, sensitive: Bool) -> [UInt32] {
        var result: [UInt32] = []
        result.reserveCapacity(text.utf8.count)
        for scalar in text.unicodeScalars {
            let value = scalar.value
            if sensitive || value < 128 {
                result.append(!sensitive && value >= 65 && value <= 90 ? value + 32 : value)
            } else {
                result.append(contentsOf: String(scalar).lowercased().unicodeScalars.map(\.value))
            }
        }
        return result
    }
    static func checkSize(_ patterns: [String]) throws {
        guard patterns.count <= 256, patterns.reduce(0, { $0 + min($1.utf8.count, 16_385) }) <= 16_384 else {
            throw LintUnsupportedSyntax(.metricPatternLimit)
        }
    }
    init(_ patterns: [String], sensitive: Bool) throws {
        try Self.checkSize(patterns)
        var states = [State()], lengths: [Int] = [], seen = Set<[UInt32]>()
        for (index, text) in patterns.enumerated() {
            let values = Self.scalars(text, sensitive: sensitive)
            guard !values.isEmpty, !values.contains(0), seen.insert(values).inserted else { throw LintUnsupportedSyntax(.invalidMetricPatterns) }
            lengths.append(values.count)
            var at = 0
            for scalar in values {
                if let next = states[at].edges[scalar] { at = next }
                else { let next = states.count; states.append(State()); states[at].edges[scalar] = next; at = next }
            }
            states[at].output.append(index)
        }
        var queue = Array(states[0].edges.values), cursor = 0
        while cursor < queue.count {
            let current = queue[cursor]; cursor += 1
            for (scalar, next) in states[current].edges {
                queue.append(next)
                var failure = states[current].failure
                while failure != 0 && states[failure].edges[scalar] == nil { failure = states[failure].failure }
                states[next].failure = states[failure].edges[scalar] ?? 0
                states[next].output += states[states[next].failure].output
            }
        }
        self.patterns = patterns; self.sensitive = sensitive; self.lengths = lengths; self.states = states
    }
    func matches(_ text: MetricText, wholeWords: Bool, budget: inout MetricBudget) throws -> [Match] {
        guard !patterns.isEmpty else { return [] }
        try budget.step(text.units.count)
        var values: [UInt32] = [], indices: [Int] = [], starts: [Bool] = [], ends: [Bool] = []
        for (index, unit) in text.units.enumerated() {
            let value = unit.scalar.value
            if sensitive || value < 128 {
                values.append(!sensitive && value >= 65 && value <= 90 ? value + 32 : value)
                indices.append(index); starts.append(true); ends.append(true)
                continue
            }
            let folded = Self.scalars(String(unit.scalar), sensitive: false)
            for (offset, value) in folded.enumerated() {
                values.append(value); indices.append(index); starts.append(offset == 0); ends.append(offset == folded.count - 1)
            }
        }
        var result: [Match] = [], state = 0
        for (offset, scalar) in values.enumerated() {
            try budget.step()
            while state != 0 && states[state].edges[scalar] == nil { state = states[state].failure; try budget.step() }
            state = states[state].edges[scalar] ?? 0
            for pattern in states[state].output {
                try budget.step()
                let first = offset + 1 - lengths[pattern]
                guard starts[first], ends[offset] else { continue }
                let start = indices[first], end = indices[offset] + 1
                if wholeWords {
                    if start > 0, text.wordPosition(start - 1), text.wordPosition(start) { continue }
                    if end < text.units.count, text.wordPosition(end - 1), text.wordPosition(end) { continue }
                }
                guard budget.matchesRemaining > 0 else { throw LintUnsupportedSyntax(.metricMatchLimit) }
                budget.matchesRemaining -= 1
                result.append(.init(pattern: pattern, start: start, end: end))
            }
        }
        return result
    }
}

/// Per-rule reuse of word folds. Byte equality keeps canonically equivalent
/// spellings distinct, as the scalar matching policy requires. String's hash
/// is still valid: byte-equal strings always have equal hashes.
struct MetricWordFoldCache {
    private struct Key: Hashable {
        let text: String
        static func == (left: Self, right: Self) -> Bool { left.text.utf8.elementsEqual(right.text.utf8) }
        func hash(into hasher: inout Hasher) { text.hash(into: &hasher) }
    }
    private var values: [Key: [UInt32]] = [:]
    private var remaining = 16_384

    mutating func folded(_ text: String) -> [UInt32] {
        let key = Key(text: text)
        if let value = values[key] { return value }
        let value = MetricMatcher.scalars(text, sensitive: false)
        if values.count < 256, text.utf8.count <= 4096, value.count <= remaining {
            values[key] = value
            remaining -= value.count
        }
        return value
    }
}

struct MetricBudget {
    let isCancelled: @Sendable () -> Bool
    var remaining = 2_000_000
    var matchesRemaining = 100_000
    mutating func step(_ count: Int = 1) throws {
        if isCancelled() { throw LintStop.cancelled }
        guard count <= remaining else { throw LintUnsupportedSyntax(.metricWorkLimit) }
        remaining -= count
    }
    /// Whole-block glob: * spans scalars and ? consumes exactly one scalar.
    /// No character classes, escaping, regex or cross-block concatenation.
    mutating func glob(_ pattern: String, _ text: String, sensitive: Bool) throws -> Bool {
        guard pattern.utf8.count <= 256, !pattern.utf8.contains(where: { [UInt8(0), 91, 93, 92].contains($0) }) else {
            throw LintUnsupportedSyntax(.unsupportedMetricGlob)
        }
        let p = MetricMatcher.scalars(pattern, sensitive: sensitive), t = MetricMatcher.scalars(text, sensitive: sensitive)
        var a = 0, b = 0, star: Int?, resume = 0
        while b < t.count {
            try step()
            if a < p.count, p[a] == 63 || p[a] == t[b] { a += 1; b += 1 }
            else if a < p.count, p[a] == 42 { star = a; resume = b; a += 1 }
            else if let last = star { resume += 1; b = resume; a = last + 1 }
            else { return false }
        }
        while a < p.count, p[a] == 42 { try step(); a += 1 }
        return a == p.count
    }
}
