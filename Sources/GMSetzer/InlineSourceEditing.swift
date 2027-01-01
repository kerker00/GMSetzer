public import SetzerSyntax
public import SetzerParser

/// Extensible identity of an explicitly requested inline source command.
public struct MarkdownInlineStyle: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let emphasis = Self(rawValue: "emphasis")
    public static let strong = Self(rawValue: "strong")
    public static let strikethrough = Self(rawValue: "strikethrough")
    public static let code = Self(rawValue: "code")
}

/// Apply/remove are idempotent where admitted; toggle removes one complete
/// matching construct or applies a new one. Unknown identities refuse.
public struct MarkdownInlineEditAction: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let apply = Self(rawValue: "apply")
    public static let remove = Self(rawValue: "remove")
    public static let toggle = Self(rawValue: "toggle")
}

extension MarkdownSourceEdit {
    /// Formats one nonempty, source-contiguous inline selection. Removing a
    /// format requires its complete source construct or complete inner content;
    /// partial removal, cross-block and protected-syntax selections refuse.
    /// Code application makes the selected source literal; removal escapes its
    /// literal text rather than activating Markdown that was inside code.
    public static func inlineFormat(bytes: [UInt8], selection: SourceRange,
                                    style: MarkdownInlineStyle,
                                    action: MarkdownInlineEditAction = .toggle,
                                    parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
                                    control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
                                        maximumVisitedNodes: 200_000, maximumEntries: 200_000,
                                        maximumOutputBytes: 64 << 20, maximumWork: 128 << 20)) throws -> MarkdownSourceEditPlan {
        try InlineSourceEditing.prepare(bytes, selection: selection, style: style,
                                        action: action, parser: parser, control: control)
    }
}

internal enum InlineSourceEditing {
    static let ceiling = 8 << 20
    static func issue(_ name: String, _ message: String,
                      status: DocumentServiceStatus = .unsupported) -> DocumentServiceIssue {
        .init("edit.inline." + name, message, status: status)
    }

    struct Facts {
        let document: Document
        let tokens: [Int: [SyntaxToken]]
        init(_ document: Document, budget: inout DocumentServiceBudget) throws {
            guard let all = document.tokens else {
                throw issue("syntaxDetailsRequired", "Inline commands require collected syntax details.")
            }
            var grouped: [Int: [SyntaxToken]] = [:]
            for token in all {
                try budget.step(); try budget.emit()
                grouped[token.owner, default: []].append(token)
            }
            self.document = document; self.tokens = grouped
        }
    }

    struct Markers {
        let owner: Int
        let open: SourceRange
        let close: SourceRange
        var inner: SourceRange { .init(open.upperBound, close.lowerBound) }
        var whole: SourceRange { .init(open.lowerBound, close.upperBound) }
    }

    static func matches(_ data: NodeData, _ style: MarkdownInlineStyle) -> Bool {
        switch data {
        case .emphasis: style == .emphasis
        case .strong: style == .strong
        case .strikethrough: style == .strikethrough
        case .code: style == .code
        default: false
        }
    }

    static func markers(_ owner: Int, facts: Facts) -> Markers? {
        let node = facts.document.nodes[owner]
        let prefix: String
        switch node.data {
        case .code: prefix = "core.code."
        case .emphasis, .strong: prefix = "core.emphasis."
        case .strikethrough: prefix = "gfm.strikethrough."
        default: return nil
        }
        let owned = facts.tokens[owner] ?? []
        let opening = owned.filter { $0.role == prefix + "open" }
        let closing = owned.filter { $0.role == prefix + "close" }
        guard opening.count == 1, closing.count == 1,
              let open = opening.first?.range, let close = closing.first?.range,
              open.lowerBound == node.range.lowerBound, close.upperBound == node.range.upperBound,
              !open.isEmpty, open.count == close.count, open.upperBound <= close.lowerBound else { return nil }
        let spelling = facts.document.source[open.lowerBound..<open.upperBound]
        guard spelling.elementsEqual(facts.document.source[close.lowerBound..<close.upperBound]) else { return nil }
        switch node.data {
        case .code:
            guard spelling.allSatisfy({ $0 == 96 }) else { return nil }
        case .emphasis, .strong:
            let width = node.kind == .strong ? 2 : 1
            guard spelling.count == width, let first = spelling.first, first == 42 || first == 95,
                  spelling.allSatisfy({ $0 == first }) else { return nil }
        case .strikethrough:
            guard spelling.count <= 2, spelling.allSatisfy({ $0 == 126 }) else { return nil }
        default: return nil
        }
        return .init(owner: owner, open: open, close: close)
    }

