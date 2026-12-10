import SetzerSyntax

/// One source-prefix scan per physical line, bounded by the quote ancestors in
/// the existing tree. A literal `>` in quote-contained code is never an owner.
struct LintQuoteFacts {
    let markers: [[SourceRange]]
    let depths: [Int]
    let previous: [Int: Int]
    let inFootnote: Bool

    init(_ facts: RecommendedFacts, markdownlint: Bool = false) {
        let source = facts.document.source, lines = facts.lines
        var changes = Array(repeating: 0, count: lines.count + 1), previous: [Int: Int] = [:], footnote = false
        for index in facts.indices {
            if let next = facts.document.nodes[index].nextSibling { previous[next] = index }
        }
        for quote in facts.nodes(.blockQuote) {
            let range = facts.document.nodes[quote].range
            let first = Self.lineIndex(lines, range.lowerBound), last = Self.lineIndex(lines, max(range.lowerBound, range.upperBound - 1))
            // Count active quote intervals without retaining an ancestor array
            // for every lazy line: storage stays linear in document size.
            changes[first] += 1; changes[last + 1] -= 1
            var ancestor = facts.parents[quote]
            while ancestor > 0 {
                if facts.document.nodes[ancestor].kind == NodeKind("footnotes.definition") { footnote = true }
                ancestor = facts.parents[ancestor]
            }
        }
        var depths = Array(repeating: 0, count: lines.count), depth = 0
        for i in lines.indices { depth += changes[i]; depths[i] = depth }
        let listMarkers = Dictionary(facts.lists.groups.flatMap(\.items).map { ($0.marker.lowerBound, $0.marker.upperBound) }, uniquingKeysWith: { first, _ in first })
        var starts: [Int: Int] = [:]
        if markdownlint {
            for quote in facts.nodes(.blockQuote) {
                let offset = facts.document.nodes[quote].range.lowerBound
                let line = Self.lineIndex(lines, offset)
                starts[line] = min(starts[line] ?? offset, offset)
            }
        }
        var markers = Array(repeating: [SourceRange](), count: lines.count)
        for i in lines.indices where depths[i] > 0 {
            let line = lines[i]
            var at = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
            if markdownlint, let start = starts[i], at < start { at = start }
            while at < line.end {
                if HeadingATX.space(source[at]) { at += 1 }
                else if source[at] == 62 {
                    if markers[i].count < depths[i] { markers[i].append(SourceRange(at, at + 1)) }
                    else { break }
                    at += 1
                } else if let end = listMarkers[at] { at = end }
                else { break }
            }
        }
        self.depths = depths; self.markers = markers; self.previous = previous; inFootnote = footnote
    }

    static func lineIndex(_ lines: [LintLine], _ offset: Int) -> Int {
        var low = 0, high = lines.count
        while low < high {
            let middle = (low + high) / 2
            if lines[middle].start <= offset { low = middle + 1 } else { high = middle }
        }
        return max(0, low - 1)
    }
}

