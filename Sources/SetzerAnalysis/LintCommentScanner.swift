import SetzerSyntax

/// Reads only AST-recognised HTML. Comment-like text in quoted attributes,
/// processing instructions, CDATA and raw-text elements is not a directive.
enum LintCommentScanner {
    static func scan(_ bytes: [UInt8], isCancelled: () -> Bool,
                     comment: (SourceRange, Bool) throws -> Void) throws {
        func lower(_ byte: UInt8) -> UInt8 { (65...90).contains(byte) ? byte + 32 : byte }
        func matches(_ text: String, _ offset: Int, folded: Bool = false) -> Bool {
            guard text.utf8.count <= bytes.count - offset else { return false }
            return text.utf8.enumerated().allSatisfy {
                folded ? lower(bytes[offset + $0.offset]) == lower($0.element) : bytes[offset + $0.offset] == $0.element
            }
        }
        func endOf(_ token: String, _ start: Int) throws -> (end: Int, closed: Bool) {
            var offset = start
            while offset < bytes.count {
                if offset & 1023 == 0, isCancelled() { throw LintStop.cancelled }
                if matches(token, offset) { return (offset + token.utf8.count, true) }
                offset += 1
            }
            return (bytes.count, false)
        }
        var offset = 0
        var rawTag: String?
        while offset < bytes.count {
            if offset & 1023 == 0, isCancelled() { throw LintStop.cancelled }
            if let name = rawTag {
                if matches("</" + name, offset, folded: true) {
                    let after = offset + name.utf8.count + 2
                    if after < bytes.count, [UInt8(32), 9, 10, 13, 62].contains(bytes[after]) { rawTag = nil }
                }
                if rawTag != nil { offset += 1; continue }
            }
            if matches("<!--", offset) {
                let end = try endOf("-->", offset + 4)
                try comment(SourceRange(offset, end.end), end.closed)
                offset = end.end
            } else if matches("<?", offset) || matches("<![CDATA[", offset) {
                offset = try endOf(matches("<?", offset) ? "?>" : "]]>", offset + 2).end
            } else if bytes[offset] == 60 {
                var start = offset + 1
                let closing = start < bytes.count && bytes[start] == 47
                if closing { start += 1 }
                var end = start
                while end < bytes.count, (65...90).contains(bytes[end]) || (97...122).contains(bytes[end])
                        || (48...57).contains(bytes[end]) || bytes[end] == 45 { end += 1 }
                guard end > start else { offset += 1; continue }
                let name = String(decoding: bytes[start..<end].map(lower), as: UTF8.self)
                offset = end
                var quote: UInt8?
                while offset < bytes.count {
                    if offset & 1023 == 0, isCancelled() { throw LintStop.cancelled }
                    let byte = bytes[offset]; offset += 1
                    if let active = quote {
                        if byte == active { quote = nil }
                    } else if byte == 34 || byte == 39 { quote = byte }
                    else if byte == 62 { break }
                }
                if !closing, ["script", "style", "textarea", "title"].contains(name) { rawTag = name }
            } else { offset += 1 }
        }
    }
}
