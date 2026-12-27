import GMSetzer
import Testing

@Suite struct ReferenceRenameTests {
    private let parser = MarkdownParser(collectSyntaxDetails: true)
    @Test func explicitCollapsedShortcutAndImagesPreserveVisibleLabels() throws {
        let source = "[old]: /target\n\n[text][old] [old][] [old] ![old]\n"
        let result = try MarkdownReferenceRename.prepare(bytes: Array(source.utf8), atUTF8Offset: 2, newName: "new", parser: parser)
        #expect(String(decoding: result.source, as: UTF8.self) == "[new]: /target\n\n[text][new] [old][new] [old][new] ![old][new]\n")
        #expect(try result.fix.applying(to: Array(source.utf8)) == result.source)
    }
    @Test func collisionsAmbiguityAndNewlyBoundLiteralReferencesRefuse() {
        for source in ["[old]: /one\n[new]: /two\n\n[old]\n", "[old]: /one\n[OLD]: /two\n\n[old]\n", "[old]: /one\n\n[old] [new]\n"] {
            #expect(throws: (any Error).self) { try MarkdownReferenceRename.prepare(bytes: Array(source.utf8), atUTF8Offset: 2, newName: "new", parser: parser) }
        }
    }
    @Test func invalidNamesMissingDetailsAndCancellationRefuse() {
        let bytes = Array("[old]: /target\n\n[old]\n".utf8)
        for name in ["", " ", "bad]name", "bad\nname", "bad\\name"] {
            #expect(throws: (any Error).self) { try MarkdownReferenceRename.prepare(bytes: bytes, atUTF8Offset: 2, newName: name, parser: parser) }
        }
        #expect(throws: (any Error).self) { try MarkdownReferenceRename.prepare(bytes: bytes, atUTF8Offset: 2, newName: "new", parser: .init()) }
        #expect(throws: (any Error).self) { try MarkdownReferenceRename.prepare(bytes: bytes, atUTF8Offset: 2, newName: "new", parser: parser, control: .init(isCancelled: { true })) }
    }
}
