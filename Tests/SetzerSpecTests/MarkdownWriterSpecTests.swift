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

    @Test func existingExtensionProfileRoundTripsSpecificationInputs() throws {
        let registry = [FrontMatter.implementation, Footnotes.implementation, Math.implementation,
                        Alert.implementation, Callout.implementation]
        for (resource, gfm) in [("commonmark-0.31.2", false), ("gfm-0.29", true)] {
            let profile = Profile(name: "writer-extensions", extensions:
                (gfm ? Profile.gfm.extensions : []) + registry.map { ExtensionConfiguration($0.identifier) })
            let parser = MarkdownParser(profile: profile, extensions: registry)
            let writer = MarkdownWriter(options: .init(flavor: gfm ? .gfm : .commonMark, extensions: .all))
            var refused: [Int] = []
            for example in try SpecTests.examples(resource) {
                let result = writer.write(parser.parse(example.markdown))
                guard let output = result.markdown else { refused.append(example.example); continue }
                #expect(writer.write(parser.parse(output)).markdown == output, "Stable extension output \(resource) #\(example.example)")
            }
            // This is writer stress coverage under an optional grammar, separate
            // from the protected strict CommonMark/GFM conformance checks.
            print("Extension writer \(resource): refused IDs \(refused)")
            #expect(refused.isEmpty)
        }
    }

}
