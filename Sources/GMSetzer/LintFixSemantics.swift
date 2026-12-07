import SetzerSyntax

/// Conservative safe-round guard. Inline ASCII whitespace collapses in prose;
/// code, HTML, destinations, source-spelled definitions and opaque payloads stay
/// exact. Coordinates/tokens are intentionally outside semantic comparison.
enum LintFixSemantics {
    private struct Entry: Equatable {
        let data: NodeData?
        let exact: [[UInt8]]
        let closing: Bool
    }
    static func equal(_ left: Document, _ right: Document) -> Bool {
        left.renderingPolicy == right.renderingPolicy && entries(left) == entries(right)
    }
    private static func entries(_ document: Document) -> [Entry] {
        var starts: Set<Int> = [], ends: Set<Int> = []
        func boundary(_ root: Int, first: Bool) -> Int? {
            var current = first ? document.children(of: root).first : document.children(of: root).last
            while let index = current {
                let node = document.nodes[index]
                if node.kind == .text { return index }
                guard [.emphasis, .strong, .strikethrough, .link].contains(node.kind) else { return nil }
                current = first ? document.children(of: index).first : document.children(of: index).last
            }
            return nil
        }
        for (index, node) in document.nodes.enumerated() where [.paragraph, .heading, .tableCell].contains(node.kind) {
            if let value = boundary(index, first: true) { starts.insert(value) }
            if let value = boundary(index, first: false) { ends.insert(value) }
        }
        var result: [Entry] = [], pending = [(0, false)]
        while let (index, closing) = pending.popLast() {
            let node = document.nodes[index]
            let kind = Array(node.kind.name.utf8)
            if closing { result.append(.init(data: nil, exact: [kind], closing: true)); continue }
            var data = node.data, exact: [[UInt8]] = [kind]
            switch data {
            case .text(let text):
                var bytes: [UInt8] = [], space = false
                for byte in text.utf8 {
                    if [UInt8(32), 9, 10, 13].contains(byte) { if !space { bytes.append(32) }; space = true }
                    else { bytes.append(byte); space = false }
                }
                if starts.contains(index), bytes.first == 32 { bytes.removeFirst() }
                if ends.contains(index), bytes.last == 32 { bytes.removeLast() }
                if bytes.isEmpty { continue }
                data = .text(String(decoding: bytes, as: UTF8.self)); exact.append(bytes)
            case .code(let text), .htmlInline(let text): exact.append(Array(text.utf8))
            case .codeBlock(let info, let literal): exact.append(Array((info ?? "").utf8)); exact.append(Array(literal.utf8))
            case .link(let destination, let title), .image(let destination, let title): exact.append(Array(destination.utf8)); exact.append(Array((title ?? "").utf8))
            case .referenceDefinition(let definition): exact += [Array(definition.rawLabel.utf8), Array(definition.rawDestination.utf8), Array((definition.rawTitle ?? "").utf8)]
            case .htmlBlock(let block): exact.append(Array(block.literal.utf8))
            case .custom(_, _, let attributes):
                var values = [SyntaxValue.object(attributes)]
                while let value = values.popLast() {
                    switch value {
                    case .string(let text): exact.append(Array(text.utf8))
                    case .array(let array): values.append(contentsOf: array.reversed())
                    case .object(let object):
                        for key in object.keys.sorted(by: { $0.utf8.lexicographicallyPrecedes($1.utf8) }) { exact.append(Array(key.utf8)); values.append(object[key]!) }
                    default: break
                    }
                }
                let ranges = node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
                for range in ranges { exact.append(Array(document.source[range.lowerBound..<range.upperBound])) }
                exact.append(Array((document.customLeafFallbacks[index] ?? "").utf8))
            default: break
            }
            result.append(.init(data: data, exact: exact, closing: false))
            if node.kind != .text {
                pending.append((index, true))
                pending.append(contentsOf: document.children(of: index).reversed().map { ($0, false) })
            }
        }
        return result
    }
}
