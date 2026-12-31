import GMSetzer
import Testing

@Suite struct SourceEditingTests {
    @Test func headingPreservesExactSpellingAndMapsCaret() throws {
        let bytes = Array("\u{FEFF}## 😀 title ##\r\n\r\n[ref]: /a\r\n".utf8)
        let offset = 13
        let plan = try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: offset, level: 4)
        #expect(String(decoding: try plan.applying(to: bytes), as: UTF8.self) == "\u{FEFF}#### 😀 title ##\r\n\r\n[ref]: /a\r\n")
        #expect(plan.edits.count == 1)
        #expect(plan.selection == SourceRange(offset + 2, offset + 2))
    }
    @Test func fullSnapshotGuardRejectsUnrelatedChanges() throws {
        let bytes = Array("# title\n\nbody\n".utf8)
        let plan = try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 3, level: 2)
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: Array("# title\n\nBODY\n".utf8)) }
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
    }
    @Test func noOpIsValidAndStillSnapshotBound() throws {
        let bytes = Array("### title\n".utf8)
        let plan = try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 4, level: 3)
        #expect(plan.edits.isEmpty)
        #expect(try plan.applying(to: bytes) == bytes)
        #expect(plan.selection == SourceRange(4, 4))
    }
    @Test func tasksUseNativeFactsAndKeepOtherItems() throws {
        let bytes = Array("- [X] first\r\n- [ ] second 😀\r\n".utf8)
        let plan = try MarkdownSourceEdit.toggleTask(bytes: bytes, atUTF8Offset: 7)
        #expect(String(decoding: try plan.applying(to: bytes), as: UTF8.self) == "- [ ] first\r\n- [ ] second 😀\r\n")
        let original = Array("- [ ] a\n".utf8)
        let checked = try MarkdownSourceEdit.toggleTask(bytes: original, atUTF8Offset: 6).applying(to: original)
        #expect(String(decoding: checked, as: UTF8.self) == "- [x] a\n")
    }
    @Test func protectedSyntaxAndUnsupportedGrammarRefuse() {
        for s in ["```\n# code\n```\n", "Title\n=====\n", "plain text\n"] {
            #expect(throws: (any Error).self) { try MarkdownSourceEdit.headingLevel(bytes: Array(s.utf8), atUTF8Offset: 2, level: 2) }
        }
        let bytes = Array("- [ ] a\n".utf8)
        #expect(throws: (any Error).self) { try MarkdownSourceEdit.toggleTask(bytes: bytes, atUTF8Offset: 6, parser: .init(profile: .commonMark, collectSyntaxDetails: true)) }
        #expect(throws: (any Error).self) { try MarkdownSourceEdit.toggleTask(bytes: bytes, atUTF8Offset: 6, parser: .init(profile: .gfm)) }
    }
    @Test func invalidPositionsLevelsAndLimitsRefuse() {
        let bytes = Array("# 😀\r\n".utf8)
        for pos in [-1, 3, 7, 100] {
            #expect(throws: (any Error).self) { try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: pos, level: 2) }
        }
        for level in [Int.min, 0, 7, Int.max] {
            #expect(throws: (any Error).self) { try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 0, level: level) }
        }
        for control in [DocumentServiceControl(maximumSourceBytes: 1), .init(maximumWork: 0), .init(maximumEntries: 0), .init(maximumOutputBytes: 0), .init(maximumVisitedNodes: 0), .init(isCancelled: { true })] {
            #expect(throws: (any Error).self) { try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 0, level: 2, control: control) }
        }
        #expect(throws: (any Error).self) { try MarkdownSourceEdit.headingLevel(bytes: [35, 32, 255], atUTF8Offset: 0, level: 2) }
    }
    @Test func nestedContainersKeepTheirPrefixes() throws {
        for (s, expected) in [("> ## title\n", "> ### title\n"), ("- ## title\n", "- ### title\n")] {
            let bytes = Array(s.utf8)
            let plan = try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 6, level: 3)
            #expect(String(decoding: try plan.applying(to: bytes), as: UTF8.self) == expected)
        }
    }
    @Test func exactSourceOutputAndVisitBounds() throws {
        let bytes = Array("# a\n".utf8)
        let exact = DocumentServiceControl(maximumSourceBytes: 4, maximumVisitedNodes: 6,
            maximumEntries: 1, maximumOutputBytes: 5, maximumWork: 100)
        #expect(try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 2, level: 2, control: exact).applying(to: bytes) == Array("## a\n".utf8))
        for control in [DocumentServiceControl(maximumSourceBytes: 3), .init(maximumVisitedNodes: 5), .init(maximumOutputBytes: 4)] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 2, level: 2, control: control) }
        }
        #expect(try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: 2, level: 1, control: .init(maximumEntries: 0)).edits.isEmpty)
    }
    @Test func allHeadingLevelsPreserveInlineBindingsAndUnrelatedSource() throws {
        for old in 1...6 {
            for new in 1...6 {
                let content = " 😀 **bold** [link][r] ###\r\n\r\n[r]: /a \"title\"\r\n"
                let bytes = Array((String(repeating: "#", count: old) + content).utf8)
                let plan = try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: old + 1, level: new)
                #expect(try plan.applying(to: bytes) == Array((String(repeating: "#", count: new) + content).utf8))
            }
        }
    }

    @Test func caretAtUnterminatedEndIsAdmittedButNextEmptyLineIsNot() throws {
        let heading = Array("# 😀".utf8)
        let plan = try MarkdownSourceEdit.headingLevel(bytes: heading, atUTF8Offset: heading.count, level: 2)
        #expect(try plan.applying(to: heading) == Array("## 😀".utf8))
        #expect(plan.selection == SourceRange(heading.count + 1, heading.count + 1))
        let task = Array("- [ ] a".utf8)
        #expect(try MarkdownSourceEdit.toggleTask(bytes: task, atUTF8Offset: task.count).applying(to: task) == Array("- [x] a".utf8))
        for source in ["# title\n", "# title\r\n"] {
            let bytes = Array(source.utf8)
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.headingLevel(bytes: bytes, atUTF8Offset: bytes.count, level: 2) }
        }
    }

}
