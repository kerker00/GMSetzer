import GMSetzer
import Testing
import Synchronization

struct MarkdownWriterExtensionTests {
    static func parser(_ flags: MarkdownWriterExtensions = .all, gfm: Bool = false) -> MarkdownParser {
        let registry: [(MarkdownWriterExtensions, MarkdownExtension)] = [
            (.frontMatter, FrontMatter.implementation), (.footnotes, Footnotes.implementation),
            (.math, Math.implementation), (.alerts, Alert.implementation), (.callouts, Callout.implementation),
        ]
        let selected = registry.filter { flags.contains($0.0) }.map(\.1)
        return MarkdownParser(profile: Profile(name: "writer-test", extensions:
            (gfm ? Profile.gfm.extensions : []) + selected.map { .init($0.identifier) }), extensions: selected)
    }

    @Test(arguments: [
        "---\ntitle: Test\n---\n\nBody.\n", "+++\r\nname = 'a'\r\n+++\r\n", "---\n---\n",
        "Inline $x_1 + \\alpha$ and $y$.\n", "$x$&#50; and $a$&#48;\n", "&#36;$x$&#36;\n", "[\\^a](/target)\n\n[^a]: Note\n", "$x$&#49;\u{FE0F}\n", "$$x+y$$\n", "$$\nx+y\n\n$$\n", "$$\n$$\n",
        "~~~math\na ``` b\n~~~\n", "> $x$ and \\$ literal.\n",
        "> [!NOTE]\n> Text with *emphasis*.\n", "> [!WARNING]\n", "> [!custom]- A **title**\n> Content\n",
        "> [!note] Title\n> - First\n> + Second\n",
        "> [!tip]+\n> - One\n> - Two\n>\n> > [!CAUTION]\n> > Nested.\n",
        "A[^n] twice[^n].\n\n[^n]: First.\n\n    Second *paragraph*.\n",
        "A[^a].\n\n[^a]: A[^b].\n\n[^b]: B[^a].\n",
        "Text[^Ä].\n\n[^ä]: Unicode label.\n",
        "---\na: 1\n---\n\n# Mixed $x$\n\n> [!note]- T $y$\n> Body[^n].\n\n[^n]: $$z$$\n",
    ])
    func existingExtensionsRoundTrip(input: String) throws {
        let parser = Self.parser()
        let original = parser.parse(input)
        #expect(original.diagnostics.isEmpty)
        let writer = MarkdownWriter(options: .init(extensions: .all))
        let result = writer.write(original)
        let output = try #require(result.markdown, "\(input): \(result.report.diagnostics)")
        #expect(result.status == .complete)
        let reparsed = parser.parse(output)
        #expect(writer.write(reparsed).markdown == output)
        let originalMath = original.nodes.compactMap { node -> SyntaxValue? in
            if case .custom(let kind, _, let attrs) = node.data, kind == Math.inlineKind || kind == Math.blockKind { return attrs["tex"] }
            return nil
        }
        let actualMath = reparsed.nodes.compactMap { node -> SyntaxValue? in
            if case .custom(let kind, _, let attrs) = node.data, kind == Math.inlineKind || kind == Math.blockKind { return attrs["tex"] }
            return nil
        }
        #expect(actualMath == originalMath)
    }

