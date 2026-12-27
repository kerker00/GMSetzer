import GMSetzer
import Testing

@Suite struct DocumentReferenceTests {
    private func facts(_ source: String, details: Bool = true, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[DocumentReferenceOccurrence]> {
        DocumentServices(MarkdownParser(collectSyntaxDetails: details).parse(source)).references(control: control)
    }
    @Test func fullCollapsedShortcutAndImageReferencesShareNativeIdentity() throws {
        let result = facts("[Name]: /target\n\n[text][NAME] [name][] [Name] ![Name]\n")
        #expect(result.status == .complete)
        let values = try #require(result.value)
        #expect(values.count == 5 && values.filter(\.isDefinition).count == 1)
        #expect(Set(values.map(\.key)).count == 1)
        #expect(values.allSatisfy { !$0.labelRanges.isEmpty })
    }
    @Test func directAutolinksCodeAndUnresolvedTextAreNotReferences() throws {
        let result = facts("[id]: /target\n\n[text](/inline) <https://example.test> `[id]` [missing]\n")
        #expect(try #require(result.value).count == 1)
    }
    @Test func missingSyntaxDetailsAndBudgetsNeverClaimCleanFacts() {
        #expect(facts("[id]: /target\n", details: false).status == .unsupported)
        #expect(facts("[id]: /target\n", control: .init(maximumEntries: 0)).value == nil)
        #expect(facts("[id]: /target\n", control: .init(isCancelled: { true })).value == nil)
    }
    @Test func spellingRangesReferToOriginalUnicodeBytes() throws {
        let source = "> [Étiquette]: /target\r\n>\r\n> [text][ÉTIQUETTE]\r\n"
        let bytes = Array(source.utf8), values = try #require(facts(source).value)
        #expect(values.count == 2 && values[0].key == values[1].key)
        let spelling = values.map { value in value.labelRanges.flatMap { Array(bytes[$0.lowerBound..<$0.upperBound]) } }
        #expect(String(decoding: spelling[0], as: UTF8.self) == "Étiquette")
        #expect(String(decoding: spelling[1], as: UTF8.self) == "ÉTIQUETTE")
    }
}
