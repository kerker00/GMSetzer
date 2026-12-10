import SetzerSyntax

/// The YAML subset for configuration files, producing the same ranged tree as
/// `ConfigurationJSON`.
///
/// Supported: one document, optionally framed by `---` and `...`; block
/// mappings and sequences indented with spaces; flow sequences and mappings;
/// plain, single- and double-quoted scalars on one line; `|` and `>` block
/// scalars with `-`/`+` chomping; `#` comments. Plain scalars follow the YAML
/// 1.2 core schema (`null`/`~`, `true`/`false`, integers, finite floats).
/// Anchors, aliases, tags, merge keys, complex keys, directives, several
/// documents and plain scalars spanning lines are reported as unsupported.
/// Later duplicate keys are dropped and recorded.
struct ConfigurationYAML {
    typealias Node = ConfigurationJSON.Node
    typealias Member = ConfigurationJSON.Member
    typealias Failure = ConfigurationJSON.Failure

    private struct Line {
        let start: Int
        let end: Int        // before the line ending
        let indent: Int     // leading spaces
        var content: Int { start + indent }
    }

    let bytes: [UInt8]
    let maximumDepth: Int
    /// Metadata readers retain every member so duplicates can be reported with
    /// their exact object path. Configuration keeps its existing first-wins tree.
    let preserveMembers: Bool
    private var lines: [Line] = []
    private var row = 0
    private var depth = 0
    private(set) var duplicates: [(key: String, range: SourceRange)] = []

    init(bytes: [UInt8], maximumDepth: Int, preserveMembers: Bool = false) {
        self.bytes = bytes
        self.maximumDepth = maximumDepth
        self.preserveMembers = preserveMembers
    }

    mutating func parse() throws(Failure) -> Node {
        var start = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0
        var offset = start
        // Split lines; reject tab indentation and drop blank or comment-only lines.
        var documentStarted = false, documentEnded = false
        while start <= bytes.count {
            while offset < bytes.count, bytes[offset] != 0x0A, bytes[offset] != 0x0D { offset += 1 }
            let end = offset
            if offset < bytes.count {
                offset += bytes[offset] == 0x0D && offset + 1 < bytes.count && bytes[offset + 1] == 0x0A ? 2 : 1
            } else { offset += 1 }
            var indent = 0
            while start + indent < end, bytes[start + indent] == 0x20 { indent += 1 }
            let first = start + indent
            if first < end, bytes[first] == 0x09 {
                var probe = first
                while probe < end, bytes[probe] == 0x20 || bytes[probe] == 0x09 { probe += 1 }
                if probe < end, bytes[probe] != UInt8(ascii: "#") { throw syntax("tab in indentation", at: first) }
            }
            let line = Line(start: start, end: end, indent: indent)
            start = offset
            guard !isBlank(line) else { continue }
            if documentEnded { throw unsupported("content after the document end marker", at: line.content) }
            if indent == 0 && bytes[line.start] == UInt8(ascii: "%") { throw unsupported("YAML directives", at: line.start) }
            if indent == 0 && marker(line, "---") {
                guard lines.isEmpty && !documentStarted else { throw unsupported("several YAML documents", at: line.start) }
                documentStarted = true
                guard isBlank(from: line.start + 3, to: line.end) else { throw unsupported("content after “---”", at: line.start + 3) }
                continue
            }
            if indent == 0 && marker(line, "...") { documentEnded = true; continue }
            lines.append(line)
        }
        guard let first = lines.first else {
            return Node(value: .null, range: SourceRange(bytes.count, bytes.count))
        }
        let node = try block(indent: first.indent, column: first.content)
        if row < lines.count { throw syntax("unexpected indentation", at: lines[row].content) }
        return node
    }

    // MARK: Lines

    private func marker(_ line: Line, _ text: String) -> Bool {
        let expected = Array(text.utf8)
        guard bytes[line.start..<line.end].starts(with: expected) else { return false }
        let after = line.start + expected.count
        return after == line.end || bytes[after] == 0x20 || bytes[after] == 0x09
    }