    @Test func generatedInlineCombinationsKeepGrammarBoundaries() throws {
        let parser = Self.parser(), writer = MarkdownWriter(options: .init(extensions: .all))
        // Independent source-free combinations exercise delimiters across node
        // boundaries, including text decoded from entities in parsed documents.
        for a in 0..<6 { for b in 0..<6 { for c in 0..<6 {
            let kinds = [a, b, c]
            let adjacentMath = (a == 3 && b == 3) || (b == 3 && c == 3)
            var builder = GeneratedDocumentBuilder()
            let p = try builder.append(.paragraph)
            for kind in kinds {
                switch kind {
                case 0: try builder.append(.text("$"), to: p)
                case 1: try builder.append(.text("1"), to: p)
                case 2: try builder.append(.text("^a"), to: p)
                case 3: try builder.append(.custom(kind: Math.inlineKind, role: .inline,
                    attributes: ["format": .string("inline"), "tex": .string("x")]), to: p)
                case 4:
                    let link = try builder.append(.link(destination: "/target", title: nil), to: p)
                    try builder.append(.text("^a"), to: link)
                default: try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline,
                    attributes: ["label": .string("a")]), to: p)
                }
            }
            let note = try builder.append(.custom(kind: Footnotes.definitionKind, role: .block,
                attributes: ["label": .string("a")]))
            let body = try builder.append(.paragraph, to: note)
            try builder.append(.text("Note"), to: body)
            let document = try builder.build()
            let result = writer.write(document)
            if adjacentMath { #expect(result.markdown == nil); continue }
            let output = try #require(result.markdown, "Kinds \(kinds): \(result.report.diagnostics)")
            #expect(writer.write(parser.parse(output)).markdown == output)
        } } }
    }

    @Test func eachGrammarIsIndependentlyEnabled() throws {
        for (flag, source) in [(MarkdownWriterExtensions.frontMatter, "---\nx: 1\n---\n"),
                               (.footnotes, "Text[^a]\n\n[^a]: Note\n"), (.math, "$x$\n"),
                               (.alerts, "> [!NOTE]\n> Text\n"), (.callouts, "> [!note]- Title\n> Text\n")] {
            let document = Self.parser(flag).parse(source)
            #expect(MarkdownWriter().write(document).status == .refused)
            let writer = MarkdownWriter(options: .init(extensions: flag))
            let output = try #require(writer.write(document).markdown)
            #expect(writer.write(Self.parser(flag).parse(output)).markdown == output)
        }
        #expect(MarkdownWriter(options: .init(extensions: .init(rawValue: 128))).write(MarkdownParser().parse("x")).status == .refused)
    }

    @Test func sourceFreeFrontMatterAndVerbatimPayload() throws {
        for format in FrontMatter.Format.allCases {
            var builder = GeneratedDocumentBuilder()
            try builder.appendFrontMatter(format: format, content: "title: A\r\n\u{0}\r\n")
            let paragraph = try builder.append(.paragraph)
            try builder.append(.text("literal $x$ and $y$"), to: paragraph)
            let writer = MarkdownWriter(options: .init(extensions: .all))
            let output = try #require(writer.write(try builder.build()).markdown)
            let document = Self.parser().parse(output)
            let view = try #require(FrontMatter(document, at: document.children(of: 0)[0]))
            #expect(view.rawText == "title: A\r\n\u{0}\r\n")
            #expect(view.format == format)
            #expect(!document.nodes.contains { $0.kind == Math.inlineKind })
        }
    }

    @Test func generatedExtensionPayloadsMustBeRepresentable() throws {
        let cases: [NodeData] = [
            .custom(kind: Math.inlineKind, role: .inline, attributes: ["format": .string("inline"), "tex": .string(" leading")]),
            .custom(kind: Math.inlineKind, role: .inline, attributes: ["format": .string("inline"), "tex": .string("a$b$c")]),
            .custom(kind: Math.blockKind, role: .block, attributes: ["format": .string("fenced"), "tex": .string("missing LF")]),
            .custom(kind: Math.blockKind, role: .block, attributes: ["format": .string("display"), "tex": .string("a\nb")]),
            .custom(kind: Math.blockKind, role: .block, attributes: ["format": .string("display"), "tex": .string("a\n$$\nb\n")]),
        ]
        for data in cases {
            var builder = GeneratedDocumentBuilder()
            let parent = data.role == .inline ? try builder.append(.paragraph) : 0
            try builder.append(data, to: parent)
            #expect(MarkdownWriter(options: .init(extensions: .all), mode: .bestEffort).write(try builder.build()).markdown == nil)
        }
        for content in ["no terminator", "a\n---\nb\n"] {
            var builder = GeneratedDocumentBuilder()
            try builder.appendFrontMatter(format: .yaml, content: content)
            #expect(MarkdownWriter(options: .init(extensions: .frontMatter)).write(try builder.build()).markdown == nil)
        }
    }

    @Test func generatedMathAndRecursivePayloadBounds() throws {
        var builder = GeneratedDocumentBuilder()
        let paragraph = try builder.append(.paragraph)
        try builder.append(.custom(kind: Math.inlineKind, role: .inline, attributes: ["format": .string("inline"), "tex": .string("x+y")]), to: paragraph)
        let document = try builder.build()
        #expect(MarkdownWriter(options: .init(extensions: .math)).write(document).markdown == "$x+y$\n")
        #expect(MarkdownWriter(options: .init(extensions: .math), limits: .init(maximumInputBytes: 3)).write(document).status == .limited)
        var nested = SyntaxValue.string("payload")
        for _ in 0..<20 { nested = .array([nested]) }
        var opaque = GeneratedDocumentBuilder()
        try opaque.append(.custom(kind: .init("test.recursive"), role: .block, attributes: ["value": nested]), fallbackLiteral: "fallback")
        #expect(MarkdownWriter(mode: .bestEffort, limits: .init(maximumDepth: 4)).write(try opaque.build()).status == .limited)
    }

    @Test func duplicateAndMissingFootnotesRefuse() throws {
        let collision = Self.parser().parse("Call[^A].\n\n[^A]: First\n\n[^a]: Second\n")
        #expect(MarkdownWriter(options: .init(extensions: .footnotes)).write(collision).status == .refused)
        var builder = GeneratedDocumentBuilder()
        let p = try builder.append(.paragraph)
        try builder.append(.custom(kind: Footnotes.referenceKind, role: .inline, attributes: ["label": .string("missing")]), to: p)
        let result = MarkdownWriter(options: .init(extensions: .footnotes)).write(try builder.build())
        #expect(result.status == .refused)
        #expect(result.report.diagnostics.contains { $0.code == "writer.missing-footnote" })
    }

    @Test func rawFrontMatterRequiresVerbatimRepresentability() throws {
        let parser = Self.parser(.frontMatter)
        let invalid = parser.parse(bytes: Array("---\nkey: ".utf8) + [0xFF] + Array("\n---\n".utf8))
        #expect(MarkdownWriter(options: .init(extensions: .frontMatter)).write(invalid).status == .refused)
        var builder = GeneratedDocumentBuilder()
        let p = try builder.append(.paragraph)
        try builder.append(.text("Before"), to: p)
        try builder.appendFrontMatter(format: .yaml, content: "key: value\n")
        let document = try builder.build()
        #expect(MarkdownWriter(options: .init(extensions: .frontMatter)).write(document).status == .refused)
    }

    @Test func malformedExtensionPayloadsAndBoundsRefuseWithoutPartialOutput() throws {
        for attrs: [String: SyntaxValue] in [
            ["format": .string("inline"), "tex": .string("x"), "unknown": .boolean(true)],
            ["format": .string("invalid"), "tex": .string("x")],
        ] {
            var builder = GeneratedDocumentBuilder()
            let p = try builder.append(.paragraph)
            try builder.append(.custom(kind: Math.inlineKind, role: .inline, attributes: attrs), to: p)
            let document = try builder.build()
            #expect(MarkdownWriter(options: .init(extensions: .all)).write(document).markdown == nil)
        }
        let document = Self.parser().parse("---\na: b\n---\n\n> [!NOTE]\n> Text $x$\n")
        for limits in [ConversionLimits(maximumNodes: 1), .init(maximumDepth: 1), .init(maximumInputBytes: 1), .init(maximumOutputBytes: 1)] {
            let result = MarkdownWriter(options: .init(extensions: .all), limits: limits).write(document)
            #expect(result.status == .limited && result.markdown == nil)
        }
        let repeated = Self.parser().parse("---\nkey: " + String(repeating: "a", count: 20) + "\n---\n\n[r][r][r]\n\n[r]: " + String(repeating: "d", count: 30) + "\n")
        #expect(repeated.source.count < 110)
        #expect(MarkdownWriter(options: .init(extensions: .all), limits: .init(maximumInputBytes: 110)).write(repeated).status == .limited)
        let result = MarkdownWriter(options: .init(extensions: .footnotes), limits: .init(maximumDiagnostics: 0))
            .write(Self.parser().parse("A[^a]\n\n[^a]: One\n\n[^A]: Two\n"))
        #expect(result.status == .refused && result.report.diagnosticCount > 0 && !result.report.diagnosticsComplete)
    }

    @Test func gfmAndExtensionInteractions() throws {
        let source = "| A | B |\n| --- | --- |\n| $x$ | note[^n] |\n\n- [x] Done\n\n[^n]: ~~strike~~ and `code`\n"
        let parser = Self.parser(gfm: true)
        let writer = MarkdownWriter(options: .init(flavor: .gfm, extensions: .all))
        let output = try #require(writer.write(parser.parse(source)).markdown)
        #expect(writer.write(parser.parse(output)).markdown == output)
    }
}

