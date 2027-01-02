import SetzerSyntax
import SetzerParser
import SetzerAnalysis

extension TableSourceEditing {
    enum Command { case edit(MarkdownTableEditAction), navigate(MarkdownTableNavigation, Bool), alignment(TableAlignment), format }

    static func edit(_ bytes: [UInt8], offset: Int, command: Command, parser: MarkdownParser,
                     control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        let original = try Snapshot(bytes, offset: offset, parser: parser, budget: &budget)
        guard var position = original.grid.position(atUTF8Offset: offset) else { throw issue("invalidPosition", "Position is outside the native table's cells.") }
        var rows = original.rows, alignments = original.grid.alignments
        var selectContent = true, changed = true
        func emptyRow(_ columns: Int, _ budget: inout DocumentServiceBudget) throws -> Row {
            try budget.emit(columns)
            return .init(visible: Array(repeating: .empty, count: columns), hidden: [], origin: nil)
        }
        switch command {
        case .edit(let action):
            let known: [MarkdownTableEditAction] = [.insertRowBefore, .insertRowAfter, .deleteRow, .moveRowUp, .moveRowDown,
                .insertColumnBefore, .insertColumnAfter, .deleteColumn, .moveColumnLeft, .moveColumnRight]
            guard known.contains(action) else { throw issue("unknownAction", "Unknown table edit action.") }
            switch action {
            case .insertRowBefore, .insertRowAfter:
                let index = position.row + (action == .insertRowAfter ? 1 : 0)
                rows.insert(try emptyRow(alignments.count, &budget), at: index)
                position = .init(row: index, column: min(position.column, alignments.count - 1))
            case .deleteRow:
                rows.remove(at: position.row)
                position = .init(row: min(position.row, max(0, rows.count - 1)), column: min(position.column, alignments.count - 1))
            case .moveRowUp, .moveRowDown:
                let destination = position.row + (action == .moveRowUp ? -1 : 1)
                if rows.indices.contains(destination) { rows.swapAt(position.row, destination); position = .init(row: destination, column: min(position.column, alignments.count - 1)) }
                else { changed = false }
            default:
                guard position.column < alignments.count else { throw issue("overflowColumn", "A hidden cell has no visible schema column to edit.") }
                switch action {
                case .insertColumnBefore, .insertColumnAfter:
                    let column = position.column + (action == .insertColumnAfter ? 1 : 0)
                    alignments.insert(.none, at: column)
                    for i in rows.indices { try budget.step(); try budget.emit(); rows[i].visible.insert(.empty, at: column) }
                    position = .init(row: position.row, column: column)
                case .deleteColumn:
                    alignments.remove(at: position.column)
                    for i in rows.indices { try budget.step(); rows[i].visible.remove(at: position.column) }
                    position = .init(row: position.row, column: min(position.column, max(0, alignments.count - 1)))
                default:
                    let destination = position.column + (action == .moveColumnLeft ? -1 : 1)
                    if alignments.indices.contains(destination) {
                        alignments.swapAt(position.column, destination)
                        for i in rows.indices { try budget.step(); rows[i].visible.swapAt(position.column, destination) }
                        position = .init(row: position.row, column: destination)
                    } else { changed = false }
                }
            }
        case .alignment(let alignment):
            guard position.column < alignments.count else { throw issue("overflowColumn", "A hidden cell has no visible alignment.") }
            changed = alignments[position.column] != alignment
            alignments[position.column] = alignment; selectContent = false
        case .format: selectContent = false
        case .navigate(let direction, let append):
            guard position.column < alignments.count else { throw issue("overflowNavigation", "Hidden cells are exposed as facts, not visible navigation targets.") }
            let width = alignments.count, last = rows.count - 1
            switch direction {
            case .next:
                if position.column + 1 < width { position = .init(row: position.row, column: position.column + 1) }
                else if position.row < last { position = .init(row: position.row + 1, column: 0) }
                else if append { rows.append(try emptyRow(width, &budget)); position = .init(row: last + 1, column: 0) }
            case .previous:
                if position.column > 0 { position = .init(row: position.row, column: position.column - 1) }
                else if position.row > 0 { position = .init(row: position.row - 1, column: width - 1) }
            case .above: position = .init(row: max(0, position.row - 1), column: position.column)
            case .below: position = .init(row: min(last, position.row + 1), column: position.column)
            case .first: position = .init(row: 0, column: 0)
            case .last: position = .init(row: last, column: width - 1)
            default: throw issue("unknownAction", "Unknown table navigation direction.")
            }
            changed = rows.count != original.rows.count || original.grid.cell(at: position)?.isImplicit == true
        }
        if !changed {
            try budget.check()
            let selection = selectContent ? original.grid.cell(at: position)?.selection ?? .init(offset, offset) : .init(offset, offset)
            return .init(original: bytes, candidate: bytes, edits: [], affectedRange: original.range, selection: selection)
        }
        guard rows.isEmpty || rows[0].hidden.isEmpty else {
            throw issue("headerOverflow", "Promoting this row would expose or discard its hidden cells.")
        }
        return try finish(original, rows: rows, alignments: alignments, position: position,
                          selectContent: selectContent, budget: &budget)
    }

