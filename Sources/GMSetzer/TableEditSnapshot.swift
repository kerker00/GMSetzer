import SetzerSyntax
import SetzerParser

internal enum TableSourceEditing {
    static let ceiling = 8 << 20, maximumCells = 200_000
    static func checked<T>(_ operation: () throws -> T) throws -> T {
        do { return try operation() }
        catch let issue as DocumentServiceIssue {
            for prefix in ["edit.list.", "edit.inline."] where issue.code.hasPrefix(prefix) {
                throw DocumentServiceIssue("edit.table." + issue.code.dropFirst(prefix.count), issue.message, status: issue.status)
            }
            throw issue
        }
    }
    static func issue(_ name: String, _ message: String) -> DocumentServiceIssue {
        .init("edit.table." + name, message, status: .unsupported)
    }
    static func trimmed(_ range: SourceRange, source: [UInt8]) -> SourceRange {
        var lower = range.lowerBound, upper = range.upperBound
        while lower < upper, source[lower] == 32 || source[lower] == 9 { lower += 1 }
        while upper > lower, source[upper - 1] == 32 || source[upper - 1] == 9 { upper -= 1 }
        return .init(lower, upper)
    }
    struct Cell {
        let raw: [UInt8]
        let events: [SourceEditSemanticEvent]
        static var empty: Cell { .init(raw: [], events: []) }
    }
    struct Row {
        var visible: [Cell]
        let hidden: [Cell]
        let origin: Int?
    }
    struct Snapshot {
        let base: ListSourceEditing.Context
        let table: Int
        let grid: MarkdownTableGrid
        let rows: [Row]
        let prefixes: [[UInt8]]
        let delimiterPrefix: [UInt8]
        let continuationPrefix: [UInt8]
        let endings: [[UInt8]]
        let range: SourceRange
        var facts: InlineSourceEditing.Facts { base.facts }
        var source: [UInt8] { base.document.source }

