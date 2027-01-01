import GMSetzer
import Testing

@Suite struct ListKeyboardReviewTests {
    enum Action { case enter, indent, outdent, renumber }
    private func fixture(_ text: String) throws -> ([UInt8], Int) {
        var bytes = Array(text.utf8)
        let caret = try #require(bytes.firstIndex(of: 124))
        bytes.remove(at: caret)
        return (bytes, caret)
    }
    private func run(_ bytes: [UInt8], _ caret: Int, _ action: Action) throws -> MarkdownSourceEditPlan {
        switch action {
        case .enter: try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: caret)
        case .indent: try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: caret, action: .indent)
        case .outdent: try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: caret, action: .outdent)
        case .renumber: try MarkdownSourceEdit.renumberList(bytes: bytes, atUTF8Offset: caret)
        }
    }
    private func codePayloads(_ source: [UInt8]) -> [[UInt8]] {
        MarkdownParser(profile: .gfm).parse(bytes: source).nodes.compactMap {
            if case .codeBlock(_, let literal) = $0.data { return Array(literal.utf8) }
            return nil
        }
    }
    private func check(_ input: String, _ expected: String, _ action: Action = .enter) throws {
        let (bytes, caret) = try fixture(input), (wanted, resultCaret) = try fixture(expected)
        do {
            let plan = try run(bytes, caret, action)
            let actual = String(decoding: try plan.applying(to: bytes), as: UTF8.self)
            #expect(actual == String(decoding: wanted, as: UTF8.self), "Input: \(input.debugDescription)")
            #expect(plan.selection == SourceRange(resultCaret, resultCaret), "Input: \(input.debugDescription)")
            #expect(codePayloads(bytes) == codePayloads(try plan.applying(to: bytes)))
            #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
        } catch let issue as DocumentServiceIssue {
            Issue.record("Unexpected \(issue.code) for \(input.debugDescription)")
        }
    }
    @Test func renumberDoesNotInventLeadingZeros() throws {
        try check("8. |a\n9. b\n10. c", "1. |a\n2. b\n3. c", .renumber)
        try check("08. |a\n09. b\n010. c", "01. |a\n02. b\n003. c", .renumber)
    }
    @Test func lineStartChoosesTheChildItem() throws {
        try check("- before\n- parent\n  - first\n|  - second", "- before\n- parent\n  - first\n|    - second", .indent)
    }
    @Test func enterAtContinuationStartDoesNotLeaveABlankLine() throws {
        try check("- first\n  |second", "- first\n- |second")
        try check("- first\r\n  |second\r\n", "- first\r\n- |second\r\n")
    }
    @Test func continuationUsesTheNativeMarkerGap() throws {
        try check("-     code\n  text|", "-     code\n  text\n- |")
    }
    @Test func enterThenIndentAnEmptyItem() throws {
        let original = Array("- a".utf8)
        let enter = try run(original, original.count, .enter)
        let bytes = try enter.applying(to: original)
        let indent = try run(bytes, enter.selection.lowerBound, .indent)
        #expect(try indent.applying(to: bytes) == Array("- a\n\n  - ".utf8))
        #expect(indent.selection.lowerBound == "- a\n\n  - ".utf8.count)
    }
    @Test(arguments: [("> one|\n> two", "> one\n> |\n> two"),
                      ("> one\n> |two", "> one\n> \n> |two")])
    func quoteEnterAtExistingLineBoundaries(_ value: (String, String)) throws {
        try check(value.0, value.1)
    }
    @Test func repeatedEnterLeavesTheListThenTheQuote() throws {
        var bytes = Array("> - a".utf8), caret = bytes.count
        for expected in ["> - a\n> - ", "> - a\n> ", "> - a\n"] {
            let plan = try run(bytes, caret, .enter)
            bytes = try plan.applying(to: bytes); caret = plan.selection.lowerBound
            #expect(bytes == Array(expected.utf8))
            #expect(caret == bytes.count)
        }
    }
    @Test func trailingLiteralBackslashAndChildListSurviveEnter() throws {
        try check("- foo\\| bar\n  - child", "- foo\\\n- | bar\n   - child")
    }
    @Test func outdentKeepsLazyContinuationOwnership() throws {
        try check("- parent\n  - |child\nlazy", "- parent\n- |child\nlazy", .outdent)
        try check("> - parent\r\n>   - |child\r\n> lazy", "> - parent\r\n> - |child\r\n> lazy", .outdent)
    }
    @Test func compactQuotePrefixesSupportIndentation() throws {
        try check(">- a\n>- |b", ">- a\n>   - |b", .indent)
        try check(">>- a\n>>- |b", ">>- a\n>>   - |b", .indent)
    }
    @Test func movingItemsPreservesTabCodePayloads() throws {
        try check("- a\n- |b\n\n  \t\tcode", "- a\n  - |b\n\n          code", .indent)
        try check("- a\n- |b\n\n  \t\t\tcode", "- a\n  - |b\n\n          \tcode", .indent)
        try check("- parent\n  - |b\n\n    \t\t\tcode", "- parent\n- |b\n\n      \t\tcode", .outdent)
        try check("- a\n- |b\n  ```\n  \tcode\n  ```", "- a\n  - |b\n    ```\n    \tcode\n    ```", .indent)
        let bytes = Array("- a\n- \t\t\tcode".utf8)
        let plan = try run(bytes, 6, .indent)
        let result = try plan.applying(to: bytes)
        #expect(codePayloads(bytes) == codePayloads(result))
        #expect(MarkdownParser(profile: .gfm).parse(bytes: result).nodes.filter { $0.kind == .list }.count == 2)
    }
    @Test func defaultBudgetsAdmitSixThousandOrderedItems() throws {
        let bytes = Array((2...6001).map { "\($0). item\n" }.joined().utf8)
        let plan = try MarkdownSourceEdit.renumberList(bytes: bytes, atUTF8Offset: 3)
        let expected = Array((1...6000).map { "\($0). item\n" }.joined().utf8)
        #expect(try plan.applying(to: bytes) == expected)
    }
}