    static func render(_ original: Snapshot, rows: [Row], alignments: [TableAlignment],
                       budget: inout DocumentServiceBudget) throws -> [UInt8] {
        let maximum = ceiling - (original.source.count - original.range.count)
        var output: [UInt8] = []
        func append(_ bytes: [UInt8], _ budget: inout DocumentServiceBudget) throws {
            guard bytes.count <= maximum - output.count else { throw DocumentServiceIssue("limit.outputBytes", "Formatted candidate exceeds the source ceiling.", status: .limited) }
            try budget.write(bytes.count); output += bytes
        }
        func spaces(_ count: Int, _ budget: inout DocumentServiceBudget) throws {
            guard count <= maximum - output.count else { throw DocumentServiceIssue("limit.outputBytes", "Table padding exceeds the source ceiling.", status: .limited) }
            try budget.write(count); output += Array(repeating: 32, count: count)
        }
        let fallback = original.endings.first(where: { !$0.isEmpty }) ?? [10]
        if rows.isEmpty || alignments.isEmpty {
            try append(original.prefixes[0], &budget)
            if original.endings.last?.isEmpty == false { try append(fallback, &budget) }
            return output
        }
        guard rows.count <= maximumCells / alignments.count else {
            throw DocumentServiceIssue("limit.tableCells", "Materialized table exceeds the cell ceiling.", status: .limited)
        }
        var widths = alignments.map { $0 == .center ? 5 : $0 == .none ? 3 : 4 }
        var measured: [[Int]] = []
        for row in rows {
            try budget.step(); try budget.emit(row.visible.count)
            var values: [Int] = []
            for i in row.visible.indices {
                let raw = row.visible[i].raw
                try budget.write(raw.count)
                let width = MarkdownTableDisplayWidth.measure(String(decoding: raw, as: UTF8.self))
                widths[i] = max(widths[i], width); values.append(width)
            }
            measured.append(values)
        }
        let totalLines = rows.count + 1
        for line in 0..<totalLines {
            try budget.step()
            let rowIndex = line == 0 ? 0 : line - 1
            let prefix: [UInt8]
            if line == 0 { prefix = original.prefixes[0] }
            else if line == 1 { prefix = original.delimiterPrefix }
            else if let origin = rows[rowIndex].origin, origin > 0 { prefix = original.prefixes[origin] }
            else { prefix = original.continuationPrefix }
            try append(prefix, &budget); try append([124], &budget)
            for column in alignments.indices {
                try spaces(1, &budget)
                if line == 1 {
                    let alignment = alignments[column], left = alignment == .left || alignment == .center,
                        right = alignment == .right || alignment == .center
                    if left { try append([58], &budget) }
                    let count = widths[column] - (left ? 1 : 0) - (right ? 1 : 0)
                    guard count <= maximum - output.count else { throw DocumentServiceIssue("limit.outputBytes", "Delimiter exceeds the source ceiling.", status: .limited) }
                    try budget.write(count); output += Array(repeating: 45, count: count)
                    if right { try append([58], &budget) }
                } else {
                    let extra = widths[column] - measured[rowIndex][column], alignment = alignments[column]
                    let before = alignment == .right ? extra : alignment == .center ? extra / 2 : 0
                    try spaces(before, &budget); try append(rows[rowIndex].visible[column].raw, &budget)
                    try spaces(extra - before, &budget)
                }
                try append([32, 124], &budget)
            }
            if line != 1 {
                for hidden in rows[rowIndex].hidden {
                    try append([32], &budget); try append(hidden.raw, &budget); try append([32,124], &budget)
                }
            }
            let ending = line == totalLines - 1 ? original.endings.last ?? [] :
                line < original.endings.count && !original.endings[line].isEmpty ? original.endings[line] : fallback
            try append(ending, &budget)
        }
        return output
    }

