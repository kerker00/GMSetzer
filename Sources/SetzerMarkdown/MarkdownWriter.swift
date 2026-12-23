public import SetzerSyntax
import SetzerParser
import SetzerExtensions

/// Normalized Markdown spelling. Options never authorize semantic loss.
public struct MarkdownWriterOptions: Sendable, Hashable {
    /// Explicit output grammar, also used for semantic verification.
    public enum Flavor: Sendable, Hashable {
        /// Standard CommonMark without optional GFM grammar.
        case commonMark
        /// CommonMark with the package's built-in GFM selections.
        case gfm
    }
    /// Preferred unordered marker; adjacent-list boundaries may alternate it.
    public enum Bullet: String, Sendable, Hashable {
        /// A hyphen marker.
        case dash = "-"
        /// A plus marker.
        case plus = "+"
        /// An asterisk marker.
        case asterisk = "*"
    }
    /// Preferred ordered-list delimiter, preserving the original start value.
    public enum OrderedDelimiter: String, Sendable, Hashable {
        /// A decimal number followed by a period.
        case period = "."
        /// A decimal number followed by a closing parenthesis.
        case parenthesis = ")"
    }
    /// Preferred fenced-code marker; payloads can require a safer spelling.
    public enum Fence: String, Sendable, Hashable {
        /// Backtick fence, unless info text requires a tilde fence.
        case backtick = "`"
        /// Tilde fence.
        case tilde = "~"
    }
    /// Preserve soft breaks. Reflow would change CommonMark break semantics.
    public enum Wrapping: Sendable, Hashable {
        /// Preserve semantic soft breaks without prose reflow.
        case preserveSoftBreaks
    }
    /// Independently enabled existing extension grammars. Empty preserves 1.3 defaults.
    public var extensions: MarkdownWriterExtensions
    /// Grammar selected for emission and verification.
    public var flavor: Flavor
    /// Minimum list continuation width; actual width also accommodates marker.
    public var indentation: Int
    /// Preferred unordered-list marker.
    public var bullet: Bullet
    /// Preferred ordered-list delimiter.
    public var orderedDelimiter: OrderedDelimiter
    /// Increment subsequent item spellings; false repeats the list start.
    public var incrementOrderedMarkers: Bool
    /// Preferred code fence marker.
    public var fence: Fence
    /// Minimum fence width in 3...128; payload collisions can extend it.
    public var minimumFenceLength: Int
    /// Add a final LF except where raw HTML literal semantics require otherwise.
    public var finalNewline: Bool
    /// Semantic soft-break policy; 1.3 does not reflow prose.
    public var wrapping: Wrapping
    /// Select deterministic spelling. Invalid numeric options refuse at write.
    public init(flavor: Flavor = .commonMark, indentation: Int = 2, bullet: Bullet = .dash,
                orderedDelimiter: OrderedDelimiter = .period, incrementOrderedMarkers: Bool = true,
                fence: Fence = .backtick, minimumFenceLength: Int = 3, finalNewline: Bool = true,
                wrapping: Wrapping = .preserveSoftBreaks) {
        self.extensions = []
        self.flavor = flavor; self.indentation = indentation; self.bullet = bullet
        self.orderedDelimiter = orderedDelimiter; self.incrementOrderedMarkers = incrementOrderedMarkers
        self.fence = fence; self.minimumFenceLength = minimumFenceLength
        self.finalNewline = finalNewline; self.wrapping = wrapping
    }
    /// Select deterministic spelling with explicit existing extension grammars.
    public init(flavor: Flavor = .commonMark, indentation: Int = 2, bullet: Bullet = .dash,
                orderedDelimiter: OrderedDelimiter = .period, incrementOrderedMarkers: Bool = true,
                fence: Fence = .backtick, minimumFenceLength: Int = 3, finalNewline: Bool = true,
                wrapping: Wrapping = .preserveSoftBreaks, extensions: MarkdownWriterExtensions) {
        self.init(flavor: flavor, indentation: indentation, bullet: bullet,
            orderedDelimiter: orderedDelimiter, incrementOrderedMarkers: incrementOrderedMarkers,
            fence: fence, minimumFenceLength: minimumFenceLength, finalNewline: finalNewline, wrapping: wrapping)
        self.extensions = extensions
    }
    internal var valid: Bool { (2...4).contains(indentation) && (3...128).contains(minimumFenceLength) && extensions.subtracting(.all).isEmpty }
    internal var parser: MarkdownParser { extensionParser }
}

