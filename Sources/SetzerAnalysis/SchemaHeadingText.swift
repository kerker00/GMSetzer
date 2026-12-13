import SetzerSyntax

/// Same semantic text as Document.plainText, with a shared output-byte bound.
/// A sibling stack keeps traversal storage proportional to depth, not width.
enum SchemaHeadingText {
    static func project(_ document: Document, at root: Int, remainingBytes: inout Int,
                        isCancelled: @Sendable () -> Bool) throws -> String {
        var output = "", current: Int? = root, siblings: [Int] = []
        while let index = current {
            guard !isCancelled() else { throw LintStop.cancelled }
            let node = document.nodes[index]
            let fragment: String?
            switch node.data {
            case .text(let text), .code(let text): fragment = text
            case .softBreak, .hardBreak: fragment = " "
            case .htmlInline, .htmlBlock, .custom: fragment = nil
            default:
                if let child = node.firstChild {
                    if index != root, let sibling = node.nextSibling { siblings.append(sibling) }
                    current = child
                    continue
                }
                fragment = nil
            }
            if let fragment {
                let count = fragment.utf8.count
                guard count <= remainingBytes else {
                    throw LintUnsupportedSyntax(.schemaValidationStopped,
                        arguments: ["status": .string(LintDataIssueCode.limitExceeded.rawValue)])
                }
                remainingBytes -= count
                output += fragment
            }
            current = index == root ? nil : node.nextSibling ?? siblings.popLast()
        }
        return output
    }
}