extension RecommendedRule {
    func quoteStyle(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let quotes = facts.quotes
        if setting.profile != .markdownlint, [.blockquoteIndentation, .blockquoteLazyContinuation].contains(id), quotes.inFootnote {
            throw LintUnsupportedSyntax(detail: "Quote prefix checks inside footnote definitions need projected container columns.")
        }
        switch id {
        case .blockquoteIndentation: try quoteIndentation(facts, setting, &sink)
        case .blockquoteLazyContinuation:
            var seen: Set<Int> = []
            for paragraph in facts.nodes(.paragraph) {
                for segment in facts.document.nodes[paragraph].sourceSegments where !segment.isEmpty {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    let line = LintQuoteFacts.lineIndex(facts.lines, segment.lowerBound)
                    if quotes.markers[line].count < quotes.depths[line], seen.insert(line).inserted {
                        try emit(segment, setting: setting, sink: &sink)
                    }
                }
            }
        case .blankLineInBlockquote:
            for quote in facts.nodes(.blockQuote) {
                if setting.profile == .markdownlint && Self.hasAncestor(facts, quote, kinds: [.blockQuote]) { continue }
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                guard let next = facts.document.nodes[quote].nextSibling, facts.document.nodes[next].kind == .blockQuote else { continue }
                var line = Self.quoteLastLine(facts, quote).next
                let end = facts.line(containing: facts.document.nodes[next].range.lowerBound).start
                while line < end {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    let value = facts.line(containing: line)
                    if !LintListFacts.blank(facts, value) { break }
                    try emit(value.range, setting: setting, sink: &sink)
                    line = value.next
                }
            }
        case .blankLinesAroundBlockquotes, .blankLinesAroundThematicBreaks:
            for index in facts.nodes(id == .blankLinesAroundBlockquotes ? .blockQuote : .thematicBreak) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                if id == .blankLinesAroundBlockquotes {
                    var at = facts.parents[index], nested = false
                    while at > 0 {
                        if facts.document.nodes[at].kind == .blockQuote { nested = true; break }
                        at = facts.parents[at]
                    }
                    if nested { continue }
                }
                try blockBoundaries(facts, index, setting, &sink)
            }
        default: break
        }
    }

    private func quoteIndentation(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, lines = facts.lines, protected = facts.protectedRegions
        let items = facts.lists.groups.flatMap(\.items)
        let openings = Set(items.map { $0.line.start })
        let continuations = LintRanges(items.compactMap { item -> SourceRange? in
            let end = facts.document.nodes[item.node].range.upperBound
            return end > item.line.next ? SourceRange(item.line.next, end) : nil
        })
        let quotes = setting.profile == .markdownlint ? LintQuoteFacts(facts, markdownlint: true) : facts.quotes
        for i in lines.indices where !quotes.markers[i].isEmpty {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let line = lines[i]
            for marker in quotes.markers[i] {
                var end = marker.upperBound
                while end < line.end, HeadingATX.space(source[end]) { end += 1 }
                guard end > marker.upperBound, end < line.end || setting.profile == .markdownlint else { continue }
                let gap = SourceRange(marker.upperBound, end)
                if protected.code.intersects(gap) || protected.html.intersects(gap) { continue }
                if end < line.end && source[end] != 62 {
                    if continuations.intersects(line.range) { continue }
                    if !setting.options.flag("list_items"), openings.contains(line.start) { continue }
                }
                let width = setting.profile == .markdownlint ? gap.count
                    : Self.physicalColumn(source, line, end) - Self.physicalColumn(source, line, marker.upperBound)
                guard width > 1 else { continue }
                let excess = SourceRange(source[gap.lowerBound] == 9 ? gap.lowerBound : gap.lowerBound + 1, gap.upperBound)
                try emit(excess, setting: setting, sink: &sink, fix: (gap, [32], .reviewRequired))
            }
        }
    }

    private static func physicalColumn(_ source: [UInt8], _ line: LintLine, _ end: Int) -> Int {
        let start = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
        var column = 0
        for byte in source[start..<end] { column += byte == 9 ? 4 - column % 4 : 1 }
        return column
    }

    private static func quoteLastLine(_ facts: RecommendedFacts, _ index: Int) -> LintLine {
        let range = facts.document.nodes[index].range
        var line = facts.line(containing: max(range.lowerBound, range.upperBound - 1))
        while line.start > range.lowerBound, LintListFacts.blank(facts, line) { line = facts.line(containing: line.start - 1) }
        return line
    }

    private func blockBoundaries(_ facts: RecommendedFacts, _ index: Int, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let node = facts.document.nodes[index]
        let first = facts.line(containing: node.range.lowerBound), last = Self.quoteLastLine(facts, index)
        if let previous = facts.quotes.previous[index], facts.document.nodes[previous].kind != NodeKind("frontmatter.block"), first.start > 0,
           !LintListFacts.blank(facts, facts.line(containing: first.start - 1)) {
            try emit(SourceRange(node.range.lowerBound, first.end), setting: setting, sink: &sink)
        }
        if node.nextSibling != nil, last.next < facts.document.source.count,
           !LintListFacts.blank(facts, facts.line(containing: last.next)) {
            try emit(SourceRange(node.range.lowerBound, first.end), setting: setting, sink: &sink)
        }
    }
}