    private func isBlank(_ line: Line) -> Bool { isBlank(from: line.start, to: line.end) }

    /// Only spaces, tabs and an optional comment.
    private func isBlank(from start: Int, to end: Int) -> Bool {
        var offset = start
        while offset < end, bytes[offset] == 0x20 || bytes[offset] == 0x09 { offset += 1 }
        return offset == end || bytes[offset] == UInt8(ascii: "#")
    }

    private func syntax(_ subject: String, at offset: Int) -> Failure {
        Failure(code: .invalidSyntax, offset: offset, subject: subject)
    }

    private func unsupported(_ subject: String, at offset: Int) -> Failure {
        Failure(code: .unsupportedConstruct, offset: offset, subject: subject)
    }

    private mutating func enter(_ offset: Int) throws(Failure) {
        depth += 1
        guard depth <= maximumDepth else {
            throw Failure(code: .limitExceeded, offset: offset, subject: "nesting deeper than \(maximumDepth)")
        }
    }

    // MARK: Block structure

    /// A block node whose first token starts at `column` on the current line;
    /// following lines of the same node have `indent` leading spaces.
    private mutating func block(indent: Int, column: Int) throws(Failure) -> Node {
        let line = lines[row]
        if isSequenceItem(at: column, line: line) { return try sequence(indent: indent, column: column) }
        if try keyEnd(at: column, line: line) != nil { return try mapping(indent: indent, column: column) }
        return try inlineValue(at: column, line: line, parentIndent: indent - 1)
    }

    private func isSequenceItem(at column: Int, line: Line) -> Bool {
        bytes[column] == UInt8(ascii: "-") && (column + 1 == line.end || bytes[column + 1] == 0x20 || bytes[column + 1] == 0x09)
    }

    private mutating func sequence(indent: Int, column: Int) throws(Failure) -> Node {
        try enter(column)
        defer { depth -= 1 }
        var elements: [Node] = []
        var position = column
        let start = column
        var end = column
        while true {
            let line = lines[row]
            var item = position + 1
            while item < line.end, bytes[item] == 0x20 || bytes[item] == 0x09 { item += 1 }
            if isBlank(from: item, to: line.end) {
                // The item's value starts on a later, deeper line, or is null.
                row += 1
                if row < lines.count, lines[row].indent > indent {
                    elements.append(try block(indent: lines[row].indent, column: lines[row].content))
                } else {
                    elements.append(Node(value: .null, range: SourceRange(position, position + 1)))
                }
            } else {
                let tab = bytes[(position + 1)..<item].firstIndex(of: 0x09)
                // Tabs may separate scalar/flow values, but cannot supply
                // indentation for a compact block collection.
                if isSequenceItem(at: item, line: line) {
                    if let tab { throw syntax("tab in indentation", at: tab) }
                    elements.append(try sequence(indent: item - line.start, column: item))
                } else if try keyEnd(at: item, line: line) != nil {
                    if let tab { throw syntax("tab in indentation", at: tab) }
                    elements.append(try mapping(indent: item - line.start, column: item))
                } else {
                    elements.append(try inlineValue(at: item, line: line, parentIndent: indent))
                }
            }
            end = elements.last!.range.upperBound
            guard row < lines.count, lines[row].indent == indent, isSequenceItem(at: lines[row].content, line: lines[row]) else { break }
            position = lines[row].content
        }
        if row < lines.count, lines[row].indent > indent { throw syntax("unexpected indentation", at: lines[row].content) }
        return Node(value: .array(elements), range: SourceRange(start, end))
    }

