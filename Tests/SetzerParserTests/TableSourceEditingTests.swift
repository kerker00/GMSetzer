import GMSetzer
import Synchronization
import Testing

@Suite struct TableSourceEditingTests {
    private let basic = "| a | b |\n| --- | --- |\n| c | d |\n| e | f |\n"
    private func offset(_ source: String, _ text: String) throws -> Int {
        let bytes = Array(source.utf8), pattern = Array(text.utf8)
        return try #require(bytes.indices.first { bytes[$0...].starts(with: pattern) })
    }
    private func apply(_ text: String, _ needle: String, _ action: MarkdownTableEditAction) throws -> (String, MarkdownSourceEditPlan) {
        let bytes = Array(text.utf8)
        let plan = try MarkdownSourceEdit.editTable(bytes: bytes, atUTF8Offset: offset(text, needle), action: action)
        #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
        return (String(decoding: try plan.applying(to: bytes), as: UTF8.self), plan)
    }
    private func grid(_ source: String) throws -> MarkdownTableGrid {
        try MarkdownSourceEdit.tableGrid(bytes: Array(source.utf8), atUTF8Offset: 0)
    }
    private func texts(_ source: String) -> [[String]] {
        let doc = MarkdownParser(profile: .gfm).parse(source)
        return doc.nodes.indices.filter { doc.nodes[$0].kind == .tableRow }.map { row in
            doc.children(of: row).map { cell in
                doc.children(of: cell).map { i in if case .text(let s) = doc.nodes[i].data { return s }; return "?" }.joined()
            }
        }
    }
    @Test func nativeGridIncludesMissingAndHiddenCells() throws {
        let source = "| a | b |\n| --- | :---: |\n| short |\n| c | d | hidden |\n"
        let g = try grid(source)
        #expect(g.columnCount == 2 && g.rows.count == 3)
        #expect(g.alignments == [.none, .center])
        #expect(g.rows[1].sourceCellCount == 1 && g.rows[1].cells[1].isImplicit)
        #expect(g.rows[1].cells[1].alignment == .none && g.rows[2].cells[1].alignment == .center)
        #expect(g.rows[2].cells[2].isOverflow && !g.rows[2].cells[2].isImplicit)
        #expect(g.cell(at: .init(row: -1, column: 0)) == nil)
        #expect(g.position(atUTF8Offset: -1) == nil)
        #expect(g.position(atUTF8Offset: try offset(source, "hidden")) == .init(row: 2, column: 2))
    }
    @Test func sourceSpelledEscapesCodeAndEntitiesRemainNative() throws {
        let s = "| a\\|b | `x\\|y` |\n| --- | --- |\n| &amp; | **bold** |\n"
        let g = try grid(s)
        #expect(g.rows[0].cells[0].contentRanges.count == 2)
        let bytes = Array(s.utf8), plan = try MarkdownSourceEdit.formatTable(bytes: bytes, atUTF8Offset: 3)
        let result = String(decoding: try plan.applying(to: bytes), as: UTF8.self)
        #expect(result.contains("a\\|b") && result.contains("`x\\|y`") && result.contains("&amp;") && result.contains("**bold**"))
    }
    @Test func barePipesInsideBackticksFollowNativeTableGrammar() throws {
        let g = try grid("| a | b |\n| --- | --- |\n| `x|y` | z |\n")
        #expect(g.rows[1].sourceCellCount == 3 && g.rows[1].cells[2].isOverflow)
    }
    @Test func insertsRowsBeforeAndAfterHeaderAndBody() throws {
        let a = try apply(basic, "a", .insertRowBefore).0
        #expect(texts(a) == [["", ""], ["a", "b"], ["c", "d"], ["e", "f"]])
        #expect(texts(try apply(basic, "a", .insertRowAfter).0) == [["a", "b"], ["", ""], ["c", "d"], ["e", "f"]])
        #expect(texts(try apply(basic, "d", .insertRowAfter).0) == [["a", "b"], ["c", "d"], ["", ""], ["e", "f"]])
    }
    @Test func deletesRowsAndPromotesHeaderWithoutLosingCells() throws {
        #expect(texts(try apply(basic, "d", .deleteRow).0) == [["a", "b"], ["e", "f"]])
        #expect(texts(try apply(basic, "a", .deleteRow).0) == [["c", "d"], ["e", "f"]])
        let source = "| h |\n| --- |\n"
        #expect(try apply(source, "h", .deleteRow).0 == "\n")
    }
    @Test func movesRowsIncludingHeaderAndKeepsBoundariesAsNoOps() throws {
        #expect(texts(try apply(basic, "c", .moveRowUp).0) == [["c", "d"], ["a", "b"], ["e", "f"]])
        #expect(texts(try apply(basic, "c", .moveRowDown).0) == [["a", "b"], ["e", "f"], ["c", "d"]])
        let result = try apply(basic, "a", .moveRowUp)
        #expect(result.0 == basic && result.1.edits.isEmpty)
    }
    @Test func insertsAndDeletesColumnsAcrossShortAndOverflowRows() throws {
        let s = "| a | b |\n| --- | --- |\n| short |\n| c | d | secret |\n"
        let added = try apply(s, "b", .insertColumnBefore).0
        #expect(texts(added) == [["a", "", "b"], ["short", "", ""], ["c", "", "d"]])
        let ga = try grid(added)
        #expect(ga.rows[2].cells.last?.isOverflow == true)
        #expect(added.contains("secret"))
        let removed = try apply(s, "a", .deleteColumn).0
        #expect(texts(removed) == [["b"], [""], ["d"]])
        #expect(try grid(removed).rows[2].cells.last?.isOverflow == true)
        #expect(removed.contains("secret"))
    }
    @Test func movesColumnsAndTheirAlignments() throws {
        let s = "| a | b |\n| :--- | ---: |\n| c | d |\n"
        let moved = try apply(s, "a", .moveColumnRight).0
        #expect(texts(moved) == [["b", "a"], ["d", "c"]])
        #expect(try grid(moved).alignments == [.right, .left])
        #expect(texts(try apply(moved, "a", .moveColumnLeft).0) == [["a", "b"], ["c", "d"]])
    }
    @Test func deletingLastColumnRemovesTheTableButPreservesOtherBlocks() throws {
        let s = "before\n\n| h |\n| --- |\n| b |\n\nafter\n"
        let result = try apply(s, "h |", .deleteColumn).0
        #expect(!MarkdownParser(profile: .gfm).parse(result).nodes.contains { $0.kind == .table })
        #expect(result.hasPrefix("before\n\n") && result.hasSuffix("\nafter\n"))
    }
    @Test func doesNotPromoteOrEditHiddenSchemaColumns() throws {
        let s = "| a |\n| --- |\n| b | secret |\n"
        for action in [MarkdownTableEditAction.deleteRow, .moveRowDown] {
            #expect(throws: DocumentServiceIssue.self) { try apply(s, "a", action) }
        }
        #expect(throws: DocumentServiceIssue.self) { try apply(s, "secret", .deleteColumn) }
    }
    @Test func setsEveryNativeAlignmentAndNoOpRemainsBound() throws {
        for alignment in [TableAlignment.none, .left, .center, .right] {
            let bytes = Array(basic.utf8)
            let plan = try MarkdownSourceEdit.alignTableColumn(bytes: bytes, atUTF8Offset: 3, alignment: alignment)
            let result = String(decoding: try plan.applying(to: bytes), as: UTF8.self)
            #expect(try grid(result).alignments == [alignment, .none])
            #expect(throws: DocumentServiceIssue.self) { try plan.applying(to: bytes + [10]) }
        }
    }
    @Test func navigationSelectsNativeCellContentWithoutFormatting() throws {
        let bytes = Array(basic.utf8)
        let next = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: 3, direction: .next)
        #expect(next.edits.isEmpty)
        #expect(String(decoding: bytes[next.selection.lowerBound..<next.selection.upperBound], as: UTF8.self) == "b")
        let below = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: 3, direction: .below)
        #expect(String(decoding: bytes[below.selection.lowerBound..<below.selection.upperBound], as: UTF8.self) == "c")
        let previous = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: offset(basic, "c"), direction: .previous)
        #expect(String(decoding: bytes[previous.selection.lowerBound..<previous.selection.upperBound], as: UTF8.self) == "b")
    }
    @Test func navigationMaterializesMissingCellsAndOptionallyAppends() throws {
        let s = "| a | b |\n| --- | --- |\n| c |\n", bytes = Array(s.utf8)
        let next = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: offset(s, "c"), direction: .next)
        let materialized = String(decoding: try next.applying(to: bytes), as: UTF8.self)
        let materializedGrid = try grid(materialized)
        #expect(!next.edits.isEmpty && !materializedGrid.rows[1].cells[1].isImplicit)
        let appended = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: offset(s, "c"), direction: .last)
        let full = try appended.applying(to: bytes)
        let end = try MarkdownSourceEdit.navigateTable(bytes: full, atUTF8Offset: appended.selection.lowerBound,
            direction: .next, appendRowAtEnd: true)
        #expect(try grid(String(decoding: end.applying(to: full), as: UTF8.self)).rows.count == 3)
    }
    @Test func unicodeDisplayWidthAndFormattingIdempotence() throws {
        let s = "| 界 | e\u{301} |\n| --- | --- |\n| 👩‍💻 | x |\n"
        let bytes = Array(s.utf8), plan = try MarkdownSourceEdit.formatTable(bytes: bytes, atUTF8Offset: 2)
        let formatted = try plan.applying(to: bytes)
        let result = String(decoding: formatted, as: UTF8.self)
        #expect(result == "| 界  | e\u{301}   |\n| --- | --- |\n| 👩‍💻  | x   |\n")
        let again = try MarkdownSourceEdit.formatTable(bytes: formatted, atUTF8Offset: 2)
        #expect(again.edits.isEmpty)
    }
    @Test func sourceBOMLineEndingsAndContainerPrefixesRemainExact() throws {
        let s = "\u{FEFF}> - | a | b |\r\n>   | --- | --- |\r\n>   | c | d |"
        let result = try apply(s, "c", .insertRowAfter).0
        #expect(result.hasPrefix("\u{FEFF}> - ") && result.contains("\r\n>   |") && !result.hasSuffix("\n"))
        #expect(texts(result) == [["a", "b"], ["c", "d"], ["", ""]])
    }
    @Test func ordinaryProseAndDisabledGrammarRefuse() throws {
        for source in ["normal text", "```\n| a |\n| --- |\n```"] {
            #expect(throws: DocumentServiceIssue.self) { try grid(source) }
        }
        #expect(throws: DocumentServiceIssue.self) {
            try MarkdownSourceEdit.tableGrid(bytes: Array(basic.utf8), atUTF8Offset: 3, parser: .init(profile: .commonMark, collectSyntaxDetails: true))
        }
        #expect(throws: DocumentServiceIssue.self) {
            try MarkdownSourceEdit.tableGrid(bytes: Array(basic.utf8), atUTF8Offset: 3, parser: .init(profile: .gfm))
        }
    }
    @Test func missingNativeFactsAndInconsistentAlignmentRefuse() throws {
        for mode in 0..<2 {
            let transformed = BlockTransform("test") { document in
                let nodes = document.nodes.map { node in
                    if mode == 1, case .table(let attributes) = node.data {
                        return Node(data: .table(.init(alignments: Array(repeating: .right, count: attributes.alignments.count))),
                            range: node.range, firstChild: node.firstChild, nextSibling: node.nextSibling)
                    }
                    return node
                }
                return try Document(source: document.source, nodes: nodes,
                    tokens: mode == 0 ? document.tokens?.filter { $0.role != "gfm.table.row" } : document.tokens)
            }
            let parser = MarkdownParser(profile: .init(name: "gfm-test", extensions: Profile.gfm.extensions + [.init("test")]),
                extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [transformed])], collectSyntaxDetails: true)
            #expect(parser.parse(basic).nodes.contains { $0.kind == .table })
            do {
                _ = try MarkdownSourceEdit.tableGrid(bytes: Array(basic.utf8), atUTF8Offset: 3, parser: parser)
                Issue.record("Missing or inconsistent native facts must refuse")
            } catch let issue as DocumentServiceIssue {
                #expect(issue.code == (mode == 0 ? "edit.table.missingFacts" : "edit.table.inconsistentFacts"))
            }
        }
    }

    @Test func invalidPositionsUnknownActionsLimitsAndCancellationRefuse() throws {
        let bytes = Array("| 😀 |\r\n| --- |\r\n".utf8)
        for offset in [-1, 3, 10_000] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.tableGrid(bytes: bytes, atUTF8Offset: offset) }
        }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.editTable(bytes: bytes, atUTF8Offset: 2, action: .init(rawValue: "unknown")) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: 2, direction: .init(rawValue: "unknown")) }
        for control in [DocumentServiceControl(maximumSourceBytes: bytes.count - 1), .init(maximumEntries: 0), .init(maximumVisitedNodes: 0), .init(maximumOutputBytes: 0), .init(maximumWork: 0), .init(isCancelled: { true })] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.formatTable(bytes: bytes, atUTF8Offset: 2, control: control) }
        }
        let total = Mutex(0)
        _ = try MarkdownSourceEdit.formatTable(bytes: bytes, atUTF8Offset: 2, control: .init(isCancelled: { total.withLock { $0 += 1; return false } }))
        let calls = total.withLock { $0 }
        for checkpoint in [1, calls / 2, calls - 1] {
            let counter = Mutex(0)
            #expect(throws: DocumentServiceIssue.self) {
                try MarkdownSourceEdit.formatTable(bytes: bytes, atUTF8Offset: 2,
                    control: .init(isCancelled: { counter.withLock { $0 += 1; return $0 >= checkpoint } }))
            }
        }
    }
    @Test func repeatedNavigationDoesNotSkipEmptyCells() throws {
        let source = "| a | b | c |\n| --- | --- | --- |\n| one |\n"
        var bytes = Array(source.utf8), caret = try offset(source, "one")
        for column in [1, 2] {
            let next = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: caret, direction: .next)
            bytes = try next.applying(to: bytes); caret = next.selection.lowerBound
            let g = try MarkdownSourceEdit.tableGrid(bytes: bytes, atUTF8Offset: caret)
            #expect(g.position(atUTF8Offset: caret) == .init(row: 1, column: column))
        }
        let (inserted, plan) = try apply(basic, "b", .insertColumnBefore)
        let next = try MarkdownSourceEdit.navigateTable(bytes: Array(inserted.utf8), atUTF8Offset: plan.selection.lowerBound, direction: .next)
        #expect(String(decoding: Array(inserted.utf8)[next.selection.lowerBound..<next.selection.upperBound], as: UTF8.self) == "b")
    }
    @Test func headerOnlyTablesAndCompactEmptyCellsRemainNavigable() throws {
        let source = "|| b |\n| --- | --- |"
        let bytes = Array(source.utf8), g = try grid(source)
        #expect(g.position(atUTF8Offset: g.rows[0].cells[0].selection.lowerBound) == .init(row: 0, column: 0))
        let next = try MarkdownSourceEdit.navigateTable(bytes: bytes, atUTF8Offset: g.rows[0].cells[0].selection.lowerBound, direction: .next)
        #expect(String(decoding: bytes[next.selection.lowerBound..<next.selection.upperBound], as: UTF8.self) == "b")
        #expect(try apply("| a |\n| --- |", "a", .deleteColumn).0.isEmpty)
    }
    @Test func localIndentAndMixedLineEndingsSurviveInsertion() throws {
        let source = "   | a | b |\r\n   | --- | --- |\n   | c | d |"
        let result = try apply(source, "c", .insertRowAfter).0
        #expect(result.hasPrefix("   |") && !result.hasSuffix("\n"))
        #expect(result.split(separator: "\n", omittingEmptySubsequences: false).last?.hasPrefix("   |") == true)
        #expect(texts(result) == [["a", "b"], ["c", "d"], ["", ""]])
    }
    @Test func referencesHiddenSpellingAndOutsideBytesRemainIntact() throws {
        let source = "before\n\n| [x][a] | `code` |\n| --- | --- |\n| [y][b] | z | secret\\|value |\n\n[a]: /same\n[b]: /same\n"
        let result = try apply(source, "[x]", .moveColumnRight).0
        #expect(result.hasPrefix("before\n\n") && result.hasSuffix("\n[a]: /same\n[b]: /same\n"))
        #expect(result.contains("[x][a]") && result.contains("[y][b]") && result.contains("secret\\|value"))
        #expect(try grid(String(result.dropFirst("before\n\n".utf8.count))).rows[1].cells[2].isOverflow)
    }
    @Test func foreignReferenceRetargetingCannotProduceAnApplicablePlan() throws {
        let transform = BlockTransform("test") { document in
            guard document.source.starts(with: Array("| ".utf8)) else { return document }
            var labels: [Int: SourceRange] = [:]
            for token in document.tokens ?? [] where token.role == "core.link.label" { labels[token.owner] = token.range }
            return try Document(source: document.source, nodes: document.nodes, tokens: document.tokens?.map { token in
                if token.role == "core.link.reference", let label = labels[token.owner] {
                    return SyntaxToken(token.role, range: label, owner: token.owner)
                }
                return token
            })
        }
        let parser = MarkdownParser(profile: .init(name: "gfm-test", extensions: Profile.gfm.extensions + [.init("test")]),
            extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [transform])], collectSyntaxDetails: true)
        let source = "|[x][a]| h |\n| --- | --- |\n\n[a]: /same\n[x]: /same\n"
        #expect(parser.parse(source).diagnostics.isEmpty)
        do {
            _ = try MarkdownSourceEdit.formatTable(bytes: Array(source.utf8), atUTF8Offset: 2, parser: parser)
            Issue.record("Equal URLs do not authorize a changed reference label")
        } catch let issue as DocumentServiceIssue { #expect(issue.code == "edit.table.incompleteParse") }
    }
    @Test func reorderedNodeStorageDoesNotChangeTableOperations() throws {
        let reorder = BlockTransform("test") { document in
            let order = [0] + Array(document.nodes.indices.dropFirst().reversed())
            var mapping = [Int](repeating: 0, count: order.count)
            for (new, old) in order.enumerated() { mapping[old] = new }
            return try Document(source: document.source, nodes: order.map { old in
                let node = document.nodes[old]
                return Node(data: node.data, range: node.range, sourceSegments: node.sourceSegments,
                    firstChild: node.firstChild.map { mapping[$0] }, nextSibling: node.nextSibling.map { mapping[$0] })
            }, tokens: document.tokens?.map { .init($0.role, range: $0.range, owner: mapping[$0.owner]) })
        }
        let parser = MarkdownParser(profile: .init(name: "gfm-test", extensions: Profile.gfm.extensions + [.init("test")]),
            extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [reorder])], collectSyntaxDetails: true)
        let bytes = Array(basic.utf8)
        let plan = try MarkdownSourceEdit.editTable(bytes: bytes, atUTF8Offset: 3, action: .moveColumnRight, parser: parser)
        #expect(texts(String(decoding: try plan.applying(to: bytes), as: UTF8.self)) == [["b", "a"], ["d", "c"], ["f", "e"]])
    }

}
