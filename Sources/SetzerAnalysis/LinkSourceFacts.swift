import SetzerSyntax

/// Source components of already parsed media/definitions. This only locates
/// their spelling; it never recognises a new link or resolves a destination.
struct LintLinkSource: Sendable {
    let node: Int
    let projection: LintProjection
    let style: String
    let label: Range<Int>?
    let reference: Range<Int>?
    let destination: Range<Int>?
    let title: Range<Int>?
    let titleMarker: UInt8?

    func range(_ part: Range<Int>) -> SourceRange { projection.range(part.lowerBound, part.upperBound) }
    func text(_ part: Range<Int>) -> String { String(decoding: projection.bytes[part], as: UTF8.self) }
    func direct(_ part: Range<Int>) -> Bool { range(part).count == part.count }

    init(_ facts: RecommendedFacts, node index: Int, definition: Bool = false) {
        node = index
        let projection = LintProjection(facts.document, node: index), bytes = projection.bytes
        self.projection = projection
        var start = 0
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { start = 3 }
        if definition { while start < bytes.count, Self.white(bytes[start]) { start += 1 } }
        else if start < bytes.count, bytes[start] == 33 { start += 1 }
        var label: Range<Int>?, reference: Range<Int>?, destination: Range<Int>?, title: Range<Int>?, marker: UInt8?
        var style = "bare"
        if !definition, bytes.first == 60, bytes.last == 62 {
            style = "autolink"; destination = 1..<(bytes.count - 1)
        } else if start < bytes.count, bytes[start] == 91 {
            // Parsed code/HTML/custom children protect brackets in their payloads.
            var protected: [Int: Int] = [:], pending = facts.document.children(of: index)
            while let child = pending.popLast() {
                let value = facts.document.nodes[child]
                if value.kind == .code || value.kind == .htmlInline || value.data.isCustomLinkPayload {
                    if let lower = projection.logical(value.range.lowerBound), let upper = projection.logical(value.range.upperBound) { protected[lower] = upper }
                } else { pending.append(contentsOf: facts.document.children(of: child)) }
            }
            var at = start + 1, depth = 1
            while at < bytes.count {
                if let end = protected[at], end > at { at = end; continue }
                if bytes[at] == 92, at + 1 < bytes.count, InlineDecoding.punctuation(bytes[at + 1]) { at += 2; continue }
                if bytes[at] == 91 { depth += 1 }
                if bytes[at] == 93 { depth -= 1; if depth == 0 { break } }
                at += 1
            }
            if at < bytes.count {
                label = (start + 1)..<at
                at += 1
                if definition, at < bytes.count, bytes[at] == 58 {
                    style = "definition"; at += 1
                    (destination, title, marker) = Self.components(bytes, at: at)
                } else if at < bytes.count, bytes[at] == 40 {
                    style = "inline"
                    (destination, title, marker) = Self.components(Array(bytes.dropLast()), at: at + 1)
                } else {
                    while at < bytes.count, Self.white(bytes[at]) { at += 1 }
                    if at < bytes.count, bytes[at] == 91, bytes.last == 93 {
                        reference = (at + 1)..<(bytes.count - 1)
                        style = reference!.isEmpty ? "collapsed" : "full"
                    } else { style = "shortcut" }
                }
            }
        } else if !definition, !bytes.isEmpty { destination = 0..<bytes.count }
        self.style = style; self.label = label; self.reference = reference
        self.destination = destination; self.title = title; titleMarker = marker
    }

    static func white(_ byte: UInt8) -> Bool { byte == 32 || byte == 9 || byte == 10 || byte == 13 }

    private static func components(_ bytes: [UInt8], at first: Int) -> (Range<Int>?, Range<Int>?, UInt8?) {
        var at = first
        while at < bytes.count, white(bytes[at]) { at += 1 }
        let angle = at < bytes.count && bytes[at] == 60
        if angle { at += 1 }
        let start = at
        var depth = 0
        while at < bytes.count {
            if bytes[at] == 92, at + 1 < bytes.count, InlineDecoding.punctuation(bytes[at + 1]) { at += 2; continue }
            if angle { if bytes[at] == 62 { break } }
            else {
                if white(bytes[at]) { break }
                if bytes[at] == 40 { depth += 1 }
                if bytes[at] == 41 { if depth == 0 { break }; depth -= 1 }
            }
            at += 1
        }
        let destination = start..<at
        if angle, at < bytes.count { at += 1 }
        while at < bytes.count, white(bytes[at]) { at += 1 }
        guard at < bytes.count, [UInt8(34), 39, 40].contains(bytes[at]) else { return (destination, nil, nil) }
        let marker = bytes[at], close: UInt8 = marker == 40 ? 41 : marker
        var end = bytes.count
        while end > at, white(bytes[end - 1]) { end -= 1 }
        guard end > at + 1, bytes[end - 1] == close else { return (destination, nil, nil) }
        return (destination, (at + 1)..<(end - 1), marker)
    }
}

private extension NodeData {
    var isCustomLinkPayload: Bool { if case .custom = self { true } else { false } }
}

struct LintLinkFacts: Sendable {
    let media: [LintLinkSource]
    let definitions: [LintLinkSource]
    init(_ facts: RecommendedFacts) {
        media = (facts.nodes(.link) + facts.nodes(.image)).sorted { facts.document.nodeRange(at: $0).lowerBound < facts.document.nodeRange(at: $1).lowerBound }
            .map { LintLinkSource(facts, node: $0) }
        definitions = facts.nodes(.referenceDefinition).sorted { facts.document.nodeRange(at: $0).lowerBound < facts.document.nodeRange(at: $1).lowerBound }
            .map { LintLinkSource(facts, node: $0, definition: true) }
    }
}