    static func prepare(_ bytes: [UInt8], selection: SourceRange, style: MarkdownInlineStyle,
                        action: MarkdownInlineEditAction, parser: MarkdownParser,
                        control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        guard [MarkdownInlineStyle.emphasis, .strong, .strikethrough, .code].contains(style),
              [MarkdownInlineEditAction.apply, .remove, .toggle].contains(action) else {
            throw issue("unknownCommand", "Unknown inline style or action.")
        }
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        guard bytes.count <= ceiling else {
            throw DocumentServiceIssue("limit.sourceBytes", "Source exceeds the command limit.", status: .limited)
        }
        try budget.step(bytes.count)
        guard String(validating: bytes, as: UTF8.self) != nil else {
            throw issue("invalidUTF8", "Source must be valid UTF-8.")
        }
        guard !selection.isEmpty, SourceIndex(bytes).utf16Range(for: selection) != nil else {
            throw issue("invalidSelection", "A nonempty addressable UTF-8 selection is required.", status: .invalidSelection)
        }
        let parser = try parser.validated()
        if style == .strikethrough,
           !parser.profile.extensions.contains(where: { $0.identifier == BuiltinExtension.strikethrough.rawValue }) {
            throw issue("grammar", "Strikethrough must be selected by the parser profile.")
        }
        let document = parser.parse(bytes: bytes)
        guard document.diagnostics.isEmpty else { throw issue("incompleteParse", "A complete parse is required.", status: .incompleteParse) }
        let facts = try Facts(document, budget: &budget)
        var inBlock = false
        for node in document.nodes {
            try budget.visit()
            guard overlaps(node.range, selection) else { continue }
            switch node.data {
            case .custom, .htmlInline, .htmlBlock, .codeBlock:
                throw issue("protectedSyntax", "The selection intersects protected syntax.")
            case .paragraph, .heading, .tableCell:
                if node.range.contains(selection) { inBlock = true }
            default: break
            }
        }
        guard inBlock else { throw issue("crossBlock", "The selection must stay within one inline block.") }
        let effective = style == .code ? selection : try trimmed(selection, bytes: bytes, budget: &budget)
        var exact: Markers?, ancestor: Markers?, containedStyle = false
        for (i, node) in document.nodes.enumerated() {
            try budget.visit()
            guard matches(node.data, style), overlaps(node.range, effective) else { continue }
            try budget.step((facts.tokens[i]?.count ?? 0) * 2 + node.range.count)
            guard let marker = markers(i, facts: facts) else {
                throw issue("missingMarkers", "A matching format requires its native source-spelled markers.")
            }
            let unpadded = style == .code ? codeInner(marker.inner, bytes: bytes) : marker.inner
            if effective == marker.whole || effective == marker.inner || effective == unpadded {
                if let previous = exact {
                    if marker.whole.count < previous.whole.count { exact = marker }
                } else { exact = marker }
            }
            if marker.inner.contains(effective) {
                if let previous = ancestor {
                    if marker.whole.count < previous.whole.count { ancestor = marker }
                } else { ancestor = marker }
            }
            if effective.contains(marker.whole) { containedStyle = true }
        }
        if action == .apply, let existing = exact ?? ancestor {
            try budget.check()
            return .init(original: bytes, candidate: bytes, edits: [], affectedRange: existing.whole, selection: selection)
        }
        if action != .apply, let exact {
            return try remove(exact, facts: facts, style: style, parser: parser, budget: &budget)
        }
        if ancestor != nil { throw issue("partialRemoval", "Removing a format requires its complete construct or complete inner content.") }
        let slice = try admittedSlice(effective, facts: facts, budget: &budget)
        if action == .remove {
            guard !containedStyle else { throw issue("mixedRemoval", "Removing multiple or mixed constructs requires an explicit richer selection.") }
            try budget.check()
            return .init(original: bytes, candidate: bytes, edits: [], affectedRange: selection, selection: selection)
        }
        return try apply(effective, affected: selection, slice: slice, facts: facts,
                         style: style, parser: parser, budget: &budget)
    }

    static func overlaps(_ a: SourceRange, _ b: SourceRange) -> Bool {
        a.lowerBound < b.upperBound && b.lowerBound < a.upperBound
    }

