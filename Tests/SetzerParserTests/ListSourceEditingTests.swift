import GMSetzer
import Synchronization
import Testing

@Suite struct ListSourceEditingTests {
    private func fixture(_ text: String) throws -> ([UInt8], Int) {
        var bytes = Array(text.utf8)
        let offset = try #require(bytes.firstIndex(of: 124))
        bytes.remove(at: offset)
        return (bytes, offset)
    }
    private func check(_ input: String, _ expected: String,
                       action: (@Sendable ([UInt8], Int) throws -> MarkdownSourceEditPlan)? = nil) throws {
        let (bytes, offset) = try fixture(input), (wanted, caret) = try fixture(expected)
        let plan = try action?(bytes, offset) ?? MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset)
        let result = String(decoding: try plan.applying(to: bytes), as: UTF8.self)
        #expect(result == String(decoding: wanted, as: UTF8.self))
        #expect(plan.selection == SourceRange(caret, caret))
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
    }
    private func indent(_ bytes: [UInt8], _ offset: Int) throws -> MarkdownSourceEditPlan {
        try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: offset, action: .indent)
    }
    private func outdent(_ bytes: [UInt8], _ offset: Int) throws -> MarkdownSourceEditPlan {
        try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: offset, action: .outdent)
    }

    @Test func continuesBulletsAndOrderedMarkersWithSourceCaret() throws {
        try check("- wo|rd", "- wo\n- |rd")
        try check("+ word|", "+ word\n+ |")
        try check("9. wo|rd\r\n- outside\r\n", "9. wo\r\n10. |rd\r\n- outside\r\n")
        try check("009) word|", "009) word\n010) |")
        try check("0. word|", "0. word\n1. |")
    }
    @Test func continuesQuotesAndQuotesInsideItems() throws {
        try check("> wo|rd", "> wo\n> |rd")
        try check("> word|", "> word\n> |")
        try check(">> wo|rd", ">> wo\n> > |rd")
        try check("- > wo|rd", "- > wo\n  > |rd")
        try check("> - wo|rd", "> - wo\n> - |rd")
    }
    @Test func newTasksAreUncheckedAndOtherItemsStayExact() throws {
        try check("- [X] wo|rd\r\n- [ ] other\r\n", "- [X] wo\r\n- [ ] |rd\r\n- [ ] other\r\n")
        try check("2) [x] word|", "2) [x] word\n3) [ ] |")
    }
    @Test func emptyItemsTasksAndQuotesLeaveOnePrefix() throws {
        try check("- |", "|")
        try check("- [x] |", "|")
        try check("> |", "|")
        try check("> > |", "> |")
        try check("> - |", "> |")
        try check("- a\n- |\n- b\n", "- a\n|\n- b\n")
        try check("> a\n> |", "> a\n|")
    }
    @Test func continuationRetainsTrailingBlocksOnTheNewItem() throws {
        try check("- wo|rd\n  - child\n- next\n", "- wo\n- |rd\n  - child\n- next\n")
        try check("9. wo|rd\n   continuation\n", "9. wo\n10. |rd\n    continuation\n")
    }
    @Test func sourceSpellingUnicodeAndBOMRemainExact() throws {
        try check("\u{FEFF}- 😀&amp;| text\r\n", "\u{FEFF}- 😀&amp;\r\n- | text\r\n")
        try check("- e\u{301}|x", "- e\u{301}\n- |x")
        try check("- one\rtw|o\r", "- one\rtw\r- |o\r")
    }
    @Test func indentationMovesTheWholeItemSubtree() throws {
        try check("- a\n- |b\n", "- a\n  - |b\n", action: indent)
        try check("- a\n- |b\n  - child\n- c\n", "- a\n  - |b\n    - child\n- c\n", action: indent)
        try check("- a\n  - existing\n- |b", "- a\n  - existing\n  - |b", action: indent)
        try check("- a\n- |b\nlazy\n", "- a\n  - |b\n  lazy\n", action: indent)
    }
    @Test func indentationHonorsQuotePrefixesAndTabs() throws {
        try check("> - a\n> - |b\n", "> - a\n>   - |b\n", action: indent)
        try check("- a\n-\t|b\n\tchild\n", "- a\n  -   |b\n      child\n", action: indent)
    }
    @Test func indentationKeepsCodeAndLooseItemPayloads() throws {
        try check("- a\n- |b\n\n      code\n", "- a\n  - |b\n\n        code\n", action: indent)
        try check("- a\n\n- |b\n\n  next paragraph\n", "- a\n\n  - |b\n\n    next paragraph\n", action: indent)
    }
    @Test func outdentAdoptsFollowingItemsAndKeepsPriorOnes() throws {
        try check("- parent\n  - |a\n  - b\n- next\n", "- parent\n- |a\n  - b\n- next\n", action: outdent)
        try check("- parent\n  - a\n  - |b\n- next", "- parent\n  - a\n- |b\n- next", action: outdent)
        try check("- parent\n  1. |a\n  2. b\n- next", "- parent\n1. |a\n\n   2. b\n- next", action: outdent)
    }
    @Test func outermostOutdentIsABoundNoOp() throws {
        let (bytes, offset) = try fixture("- |word")
        let plan = try outdent(bytes, offset)
        #expect(plan.edits.isEmpty)
        #expect(try plan.applying(to: bytes) == bytes)
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
    }
    @Test func renumberRetainsDelimiterDigitWidthAndNestedMarkers() throws {
        try check("intro\n1|. word", "intro\n\n9|. word", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 9) })
        try check("intro\n|1. word", "intro\n\n|9. word", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 9) })
        try check("009) |a\n000) b\n", "001) |a\n002) b\n", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1) })
        try check("5. parent\n\n   9. |a\n   2. b\n6. next\n", "5. parent\n\n   1. |a\n   2. b\n6. next\n", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1) })
        try check("9. |a\n   continued\n2. b\n   - nested\n", "10. |a\n    continued\n11. b\n    - nested\n", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 10) })
    }
    @Test func renumberAlreadySequentialIsABoundNoOp() throws {
        let bytes = Array("001. a\n002. b\n".utf8)
        let plan = try MarkdownSourceEdit.renumberList(bytes: bytes, atUTF8Offset: 5)
        #expect(plan.edits.isEmpty)
        #expect(try plan.applying(to: bytes) == bytes)
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
    }
    @Test func orderedLimitsFailWithoutPartialChanges() throws {
        for start in [Int.min, -1, 1_000_000_000, Int.max, 999_999_999] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.renumberList(bytes: Array("1. a\n2. b".utf8), atUTF8Offset: 3, startingAt: start) }
        }
        let (bytes, offset) = try fixture("999999999. word|")
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset) }
    }
    @Test func protectedInlineBoundariesAndUnparsedMarkersRefuse() throws {
        for source in ["- **wo|rd**", "- [wo|rd](/url)", "- &am|p;", "- \\|*", "```\n- wor|d\n```", "normal wor|d", "- [| ] task"] {
            let (bytes, offset) = try fixture(source)
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset) }
        }
        let (bytes, offset) = try fixture("- word\n|")
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset) }
    }
    @Test func invalidPositionsGrammarAndResourceLimitsRefuse() throws {
        let bytes = Array("- 😀\r\n".utf8)
        for offset in [-1, 3, 7, 100] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset) }
        }
        for control in [DocumentServiceControl(maximumSourceBytes: 2), .init(maximumWork: 0), .init(maximumEntries: 0), .init(maximumVisitedNodes: 0), .init(maximumOutputBytes: 0), .init(isCancelled: { true })] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: 6, control: control) }
        }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: 6, parser: .init(profile: .gfm)) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: 2, action: .init(rawValue: "unknown")) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.continueListOrQuote(bytes: [45, 32, 255], atUTF8Offset: 2) }
    }
    @Test func nativeParagraphOwnershipWinsOverNumberLikeText() throws {
        try check("5. parent\n   9. |a\n   2. b\n6. next\n", "1. parent\n   9. |a\n   2. b\n2. next\n",
            action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1) })
        try check("- a\nlazy| line\n", "- a\nlazy\n- | line\n")
    }
    @Test func quoteOutdentAndOrderedFollowersRetainOwnership() throws {
        try check("> - parent\n>   1. |a\n>   2. b\n> - next\n", "> - parent\n> 1. |a\n> \n>    2. b\n> - next\n", action: outdent)
        let (bytes, offset) = try fixture("- - |child")
        #expect(throws: DocumentServiceIssue.self) { try outdent(bytes, offset) }
    }
    @Test func referenceBindingsAndUnrelatedBlocksStayIntact() throws {
        try check("- a\n- |[word][r]\n\n[r]: /url\n", "- a\n  - |[word][r]\n\n[r]: /url\n", action: indent)
        try check("- [a][r] |[b][r]\n\n[r]: /url\n", "- [a][r] \n- |[b][r]\n\n[r]: /url\n")
        try check("1. [x][r]\n2. |b\n\n[r]: /url\n", "5. [x][r]\n6. |b\n\n[r]: /url\n",
            action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 5) })
        try check("intro\n1. |word", "intro\n\n0. |word", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 0) })
    }
    @Test func selectedGrammarDoesNotGainTaskSyntax() throws {
        let (bytes, offset) = try fixture("- [x] wo|rd")
        let parser = MarkdownParser(profile: .commonMark, collectSyntaxDetails: true)
        let plan = try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: offset, parser: parser)
        #expect(try plan.applying(to: bytes) == Array("- [x] wo\n- rd".utf8))
        #expect(!parser.parse(bytes: try plan.applying(to: bytes)).nodes.contains { $0.kind == .taskListItem })
        try check("- [ ] |", "|")
        try check("\u{FEFF}-|", "\u{FEFF}|")
    }
    @Test func orderedIndentationAndRenumberKeepNativeListOwnership() throws {
        try check("1. a\n2. |b\n", "1. a\n\n   2. |b\n", action: indent)
        try check("> 1. a\n> 2. |b\n", "> 1. a\n> \n>    2. |b\n", action: indent)
        try check("- 1. a\n  2. |b\n", "- 1. a\n\n2. |b\n", action: outdent)
        try check("- parent\n  1. |a\n", "- parent\n\n  5. |a\n", action: { try MarkdownSourceEdit.renumberList(bytes: $0, atUTF8Offset: $1, startingAt: 5) })
    }
    @Test func missingOrInconsistentNativeFactsRefuse() throws {
        for mode in 0..<2 {
            let transform = BlockTransform("change") { document in
                let nodes = document.nodes.map { node in
                    if mode == 1, case .list(let attributes) = node.data {
                        return Node(data: .list(.init(style: .ordered(start: 42, delimiter: 46), isTight: attributes.isTight)),
                            range: node.range, firstChild: node.firstChild, nextSibling: node.nextSibling)
                    }
                    return node
                }
                return try Document(source: document.source, nodes: nodes, tokens: mode == 0 ? [] : document.tokens)
            }
            let parser = MarkdownParser(profile: .init(name: "test", extensions: [.init("test")]),
                extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [transform])], collectSyntaxDetails: true)
            let bytes = Array("1. a\n2. b".utf8)
            #expect(parser.parse(bytes: bytes).diagnostics.isEmpty)
            do {
                _ = try MarkdownSourceEdit.renumberList(bytes: bytes, atUTF8Offset: 3, parser: parser)
                Issue.record("Missing or inconsistent native marker semantics must refuse")
            } catch let issue as DocumentServiceIssue {
                #expect(issue.code == (mode == 0 ? "edit.list.missingMarker" : "edit.list.inconsistentList"))
            }
        }
    }
    @Test func reorderedNodeStorageDoesNotChangeTheEdit() throws {
        let transform = BlockTransform("reorder") { document in
            let order = [0] + Array(document.nodes.indices.dropFirst().reversed())
            var mapping = [Int](repeating: 0, count: order.count)
            for (new, old) in order.enumerated() { mapping[old] = new }
            return try Document(source: document.source, nodes: order.map { old in
                let node = document.nodes[old]
                return Node(data: node.data, range: node.range, sourceSegments: node.sourceSegments,
                    firstChild: node.firstChild.map { mapping[$0] }, nextSibling: node.nextSibling.map { mapping[$0] })
            }, tokens: document.tokens?.map { .init($0.role, range: $0.range, owner: mapping[$0.owner]) })
        }
        let parser = MarkdownParser(profile: .init(name: "test", extensions: [.init("test")]),
            extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [transform])], collectSyntaxDetails: true)
        let bytes = Array("- a\n- [word][r]\n\n[r]: /url\n".utf8)
        let plan = try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: 7, action: .indent, parser: parser)
        #expect(try plan.applying(to: bytes) == Array("- a\n  - [word][r]\n\n[r]: /url\n".utf8))
    }
    @Test func exactSourceLimitAndCancellationNeverLeakPlans() throws {
        let bytes = Array("- a\n- b".utf8)
        #expect(try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: bytes.count,
            control: .init(maximumSourceBytes: bytes.count)).edits.count == 1)
        for operation in 0..<3 {
            let total = Mutex(0)
            func run(_ control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
                switch operation {
                case 0: try MarkdownSourceEdit.continueListOrQuote(bytes: bytes, atUTF8Offset: bytes.count, control: control)
                case 1: try MarkdownSourceEdit.changeListIndentation(bytes: bytes, atUTF8Offset: bytes.count, action: .indent, control: control)
                default: try MarkdownSourceEdit.renumberList(bytes: Array("2. a\n9. b".utf8), atUTF8Offset: 3, control: control)
                }
            }
            _ = try run(.init(isCancelled: { total.withLock { $0 += 1; return false } }))
            let calls = total.withLock { $0 }
            for checkpoint in [1, calls / 2, calls - 1] {
                let count = Mutex(0)
                do {
                    _ = try run(.init(isCancelled: { count.withLock { $0 += 1; return $0 >= checkpoint } }))
                    Issue.record("Cancellation must not return an applicable plan")
                } catch let issue as DocumentServiceIssue { #expect(issue.status == .cancelled) }
            }
        }
    }
}
