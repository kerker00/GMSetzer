public import SetzerSyntax
public import SetzerParser

/// Zero-based semantic row and column; row zero is the header.
public struct MarkdownTablePosition: Hashable, Sendable {
    public let row: Int
    public let column: Int
    public init(row: Int, column: Int) { self.row = row; self.column = column }
}

/// One source-backed cell, an implicit empty cell, or a hidden overflow cell.
public struct MarkdownTableCell: Sendable {
    public let position: MarkdownTablePosition
    public let range: SourceRange
    /// Native content pieces, excluding escaped-pipe backslashes and padding.
    public let contentRanges: [SourceRange]
    /// Original spelling of the content, including its escapes.
    public let selection: SourceRange
    /// Native cell alignment; implicit and overflow cells have no alignment.
    public let alignment: TableAlignment
    public let isImplicit: Bool
    public let isOverflow: Bool
}

public struct MarkdownTableRow: Sendable {
    public let range: SourceRange
    public let lineRange: SourceRange
    public let cells: [MarkdownTableCell]
    public let sourceCellCount: Int
    public let isHeader: Bool
}

/// Immutable native facts for one admitted source snapshot. Missing and hidden
/// cells remain explicit; the delimiter is not counted as a semantic row.
public struct MarkdownTableGrid: Sendable {
    public let range: SourceRange
    public let delimiterRange: SourceRange
    public let alignments: [TableAlignment]
    public let rows: [MarkdownTableRow]
    internal let index: SourceIndex
    internal let delimiterCells: [SourceRange]
    internal let delimiterLineRange: SourceRange

    public var columnCount: Int { alignments.count }
    public func cell(at position: MarkdownTablePosition) -> MarkdownTableCell? {
        guard rows.indices.contains(position.row), rows[position.row].cells.indices.contains(position.column) else { return nil }
        return rows[position.row].cells[position.column]
    }
    /// A separator belongs to the cell on its right, except an empty cell's
    /// insertion anchor belongs to that cell. Container prefixes map to column zero.
    public func position(atUTF8Offset offset: Int) -> MarkdownTablePosition? {
        guard index.utf16Offset(atUTF8Offset: offset) != nil else { return nil }
        func column(_ ranges: [SourceRange], empty: [Bool] = []) -> Int {
            for i in ranges.indices {
                if offset < ranges[i].upperBound { return i }
                if offset == ranges[i].upperBound {
                    return empty.indices.contains(i) && empty[i] ? i : min(i + 1, ranges.count - 1)
                }
                if i + 1 < ranges.count, offset < ranges[i + 1].lowerBound { return i + 1 }
            }
            return max(0, ranges.count - 1)
        }
        if delimiterLineRange.lowerBound <= offset, offset <= delimiterRange.upperBound {
            return .init(row: 0, column: column(delimiterCells))
        }
        for (i, row) in rows.enumerated() {
            if row.lineRange.lowerBound <= offset, offset <= row.range.upperBound {
                let physical = row.cells.prefix(row.sourceCellCount)
                return .init(row: i, column: column(physical.map(\.range), empty: physical.map { $0.selection.isEmpty }))
            }
        }
        return nil
    }
}

/// Extensible identity of one explicit native table operation.
public struct MarkdownTableEditAction: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let insertRowBefore = Self(rawValue: "insertRowBefore")
    public static let insertRowAfter = Self(rawValue: "insertRowAfter")
    public static let deleteRow = Self(rawValue: "deleteRow")
    public static let moveRowUp = Self(rawValue: "moveRowUp")
    public static let moveRowDown = Self(rawValue: "moveRowDown")
    public static let insertColumnBefore = Self(rawValue: "insertColumnBefore")
    public static let insertColumnAfter = Self(rawValue: "insertColumnAfter")
    public static let deleteColumn = Self(rawValue: "deleteColumn")
    public static let moveColumnLeft = Self(rawValue: "moveColumnLeft")
    public static let moveColumnRight = Self(rawValue: "moveColumnRight")
}

public struct MarkdownTableNavigation: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let next = Self(rawValue: "next")
    public static let previous = Self(rawValue: "previous")
    public static let above = Self(rawValue: "above")
    public static let below = Self(rawValue: "below")
    public static let first = Self(rawValue: "first")
    public static let last = Self(rawValue: "last")
}

extension MarkdownSourceEdit {
    /// Reads the actual parsed grid, including implicit and overflow cells.
    public static func tableGrid(bytes: [UInt8], atUTF8Offset offset: Int,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownTableGrid {
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        return try TableSourceEditing.checked {
            try TableSourceEditing.Snapshot(bytes, offset: offset, parser: parser, budget: &budget).grid
        }
    }
    /// Changes one row or column; header promotion and missing-cell
    /// materialization are explicit table semantics. The last row/column
    /// deletes the table while retaining its container prefix.
    public static func editTable(bytes: [UInt8], atUTF8Offset offset: Int, action: MarkdownTableEditAction,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try TableSourceEditing.checked {
            try TableSourceEditing.edit(bytes, offset: offset, command: .edit(action), parser: parser, control: control)
        }
    }
    /// Selects the neighboring visible cell. Hidden cells refuse. Missing
    /// target cells are materialized; appending at the last cell is opt-in.
    public static func navigateTable(bytes: [UInt8], atUTF8Offset offset: Int, direction: MarkdownTableNavigation,
        appendRowAtEnd: Bool = false,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try TableSourceEditing.checked {
            try TableSourceEditing.edit(bytes, offset: offset, command: .navigate(direction, appendRowAtEnd), parser: parser, control: control)
        }
    }
    /// Sets the selected visible column's native GFM alignment.
    public static func alignTableColumn(bytes: [UInt8], atUTF8Offset offset: Int, alignment: TableAlignment,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try TableSourceEditing.checked {
            try TableSourceEditing.edit(bytes, offset: offset, command: .alignment(alignment), parser: parser, control: control)
        }
    }
    /// Pads the source grid using the package's existing display-width policy.
    /// Original container prefixes and cell payload spelling are retained.
    public static func formatTable(bytes: [UInt8], atUTF8Offset offset: Int,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try TableSourceEditing.checked {
            try TableSourceEditing.edit(bytes, offset: offset, command: .format, parser: parser, control: control)
        }
    }
}
