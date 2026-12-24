import GMSetzer
import Testing
import Synchronization

struct DocumentTransformTests {
    private func view(_ text: String) -> DocumentServices {
        DocumentServices(MarkdownParser(profile: .gfm, collectSyntaxDetails: true).parse(text))
    }

    @Test(arguments: ["", "# Title\r\n\r\nA **bold** [link](/a \"Title\") and ![image](/i).\r\n",
                      "- [x] One\n- Two\n\n> ## Nested\n> Quote\n\n| a | b |\n| :- | -: |\n| x | y |\n",
                      "[a]: /url \"title\"\n\n[a] and `code`\n\n```swift\nlet a = 1\n```\n"])
    func copyPreservesSemanticsAndDropsAllSourceAttribution(text: String) throws {
        let parser = MarkdownParser(profile: .gfm, collectSyntaxDetails: true)
        let original = parser.parse(text), services = DocumentServices(original)
        let originalNodes = original.nodes, originalTokens = original.tokens
        let result = DocumentTransformer().copy(services)
        #expect(result.status == .complete)
        let output = try #require(result.value)
        #expect(output.document.source.isEmpty)
        #expect(output.document.tokens == nil)
        #expect(output.document.diagnostics.isEmpty)
        #expect(output.document.renderingPolicy == original.renderingPolicy)
        #expect(output.document.nodes.map(\.data) == original.nodes.map(\.data))
        #expect(output.document.nodes.map(\.firstChild) == original.nodes.map(\.firstChild))
        #expect(output.document.nodes.map(\.nextSibling) == original.nodes.map(\.nextSibling))
        #expect(output.document.nodes.allSatisfy { $0.range == SourceRange(0, 0) && $0.sourceSegments.isEmpty })
        #expect(original.nodes == originalNodes && original.tokens == originalTokens)
        #expect(original.source == Array(text.utf8))
        let writer = MarkdownWriter(options: .init(flavor: .gfm))
        #expect(writer.write(output.document).markdown == writer.write(original).markdown)
        let markdown = try #require(writer.write(output.document).markdown)
        #expect(writer.write(parser.parse(markdown)).markdown == markdown)
        #expect(result.report.diagnostics.isEmpty)
    }

    @Test func planIsBoundToOneViewAndProvenanceCrossesOnlyExplicitly() throws {
        let source = view("# Heading\n\nText.\n"), copy = source
        let transformer = DocumentTransformer()
        let plan = try #require(transformer.prepare(source).value)
        #expect(plan.inputRoot == source.root)
        for foreign in [view("# Heading\n\nText.\n"), view("# Changed\n"),
                        DocumentServices(MarkdownParser(profile: .gfm).parse("# Heading\n\nText.\n"))] {
            let failed = transformer.execute(plan, on: foreign)
            #expect(failed.status == .refused && failed.value == nil)
            #expect(failed.report.diagnostics.last?.code == "transform.foreign-view")
        }
        let a = try #require(transformer.execute(plan, on: copy).value)
        let b = try #require(transformer.execute(plan, on: source).value)
        #expect(a.services.root != b.services.root)
        #expect(a.services.root != source.root)
        #expect(a.document.nodes == b.document.nodes)
        #expect(a.origins.count == a.document.nodes.count)
        #expect(Set(a.origins.map(\.generated)).count == a.origins.count)
        #expect(Set(a.origins.map(\.original)).count == a.origins.count)
        #expect(a.origins.first?.original == source.root)
        #expect(a.origins.first?.generated == a.services.root)
        for mapping in a.origins {
            #expect(source.source(of: mapping.original).isComplete)
            #expect(a.services.source(of: mapping.generated).isComplete)
            #expect(a.services.source(of: mapping.original).status == .invalidSelection)
            #expect(source.source(of: mapping.generated).status == .invalidSelection)
        }
        #expect(transformer.execute(plan, on: a.services).status == .refused)
    }

