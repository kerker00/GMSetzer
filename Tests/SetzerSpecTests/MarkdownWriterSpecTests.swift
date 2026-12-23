import GMSetzer
import Testing

struct MarkdownWriterSpecTests {
    @Test func specificationRoundTrips() throws {
        for (resource, gfm) in [("commonmark-0.31.2", false), ("gfm-0.29", true)] {
            let parser = MarkdownParser(profile: gfm ? .gfm : .commonMark)
            let writer = MarkdownWriter(options: .init(flavor: gfm ? .gfm : .commonMark))
            var refused: [Int] = []
            for example in try SpecTests.examples(resource) {
                let input = parser.parse(example.markdown)
                let result = writer.write(input)
                guard let output = result.markdown else {
                    refused.append(example.example)
                    print("WRITER_REFUSED \(resource) #\(example.example) \(String(reflecting: example.markdown)) \(result.report.diagnostics.map(\.code))")
                    continue
                }
                #expect(HTMLRenderer.conformance.render(parser.parse(output)) == HTMLRenderer.conformance.render(input),
                        "\(resource) #\(example.example)")
                #expect(writer.write(parser.parse(output)).markdown == output, "Stable output \(resource) #\(example.example)")
            }
            print("Writer \(resource): refused IDs \(refused)")
            #expect(refused.isEmpty)
        }
    }
}
