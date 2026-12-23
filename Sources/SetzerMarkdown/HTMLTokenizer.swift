import SetzerSyntax

internal struct ImportedHTMLNode {
    var name: String
    var attributes: [String: String] = [:]
    var text = ""
    var children: [Int] = []
    var range: SourceRange
}

/// Deliberately bounded subset tokenizer, not a browser DOM implementation.
internal struct HTMLTokenization {
    let bytes: [UInt8]
    var cursor = 0
    var nodes = [ImportedHTMLNode(name: "#root", range: SourceRange(0, 0))]
    var stack = [0]
    var control: ConversionControl
    static let voids: Set<String> = ["area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"]
    static let blocks: Set<String> = ["address", "article", "aside", "blockquote", "div", "dl", "fieldset", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header", "hr", "main", "nav", "ol", "p", "pre", "section", "table", "ul"]
    static let active: Set<String> = ["script", "style", "iframe", "object", "embed", "applet", "svg", "math", "noscript", "template"]

    mutating func parse() throws -> [ImportedHTMLNode] {
        nodes[0].range = SourceRange(0, bytes.count)
        while cursor < bytes.count {
            try control.tick()
            if bytes[cursor] != 60 {
                let start = cursor
                while cursor < bytes.count && bytes[cursor] != 60 { cursor += 1 }
                try control.tick(cursor - start)
                try append(ImportedHTMLNode(name: "#text", text: decodeHTMLCharacters(bytes[start..<cursor]), range: SourceRange(start, cursor)))
                continue
            }
            if matches("<!--", at: cursor) {
                let start = cursor
                cursor += 4
                while cursor < bytes.count && !matches("-->", at: cursor) { cursor += 1 }
                cursor = min(bytes.count, cursor + 3)
                try control.tick(cursor - start)
                try control.note("html.comment-omitted", "HTML comments have no Markdown semantic counterpart.", action: .omitted, range: SourceRange(start, cursor))
                continue
            }
            if matches("<!", at: cursor) || matches("<?", at: cursor) {
                let start = cursor
                while cursor < bytes.count && bytes[cursor] != 62 { cursor += 1 }
                cursor = min(bytes.count, cursor + 1)
                try control.tick(cursor - start)
                if !matches("<!doctype", at: start) {
                    try control.note("html.declaration-omitted", "Unsupported HTML declaration.", action: .omitted, range: SourceRange(start, cursor))
                }
                continue
            }
            let start = cursor
            cursor += 1
            let closing = cursor < bytes.count && bytes[cursor] == 47
            if closing { cursor += 1 }
            let nameStart = cursor
            while cursor < bytes.count && isName(bytes[cursor]) { cursor += 1 }
            guard cursor > nameStart, isLetter(bytes[nameStart]) else {
                try append(ImportedHTMLNode(name: "#text", text: "<", range: SourceRange(start, start + 1)))
                cursor = start + 1; continue
            }
            let name = lower(nameStart..<cursor)
            var attributes: [String: String] = [:]
            var selfClosing = false
            while cursor < bytes.count && bytes[cursor] != 62 {
                skipSpace()
                if cursor >= bytes.count || bytes[cursor] == 62 { break }
                if bytes[cursor] == 47 && cursor + 1 < bytes.count && bytes[cursor + 1] == 62 {
                    selfClosing = true; cursor += 1; break
                }
                let attrStart = cursor
                while cursor < bytes.count && !isSpace(bytes[cursor]) && ![UInt8(61), 62, 47].contains(bytes[cursor]) { cursor += 1 }
                if cursor == attrStart { cursor += 1; continue }
                let key = lower(attrStart..<cursor)
                skipSpace()
                var value = ""
                if cursor < bytes.count && bytes[cursor] == 61 {
                    cursor += 1; skipSpace()
                    let quote = cursor < bytes.count && (bytes[cursor] == 34 || bytes[cursor] == 39) ? bytes[cursor] : 0
                    if quote != 0 { cursor += 1 }
                    let valueStart = cursor
                    while cursor < bytes.count && (quote == 0 ? !isSpace(bytes[cursor]) && bytes[cursor] != 62 : bytes[cursor] != quote) { cursor += 1 }
                    value = decodeHTMLCharacters(bytes[valueStart..<cursor], attribute: true)
                    if quote != 0 && cursor < bytes.count { cursor += 1 }
                }
                if attributes[key] == nil { attributes[key] = value }
            }
            if cursor < bytes.count { cursor += 1 }
            else {
                try control.note("html.malformed-tag", "Unterminated HTML tag was recovered.", action: .simplified, range: SourceRange(start, cursor))
            }
            try control.tick(cursor - start)
            if closing {
                if let found = stack.lastIndex(where: { nodes[$0].name == name }), found > 0 {
                    for entry in stack[found...] { nodes[entry].range = SourceRange(nodes[entry].range.lowerBound, cursor) }
                    stack.removeSubrange(found...)
                } else {
                    try control.note("html.unmatched-close", "Unmatched closing tag was ignored.", action: .simplified, range: SourceRange(start, cursor))
                }
                continue
            }
            for key in attributes.keys.sorted() {
                let active = key.hasPrefix("on") || key == "srcdoc"
                let accepted: Set<String>
                switch name {
                case "a": accepted = ["href", "title"]
                case "img": accepted = ["src", "alt", "title"]
                case "ol": accepted = ["start"]
                case "th", "td": accepted = ["align", "rowspan", "colspan"]
                case "input": accepted = ["type", "checked", "disabled"]
                case "code": accepted = ["class"]
                default: accepted = []
                }
                let unsupported = !accepted.contains(key)
                if active || unsupported {
                    try control.note(active ? "html.active-attribute" : "html.attribute-omitted",
                        "HTML attribute '\(key)' has no supported Markdown representation.", action: .omitted, range: SourceRange(start, cursor))
                }
            }
            if Self.active.contains(name) {
                try control.note("html.active-content", "Active or opaque embedded content was removed.",
                                 action: .omitted, range: SourceRange(start, cursor))
            }
            if Self.blocks.contains(name), let p = stack.lastIndex(where: { nodes[$0].name == "p" }) { closeImplicitly(from: p, end: start) }
            if ["li", "tr", "td", "th"].contains(name), let found = stack.lastIndex(where: {
                nodes[$0].name == name || (["td", "th"].contains(name) && ["td", "th"].contains(nodes[$0].name))
            }), found > 0 {
                // A nested list's first li must not close an outer item.
                let interveningList = stack[(found + 1)...].contains { nodes[$0].name == "ul" || nodes[$0].name == "ol" }
                if !interveningList { closeImplicitly(from: found, end: start) }
            }
            let index = nodes.count
            try append(ImportedHTMLNode(name: name, attributes: attributes, range: SourceRange(start, cursor)))
            if ["script", "style", "iframe", "textarea", "title", "xmp", "noembed", "noframes"].contains(name) {
                let content = cursor
                while cursor < bytes.count && !rawTextEnd(name, at: cursor) { cursor += 1 }
                nodes[index].text = String(decoding: bytes[content..<cursor], as: UTF8.self)
                while cursor < bytes.count && bytes[cursor] != 62 { cursor += 1 }
                if cursor < bytes.count { cursor += 1 }
                nodes[index].range = SourceRange(start, cursor)
                try control.tick(cursor - content)
            } else if !Self.voids.contains(name) {
                // HTML ignores '/>' on non-void elements; retain normal nesting.
                if selfClosing {
                    try control.note("html.nonvoid-self-close", "Non-void self-closing syntax uses normal HTML nesting.", range: SourceRange(start, cursor))
                }
                guard stack.count < control.limits.maximumDepth else { throw ConversionStop.limited }
                stack.append(index)
            }
        }
        for index in stack.dropFirst() { nodes[index].range = SourceRange(nodes[index].range.lowerBound, bytes.count) }
        return nodes
    }

    private mutating func closeImplicitly(from position: Int, end: Int) {
        for index in stack[position...] { nodes[index].range = SourceRange(nodes[index].range.lowerBound, end) }
        stack.removeSubrange(position...)
    }
    private mutating func append(_ node: ImportedHTMLNode) throws {
        guard nodes.count < control.limits.maximumNodes else { throw ConversionStop.limited }
        nodes[stack.last!].children.append(nodes.count)
        nodes.append(node)
    }
    private mutating func skipSpace() { while cursor < bytes.count && isSpace(bytes[cursor]) { cursor += 1 } }
    private func lower(_ range: Range<Int>) -> String {
        String(decoding: bytes[range].map { (65...90).contains($0) ? $0 + 32 : $0 }, as: UTF8.self)
    }
    private func matches(_ text: String, at offset: Int) -> Bool {
        let pattern = Array(text.utf8)
        guard pattern.count <= bytes.count - offset else { return false }
        return pattern.enumerated().allSatisfy { index, expected in
            let value = bytes[offset + index]
            return ((65...90).contains(value) ? value + 32 : value) == expected
        }
    }
    private func rawTextEnd(_ name: String, at offset: Int) -> Bool {
        guard matches("</" + name, at: offset) else { return false }
        let next = offset + name.utf8.count + 2
        return next == bytes.count || isSpace(bytes[next]) || bytes[next] == 62 || bytes[next] == 47
    }
}
internal func isSpace(_ byte: UInt8) -> Bool { byte == 32 || byte == 9 || byte == 10 || byte == 13 || byte == 12 }
private func isLetter(_ byte: UInt8) -> Bool { (65...90).contains(byte) || (97...122).contains(byte) }
private func isName(_ byte: UInt8) -> Bool { isLetter(byte) || (48...57).contains(byte) || byte == 45 || byte == 58 }