    private mutating func mapping(indent: Int, column: Int) throws(Failure) -> Node {
        try enter(column)
        defer { depth -= 1 }
        var members: [Member] = []
        var seen: Set<String> = []
        var position = column
        let start = column
        var end = column
        while true {
            let line = lines[row]
            guard let (key, keyRange, colon) = try keyEnd(at: position, line: line) else {
                throw syntax("expected “key: value”", at: position)
            }
            var value = colon + 1
            while value < line.end, bytes[value] == 0x20 || bytes[value] == 0x09 { value += 1 }
            let node: Node
            if isBlank(from: value, to: line.end) {
                row += 1
                if row < lines.count, lines[row].indent > indent
                    || (lines[row].indent == indent && isSequenceItem(at: lines[row].content, line: lines[row])) {
                    node = try block(indent: lines[row].indent, column: lines[row].content)
                } else {
                    node = Node(value: .null, range: SourceRange(colon, colon + 1))
                }
            } else {
                node = try inlineValue(at: value, line: line, parentIndent: indent)
            }
            let first = seen.insert(key).inserted
            if first || preserveMembers {
                members.append(Member(key: key, keyRange: keyRange, node: node))
            }
            if !first {
                duplicates.append((key, keyRange))
            }
            end = node.range.upperBound
            guard row < lines.count, lines[row].indent == indent, !isSequenceItem(at: lines[row].content, line: lines[row]) else { break }
            position = lines[row].content
        }
        if row < lines.count, lines[row].indent > indent { throw syntax("unexpected indentation", at: lines[row].content) }
        return Node(value: .object(members), range: SourceRange(start, end))
    }

    /// A block mapping key at `column`: its text, range and the colon offset.
    private func keyEnd(at column: Int, line: Line) throws(Failure) -> (String, SourceRange, Int)? {
        let first = bytes[column]
        if preserveMembers, Array("@`,]}%".utf8).contains(first) { throw syntax("reserved metadata key syntax", at: column) }
        if first == UInt8(ascii: "?") && (column + 1 == line.end || bytes[column + 1] == 0x20) {
            throw unsupported("complex mapping keys", at: column)
        }
        if first == UInt8(ascii: "\"") || first == UInt8(ascii: "'") {
            var probe = column
            guard let (text, after) = try? quoted(at: &probe, line: line) else { return nil }
            var colon = after
            while colon < line.end, bytes[colon] == 0x20 { colon += 1 }
            guard colon < line.end, bytes[colon] == UInt8(ascii: ":"),
                  colon + 1 == line.end || bytes[colon + 1] == 0x20 || bytes[colon + 1] == 0x09 else { return nil }
            return (text, SourceRange(column, after), colon)
        }
        if [UInt8(ascii: "["), UInt8(ascii: "{"), UInt8(ascii: "#"), UInt8(ascii: "|"), UInt8(ascii: ">")].contains(first) { return nil }
        var offset = column
        while offset < line.end {
            let byte = bytes[offset]
            if byte == UInt8(ascii: "#") && offset > column && (bytes[offset - 1] == 0x20 || bytes[offset - 1] == 0x09) { return nil }
            if byte == UInt8(ascii: ":") && (offset + 1 == line.end || bytes[offset + 1] == 0x20 || bytes[offset + 1] == 0x09) {
                var keyEnd = offset
                while keyEnd > column, bytes[keyEnd - 1] == 0x20 || bytes[keyEnd - 1] == 0x09 { keyEnd -= 1 }
                guard keyEnd > column else { return nil }
                let text = try decoded(column, keyEnd)
                if text == "<<" { throw unsupported("merge keys", at: column) }
                if first == UInt8(ascii: "&") || first == UInt8(ascii: "*") || first == UInt8(ascii: "!") {
                    throw unsupported("anchors, aliases and tags", at: column)
                }
                return (text, SourceRange(column, keyEnd), offset)
            }
            offset += 1
        }
        return nil
    }

    // MARK: Values on one line

