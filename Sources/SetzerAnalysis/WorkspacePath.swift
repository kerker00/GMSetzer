/// URL spelling is split before percent decoding. Separators are ASCII bytes,
/// never grapheme boundaries. There is no filesystem or URL-session dependency.
struct WorkspaceDestination {
    let target: LintDocumentKey?
    let fragment: String?
    static func isHTTP(_ destination: String) -> Bool {
        let prefix = destination.utf8.prefix(6).map { (65...90).contains($0) ? $0 + 32 : $0 }
        return prefix.starts(with: [104, 116, 116, 112, 58]) || prefix == [104, 116, 116, 112, 115, 58]
    }

    init(_ destination: String, from source: LintDocumentKey) throws {
        let bytes = Array(destination.utf8)
        guard bytes.count <= 4096, !bytes.contains(where: { $0 < 32 || $0 == 127 || $0 == 92 }) else {
            throw LintUnsupportedSyntax(detail: "Unsupported link spelling or destination over 4096 bytes.")
        }
        let hash = bytes.firstIndex(of: 35) ?? bytes.count
        let beforeFragment = bytes[..<hash]
        let query = beforeFragment.firstIndex(of: 63) ?? hash
        let path = Array(bytes[..<query])
        if path.starts(with: [47, 47]) { target = nil; fragment = nil; return }
        if let colon = path.firstIndex(of: 58), colon > 0, path[..<colon].enumerated().allSatisfy({ index, byte in
            (65...90).contains(byte) || (97...122).contains(byte) || (index > 0 && ((48...57).contains(byte) || [43, 45, 46].contains(byte)))
        }) {
            target = nil; fragment = nil; return
        }
        fragment = hash < bytes.count ? try Self.decode(Array(bytes[(hash + 1)...]), path: false) : nil
        if path.isEmpty { target = source; return }
        var segments = path.first == 47 ? [] : source.rawValue.utf8.split(separator: 47).dropLast().map(Array.init)
        for part in path.split(separator: 47) {
            let decoded = Array(try Self.decode(Array(part), path: true).utf8)
            if decoded == [46] { continue }
            if decoded == [46, 46] {
                guard !segments.isEmpty else { throw LintUnsupportedSyntax(detail: "Relative link escapes the workspace root.") }
                segments.removeLast()
            } else { segments.append(decoded) }
        }
        guard let key = LintDocumentKey(path: String(decoding: Array(segments.joined(separator: [47])), as: UTF8.self)) else {
            throw LintUnsupportedSyntax(detail: "Link does not identify a nonempty workspace key.")
        }
        target = key
    }
    private static func decode(_ source: [UInt8], path: Bool) throws -> String {
        func digit(_ byte: UInt8) -> UInt8? {
            switch byte {
            case 48...57: byte - 48
            case 65...70: byte - 55
            case 97...102: byte - 87
            default: nil
            }
        }
        var result: [UInt8] = [], at = 0
        while at < source.count {
            if source[at] == 37 {
                guard at + 2 < source.count, let a = digit(source[at + 1]), let b = digit(source[at + 2]) else {
                    throw LintUnsupportedSyntax(detail: "Malformed percent encoding in a local destination.")
                }
                let byte = a * 16 + b
                guard !path || (byte != 47 && byte != 92) else {
                    throw LintUnsupportedSyntax(detail: "Encoded path separators are unsupported.")
                }
                result.append(byte); at += 3
            } else { result.append(source[at]); at += 1 }
        }
        let text = String(decoding: result, as: UTF8.self)
        guard text.utf8.elementsEqual(result), !result.contains(where: { $0 < 32 || $0 == 127 || (path && $0 == 92) }) else {
            throw LintUnsupportedSyntax(detail: "Invalid UTF-8 or control character in a local destination.")
        }
        return text
    }
}
