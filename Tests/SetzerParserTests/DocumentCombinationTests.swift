import GMSetzer
import Testing
import Synchronization

struct DocumentCombinationTests {
    private let parser = MarkdownWriterExtensionTests.parser(gfm: true)
    private var writer: MarkdownWriter { MarkdownWriter(options: .init(flavor: .gfm, extensions: .all)) }
    private func view(_ text: String) -> DocumentServices { DocumentServices(parser.parse(text)) }
    private func labels(_ document: Document, kind: NodeKind) -> [String] {
        document.nodes.filter { $0.kind == kind }.compactMap { Footnotes.label($0) }
    }
    private func nodes(_ services: DocumentServices, kind: NodeKind) -> [DocumentNodeHandle] {
        var result: [DocumentNodeHandle] = []
        _ = services.walk { if $0.isEntering && $0.kind == kind { result.append($0.node) }; return .descend }
        return result
    }
    private func generatedNotes(_ definitions: [String], references: [String]) throws -> DocumentServices {
        var builder = GeneratedDocumentBuilder()
        let paragraph = try builder.append(.paragraph)
        for label in references { try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline, attributes: ["label": .string(label)]), to: paragraph) }
        for label in definitions {
            let definition = try builder.append(.custom(kind: Footnotes.definitionKind, role: .block, attributes: ["label": .string(label)]))
            let p = try builder.append(.paragraph, to: definition)
            try builder.append(.text("Note " + label), to: p)
        }
        return DocumentServices(try builder.build())
    }

    @Test func orderedBlocksSectionsAndDocumentsHaveExplicitSourceFreeOrigins() throws {
        let a = view("# A\n\n- One\n- Two\n\n# Skip\n\nOutside\n"), b = view("## B\n\n| X | Y |\n| - | - |\n| a | b |\n\n> [!note]- T\n> Body $x$.\n")
        let heading = try #require(a.blocks().value?.first?.summary.node)
        let inputs = [DocumentCombinationInput(a, scope: .section(startingAt: heading)), .init(b)]
        let transformer = DocumentTransformer(), prepared = transformer.prepareCombination(inputs), plan = try #require(prepared.value)
        #expect(plan.inputRoots == [a.root, b.root] && plan.footnoteRenames.isEmpty)
        let result = transformer.execute(plan, on: [a, b]), output = try #require(result.value)
        #expect(result.report == prepared.report)
        let markdown = try #require(writer.write(output.document).markdown)
        #expect(markdown.hasPrefix("# A\n") && !markdown.contains("Outside") && !markdown.contains("Skip"))
        #expect(markdown.contains("## B") && markdown.contains("$x$") && markdown.contains("[!note]-"))
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
        #expect(output.sourceRoots == [a.root, b.root])
        #expect(output.document.source.isEmpty && output.document.tokens == nil && output.document.diagnostics.isEmpty)
        #expect(output.document.nodes.allSatisfy { $0.range == SourceRange(0, 0) && $0.sourceSegments.isEmpty })
        #expect(output.origins.count == output.document.nodes.count - 1)
        #expect(!output.origins.contains { $0.generated == output.services.root })
        #expect(Set(output.origins.map(\.generated)).count == output.origins.count)
        for origin in output.origins {
            #expect(inputs[origin.inputIndex].services.source(of: origin.original).isComplete)
            #expect(output.services.source(of: origin.original).status == .invalidSelection)
            #expect(output.services.source(of: origin.generated).isComplete)
        }
        #expect(transformer.execute(plan, on: [b, a]).status == .refused)
        #expect(transformer.execute(plan, on: [a]).status == .refused)
        #expect(transformer.execute(plan, on: [a, view("## B")]).status == .refused)
        #expect(try #require(writer.write(parser.parse("# A\n\n- One\n- Two\n\n# Skip\n\nOutside\n")).markdown).contains("Outside"))
    }

    @Test func collisionsReserveAllOriginalNamesAndPreserveBindingsPerInput() throws {
        let a = view("A[^Ä] twice[^ä].\n\n[^ä]: First[^b].\n\n[^b]: Loop[^ä].\n"), b = view("B[^ä].\n\n[^ä]: Second.\n\n[^gms-2-1]: Reserved.\n")
        let transformer = DocumentTransformer(), prepared = transformer.prepareCombination([.init(a), .init(b)]), plan = try #require(prepared.value)
        #expect(plan.footnoteRenames.map(\.original) == ["ä"])
        #expect(plan.footnoteRenames.map(\.replacement) == ["gms-2-2"])
        #expect(plan.footnoteRenames.map(\.inputIndex) == [1])
        let output = try #require(transformer.execute(plan, on: [a, b]).value)
        #expect(labels(output.document, kind: Footnotes.definitionKind) == ["ä", "b", "gms-2-2", "gms-2-1"])
        let index = Footnotes.Index(output.document)
        #expect(index.notes.count == 3 && index.notes[0].references.count == 3)
        for note in index.notes {
            let definitionOrigin = output.origins[note.definition - 1]
            for call in note.references { #expect(output.origins[call - 1].inputIndex == definitionOrigin.inputIndex) }
        }
        for node in output.document.nodes where node.kind == Footnotes.referenceKind || node.kind == Footnotes.definitionKind {
            if case .custom(_, _, let attrs) = node.data { #expect(attrs["number"] == nil && attrs["occurrence"] == nil) }
        }
        let markdown = try #require(writer.write(output.document).markdown)
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
        #expect(Footnotes.Index(parser.parse(markdown)).notes.count == 3)
        #expect(labels(parser.parse("A[^Ä] twice[^ä].\n\n[^ä]: First[^b].\n\n[^b]: Loop[^ä].\n"), kind: Footnotes.definitionKind) == ["ä", "b"])
    }

    @Test func repeatedViewHasSeparateNamespacesAndSlotProvenance() throws {
        let a = view("A[^n].\n\n[^n]: Note.\n"), transformer = DocumentTransformer()
        let plan = try #require(transformer.prepareCombination([.init(a), .init(a)]).value)
        #expect(plan.inputRoots == [a.root, a.root])
        #expect(plan.footnoteRenames.map(\.replacement) == ["gms-2-1"])
        let output = try #require(transformer.execute(plan, on: [a, a]).value)
        #expect(Footnotes.Index(output.document).notes.count == 2)
        #expect(Set(output.origins.map(\.inputIndex)) == [0, 1])
        let once = output.origins.filter { $0.inputIndex == 0 }.map(\.original)
        let twice = output.origins.filter { $0.inputIndex == 1 }.map(\.original)
        #expect(once == twice)
    }

    @Test func sectionClosesSharedCyclicFootnoteDependenciesExactlyOnce() throws {
        let a = view("# A\n\nA[^a] twice[^a].\n\n# Excluded\n\nBody.\n\n[^a]: A[^b].\n\n[^b]: B[^a].\n"), heading = try #require(a.blocks().value?.first?.summary.node)
        let result = DocumentTransformer().combine([.init(a, scope: .section(startingAt: heading))]), output = try #require(result.value)
        #expect(labels(output.document, kind: Footnotes.definitionKind) == ["a", "b"])
        #expect(Footnotes.Index(output.document).notes.map { $0.references.count } == [3, 1])
        #expect(result.report.diagnostics.filter { $0.code == "combine.footnote-dependency" }.count == 2)
        let markdown = try #require(writer.write(output.document).markdown)
        #expect(!markdown.contains("Excluded") && !markdown.contains("Body."))
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
    }

    @Test func parserLabelEquivalenceCoversCaseAndOpaqueEscapesAndKeepsNormalizationFormsDistinct() throws {
        for (first, second) in [("Straße", "STRASSE"), ("a\\]b", "A\\]B")] {
            let a = try generatedNotes([first], references: [first]), b = try generatedNotes([second], references: [second])
            let plan = try #require(DocumentTransformer().prepareCombination([.init(a), .init(b)]).value)
            #expect(plan.footnoteRenames.count == 1)
            let result = try #require(DocumentTransformer().execute(plan, on: [a, b]).value)
            #expect(Footnotes.Index(result.document).notes.count == 2)
        }
        let escaped = try generatedNotes(["a\\!"], references: ["a\\!"]), literal = try generatedNotes(["a!"], references: ["a!"])
        #expect(DocumentTransformer().prepareCombination([.init(escaped), .init(literal)]).value?.footnoteRenames.isEmpty == true)
        let spaces = try generatedNotes(["a b"], references: ["a b"])
        #expect(DocumentTransformer().combine([.init(spaces)]).report.diagnostics.last?.code == "combine.invalid-footnote")
        let a = try generatedNotes(["é"], references: ["é"]), b = try generatedNotes(["e\u{301}"], references: ["e\u{301}"])
        let result = DocumentTransformer().prepareCombination([.init(a), .init(b)])
        #expect(result.value?.footnoteRenames.isEmpty == true)
        #expect(DocumentTransformer().combine([.init(a), .init(b)]).status == .complete)
    }

    @Test func ambiguousMissingAndOpaqueFootnotesRefuse() throws {
        let transformer = DocumentTransformer()
        let duplicate = try generatedNotes(["a", "A"], references: ["a"])
        #expect(transformer.combine([.init(duplicate)]).report.diagnostics.last?.code == "combine.ambiguous-footnote")
        let missing = try generatedNotes([], references: ["missing"])
        #expect(transformer.combine([.init(missing)]).report.diagnostics.last?.code == "combine.missing-footnote")
        var builder = GeneratedDocumentBuilder()
        let opaque = try builder.append(.custom(kind: .init("opaque"), role: .block, attributes: [:]))
        let p = try builder.append(.paragraph, to: opaque)
        try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline, attributes: ["label": .string("a")]), to: p)
        let input = DocumentServices(try builder.build())
        #expect(DocumentTransformer(options: .init(unknownCustomNodes: .retain)).combine([.init(input)]).report.diagnostics.last?.code == "combine.opaque-footnote")
        let a = view("A[^a].\n\n[^a]: Inner[^a].\n"), inner = try #require(nodes(a, kind: .paragraph).last)
        #expect(transformer.combine([.init(a, scope: .subtree(inner))]).report.diagnostics.last?.code == "combine.overlapping-dependency")
    }

    @Test func metadataDefaultRefusesMultipleAndExplicitChoiceIsVerbatim() throws {
        let a = view("---\ntitle: First\n---\n\n# A\n"), b = view("+++\ntitle = 'Second'\n+++\n\n# B\n"), transformer = DocumentTransformer()
        #expect(transformer.combine([.init(a), .init(b)]).report.diagnostics.last?.code == "combine.multiple-metadata")
        let selected = try #require(transformer.combine([.init(a), .init(b)], options: .init(metadata: .select(input: 1))).value)
        let markdown = try #require(writer.write(selected.document).markdown)
        #expect(markdown.hasPrefix("+++\ntitle = 'Second'\n+++\n") && !markdown.contains("First"))
        #expect(markdown.contains("# A") && markdown.contains("# B"))
        #expect(selected.origins.first?.inputIndex == 1)
        let omitted = transformer.combine([.init(a), .init(b)], options: .init(metadata: .omit))
        #expect(omitted.report.diagnostics.filter { $0.code == "combine.metadata-omitted" }.count == 2)
        #expect(omitted.value?.document.nodes.contains { $0.kind == FrontMatter.kind } == false)
        let heading = try #require(b.blocks().value?.first { $0.headingLevel != nil }?.summary.node)
        let outside = try #require(transformer.combine([.init(b, scope: .subtree(heading))], options: .init(metadata: .select(input: 0))).value)
        #expect(try #require(writer.write(outside.document).markdown).hasPrefix("+++\n"))
        #expect(transformer.combine([.init(a)], options: .init(metadata: .select(input: -1))).status == .refused)
        #expect(transformer.combine([.init(view("# None"))], options: .init(metadata: .select(input: 0))).status == .refused)
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
    }

    @Test func invalidMetadataIsNeverDecodedWhenExplicitlyOmitted() throws {
        let bad = DocumentServices(parser.parse(bytes: Array("---\nkey: ".utf8) + [255] + Array("\n---\n\n# A\n".utf8)))
        let transformer = DocumentTransformer(), refused = transformer.combine([.init(bad)])
        #expect(refused.value == nil && refused.report.diagnostics.last?.code == "transform.invalid-payload")
        #expect(refused.report.diagnostics.last?.origin == nodes(bad, kind: FrontMatter.kind).first)
        #expect(transformer.combine([.init(bad)], options: .init(metadata: .omit)).status == .complete)
        var builder = GeneratedDocumentBuilder()
        let fm = try builder.append(.custom(kind: FrontMatter.kind, role: .block, attributes: ["format": .string("yaml"), "content": .string("")]))
        try builder.append(.paragraph, to: fm)
        #expect(transformer.combine([.init(DocumentServices(try builder.build()))], options: .init(metadata: .omit)).report.diagnostics.last?.code == "combine.invalid-metadata")
    }

    @Test func fragmentsOpaqueRetentionAndRenderingPolicyAreExplicit() throws {
        let a = view("# A\n\n[x](#a) ![i](#image)"), transformer = DocumentTransformer()
        let kept = transformer.combine([.init(a)])
        #expect(kept.report.diagnostics.filter { $0.code == "combine.fragment-preserved" }.count == 2)
        #expect(transformer.combine([.init(a)], options: .init(fragments: .refuseInternal)).value == nil)
        let common = DocumentServices(MarkdownParser().parse("Common"))
        #expect(transformer.combine([.init(a), .init(common)]).report.diagnostics.last?.code == "combine.rendering-policy")
        #expect(transformer.combine([.init(a), .init(common)], options: .init(renderingPolicy: [])).value?.document.renderingPolicy == [])
        let html = view("<a href='#hidden'>Hidden</a>\n")
        #expect(transformer.combine([.init(html)]).status == .refused)
        #expect(DocumentTransformer(options: .init(rawHTML: .retain)).combine([.init(html)], options: .init(fragments: .refuseInternal)).status == .complete)
    }

    @Test func invalidSelectionsAndEmptyInputsAreDeterministic() throws {
        let a = view("- Item\n\nText [link](/a)\n"), transformer = DocumentTransformer()
        for handle in [try #require(nodes(a, kind: .listItem).first), try #require(nodes(a, kind: .link).first)] {
            #expect(transformer.combine([.init(a, scope: .subtree(handle))]).report.diagnostics.last?.code == "combine.selection-context")
        }
        #expect(transformer.combine([.init(a, scope: .subtree(view("").root))]).status == .refused)
        let empty = try #require(transformer.combine([]).value)
        #expect(empty.document.nodes.count == 1 && empty.origins.isEmpty && empty.sourceRoots.isEmpty)
        #expect(transformer.combine([.init(view(""))]).status == .complete)
    }

    @Test func aggregateLimitsIncludeOriginalInputsAndGeneratedRoot() throws {
        let a = view("A"), inputs = [DocumentCombinationInput(a), .init(a)]
        for (limits, code) in [(DocumentTransformLimits(maximumSourceBytes: 1), "transform.limit.source"),
                               (.init(maximumNodes: 5), "transform.limit.nodes"),
                               (.init(maximumPayloadBytes: 3), "transform.limit.payload"),
                               (.init(maximumDepth: 1), "transform.limit.depth"),
                               (.init(maximumWork: 0), "transform.limit.work")] {
            let result = DocumentTransformer(limits: limits).combine(inputs)
            #expect(result.status == .limited && result.value == nil)
            #expect(result.report.diagnostics.last?.code == code)
        }
        #expect(DocumentTransformer(limits: .init(maximumNodes: 0)).combine(inputs).status == .refused)
        #expect(DocumentTransformer(limits: .init(maximumNodes: 1, maximumDepth: 0)).combine([]).status == .complete)
        let result = DocumentTransformer(limits: .init(maximumDiagnostics: 0)).combine([.init(view("A[^a].\n\n[^a]: Note.\n")), .init(view("B[^a].\n\n[^a]: Other.\n"))])
        #expect(result.status == .complete && !result.report.diagnosticsComplete && result.report.diagnostics.isEmpty)
    }

    @Test func everyCancellationCheckpointIsAtomicAndPlanExecutionRepeats() throws {
        let a = view("# A\n\nA[^a].\n\n[^a]: A[^b].\n\n[^b]: B[^a].\n"), transformer = DocumentTransformer()
        let inputs = [DocumentCombinationInput(a), .init(a)], count = Mutex(0)
        let plan = try #require(transformer.prepareCombination(inputs, cancellation: { count.withLock { $0 += 1 }; return false }).value)
        for checkpoint in 1...count.withLock({ $0 }) {
            let calls = Mutex(0), result = transformer.prepareCombination(inputs, cancellation: { calls.withLock { $0 += 1; return $0 >= checkpoint } })
            #expect(result.status == .cancelled && result.value == nil)
        }
        let executions = Mutex(0)
        let first = try #require(transformer.execute(plan, on: [a, a], cancellation: { executions.withLock { $0 += 1 }; return false }).value)
        for checkpoint in 1...executions.withLock({ $0 }) {
            let calls = Mutex(0), result = transformer.execute(plan, on: [a, a], cancellation: { calls.withLock { $0 += 1; return $0 >= checkpoint } })
            #expect(result.status == .cancelled && result.value == nil)
        }
        let second = try #require(DocumentTransformer(limits: .init(maximumWork: 0)).execute(plan, on: [a, a]).value)
        #expect(first.document.nodes == second.document.nodes && first.services.root != second.services.root)
        var limited = 0, completed = 0
        for work in stride(from: 0, through: 4000, by: 40) {
            let result = DocumentTransformer(limits: .init(maximumWork: work)).combine(inputs)
            if result.status == .limited { #expect(result.value == nil); limited += 1 }
            else { #expect(result.status == .complete); completed += 1 }
        }
        #expect(limited > 0 && completed > 0)
    }

    @Test func nonPreorderStorageCopiesLinkedTreeOrderAndRetainsOpaqueNativeBarriers() throws {
        let zero = SourceRange(0, 0)
        let document = try Document(source: [], nodes: [
            Node(data: .document, range: zero, firstChild: 3), Node(data: .text("Second"), range: zero),
            Node(data: .paragraph, range: zero, firstChild: 1),
            Node(data: .paragraph, range: zero, firstChild: 4, nextSibling: 2), Node(data: .text("First"), range: zero)
        ])
        let input = DocumentServices(document), output = try #require(DocumentTransformer().combine([.init(input)]).value)
        #expect(MarkdownWriter().write(output.document).markdown == "First\n\nSecond\n")
        var expected: [DocumentNodeHandle] = []
        _ = input.walk { if $0.isEntering && $0.node != input.root { expected.append($0.node) }; return .descend }
        #expect(output.origins.map(\.original) == expected)
        var builder = GeneratedDocumentBuilder()
        let math = try builder.append(.custom(kind: Math.blockKind, role: .block, attributes: ["format": .string("display"), "tex": .string("x")]))
        let p = try builder.append(.paragraph, to: math)
        try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline, attributes: ["label": .string("a")]), to: p)
        #expect(DocumentTransformer().combine([.init(DocumentServices(try builder.build()))]).report.diagnostics.last?.code == "combine.opaque-footnote")
    }

    @Test func importedHTMLHeadingMappingDestinationMappingAndCombinationRoundTrip() throws {
        let imported = try #require(HTMLReader().read("<h1>Imported</h1><p><a href='/old'>Text</a><img src='/image' alt='Alt'></p>").document)
        let transformer = DocumentTransformer()
        let headed = try #require(transformer.adjustHeadings(DocumentServices(imported), using: .shift(by: 1)).value)
        let mapped = try #require(transformer.mapDestinations(headed.services) { .replace("https://example.test" + $0.destination) }.value)
        let existing = DocumentServices(MarkdownParser().parse("# Existing\n\nBody.\n"))
        let output = try #require(transformer.combine([.init(existing), .init(mapped.services)]).value)
        #expect(try #require(output.services.blocks().value).compactMap(\.headingLevel) == [1, 2])
        #expect(output.document.nodes.compactMap { if case .link(let destination, _) = $0.data { return destination }; return nil } == ["https://example.test/old"])
        #expect(output.document.nodes.compactMap { if case .image(let destination, _) = $0.data { return destination }; return nil } == ["https://example.test/image"])
        let markdown = try #require(MarkdownWriter().write(output.document).markdown)
        #expect(MarkdownWriter().write(MarkdownParser().parse(markdown)).markdown == markdown)
    }
}
