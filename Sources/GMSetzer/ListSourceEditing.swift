public import SetzerSyntax
public import SetzerParser

/// Extensible identity of one explicit list hierarchy operation.
public struct MarkdownListIndentAction: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let indent = Self(rawValue: "indent")
    public static let outdent = Self(rawValue: "outdent")
}

extension MarkdownSourceEdit {
    /// Continues the nearest parsed list item/quote, or leaves its empty
    /// prefix. A new task is unchecked. Ambiguous/protected boundaries refuse.
    public static func continueListOrQuote(bytes: [UInt8], atUTF8Offset offset: Int,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try ListSourceEditing.continueAt(bytes, offset: offset, parser: parser, control: control)
    }

    /// Moves one complete item/subtree. Indent requires a previous sibling;
    /// outermost outdent is a snapshot-bound no-op. No quote is implicitly left.
    public static func changeListIndentation(bytes: [UInt8], atUTF8Offset offset: Int,
        action: MarkdownListIndentAction,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try ListSourceEditing.indent(bytes, offset: offset, action: action, parser: parser, control: control)
    }

    /// Renumbers only the immediate items of one parsed ordered list. Delimiter
    /// and explicit leading-zero width are retained; wider markers shift continuation
    /// indentation. Values must fit CommonMark's nine decimal digits.
    public static func renumberList(bytes: [UInt8], atUTF8Offset offset: Int, startingAt start: Int = 1,
        parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
        control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
            maximumVisitedNodes: 1_000_000, maximumEntries: 1_000_000,
            maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try ListSourceEditing.renumber(bytes, offset: offset, start: start, parser: parser, control: control)
    }
}

internal enum ListSourceEditing {
    static let ceiling = 8 << 20, maximumNumber = 999_999_999
    static func issue(_ name: String, _ text: String,
                      status: DocumentServiceStatus = .unsupported) -> DocumentServiceIssue {
        .init("edit.list." + name, text, status: status)
    }
    static func isItem(_ node: Node) -> Bool { node.kind == .listItem || node.kind == .taskListItem }

    struct Line {
        let range: SourceRange
        let contentEnd: Int
    }
    struct Context {
        let facts: InlineSourceEditing.Facts
        let parser: MarkdownParser
        let index: SourceIndex
        let lines: [Line]
        let parents: [Int?]
        let protectedIndentation: [Int: Int]
        let offset: Int
        var headers: [Int: MarkdownContainerSource.Marker] = [:]
        var document: Document { facts.document }

