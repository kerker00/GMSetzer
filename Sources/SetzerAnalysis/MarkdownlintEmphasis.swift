import SetzerSyntax

extension RecommendedRule {
    /// Check unmatched delimiter pairs across one parsed inline container.
    /// Code contents protect their own markers without breaking a surrounding
    /// pair. Each side is reported independently, including a shared gap.
    func markdownlintEmphasisSpaces(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, protected = facts.protectedRegions
        for index in facts.nodes(.paragraph) + facts.nodes(.heading) + facts.nodes(.tableCell) {
            let node = facts.document.nodes[index]
            let spans = node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
            var pending: [Int: SourceRange] = [:]
            for span in spans {
                var at = span.lowerBound
                while at < span.upperBound {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    guard source[at] == 42 || source[at] == 95 else { at += 1; continue }
                    let start = at, marker = source[at]
                    while at < span.upperBound, source[at] == marker { at += 1 }
                    let run = SourceRange(start, at)
                    guard run.count <= 2, !Self.escaped(source, start),
                          !protected.code.intersects(run), !protected.html.intersects(run) else { continue }
                    let key = Int(marker) * 3 + run.count
                    guard let opening = pending.removeValue(forKey: key) else { pending[key] = run; continue }
                    var left = opening.upperBound, right = run.lowerBound
                    while left < run.lowerBound, HeadingATX.space(source[left]) { left += 1 }
                    while right > opening.upperBound, HeadingATX.space(source[right - 1]) { right -= 1 }
                    for gap in [SourceRange(opening.upperBound, left), SourceRange(right, run.lowerBound)] where !gap.isEmpty {
                        try emit(gap, setting: setting, sink: &sink)
                    }
                }
            }
        }
    }
}