    /// A value that starts on the current line; advances past it.
    private mutating func inlineValue(at column: Int, line: Line, parentIndent: Int) throws(Failure) -> Node {
        let first = bytes[column]
        switch first {
        case UInt8(ascii: "&"), UInt8(ascii: "*"), UInt8(ascii: "!"):
            throw unsupported("anchors, aliases and tags", at: column)
        case UInt8(ascii: "|"), UInt8(ascii: ">"):
            return try blockScalar(at: column, line: line, parentIndent: parentIndent)
        case UInt8(ascii: "["), UInt8(ascii: "{"):
            var offset = column
            let node = try flow(at: &offset)
            // The flow collection may span lines; the rest of its last line must be blank.
            while row < lines.count, lines[row].end < offset { row += 1 }
            guard row < lines.count, isBlank(from: offset, to: lines[row].end) else {
                throw syntax("unexpected content after a flow collection", at: offset)
            }
            row += 1
            return node
        case UInt8(ascii: "\""), UInt8(ascii: "'"):
            var offset = column
            let (text, after) = try quoted(at: &offset, line: line)
            guard isBlank(from: after, to: line.end) else { throw syntax("unexpected content after a quoted scalar", at: after) }
            row += 1
            try rejectContinuation(parentIndent: parentIndent)
            return Node(value: .string(text), range: SourceRange(column, after))
        default:
            var end = column
            while end < line.end {
                if bytes[end] == UInt8(ascii: "#") && (bytes[end - 1] == 0x20 || bytes[end - 1] == 0x09) { break }
                end += 1
            }
            while end > column, bytes[end - 1] == 0x20 || bytes[end - 1] == 0x09 { end -= 1 }
            row += 1
            try rejectContinuation(parentIndent: parentIndent)
            return try plain(column, end)
        }
    }

    /// A deeper line after a one-line scalar would continue it.
    private func rejectContinuation(parentIndent: Int) throws(Failure) {
        if row < lines.count, lines[row].indent > parentIndent {
            throw unsupported("scalars spanning lines", at: lines[row].content)
        }
    }

    private func decoded(_ start: Int, _ end: Int) throws(Failure) -> String {
        let slice = bytes[start..<end]
        let text = String(decoding: slice, as: UTF8.self)
        guard text.utf8.elementsEqual(slice) else { throw syntax("invalid UTF-8", at: start) }
        return text
    }

    /// A plain scalar, typed by the YAML 1.2 core schema.
    private func plain(_ start: Int, _ end: Int, inFlow: Bool = false) throws(Failure) -> Node {
        let range = SourceRange(start, end)
        let text = try decoded(start, end)
        switch text {
        case "", "~", "null", "Null", "NULL": return Node(value: .null, range: range)
        case "true", "True", "TRUE": return Node(value: .boolean(true), range: range)
        case "false", "False", "FALSE": return Node(value: .boolean(false), range: range)
        case ".inf", ".Inf", ".INF", "+.inf", "+.Inf", "+.INF", "-.inf", "-.Inf", "-.INF", ".nan", ".NaN", ".NAN":
            throw Failure(code: .invalidValue, offset: start, subject: "number \(text) (not finite)")
        default: break
        }
        let scalars = Array(text.utf8)
        if preserveMembers, let first = scalars.first {
            if Array("@`,]}%".utf8).contains(first)
                || ([UInt8(45), 63, 58].contains(first) && (scalars.count == 1 || scalars[1] == 32 || scalars[1] == 9))
                || (inFlow && scalars.contains(where: { [UInt8(91), 93, 123, 125].contains($0) }))
                || scalars.indices.contains(where: { scalars[$0] == 58 && ($0 + 1 == scalars.count || scalars[$0 + 1] == 32 || scalars[$0 + 1] == 9) }) {
                throw syntax("reserved metadata plain-scalar syntax", at: start)
            }
        }
        func digits(_ values: ArraySlice<UInt8>, _ allowed: (UInt8) -> Bool) -> Bool { !values.isEmpty && values.allSatisfy(allowed) }
        let decimal: (UInt8) -> Bool = { (48...57).contains($0) }
        if scalars.starts(with: Array("0o".utf8)), digits(scalars.dropFirst(2), { (48...55).contains($0) }) {
            guard let value = Int(String(decoding: scalars.dropFirst(2), as: UTF8.self), radix: 8) else {
                if preserveMembers { throw syntax("out-of-range metadata integer", at: start) }
                return Node(value: .string(text), range: range)
            }
            return Node(value: .integer(value), range: range)
        }
        if scalars.starts(with: Array("0x".utf8)),
           digits(scalars.dropFirst(2), { decimal($0) || (97...102).contains($0) || (65...70).contains($0) }) {
            guard let value = Int(String(decoding: scalars.dropFirst(2), as: UTF8.self), radix: 16) else {
                if preserveMembers { throw syntax("out-of-range metadata integer", at: start) }
                return Node(value: .string(text), range: range)
            }
            return Node(value: .integer(value), range: range)
        }
        let unsigned = scalars.first == 43 || scalars.first == 45 ? scalars.dropFirst() : scalars[...]
        if digits(unsigned, decimal) {
            if let value = Int(scalars.first == 43 ? String(decoding: unsigned, as: UTF8.self) : text) {
                return Node(value: .integer(value), range: range)
            }
            throw Failure(code: .invalidValue, offset: start, subject: "integer \(text) (out of range)")
        }
        if Self.isFloat(unsigned), let value = Double(text), value.isFinite {
            if let exact = Int(exactly: value) { return Node(value: .integer(exact), range: range) }
            return Node(value: .number(value), range: range)
        }
        if preserveMembers, Self.isFloat(unsigned) { throw syntax("out-of-range metadata number", at: start) }
        return Node(value: .string(text), range: range)
    }