    @Test func preflightAndConvenienceSharePolicyAndDeterministicReports() throws {
        var builder = GeneratedDocumentBuilder()
        try builder.append(.htmlBlock(.init(kind: .completeTag, literal: "<div></div>\n")))
        try builder.append(.custom(kind: .init("example.opaque"), role: .block,
                                   attributes: ["z": .array([.integer(3), .boolean(true)]), "a": .string("data")]),
                           fallbackLiteral: "fallback")
        let input = try builder.build(), services = DocumentServices(input)
        let transformer = DocumentTransformer(options: .init(rawHTML: .retain, unknownCustomNodes: .retain))
        let prepared = transformer.prepare(services), plan = try #require(prepared.value)
        let result = transformer.execute(plan, on: services), copied = transformer.copy(services)
        #expect(prepared.report == result.report)
        #expect(copied.report == result.report)
        #expect(result.report.diagnostics.map(\.code) == ["transform.raw-html-retained", "transform.custom-node-retained"])
        #expect(result.report.diagnostics.allSatisfy { $0.action == .retained })
        let output = try #require(result.value)
        #expect(output.document.nodes.map(\.data) == input.nodes.map(\.data))
        #expect(output.document.customLeafFallbacks == input.customLeafFallbacks)
        // Execution uses the frozen plan, even when called on another transformer.
        #expect(DocumentTransformer(limits: .init(maximumWork: 0)).execute(plan, on: services).status == .complete)
    }

    @Test func retentionDefaultsRefuseOpaqueContentAndNeverInterpretHiddenDestinations() throws {
        for data: NodeData in [.htmlInline("<a href='javascript:x'># hidden</a>"),
                               .htmlBlock(.init(kind: .rawText, literal: "<script>alert(1)</script>\n")),
                               .custom(kind: .init("example.opaque"), role: .block,
                                       attributes: ["destination": .string("javascript:x"), "heading": .integer(9)])] {
            var builder = GeneratedDocumentBuilder()
            let parent = data.role == .inline ? try builder.append(.paragraph) : 0
            try builder.append(data, to: parent)
            let document = try builder.build(), services = DocumentServices(document)
            let refused = DocumentTransformer().copy(services)
            #expect(refused.status == .refused && refused.value == nil)
            let kept = DocumentTransformer(options: .init(rawHTML: .retain, unknownCustomNodes: .retain)).copy(services)
            #expect(kept.value?.document.nodes.map(\.data) == document.nodes.map(\.data))
        }
        // Existing decoded destinations are retained, not newly approved by a URI policy.
        let links = view("[link](javascript:alert)\n")
        #expect(DocumentTransformer().copy(links).status == .complete)
    }