/// Writes validated trees and verifies the result by structural reparsing.
/// No file access or source mutation takes place. Raw Markdown HTML is retained;
/// this serializer is not an HTML sanitizer. Use HTMLReader for foreign HTML.
public struct MarkdownWriter: Sendable {
    /// Output grammar and deterministic spelling.
    public let options: MarkdownWriterOptions
    /// Handling of unsupported custom content and parse diagnostics.
    public let mode: ConversionMode
    /// Cooperative size, depth, work and finding-storage caps.
    public let limits: ConversionLimits
    /// Construct a synchronous writer; no parsing or I/O happens at init.
    public init(options: MarkdownWriterOptions = .init(), mode: ConversionMode = .strict,
                limits: ConversionLimits = .init()) {
        self.options = options; self.mode = mode; self.limits = limits
    }
    /// Only complete results expose Markdown. Explicitly enabled existing
    /// extensions retain their semantics; other custom nodes refuse in strict
    /// mode or use reported child/plain-text fallbacks in best effort.
    public func write(_ document: Document,
                      cancellation: @escaping @Sendable () -> Bool = { false }) -> MarkdownWriteResult {
        writeDocument(document, control: ConversionControl(mode: mode, limits: limits, stage: .markdownWriter, cancellation: cancellation))
    }

    internal func writeDocument(_ document: Document, control: ConversionControl) -> MarkdownWriteResult {
        var engine = MarkdownEmission(document: document, options: options, control: control)
        do {
            guard limits.valid, options.valid else {
                try engine.control.note("writer.invalid-options", "Invalid writer options or limits.", action: .refused)
                throw ConversionStop.refused
            }
            guard document.source.count <= limits.maximumInputBytes,
                  document.nodes.count <= limits.maximumNodes else { throw ConversionStop.limited }
            // Generated documents have no source buffer to bound their payloads.
            // Charge decoded strings before allocating escaped intermediate output.
            var payloadBytes = 0
            for (index, node) in document.nodes.enumerated() {
                try engine.control.tick()
                var strings: [String]
                switch node.data {
                case .text(let s), .code(let s), .htmlInline(let s): strings = [s]
                case .codeBlock(let info, let literal): strings = [info ?? "", literal]
                case .htmlBlock(let block): strings = [block.literal]
                case .link(let destination, let title), .image(let destination, let title): strings = [destination, title ?? ""]
                case .custom(_, _, let attributes):
                    strings = document.customLeafFallbacks[index].map { [$0] } ?? []
                    if node.kind == FrontMatter.kind, options.extensions.contains(.frontMatter), attributes["content"] == nil {
                        strings.append(try markdownFrontMatter(document, at: index).1)
                    }
                    for (key, value) in attributes {
                        try chargeMarkdownPayload(.string(key), depth: 0, bytes: &payloadBytes, control: &engine.control)
                        try chargeMarkdownPayload(value, depth: 0, bytes: &payloadBytes, control: &engine.control)
                    }
                default: strings = []
                }
                for string in strings {
                    let count = string.utf8.count
                    guard count <= limits.maximumInputBytes - payloadBytes else { throw ConversionStop.limited }
                    payloadBytes += count
                    try engine.control.tick(count)
                }
            }
            if options.extensions.contains(.footnotes) { _ = try markdownFootnotes(document, control: &engine.control) }
            if !document.diagnostics.isEmpty {
                try engine.control.note("writer.input-diagnostics", "Input parse has diagnostics.", action: .simplified)
            }
            let body = try engine.block(0, depth: 0)
            let trailingLF = engine.terminalRawHTMLNewline ?? options.finalNewline
            let output = body.isEmpty ? "" : body + (trailingLF ? "\n" : "")
            try engine.check(output)
            try engine.control.tick(output.utf8.count)
            let reparsed = options.parser.parse(output)
            guard reparsed.diagnostics.isEmpty else {
                try engine.control.note("writer.reparse-diagnostics", "Output reparsing did not complete without diagnostics.", action: .refused)
                throw ConversionStop.refused
            }
            let actual = try SemanticModel.nodes(reparsed, options: options, control: &engine.control)
            let expected = try SemanticModel.nodes(document, replacements: engine.replacements, options: options, control: &engine.control)
            guard actual == expected else {
                try engine.control.note("writer.semantic-mismatch", "Output cannot preserve this tree's semantics.", action: .refused)
                throw ConversionStop.refused
            }
            return MarkdownWriteResult(markdown: output, status: engine.control.status, report: engine.control.report)
        } catch {
            let status = engine.control.terminal(error)
            return MarkdownWriteResult(markdown: nil, status: status, report: engine.control.report)
        }
    }
}

