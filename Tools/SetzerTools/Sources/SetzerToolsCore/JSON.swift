/// A JSON value that keeps object key order and the exact spelling of numbers.
///
/// Repository evidence files are compared and rewritten byte for byte, so the
/// reader preserves member order and the writer reproduces the established
/// layout: two-space indentation, `": "` separators and ASCII-only output with
/// `\uXXXX` escapes.
public enum JSON: Equatable, Sendable {
    case null
    case bool(Bool)
    /// A number in its original spelling.
    case number(String)
    case string(String)
    case array([JSON])
    case object(JSONObject)

    public init(_ value: Int) { self = .number(String(value)) }

    /// A finite double in its shortest round-trip spelling, as the earlier
    /// tools wrote it (`0.1`, `100.0`, `1e-05`).
    public init(_ value: Double) {
        precondition(value.isFinite, "JSON numbers must be finite")
        self = .number(value.description)
    }

    /// The numeric value of any number.
    public var double: Double? { if case .number(let value) = self { Double(value) } else { nil } }

    /// Whether this is a number spelled without fraction or exponent.
    public var isInteger: Bool {
        if case .number(let value) = self { !value.contains(where: { ".eE".contains($0) }) } else { false }
    }

    /// Equality that treats numbers by value, so `1` equals `1.0`.
    public func equalsNumerically(_ other: JSON) -> Bool {
        switch (self, other) {
        case (.number, .number): return double == other.double
        case (.array(let lhs), .array(let rhs)):
            return lhs.count == rhs.count && zip(lhs, rhs).allSatisfy { $0.equalsNumerically($1) }
        default: return self == other
        }
    }

    /// Equality that also requires the same kind of number, integer or not.
    public func equalsStrictly(_ other: JSON) -> Bool {
        switch (self, other) {
        case (.number, .number): return isInteger == other.isInteger && double == other.double
        default: return self == other
        }
    }

    public var string: String? { if case .string(let value) = self { value } else { nil } }
    public var array: [JSON]? { if case .array(let value) = self { value } else { nil } }
    public var object: JSONObject? { if case .object(let value) = self { value } else { nil } }
    public var bool: Bool? { if case .bool(let value) = self { value } else { nil } }

    /// An integer value, when the number is spelled as one.
    public var int: Int? { if case .number(let value) = self { Int(value) } else { nil } }

    /// The member `key` of an object; `nil` for other values or a missing member.
    public subscript(key: String) -> JSON? {
        get { object?[key] }
        set {
            guard case .object(var members) = self else { return }
            members[key] = newValue
            self = .object(members)
        }
    }

    /// The element at `index` of an array.
    public subscript(index: Int) -> JSON {
        get { array![index] }
        set {
            guard case .array(var elements) = self else { return }
            elements[index] = newValue
            self = .array(elements)
        }
    }
}

/// JSON object members in their written order. A repeated key keeps its first
/// position and its last value.
public struct JSONObject: Equatable, Sendable {
    public private(set) var keys: [String] = []
    private var values: [String: JSON] = [:]

    public init() {}

    public init(_ members: [(String, JSON)]) {
        for (key, value) in members { self[key] = value }
    }

    public subscript(key: String) -> JSON? {
        get { values[key] }
        set {
            if let newValue {
                if values.updateValue(newValue, forKey: key) == nil { keys.append(key) }
            } else if values.removeValue(forKey: key) != nil {
                keys.removeAll { $0 == key }
            }
        }
    }

    public var members: [(key: String, value: JSON)] { keys.map { ($0, values[$0]!) } }
    public var count: Int { keys.count }
}

extension JSON: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByBooleanLiteral,
    ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByNilLiteral
{
    public init(stringLiteral value: String) { self = .string(value) }
    public init(integerLiteral value: Int) { self = .number(String(value)) }
    public init(booleanLiteral value: Bool) { self = .bool(value) }
    public init(arrayLiteral elements: JSON...) { self = .array(elements) }
    public init(dictionaryLiteral elements: (String, JSON)...) { self = .object(JSONObject(elements)) }
    public init(nilLiteral: ()) { self = .null }
}

// MARK: - Reading

public struct JSONSyntaxError: Error, CustomStringConvertible {
    public let offset: Int
    public let reason: String
    public var description: String { "invalid JSON at byte \(offset): \(reason)" }
}

extension JSON {
    /// Parses one JSON value from UTF-8 bytes; surrounding whitespace is allowed.
    public static func parse(_ bytes: some Collection<UInt8>) throws -> JSON {
        var reader = JSONReader(bytes: Array(bytes))
        reader.skipWhitespace()
        let value = try reader.value(depth: 0)
        reader.skipWhitespace()
        guard reader.position == reader.bytes.count else { throw reader.error("trailing content") }
        return value
    }

    public static func parse(_ text: String) throws -> JSON { try parse(Array(text.utf8)) }
}

private struct JSONReader {
    let bytes: [UInt8]
    var position = 0

    func error(_ reason: String) -> JSONSyntaxError { JSONSyntaxError(offset: position, reason: reason) }