struct MarkdownSelectionTests {
    func handle(_ kind: NodeKind, in view: DocumentServices) throws -> DocumentNodeHandle {
        var result: DocumentNodeHandle?
        let walk = view.walk { visit in
            if visit.isEntering, visit.kind == kind { result = visit.node; return .stop }
            return .descend
        }
        #expect(walk.status == .stopped)
        return try #require(result)
    }

    @Test func subtreeIncludesResolvedLinksWithoutUnselectedContent() throws {
        let document = MarkdownParser().parse("# Before\n\n> [A][target]\n\n# After\n\n[target]: /path \"title\"\n")
        let view = DocumentServices(document)
        let writer = MarkdownWriter()
        #expect(writer.write(view, subtree: view.root).markdown == writer.write(document).markdown)
        let output = try #require(writer.write(view, subtree: handle(.blockQuote, in: view)).markdown)
        #expect(output == "> [A](</path> \"title\")\n")
    }

    @Test func sectionScopeVariantsAndEmptyBody() throws {
        let view = DocumentServices(MarkdownParser().parse("# A\n\nBody\n\n## Child\n\nChild body\n\n# B\n"))
        let sections = try #require(view.sections().value?.sections)
        let writer = MarkdownWriter()
        #expect(writer.write(view, section: sections[0]).markdown == "# A\n\nBody\n\n## Child\n\nChild body\n")
        #expect(writer.write(view, section: sections[0], includeSubsections: false).markdown == "# A\n\nBody\n")
        #expect(writer.write(view, section: sections[0], includeHeading: false, includeSubsections: false).markdown == "Body\n")
        #expect(writer.write(view, section: sections[2], includeHeading: false).markdown == "")
    }