        init(_ bytes: [UInt8], offset: Int, parser: MarkdownParser, budget: inout DocumentServiceBudget) throws {
            guard bytes.count <= ceiling else { throw DocumentServiceIssue("limit.sourceBytes", "Source exceeds the command limit.", status: .limited) }
            try budget.step(bytes.count)
            guard String(validating: bytes, as: UTF8.self) != nil else { throw issue("invalidUTF8", "Source must be valid UTF-8.") }
            let index = SourceIndex(bytes)
            guard index.utf16Offset(atUTF8Offset: offset) != nil else {
                throw issue("invalidPosition", "Position is not an addressable UTF-8 boundary.", status: .invalidSelection)
            }
            let parser = try parser.validated(), document = parser.parse(bytes: bytes)
            guard document.diagnostics.isEmpty else { throw issue("incompleteParse", "A complete parse is required.", status: .incompleteParse) }
            guard document.tokens != nil else { throw issue("syntaxDetailsRequired", "List commands require native syntax details.") }
            let facts = try InlineSourceEditing.Facts(document, budget: &budget)
            try budget.emit(document.nodes.count + index.lineCount)
            var parents = [Int?](repeating: nil, count: document.nodes.count)
            var protectedIndentation: [Int: Int] = [:]
            for (i, node) in document.nodes.enumerated() {
                try budget.visit()
                if case .codeBlock(_, let literal) = node.data {
                    try budget.step(literal.utf8.count)
                    var content = literal.utf8.makeIterator()
                    for segment in node.sourceSegments {
                        try budget.step(); try budget.emit()
                        let first = content.next()
                        if let first, first != 10 {
                            while let byte = content.next(), byte != 10 {}
                        }
                        // Native code segments include the tab byte when only
                        // its virtual suffix belongs to the literal. Normalize
                        // that prefix tab, retaining every complete payload tab.
                        let partialTab = segment.lowerBound < segment.upperBound &&
                            bytes[segment.lowerBound] == 9 && first == 32
                        let start = segment.lowerBound + (partialTab ? 1 : 0)
                        if let line = index.position(atUTF8Offset: segment.lowerBound)?.line {
                            protectedIndentation[line - 1] = min(protectedIndentation[line - 1] ?? start, start)
                        }
                    }
                }
                var child = node.firstChild
                while let next = child { try budget.visit(); parents[next] = i; child = document.nodes[next].nextSibling }
            }
            var lines: [Line] = []
            for n in 1...index.lineCount {
                try budget.step()
                guard let start = index.utf8Offset(ofLine: n) else { throw issue("missingLine", "Native source line is unavailable.") }
                let end = n < index.lineCount ? index.utf8Offset(ofLine: n + 1) ?? bytes.count : bytes.count
                var content = end
                if content > start, bytes[content - 1] == 10 { content -= 1 }
                if content > start, bytes[content - 1] == 13 { content -= 1 }
                lines.append(.init(range: .init(start, end), contentEnd: content))
            }
            self.facts = facts; self.parser = parser; self.index = index; self.lines = lines
            self.parents = parents; self.offset = offset
            self.protectedIndentation = protectedIndentation
        }
        func line(at offset: Int) throws -> Int {
            guard let position = index.position(atUTF8Offset: offset) else { throw issue("invalidPosition", "Invalid source position.", status: .invalidSelection) }
            return position.line - 1
        }
        func containsCaret(_ node: Node) -> Bool {
            node.range.lowerBound <= offset && (offset < node.range.upperBound ||
                offset == document.source.count && document.source.last != 10 && document.source.last != 13 && node.range.upperBound == offset)
        }
        func target(itemsOnly: Bool, budget: inout DocumentServiceBudget) throws -> Int {
            var result: Int?, size = Int.max
            let physical = lines[try line(at: offset)]
            var forward: Int?, nearestMarker = Int.max
            var emptyQuote: Int?
            for (i, node) in document.nodes.enumerated() {
                try budget.visit()
                guard isItem(node) || !itemsOnly && node.kind == .blockQuote else { continue }
                var ownsCaret = containsCaret(node)
                for token in facts.tokens[i] ?? [] {
                    try budget.step()
                    guard token.role == (isItem(node) ? "core.list.marker" : "core.blockQuote.marker"),
                          physical.range.lowerBound <= token.range.lowerBound,
                          token.range.lowerBound <= physical.contentEnd else { continue }
                    if isItem(node), offset <= token.range.lowerBound, token.range.lowerBound < nearestMarker {
                        forward = i; nearestMarker = token.range.lowerBound
                    }
                    if node.kind == .blockQuote, offset >= token.range.upperBound {
                        try budget.step(physical.contentEnd - token.range.upperBound)
                        if document.source[token.range.upperBound..<physical.contentEnd].allSatisfy({ $0 == 32 || $0 == 9 }) {
                            emptyQuote = i
                        }
                    }
                    let end = max(token.range.upperBound, node.range.upperBound)
                    if end <= offset {
                        try budget.step(offset - end)
                        if document.source[end..<offset].allSatisfy({ $0 == 32 || $0 == 9 }) { ownsCaret = true }
                    }
                }
                guard ownsCaret else { continue }
                if node.range.count <= size { result = i; size = node.range.count }
            }
            guard let result = forward ?? emptyQuote ?? result else { throw issue("notApplicable", "No matching parsed list item or quote at this position.") }
            return result
        }
        func scope(_ node: Int, budget: inout DocumentServiceBudget) throws -> SourceRange {
            var next: Int? = node, list: Int?, quote: Int?
            while let i = next {
                try budget.visit()
                if document.nodes[i].kind == .list { list = i }
                if document.nodes[i].kind == .blockQuote { quote = i }
                if case .custom = document.nodes[i].data { throw issue("customContext", "Structural source commands do not guess custom container prefixes.") }
                next = parents[i]
            }
            let range = document.nodes[list ?? quote ?? node].range
            return .init(lines[try line(at: range.lowerBound)].range.lowerBound,
                         max(range.upperBound, lines[try line(at: offset)].contentEnd))
        }
        mutating func prefixes(before node: Int, budget: inout DocumentServiceBudget) throws -> [MarkdownContainerPrefix] {
            var ancestors: [Int] = [], parent = parents[node]
            while let i = parent { try budget.visit(); ancestors.append(i); parent = parents[i] }
            var prefixes: [MarkdownContainerPrefix] = []
            for i in ancestors.reversed() {
                let value = document.nodes[i]
                if value.kind == .blockQuote { prefixes.append(.quote) }
                else if isItem(value) {
                    let header = try header(i, prefixes: prefixes, budget: &budget)
                    prefixes.append(.item(marker: header.range, padding: header.padding))
                } else if case .custom = value.data { throw issue("customContext", "Unknown custom source prefixes are protected.") }
            }
            return prefixes
        }
        mutating func header(_ item: Int, budget: inout DocumentServiceBudget) throws -> MarkdownContainerSource.Marker {
            if let header = headers[item] { return header }
            let prefixes = try prefixes(before: item, budget: &budget)
            return try header(item, prefixes: prefixes, budget: &budget)
        }
        mutating func header(_ item: Int, prefixes: [MarkdownContainerPrefix], budget: inout DocumentServiceBudget) throws -> MarkdownContainerSource.Marker {
            if let header = headers[item] { return header }
            let markers = (facts.tokens[item] ?? []).filter { $0.role == "core.list.marker" }
            guard markers.count == 1, let marker = markers.first?.range else { throw issue("missingMarker", "A native list marker is required.") }
            let lineNumber = try line(at: marker.lowerBound), physical = lines[lineNumber]
            try budget.step(physical.range.count * max(1, prefixes.count))
            guard let result = MarkdownContainerSource.marker(physical.range, source: document.source,
                prefixes: prefixes, preservingFrom: protectedIndentation[lineNumber]), result.range == marker else {
                throw issue("missingMarker", "The source marker must match native container projection.")
            }
            headers[item] = result
            return result
        }
        func projection(_ line: Int, prefixes: [MarkdownContainerPrefix], lazy: Bool,
                        budget: inout DocumentServiceBudget) throws -> MarkdownContainerSource.Projection {
            try budget.step(lines[line].range.count * max(1, prefixes.count))
            guard let value = MarkdownContainerSource.project(lines[line].range, source: document.source, prefixes: prefixes, allowLazy: lazy), value.virtualSpaces == 0 else {
                throw issue("ambiguousPrefix", "The requested boundary has a missing or partial-tab container prefix.")
            }
            return value
        }
    }