    /// `[0-9]*(.[0-9]*)?([eE][-+]?[0-9]+)?` with at least one digit before the exponent.
    private static func isFloat(_ text: ArraySlice<UInt8>) -> Bool {
        var index = text.startIndex, mantissa = 0
        while index < text.endIndex, (48...57).contains(text[index]) { index += 1; mantissa += 1 }
        if index < text.endIndex, text[index] == 46 {
            index += 1
            while index < text.endIndex, (48...57).contains(text[index]) { index += 1; mantissa += 1 }
        }
        guard mantissa > 0 else { return false }
        if index < text.endIndex, text[index] == 101 || text[index] == 69 {
            index += 1
            if index < text.endIndex, text[index] == 43 || text[index] == 45 { index += 1 }
            let exponent = index
            while index < text.endIndex, (48...57).contains(text[index]) { index += 1 }
            guard index > exponent else { return false }
        }
        return index == text.endIndex
    }

    /// A quoted scalar that ends on its line; returns the text and the offset after it.
    private func quoted(at offset: inout Int, line: Line) throws(Failure) -> (String, Int) {
        let start = offset
        let quote = bytes[offset]
        offset += 1
        var text: [UInt8] = []
        while true {
            guard offset < line.end else { throw unsupported("quoted scalars spanning lines", at: start) }
            let byte = bytes[offset]
            if byte == quote {
                if quote == UInt8(ascii: "'"), offset + 1 < line.end, bytes[offset + 1] == quote {
                    text.append(quote); offset += 2; continue
                }
                offset += 1
                let decoded = String(decoding: text, as: UTF8.self)
                guard decoded.utf8.elementsEqual(text) else { throw syntax("invalid UTF-8 in a string", at: start) }
                return (decoded, offset)
            }
            if quote == UInt8(ascii: "\""), byte == UInt8(ascii: "\\") {
                guard offset + 1 < line.end else { throw unsupported("quoted scalars spanning lines", at: start) }
                let escape = bytes[offset + 1]
                offset += 2
                switch escape {
                case UInt8(ascii: "\""), UInt8(ascii: "\\"), UInt8(ascii: "/"): text.append(escape)
                case UInt8(ascii: "0"): text.append(0)
                case UInt8(ascii: "a"): text.append(0x07)
                case UInt8(ascii: "b"): text.append(0x08)
                case UInt8(ascii: "t"), 0x09: text.append(0x09)
                case UInt8(ascii: "n"): text.append(0x0A)
                case UInt8(ascii: "v"): text.append(0x0B)
                case UInt8(ascii: "f"): text.append(0x0C)
                case UInt8(ascii: "r"): text.append(0x0D)
                case UInt8(ascii: "e"): text.append(0x1B)
                case 0x20: text.append(0x20)
                case UInt8(ascii: "x"), UInt8(ascii: "u"), UInt8(ascii: "U"):
                    let count = escape == UInt8(ascii: "x") ? 2 : escape == UInt8(ascii: "u") ? 4 : 8
                    guard offset + count <= line.end,
                          let value = UInt32(String(decoding: bytes[offset..<(offset + count)], as: UTF8.self), radix: 16),
                          let scalar = Unicode.Scalar(value) else { throw syntax("invalid escape", at: offset - 2) }
                    text += Array(String(Character(scalar)).utf8)
                    offset += count
                default: throw syntax("invalid escape", at: offset - 2)
                }
                continue
            }
            text.append(byte)
            offset += 1
        }
    }