internal struct MarkdownEmission {
    let document: Document
    let options: MarkdownWriterOptions
    var control: ConversionControl
    var replacements: [Int: SemanticModel.Replacement] = [:]

    // EOF inside pre/script/style/textarea is literal content. Adding/removing
    // its final LF would change that content, so this overrides spelling policy.
    var terminalRawHTMLNewline: Bool? {
        var index = 0
        while let last = document.children(of: index).last(where: { document.nodes[$0].kind != .referenceDefinition }) { index = last }
        if case .htmlBlock(let block) = document.nodes[index].data, rawHTMLHasOpenEnd(block) {
            return block.literal.hasSuffix("\n")
        }
        return nil
    }

    mutating func check(_ text: String) throws {
        guard text.utf8.count <= control.limits.maximumOutputBytes else { throw ConversionStop.limited }
    }
    mutating func enter(_ index: Int, _ depth: Int) throws {
        try control.tick()
        guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
        if options.flavor == .commonMark {
            switch document.nodes[index].data {
            case .table, .strikethrough, .taskListItem:
                try control.note("writer.profile-mismatch", "GFM content requires GFM output.", action: .refused, node: index)
            default: break
            }
        }
    }
    mutating func children(_ index: Int, depth: Int, inline: Bool = false,
                           emphasisDepth: Int = 0, tight: Bool = false, excluding: Int? = nil) throws -> String {
        var output = ""
        var text = ""
        var previousWasList = false
        var alternateList = false
        var afterMath = false
        for child in document.children(of: index) where child != excluding {
            if inline, case .text(let literal) = document.nodes[child].data {
                try enter(child, depth + 1)
                try control.tick(literal.utf8.count)
                if afterMath, let first = literal.utf8.first, (48...57).contains(first) {
                    output += "&#\(first);"
                    text += String(decoding: literal.utf8.dropFirst(), as: UTF8.self)
                } else { text += literal }
                if !literal.isEmpty { afterMath = false }
                continue
            }
            if !text.isEmpty { output += escape(text); text = "" }
            let isList = document.nodes[child].kind == .list
            alternateList = isList && previousWasList ? !alternateList : false
            let value = try inline ? self.inline(child, depth: depth + 1, emphasisDepth: emphasisDepth, parentKind: document.nodes[index].kind)
                : block(child, depth: depth + 1, alternateList: alternateList)
            if !value.isEmpty {
                if !inline && !output.isEmpty { output += tight ? "\n" : "\n\n" }
                output += value
                try check(output)
            }
            if document.nodes[child].kind != .referenceDefinition { previousWasList = isList }
            afterMath = document.nodes[child].kind == Math.inlineKind && options.extensions.contains(.math)
        }
        if !text.isEmpty { output += escape(text) }
        try check(output)
        return output
    }
    func escape(_ text: String) -> String {
        escapeMarkdownText(text, math: options.extensions.contains(.math), footnotes: options.extensions.contains(.footnotes))
    }
    mutating func unsupported(_ index: Int, depth: Int, inline: Bool) throws -> String {
        try control.note("writer.unsupported-node", "Custom syntax has no Markdown serialization.", action: .simplified,
                         node: index, range: document.source.isEmpty ? nil : document.nodes[index].range)
        let descendants = document.children(of: index)
        if descendants.isEmpty {
            let text = document.customLeafFallbacks[index] ?? ""
            replacements[index] = inline ? .text(text) : .paragraph(text)
            return escape(text)
        }
        replacements[index] = .children
        return try children(index, depth: depth, inline: inline)
    }
    mutating func block(_ index: Int, depth: Int, alternateList: Bool = false) throws -> String {
        try enter(index, depth)
        switch document.nodes[index].data {
        case .document, .listItem, .taskListItem:
            return try children(index, depth: depth)
        case .paragraph: return try children(index, depth: depth, inline: true)
        case .heading(let level):
            let content = try children(index, depth: depth, inline: true)
            if content.contains("\n") { return content + "\n" + (level == 1 ? "===" : "---") }
            return String(repeating: "#", count: level) + " " + content
        case .thematicBreak: return "***"
        case .referenceDefinition:
            try control.note("writer.reference-inlined", "References are emitted as resolved inline links.", node: index)
            return ""
        case .codeBlock(let info, let literal):
            var marker = options.fence.rawValue
            if marker == "`", info?.contains("`") == true { marker = "~" }
            let fence = String(repeating: marker, count: max(options.minimumFenceLength, longestRun(literal, marker: marker) + 1))
            let suffix = (info ?? "").isEmpty ? "" : " " + escapeInfo(info!)
            let content = literal + (!literal.isEmpty && !literal.hasSuffix("\n") ? "\n" : "")
            return fence + suffix + "\n" + content + fence
        case .htmlBlock(let html):
            if rawHTMLHasOpenEnd(html) {
                var literal = html.literal
                if literal.hasSuffix("\n") { literal.removeLast() }
                return literal
            }
            return stripFinalNewlines(html.literal)
        case .blockQuote:
            let value = try children(index, depth: depth)
            return value.split(separator: "\n", omittingEmptySubsequences: false).map { $0.isEmpty ? ">" : "> " + $0 }.joined(separator: "\n")
        case .list(let attributes):
            var items: [String] = []
            for (ordinal, item) in document.children(of: index).enumerated() {
                let marker: String
                switch attributes.style {
                case .bullet: marker = alternateList ? (options.bullet == .dash ? "+" : "-") : options.bullet.rawValue
                case .ordered(let start, _):
                    let number = options.incrementOrderedMarkers ? start + ordinal : start
                    guard number <= 999_999_999 else { throw ConversionStop.refused }
                    let delimiter = alternateList ? (options.orderedDelimiter == .period ? ")" : ".") : options.orderedDelimiter.rawValue
                    marker = String(number) + delimiter
                }
                let spacing = max(1, options.indentation - marker.utf8.count)
                let prefix = marker + String(repeating: " ", count: spacing)
                let indent = String(repeating: " ", count: prefix.utf8.count)
                try enter(item, depth + 1)
                var content = try children(item, depth: depth + 1, tight: attributes.isTight)
                if case .taskListItem(let checked) = document.nodes[item].data {
                    content = (checked ? "[x] " : "[ ] ") + content
                }
                let lines = content.split(separator: "\n", omittingEmptySubsequences: false)
                var emitted = prefix + (lines.first.map(String.init) ?? "")
                for line in lines.dropFirst() { emitted += "\n" + (line.isEmpty ? "" : indent + line) }
                items.append(emitted)
            }
            return items.joined(separator: attributes.isTight ? "\n" : "\n\n")
        case .table(let attributes):
            var lines: [String] = []
            for (offset, row) in document.children(of: index).enumerated() {
                try enter(row, depth + 1)
                var cells: [String] = []
                for cell in document.children(of: row) {
                    try enter(cell, depth + 2)
                    let value = try children(cell, depth: depth + 2, inline: true)
                    cells.append(value.replacingPipeForTable)
                }
                lines.append("| " + cells.joined(separator: " | ") + " |")
                if offset == 0 {
                    lines.append("| " + attributes.alignments.map {
                        switch $0 { case .none: "---"; case .left: ":---"; case .center: ":---:"; case .right: "---:" }
                    }.joined(separator: " | ") + " |")
                }
            }
            return lines.joined(separator: "\n")
        case .custom:
            if let value = try extensionBlock(index, depth: depth) { return value }
            return try unsupported(index, depth: depth, inline: false)
        default: throw ConversionStop.refused
        }
    }
    mutating func inline(_ index: Int, depth: Int, emphasisDepth: Int = 0, parentKind: NodeKind? = nil) throws -> String {
        try enter(index, depth)
        switch document.nodes[index].data {
        case .text(let text):
            try control.tick(text.utf8.count)
            return escape(text)
        case .softBreak: return "\n"
        case .hardBreak: return "\\\n"
        case .code(let text):
            let fence = String(repeating: "`", count: max(1, longestRun(text, marker: "`") + 1))
            let pad = text.hasPrefix("`") || text.hasSuffix("`") ||
                (text.hasPrefix(" ") && text.hasSuffix(" ") && text.contains(where: { $0 != " " }))
            return fence + (pad ? " " : "") + text + (pad ? " " : "") + fence
        case .emphasis, .strong, .strikethrough:
            let strong = document.nodes[index].kind == .strong
            let strike = document.nodes[index].kind == .strikethrough
            let alternate = !strong && parentKind == .emphasis && emphasisDepth % 2 == 1
            let marker = strike ? "~~" : String(repeating: alternate ? "_" : "*", count: strong ? 2 : 1)
            return marker + (try children(index, depth: depth, inline: true, emphasisDepth: emphasisDepth + 1)) + marker
        case .link(let destination, let title), .image(let destination, let title):
            let image = document.nodes[index].kind == .image
            let label = try children(index, depth: depth, inline: true)
            let titlePart = title.map { " \"" + escapeAttribute($0, title: true) + "\"" } ?? ""
            return (image ? "!" : "") + "[" + label + "](<" + escapeAttribute(destination, title: false) + ">" + titlePart + ")"
        case .htmlInline(let raw): return raw
        case .custom:
            if let value = try extensionInline(index) { return value }
            return try unsupported(index, depth: depth, inline: true)
        default: throw ConversionStop.refused
        }
    }
}

