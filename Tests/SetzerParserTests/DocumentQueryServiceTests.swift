import GMSetzer
import Testing
import Synchronization

struct DocumentQueryServiceTests {
    private func shuffled() throws -> Document {
        try Document(source: Array("a\nb\n".utf8), nodes: [
            Node(data: .document, range: SourceRange(0, 4), firstChild: 2),
            Node(data: .paragraph, range: SourceRange(2, 4), firstChild: 4),
            Node(data: .paragraph, range: SourceRange(0, 2), firstChild: 3, nextSibling: 1),
            Node(data: .text("a"), range: SourceRange(0, 1)),
            Node(data: .text("b"), range: SourceRange(2, 3))
        ])
    }

    @Test func traversalUsesLinkedOrderWithBalancedLeaveAndSubtreeSkipping() throws {
        let services = DocumentServices(try shuffled())
        let blocks = try #require(services.blocks().value)
        #expect(blocks.count == 2)
        #expect(blocks.map(\.summary.depth) == [1, 1])
        #expect(blocks.map { services.bytes(in: $0.summary.source).value } == [Array("a\n".utf8), Array("b\n".utf8)])
        var events: [String] = []
        let result = services.walk { event in
            events.append("\(event.isEntering ? "+" : "-")\(event.kind.name):\(event.depth)")
            return event.node == blocks[0].summary.node ? .skipChildren : .descend
        }
        #expect(result.isComplete)
        #expect(events == ["+document:0", "+paragraph:1", "-paragraph:1", "+paragraph:1", "+text:2", "-text:2", "-paragraph:1", "-document:0"])
        #expect(result.value?.enteredNodes == 4)
        var texts: [String] = []
        let child = services.walk(from: blocks[1].summary.node) { event in
            if event.isEntering, event.kind == .text { texts.append(String(decoding: services.bytes(in: event.source).value ?? [], as: UTF8.self)) }
            return .descend
        }
        #expect(child.isComplete)
        #expect(texts == ["b"])
    }

    @Test func callerStopAndCancellationAreDistinctAndVisitsAreBounded() throws {
        let services = DocumentServices(try shuffled())
        var calls = 0
        let stopped = services.walk { _ in calls += 1; return calls == 2 ? .stop : .descend }
        #expect(stopped.status == .stopped)
        #expect(stopped.value?.stoppedByCaller == true)
        #expect(stopped.value?.enteredNodes == 2)
        #expect(calls == 2)
        let cancel = Mutex(false)
        let cancelled = services.walk(control: .init(isCancelled: { cancel.withLock { $0 } })) { _ in
            cancel.withLock { $0 = true }; return .descend
        }
        #expect(cancelled.status == .cancelled)
        #expect(cancelled.value == nil)
        #expect(services.walk(control: .init(maximumVisitedNodes: 1)) { _ in .descend }.status == .limited)
        #expect(services.walk(control: .init(maximumEntries: 0)) { _ in .descend }.status == .limited)
    }

    @Test func typedQueriesReturnDecodedValuesStatesAndSourceOwnedTableCells() throws {
        let services = DocumentServices(MarkdownParser(profile: .gfm).parse("[x &amp;](/a \"T\") ![*alt*](img)\n\n- [x] done\n- [ ] todo\n\n| left | right |\n| :--- | ---: |\n| A &amp; B | `c` |\n\n```swift\nlet n = 1\n```\n"))
        let link = try #require(services.links().value?.first)
        #expect(link.destination == "/a")
        #expect(link.title == "T")
        #expect(link.label.text == "x &")
        #expect(String(decoding: services.bytes(in: link.source).value ?? [], as: UTF8.self) == "[x &amp;](/a \"T\")")
        let image = try #require(services.images().value?.first)
        #expect(image.destination == "img")
        #expect(image.alternativeText.text == "alt")
        let tasks = try #require(services.tasks().value)
        #expect(tasks.map(\.isChecked) == [true, false])
        #expect(tasks.map(\.content.text) == ["done", "todo"])
        let table = try #require(services.tables().value?.first)
        #expect(table.alignments == [.left, .right])
        #expect(table.rows.map(\.isHeader) == [true, false])
        #expect(table.rows[1].cells.map(\.content.text) == ["A & B", "c"])
        #expect(table.rows[1].cells.map(\.alignment) == [.left, .right])
        for row in table.rows { for cell in row.cells { #expect(services.bytes(in: cell.source).isComplete) } }
        let code = try #require(services.blocks().value?.first { $0.summary.kind == .codeBlock })
        #expect(code.codeInfo == "swift")
        #expect(code.codeLiteral == "let n = 1\n")
        #expect(services.links(in: code.summary.node).value?.isEmpty == true)
        #expect(services.tables(control: .init(maximumEntries: 2)).status == .limited)
    }

    @Test func customContentIsOpaqueUnlessExplicitlyTraversedAndHugePayloadsAreBounded() throws {
        let doc = try Document(source: [88, 89], nodes: [
            Node(data: .document, range: SourceRange(0, 2), firstChild: 1),
            Node(data: .custom(kind: NodeKind("own.block"), role: .block, attributes: [:]), range: SourceRange(0, 2), firstChild: 2),
            Node(data: .paragraph, range: SourceRange(0, 2), firstChild: 3),
            Node(data: .text("XY"), range: SourceRange(0, 2))
        ])
        let services = DocumentServices(doc)
        #expect(services.blocks().value?.map(\.summary.kind) == [NodeKind("own.block")])
        #expect(services.blocks(includeCustomContent: true).value?.map(\.summary.kind) == [NodeKind("own.block"), .paragraph])
        #expect(services.text().value?.text == "")
        let huge = try Document(source: [120], nodes: [Node(data: .document, range: SourceRange(0, 1), firstChild: 1),
            Node(data: .paragraph, range: SourceRange(0, 1), firstChild: 2), Node(data: .text(String(repeating: "a", count: 1000)), range: SourceRange(0, 1))])
        #expect(DocumentServices(huge).text(control: .init(maximumOutputBytes: 10)).status == .limited)
    }
}