    /// `|` or `>` with optional `-`/`+`; content is the following deeper lines.
    private mutating func blockScalar(at column: Int, line: Line, parentIndent: Int) throws(Failure) -> Node {
        let folded = bytes[column] == UInt8(ascii: ">")
        var offset = column + 1
        var chomping: UInt8?
        if offset < line.end, bytes[offset] == UInt8(ascii: "-") || bytes[offset] == UInt8(ascii: "+") {
            chomping = bytes[offset]; offset += 1
        }
        if offset < line.end, (49...57).contains(bytes[offset]) { throw unsupported("block scalar indentation indicators", at: offset) }
        guard isBlank(from: offset, to: line.end) else { throw syntax("unexpected content after a block scalar indicator", at: offset) }
        // Content lines, including blank ones, come from the raw bytes after this line.
        var cursor = line.end
        if cursor < bytes.count { cursor += bytes[cursor] == 0x0D && cursor + 1 < bytes.count && bytes[cursor + 1] == 0x0A ? 2 : 1 }
        var raw: [(start: Int, end: Int)] = []
        var contentIndent: Int?
        var end = line.end
        var probe = cursor
        while probe < bytes.count {
            var lineEnd = probe
            while lineEnd < bytes.count, bytes[lineEnd] != 0x0A, bytes[lineEnd] != 0x0D { lineEnd += 1 }
            var spaces = 0
            while probe + spaces < lineEnd, bytes[probe + spaces] == 0x20 { spaces += 1 }
            let blank = probe + spaces == lineEnd
            if !blank {
                if contentIndent == nil {
                    guard spaces > max(parentIndent, -1) else { break }
                    contentIndent = spaces
                }
                if spaces < contentIndent! { break }
            }
            raw.append((probe, lineEnd))
            if !blank { end = lineEnd }
            probe = lineEnd
            if probe < bytes.count { probe += bytes[probe] == 0x0D && probe + 1 < bytes.count && bytes[probe + 1] == 0x0A ? 2 : 1 }
        }
        let indent = contentIndent ?? 0
        if folded, raw.contains(where: { $0.start + indent < $0.end && bytes[$0.start + indent] == 32 }) {
            throw unsupported(preserveMembers
                ? "more-indented folded metadata content"
                : "more-indented folded configuration content", at: column)
        }
        var parts: [String] = []
        for item in raw {
            let from = min(item.start + indent, item.end)
            parts.append(try decoded(from, item.end))
        }
        // Trailing blank lines belong to chomping, not to the text.
        var trailing = 0
        while let last = parts.last, last.allSatisfy({ $0 == " " }) { parts.removeLast(); trailing += 1 }
        var text = ""
        if folded {
            var previousBlank = true
            for part in parts {
                if part.isEmpty { text += "\n"; previousBlank = true; continue }
                if !previousBlank && !text.hasSuffix("\n") { text += " " }
                text += part
                previousBlank = false
            }
        } else {
            text = parts.joined(separator: "\n")
        }
        if !parts.isEmpty {
            switch chomping {
            case UInt8(ascii: "-"): break
            case UInt8(ascii: "+"): text += String(repeating: "\n", count: trailing + 1)
            default: text += "\n"
            }
        }
        while row < lines.count, lines[row].start < max(end, line.end) + 1 { row += 1 }
        return Node(value: .string(text), range: SourceRange(column, max(end, column + 1)))
    }

    // MARK: Flow collections

    private func skipFlowTrivia(_ offset: inout Int) {
        while offset < bytes.count {
            let byte = bytes[offset]
            if byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D { offset += 1; continue }
            if byte == UInt8(ascii: "#") && (offset == 0 || [UInt8(0x20), 0x09, 0x0A, 0x0D].contains(bytes[offset - 1])) {
                while offset < bytes.count, bytes[offset] != 0x0A, bytes[offset] != 0x0D { offset += 1 }
                continue
            }
            return
        }
    }

