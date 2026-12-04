/// JSON data model for lint configuration and typed rule options.
///
/// The JSON specification closes this set of cases, so it is an enum. Numbers
/// that are integers stay `integer`; other numbers are `number` and must be
/// finite. Readers reject non-finite values before they reach a configuration.
public enum LintValue: Hashable, Sendable {
    case null
    case boolean(Bool)
    case integer(Int)
    /// A finite, non-integral or out-of-`Int`-range JSON number.
    case number(Double)
    case string(String)
    case array([LintValue])
    case object(LintObject)
}

/// An order-preserving JSON object with unique keys.
///
/// Member order is kept because some upstream configuration formats give it
/// meaning. Duplicate keys are rejected at construction; readers report them
/// as configuration issues instead of keeping the last value.
public struct LintObject: Hashable, Sendable, Sequence {
    public typealias Element = (key: String, value: LintValue)

    /// Keys in member order.
    public let keys: [String]
    /// Values in member order, parallel to `keys`.
    public let values: [LintValue]

    /// An object without members.
    public static let empty = LintObject(validatedKeys: [], values: [])

    /// Creates an object from ordered members; returns `nil` on a duplicate key.
    public init?(_ members: [(key: String, value: LintValue)]) {
        var seen = Set<String>()
        for member in members where !seen.insert(member.key).inserted { return nil }
        self.init(validatedKeys: members.map(\.key), values: members.map(\.value))
    }

    private init(validatedKeys: [String], values: [LintValue]) {
        keys = validatedKeys
        self.values = values
    }

    /// The value for `key`, or `nil` when the object has no such member.
    public subscript(key: String) -> LintValue? {
        keys.firstIndex(of: key).map { values[$0] }
    }

    public var count: Int { keys.count }
    public var isEmpty: Bool { keys.isEmpty }

    public func makeIterator() -> some IteratorProtocol<Element> {
        zip(keys, values).lazy.map { (key: $0.0, value: $0.1) }.makeIterator()
    }
}