    @Test func foreignOrStaleHandlesCannotSelectEqualContent() throws {
        let document = MarkdownParser().parse("# Same\n")
        let first = DocumentServices(document), second = DocumentServices(document)
        let writer = MarkdownWriter()
        #expect(writer.write(first, subtree: second.root).status == .refused)
        #expect(writer.write(first, section: try #require(second.sections().value?.sections.first)).status == .refused)
        let next = DocumentServices(MarkdownParser().parse("# Changed\n"))
        #expect(writer.write(next, subtree: first.root).status == .refused)
    }

    @Test(arguments: [NodeKind.text, .listItem, .tableCell, .tableRow])
    func fragmentsRequiringContextRefuse(kind: NodeKind) throws {
        let view = DocumentServices(MarkdownParser(profile: .gfm).parse("- Item\n\n| A |\n| --- |\n| B |\n"))
        #expect(MarkdownWriter(options: .init(flavor: .gfm)).write(view, subtree: try handle(kind, in: view)).markdown == nil)
    }

    @Test func transitiveCyclicNotesAreIncludedOnceAndRenumbered() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let document = parser.parse("Earlier[^z].\n\n# Selected\n\nChosen[^a] and again[^a].\n\n# Other\n\n[^z]: Unselected\n\n[^a]: A[^b].\n\n[^b]: B[^a].\n")
        let view = DocumentServices(document)
        let section = try #require(view.sections().value?.sections.first)
        let writer = MarkdownWriter(options: .init(extensions: .all))
        let result = writer.write(view, section: section)
        let output = try #require(result.markdown, "\(result.report.diagnostics)")
        #expect(!output.contains("Unselected"))
        #expect(output.components(separatedBy: "[^a]:").count == 2)
        #expect(output.components(separatedBy: "[^b]:").count == 2)
        let notes = Footnotes.Index(parser.parse(output)).notes
        #expect(notes.count == 2 && notes.map(\.number) == [1, 2])
        #expect(result.report.diagnostics.filter { $0.code == "writer.footnote-dependency" }.count == 2)
        #expect(writer.write(parser.parse(output)).markdown == output)
    }

    @Test func nestedDefinitionsAreNotDuplicatedByDiscoveryOrder() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let source = "# Chosen\n\nCall[^b] then[^a].\n\n# Other\n\n[^a]: A.\n\n    [^b]: B.\n"
        let document = parser.parse(source), writer = MarkdownWriter(options: .init(extensions: .footnotes))
        let view = DocumentServices(document)
        let section = try #require(view.sections().value?.sections.first)
        let output = try #require(writer.write(view, section: section).markdown)
        #expect(output.components(separatedBy: "[^b]:").count == 2)
        #expect(Footnotes.Index(parser.parse(output)).notes.count == 2)
        let overlapping = DocumentServices(parser.parse("[^a]: A.\n\n    [^b]: B[^a].\n"))
        var nestedDefinition: DocumentNodeHandle?
        _ = overlapping.walk { visit in
            if visit.isEntering, visit.kind == Footnotes.definitionKind { nestedDefinition = visit.node }
            return .descend
        }
        let refused = writer.write(overlapping, subtree: try #require(nestedDefinition))
        #expect(refused.status == .refused)
        #expect(refused.report.diagnostics.contains { $0.code == "writer.overlapping-dependency" })
    }

    @Test func selectionMetadataAndOriginalDiagnosticLocations() throws {
        let parser = MarkdownWriterExtensionTests.parser()
        let document = parser.parse("---\na: 1\n---\n\n# Body\n\nText\n")
        let view = DocumentServices(document)
        let section = try #require(view.sections().value?.sections.first)
        let writer = MarkdownWriter(options: .init(extensions: .all))
        #expect(writer.write(view, section: section).markdown == "# Body\n\nText\n")
        #expect(writer.write(view, subtree: try handle(FrontMatter.kind, in: view)).markdown == "---\na: 1\n---\n")
        #expect(writer.write(view, sectionStartingAt: section.heading).markdown == writer.write(view, section: section).markdown)
        let disabled = MarkdownWriter().write(view, subtree: try handle(FrontMatter.kind, in: view))
        #expect(disabled.report.diagnostics.contains { $0.code == "writer.unsupported-node" && $0.range == document.nodes[1].range && $0.node == 1 })
    }

    @Test func generatedTreesAndContainerSections() throws {
        var builder = GeneratedDocumentBuilder()
        let quote = try builder.append(.blockQuote)
        let heading = try builder.append(.heading(level: 2), to: quote)
        try builder.append(.text("Inside"), to: heading)
        let p = try builder.append(.paragraph, to: quote)
        try builder.append(.text("Body"), to: p)
        let view = DocumentServices(try builder.build())
        let headingHandle = try handle(.heading, in: view)
        #expect(MarkdownWriter().write(view, sectionStartingAt: headingHandle).markdown == "## Inside\n\nBody\n")
        #expect(MarkdownWriter().write(view, subtree: try handle(.blockQuote, in: view)).markdown == "> ## Inside\n>\n> Body\n")
    }

    @Test func selectionBudgetsAndCancellationExposeNoOutput() throws {
        let view = DocumentServices(MarkdownWriterExtensionTests.parser().parse("# A\n\nCall[^a]\n\n# B\n\n[^a]: Body[^a]\n"))
        let section = try #require(view.sections().value?.sections.first)
        let options = MarkdownWriterOptions(extensions: .all)
        #expect(MarkdownWriter(options: options, limits: .init(maximumWork: 1)).write(view, section: section).status == .limited)
        #expect(MarkdownWriter(options: options, limits: .init(maximumOutputBytes: 2)).write(view, section: section).markdown == nil)
        let polls = Mutex(0)
        let result = MarkdownWriter(options: options).write(view, section: section) {
            polls.withLock { count in count += 1; return count > 15 }
        }
        #expect(result.status == .cancelled && result.markdown == nil)
    }
}
