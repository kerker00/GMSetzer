enum MetadataSemantics {
    static func number(_ value: LintValue) -> LintValue? {
        switch value {
        case .integer: value
        case .number(let number): number.isFinite ? value : nil
        default: nil
        }
    }
    static func number(_ value: LintMetadataValue) -> LintValue? {
        switch value {
        case .integer(let n): .integer(n)
        case .number(let n): n.isFinite ? .number(n) : nil
        default: nil
        }
    }
    /// Exact integer comparisons, including values beyond Double's precision.
    static func compareNumbers(_ left: LintValue, _ right: LintValue) -> Int? {
        switch (left, right) {
        case (.integer(let a), .integer(let b)): return a < b ? -1 : a > b ? 1 : 0
        case (.number(let a), .number(let b)) where a.isFinite && b.isFinite: return a < b ? -1 : a > b ? 1 : 0
        case (.integer(let a), .number(let b)) where b.isFinite:
            guard let whole = Int(exactly: b.rounded(.towardZero)) else { return b > 0 ? -1 : 1 }
            if a != whole { return a < whole ? -1 : 1 }
            return b == b.rounded(.towardZero) ? 0 : b > 0 ? -1 : 1
        case (.number, .integer): return compareNumbers(right, left).map { -$0 }
        default: return nil
        }
    }
    static func type(_ value: LintMetadataValue) -> String {
        switch value {
        case .null: "null"
        case .boolean: "boolean"
        case .integer: "integer"
        case .number: "number"
        case .string: "string"
        case .array: "array"
        case .object: "object"
        }
    }
    /// Semantic fingerprint: object order/source ranges do not matter; string
    /// and key bytes do. Integral numeric spellings share integer identity.
    static func fingerprint(_ value: LintMetadataValue) -> [UInt8] {
        var result: [UInt8] = []
        func text(_ text: String) { result.append(contentsOf: String(text.utf8.count).utf8); result.append(58); result.append(contentsOf: text.utf8) }
        func append(_ value: LintMetadataValue) {
            switch value {
            case .null: result.append(110)
            case .boolean(let v): result.append(v ? 116 : 102)
            case .integer(let v): result.append(105); text(String(v))
            case .number(let v):
                if let integer = Int(exactly: v) { append(.integer(integer)) }
                else { result.append(100); text(String(v)) }
            case .string(let v): result.append(115); text(v)
            case .array(let array): result.append(91); array.forEach { append($0.value) }; result.append(93)
            case .object(let members):
                result.append(123)
                for member in members.sorted(by: { $0.name.utf8.lexicographicallyPrecedes($1.name.utf8) }) { text(member.name); append(member.node.value) }
                result.append(125)
            }
        }
        append(value); return result
    }
    static func metadata(_ value: LintValue) -> LintMetadataValue {
        switch value {
        case .null: .null
        case .boolean(let v): .boolean(v)
        case .integer(let v): .integer(v)
        case .number(let v): .number(v)
        case .string(let v): .string(v)
        case .array(let a): .array(a.map { .init(metadata($0)) })
        case .object(let o): .object(o.map { .init(name: $0.key, node: .init(metadata($0.value))) })
        }
    }
}