internal func escapeMarkdownText(_ text: String, math: Bool = false, footnotes: Bool = false) -> String {
    var output = ""
    let scalars = Array(text.unicodeScalars)
    var lineStart = true
    var leadingDigits = 0
    for (offset, scalar) in scalars.enumerated() {
        let n = scalar.value
        let next = offset + 1 < scalars.count ? scalars[offset + 1].value : nil
        let startsOrderedMarker = (n == 46 || n == 41) && (1...9).contains(leadingDigits) && (next == 32 || next == 9)
        let wwwDot = n == 46 && offset >= 3 && String(String.UnicodeScalarView(scalars[(offset - 3)..<offset])).lowercased() == "www"
        let protocolColon = n == 58 && next == 47
        if math && n == 36 {
            output += "&#36;"
        } else if footnotes && n == 94 {
            output += "\\^"
        } else if n == 9 || n == 10 || n == 13 || n == 0 {
            output += "&#\(n);"
        } else if "\\`*_[]<>~&|#@!".unicodeScalars.contains(scalar) || startsOrderedMarker || wwwDot || protocolColon ||
            (lineStart && (n == 45 || n == 43 || n == 61)) {
            output += "\\" + String(scalar)
        } else { output.unicodeScalars.append(scalar) }
        if lineStart && (48...57).contains(n) { leadingDigits += 1 }
        else if n != 32 { leadingDigits = 0 }
        if n != 32 { lineStart = false }
    }
    if output.hasPrefix(" ") { output.removeFirst(); output = "&#32;" + output }
    if output.hasSuffix(" ") { output.removeLast(); output += "&#32;" }
    return output
}