    mutating func skipWhitespace() {
        while position < bytes.count, [0x20, 0x09, 0x0A, 0x0D].contains(bytes[position]) { position += 1 }
    }

    mutating func expect(_ literal: String, _ value: JSON) throws -> JSON {
        let expected = Array(literal.utf8)
        guard bytes.count - position >= expected.count, Array(bytes[position..<position + expected.count]) == expected
        else { throw error("expected \(literal)") }
        position += expected.count
        return value
    }

    mutating func value(depth: Int) throws -> JSON {
        guard depth < 512 else { throw error("nesting too deep") }
        guard position < bytes.count else { throw error("unexpected end") }
        switch bytes[position] {
        case UInt8(ascii: "{"): return try object(depth: depth)
        case UInt8(ascii: "["): return try array(depth: depth)
        case UInt8(ascii: "\""): return .string(try string())
        case UInt8(ascii: "t"): return try expect("true", .bool(true))
        case UInt8(ascii: "f"): return try expect("false", .bool(false))
        case UInt8(ascii: "n"): return try expect("null", .null)
        default: return try number()
        }
    }

    mutating func object(depth: Int) throws -> JSON {
        position += 1
        var members = JSONObject()
        skipWhitespace()
        if position < bytes.count, bytes[position] == UInt8(ascii: "}") { position += 1; return .object(members) }
        while true {
            skipWhitespace()
            guard position < bytes.count, bytes[position] == UInt8(ascii: "\"") else { throw error("expected key") }
            let key = try string()
            skipWhitespace()
            guard position < bytes.count, bytes[position] == UInt8(ascii: ":") else { throw error("expected ':'") }
            position += 1
            skipWhitespace()
            members[key] = try value(depth: depth + 1)
            skipWhitespace()
            guard position < bytes.count else { throw error("unexpected end") }
            if bytes[position] == UInt8(ascii: ",") { position += 1; continue }
            guard bytes[position] == UInt8(ascii: "}") else { throw error("expected ',' or '}'") }
            position += 1
            return .object(members)
        }
    }

    mutating func array(depth: Int) throws -> JSON {
        position += 1
        var elements: [JSON] = []
        skipWhitespace()
        if position < bytes.count, bytes[position] == UInt8(ascii: "]") { position += 1; return .array(elements) }
        while true {
            skipWhitespace()
            elements.append(try value(depth: depth + 1))
            skipWhitespace()
            guard position < bytes.count else { throw error("unexpected end") }
            if bytes[position] == UInt8(ascii: ",") { position += 1; continue }
            guard bytes[position] == UInt8(ascii: "]") else { throw error("expected ',' or ']'") }
            position += 1
            return .array(elements)
        }
    }

    mutating func hex4() throws -> UInt32 {
        guard bytes.count - position >= 4 else { throw error("short \\u escape") }
        var result: UInt32 = 0
        for _ in 0..<4 {
            let byte = bytes[position]
            let digit: UInt8
            switch byte {
            case UInt8(ascii: "0")...UInt8(ascii: "9"): digit = byte - UInt8(ascii: "0")
            case UInt8(ascii: "a")...UInt8(ascii: "f"): digit = byte - UInt8(ascii: "a") + 10
            case UInt8(ascii: "A")...UInt8(ascii: "F"): digit = byte - UInt8(ascii: "A") + 10
            default: throw error("invalid \\u escape")
            }
            result = result << 4 | UInt32(digit)
            position += 1
        }
        return result
    }

    mutating func string() throws -> String {
        position += 1
        var scalars = String.UnicodeScalarView()
        var start = position
        func flush(_ end: Int) throws {
            guard start < end else { return }
            guard let text = String(validating: bytes[start..<end], as: UTF8.self) else {
                throw JSONSyntaxError(offset: start, reason: "invalid UTF-8")
            }
            scalars.append(contentsOf: text.unicodeScalars)
        }
        while true {
            guard position < bytes.count else { throw error("unterminated string") }
            let byte = bytes[position]
            if byte == UInt8(ascii: "\"") {
                try flush(position)
                position += 1
                return String(scalars)
            }
            if byte < 0x20 { throw error("control character in string") }
            guard byte == UInt8(ascii: "\\") else { position += 1; continue }
            try flush(position)
            position += 1
            guard position < bytes.count else { throw error("unterminated escape") }
            let escape = bytes[position]
            position += 1
            switch escape {
            case UInt8(ascii: "\""): scalars.append("\"")
            case UInt8(ascii: "\\"): scalars.append("\\")
            case UInt8(ascii: "/"): scalars.append("/")
            case UInt8(ascii: "b"): scalars.append("\u{8}")
            case UInt8(ascii: "f"): scalars.append("\u{C}")
            case UInt8(ascii: "n"): scalars.append("\n")
            case UInt8(ascii: "r"): scalars.append("\r")
            case UInt8(ascii: "t"): scalars.append("\t")
            case UInt8(ascii: "u"):
                var code = try hex4()
                if (0xD800..<0xDC00).contains(code), bytes.count - position >= 6,
                   bytes[position] == UInt8(ascii: "\\"), bytes[position + 1] == UInt8(ascii: "u") {
                    let mark = position
                    position += 2
                    let low = try hex4()
                    if (0xDC00..<0xE000).contains(low) {
                        code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                    } else {
                        position = mark
                    }
                }
                // A lone surrogate cannot be represented in a Swift string.
                scalars.append(Unicode.Scalar(code) ?? "\u{FFFD}")
            default: throw error("invalid escape")
            }
            start = position
        }
    }