    static func trimmed(_ range: SourceRange, bytes: [UInt8], budget: inout DocumentServiceBudget) throws -> SourceRange {
        try budget.step(range.count)
        let scalars = String(decoding: bytes[range.lowerBound..<range.upperBound], as: UTF8.self).unicodeScalars
        var lower = range.lowerBound, upper = range.upperBound
        for scalar in scalars { if !InlineDecoding.whitespace(scalar) { break }; lower += scalar.utf8.count }
        for scalar in scalars.reversed() { if !InlineDecoding.whitespace(scalar) { break }; upper -= scalar.utf8.count }
        guard lower < upper else { throw issue("whitespaceOnly", "Emphasis styles require non-whitespace content.") }
        return .init(lower, upper)
    }

    static func codeInner(_ range: SourceRange, bytes: [UInt8]) -> SourceRange {
        let raw = bytes[range.lowerBound..<range.upperBound]
        if raw.count >= 2, raw.first == 32, raw.last == 32, raw.contains(where: { $0 != 32 && $0 != 10 && $0 != 13 }) {
            return .init(range.lowerBound + 1, range.upperBound - 1)
        }
        return range
    }

    /// Exact child slices, including decoded partial text at either end. A
    /// hole never consumes part of a link, delimiter, escape or entity.
    static func admittedSlice(_ range: SourceRange, facts: Facts,
                              budget: inout DocumentServiceBudget) throws -> [Int: [SourceEditSemanticEvent]] {
        let doc = facts.document
        var candidates: [Int] = []
        for (i, node) in doc.nodes.enumerated() {
            try budget.visit()
            guard node.range.contains(range) else { continue }
            switch node.data {
            case .paragraph, .heading, .tableCell, .emphasis, .strong, .strikethrough, .link:
                try budget.emit(); candidates.append(i)
            default: break
            }
        }
        try budget.step(candidates.count * max(1, Int.bitWidth - candidates.count.leadingZeroBitCount))
        candidates.sort { doc.nodes[$0].range.count < doc.nodes[$1].range.count }
        for parent in candidates {
            var child = doc.nodes[parent].firstChild, cursor = range.lowerBound
            var overrides: [Int: [SourceEditSemanticEvent]] = [:], inserted = false, valid = true
            while let i = child {
                try budget.visit()
                let node = doc.nodes[i]; child = node.nextSibling
                guard overlaps(node.range, range) else { continue }
                let lower = max(range.lowerBound, node.range.lowerBound), upper = min(range.upperBound, node.range.upperBound)
                guard lower == cursor else { valid = false; break }
                var events: [SourceEditSemanticEvent] = []
                if case .text(let literal) = node.data {
                    let whole = try decoded(node.range, source: doc.source, budget: &budget)
                    let prefix = try decoded(.init(node.range.lowerBound, lower), source: doc.source, budget: &budget)
                    let middle = try decoded(.init(lower, upper), source: doc.source, budget: &budget)
                    let suffix = try decoded(.init(upper, node.range.upperBound), source: doc.source, budget: &budget)
                    try budget.step(literal.utf8.count * 2)
                    var original = literal.utf8.makeIterator(), partitionMatches = true
                    for part in [prefix, middle, suffix] {
                        for byte in part.utf8 { if original.next() != byte { partitionMatches = false; break } }
                        if !partitionMatches { break }
                    }
                    guard whole.utf8.elementsEqual(literal.utf8), partitionMatches, original.next() == nil else { valid = false; break }
                    try budget.write(prefix.utf8.count + suffix.utf8.count)
                    if !prefix.isEmpty { events.append(.text(Array(prefix.utf8))) }
                    if !inserted { events.append(.hole); inserted = true }
                    if !suffix.isEmpty { events.append(.text(Array(suffix.utf8))) }
                } else {
                    guard range.contains(node.range) else { valid = false; break }
                    if node.kind == .softBreak || node.kind == .hardBreak {
                        let raw = doc.source[node.range.lowerBound..<node.range.upperBound]
                        try budget.step(raw.count)
                        guard raw.contains(10) || raw.contains(13),
                              raw.allSatisfy({ [UInt8(10), 13, 32, 9, 92].contains($0) }) else { valid = false; break }
                    }
                    if !inserted { events.append(.hole); inserted = true }
                }
                try budget.emit(events.count + 1)
                overrides[i] = events; cursor = upper
            }
            if valid, inserted, cursor == range.upperBound { return overrides }
        }
        throw issue("unsupportedBoundary", "Selection boundaries must be complete inline children or independently decodable text.")
    }