internal func escapeAttribute(_ text: String, title: Bool) -> String {
    var output = ""
    for scalar in text.unicodeScalars {
        if scalar == "&" || scalar == "<" || scalar == ">" || scalar == "\\" ||
            (title && scalar == "\"") || scalar.value < 32 || scalar.value == 127 {
            output += "&#\(scalar.value);"
        } else { output.unicodeScalars.append(scalar) }
    }
    return output
}
internal func escapeInfo(_ text: String) -> String {
    text.unicodeScalars.map { $0 == "&" ? "&amp;" : $0 == "\n" || $0 == "\r" ? "&#\($0.value);" : String($0) }.joined()
}
internal func stripFinalNewlines(_ text: String) -> String {
    var result = text
    while result.hasSuffix("\n") { result.removeLast() }
    return result
}
internal func rawHTMLHasOpenEnd(_ block: HTMLBlock) -> Bool {
    guard block.kind == .rawText else { return false }
    let bytes = Array(block.literal.utf8).map { (65...90).contains($0) ? $0 + 32 : $0 }
    var cursor = 0
    while cursor < bytes.count && isSpace(bytes[cursor]) { cursor += 1 }
    guard cursor < bytes.count && bytes[cursor] == 60 else { return true }
    cursor += 1
    let start = cursor
    while cursor < bytes.count && (97...122).contains(bytes[cursor]) { cursor += 1 }
    let name = Array(bytes[start..<cursor])
    let close = [UInt8(60), 47] + name
    guard !name.isEmpty, bytes.count >= close.count else { return true }
    for offset in 0...(bytes.count - close.count) where bytes[offset..<(offset + close.count)].elementsEqual(close) {
        let next = offset + close.count
        if next == bytes.count || isSpace(bytes[next]) || bytes[next] == 62 { return false }
    }
    return true
}
internal func longestRun(_ text: String, marker: String) -> Int {
    var maximum = 0, current = 0
    for character in text {
        if String(character) == marker { current += 1; maximum = max(maximum, current) } else { current = 0 }
    }
    return maximum
}
private extension String {
    var replacingPipeForTable: String {
        var result = ""
        for char in self { if char == "|" { result += "\\" }; result.append(char) }
        return result
    }
}

