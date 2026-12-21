import GMSetzer
import Testing

struct ThroughputEquivalenceTests {
    @Test func packedLinksPreserveEveryOptionalValue() throws {
        let values: [Int?] = [nil, Int.min, -1, 0, 1, Int.max]
        for child in values {
            for sibling in values {
                let node = Node(data: .paragraph, range: SourceRange(0, 0), firstChild: child, nextSibling: sibling)
                #expect(node.firstChild == child)
                #expect(node.nextSibling == sibling)
                #expect(node == Node(data: .paragraph, range: SourceRange(0, 0), firstChild: child, nextSibling: sibling))
            }
        }
        for invalid in [Int.min, -1, Int.max] {
            #expect(throws: DocumentError.invalidIndex(node: 1, target: invalid)) {
                try Document(source: [], nodes: [
                    Node(data: .document, range: SourceRange(0, 0), firstChild: 1),
                    Node(data: .paragraph, range: SourceRange(0, 0), firstChild: invalid),
                ])
            }
        }
    }

    @Test func coreAndExtensionCompatiblePathsAgree() throws {
        let texts = ["", "plain\n\nmore plain\n", "# Title\n\n> quote\n> again\n", "a  \nb\n", "[late]\n\n[late]: /url \"title\"\n",
                     "***a*** [*b*](url) ` x ` &amp; \\*\n", "```a&amp;b\ncode\n```\n", "- a\n  - **b**\n", "\u{FEFF}hello\r\nworld\r\n", "a\u{0}b\n\n日本語 *ä*\n"]
        var inputs = texts.map { Array($0.utf8) }
        inputs += [[0xFF, 42, 97, 42, 13, 10, 0xC0, 0, 10], Array(repeating: 91, count: 8192)]
        for bytes in inputs {
            for syntax in [false, true] {
                let core = MarkdownParser(collectSyntaxDetails: syntax).parse(bytes: bytes)
                let fallback = MarkdownParser(profile: Profile(name: "equivalent-core-grammar"), collectSyntaxDetails: syntax).parse(bytes: bytes)
                #expect(core.source == fallback.source)
                #expect(core.nodes == fallback.nodes)
                #expect(core.tokens == fallback.tokens)
                #expect(core.diagnostics == fallback.diagnostics)
                #expect(core.customLeafFallbacks == fallback.customLeafFallbacks)
                #expect(core.renderingPolicy == fallback.renderingPolicy)
                _ = try Document(source: core.source, nodes: core.nodes, diagnostics: core.diagnostics,
                                 customLeafFallbacks: core.customLeafFallbacks, tokens: core.tokens)
            }
        }
    }
}
