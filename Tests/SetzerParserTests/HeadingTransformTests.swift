import GMSetzer
import Testing
import Synchronization

struct HeadingTransformTests {
    private func view(_ text: String) -> DocumentServices {
        DocumentServices(MarkdownParser(profile: .gfm, collectSyntaxDetails: true).parse(text))
    }
    private func headings(_ services: DocumentServices) throws -> [DocumentBlock] {
        try #require(services.blocks(includeCustomContent: true).value).filter { $0.headingLevel != nil }
    }
    private func levels(_ services: DocumentServices) throws -> [Int] {
        try headings(services).compactMap(\.headingLevel)
    }

    @Test func uniformShiftChangesOnlyHeadingLevelsAndKeepsWholeDocument() throws {
        let source = "# A *title* [self](#a)\r\n\r\nBody with ![image](/image).\r\n\r\n> ## Quote\r\n\r\n- ### Item\r\n  Body\r\n\r\n| A | B |\r\n| --- | --- |\r\n| # Literal | $x$ |\r\n\r\n## End\r\n"
        let parser = MarkdownParser(profile: .gfm, collectSyntaxDetails: true)
        let original = parser.parse(source), input = DocumentServices(original), transformer = DocumentTransformer()
        let before = original.nodes
        let preparation = transformer.prepare(input, headings: .shift(by: 1))
        let plan = try #require(preparation.value)
        #expect(plan.headingEdits.map(\.originalLevel) == [1, 2, 3, 2])
        #expect(plan.headingEdits.map(\.level) == [2, 3, 4, 3])
        let result = transformer.execute(plan, on: input), output = try #require(result.value)
        #expect(try levels(output.services) == [2, 3, 4, 3])
        #expect(result.report == preparation.report)
        #expect(result.report.diagnostics.map(\.action) == Array(repeating: .changed, count: 4))
        for (old, new) in zip(original.nodes, output.document.nodes) {
            if old.kind != .heading { #expect(new.data == old.data) }
            #expect(new.firstChild == old.firstChild && new.nextSibling == old.nextSibling)
            #expect(new.range == SourceRange(0, 0) && new.sourceSegments.isEmpty)
        }
        #expect(output.document.source.isEmpty && output.document.tokens == nil)
        #expect(original.nodes == before && original.source == Array(source.utf8))
        #expect(original.tokens?.isEmpty == false)
        #expect(output.document.renderingPolicy == original.renderingPolicy)
        let writer = MarkdownWriter(options: .init(flavor: .gfm))
        let markdown = try #require(writer.write(output.document).markdown)
        let reparsed = DocumentServices(parser.parse(markdown))
        #expect(try levels(reparsed) == [2, 3, 4, 3])
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
        #expect(try #require(reparsed.links().value).map(\.destination) == ["#a"])
        #expect(try #require(reparsed.images().value).map(\.destination) == ["/image"])
    }

    @Test func explicitMappingsAreSimultaneousAndUnmentionedLevelsRemain() throws {
        let input = view("# One\n\n## Two\n\n### Three\n\n###### Six\n")
        let output = try #require(DocumentTransformer().adjustHeadings(input, using: .mapping([1: 2, 2: 3, 6: 1])).value)
        #expect(try levels(output.services) == [2, 3, 3, 1])
        #expect(try levels(input) == [1, 2, 3, 6])
        let up = try #require(DocumentTransformer().adjustHeadings(view("# Boundary\n"), using: .shift(by: 5)).value)
        let down = try #require(DocumentTransformer().adjustHeadings(view("###### Boundary\n"), using: .shift(by: -5)).value)
        #expect(try levels(up.services) == [6])
        #expect(try levels(down.services) == [1])
    }

    @Test(arguments: [true, false])
    func sectionBoundariesUseImmediateSiblingsInTheOriginalTree(includeSubsections: Bool) throws {
        let input = view("# Outer\n\n## Child\n\n> # Nested quote\n> Body\n\n### Deep\n\n# Next\n")
        let child = try headings(input)[1].summary.node
        let output = try #require(DocumentTransformer().adjustHeadings(input, using: .shift(by: 1),
            scope: .section(startingAt: child, includeSubsections: includeSubsections)).value)
        #expect(try levels(output.services) == (includeSubsections ? [1, 3, 2, 4, 1] : [1, 3, 2, 3, 1]))
        #expect(output.document.nodes.count == inputNodeCount(input))
    }

    private func inputNodeCount(_ input: DocumentServices) -> Int {
        var count = 0
        _ = input.walk { if $0.isEntering { count += 1 }; return .descend }
        return count
    }

    @Test func nestedSectionsAndSubtreesCannotEscapeTheirContainer() throws {
        let input = view("# Outer\n\n> ## A\n> Body\n>\n> ### B\n> Body\n>\n> ## C\n>\n> > # Deep\n\n###### After\n")
        let all = try headings(input)
        let transformer = DocumentTransformer()
        let section = try #require(transformer.adjustHeadings(input, using: .shift(by: 1),
            scope: .section(startingAt: all[1].summary.node)).value)
        #expect(try levels(section.services) == [1, 3, 4, 2, 1, 6])
        let quote = try #require(input.blocks().value?.first { $0.summary.kind == .blockQuote })
        let subtree = try #require(transformer.adjustHeadings(input, using: .shift(by: 1), scope: .subtree(quote.summary.node)).value)
        #expect(try levels(subtree.services) == [1, 3, 4, 3, 2, 6])
        let one = try #require(transformer.adjustHeadings(input, using: .shift(by: 4), scope: .subtree(all[1].summary.node)).value)
        #expect(try levels(one.services) == [1, 6, 3, 2, 1, 6])
    }

    @Test func invalidConfigurationsAndOutOfRangeTargetsRefuseWithoutPartialPlans() throws {
        let input = view("# Valid first\n\n###### Invalid last\n"), transformer = DocumentTransformer()
        for change: HeadingLevelChange in [.shift(by: 1), .shift(by: -1)] {
            let prepared = transformer.prepare(input, headings: change)
            #expect(prepared.value == nil && prepared.status == .refused)
            #expect(prepared.report.diagnostics.last?.code == "transform.heading-level-range")
            #expect(prepared.report.diagnostics.last?.origin != nil)
            #expect(transformer.adjustHeadings(input, using: change).value == nil)
        }
        for change: HeadingLevelChange in [.shift(by: Int.max), .shift(by: Int.min), .shift(by: 6),
                                           .mapping([0: 1]), .mapping([7: 1]), .mapping([1: 0]),
                                           .mapping([1: 7]), .mapping([Int.min: Int.max]),
                                           .mapping(Dictionary(uniqueKeysWithValues: (1...7).map { ($0, 1) }))] {
            for source in [input, view("")] {
                let result = transformer.prepare(source, headings: change)
                #expect(result.value == nil && result.status == .refused)
                #expect(result.report.diagnostics.last?.code == "transform.invalid-heading-change")
            }
        }
        #expect(try levels(input) == [1, 6])
    }

    @Test func scopesAndPlansRemainBoundToTheOriginalView() throws {
        let input = view("# A\n\n## B\n"), foreign = view("# A\n\n## B\n"), transformer = DocumentTransformer()
        let foreignHeading = try headings(foreign)[0].summary.node
        for scope: HeadingTransformScope in [.subtree(foreignHeading), .section(startingAt: foreignHeading), .section(startingAt: input.root)] {
            let result = transformer.prepare(input, headings: .shift(by: 1), scope: scope)
            #expect(result.status == .refused && result.value == nil)
            #expect(result.report.diagnostics.last?.code == "transform.invalid-heading-scope")
        }
        let invalidOwner = transformer.prepare(input, headings: .shift(by: 1), scope: .subtree(foreignHeading))
        #expect(invalidOwner.report.diagnostics.last?.origin == nil)
        let heading = try headings(input)[0].summary.node
        let plan = try #require(transformer.prepare(input, headings: .shift(by: 1), scope: .subtree(heading)).value)
        #expect(transformer.execute(plan, on: foreign).value == nil)
        let copy = input, a = try #require(transformer.execute(plan, on: copy).value)
        let b = try #require(transformer.execute(plan, on: input).value)
        #expect(a.document.nodes == b.document.nodes && a.services.root != b.services.root)
        #expect(transformer.prepare(a.services, headings: .shift(by: 1), scope: .subtree(heading)).value == nil)
        #expect(transformer.execute(plan, on: a.services).value == nil)
        #expect(try levels(input) == [1, 2])
    }

    @Test func emptyMappingsZeroShiftsAndHeadingFreeScopesAreExplicitNoOps() throws {
        let transformer = DocumentTransformer()
        for input in [view(""), view("Body.\n"), view("# A\n\n## B\n")] {
            for change: HeadingLevelChange in [.shift(by: 0), .mapping([:]), .mapping([1: 1])] {
                let plan = try #require(transformer.prepare(input, headings: change).value)
                #expect(plan.headingEdits.isEmpty)
                let result = transformer.execute(plan, on: input), output = try #require(result.value)
                #expect(try levels(output.services) == levels(input))
                #expect(result.report.diagnostics.isEmpty)
                #expect(output.services.root != input.root)
            }
            #expect(try #require(transformer.prepare(input).value).headingEdits.isEmpty)
        }
        let input = view("# A\n\nText.\n")
        var text: DocumentNodeHandle?
        _ = input.walk { if $0.isEntering && $0.kind == .text { text = $0.node }; return .descend }
        let result = transformer.adjustHeadings(input, using: .shift(by: 5), scope: .subtree(try #require(text)))
        #expect(result.status == .complete && result.report.diagnostics.isEmpty)
        #expect(try levels(try #require(result.value).services) == [1])
    }

    @Test func opaqueCustomSubtreesAndRawPayloadsAreRetainedWithoutHeadingEdits() throws {
        var builder = GeneratedDocumentBuilder()
        let h1 = try builder.append(.heading(level: 1)); try builder.append(.text("First"), to: h1)
        try builder.append(.htmlBlock(.init(kind: .completeTag, literal: "<h1>Hidden</h1>\n")))
        let opaque = try builder.append(.custom(kind: .init("example.opaque"), role: .block,
                                                attributes: ["heading": .integer(6), "source": .string("# Hidden")]))
        let hidden = try builder.append(.heading(level: 6), to: opaque)
        try builder.append(.text("Opaque"), to: hidden)
        try builder.append(.codeBlock(info: nil, literal: "# Code heading\n"))
        let h2 = try builder.append(.heading(level: 2)); try builder.append(.text("Last"), to: h2)
        let original = try builder.build(), input = DocumentServices(original)
        let transformer = DocumentTransformer(options: .init(rawHTML: .retain, unknownCustomNodes: .retain))
        let prepared = transformer.prepare(input, headings: .shift(by: 1)), plan = try #require(prepared.value)
        #expect(plan.headingEdits.map(\.originalLevel) == [1, 2])
        #expect(prepared.report.diagnostics.map(\.action) == [.changed, .retained, .retained, .changed])
        let output = try #require(transformer.execute(plan, on: input).value)
        #expect(try levels(output.services) == [2, 6, 3])
        for index in original.nodes.indices where index != h1 && index != h2 {
            #expect(output.document.nodes[index].data == original.nodes[index].data)
        }
        let all = try headings(input)
        for scope: HeadingTransformScope in [.subtree(all[1].summary.node), .section(startingAt: all[1].summary.node)] {
            let failed = transformer.prepare(input, headings: .shift(by: 1), scope: scope)
            #expect(failed.value == nil && failed.report.diagnostics.last?.code == "transform.opaque-heading-scope")
        }
        // Retention policy covers the complete output, even outside the selected heading.
        #expect(DocumentTransformer().prepare(input, headings: .shift(by: 1), scope: .subtree(all[0].summary.node)).value == nil)
    }

    @Test func nativeBodiesMetadataMathAndFootnotesSurviveSourceFreeRoundTrips() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let original = parser.parse("---\ntitle: # opaque\n---\n\n# A $x$\n\n> [!note]- T\n> ## Body\n\nText[^a].\n\n[^a]: ### Note\n\n    $y$\n")
        let input = DocumentServices(original), transformer = DocumentTransformer()
        #expect(try levels(input) == [1, 2, 3])
        let shifted = try #require(transformer.adjustHeadings(input, using: .shift(by: 1)).value)
        #expect(try levels(shifted.services) == [2, 3, 4])
        let writer = MarkdownWriter(options: .init(extensions: .all))
        let markdown = try #require(writer.write(shifted.document).markdown)
        #expect(try levels(DocumentServices(parser.parse(markdown))) == [2, 3, 4])
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
        let restored = try #require(transformer.adjustHeadings(shifted.services, using: .mapping([2: 1, 3: 2, 4: 3])).value)
        #expect(writer.write(restored.document).markdown == writer.write(original).markdown)
        #expect(restored.document.source.isEmpty && restored.document.nodes.allSatisfy { $0.range == SourceRange(0, 0) })
        #expect(try levels(input) == [1, 2, 3])
    }

    @Test func completeEditInspectionAndProvenanceAreIndependentOfDiagnosticTruncation() throws {
        let input = view("# A\n\n## B\n\n### C\n")
        for cap in [0, 1, 10] {
            let transformer = DocumentTransformer(limits: .init(maximumDiagnostics: cap))
            let prepared = transformer.prepare(input, headings: .shift(by: 1)), plan = try #require(prepared.value)
            #expect(plan.headingEdits.map(\.originalLevel) == [1, 2, 3])
            #expect(plan.headingEdits.map(\.level) == [2, 3, 4])
            #expect(prepared.report.diagnosticCount == 3 && prepared.report.diagnostics.count == min(cap, 3))
            #expect(prepared.report.diagnosticsComplete == (cap >= 3))
            let output = try #require(transformer.execute(plan, on: input).value)
            let generated = try headings(output.services)
            for edit in plan.headingEdits {
                let origin = try #require(output.origins.first { $0.original == edit.heading })
                #expect(generated.first { $0.summary.node == origin.generated }?.headingLevel == edit.level)
                #expect(input.source(of: edit.heading).isComplete)
                #expect(output.services.source(of: edit.heading).status == .invalidSelection)
            }
        }
    }

    @Test func cancellationAtEveryHeadingCheckpointNeverPublishesPartialState() throws {
        let input = view("# A\n\n## B\n\n> ### C\n\n# D\n"), transformer = DocumentTransformer()
        let start = try headings(input)[0].summary.node
        let calls = Mutex(0)
        let prepared = transformer.prepare(input, headings: .mapping([1: 2, 2: 3, 3: 4]), scope: .section(startingAt: start)) {
            calls.withLock { $0 += 1 }; return false
        }
        let plan = try #require(prepared.value)
        for checkpoint in 1...calls.withLock({ $0 }) {
            let counter = Mutex(0)
            let failed = transformer.prepare(input, headings: .mapping([1: 2, 2: 3, 3: 4]), scope: .section(startingAt: start)) {
                counter.withLock { $0 += 1; return $0 >= checkpoint }
            }
            #expect(failed.value == nil && failed.status == .cancelled)
        }
        let executionCalls = Mutex(0)
        #expect(transformer.execute(plan, on: input) { executionCalls.withLock { $0 += 1 }; return false }.status == .complete)
        for checkpoint in 1...executionCalls.withLock({ $0 }) {
            let counter = Mutex(0)
            let failed = transformer.execute(plan, on: input) { counter.withLock { $0 += 1; return $0 >= checkpoint } }
            #expect(failed.value == nil && failed.status == .cancelled)
        }
        #expect(transformer.adjustHeadings(input, using: .shift(by: 1), cancellation: { true }).value == nil)
    }

    @Test func headingPreparationAndExecutionHonorEveryBound() throws {
        let input = view("# A\n\n## B\n")
        for limits in [DocumentTransformLimits(maximumSourceBytes: 0), .init(maximumNodes: 1),
                       .init(maximumPayloadBytes: 0), .init(maximumDepth: 0), .init(maximumWork: 0)] {
            let result = DocumentTransformer(limits: limits).adjustHeadings(input, using: .shift(by: 1))
            #expect(result.status == .limited && result.value == nil)
        }
        #expect(DocumentTransformer(limits: .init(maximumWork: -1)).prepare(input, headings: .shift(by: 1)).status == .refused)
        var preparationLimits = 0, executionLimits = 0, completed = 0
        for work in 0...200 {
            let transformer = DocumentTransformer(limits: .init(maximumWork: work))
            let prepared = transformer.prepare(input, headings: .shift(by: 1))
            guard let plan = prepared.value else {
                #expect(prepared.status == .limited); preparationLimits += 1; continue
            }
            let result = transformer.execute(plan, on: input)
            if result.status == .limited { #expect(result.value == nil); executionLimits += 1 }
            else { #expect(result.status == .complete && result.value != nil); completed += 1 }
        }
        #expect(preparationLimits > 0 && executionLimits > 0 && completed > 0)
    }

    @Test func nonPreorderStorageKeepsEditOrderAndOriginalSectionBoundaries() throws {
        let zero = SourceRange(0, 0)
        let document = try Document(source: [], nodes: [
            Node(data: .document, range: zero, firstChild: 3), Node(data: .text("Second"), range: zero),
            Node(data: .heading(level: 2), range: zero, firstChild: 1),
            Node(data: .heading(level: 1), range: zero, firstChild: 4, nextSibling: 2),
            Node(data: .text("First"), range: zero),
        ])
        let input = DocumentServices(document), heading = try headings(input)[0].summary.node, transformer = DocumentTransformer()
        let plan = try #require(transformer.prepare(input, headings: .mapping([1: 3, 2: 1]), scope: .section(startingAt: heading)).value)
        #expect(plan.headingEdits.map(\.originalLevel) == [1, 2])
        let result = try #require(transformer.execute(plan, on: input).value)
        #expect(MarkdownWriter().write(result.document).markdown == "### First\n\n# Second\n")
        #expect(result.document.nodes.map(\.firstChild) == document.nodes.map(\.firstChild))
        #expect(result.document.nodes.map(\.nextSibling) == document.nodes.map(\.nextSibling))
    }
}
