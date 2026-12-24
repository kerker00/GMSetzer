import GMSetzer
import Testing

struct TransformFeedbackTests {
    private func metadataHandle(_ services: DocumentServices) throws -> DocumentNodeHandle {
        var handle: DocumentNodeHandle?
        _ = services.walk { if $0.isEntering && $0.kind == FrontMatter.kind { handle = $0.node }; return .descend }
        return try #require(handle)
    }
    @Test func metadataDecodingRefusalIdentifiesItsOriginalNode() throws {
        let document = MarkdownWriterExtensionTests.parser(.frontMatter)
            .parse(bytes: Array("---\nkey: ".utf8) + [255] + Array("\n---\n".utf8))
        let services = DocumentServices(document), handle = try metadataHandle(services)
        let result = DocumentTransformer().prepare(services)
        #expect(result.value == nil && result.status == .refused)
        #expect(result.report.diagnostics.last?.code == "transform.invalid-payload")
        #expect(result.report.diagnostics.last?.origin == handle)
        #expect(services.source(of: try #require(result.report.diagnostics.last?.origin)).isComplete)
    }
    @Test func generatedMetadataIsAdmittedBeforeMaterialization() throws {
        var builder = GeneratedDocumentBuilder()
        try builder.appendFrontMatter(format: .yaml, content: String(repeating: "x", count: 99) + "\n")
        let services = DocumentServices(try builder.build()), handle = try metadataHandle(services)
        let limited = DocumentTransformer(limits: .init(maximumPayloadBytes: 32)).prepare(services)
        #expect(limited.value == nil && limited.status == .limited)
        #expect(limited.report.diagnosticCount == 1)
        #expect(limited.report.diagnostics.last?.origin == handle)
        let exact = FrontMatter.kind.name.utf8.count + 2 + "format".utf8.count + "yaml".utf8.count + "content".utf8.count + 100
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: exact)).copy(services).status == .complete)
        #expect(DocumentTransformer(limits: .init(maximumPayloadBytes: exact - 1)).copy(services).status == .limited)
    }
    @Test func nativeCatalogFollowsDescriptorsAndPreservesBodyBoundaries() {
        let declared = NativeExtensions.implementations.reduce(into: Set<NodeKind>()) { $0.formUnion($1.descriptor.nodeKinds) }
        #expect(NativeExtensions.nodeKinds == declared)
        #expect(NativeExtensions.nodeKinds.contains(Callout.titleKind))
        #expect(!NativeExtensions.nodeKinds.contains(NodeKind("foreign.custom")))
        #expect(NativeExtensions.markdownBodyKinds.isSubset(of: declared))
        #expect(!NativeExtensions.markdownBodyKinds.contains(Math.blockKind))
        #expect(!NativeExtensions.markdownBodyKinds.contains(Callout.titleKind))
    }
}
