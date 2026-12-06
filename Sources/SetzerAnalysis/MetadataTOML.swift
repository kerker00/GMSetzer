import SetzerSyntax

/// Native TOML data subset: tables/dotted keys, single-line basic/literal
/// strings, booleans, decimal finite numbers and recursive arrays. Array
/// tables, inline tables, temporal literals, radix/underscore numbers and
/// multiline strings are explicit unsupported syntax, never guessed strings.
struct MetadataTOML {
    typealias Node = ConfigurationJSON.Node
    typealias Member = ConfigurationJSON.Member
    typealias Failure = ConfigurationJSON.Failure
    private final class Table {
        var members: [Entry] = []
        var children: [[UInt8]: Table] = [:]
        var valueKeys: Set<[UInt8]> = []
        var range = SourceRange(0, 0)
        var declared = false
        var definedByDottedKey = false
    }
    private struct Entry {
        let key: String
        let range: SourceRange
        let value: Node?
        let table: Table?
    }
    let bytes: [UInt8]
    let maximumDepth: Int
    private var at = 0

    init(bytes: [UInt8], maximumDepth: Int) { self.bytes = bytes; self.maximumDepth = maximumDepth }
    private func failure(_ text: String, unsupported: Bool = false) -> Failure {
        .init(code: unsupported ? .unsupportedConstruct : .invalidSyntax, offset: at, subject: text)
    }
    private mutating func trivia(multiline: Bool) {
        while at < bytes.count {
            if bytes[at] == 32 || bytes[at] == 9 || (multiline && (bytes[at] == 10 || bytes[at] == 13)) { at += 1 }
            else if multiline, bytes[at] == 35 { while at < bytes.count, bytes[at] != 10, bytes[at] != 13 { at += 1 } }
            else { break }
        }
    }
    private mutating func endLine() throws(Failure) {
        trivia(multiline: false)
        if at < bytes.count, bytes[at] == 35 { while at < bytes.count, bytes[at] != 10, bytes[at] != 13 { at += 1 } }
        guard at == bytes.count || bytes[at] == 10 || bytes[at] == 13 else { throw failure("unexpected TOML line suffix") }
    }
    mutating func parse() throws(Failure) -> Node {
        let root = Table()
        root.range = SourceRange(0, bytes.count)
        var section: [(String, SourceRange)] = []
        while true {
            trivia(multiline: true)
            guard at < bytes.count else { break }
            if bytes[at] == 91 {
                at += 1
                guard at < bytes.count, bytes[at] != 91 else { throw failure("TOML array tables", unsupported: true) }
                section = try key(until: 93)
                guard at < bytes.count, bytes[at] == 93 else { throw failure("unclosed TOML table") }
                at += 1
                let table = try table(root, path: section)
                guard !table.declared, !table.definedByDottedKey else { throw failure("repeated TOML table declaration", unsupported: true) }
                table.declared = true
                try endLine()
            } else {
                let parts = try key(until: 61)
                guard at < bytes.count, bytes[at] == 61 else { throw failure("expected TOML equals sign") }
                at += 1; trivia(multiline: false)
                let value = try value(depth: 0)
                let path = section + parts
                guard let last = path.last else { throw failure("empty TOML key") }
                let parent = try table(root, path: Array(path.dropLast()), dottedFrom: section.count)
                guard parent.children[Array(last.0.utf8)] == nil else { throw failure("TOML value/table conflict") }
                parent.members.append(.init(key: last.0, range: last.1, value: value, table: nil))
                parent.valueKeys.insert(Array(last.0.utf8))
                parent.range = SourceRange(min(parent.range.lowerBound, last.1.lowerBound), max(parent.range.upperBound, value.range.upperBound))
                try endLine()
            }
        }
        func freeze(_ table: Table) -> Node {
            let members = table.members.map { entry in
                Member(key: entry.key, keyRange: entry.range, node: entry.value ?? freeze(entry.table!))
            }
            let end = members.map { $0.node.range.upperBound }.max() ?? table.range.upperBound
            return Node(value: .object(members), range: SourceRange(table.range.lowerBound, max(end, table.range.upperBound)))
        }
        return freeze(root)
    }
    private func table(_ root: Table, path: [(String, SourceRange)], dottedFrom: Int? = nil) throws(Failure) -> Table {
        guard path.count <= maximumDepth else { throw .init(code: .limitExceeded, offset: at, subject: "TOML key depth") }
        var current = root
        for (offset, part) in path.enumerated() {
            let (name, range) = part
            let key = Array(name.utf8)
            if let next = current.children[key] {
                if let dottedFrom, offset >= dottedFrom { next.definedByDottedKey = true }
                current = next; continue
            }
            guard !current.valueKeys.contains(key) else { throw failure("TOML value/table conflict") }
            let next = Table(); next.range = range
            if let dottedFrom, offset >= dottedFrom { next.definedByDottedKey = true }
            current.members.append(.init(key: name, range: range, value: nil, table: next))
            current.children[key] = next; current = next
        }
        return current
    }
    private mutating func key(until terminator: UInt8) throws(Failure) -> [(String, SourceRange)] {
        var result: [(String, SourceRange)] = []
        while true {
            trivia(multiline: false)
            let start = at, name: String
            if at < bytes.count, bytes[at] == 34 || bytes[at] == 39 { name = try quoted() }
            else {
                while at < bytes.count, (65...90).contains(bytes[at]) || (97...122).contains(bytes[at]) || (48...57).contains(bytes[at]) || bytes[at] == 95 || bytes[at] == 45 { at += 1 }
                guard at > start else { throw failure("invalid TOML key") }
                name = String(decoding: bytes[start..<at], as: UTF8.self)
            }
            result.append((name, SourceRange(start, at)))
            guard result.count <= maximumDepth + 1 else { throw .init(code: .limitExceeded, offset: at, subject: "TOML key depth") }
            trivia(multiline: false)
            if at < bytes.count, bytes[at] == 46 { at += 1; continue }
            guard at < bytes.count, bytes[at] == terminator else { throw failure("invalid TOML key delimiter") }
            return result
        }
    }
    private mutating func quoted() throws(Failure) -> String {
        let marker = bytes[at]; at += 1
        if at + 1 < bytes.count, bytes[at] == marker, bytes[at + 1] == marker { throw failure("TOML multiline strings", unsupported: true) }
        var result: [UInt8] = []
        while at < bytes.count {
            let b = bytes[at]; at += 1
            if b == marker { return String(decoding: result, as: UTF8.self) }
            guard b != 10, b != 13, b >= 32 || b == 9, b != 127 else { throw failure("control character in TOML string") }
            if marker == 34, b == 92 {
                guard at < bytes.count else { throw failure("unclosed TOML escape") }
                let escape = bytes[at]; at += 1
                switch escape {
                case 34, 92: result.append(escape)
                case 98: result.append(8)
                case 116: result.append(9)
                case 110: result.append(10)
                case 102: result.append(12)
                case 114: result.append(13)
                case 117, 85:
                    let count = escape == 117 ? 4 : 8
                    guard count <= bytes.count - at, let number = UInt32(String(decoding: bytes[at..<(at + count)], as: UTF8.self), radix: 16),
                          let scalar = Unicode.Scalar(number) else { throw failure("invalid TOML Unicode escape") }
                    result.append(contentsOf: String(scalar).utf8); at += count
                default: throw failure("invalid TOML escape")
                }
            } else { result.append(b) }
        }
        throw failure("unclosed TOML string")
    }
    private mutating func value(depth: Int) throws(Failure) -> Node {
        guard depth <= maximumDepth else { throw .init(code: .limitExceeded, offset: at, subject: "TOML value depth") }
        guard at < bytes.count else { throw failure("missing TOML value") }
        let start = at
        if bytes[at] == 34 || bytes[at] == 39 {
            let text = try quoted()
            return .init(value: .string(text), range: SourceRange(start, at))
        }
        if bytes[at] == 123 { throw failure("TOML inline tables", unsupported: true) }
        if bytes[at] == 91 {
            at += 1
            var elements: [Node] = []
            while true {
                trivia(multiline: true)
                guard at < bytes.count else { throw failure("unclosed TOML array") }
                if bytes[at] == 93 { at += 1; break }
                elements.append(try value(depth: depth + 1))
                trivia(multiline: true)
                guard at < bytes.count else { throw failure("unclosed TOML array") }
                if bytes[at] == 44 { at += 1; continue }
                guard bytes[at] == 93 else { throw failure("expected TOML array comma") }
                at += 1; break
            }
            return .init(value: .array(elements), range: SourceRange(start, at))
        }
        while at < bytes.count, ![UInt8(32), 9, 10, 13, 35, 44, 93].contains(bytes[at]) { at += 1 }
        let text = String(decoding: bytes[start..<at], as: UTF8.self), range = SourceRange(start, at)
        if text == "true" || text == "false" { return .init(value: .boolean(text == "true"), range: range) }
        let unsigned = text.first == "+" || text.first == "-" ? String(text.dropFirst()) : text
        if !unsigned.isEmpty, unsigned.utf8.allSatisfy({ (48...57).contains($0) }) {
            guard unsigned == "0" || !unsigned.hasPrefix("0"), let number = Int(text) else { throw failure("invalid or overflowing TOML integer") }
            return .init(value: .integer(number), range: range)
        }
        if text.wholeMatch(of: /[+-]?(?:0|[1-9][0-9]*)(?:\.[0-9]+(?:[eE][+-]?[0-9]+)?|[eE][+-]?[0-9]+)/) != nil {
            guard let number = Double(text), number.isFinite else { throw failure("non-finite TOML number") }
            return .init(value: .number(number), range: range)
        }
        throw failure("TOML scalar outside the native decimal/string subset", unsupported: true)
    }
}