    static func continuationPrefix(_ prefixes: [MarkdownContainerPrefix], budget: inout DocumentServiceBudget) throws -> [UInt8] {
        var bytes: [UInt8] = []
        for prefix in prefixes {
            try budget.step()
            switch prefix {
            case .quote: try budget.write(2); bytes += [62, 32]
            case .item(_, let padding): try budget.write(padding); bytes += Array(repeating: 32, count: padding)
            }
        }
        return bytes
    }
    static func numbered(_ number: Int, old: [UInt8]) -> [UInt8] {
        let digits = Array(String(number).utf8), width = old.first == 48 ? old.count - 1 : 0
        return Array(repeating: UInt8(48), count: max(0, width - digits.count)) + digits + [old.last ?? 46]
    }
    static func rawMarker(_ header: MarkdownContainerSource.Marker, source: [UInt8]) -> [UInt8] {
        Array(source[header.range.lowerBound..<header.range.upperBound])
    }
    static func normalizeGap(_ header: MarkdownContainerSource.Marker, context: Context,
                             edits: inout [SuggestedEdit], budget: inout DocumentServiceBudget) throws {
        let old = context.document.source[header.gap.lowerBound..<header.gap.upperBound]
        try budget.step(old.count)
        if old.contains(9) {
            guard header.gapColumns <= ceiling else { throw DocumentServiceIssue("limit.outputBytes", "Expanded marker whitespace exceeds the source limit.", status: .limited) }
            try budget.write(old.count + header.gapColumns); try budget.emit()
            edits.append(.init(range: header.gap, expected: Array(old), replacement: Array(repeating: 32, count: header.gapColumns)))
        }
    }
    static func shift(_ range: SourceRange, delta: Int, prefixes: [MarkdownContainerPrefix], context: Context,
                      edits: inout [SuggestedEdit], budget: inout DocumentServiceBudget) throws {
        guard delta != 0, !range.isEmpty else { return }
        let first = try context.line(at: range.lowerBound)
        for i in first..<context.lines.count {
            try budget.step()
            let line = context.lines[i]
            if line.range.lowerBound >= range.upperBound { break }
            guard line.contentEnd >= range.lowerBound else { continue }
            try budget.step(line.range.count * max(1, prefixes.count))
            guard let change = MarkdownContainerSource.indentation(line.range, source: context.document.source,
                prefixes: prefixes, delta: delta, preservingFrom: context.protectedIndentation[i]),
                  change.range.lowerBound >= line.range.lowerBound else {
                throw issue("ambiguousIndentation", "Indentation cannot be shifted without crossing the admitted item boundary.")
            }
            // Blank physical content carries no indentation to move. Preserve
            // its exact spelling rather than introducing whitespace-only edits.
            if change.range.upperBound == line.contentEnd { continue }
            guard change.spaces <= ceiling else { throw DocumentServiceIssue("limit.outputBytes", "Indentation exceeds the source limit.", status: .limited) }
            try budget.write(change.range.count + change.spaces); try budget.emit()
            let old = Array(context.document.source[change.range.lowerBound..<change.range.upperBound])
            let replacement = Array(repeating: UInt8(32), count: change.spaces)
            if old != replacement { edits.append(.init(range: change.range, expected: old, replacement: replacement)) }
        }
    }

