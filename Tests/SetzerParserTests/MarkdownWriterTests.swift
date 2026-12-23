import GMSetzer
import Testing

struct MarkdownWriterTests {
    @Test(arguments: ["", "# Hello\n\nText & *emphasis* and **strong**.\n", "> Quote\n>\n> - one\n> - two\n",
        "7. one\n8. two\n", "- first\n\n- second\n", "a  \nb\nc\n", "` a ` and `` a`b ``\n",
        "~~~ swift\nlet a = \"```\"\n~~~\n", "[a][ref]\n\n[ref]: /path \"title\"\n",
        "![alt *em*](img.png \"caption\")\n", "<span>a</span>\n", "---\n",
        "***bold and italic***\n", "[literal](<a b> \"A &amp; B\")\n"])
    func commonMarkRoundTrips(_ input: String) throws {
        let document = MarkdownParser().parse(input)
        let result = MarkdownWriter().write(document)
        let output = try #require(result.markdown, "\(input): \(result.report.diagnostics)")
        #expect(result.status == .complete)
        #expect(HTMLRenderer.conformance.render(MarkdownParser().parse(output)) == HTMLRenderer.conformance.render(document))
        #expect(MarkdownWriter().write(MarkdownParser().parse(output)).markdown == output)
    }

    @Test func gfmAndOptionCombinations() throws {
        let input = "3. first\n4. second\n\n- [x] done\n- [ ] pending\n\n| A | B |\n| :--- | ---: |\n| ~~x~~ | `a\\|b` |\n"
        let document = MarkdownParser(profile: .gfm).parse(input)
        for bullet in [MarkdownWriterOptions.Bullet.dash, .plus, .asterisk] {
            for indentation in [2, 3, 4] {
                let options = MarkdownWriterOptions(flavor: .gfm, indentation: indentation, bullet: bullet,
                    orderedDelimiter: .parenthesis, incrementOrderedMarkers: false, fence: .tilde, minimumFenceLength: 4)
                let result = MarkdownWriter(options: options).write(document)
                let output = try #require(result.markdown, "\(result.report.diagnostics)")
                #expect(output.contains("3)"))
                #expect(MarkdownWriter(options: options).write(MarkdownParser(profile: .gfm).parse(output)).markdown == output)
            }
        }
        #expect(MarkdownWriter().write(document).status == .refused)
    }

    @Test func generatedTreesAndCustomLossReports() throws {
        var builder = GeneratedDocumentBuilder()
        let p = try builder.append(.paragraph)
        try builder.append(.text("# literal & [text] | www.example.com"), to: p)
        let document = try builder.build()
        #expect(document.source.isEmpty && document.tokens == nil)
        let result = MarkdownWriter().write(document)
        let output = try #require(result.markdown)
        #expect(HTMLRenderer().render(MarkdownParser().parse(output)) == "<p># literal &amp; [text] | www.example.com</p>\n")

        var custom = GeneratedDocumentBuilder()
        try custom.append(.custom(kind: NodeKind("test.opaque"), role: .block, attributes: [:]), fallbackLiteral: "kept")
        let tree = try custom.build()
        #expect(MarkdownWriter().write(tree).markdown == nil)
        let fallback = MarkdownWriter(mode: .bestEffort).write(tree)
        #expect(fallback.markdown == "kept\n")
        #expect(fallback.status == .completeWithLoss && fallback.report.lossCount == 1)
        #expect(fallback.report.diagnostics.first?.range == nil)
        #expect(MarkdownWriter(mode: .bestEffort, limits: .init(maximumInputBytes: 2)).write(tree).status == .limited)
    }

    @Test func refusesUnrepresentableTreesAndBoundsWork() throws {
        var builder = GeneratedDocumentBuilder()
        try builder.append(.codeBlock(info: nil, literal: "no final newline"))
        #expect(MarkdownWriter().write(try builder.build()).status == .refused)
        let document = MarkdownParser().parse("# Title\n\nText.")
        #expect(MarkdownWriter(limits: .init(maximumWork: 1)).write(document).status == .limited)
        #expect(MarkdownWriter(limits: .init(maximumOutputBytes: 2)).write(document).markdown == nil)
        #expect(MarkdownWriter().write(document, cancellation: { true }).status == .cancelled)
        #expect(MarkdownWriter(options: .init(indentation: -1)).write(document).status == .refused)
        #expect(MarkdownWriter(limits: .init(maximumDiagnostics: -1)).write(document).status == .refused)
    }

    @Test func literalPipesAndFinalNewlines() throws {
        let input = "| A |\n| --- |\n| text \\| pipe |\n"
        let document = MarkdownParser(profile: .gfm).parse(input)
        let options = MarkdownWriterOptions(flavor: .gfm, finalNewline: false)
        let result = MarkdownWriter(options: options).write(document)
        let output = try #require(result.markdown)
        #expect(!output.hasSuffix("\n"))
        #expect(HTMLRenderer().render(MarkdownParser(profile: .gfm).parse(output)) == HTMLRenderer().render(document))
    }

    @Test(arguments: ["<pre>literal\n\n", "<pre>no final newline", "<textarea>literal\n\n\n"])
    func significantRawHTMLEOFIsPreserved(_ input: String) throws {
        let document = MarkdownParser().parse(input)
        let result = MarkdownWriter().write(document)
        let literal = document.nodes.compactMap { node -> String? in
            if case .htmlBlock(let block) = node.data { return block.literal }
            return nil
        }.first
        #expect(result.markdown == literal)
        #expect(result.status == .complete)
    }
}
