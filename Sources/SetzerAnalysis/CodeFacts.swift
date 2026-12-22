import SetzerSyntax

struct LintCodeBlock: Sendable {
    let node: Int
    let opening: SourceRange?
    let closing: SourceRange?
    let info: String
    let first: LintLine
    let last: LintLine
    let content: [SourceRange]
    var fenced: Bool { opening != nil }
}

/// Shared source-spelling facts. Body segments distinguish a projected fence
/// from indented code whose first literal line happens to contain backticks,
/// including partly consumed tabs. No syntax-token collection is required.
struct LintCodeFacts: Sendable {
    let blocks: [LintCodeBlock]
    let foreignInfo: Bool

    init(_ facts: RecommendedFacts, markdownlint: Bool = false) {
        let source = facts.document.source
        var blocks: [LintCodeBlock] = [], foreign = false
        let code = facts.nodes(.codeBlock), math = markdownlint ? facts.nodes(NodeKind("math.block")) : []
        var ordered = code
        if !math.isEmpty {
            ordered = []; ordered.reserveCapacity(code.count + math.count)
            var a = 0, b = 0
            while a < code.count || b < math.count {
                if b == math.count || (a < code.count && facts.document.nodes[code[a]].range.lowerBound < facts.document.nodes[math[b]].range.lowerBound) {
                    ordered.append(code[a]); a += 1
                } else { ordered.append(math[b]); b += 1 }
            }
        }
        for index in ordered {
            let node = facts.document.nodes[index]
            let first = facts.line(containing: node.range.lowerBound)
            let last = facts.line(containing: max(node.range.lowerBound, node.range.upperBound - 1))
            var start = node.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : node.range.lowerBound
            while start < first.end, HeadingATX.space(source[start]) { start += 1 }
            var opening: SourceRange?, closing: SourceRange?
            let bodyAfterOpening = node.sourceSegments.first.map { $0.lowerBound >= first.next } ?? true
            if start < first.end, bodyAfterOpening, source[start] == 96 || source[start] == 126 {
                var end = start
                while end < first.end, source[end] == source[start] { end += 1 }
                if end - start >= 3 { opening = SourceRange(start, end) }
            }
            if let opening, last.start > first.start,
               node.sourceSegments.last.map({ $0.upperBound <= last.start }) ?? true {
                var end = last.end
                while end > last.start, HeadingATX.space(source[end - 1]) { end -= 1 }
                var from = end
                while from > last.start, source[from - 1] == source[opening.lowerBound] { from -= 1 }
                if end - from >= opening.count,
                   source[last.start..<from].allSatisfy({ HeadingATX.space($0) || $0 == 62 }) {
                    closing = SourceRange(from, end)
                }
            }
            let info: String
            if case .codeBlock(let value, _) = node.data { info = value ?? "" }
            else if let opening { info = facts.sourceText(SourceRange(opening.upperBound, first.end)).split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ") }
            else { continue }
            if opening != nil, info.hasPrefix("{"), info.hasSuffix("}") { foreign = true }
            let content = node.sourceSegments.map { range in
                var end = range.upperBound
                while end > range.lowerBound, source[end - 1] == 10 || source[end - 1] == 13 { end -= 1 }
                return SourceRange(range.lowerBound, end)
            }
            blocks.append(LintCodeBlock(node: index, opening: opening, closing: closing, info: info,
                                        first: first, last: last, content: content))
        }
        self.blocks = blocks; foreignInfo = foreign
    }
}