    static func mapped(_ point: Int, edits: [SuggestedEdit], right: Bool) -> Int {
        var delta = 0
        for edit in edits {
            if point < edit.range.lowerBound { break }
            if point > edit.range.upperBound || point == edit.range.upperBound && (!edit.range.isEmpty || right) {
                delta += edit.replacement.count - edit.range.count
            } else if point > edit.range.lowerBound {
                return edit.range.lowerBound + delta + min(point - edit.range.lowerBound, edit.replacement.count)
            } else { break }
        }
        return point + delta
    }

    static func finish(_ context: Context, model: ListEditModel, scope: SourceRange,
                       edits input: [SuggestedEdit], caret: Int? = nil, budget: inout DocumentServiceBudget) throws -> MarkdownSourceEditPlan {
        let edits = input.filter { $0.expected != $0.replacement }
        if edits.isEmpty {
            try budget.check()
            return .init(original: context.document.source, candidate: context.document.source, edits: [],
                         affectedRange: scope, selection: .init(context.offset, context.offset))
        }
        let fix = try SuggestedFix(message: .init("source.list", defaultText: "Edit Markdown list structure"), edits: edits)
        var size = context.document.source.count
        for edit in fix.edits {
            try budget.step(); try budget.emit()
            guard edit.replacement.count <= ceiling - size + edit.range.count else {
                throw DocumentServiceIssue("limit.outputBytes", "Candidate exceeds the source limit.", status: .limited)
            }
            size += edit.replacement.count - edit.range.count
        }
        let expected = try model.events(budget: &budget)
        try budget.write(size)
        let bytes = try fix.applying(to: context.document.source)
        let parsed = context.parser.parse(bytes: bytes)
        guard parsed.diagnostics.isEmpty, parsed.renderingPolicy == context.document.renderingPolicy else {
            throw issue("semanticChange", "Candidate changed unrelated structure or parse completeness.")
        }
        let facts = try InlineSourceEditing.Facts(parsed, budget: &budget)
        let candidateScope = SourceRange(mapped(scope.lowerBound, edits: fix.edits, right: false), mapped(scope.upperBound, edits: fix.edits, right: true))
        let actual = try ListEditModel(facts, scope: candidateScope, budget: &budget).events(budget: &budget)
        guard expected.count == actual.count else { throw issue("semanticChange", "Candidate changed content or hierarchy beyond the declared edit.") }
        for i in expected.indices {
            try budget.step()
            guard expected[i] == actual[i] else { throw issue("semanticChange", "Candidate changed unrelated content, bindings or hierarchy.") }
        }
        let offset = caret ?? mapped(context.offset, edits: fix.edits, right: true)
        guard SourceIndex(bytes).utf16Offset(atUTF8Offset: offset) != nil else {
            throw issue("invalidResultPosition", "The resulting caret is not addressable.", status: .invalidSelection)
        }
        try budget.check()
        return .init(original: context.document.source, candidate: bytes, edits: fix.edits, affectedRange: scope, selection: .init(offset, offset))
    }
}
