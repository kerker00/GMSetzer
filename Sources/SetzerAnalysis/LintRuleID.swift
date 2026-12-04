/// Stable identity of a GMSetzer Lint rule.
///
/// New rules use `gmsetzer.lint.<name>`, where the name is lowercase ASCII
/// words separated by single hyphens. The three 1.0 native rules keep their
/// existing `gmsetzer.<name>` identifiers and semantics. IDs are case-sensitive
/// and never contain a release number, severity or translated wording.
///
/// In 1.1 only GMSetzer namespaces are accepted. Other namespaces are reserved
/// for rules supplied by clients in a later release.
public struct LintRuleID: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String

    static let prefix = "gmsetzer.lint."

    /// Validates a canonical identifier. Foreign identifiers such as `MD001`
    /// or `markdownlint/MD001` are selectors, not rule IDs, and return `nil`.
    public init?(_ rawValue: String) {
        if NativeRule(rawValue: rawValue) == nil {
            guard rawValue.hasPrefix(Self.prefix),
                  Self.isRuleName(rawValue.utf8.dropFirst(Self.prefix.utf8.count)) else { return nil }
        }
        self.rawValue = rawValue
    }

    /// The identifier of a 1.0 native rule, with unchanged semantics.
    public init(_ legacy: NativeRule) {
        rawValue = legacy.rawValue
    }

    /// `true` for the three 1.0 `gmsetzer.<name>` identifiers.
    public var isLegacy: Bool { NativeRule(rawValue: rawValue) != nil }

    public var description: String { rawValue }

    public static func < (lhs: LintRuleID, rhs: LintRuleID) -> Bool {
        lhs.rawValue.utf8.lexicographicallyPrecedes(rhs.rawValue.utf8)
    }

    /// Lowercase ASCII letters/digits in words joined by single hyphens.
    static func isRuleName(_ name: some Collection<UInt8>) -> Bool {
        var previousHyphen = true
        for byte in name {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                previousHyphen = false
            case UInt8(ascii: "-") where !previousHyphen:
                previousHyphen = true
            default:
                return false
            }
        }
        return !previousHyphen
    }
}
