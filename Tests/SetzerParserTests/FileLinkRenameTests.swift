import GMSetzer
import Testing

struct FileLinkRenameTests {
    @Test func fileLinkRenamePreservesExplicitFootnoteBindingAndNestedDestinations() throws {
        let parser = FootnoteTests.parser()
        let bytes = Array("[guide](old.md) note[^n]\n\n[^n]: See [inside](old.md).\n".utf8)
        let input = LintWorkspaceDocument(key: key("a.md"), document: parser.parse(bytes: bytes))
        let result = try #require(MarkdownFileLinkRename.prepare(documents: [input], from: key("old.md"), to: key("new.md"), parser: parser).first)
        let document = parser.parse(bytes: result.source)
        #expect(Footnotes.Index(document).notes.first?.references.count == 1)
        let destinations = document.nodes.compactMap { node -> String? in
            if case .link(let destination, _) = node.data { return destination }; return nil
        }
        #expect(destinations == ["new.md", "new.md"])
        #expect(try result.fix.applying(to: bytes) == result.source)
    }
    private func key(_ path: String) -> LintDocumentKey { LintDocumentKey(path: path)! }
    private func document(_ path: String, _ text: String) -> LintWorkspaceDocument {
        .init(key: key(path), document: MarkdownParser(collectSyntaxDetails: true).parse(text))
    }
    @Test func inlineImagesAndReferencesKeepLabelsTitlesAndExactEdits() throws {
        let original = "[inline](old.md?q=1#h \"Title\") ![image](/old.md)\n\n[reference][id]\n\n[id]: old.md#h\n"
        let input = document("a.md", original)
        let results = try MarkdownFileLinkRename.prepare(documents: [input], from: key("old.md"), to: key("new c.md"))
        let result = try #require(results.first)
        #expect(results.count == 1 && result.fix.edits.count == 3)
        #expect(try result.fix.applying(to: input.document.source) == result.source)
        let changed = MarkdownParser().parse(bytes: result.source)
        let destinations = changed.nodes.compactMap { node -> String? in
            switch node.data { case .link(let d, _), .image(let d, _): return d; default: return nil }
        }
        #expect(destinations == ["new%20c.md?q=1#h", "/new%20c.md", "new%20c.md#h"])
        #expect(String(decoding: result.source, as: UTF8.self).contains("[reference][id]"))
    }
    @Test func movingSourceRebasesOutgoingLinksAndPreservesOwnFragment() throws {
        let input = document("docs/a.md", "[other](../b.md#h) [self](#local)\n")
        let result = try #require(MarkdownFileLinkRename.prepare(documents: [input], from: key("docs/a.md"), to: key("nested/deep/a.md")).first)
        let changed = MarkdownParser().parse(bytes: result.source)
        #expect(changed.nodes.contains { if case .link(let d, _) = $0.data { return d == "../../b.md#h" }; return false })
        #expect(String(decoding: result.source, as: UTF8.self).contains("[self](#local)"))
    }
    @Test func collisionsOpaqueAffectedContentAndLimitsRefuseWholePlan() throws {
        let input = document("a.md", "[x](old.md)\n")
        #expect(throws: FileLinkRenameError.self) {
            try MarkdownFileLinkRename.prepare(documents: [input, document("new.md", "")], from: key("old.md"), to: key("new.md"))
        }
        #expect(throws: (any Error).self) {
            try MarkdownFileLinkRename.prepare(documents: [document("a.md", "<div>opaque</div>\n\n[x](old.md)\n")], from: key("old.md"), to: key("new.md"))
        }
        #expect(throws: FileLinkRenameError.self) {
            try MarkdownFileLinkRename.prepare(documents: [input], from: key("old.md"), to: key("new.md"), control: .init(maximumEntries: 0))
        }
        #expect(try MarkdownFileLinkRename.prepare(documents: [input], from: key("old.md"), to: key("new.md"), control: .init(maximumEntries: 1)).count == 1)
        #expect(throws: FileLinkRenameError.self) {
            try MarkdownFileLinkRename.prepare(documents: [input], from: key("old.md"), to: key("new.md"), control: .init(isCancelled: { true }))
        }
    }
}