    private mutating func flow(at offset: inout Int) throws(Failure) -> Node {
        let start = offset
        let object = bytes[offset] == UInt8(ascii: "{")
        let close = object ? UInt8(ascii: "}") : UInt8(ascii: "]")
        try enter(start)
        defer { depth -= 1 }
        offset += 1
        var members: [Member] = [], elements: [Node] = [], seen: Set<String> = []
        while true {
            skipFlowTrivia(&offset)
            guard offset < bytes.count else { throw syntax("unterminated flow collection", at: start) }
            if bytes[offset] == close { offset += 1; break }
            let item = try flowScalarOrCollection(at: &offset, inMapping: object)
            if object {
                skipFlowTrivia(&offset)
                guard offset < bytes.count, bytes[offset] == UInt8(ascii: ":") else { throw syntax("expected “:”", at: offset) }
                offset += 1
                skipFlowTrivia(&offset)
                guard case .string(let key) = item.value else { throw unsupported("non-string flow mapping keys", at: item.range.lowerBound) }
                if preserveMembers, key == "<<" { throw unsupported("merge keys", at: item.range.lowerBound) }
                let value = try flowScalarOrCollection(at: &offset, inMapping: true)
                let first = seen.insert(key).inserted
                if first || preserveMembers {
                    members.append(Member(key: key, keyRange: item.range, node: value))
                }
                if !first {
                    duplicates.append((key, item.range))
                }
            } else {
                elements.append(item)
            }
            skipFlowTrivia(&offset)
            guard offset < bytes.count else { throw syntax("unterminated flow collection", at: start) }
            if bytes[offset] == UInt8(ascii: ",") { offset += 1; continue }
            guard bytes[offset] == close else { throw syntax(object ? "expected “,” or “}”" : "expected “,” or “]”", at: offset) }
            offset += 1
            break
        }
        return Node(value: object ? .object(members) : .array(elements), range: SourceRange(start, offset))
    }

    private mutating func flowScalarOrCollection(at offset: inout Int, inMapping: Bool) throws(Failure) -> Node {
        guard offset < bytes.count else { throw syntax("a value is missing", at: offset) }
        let first = bytes[offset]
        switch first {
        case UInt8(ascii: "["), UInt8(ascii: "{"): return try flow(at: &offset)
        case UInt8(ascii: "&"), UInt8(ascii: "*"), UInt8(ascii: "!"): throw unsupported("anchors, aliases and tags", at: offset)
        case UInt8(ascii: "\""), UInt8(ascii: "'"):
            var lineEnd = offset
            while lineEnd < bytes.count, bytes[lineEnd] != 0x0A, bytes[lineEnd] != 0x0D { lineEnd += 1 }
            let start = offset
            let (text, after) = try quoted(at: &offset, line: Line(start: start, end: lineEnd, indent: 0))
            return Node(value: .string(text), range: SourceRange(start, after))
        default:
            let start = offset
            while offset < bytes.count {
                let byte = bytes[offset]
                if [UInt8(ascii: ","), UInt8(ascii: "]"), UInt8(ascii: "}"), 0x0A, 0x0D].contains(byte) { break }
                if byte == UInt8(ascii: ":") && (offset + 1 == bytes.count || [UInt8(0x20), 0x09, 0x0A, 0x0D, UInt8(ascii: ","),
                    UInt8(ascii: "]"), UInt8(ascii: "}")].contains(bytes[offset + 1])) { break }
                if byte == UInt8(ascii: "#") && offset > start && (bytes[offset - 1] == 0x20 || bytes[offset - 1] == 0x09) { break }
                offset += 1
            }
            var end = offset
            while end > start, bytes[end - 1] == 0x20 || bytes[end - 1] == 0x09 { end -= 1 }
            guard end > start else { throw syntax("a value is missing", at: start) }
            return try plain(start, end, inFlow: true)
        }
    }
}
