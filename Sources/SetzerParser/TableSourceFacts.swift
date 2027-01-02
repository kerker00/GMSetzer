package import SetzerSyntax

/// Package-only access to the existing native table grammar. The parser and
/// source commands share facts rather than maintaining another pipe scanner.
package enum MarkdownTableSource {
    package struct Row {
        package let cells: [SourceRange]
        package let pipes: [Int]
    }
    package static func row(_ range: SourceRange, source: [UInt8]) -> Row? {
        var cells: [SourceRange] = [], pipes: [Int] = []
        guard BlockParser.sourceTableRow(source: source, start: range.lowerBound, end: range.upperBound,
            leadingPipe: true, cell: { cells.append($0) }, pipe: { pipes.append($0) }) > 0 else { return nil }
        return .init(cells: cells, pipes: pipes)
    }
    package static func delimiter(_ range: SourceRange, source: [UInt8]) -> [TableAlignment]? {
        BlockParser.sourceTableDelimiter(range, source: source)
    }
    package static func content(_ range: SourceRange, source: [UInt8]) -> [SourceRange] {
        BlockParser.sourceTableCellContent(range, source: source)
    }
}