    static func finish(_ original: Snapshot, rows: [Row], alignments: [TableAlignment],
                       position: MarkdownTablePosition, selectContent: Bool,
                       budget: inout DocumentServiceBudget) throws -> MarkdownSourceEditPlan {
        let replacement = try render(original, rows: rows, alignments: alignments, budget: &budget)
        try budget.write(original.range.count); try budget.emit()
        let edit = SuggestedEdit(range: original.range,
            expected: Array(original.source[original.range.lowerBound..<original.range.upperBound]), replacement: replacement)
        let fix = try SuggestedFix(message: .init("source.table", defaultText: "Edit native Markdown table"), edits: [edit])
        try budget.write(original.source.count - original.range.count + replacement.count)
        let candidate = try fix.applying(to: original.source)
        let deleted = rows.isEmpty || alignments.isEmpty
        let before = try SourceEditSemantics.events(original.facts,
            replacements: [original.table: deleted ? [] : [.hole]], budget: &budget)
        let selection: SourceRange, after: [SourceEditSemanticEvent]
        if deleted {
            let parsed = original.base.parser.parse(bytes: candidate)
            guard parsed.diagnostics.isEmpty, parsed.renderingPolicy == original.base.document.renderingPolicy else {
                throw issue("semanticChange", "The candidate changed parse completeness or rendering policy.")
            }
            let facts = try InlineSourceEditing.Facts(parsed, budget: &budget)
            after = try SourceEditSemantics.events(facts, budget: &budget)
            let caret = original.range.lowerBound + original.prefixes[0].count
            selection = .init(caret, caret)
        } else {
            let at = original.range.lowerBound + original.prefixes[0].count + 1
            let actual = try Snapshot(candidate, offset: at, parser: original.base.parser, budget: &budget)
            guard actual.base.document.renderingPolicy == original.base.document.renderingPolicy,
                  actual.grid.alignments == alignments, actual.rows.count == rows.count else {
                throw issue("semanticChange", "The candidate changed the table schema or row count.")
            }
            for i in rows.indices {
                try budget.step()
                guard actual.rows[i].hidden.map(\.raw) == rows[i].hidden.map(\.raw) else {
                    throw issue("hiddenCellsChanged", "Hidden cells must retain their spelling, order and hidden status.")
                }
                for j in alignments.indices {
                    guard try SourceEditSemantics.equal(actual.rows[i].visible[j].events, rows[i].visible[j].events, budget: &budget) else {
                        throw issue("semanticChange", "The candidate changed cell content or reference bindings.")
                    }
                }
            }
            after = try SourceEditSemantics.events(actual.facts, replacements: [actual.table: [.hole]], budget: &budget)
            guard let cell = actual.grid.cell(at: position) else { throw issue("invalidResultPosition", "No resulting target cell.") }
            if selectContent { selection = cell.selection }
            else {
                let old = original.grid.position(atUTF8Offset: original.base.offset).flatMap { original.grid.cell(at: $0) }
                let relative = max(0, original.base.offset - (old?.selection.lowerBound ?? original.base.offset))
                let caret = cell.selection.lowerBound + min(relative, cell.selection.count)
                selection = .init(caret, caret)
            }
        }
        guard try SourceEditSemantics.equal(before, after, budget: &budget), SourceIndex(candidate).utf16Range(for: selection) != nil else {
            throw issue("semanticChange", "The candidate changed unrelated structure, bindings or caret validity.")
        }
        try budget.check()
        return .init(original: original.source, candidate: candidate, edits: edit.expected == edit.replacement ? [] : [edit],
                     affectedRange: original.range, selection: selection)
    }
}
