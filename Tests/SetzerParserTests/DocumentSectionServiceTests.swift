import GMSetzer
import Testing

struct DocumentSectionServiceTests {
    private func view(_ text: String) -> DocumentServices { DocumentServices(MarkdownParser(profile: .gfm).parse(text)) }
    private func bytes(_ view: DocumentServices, _ section: DocumentSection, heading: Bool = true, children: Bool = true) throws -> [UInt8] {
        let source = try #require(view.source(of: section, includeHeading: heading, includeSubsections: children).value)
        return try #require(view.bytes(in: source).value)
    }

    @Test func exactRootSectionsPreserveBOMCRLFHierarchyAndTrailingBytes() throws {
        let text = "\u{feff}# A\r\n\r\none\r\n\r\n### C\r\nchild\r\n\r\n# A\r\nlast\r\n"
        let services = view(text), result = services.sections()
        #expect(result.isComplete)
        let sections = try #require(result.value)
        #expect(sections.sections.map(\.title) == ["A", "C", "A"])
        #expect(sections.sections.map(\.level) == [1, 3, 1])
        let a = sections.sections[0], child = sections.sections[1], other = sections.sections[2]
        #expect(child.parentHeading == a.heading)
        #expect(other.parentHeading == nil)
        #expect(a.heading != other.heading)
        #expect(try services.bytes(in: sections.preamble).value == Array("\u{feff}".utf8))
        #expect(try bytes(services, a) == Array("# A\r\n\r\none\r\n\r\n### C\r\nchild\r\n\r\n".utf8))
        #expect(try bytes(services, a, heading: false, children: false) == Array("\r\none\r\n\r\n".utf8))
        #expect(try bytes(services, child) == Array("### C\r\nchild\r\n\r\n".utf8))
        #expect(try bytes(services, other) == Array("# A\r\nlast\r\n".utf8))
        var rebuilt = try #require(services.bytes(in: sections.preamble).value)
        for section in sections.sections where section.parentHeading == nil { rebuilt += try bytes(services, section) }
        #expect(rebuilt == Array(text.utf8))
    }

    @Test func containerHeadingsCannotTerminateOrLeakOutOfRootSections() throws {
        let services = view("# Outer\n\n> ## Quote\n> inside\n\n- ## Item\n  body\n\n# Next\n\nend\n")
        let sections = try #require(services.sections().value?.sections)
        #expect(sections.map(\.title) == ["Outer", "Quote", "Item", "Next"])
        #expect(try bytes(services, sections[0], children: false) == Array("# Outer\n\n> ## Quote\n> inside\n\n- ## Item\n  body\n\n".utf8))
        for section in sections[1...2] {
            #expect(!section.supportsExtraction)
            #expect(section.range == nil)
            let failed = services.source(of: section)
            #expect(failed.status == .unsupported)
            #expect(failed.value == nil)
            #expect(failed.issues.first?.code == "section.containerUnsupported")
        }
        #expect(sections[3].parentHeading == nil)
    }

    @Test func setextReferenceDefinitionsAndHeadingFreePreambleKeepExactBytes() throws {
        let services = view("intro\n\nÄ\n===\n\n[ref]: /a\n\nbody [ref]\n  \n")
        let sections = try #require(services.sections().value)
        #expect(try services.bytes(in: sections.preamble).value == Array("intro\n\n".utf8))
        let section = try #require(sections.sections.first)
        #expect(section.title == "Ä")
        #expect(try services.bytes(in: section.headingSource).value == Array("Ä\n===\n".utf8))
        #expect(try bytes(services, section, heading: false) == Array("\n[ref]: /a\n\nbody [ref]\n  \n".utf8))
        for text in ["", "no headings\r\n\n", "```\n# fake\n```\n"] {
            let services = view(text), result = try #require(services.sections().value)
            #expect(result.sections.isEmpty)
            #expect(services.bytes(in: result.preamble).value == Array(text.utf8))
        }
    }

    @Test func selectionsBelongToTheirViewAndCopiesRetainOwnership() throws {
        let services = view("# A\n"), copy = services, other = view("# A\n")
        let section = try #require(services.sections().value?.sections.first)
        #expect(copy.source(of: section).isComplete)
        #expect(other.source(of: section).status == .invalidSelection)
        #expect(other.source(of: services.root).status == .invalidSelection)
        #expect(other.bytes(in: services.wholeSource).status == .invalidSelection)
        #expect(other.text(in: services.wholeSource).status == .invalidSelection)
        #expect(other.text(of: services.root).status == .invalidSelection)
        #expect(other.blocks(in: services.root).status == .invalidSelection)
        #expect(services.root == copy.root)
        #expect(services.root != other.root)
    }

    @Test func limitsCancellationAndParserFindingsAreNeverCompleteSuccess() throws {
        let services = view("# A\n\nbody\n")
        for control in [DocumentServiceControl(maximumSourceBytes: 0), .init(maximumVisitedNodes: 0),
                        .init(maximumEntries: 0), .init(maximumOutputBytes: 0), .init(maximumWork: 0)] {
            let result = services.sections(control: control)
            #expect(result.status == .limited)
            #expect(result.value == nil)
            #expect(!result.isComplete)
        }
        #expect(services.sections(control: .init(isCancelled: { true })).status == .cancelled)
        #expect(services.bytes(in: services.wholeSource, control: .init(maximumOutputBytes: 1)).status == .limited)
        let broken = view(String(repeating: "> ", count: 260) + "# deep\n")
        let result = broken.sections()
        #expect(result.status == .incompleteParse)
        #expect(result.value != nil)
        #expect(result.issues.first?.code == "parse.incomplete")
    }
}
