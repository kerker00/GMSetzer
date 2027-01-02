package import SetzerSyntax

/// Package-only facts for source commands. Grammar stays in the parser;
/// consumers never receive mutable parser/container storage.
package enum MarkdownContainerPrefix: Sendable {
    case quote
    case item(marker: SourceRange, padding: Int)
}

package enum MarkdownContainerSource {
    package static func spacing(marker: [UInt8], whitespace: [UInt8], hasContent: Bool,
                                column: Int) -> (padding: Int, consumesWhitespace: Bool)? {
        let source = marker + whitespace + (hasContent ? [120] : [])
        let physical = SourceLine(0, source.count, source.count)
        let view = SourceLine(original: physical, offset: 0, column: column, virtual: 0, virtualSourceOffset: nil)
        guard let native = BlockParser.sourceListMarker(view, source: source, interrupting: false) else { return nil }
        return (native.padding, native.content.virtualIndentation == 0 &&
            native.content.contentRange.lowerBound == marker.count + whitespace.count)
    }

    private static func indentationCursor(_ view: SourceLine, before limit: Int?) -> SourceCursor {
        guard let limit, limit < view.contentRange.upperBound else { return SourceCursor(line: view) }
        let bounded = SourceLine(view.contentRange.lowerBound, max(view.contentRange.lowerBound, limit), view.range.upperBound)
        return SourceCursor(line: SourceLine(original: bounded, offset: view.contentRange.lowerBound,
            column: view.column, virtual: view.virtualIndentation, virtualSourceOffset: view.virtualSourceOffset))
    }
    package static func style(of marker: [UInt8]) -> ListStyle? {
        guard !marker.isEmpty, marker.count <= 10 else { return nil }
        let source = marker + [32, 120]
        guard let value = BlockParser.sourceListMarker(SourceLine(0, source.count, source.count), source: source, interrupting: false),
              value.range == SourceRange(0, marker.count) else { return nil }
        return value.style
    }
    package struct Projection: Sendable {
        package let offset: Int
        package let column: Int
        package let virtualSpaces: Int
        package let isLazy: Bool
    }
    package struct Marker: Sendable {
        package let range: SourceRange
        package let style: ListStyle
        package let padding: Int
        package let indent: Int
        package let gap: SourceRange
        package let gapColumns: Int
        package let contentOffset: Int
    }
    package struct Indentation: Sendable {
        package let range: SourceRange
        package let spaces: Int
    }

    private static func physical(_ range: SourceRange, source: [UInt8]) -> SourceLine {
        var end = range.upperBound
        if end > range.lowerBound, source[end - 1] == 10 { end -= 1 }
        if end > range.lowerBound, source[end - 1] == 13 { end -= 1 }
        let start = range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : range.lowerBound
        return SourceLine(start, end, range.upperBound)
    }

    private static func projected(_ range: SourceRange, source: [UInt8], prefixes: [MarkdownContainerPrefix],
                                  allowLazy: Bool) -> (SourceLine, Bool)? {
        var view = physical(range, source: source), lazy = false
        for prefix in prefixes {
            let next: SourceLine?
            switch prefix {
            case .quote: next = BlockParser.quoteContent(view, source: source)
            case .item(let marker, let padding):
                if range.lowerBound <= marker.lowerBound, marker.lowerBound < range.upperBound {
                    guard let native = BlockParser.sourceListMarker(view, source: source, interrupting: false), native.range == marker else { return nil }
                    next = native.content
                } else { next = BlockParser.itemContent(view, source: source, padding: padding, acceptsBlank: true) }
            }
            if let next { view = next }
            else if allowLazy {
                var cursor = SourceCursor(line: view)
                cursor.skipIndentation(in: source); view = cursor.view; lazy = true
            } else { return nil }
        }
        return (view, lazy)
    }

    package static func project(_ range: SourceRange, source: [UInt8], prefixes: [MarkdownContainerPrefix],
                                allowLazy: Bool = false) -> Projection? {
        guard let (view, lazy) = projected(range, source: source, prefixes: prefixes, allowLazy: allowLazy) else { return nil }
        return .init(offset: view.contentRange.lowerBound, column: view.column - view.virtualIndentation,
                     virtualSpaces: view.virtualIndentation, isLazy: lazy)
    }

    package static func marker(_ range: SourceRange, source: [UInt8], prefixes: [MarkdownContainerPrefix],
                               preservingFrom contentStart: Int? = nil) -> Marker? {
        guard let (view, _) = projected(range, source: source, prefixes: prefixes, allowLazy: false),
              let native = BlockParser.sourceListMarker(view, source: source, interrupting: false) else { return nil }
        var cursor = SourceCursor(line: view)
        let indent = cursor.skipIndentation(in: source)
        let column = cursor.logicalColumn + native.range.count
        let after = SourceLine(original: view, offset: native.range.upperBound, column: column, virtual: 0, virtualSourceOffset: nil)
        var gap = indentationCursor(after, before: contentStart)
        let columns = gap.skipIndentation(in: source)
        return .init(range: native.range, style: native.style, padding: native.padding, indent: indent,
                     gap: .init(native.range.upperBound, gap.offset), gapColumns: columns,
                     contentOffset: native.content.contentRange.lowerBound)
    }

    /// Normalize only indentation, preserving consumed ancestor columns when
    /// a tab straddled a prefix. Candidate semantic validation remains required.
    package static func indentation(_ range: SourceRange, source: [UInt8], prefixes: [MarkdownContainerPrefix],
                                    delta: Int, preservingFrom contentStart: Int? = nil) -> Indentation? {
        guard let (view, _) = projected(range, source: source, prefixes: prefixes, allowLazy: true) else { return nil }
        var cursor = indentationCursor(view, before: contentStart)
        let width = cursor.skipIndentation(in: source)
        let desired = width + delta
        var start = view.contentRange.lowerBound, retained = 0
        if view.virtualIndentation > 0, let tab = view.virtualSourceOffset {
            var column = 0, i = range.lowerBound
            if i == 0, source.starts(with: [0xEF, 0xBB, 0xBF]) { i = 3 }
            while i < tab {
                column += source[i] == 9 ? 4 - column % 4 : 1; i += 1
            }
            retained = (4 - column % 4) - view.virtualIndentation; start = tab
        }
        var quoteSpace = 0
        if desired > 0, case .quote? = prefixes.last, view.virtualIndentation == 0,
           view.contentRange.lowerBound > range.lowerBound, source[view.contentRange.lowerBound - 1] == 62 {
            quoteSpace = 1
        }
        return .init(range: .init(start, cursor.offset), spaces: retained + max(0, desired) + quoteSpace)
    }
}
