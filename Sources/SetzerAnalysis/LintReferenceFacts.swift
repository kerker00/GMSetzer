import SetzerSyntax

/// Lexical reference candidates over already parsed, eligible inline source.
/// This does not invoke a parser or change the tree's interpretation.
struct LintReferenceFacts: Sendable {
    struct Definition: Sendable {
        let node: Int
        let label: ReferenceLabel
        let spelling: String
        let duplicate: Bool
    }
    struct Candidate: Sendable {
        let label: ReferenceLabel
        let spelling: String
        let range: SourceRange
        let shortcut: Bool
        let footnote: Bool
    }
    let definitions: [Definition]
    let used: Set<ReferenceLabel>
    let candidates: [Candidate]
    let footnotes: Set<ReferenceLabel>

    init(_ facts: RecommendedFacts, markdownlint: Bool = false) {
        func label(_ text: String) -> ReferenceLabel { InlineDecoding.label(text, caseFolding: !markdownlint) }
        let document = facts.document
        var definitions: [Definition] = [], known = Set<ReferenceLabel>(), used = Set<ReferenceLabel>()
        var candidates: [Candidate] = [], footnotes = Set<ReferenceLabel>()
        for node in facts.nodes(.referenceDefinition) {
            guard case .referenceDefinition(let value) = document.nodes[node].data else { continue }
            let key = label(value.rawLabel)
            definitions.append(Definition(node: node, label: key, spelling: value.rawLabel,
                                          duplicate: !known.insert(key).inserted))
        }
        for node in facts.nodes(NodeKind("footnotes.definition")) {
            if case .custom(_, _, let attributes) = document.nodes[node].data, case .string(let spelling) = attributes["label"] {
                footnotes.insert(label(spelling))
            }
        }
        let groups = facts.nodes(.paragraph) + facts.nodes(.heading) + facts.nodes(.tableCell)
        var pending: [Int] = []
        for group in groups {
            let node = document.nodes[group]
            let segments = node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
            guard segments.contains(where: { document.source[$0.lowerBound..<$0.upperBound].contains(91) }) else { continue }
            let projection = LintProjection(document, node: group), bytes = projection.bytes
            var protected: [Int: Int] = [:], resolved: [Int: Int] = [:]
            pending.removeAll(keepingCapacity: true)
            var nextChild = document.nodes[group].firstChild
            while let child = nextChild {
                pending.append(child); nextChild = document.nodes[child].nextSibling
            }
            while let child = pending.popLast() {
                let value = document.nodes[child]
                guard let start = projection.logical(value.range.lowerBound),
                      let end = projection.logical(value.range.upperBound) else { continue }
                switch value.data {
                case .code, .htmlInline, .custom:
                    protected[start] = max(protected[start] ?? start, end)
                    continue
                case .link, .image:
                    resolved[start] = max(resolved[start] ?? start, end)
                    if !known.isEmpty, value.range.count > 0, document.source[value.range.upperBound - 1] == 93,
                       let spelling = Self.resolvedLabel(LintProjection(document, node: child).bytes) {
                        let key = label(spelling)
                        if markdownlint && !known.contains(key) { resolved[start] = nil }
                        else { used.insert(key) }
                    }
                default: break
                }
                // Push in sibling order to retain the original last-child-first
                // walk, including reference images inside outer inline links.
                var nextChild = value.firstChild
                while let descendant = nextChild {
                    pending.append(descendant); nextChild = document.nodes[descendant].nextSibling
                }
            }
            // Preserve protection's precedence at equal starts. The scan only
            // moves forward, so visit sorted starts instead of hashing every
            // byte; starts jumped over by an outer range remain ignored.
            var skips = resolved
            for (start, end) in protected { skips[start] = end }
            let orderedSkips = skips.sorted { $0.key < $1.key }
            var skipIndex = 0
            struct Opening { let offset: Int; var nested = false }
            var stack: [Opening] = [], offset = 0
            while offset < bytes.count {
                while skipIndex < orderedSkips.count, orderedSkips[skipIndex].key < offset { skipIndex += 1 }
                if skipIndex < orderedSkips.count, orderedSkips[skipIndex].key == offset {
                    let end = orderedSkips[skipIndex].value
                    skipIndex += 1
                    if end > offset { offset = end; continue }
                }
                let byte = bytes[offset]
                if byte == 92, offset + 1 < bytes.count, InlineDecoding.punctuation(bytes[offset + 1]) {
                    offset += 2; continue
                }
                if byte == 91 {
                    if !stack.isEmpty { stack[stack.count - 1].nested = true }
                    stack.append(Opening(offset: offset))
                } else if byte == 93, let opening = stack.popLast() {
                    // A label has at most 999 scalars (3996 UTF-8 bytes).
                    // Full-reference display text is unbounded, so avoid
                    // materialising every nested bracket prefix as a String.
                    let bounded = offset - opening.offset - 1 <= 3996
                    let raw = bounded ? String(decoding: bytes[(opening.offset + 1)..<offset], as: UTF8.self) : ""
                    let isFootnote = facts.context.extensions.contains("footnotes") && raw.hasPrefix("^") && raw.utf8.count > 1
                        && !raw.utf8.contains(where: { [UInt8(32), 9, 10, 13].contains($0) })
                    var next = offset + 1
                    while next < bytes.count, [UInt8(32), 9, 10, 13].contains(bytes[next]) { next += 1 }
                    var explicit: (end: Int, text: String)?
                    if next < bytes.count, bytes[next] == 91 { explicit = Self.label(bytes, at: next) }
                    let spelling = explicit.map { $0.text.isEmpty ? raw : $0.text } ?? raw
                    let key = label(isFootnote ? String(raw.dropFirst()) : spelling)
                    let shortcut = explicit == nil
                    if explicit?.text.isEmpty == false || (bounded && raw.unicodeScalars.count <= 999),
                       !opening.nested || explicit?.text.isEmpty == false,
                       next == bytes.count || bytes[next] != 40 {
                        let end = explicit?.end ?? offset + 1
                        if isFootnote || !known.contains(key) {
                            candidates.append(Candidate(label: key, spelling: isFootnote ? String(raw.dropFirst()) : spelling,
                                range: projection.range(opening.offset, end), shortcut: shortcut, footnote: isFootnote))
                        } else { used.insert(key) }
                        if explicit != nil { offset = end; continue }
                    }
                }
                offset += 1
            }
        }
        self.definitions = definitions; self.used = used; self.candidates = candidates; self.footnotes = footnotes
    }