    @Test func nativeExtensionsMaterializeMetadataAndPreserveOpaqueTeXAndReferences() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let original = parser.parse("---\r\ntitle: Ä\r\n---\r\n\r\n# $x$\n\n> [!note]- T\n> Body[^a].\n\n[^a]: A[^b].\n\n[^b]: B[^a].\n")
        let result = DocumentTransformer().copy(DocumentServices(original))
        let generated = try #require(result.value?.document, "\(result.report.diagnostics)")
        #expect(result.report.diagnostics.map(\.code) == ["transform.front-matter-materialized"])
        #expect(result.report.diagnostics.first?.action == .normalized)
        let metadata = try #require(generated.nodes.first { $0.kind == FrontMatter.kind })
        if case .custom(_, _, let attrs) = metadata.data {
            #expect(attrs == ["format": .string("yaml"), "content": .string("title: Ä\r\n")])
        } else { Issue.record("Expected front matter") }
        let writer = MarkdownWriter(options: .init(extensions: .all))
        let actual = try #require(writer.write(generated).markdown)
        #expect(actual == writer.write(original).markdown)
        #expect(writer.write(parser.parse(actual)).markdown == actual)
        // A second source-free copy already has semantic metadata; no new normalization.
        let again = DocumentTransformer().copy(DocumentServices(generated))
        #expect(again.status == .complete && again.report.diagnostics.isEmpty)
        #expect(again.value?.document.nodes == generated.nodes)
    }

    @Test func invalidMetadataAndIncompleteParseRefuse() throws {
        let parser = MarkdownWriterExtensionTests.parser(.frontMatter)
        let invalid = parser.parse(bytes: Array("---\nkey: ".utf8) + [255] + Array("\n---\n".utf8))
        #expect(DocumentTransformer().copy(DocumentServices(invalid)).status == .refused)
        var builder = GeneratedDocumentBuilder()
        try builder.append(.custom(kind: FrontMatter.kind, role: .block, attributes: ["format": .string("invalid")]))
        #expect(DocumentTransformer().prepare(DocumentServices(try builder.build())).status == .refused)
        var oversizedKeys = GeneratedDocumentBuilder()
        try oversizedKeys.append(.custom(kind: FrontMatter.kind, role: .block,
            attributes: ["format": .string("yaml"), String(repeating: "x", count: 100): .string("data")]))
        let metadataResult = DocumentTransformer().prepare(DocumentServices(try oversizedKeys.build()))
        #expect(metadataResult.value == nil && metadataResult.status == .refused)
        #expect(metadataResult.report.diagnostics.last?.origin != nil)
        let nodes = [Node(data: .document, range: SourceRange(0, 0))]
        let incomplete = try Document(source: [], nodes: nodes, diagnostics: [.init(.nestingLimitExceeded(1), range: SourceRange(0, 0))])
        let result = DocumentTransformer().copy(DocumentServices(incomplete))
        #expect(result.value == nil && result.status == .refused)
        #expect(result.report.diagnostics.last?.code == "transform.incomplete-input")
    }

    @Test func everyBoundRefusesOrLimitsWithoutPartialValues() throws {
        let input = view("# Heading\n\nBody\n")
        for limits in [DocumentTransformLimits(maximumSourceBytes: -1), .init(maximumPayloadBytes: -1),
                       .init(maximumNodes: 0), .init(maximumDepth: -1), .init(maximumDepth: 257),
                       .init(maximumWork: -1), .init(maximumDiagnostics: -1)] {
            let result = DocumentTransformer(limits: limits).prepare(input)
            #expect(result.value == nil && result.status == .refused)
            #expect(result.report.diagnosticCount == 1)
        }
        for (limits, code) in [(DocumentTransformLimits(maximumSourceBytes: 0), "transform.limit.source"),
                               (.init(maximumPayloadBytes: 0), "transform.limit.payload"),
                               (.init(maximumNodes: 1), "transform.limit.nodes"),
                               (.init(maximumDepth: 1), "transform.limit.depth"),
                               (.init(maximumWork: 0), "transform.limit.work")] {
            let result = DocumentTransformer(limits: limits).copy(input)
            #expect(result.value == nil && result.status == .limited)
            #expect(result.report.diagnostics.last?.code == code)
        }
        let empty = view("")
        #expect(DocumentTransformer(limits: .init(maximumSourceBytes: 0, maximumPayloadBytes: 0, maximumNodes: 1, maximumDepth: 0)).copy(empty).status == .complete)
        let bytes = view("é")
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: 2)).copy(bytes).status == .complete)
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: 1)).copy(bytes).status == .limited)
    }

    @Test func recursiveAttributesFallbacksReferencePayloadsAndMetadataAreBounded() throws {
        var deep = SyntaxValue.string("x")
        for _ in 0..<12 { deep = .object(["key": .array([deep])]) }
        var builder = GeneratedDocumentBuilder()
        try builder.append(.custom(kind: .init("opaque"), role: .block, attributes: ["deep": deep]))
        let retain = DocumentTransformOptions(unknownCustomNodes: .retain)
        var named = GeneratedDocumentBuilder()
        try named.append(.custom(kind: .init(String(repeating: "x", count: 100)), role: .block, attributes: [:]))
        let oversizedName = DocumentTransformer(options: retain, limits: .init(maximumPayloadBytes: 10))
            .prepare(DocumentServices(try named.build()))
        #expect(oversizedName.status == .limited && oversizedName.value == nil)
        // No retention decision is made before the kind name has been admitted.
        #expect(oversizedName.report.diagnosticCount == 1)
        #expect(oversizedName.report.diagnostics.last?.code == "transform.limit.payload")
        #expect(DocumentTransformer(options: retain, limits: .init(maximumDepth: 4)).copy(DocumentServices(try builder.build())).status == .limited)
        var fallback = GeneratedDocumentBuilder()
        try fallback.append(.custom(kind: .init("x"), role: .block, attributes: [:]), fallbackLiteral: String(repeating: "z", count: 100))
        #expect(DocumentTransformer(options: retain, limits: .init(maximumPayloadBytes: 99)).copy(DocumentServices(try fallback.build())).status == .limited)
        var reference = GeneratedDocumentBuilder()
        try reference.append(.referenceDefinition(.init(rawLabel: "r", rawDestination: String(repeating: "x", count: 100))))
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: 100)).copy(DocumentServices(try reference.build())).status == .limited)
        let frontMatter = MarkdownWriterExtensionTests.parser(.frontMatter).parse("---\nkey: " + String(repeating: "x", count: 100) + "\n---\n")
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: 10)).copy(DocumentServices(frontMatter)).status == .limited)
    }

    @Test func cancellationAtEveryCheckpointPublishesNoPartialPlanOrSnapshot() throws {
        let services = view("# A\n\nBody [link](/url).\n"), transformer = DocumentTransformer()
        let prepareCalls = Mutex(0)
        let prepared = transformer.prepare(services) { prepareCalls.withLock { $0 += 1 }; return false }
        let plan = try #require(prepared.value), count = prepareCalls.withLock { $0 }
        #expect(count > 3)
        for checkpoint in 1...count {
            let calls = Mutex(0)
            let result = transformer.prepare(services) { calls.withLock { $0 += 1; return $0 >= checkpoint } }
            #expect(result.status == .cancelled && result.value == nil)
        }
        let executeCalls = Mutex(0)
        #expect(transformer.execute(plan, on: services) { executeCalls.withLock { $0 += 1 }; return false }.status == .complete)
        for checkpoint in 1...executeCalls.withLock({ $0 }) {
            let calls = Mutex(0)
            let result = transformer.execute(plan, on: services) { calls.withLock { $0 += 1; return $0 >= checkpoint } }
            #expect(result.status == .cancelled && result.value == nil)
            #expect(result.report.diagnostics.last?.code == "transform.cancelled")
        }
        #expect(transformer.copy(services, cancellation: { true }).value == nil)
    }

    @Test func workExhaustionDuringExecutionNeverReturnsPreparedPartialState() throws {
        let services = view("# A\n\nBody [link](/url).\n")
        var planningLimits = 0, executionLimits = 0, completed = 0
        for work in 0...200 {
            let transformer = DocumentTransformer(limits: .init(maximumWork: work))
            let prepared = transformer.prepare(services)
            guard let plan = prepared.value else {
                #expect(prepared.status == .limited)
                planningLimits += 1
                continue
            }
            let result = transformer.execute(plan, on: services)
            if result.status == .limited {
                #expect(result.value == nil)
                #expect(result.report.diagnostics.last?.code == "transform.limit.work")
                executionLimits += 1
            } else {
                #expect(result.status == .complete && result.value != nil)
                completed += 1
            }
        }
        #expect(planningLimits > 0 && executionLimits > 0 && completed > 0)
    }

    @Test func diagnosticTruncationIsIndependentOfCompletionAndTotals() throws {
        let input = view("<div></div>\n\n<section></section>\n")
        for cap in [0, 1, 2, 10] {
            let transformer = DocumentTransformer(options: .init(rawHTML: .retain), limits: .init(maximumDiagnostics: cap))
            let result = transformer.copy(input)
            #expect(result.status == .complete)
            #expect(result.report.diagnosticCount == 2)
            #expect(result.report.diagnostics.count == min(cap, 2))
            #expect(result.report.diagnosticsComplete == (cap >= 2))
        }
        let refused = DocumentTransformer(limits: .init(maximumDiagnostics: 0)).copy(input)
        #expect(refused.status == .refused && refused.value == nil)
        #expect(refused.report.diagnosticCount == 1 && refused.report.diagnostics.isEmpty)
    }

    @Test func nonPreorderStorageKeepsTopologyAndPreorderProvenance() throws {
        let zero = SourceRange(0, 0)
        let nodes = [Node(data: .document, range: zero, firstChild: 2),
                     Node(data: .text("second"), range: zero),
                     Node(data: .paragraph, range: zero, firstChild: 4, nextSibling: 3),
                     Node(data: .paragraph, range: zero, firstChild: 1),
                     Node(data: .text("first"), range: zero)]
        let document = try Document(source: [], nodes: nodes), services = DocumentServices(document)
        let result = try #require(DocumentTransformer().copy(services).value)
        #expect(result.document.nodes == nodes)
        var originalOrder: [DocumentNodeHandle] = []
        #expect(services.walk { if $0.isEntering { originalOrder.append($0.node) }; return .descend }.isComplete)
        #expect(result.origins.map(\.original) == originalOrder)
        #expect(MarkdownWriter().write(result.document).markdown == "first\n\nsecond\n")
    }
}
