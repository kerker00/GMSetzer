import GMSetzer
import Testing
import Synchronization

struct DestinationTransformTests {
    private func view(_ text: String) -> DocumentServices { DocumentServices(MarkdownParser(profile: .gfm).parse(text)) }
    private func destinations(_ document: Document) -> [String] {
        document.nodes.compactMap { if case .link(let destination, _) = $0.data { return destination }; return nil }
    }
    private func generated(_ destination: String, image: Bool = false) throws -> DocumentServices {
        var builder = GeneratedDocumentBuilder()
        let paragraph = try builder.append(.paragraph)
        let link = try builder.append(image ? .image(destination: destination, title: "title") : .link(destination: destination, title: "title"), to: paragraph)
        try builder.append(.text("Label"), to: link)
        return DocumentServices(try builder.build())
    }

    @Test func decodedTypedCallbacksAreFrozenAndChangeOnlyDestinations() throws {
        let source = "# A\n\n[a](/a?x=1&amp;y=2 \"Title\") ![b](/b) [ref]\n\n[ref]: /c \"Ref\"\n"
        let input = view(source), calls = Mutex<[DocumentDestinationContext]>([]), transformer = DocumentTransformer()
        let prepared = transformer.prepare(input, destinations: { context in
            calls.withLock { $0.append(context) }
            return .replace("https://example.test" + context.destination)
        })
        let plan = try #require(prepared.value)
        #expect(calls.withLock { $0.map(\.destination) } == ["/a?x=1&y=2", "/b", "/c"])
        #expect(calls.withLock { $0.map(\.kind) } == [.link, .image, .link])
        #expect(calls.withLock { $0.map(\.title) } == ["Title", nil, "Ref"])
        #expect(plan.destinationEdits.map(\.node) == calls.withLock { $0.map(\.node) })
        #expect(plan.headingEdits.isEmpty)
        for _ in 0..<2 {
            let result = transformer.execute(plan, on: input), output = try #require(result.value)
            #expect(result.report == prepared.report)
            #expect(output.document.source.isEmpty && output.document.tokens == nil)
            #expect(output.origins.count == output.document.nodes.count)
            for (old, new) in zip(MarkdownParser(profile: .gfm).parse(source).nodes, output.document.nodes) {
                switch old.data {
                case .link(_, let title):
                    if case .link(let destination, let actual) = new.data { #expect(destination.hasPrefix("https://example.test/") && actual == title) }
                    else { Issue.record("Expected link") }
                case .image(_, let title):
                    if case .image(let destination, let actual) = new.data { #expect(destination == "https://example.test/b" && actual == title) }
                    else { Issue.record("Expected image") }
                default: #expect(old.data == new.data)
                }
                #expect(old.firstChild == new.firstChild && old.nextSibling == new.nextSibling)
            }
            let writer = MarkdownWriter(options: .init(flavor: .gfm)), markdown = try #require(writer.write(output.document).markdown)
            let reparsed = view(markdown)
            #expect(try #require(reparsed.links().value).map(\.destination) == ["https://example.test/a?x=1&y=2", "https://example.test/c"])
            #expect(writer.write(MarkdownParser(profile: .gfm).parse(markdown)).markdown == markdown)
        }
        #expect(calls.withLock { $0.count } == 3)
        #expect(try #require(input.links().value).map(\.destination) == ["/a?x=1&y=2", "/c"])
        #expect(transformer.execute(plan, on: view(source)).status == .refused)
    }

    @Test func scopesUseOriginalOwnedBoundariesAndKeepTheRest() throws {
        let input = view("# A\n\n[a](/a)\n\n## B\n\n[b](/b)\n\n# C\n\n[c](/c)\n")
        let headings = try #require(input.blocks().value).filter { $0.headingLevel != nil }
        let transformer = DocumentTransformer()
        for (include, expected) in [(true, ["new/a", "new/b", "/c"]), (false, ["new/a", "/b", "/c"])] {
            let output = try #require(transformer.mapDestinations(input, scope: .section(startingAt: headings[0].summary.node, includeSubsections: include)) { .replace("new" + $0.destination) }.value)
            #expect(destinations(output.document) == expected)
        }
        let link = try #require(input.links().value?.first?.node)
        let output = try #require(transformer.mapDestinations(input, scope: .subtree(link)) { _ in .replace("/only") }.value)
        #expect(destinations(output.document) == ["/only", "/b", "/c"])
        #expect(transformer.prepare(input, destinations: { _ in .keep }, scope: .subtree(view("").root)).value == nil)
        #expect(transformer.prepare(input, destinations: { _ in .keep }, scope: .section(startingAt: link)).status == .refused)
        #expect(transformer.mapDestinations(view("text")) { _ in .refuse }.status == .complete)
    }

    @Test(arguments: ["javascript:alert(1)", "data:image/png,x", "https://a\\b", "https://a\n", "\u{7f}/x", "  javascript:x"])
    func unsafeOriginalsRefuseBeforeCallback(destination: String) throws {
        let calls = Mutex(0), input = try generated(destination)
        let result = DocumentTransformer().prepare(input, destinations: { _ in calls.withLock { $0 += 1 }; return .replace("/safe") })
        #expect(result.status == .refused && result.value == nil)
        #expect(result.report.diagnostics.last?.code == "transform.unsafe-destination")
        #expect(calls.withLock { $0 } == 0)
    }

    @Test func uriRolesReplacementAdmissionAndNoSecondDecoding() throws {
        let transformer = DocumentTransformer()
        for replacement in ["javascript:x", "data:x", "https://x\\y", "https://x\u{0}"] {
            let result = transformer.mapDestinations(try generated("/old")) { _ in .replace(replacement) }
            #expect(result.value == nil && result.report.diagnostics.last?.code == "transform.unsafe-replacement")
        }
        #expect(transformer.mapDestinations(try generated("mailto:a@b", image: true)) { _ in .keep }.status == .refused)
        #expect(transformer.mapDestinations(try generated("mailto:a@b")) { _ in .keep }.status == .complete)
        let custom = try #require(HTMLURLScheme(rawValue: "asset"))
        #expect(transformer.mapDestinations(try generated("asset:one"), policy: .init(allowedLinkSchemes: [custom])) { _ in .replace("asset:two") }.status == .complete)
        for relative in ["", "#target", "//host/path", "a/b", "%6Aavascript%3Ax", "&colon;x"] {
            #expect(transformer.mapDestinations(try generated(relative)) { _ in .keep }.status == .complete)
            #expect(transformer.mapDestinations(try generated(relative), policy: .init(allowsRelativeDestinations: false)) { _ in .keep }.status == .refused)
        }
        let kept = try #require(transformer.mapDestinations(view("[a](/x?y=&amp;amp;z)")) { .replace($0.destination) }.value)
        #expect(destinations(kept.document) == ["/x?y=&amp;z"])
        #expect(transformer.prepare(try generated("/ok"), destinations: { _ in .refuse }).report.diagnostics.last?.code == "transform.destination-refused")
        let nfc = "/\u{e9}", nfd = "/e\u{301}"
        let plan = try #require(transformer.prepare(try generated(nfc), destinations: { _ in .replace(nfd) }).value)
        #expect(plan.destinationEdits.count == 1)
        #expect(plan.destinationEdits[0].replacement.utf8.elementsEqual(nfd.utf8))
    }

    @Test func opaquePayloadsAreRetainedWithoutCallbacksOrHiddenEdits() throws {
        var builder = GeneratedDocumentBuilder()
        let opaque = try builder.append(.custom(kind: .init("opaque"), role: .block, attributes: ["url": .string("javascript:x")]))
        let p = try builder.append(.paragraph, to: opaque)
        try builder.append(.link(destination: "javascript:hidden", title: nil), to: p)
        try builder.append(.htmlBlock(.init(kind: .completeTag, literal: "<a href='javascript:x'>link</a>\n")))
        let document = try builder.build(), input = DocumentServices(document), calls = Mutex(0)
        let transformer = DocumentTransformer(options: .init(rawHTML: .retain, unknownCustomNodes: .retain))
        let output = try #require(transformer.mapDestinations(input) { _ in calls.withLock { $0 += 1 }; return .refuse }.value)
        #expect(calls.withLock { $0 } == 0 && output.document.nodes.map(\.data) == document.nodes.map(\.data))
        var handle: DocumentNodeHandle?
        _ = input.walk { if $0.isEntering && $0.kind == .link { handle = $0.node }; return .descend }
        let hidden = try #require(handle)
        #expect(transformer.prepare(input, destinations: { _ in .keep }, scope: .subtree(hidden)).status == .refused)
    }

    @Test func admissionAndReplacementBudgetsPrecedePublication() throws {
        let calls = Mutex(0), input = try generated("/old")
        let limited = DocumentTransformer(limits: .init(maximumPayloadBytes: 2)).prepare(input, destinations: { _ in calls.withLock { $0 += 1 }; return .keep })
        #expect(limited.status == .limited && calls.withLock { $0 } == 0)
        let oversized = DocumentTransformer(limits: .init(maximumPayloadBytes: 64)).prepare(input, destinations: { _ in .replace(String(repeating: "a", count: 100)) })
        #expect(oversized.value == nil && oversized.report.diagnostics.last?.code == "transform.limit.payload")
        let scheme = try #require(HTMLURLScheme(rawValue: String(repeating: "a", count: 129)))
        #expect(DocumentTransformer().prepare(input, destinations: { _ in .keep }, policy: .init(allowedLinkSchemes: [scheme])).report.diagnostics.last?.code == "transform.invalid-uri-policy")
        let plan = try #require(DocumentTransformer(limits: .init(maximumDiagnostics: 0)).prepare(input, destinations: { _ in .replace("/new") }).value)
        let result = DocumentTransformer().execute(plan, on: input)
        #expect(result.status == .complete && result.report.diagnosticCount == 1 && result.report.diagnostics.isEmpty)
        #expect(plan.destinationEdits.count == 1)
    }

    @Test func cancellationAtEveryMappingCheckpointAndWorkBoundsAreAtomic() throws {
        let input = view("[a](/a) ![b](/b)"), transformer = DocumentTransformer(), count = Mutex(0)
        let plan = try #require(transformer.prepare(input, destinations: { .replace("new" + $0.destination) }, cancellation: { count.withLock { $0 += 1 }; return false }).value)
        for checkpoint in 1...count.withLock({ $0 }) {
            let calls = Mutex(0)
            let result = transformer.prepare(input, destinations: { .replace("new" + $0.destination) }, cancellation: { calls.withLock { $0 += 1; return $0 >= checkpoint } })
            #expect(result.value == nil && result.status == .cancelled)
        }
        let executeCount = Mutex(0)
        #expect(transformer.execute(plan, on: input, cancellation: { executeCount.withLock { $0 += 1 }; return false }).status == .complete)
        for checkpoint in 1...executeCount.withLock({ $0 }) {
            let calls = Mutex(0)
            #expect(transformer.execute(plan, on: input, cancellation: { calls.withLock { $0 += 1; return $0 >= checkpoint } }).status == .cancelled)
        }
        var limited = 0, complete = 0
        for work in stride(from: 0, through: 600, by: 5) {
            let result = DocumentTransformer(limits: .init(maximumWork: work)).mapDestinations(input) { .replace("new" + $0.destination) }
            if result.status == .limited { #expect(result.value == nil); limited += 1 }
            else { #expect(result.status == .complete); complete += 1 }
        }
        #expect(limited > 0 && complete > 0)
    }
}