/// Semantic oracle ignores syntax spelling/source coordinates, retaining
/// decoded payloads and container structure. It is not an HTML comparison.
internal enum SemanticModel {
    enum Replacement { case children, text(String), paragraph(String) }
    indirect enum Value: Equatable {
        case node(NodeData, [Value])
    }
    static func nodes(_ document: Document, replacements: [Int: Replacement] = [:],
                      options: MarkdownWriterOptions = .init(), control: inout ConversionControl) throws -> [Value] {
        func visit(_ index: Int, depth: Int, control: inout ConversionControl) throws -> [Value] {
            try control.tick()
            guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
            if let replacement = replacements[index] {
                switch replacement {
                case .text(let text): return text.isEmpty ? [] : [.node(.text(text), [])]
                case .paragraph(let text): return text.isEmpty ? [] : [.node(.paragraph, [.node(.text(text), [])])]
                case .children: break
                }
            }
            var children: [Value] = []
            var pendingText = ""
            for child in document.children(of: index) {
                for value in try visit(child, depth: depth + 1, control: &control) {
                    if case .node(.text(let text), _) = value { pendingText += text }
                    else {
                        if !pendingText.isEmpty { children.append(.node(.text(pendingText), [])); pendingText = "" }
                        children.append(value)
                    }
                }
            }
            if !pendingText.isEmpty { children.append(.node(.text(pendingText), [])) }
            if replacements[index] != nil { return children }
            var data = try markdownSemanticData(document, at: index, options: options, control: &control)
            switch data {
            case .referenceDefinition: return []
            case .list(let attrs):
                let style: ListStyle
                switch attrs.style { case .bullet: style = .bullet(marker: 45); case .ordered(let start, _): style = .ordered(start: start, delimiter: 46) }
                data = .list(ListAttributes(style: style, isTight: attrs.isTight))
            case .htmlBlock(let block):
                data = .htmlBlock(HTMLBlock(kind: block.kind, literal: rawHTMLHasOpenEnd(block) ? block.literal : stripFinalNewlines(block.literal)))
            case .codeBlock(let info, let literal): data = .codeBlock(info: info.flatMap { $0.isEmpty ? nil : $0 }, literal: literal)
            default: break
            }
            return [.node(data, children)]
        }
        return try visit(0, depth: 0, control: &control)
    }
}
