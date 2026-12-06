import SetzerSyntax

/// One reusable preorder view and per-container key index. Indexing each key
/// once avoids a full mapping scan for every configured path or rule finding.
struct NativeMetadataView {
    struct Field {
        let path: [String]
        let node: LintMetadataNode
        let keyRange: SourceRange?
        let parent: Int?
    }
    let metadata: LintMetadata?
    let fields: [Field]
    let children: [[[UInt8]: Int]]

    init(_ metadata: LintMetadata?, insertion: Int) {
        self.metadata = metadata
        var fields: [Field] = [], children: [[[UInt8]: Int]] = []
        func append(_ node: LintMetadataNode, path: [String], key: SourceRange?, parent: Int?) -> Int {
            let index = fields.count
            fields.append(.init(path: path, node: node, keyRange: key, parent: parent)); children.append([:])
            switch node.value {
            case .object(let members):
                for member in members {
                    let child = append(member.node, path: path + [member.name], key: member.range, parent: index)
                    children[index][Array(member.name.utf8)] = child
                }
            case .array(let array):
                for (offset, value) in array.enumerated() {
                    let name = String(offset)
                    let child = append(value, path: path + [name], key: nil, parent: index)
                    children[index][Array(name.utf8)] = child
                }
            default: break
            }
            return index
        }
        _ = append(metadata?.root ?? .init(.object([]), range: SourceRange(insertion, insertion), style: .block), path: [], key: nil, parent: nil)
        self.fields = fields; self.children = children
    }
    func lookup(_ path: [String]) -> Int? {
        var at = 0
        for part in path { guard let child = children[at][Array(part.utf8)] else { return nil }; at = child }
        return at
    }
    func selected(_ selectors: [String]) throws -> Set<Int>? {
        if selectors.isEmpty { return nil }
        return Set(try selectors.compactMap { try lookup(Self.path($0)) })
    }
    static func path(_ selector: String) throws -> [String] {
        if selector == "$" { return [] }
        let source = Array(selector.utf8)
        guard source.first == 47 else { return [selector] }
        return try source.dropFirst().split(separator: 47, omittingEmptySubsequences: false).map { part in
            let bytes = Array(part)
            var value: [UInt8] = [], at = 0
            while at < bytes.count {
                if bytes[at] == 126 {
                    guard at + 1 < bytes.count, bytes[at + 1] == 48 || bytes[at + 1] == 49 else { throw LintUnsupportedSyntax(detail: "Invalid metadata JSON Pointer selector.") }
                    value.append(bytes[at + 1] == 48 ? 126 : 47); at += 2
                } else { value.append(bytes[at]); at += 1 }
            }
            return String(decoding: value, as: UTF8.self)
        }
    }
    static func quoted(_ text: String) -> [UInt8] {
        var result: [UInt8] = [34]
        let digits = Array("0123456789ABCDEF".utf8)
        for byte in text.utf8 {
            if byte == 34 || byte == 92 { result.append(92); result.append(byte) }
            else if byte < 32 || byte == 127 { result.append(contentsOf: [92, 117, 48, 48, digits[Int(byte >> 4)], digits[Int(byte & 15)]]) }
            else { result.append(byte) }
        }
        result.append(34); return result
    }
    static func serialized(_ value: LintMetadataValue) -> [UInt8] {
        switch value {
        case .null: Array("null".utf8)
        case .boolean(let value): Array((value ? "true" : "false").utf8)
        case .integer(let value): Array(String(value).utf8)
        case .number(let value): Array(String(value).utf8)
        case .string(let value): quoted(value)
        case .array(let array): [91] + joined(array.map { serialized($0.value) }, separator: [44, 32]) + [93]
        case .object(let members): [123] + joined(members.map { quoted($0.name) + [58, 32] + serialized($0.node.value) }, separator: [44, 32]) + [125]
        }
    }
    static func joined(_ values: [[UInt8]], separator: [UInt8]) -> [UInt8] {
        var result: [UInt8] = []
        for (index, value) in values.enumerated() { if index > 0 { result.append(contentsOf: separator) }; result.append(contentsOf: value) }
        return result
    }
}
