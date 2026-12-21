import SetzerSyntax

/// Source spelling of parsed list items. No syntax-token collection is required.
struct LintListItem: Sendable {
    let node: Int
    let marker: SourceRange
    let gap: SourceRange
    let line: LintLine
    /// Four-column tab stops, with enclosing quote markers removed.
    let column: Int
    let number: Int?
    var ordered: Bool { number != nil }
}

struct LintListGroup: Sendable {
    let node: Int
    let items: [LintListItem]
    let depth: Int
    let allBulletAncestors: Bool
    let nested: Bool
    let multiline: Bool
    let inFootnote: Bool
}

struct LintListFacts: Sendable {
    let groups: [LintListGroup]

    init(_ facts: RecommendedFacts) {
        let document = facts.document, source = document.source
        var groups: [LintListGroup] = []
        for list in facts.nodes(.list) {
            var depth = 0, bullets = true, inFootnote = false, ancestor = facts.parents[list]
            while ancestor > 0 {
                if document.nodes[ancestor].kind == NodeKind("footnotes.definition") { inFootnote = true }
                if case .list(let attributes) = document.nodes[ancestor].data {
                    depth += 1
                    if case .ordered = attributes.style { bullets = false }
                }
                ancestor = facts.parents[ancestor]
            }
            var items: [LintListItem] = [], multiline = false
            if case .list(let attributes) = document.nodes[list].data { multiline = !attributes.isTight }
            var nextItem = document.nodes[list].firstChild
            while let child = nextItem {
                nextItem = document.nodes[child].nextSibling
                let node = document.nodes[child], line = facts.line(containing: node.range.lowerBound)
                let prefix = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
                var at = prefix
                while at < line.end, HeadingATX.space(source[at]) { at += 1 }
                let start = at
                var number: Int?
                if at < line.end, (48...57).contains(source[at]) {
                    var value = 0
                    while at < line.end, at - start < 9, (48...57).contains(source[at]) {
                        value = value * 10 + Int(source[at] - 48); at += 1
                    }
                    number = value
                }
                guard at < line.end, number == nil ? [UInt8(42), 43, 45].contains(source[at]) : [UInt8(41), 46].contains(source[at]) else { continue }
                at += 1
                let marker = SourceRange(start, at), gapStart = at
                while at < line.end, HeadingATX.space(source[at]) { at += 1 }
                items.append(LintListItem(node: child, marker: marker, gap: SourceRange(gapStart, at), line: line,
                    column: Self.column(source, line: line, to: start), number: number))
                // A loose list, wrapped paragraph, nested list, fence or second paragraph
                // makes the whole list use its *_multi marker-spacing setting.
                if let block = document.nodes[child].firstChild {
                    if document.nodes[block].nextSibling != nil { multiline = true }
                    let end = document.nodes[block].range.upperBound
                    if end > line.next { multiline = true }
                }
            }
            groups.append(LintListGroup(node: list, items: items, depth: depth, allBulletAncestors: bullets,
                                        nested: depth > 0, multiline: multiline, inFootnote: inFootnote))
        }
        self.groups = groups
    }

    /// Physical columns preserve tab expansion; explicit quote prefixes and
    /// their optional single separator are structural, not list indentation.
    static func column(_ source: [UInt8], line: LintLine, to end: Int, expandingTabs: Bool = true) -> Int {
        var at = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
        var column = 0, removed = 0, quoteContentStart = 0, listPrefix = false
        while at < end {
            if source[at] == 62 {
                let before = column
                // Indentation before a quote belongs to that quote. Keep
                // preceding list padding when the quote is inside an item.
                if !listPrefix { removed += before - quoteContentStart }
                column += 1; at += 1
                var separator = 0
                if at < end, HeadingATX.space(source[at]) {
                    column += source[at] == 9 && expandingTabs ? 4 - column % 4 : 1; at += 1
                    separator = 1
                }
                // A tab supplies only one optional quote-separator column;
                // its remaining columns still indent the following content.
                removed += 1 + separator
                quoteContentStart = before + 1 + separator
                listPrefix = false
            } else {
                if !HeadingATX.space(source[at]) { listPrefix = true }
                column += source[at] == 9 && expandingTabs ? 4 - column % 4 : 1; at += 1
            }
        }
        return column - removed
    }

    static func blank(_ facts: RecommendedFacts, _ line: LintLine) -> Bool {
        let source = facts.document.source
        let start = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
        return source[min(start, line.end)..<line.end].allSatisfy { HeadingATX.space($0) || $0 == 62 }
    }
}
