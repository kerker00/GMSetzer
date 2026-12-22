import GMSetzer
import Testing

struct DocumentPartitionServiceTests {
    @Test func partitionsCoverEveryByteAndKeepRootBlocksAndNestedProtectedContentIntact() throws {
        let source = Array("\u{feff}intro\r\n\r\n# H\r\n\r\n```txt\r\nA\r\n```\r\n\r\n- one\r\n- two\r\n\r\n> quote\r\n>\r\n> ```\r\n> nested\r\n> ```\r\n\r\n| a |\r\n| - |\r\n| b |\r\n\r\nend\r\n".utf8)
        let services = DocumentServices(MarkdownParser(profile: .gfm).parse(bytes: source))
        let blocks = try #require(services.blocks().value)
        for maximum in [1, 8, 24, 1000] {
            let response = services.partitions(maximumBytes: maximum)
            #expect(response.isComplete)
            let parts = try #require(response.value)
            var bytes: [UInt8] = [], cursor = 0
            for part in parts {
                let range = try #require(part.source.ranges.first)
                #expect(range.lowerBound == cursor)
                #expect(part.source.ranges.count == 1)
                #expect(part.isOversized == (range.count > maximum))
                bytes += try #require(services.bytes(in: part.source).value)
                cursor = range.upperBound
            }
            #expect(cursor == source.count)
            #expect(bytes == source)
            for block in blocks where [.codeBlock, .table, .listItem, .blockQuote].contains(block.summary.kind) {
                let range = try #require(block.summary.source.ranges.first)
                #expect(parts.filter { $0.source.ranges.contains { $0.contains(range) } }.count == 1)
            }
        }
    }

    @Test func exactBudgetEmptyInputAndContextAreDeterministic() throws {
        let services = DocumentServices(MarkdownParser().parse("# A\n\nbody\n\n# B\n\nnext\n"))
        let first = try #require(services.partitions(maximumBytes: 5).value)
        let again = try #require(services.partitions(maximumBytes: 5).value)
        #expect(first.map(\.source.ranges) == again.map(\.source.ranges))
        #expect(first.map(\.headingContext) == again.map(\.headingContext))
        let sections = try #require(services.sections().value?.sections)
        #expect(first.contains { $0.headingContext == [sections[0].heading] })
        #expect(first.contains { $0.headingContext == [sections[1].heading] })
        #expect(DocumentServices(MarkdownParser().parse("")).partitions(maximumBytes: 1).value?.isEmpty == true)
        let exact = try #require(DocumentServices(MarkdownParser().parse("abc\n")).partitions(maximumBytes: 4).value)
        #expect(exact.count == 1 && exact[0].isOversized == false)
        #expect(services.partitions(maximumBytes: 0).status == .unsupported)
        #expect(services.partitions(maximumBytes: 2, control: .init(maximumEntries: 0)).status == .limited)
        #expect(services.partitions(maximumBytes: 2, control: .init(isCancelled: { true })).status == .cancelled)
    }

    @Test func arbitraryTreesCannotCreateScalarOrCRLFSplittingPartitions() throws {
        for source: [UInt8] in [[13, 10], [0xc3, 0xa4]] {
            let doc = try Document(source: source, nodes: [Node(data: .document, range: SourceRange(0, 2), firstChild: 1),
                Node(data: .paragraph, range: SourceRange(0, 1))])
            let result = DocumentServices(doc).partitions(maximumBytes: 1)
            #expect(result.status == .unsupported)
            #expect(result.issues.first?.code == "partition.invalidBoundary")
        }
        let malformed: [UInt8] = [0xef, 0xbb, 0xbf, 35, 32, 0xff, 13, 10]
        let services = DocumentServices(MarkdownParser().parse(bytes: malformed))
        let parts = try #require(services.partitions(maximumBytes: 1).value)
        #expect(parts.flatMap { services.bytes(in: $0.source).value ?? [] } == malformed)
    }
}
