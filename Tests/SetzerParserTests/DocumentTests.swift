import GMSetzer
import SetzerSyntax
import Testing

struct DocumentTests {
    private func linkedDocument() throws -> Document {
        try Document(source: Array("a b".utf8), nodes: [
            Node(data: .document, range: SourceRange(0, 3), firstChild: 3),
            Node(data: .text("b"), range: SourceRange(2, 3)),
            Node(data: .text("a"), range: SourceRange(0, 1), nextSibling: 1),
            Node(data: .paragraph, range: SourceRange(0, 3), firstChild: 2),
        ])
    }

    @Test func childrenFollowLinksRatherThanStorageOrder() throws {
        let document = try linkedDocument()
        #expect(document.children(of: 0) == [3])
        #expect(document.children(of: 3) == [2, 1])
        #expect(document.children(of: 2).isEmpty)
    }

    @Test func scratchReuseClearsLeavesAndPreservesOwnedResults() throws {
        let document = try linkedDocument()
        var scratch = [99, 98, 97]
        document.children(of: 3, into: &scratch)
        #expect(scratch == [2, 1])
        let previous = scratch
        document.children(of: 1, into: &scratch)
        #expect(scratch.isEmpty)
        #expect(previous == [2, 1])
        document.children(of: 0, into: &scratch)
        #expect(scratch == [3])
    }

    @Test func everyDocumentHasARootCoveringTheSource() {
        let document = MarkdownParser().parse("# Title\n")
        #expect(document.root.kind == .document)
        #expect(document.root.range == SourceRange(0, 8))
        #expect(document.children(of: 0) == [1])
        #expect(document.nodes[1].data == .heading(level: 1))
        #expect(document.nodes[2].data == .text("Title"))
    }
}
