import SetzerSyntax

/// Replays only AST-proven container prefixes, in original source columns.
/// No source is reparsed and no prefix is inferred from paragraph indentation.
struct FootnoteParagraphGeometry {
    fileprivate struct Cursor {
        var offset: Int
        var column = 0
        var virtual = 0
        var tab: Int?
        var logical: Int { column - virtual }

        mutating func whitespace(_ source: [UInt8], end: Int, columns: Int,
                                 budget: inout MetricBudget) throws -> Int {
            let start = logical
            while logical - start < columns {
                try budget.step()
                if virtual > 0 {
                    let consumed = min(virtual, columns - (logical - start))
                    virtual -= consumed
                    if virtual == 0 { tab = nil }
                } else {
                    guard offset < end, HeadingATX.space(source[offset]) else { break }
                    let width = source[offset] == 9 ? 4 - column % 4 : 1
                    let consumed = min(width, columns - (logical - start))
                    tab = width > consumed ? offset : nil
                    offset += 1; column += width; virtual = width - consumed
                }
            }
            return logical - start
        }
    }
    struct Prefix {
        fileprivate let firstLine: Int
        fileprivate let opening: Cursor
        fileprivate let columns: Int? // nil is a quote; otherwise continuation padding
        fileprivate let required: Bool
    }
    struct Indentation {
        let columns: Int
        let range: SourceRange
        let canFix: Bool
    }
    let facts: RecommendedFacts
    private var cache: [Int: Prefix] = [:]
    init(_ facts: RecommendedFacts) { self.facts = facts }

    mutating func prefixes(for paragraph: Int, budget: inout MetricBudget) throws -> [Prefix]? {
        var nodes: [Int] = [], ancestor = facts.parents[paragraph], footnote = false
        while ancestor > 0 {
            try budget.step()
            let kind = facts.document.nodeKind(at: ancestor)
            if kind == NodeKind("footnotes.definition") { footnote = true }
            if kind == NodeKind("footnotes.definition") || kind == .listItem || kind == .taskListItem || kind == .blockQuote {
                nodes.append(ancestor)
            }
            ancestor = facts.parents[ancestor]
        }
        guard footnote else { return nil }
        var result: [Prefix] = []
        for index in nodes.reversed() {
            try budget.step()
            if let cached = cache[index] { result.append(cached); continue }
            let node = facts.document.nodes[index], source = facts.document.source
            let line = facts.line(containing: node.range.lowerBound)
            var cursor = try project(result, line: line, budget: &budget)
            let origin = cursor.logical
            let indent = try cursor.whitespace(source, end: line.end, columns: Int.max, budget: &budget)
            guard indent <= 3, cursor.virtual == 0 else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
            let columns: Int?, required: Bool
            if node.kind == .blockQuote {
                guard cursor.offset < line.end, source[cursor.offset] == 62 else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
                cursor.offset += 1; cursor.column += 1
                _ = try cursor.whitespace(source, end: line.end, columns: 1, budget: &budget)
                columns = nil; required = false
            } else if node.kind == NodeKind("footnotes.definition") {
                guard case .custom(_, .block, let attributes) = node.data,
                      case .string(let label) = attributes["label"] else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
                try budget.step(label.utf8.count + 4)
                let at = cursor.offset, end = at + label.utf8.count + 4
                guard end <= line.end, source[at] == 91, source[at + 1] == 94,
                      source[(at + 2)..<(end - 2)].elementsEqual(label.utf8),
                      source[end - 2] == 93, source[end - 1] == 58 else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
                cursor.column += end - at; cursor.offset = end
                _ = try cursor.whitespace(source, end: line.end, columns: 4, budget: &budget)
                columns = 4; required = true
            } else {
                let start = cursor.offset
                while cursor.offset < line.end, (48...57).contains(source[cursor.offset]), cursor.offset - start < 9 {
                    try budget.step(); cursor.offset += 1; cursor.column += 1
                }
                let numeric = cursor.offset > start
                guard cursor.offset < line.end,
                      (numeric ? [UInt8(41), 46] : [UInt8(42), 43, 45]).contains(source[cursor.offset]) else {
                    throw LintUnsupportedSyntax(.footnoteParagraphProjection)
                }
                cursor.offset += 1; cursor.column += 1
                let afterMarker = cursor
                let gap = try cursor.whitespace(source, end: line.end, columns: Int.max, budget: &budget)
                guard gap > 0 || cursor.offset == line.end else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
                if gap == 0 || gap > 4 || cursor.offset == line.end {
                    cursor = afterMarker
                    _ = try cursor.whitespace(source, end: line.end, columns: 1, budget: &budget)
                    columns = afterMarker.logical - origin + 1
                } else { columns = cursor.logical - origin }
                required = false
            }
            let prefix = Prefix(firstLine: line.start, opening: cursor, columns: columns, required: required)
            cache[index] = prefix; result.append(prefix)
        }
        return result
    }

    private func project(_ prefixes: [Prefix], line: LintLine, budget: inout MetricBudget) throws -> Cursor {
        let source = facts.document.source
        var cursor = Cursor(offset: line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start)
        for prefix in prefixes {
            try budget.step()
            if line.start == prefix.firstLine { cursor = prefix.opening; continue }
            if let columns = prefix.columns {
                let consumed = try cursor.whitespace(source, end: line.end, columns: columns, budget: &budget)
                // A list can have a lazy continuation with less than its full
                // padding; it contributes no *excess* indentation. Footnote
                // definitions require their four-column continuation prefix.
                if prefix.required && consumed != columns { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
            } else {
                var quote = cursor
                let indent = try quote.whitespace(source, end: line.end, columns: Int.max, budget: &budget)
                if indent <= 3, quote.virtual == 0, quote.offset < line.end, source[quote.offset] == 62 {
                    quote.offset += 1; quote.column += 1
                    _ = try quote.whitespace(source, end: line.end, columns: 1, budget: &budget)
                    cursor = quote
                }
            }
        }
        return cursor
    }

    func indentation(_ prefixes: [Prefix], segment: SourceRange, budget: inout MetricBudget) throws -> Indentation {
        let line = facts.line(containing: segment.lowerBound)
        var cursor = try project(prefixes, line: line, budget: &budget)
        let start = cursor, source = facts.document.source
        guard cursor.offset <= segment.lowerBound else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
        _ = try cursor.whitespace(source, end: segment.lowerBound, columns: Int.max, budget: &budget)
        guard cursor.offset == segment.lowerBound else { throw LintUnsupportedSyntax(.footnoteParagraphProjection) }
        return Indentation(columns: cursor.logical - start.logical,
            range: SourceRange(start.tab ?? start.offset, segment.lowerBound), canFix: start.virtual == 0)
    }
}