    mutating func number() throws -> JSON {
        let start = position
        func digits() -> Int {
            let first = position
            while position < bytes.count, (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(bytes[position]) { position += 1 }
            return position - first
        }
        if position < bytes.count, bytes[position] == UInt8(ascii: "-") { position += 1 }
        guard position < bytes.count else { throw error("expected value") }
        if bytes[position] == UInt8(ascii: "0") {
            position += 1
        } else if digits() == 0 {
            throw error("expected value")
        }
        if position < bytes.count, bytes[position] == UInt8(ascii: ".") {
            position += 1
            guard digits() > 0 else { throw error("expected fraction digits") }
        }
        if position < bytes.count, bytes[position] == UInt8(ascii: "e") || bytes[position] == UInt8(ascii: "E") {
            position += 1
            if position < bytes.count, bytes[position] == UInt8(ascii: "+") || bytes[position] == UInt8(ascii: "-") {
                position += 1
            }
            guard digits() > 0 else { throw error("expected exponent digits") }
        }
        return .number(String(decoding: bytes[start..<position], as: UTF8.self))
    }
}

// MARK: - Writing

extension JSON {
    /// Pretty output with two-space indentation and a trailing newline.
    public func formatted(sortedKeys: Bool = false) -> String {
        var output = ""
        write(to: &output, indent: 0, style: Style(pretty: true, unit: 2, asciiOnly: true, sortedKeys: sortedKeys))
        return output + "\n"
    }

    /// Pretty output with `width` spaces per level and no trailing newline;
    /// without `asciiOnly`, characters above U+007E are written unescaped
    /// (the layout of the GFM specification fixture).
    public func formatted(indentWidth width: Int, asciiOnly: Bool) -> String {
        var output = ""
        write(to: &output, indent: 0, style: Style(pretty: true, unit: width, asciiOnly: asciiOnly, sortedKeys: false))
        return output
    }

    /// Single-line output with `", "` and `": "` separators.
    public func compact(sortedKeys: Bool = false) -> String {
        var output = ""
        write(to: &output, indent: 0, style: Style(pretty: false, unit: 0, asciiOnly: true, sortedKeys: sortedKeys))
        return output
    }

    private struct Style {
        var pretty: Bool
        var unit: Int
        var asciiOnly: Bool
        var sortedKeys: Bool
    }

    private func write(to output: inout String, indent: Int, style: Style) {
        let inner = String(repeating: " ", count: indent + style.unit)
        let outer = String(repeating: " ", count: indent)
        let pretty = style.pretty
        switch self {
        case .null: output += "null"
        case .bool(let value): output += value ? "true" : "false"
        case .number(let value): output += value
        case .string(let value): JSON.writeString(value, to: &output, asciiOnly: style.asciiOnly)
        case .array(let elements):
            guard !elements.isEmpty else { output += "[]"; return }
            output += pretty ? "[\n" : "["
            for (index, element) in elements.enumerated() {
                if index > 0 { output += pretty ? ",\n" : ", " }
                if pretty { output += inner }
                element.write(to: &output, indent: indent + style.unit, style: style)
            }
            output += pretty ? "\n\(outer)]" : "]"
        case .object(let members):
            guard members.count > 0 else { output += "{}"; return }
            output += pretty ? "{\n" : "{"
            let keys = style.sortedKeys ? members.keys.sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
                                        : members.keys
            for (index, key) in keys.enumerated() {
                if index > 0 { output += pretty ? ",\n" : ", " }
                if pretty { output += inner }
                JSON.writeString(key, to: &output, asciiOnly: style.asciiOnly)
                output += ": "
                members[key]!.write(to: &output, indent: indent + style.unit, style: style)
            }
            output += pretty ? "\n\(outer)}" : "}"
        }
    }

    private static func writeString(_ value: String, to output: inout String, asciiOnly: Bool) {
        output += "\""
        for scalar in value.unicodeScalars {
            switch scalar {
            case "\"": output += "\\\""
            case "\\": output += "\\\\"
            case "\n": output += "\\n"
            case "\r": output += "\\r"
            case "\t": output += "\\t"
            case "\u{8}": output += "\\b"
            case "\u{C}": output += "\\f"
            default:
                if scalar.value < 0x20 || asciiOnly && scalar.value > 0x7E && scalar.value != 0x7F {
                    for unit in String(scalar).utf16 { output += "\\u" + hex4(unit) }
                } else {
                    output.unicodeScalars.append(scalar)
                }
            }
        }
        output += "\""
    }

    private static func hex4(_ unit: UInt16) -> String {
        let digits = String(unit, radix: 16)
        return String(repeating: "0", count: 4 - digits.count) + digits
    }
}