        init(_ bytes: [UInt8], offset: Int, parser: MarkdownParser, budget: inout DocumentServiceBudget) throws {
            var base = try ListSourceEditing.Context(bytes, offset: offset, parser: parser, budget: &budget)
            var target: Int?, size = Int.max
            for (i,node) in base.document.nodes.enumerated() {
                try budget.visit()
                guard node.kind == .table else { continue }
                let beginning = base.lines[try base.line(at: node.range.lowerBound)].range.lowerBound
                if beginning <= offset, offset < node.range.upperBound ||
                    offset == bytes.count && bytes.last != 10 && bytes.last != 13 && node.range.upperBound == offset {
                    if node.range.count < size { target = i; size = node.range.count }
                }
            }
            guard let table = target, case .table(let attributes) = base.document.nodes[table].data,
                  !attributes.alignments.isEmpty else { throw issue("notApplicable", "No native table at this source position.") }
            let delimiterTokens = (base.facts.tokens[table] ?? []).filter { $0.role == "gfm.table.delimiterRow" }
            guard delimiterTokens.count == 1, let delimiter = delimiterTokens.first?.range else {
                throw issue("missingFacts", "A table requires its native delimiter-row fact.")
            }
            try budget.step(delimiter.count)
            guard MarkdownTableSource.delimiter(delimiter, source: bytes) == attributes.alignments,
                  let delimiterScan = MarkdownTableSource.row(delimiter, source: bytes) else {
                throw issue("inconsistentFacts", "Native delimiter spelling and table alignment disagree.")
            }
            let columns = attributes.alignments.count
            let ancestorPrefixes = try base.prefixes(before: table, budget: &budget)
            var continuation = try ListSourceEditing.continuationPrefix(ancestorPrefixes, budget: &budget)
            var rows: [Row] = [], publicRows: [MarkdownTableRow] = [], prefixes: [[UInt8]] = [], endings: [[UInt8]] = []
            var child = base.document.nodes[table].firstChild, totalCells = 0
            while let row = child {
                try budget.visit(); try budget.emit()
                let number = rows.count
                guard base.document.nodes[row].data == .tableRow(isHeader: number == 0) else {
                    throw issue("inconsistentFacts", "The first row must be the table header.")
                }
                let tokens = (base.facts.tokens[row] ?? []).filter { $0.role == "gfm.table.row" }
                guard tokens.count == 1, let content = tokens.first?.range else {
                    throw issue("missingFacts", "Every row requires its native complete source-row fact.")
                }
                let lineNumber = try base.line(at: content.lowerBound), physical = base.lines[lineNumber]
                guard content.upperBound == physical.contentEnd else { throw issue("inconsistentFacts", "Row facts must cover one complete physical content line.") }
                let projected = try base.projection(lineNumber, prefixes: ancestorPrefixes, lazy: true, budget: &budget)
                if number == 0, projected.offset <= content.lowerBound {
                    var column = projected.column
                    for byte in bytes[projected.offset..<content.lowerBound] {
                        try budget.step()
                        guard byte == 32 || byte == 9 else { throw issue("ambiguousPrefix", "Table indentation must be native whitespace.") }
                        column += byte == 9 ? 4 - column % 4 : 1
                    }
                    let extra = column - projected.column
                    try budget.write(extra); continuation += Array(repeating: 32, count: extra)
                }
                try budget.step(content.count)
                guard let scanned = MarkdownTableSource.row(content, source: bytes),
                      number != 0 || scanned.cells.count == columns else {
                    throw issue("inconsistentFacts", "Source cells and the header schema disagree.")
                }
                let count = max(columns, scanned.cells.count)
                guard count <= maximumCells - totalCells else {
                    throw DocumentServiceIssue("limit.tableCells", "Native table grid exceeds the cell ceiling.", status: .limited)
                }
                totalCells += count; try budget.emit(count)
                var nativeCells: [Int] = [], next = base.document.nodes[row].firstChild
                while let i = next { try budget.visit(); nativeCells.append(i); next = base.document.nodes[i].nextSibling }
                guard nativeCells.count == columns else { throw issue("inconsistentFacts", "A native row must contain its schema's visible cells.") }
                var visible: [Cell] = [], hidden: [Cell] = [], cells: [MarkdownTableCell] = []
                for column in 0..<count {
                    try budget.step()
                    let implicit = column >= scanned.cells.count
                    let raw = implicit ? SourceRange(content.upperBound, content.upperBound) : scanned.cells[column]
                    let selected = Self.trimmed(raw, source: bytes)
                    try budget.step(raw.count); try budget.write(selected.count)
                    let spelling = Array(bytes[selected.lowerBound..<selected.upperBound])
                    let pieces = implicit ? [] : MarkdownTableSource.content(raw, source: bytes)
                    try budget.emit(pieces.count)
                    var events: [SourceEditSemanticEvent] = []
                    if column < columns {
                        let native = base.document.nodes[nativeCells[column]]
                        guard native.range == raw,
                              native.data == .tableCell(alignment: implicit ? .none : attributes.alignments[column]),
                              native.sourceSegments == pieces else {
                            throw issue("inconsistentFacts", "A visible cell must match native source ownership and alignment.")
                        }
                        events = try SourceEditSemantics.events(base.facts, root: nativeCells[column], unwrapping: nativeCells[column], budget: &budget)
                        visible.append(.init(raw: spelling, events: events))
                    } else { hidden.append(.init(raw: spelling, events: [])) }
                    cells.append(.init(position: .init(row: number, column: column), range: raw, contentRanges: pieces,
                        selection: selected, alignment: column < columns && !implicit ? attributes.alignments[column] : .none,
                        isImplicit: implicit, isOverflow: column >= columns))
                }
                try budget.write(content.lowerBound - physical.range.lowerBound + physical.range.upperBound - physical.contentEnd)
                prefixes.append(Array(bytes[physical.range.lowerBound..<content.lowerBound]))
                endings.append(Array(bytes[physical.contentEnd..<physical.range.upperBound]))
                rows.append(.init(visible: visible, hidden: hidden, origin: number))
                publicRows.append(.init(range: content, lineRange: physical.range, cells: cells,
                    sourceCellCount: scanned.cells.count, isHeader: number == 0))
                child = base.document.nodes[row].nextSibling
            }
            guard let first = publicRows.first, let last = publicRows.last else { throw issue("inconsistentFacts", "A table requires a header.") }
            let delimiterLine = base.lines[try base.line(at: delimiter.lowerBound)]
            guard delimiterLine.range.lowerBound == first.lineRange.upperBound else {
                throw issue("inconsistentFacts", "The delimiter must immediately follow the native header.")
            }
            let range = SourceRange(first.lineRange.lowerBound, max(last.lineRange.upperBound, delimiterLine.range.upperBound))
            try budget.write(delimiter.lowerBound - delimiterLine.range.lowerBound)
            self.delimiterPrefix = Array(bytes[delimiterLine.range.lowerBound..<delimiter.lowerBound])
            endings.insert(Array(bytes[delimiterLine.contentEnd..<delimiterLine.range.upperBound]), at: 1)
            self.base = base; self.table = table; self.rows = rows; self.prefixes = prefixes
            self.endings = endings; self.continuationPrefix = continuation; self.range = range
            self.grid = .init(range: range, delimiterRange: delimiter, alignments: attributes.alignments,
                rows: publicRows, index: base.index, delimiterCells: delimiterScan.cells,
                delimiterLineRange: delimiterLine.range)
            try budget.check()
        }
        static func trimmed(_ range: SourceRange, source: [UInt8]) -> SourceRange {
            TableSourceEditing.trimmed(range, source: source)
        }
    }
}
