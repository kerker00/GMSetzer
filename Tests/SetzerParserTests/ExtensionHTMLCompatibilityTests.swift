import GMSetzer
import SetzerExtensionsHTML
import Testing

struct ExtensionHTMLCompatibilityTests {
    @Test func oldQualifiedAPIKeepsIdenticalHTMLAndPreparedOutput() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let document = parser.parse("> [!warning]+ T *em*\n> Body[^x].\n\n[^x]: Note.\n")
        let old = GMSetzer.FootnotesHTMLRenderer(renderer: GMSetzer.AdmonitionHTML.renderer(),
                                                idPrefix: "unsafe prefix ", backlinkLabel: "<back>")
        let direct = SetzerExtensionsHTML.FootnotesHTMLRenderer(renderer: SetzerExtensionsHTML.AdmonitionHTML.renderer(),
                                                               idPrefix: "unsafe prefix ", backlinkLabel: "<back>")
        #expect(old.render(document) == direct.render(document))
        let oldPlan = try old.prepare(document, maximumSourceBytesPerGroup: 12)
        let directPlan = try direct.prepare(document, maximumSourceBytesPerGroup: 12)
        #expect(oldPlan.groups.count == directPlan.groups.count)
        for (a, b) in zip(oldPlan.groups, directPlan.groups) {
            #expect(try oldPlan.renderGroup(at: a.ordinal) == directPlan.renderGroup(at: b.ordinal))
        }
    }
}