    /// Charge the exact single-pass decoding size before materializing text.
    /// The parser's own decoder remains the authority for escapes/entities.
    static func decoded(_ range: SourceRange, source: [UInt8], budget: inout DocumentServiceBudget) throws -> String {
        var cursor = range.lowerBound, size = 0
        while cursor < range.upperBound {
            try budget.step()
            let byte = source[cursor]
            if byte == 92, cursor + 1 < range.upperBound, InlineDecoding.punctuation(source[cursor + 1]) {
                size += 1; cursor += 2
            } else if byte == 38, let match = InlineDecoding.entity(source, at: cursor), match.end <= range.upperBound {
                size += match.text.utf8.count; cursor = match.end
            } else { size += byte == 0 ? 3 : 1; cursor += 1 }
        }
        try budget.write(size)
        return InlineDecoding.decode(source[range.lowerBound..<range.upperBound])
    }

    static func candidate(_ facts: Facts, edits: [SuggestedEdit], budget: inout DocumentServiceBudget) throws -> [UInt8] {
        let size = facts.document.source.count + edits.reduce(0) { $0 + $1.replacement.count - $1.range.count }
        guard size <= ceiling else { throw DocumentServiceIssue("limit.outputBytes", "Output exceeds the command limit.", status: .limited) }
        try budget.write(size); try budget.emit(edits.count)
        return try SuggestedFix(message: .init("source.inline", defaultText: "Format Markdown inline content"), edits: edits).applying(to: facts.document.source)
    }

    static func apply(_ range: SourceRange, affected: SourceRange,
                      slice: [Int: [SourceEditSemanticEvent]], facts: Facts,
                      style: MarkdownInlineStyle, parser: MarkdownParser,
                      budget: inout DocumentServiceBudget) throws -> MarkdownSourceEditPlan {
        let source = facts.document.source
        let expected = try SourceEditSemantics.events(facts, replacements: style == .code ? slice : [:], budget: &budget)
        let spellings: [String]
        let literal: String?
        var padding = false, extraEscape = false
        if style == .code {
            var longest = 0, run = 0, normalized: [UInt8] = [], cursor = range.lowerBound, decodedSize = 0
            try budget.write(range.count)
            while cursor < range.upperBound {
                try budget.step()
                let byte = source[cursor]
                decodedSize += byte == 0 ? 3 : 1
                run = byte == 96 ? run + 1 : 0; longest = max(longest, run)
                if byte == 13 {
                    normalized.append(32)
                    if cursor + 1 < range.upperBound, source[cursor + 1] == 10 { cursor += 1 }
                } else { normalized.append(byte == 10 ? 32 : byte) }
                cursor += 1
            }
            try budget.write(decodedSize)
            literal = InlineDecoding.decode(normalized, escapes: false, entities: false)
            padding = source[range.lowerBound] == 96 || source[range.upperBound - 1] == 96 ||
                (normalized.first == 32 && normalized.last == 32 && normalized.contains(where: { $0 != 32 }))
            guard source.count + 2 * (longest + 1 + (padding ? 1 : 0)) <= ceiling else {
                throw DocumentServiceIssue("limit.outputBytes", "Code delimiters exceed the output limit.", status: .limited)
            }
            spellings = [String(repeating: "`", count: longest + 1)]
        } else {
            literal = nil
            spellings = style == .emphasis ? ["*", "_"] : style == .strong ? ["**", "__"] : ["~~"]
            var cursor = range.upperBound
            while cursor > range.lowerBound, source[cursor - 1] == 92 { try budget.step(); cursor -= 1 }
            extraEscape = (range.upperBound - cursor) % 2 == 1
        }
        for spelling in spellings {
            let open = Array((spelling + (padding ? " " : "")).utf8)
            let close = Array(((padding ? " " : "") + (extraEscape ? "\\" : "") + spelling).utf8)
            try budget.write(open.count + close.count)
            let edits = [SuggestedEdit(range: .init(range.lowerBound, range.lowerBound), expected: [], replacement: open),
                         SuggestedEdit(range: .init(range.upperBound, range.upperBound), expected: [], replacement: close)]
            let bytes = try candidate(facts, edits: edits, budget: &budget)
            let nextDocument = parser.parse(bytes: bytes)
            guard nextDocument.diagnostics.isEmpty, nextDocument.renderingPolicy == facts.document.renderingPolicy else { continue }
            let next = try Facts(nextDocument, budget: &budget)
            let whole = SourceRange(range.lowerBound, range.upperBound + open.count + close.count)
            var target: Int?
            for (i, node) in nextDocument.nodes.enumerated() {
                try budget.visit()
                if node.range == whole && matches(node.data, style) { target = i; break }
            }
            guard let target else { continue }
            let actual: [SourceEditSemanticEvent]
            if let literal {
                try budget.step(literal.utf8.count)
                guard case .code(let parsed) = nextDocument.nodes[target].data,
                      parsed.utf8.elementsEqual(literal.utf8) else { continue }
                actual = try SourceEditSemantics.events(next, replacements: [target: [.hole]], budget: &budget)
            } else {
                actual = try SourceEditSemantics.events(next, unwrapping: target, budget: &budget)
            }
            guard try SourceEditSemantics.equal(expected, actual, budget: &budget) else { continue }
            try budget.check()
            return .init(original: source, candidate: bytes, edits: edits, affectedRange: affected,
                         selection: .init(range.lowerBound + open.count, range.upperBound + open.count + (extraEscape ? 1 : 0)))
        }
        throw issue("semanticChange", "No delimiter spelling preserves the requested inline delta and unrelated semantics.")
    }

