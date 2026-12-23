import GMSetzer
import Testing

struct HTMLReaderTests {
    @Test func fragmentsAndDocumentsUseTheSameTree() throws {
        let fragment = "<h2>Title &amp; more</h2><p>Hello <em>world</em> <strong>today</strong>.</p><blockquote><p>Quote</p></blockquote>"
        let reader = HTMLReader()
        let a = reader.markdown(fragment)
        let b = HTMLReader(inputMode: .document).markdown("<!DOCTYPE html><html><body>" + fragment + "</body></html>")
        #expect(a.status == .complete && a.markdown == b.markdown)
        let parsed = MarkdownParser(profile: .gfm).parse(try #require(a.markdown))
        #expect(parsed.nodes.contains { $0.data == .heading(level: 2) })
        #expect(HTMLRenderer().render(parsed).contains("<h2>Title &amp; more</h2>"))
        #expect(reader.markdown("").markdown == "")
        #expect(reader.markdown("inline <em>fragment</em>").markdown != nil)
        #expect(reader.markdown("<tr><td>orphan</td></tr>").status == .refused)
        #expect(HTMLReader(mode: .bestEffort).markdown("<tr><td>orphan</td></tr>").status == .completeWithLoss)
    }

    @Test func listsTablesCodeAndImages() throws {
        let html = "<ol start='7'><li>one<li>two</ol><ul><li><input type='checkbox' checked disabled> done</li></ul>" +
            "<pre><code class='language-swift'>a &lt; b\n</code></pre>" +
            "<table><thead><tr><th align='left'>A</th><th>B</th></tr></thead><tbody><tr><td>x</td><td><code>a|b</code></td></tr></tbody></table>" +
            "<p><img src='img/a.png' alt='A &amp; B' title='caption'></p>"
        let result = HTMLReader().markdown(html)
        let output = try #require(result.markdown, "\(result.report.diagnostics)")
        #expect(result.status == .complete)
        let nodes = MarkdownParser(profile: .gfm).parse(output).nodes
        #expect(nodes.contains { $0.data == .taskListItem(checked: true) })
        #expect(nodes.contains { $0.data == .codeBlock(info: "swift", literal: "a < b\n") })
        #expect(nodes.contains { $0.data == .image(destination: "img/a.png", title: "caption") })
    }

    @Test func lossModesAndBoundedDiagnostics() throws {
        let html = "<p>Hello<script>alert(1)</script><span onclick='evil()'>world</span></p>"
        let strict = HTMLReader().markdown(html)
        #expect(strict.status == .refused && strict.markdown == nil)
        let reader = HTMLReader(mode: .bestEffort, limits: .init(maximumDiagnostics: 1))
        let result = reader.markdown(html)
        #expect(result.status == .completeWithLoss)
        #expect(result.report.lossCount == 2)
        #expect(!result.report.diagnosticsComplete && result.report.diagnostics.count == 1)
        #expect(result.markdown == "Helloworld\n")
        #expect(reader.markdown(html).report == result.report)
        let spans = "<table><tr><th>A</th></tr><tr><td colspan='2'>B</td></tr></table>"
        #expect(HTMLReader().read(spans).document == nil)
        #expect(HTMLReader(mode: .bestEffort).markdown(spans).status == .completeWithLoss)
    }

    @Test func destinationResolutionAndMapping() throws {
        let reader = HTMLReader(baseURL: "https://example.test/a/b/page?q=old") { context in
            context.kind == .image ? .replace("assets/local.png") : .keep
        }
        let html = "<p><a href='../c?x=1#h'>link</a><img src='/original.png' alt='alt' title='T'></p>"
        let result = reader.markdown(html)
        let output = try #require(result.markdown)
        let nodes = MarkdownParser(profile: .gfm).parse(output).nodes
        #expect(nodes.contains { $0.data == .link(destination: "https://example.test/a/c?x=1#h", title: nil) })
        #expect(nodes.contains { $0.data == .image(destination: "assets/local.png", title: "T") })
        #expect(result.report.diagnostics.contains { $0.code == "html.url-mapped" })
        let unsafe = HTMLReader(destinationMapper: { _ in .replace("javascript:evil()") }).markdown("<a href='/safe'>text</a>")
        #expect(unsafe.status == .refused)
        #expect(HTMLReader().markdown("<a href='java&#9;script:evil()'>text</a>").markdown == nil)
        let filtered = HTMLReader(mode: .bestEffort).markdown("<a href='javascript:evil()'>text</a>")
        #expect(filtered.markdown == "text\n" && filtered.report.lossCount == 1)
        #expect(HTMLReader(baseURL: "relative").read("text").status == .refused)
        #expect(HTMLReader().read("<base href='https://evil.test'><p>text</p>").status == .refused)
        let spaced = HTMLReader().read("<a href='  https://example.test/a  '>link</a>")
        #expect(spaced.document?.nodes.contains { $0.data == .link(destination: "https://example.test/a", title: nil) } == true)
        #expect(spaced.report.diagnostics.contains { $0.code == "html.url-whitespace-normalized" })
    }

    @Test func provenanceAndLimits() throws {
        let html = "<p>🙂 &amp; text</p>"
        let result = HTMLReader().read(html)
        let document = try #require(result.document)
        #expect(document.source.isEmpty)
        #expect(result.sourceRanges[1] == SourceRange(0, html.utf8.count))
        #expect(HTMLReader(limits: .init(maximumInputBytes: 2)).read(html).status == .limited)
        #expect(HTMLReader(limits: .init(maximumDepth: 3)).read("<div><div><div><p>x</p></div></div></div>").status == .limited)
        #expect(HTMLReader(limits: .init(maximumWork: 2)).read(html).status == .limited)
        #expect(HTMLReader().read(html, cancellation: { true }).status == .cancelled)
    }

    @Test func whitespaceAcrossElementsAndLooseTasks() throws {
        let result = HTMLReader().markdown("<p>a <span> b </span> c</p><pre><code>x\r\ny\r</code></pre>" +
            "<ul><li><p><input type='checkbox' checked disabled> done</p></li><li><p>other</p></li></ul>")
        let output = try #require(result.markdown, "\(result.report.diagnostics)")
        let document = MarkdownParser(profile: .gfm).parse(output)
        #expect(HTMLRenderer().render(document).contains("<p>a b c</p>"))
        #expect(document.nodes.contains { $0.data == .codeBlock(info: nil, literal: "x\ny\n") })
        #expect(document.nodes.contains { $0.data == .taskListItem(checked: true) })
    }

    @Test(arguments: ["<ul><li onclick='x'>text</li></ul>", "<table><tr><th onmouseover='x'>A</th></tr></table>",
                      "<pre><code onclick='x'>code</code></pre>", "<ol reversed><li>one</li></ol>",
                      "<p hidden>hidden</p>"])
    func attributesCannotBypassFiltering(_ html: String) throws {
        #expect(HTMLReader().read(html).status == .refused)
        let result = HTMLReader(mode: .bestEffort).markdown(html)
        #expect(result.status == .completeWithLoss && result.report.lossCount > 0)
    }

    @Test func htmlCharacterReferencesAreDecodedOnce() throws {
        let reader = HTMLReader()
        let result = reader.markdown("<p>&copy &notit; &amp;lt; &#128; &#x1F642 &#0; &NotEqualTilde;</p>" +
            "<p><a href='?x=&copy=1&amp;y=2'>link</a></p>")
        let document = MarkdownParser(profile: .gfm).parse(try #require(result.markdown))
        let html = HTMLRenderer().render(document)
        #expect(html.contains("© ¬it; &amp;lt; € 🙂 � ≂̸"))
        #expect(document.nodes.contains { $0.data == .link(destination: "?x=&copy=1&y=2", title: nil) })
    }

    @Test func relativeURLCasesAndMapperRefusal() throws {
        let cases = [("g", "https://a.test/b/c/g"), ("../g", "https://a.test/b/g"),
            ("?y", "https://a.test/b/c/d;p?y"), ("#s", "https://a.test/b/c/d;p?q#s"),
            ("//other.test/x", "https://other.test/x"), ("/./g/../x", "https://a.test/x"),
            ("../../g", "https://a.test/g"), ("", "https://a.test/b/c/d;p?q"),
            ("../%2E/ü.png", "https://a.test/b/%2E/ü.png")]
        let reader = HTMLReader(baseURL: "https://a.test/b/c/d;p?q")
        for (reference, expected) in cases {
            let result = reader.read("<a href='\(reference)'>x</a>")
            #expect(result.document?.nodes.contains { $0.data == .link(destination: expected, title: nil) } == true)
        }
        let refused = HTMLReader(mode: .bestEffort, destinationMapper: { _ in .refuse }).markdown("<a href='/x'>kept</a>")
        #expect(refused.markdown == "kept\n" && refused.status == .completeWithLoss)
    }

    @Test func renderedSubsetReadsBackAndLossCannotBeHidden() throws {
        let source = "# Heading\n\nSome *emphasis* and **strong** with [a link](/guide).\n\n" +
            "7. one\n8. two\n\n> quote\n\n| A | B |\n| --- | ---: |\n| x | `y` |\n\n``` swift\ncode\n```\n"
        let parser = MarkdownParser(profile: .gfm)
        let html = HTMLRenderer().render(parser.parse(source))
        let result = HTMLReader(inputMode: .document).markdown(html)
        let output = try #require(result.markdown, "\(result.report.diagnostics)")
        #expect(HTMLRenderer().render(parser.parse(output)) == html)
        let limited = HTMLReader(limits: .init(maximumOutputBytes: 2)).read("<p>long</p>")
        #expect(limited.status == .limited && limited.document == nil)
        let hidden = HTMLReader(mode: .bestEffort).markdown("<script>ignore </scripture><p>still script</p></script><p>kept</p>")
        #expect(hidden.markdown == "kept\n" && hidden.report.lossCount == 1)
    }

    @Test func unsafeInputNeverReachesMapperAndReportsRemainExplicit() throws {
        let reader = HTMLReader(mode: .bestEffort, limits: .init(maximumDiagnostics: 0), destinationMapper: { _ in
            Issue.record("Unsafe input must not reach the mapping callback")
            return .keep
        })
        let result = reader.markdown("<p><a href='java&Tab;script:evil()'>text</a></p>")
        #expect(result.markdown == "text\n" && result.status == .completeWithLoss)
        #expect(result.report.diagnostics.isEmpty && result.report.diagnosticCount > 0)
        #expect(result.report.lossCount == 1 && !result.report.diagnosticsComplete)
        let failure = HTMLReader(mode: .bestEffort).markdown("<p><sup>text</sup><br></p>")
        #expect(failure.markdown == nil && failure.status == .refused)
        #expect(failure.report.lossCount > 0)
        #expect(failure.report.diagnostics.contains { $0.stage == .htmlReader })
        #expect(failure.report.diagnostics.contains { $0.stage == .markdownWriter })
    }
}