    private static func label(_ bytes: [UInt8], at start: Int) -> (end: Int, text: String)? {
        var offset = start + 1
        while offset < bytes.count, offset - start <= 3998 {
            if bytes[offset] == 92, offset + 1 < bytes.count, InlineDecoding.punctuation(bytes[offset + 1]) {
                offset += 2; continue
            }
            if bytes[offset] == 91 { return nil }
            if bytes[offset] == 93 {
                let value = String(decoding: bytes[(start + 1)..<offset], as: UTF8.self)
                return value.unicodeScalars.count <= 999 ? (offset + 1, value) : nil
            }
            offset += 1
        }
        return nil
    }

    private static func resolvedLabel(_ bytes: [UInt8]) -> String? {
        guard bytes.last == 93 else { return nil }
        let first = bytes.first == 33 ? 1 : 0
        guard first < bytes.count, bytes[first] == 91 else { return nil }
        var openings: [Int] = [], offset = first
        while offset < bytes.count {
            if bytes[offset] == 92, offset + 1 < bytes.count { offset += 2; continue }
            if bytes[offset] == 91 { openings.append(offset) }
            offset += 1
        }
        guard let last = openings.last else { return nil }
        if last > first {
            var before = last
            while before > first, [UInt8(32), 9, 10, 13].contains(bytes[before - 1]) { before -= 1 }
            if bytes[before - 1] == 93 {
                let explicit = String(decoding: bytes[(last + 1)..<(bytes.count - 1)], as: UTF8.self)
                return explicit.isEmpty ? String(decoding: bytes[(first + 1)..<(before - 1)], as: UTF8.self) : explicit
            }
        }
        return String(decoding: bytes[(first + 1)..<(bytes.count - 1)], as: UTF8.self)
    }
}