    static func remove(_ marker: Markers, facts: Facts, style: MarkdownInlineStyle,
                       parser: MarkdownParser, budget: inout DocumentServiceBudget) throws -> MarkdownSourceEditPlan {
        let source = facts.document.source
        let edits: [SuggestedEdit], selection: SourceRange, expected: [SourceEditSemanticEvent]
        if style == .code, case .code(let literal) = facts.document.nodes[marker.owner].data {
            let escaped = try escapedLiteral(literal, budget: &budget)
            edits = [.init(range: marker.whole, expected: Array(source[marker.whole.lowerBound..<marker.whole.upperBound]), replacement: escaped)]
            selection = .init(marker.whole.lowerBound, marker.whole.lowerBound + escaped.count)
            try budget.write(literal.utf8.count)
            expected = try SourceEditSemantics.events(facts, replacements: [marker.owner: [.text(Array(literal.utf8))]], budget: &budget)
        } else {
            edits = [.init(range: marker.open, expected: Array(source[marker.open.lowerBound..<marker.open.upperBound]), replacement: []),
                     .init(range: marker.close, expected: Array(source[marker.close.lowerBound..<marker.close.upperBound]), replacement: [])]
            selection = .init(marker.open.lowerBound, marker.close.lowerBound - marker.open.count)
            expected = try SourceEditSemantics.events(facts, unwrapping: marker.owner, budget: &budget)
        }
        let bytes = try candidate(facts, edits: edits, budget: &budget)
        let nextDocument = parser.parse(bytes: bytes)
        guard nextDocument.diagnostics.isEmpty, nextDocument.renderingPolicy == facts.document.renderingPolicy else {
            throw issue("semanticChange", "Removing this format changes unrelated structure.")
        }
        let next = try Facts(nextDocument, budget: &budget)
        let actual = try SourceEditSemantics.events(next, budget: &budget)
        guard try SourceEditSemantics.equal(expected, actual, budget: &budget) else {
            throw issue("semanticChange", "Removing this format changes unrelated content or bindings.")
        }
        try budget.check()
        return .init(original: source, candidate: bytes, edits: edits, affectedRange: marker.whole, selection: selection)
    }

    static func escapedLiteral(_ literal: String, budget: inout DocumentServiceBudget) throws -> [UInt8] {
        let scalars = literal.unicodeScalars
        var lower = scalars.startIndex, upper = scalars.endIndex
        while lower < upper, InlineDecoding.whitespace(scalars[lower]) { try budget.step(); lower = scalars.index(after: lower) }
        while upper > lower {
            let previous = scalars.index(before: upper)
            if !InlineDecoding.whitespace(scalars[previous]) { break }
            try budget.step(); upper = previous
        }
        var output: [UInt8] = []
        for i in scalars.indices {
            try budget.step()
            let scalar = scalars[i], bytes: [UInt8]
            if i < lower || i >= upper { bytes = Array(("&#" + String(scalar.value) + ";").utf8) }
            else if scalar.value < 128, InlineDecoding.punctuation(UInt8(scalar.value)) { bytes = [92, UInt8(scalar.value)] }
            else { bytes = Array(String(scalar).utf8) }
            guard bytes.count <= ceiling - output.count else { throw DocumentServiceIssue("limit.outputBytes", "Escaped text exceeds the command limit.", status: .limited) }
            try budget.write(bytes.count); output.append(contentsOf: bytes)
        }
        return output
    }
}
