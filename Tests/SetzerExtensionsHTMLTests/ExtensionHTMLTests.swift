import SetzerExtensionsHTML
import SetzerParser
import SetzerExtensions
import SetzerHTML
import Testing

struct ExtensionHTMLTests {
    private func parser() -> MarkdownParser {
        let extensions = [Footnotes.implementation, Alert.implementation, Callout.implementation]
        return MarkdownParser(profile: Profile(name: "extension-html", extensions:
            extensions.map { .init($0.identifier) }), extensions: extensions)
    }
    @Test func independentProductRendersNativeBodiesAndEscapesCallerTitles() throws {
        let document = parser().parse("> [!NOTE]\n> Alert.\n\n> [!custom]- **Title**\n> Body[^a].\n\n[^a]: A *note*.\n")
        let renderer = FootnotesHTMLRenderer(renderer: AdmonitionHTML.renderer(alertTitles: [.note: "<Note>"]))
        let html = renderer.render(document)
        #expect(html.contains("markdown-alert-note"))
        #expect(html.contains("&lt;Note&gt;"))
        #expect(html.contains("<details"))
        #expect(html.contains("<strong>Title</strong>"))
        #expect(html.contains("data-footnotes"))
        #expect(html.contains("<em>note</em>"))
        let plan = try renderer.prepare(document, maximumSourceBytesPerGroup: 16)
        var grouped = ""
        for group in plan.groups { grouped += try plan.renderGroup(at: group.ordinal) }
        #expect(grouped == html)
    }
}
