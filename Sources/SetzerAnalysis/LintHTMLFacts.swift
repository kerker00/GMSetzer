import SetzerSyntax

struct LintHTMLElement: Sendable {
    let owner: Int
    let name: String
    let attributes: [String: String]
    let range: SourceRange
}

/// Attribute facts from recognised HTML only; quotes, comments, CDATA, PI and
/// raw-text elements protect tag-like text. No HTML is rendered or executed.
enum LintHTMLFacts {
    static func elements(_ facts: RecommendedFacts, protectingRawText: Bool = true) -> [LintHTMLElement] {
        var result: [LintHTMLElement] = []
        var raw: String?
        let nodes = (facts.nodes(.htmlBlock) + facts.nodes(.htmlInline)).sorted {
            facts.document.nodeRange(at: $0).lowerBound < facts.document.nodeRange(at: $1).lowerBound
        }
        for node in nodes {
            if case .htmlBlock(let block) = facts.document.nodes[node].data,
               [.declaration, .cdata, .processingInstruction].contains(block.kind) { continue }
            let projection = LintProjection(facts.document, node: node), bytes = projection.bytes
            func matches(_ text: String, _ at: Int) -> Bool {
                text.utf8.count <= bytes.count - at && bytes[at..<(at + text.utf8.count)].elementsEqual(text.utf8)
            }
            func endOf(_ token: String, _ start: Int) -> Int {
                var at = start
                while at < bytes.count { if matches(token, at) { return at + token.utf8.count }; at += 1 }
                return bytes.count
            }
            func white(_ byte: UInt8) -> Bool { [UInt8(32), 9, 10, 12, 13].contains(byte) }
            func folded(_ value: ArraySlice<UInt8>) -> String {
                String(decoding: value.map { (65...90).contains($0) ? $0 + 32 : $0 }, as: UTF8.self)
            }
            var at = 0
            while at < bytes.count {
                guard bytes[at] == 60 else { at += 1; continue }
                if let active = raw {
                    let length = active.utf8.count + 2
                    if at + length <= bytes.count, folded(bytes[at..<(at + length)]) == "</" + active,
                       at + length < bytes.count, white(bytes[at + length]) || bytes[at + length] == 62 {
                        raw = nil
                    } else { at += 1; continue }
                }
                if matches("<!--", at) { at = endOf("-->", at + 4); continue }
                if matches("<?", at) { at = endOf("?>", at + 2); continue }
                if matches("<![CDATA[", at) { at = endOf("]]>", at + 2); continue }
                let start = at
                at += 1
                let closing = at < bytes.count && bytes[at] == 47
                if closing { at += 1 }
                let nameStart = at
                while at < bytes.count, (65...90).contains(bytes[at]) || (97...122).contains(bytes[at]) || (48...57).contains(bytes[at]) || bytes[at] == 45 { at += 1 }
                guard at > nameStart else { continue }
                let name = folded(bytes[nameStart..<at])
                var attributes: [String: String] = [:], finished = false
                while at < bytes.count {
                    while at < bytes.count, white(bytes[at]) || bytes[at] == 47 { at += 1 }
                    guard at < bytes.count else { break }
                    if bytes[at] == 62 { at += 1; finished = true; break }
                    let keyStart = at
                    while at < bytes.count, !white(bytes[at]), bytes[at] != 61, bytes[at] != 62, bytes[at] != 47 { at += 1 }
                    guard at > keyStart else { at += 1; continue }
                    let key = folded(bytes[keyStart..<at])
                    while at < bytes.count, white(bytes[at]) { at += 1 }
                    var value = ""
                    if at < bytes.count, bytes[at] == 61 {
                        at += 1
                        while at < bytes.count, white(bytes[at]) { at += 1 }
                        if at < bytes.count, bytes[at] == 34 || bytes[at] == 39 {
                            let quote = bytes[at]; at += 1
                            let lower = at
                            while at < bytes.count, bytes[at] != quote { at += 1 }
                            value = InlineDecoding.decode(Array(bytes[lower..<at]), escapes: false)
                            if at < bytes.count { at += 1 }
                        } else {
                            let lower = at
                            while at < bytes.count, !white(bytes[at]), bytes[at] != 62 { at += 1 }
                            value = InlineDecoding.decode(Array(bytes[lower..<at]), escapes: false)
                        }
                    }
                    if attributes[key] == nil { attributes[key] = value }
                }
                if finished && !closing {
                    result.append(LintHTMLElement(owner: node, name: name, attributes: attributes, range: projection.range(start, at)))
                    if protectingRawText && ["script", "style", "textarea", "title"].contains(name) { raw = name }
                }
            }
        }
        return result
    }
}
