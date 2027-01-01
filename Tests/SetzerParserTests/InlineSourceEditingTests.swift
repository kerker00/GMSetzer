import GMSetzer
import Synchronization
import Testing

@Suite struct InlineSourceEditingTests {
    private func range(_ selected: String, in source: String) throws -> SourceRange {
        let bytes = Array(source.utf8), needle = Array(selected.utf8)
        let start = try #require((0...max(0, bytes.count - needle.count)).first {
            $0 + needle.count <= bytes.count && bytes[$0..<($0 + needle.count)].elementsEqual(needle)
        })
        return .init(start, start + needle.count)
    }
    private func command(_ source: String, selecting selected: String, style: MarkdownInlineStyle,
                         action: MarkdownInlineEditAction = .toggle) throws -> (String, MarkdownSourceEditPlan) {
        let bytes = Array(source.utf8)
        let plan = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: range(selected, in: source), style: style, action: action)
        return (String(decoding: try plan.applying(to: bytes), as: UTF8.self), plan)
    }
    private func selected(_ result: String, _ plan: MarkdownSourceEditPlan) -> String {
        String(decoding: Array(result.utf8)[plan.selection.lowerBound..<plan.selection.upperBound], as: UTF8.self)
    }

    @Test func appliesThreeStylesWithExactInsertionsAndContentSelection() throws {
        for (style, marker) in [(MarkdownInlineStyle.emphasis, "*"), (.strong, "**"), (.strikethrough, "~~")] {
            let source = "before word after\r\n"
            let (result, plan) = try command(source, selecting: "word", style: style)
            #expect(result == "before " + marker + "word" + marker + " after\r\n")
            #expect(plan.edits.count == 2 && plan.edits.allSatisfy { $0.range.isEmpty && $0.expected.isEmpty })
            #expect(plan.affectedRange == (try range("word", in: source)))
            #expect(selected(result, plan) == "word")
        }
    }
    @Test func togglesAndExplicitApplyRemoveAreSnapshotBound() throws {
        for style in [MarkdownInlineStyle.emphasis, .strong, .strikethrough, .code] {
            let original = Array("before word after".utf8)
            let apply = try MarkdownSourceEdit.inlineFormat(bytes: original, selection: .init(7, 11), style: style)
            let candidate = try apply.applying(to: original)
            let noOp = try MarkdownSourceEdit.inlineFormat(bytes: candidate, selection: apply.selection, style: style, action: .apply)
            #expect(noOp.edits.isEmpty)
            #expect(try noOp.applying(to: candidate) == candidate)
            let remove = try MarkdownSourceEdit.inlineFormat(bytes: candidate, selection: apply.selection, style: style)
            #expect(try remove.applying(to: candidate) == original)
            #expect(throws: DocumentServiceIssue.self) { try apply.applying(to: Array("BEFORE word after".utf8)) }
            #expect(throws: DocumentServiceIssue.self) { try noOp.applying(to: candidate + [10]) }
        }
    }
    @Test func removesSourceSpelledUnderscoresAndSingleTildes() throws {
        for (source, style) in [("_word_", MarkdownInlineStyle.emphasis), ("__word__", .strong), ("~word~", .strikethrough)] {
            let (result, plan) = try command(source, selecting: source, style: style)
            #expect(result == "word")
            #expect(plan.selection == SourceRange(0, 4))
        }
    }
    @Test func nestedFormatsUseAnAlternateMarkerWhenNeeded() throws {
        #expect(try command("**word**", selecting: "word", style: .emphasis, action: .apply).0 == "**_word_**")
        #expect(try command("*word*", selecting: "*word*", style: .strong, action: .apply).0 == "__*word*__")
        #expect(try command("*word*", selecting: "word", style: .strong).0 == "***word***")
    }
    @Test func trimsUnicodeEdgeWhitespaceWithoutRewritingIt() throws {
        let source = "left \t word \u{A0} right"
        let (result, plan) = try command(source, selecting: " \t word \u{A0} ", style: .strong)
        #expect(result == "left \t **word** \u{A0} right")
        #expect(selected(result, plan) == "word")
        #expect(throws: DocumentServiceIssue.self) { try command("a   b", selecting: "   ", style: .emphasis) }
    }
    @Test func preservesEscapesEntitiesAndCombiningUnicode() throws {
        let source = "left &amp; \\* e\u{301} 😀 right\r\n"
        let selection = "&amp; \\* e\u{301} 😀"
        let (result, plan) = try command(source, selecting: selection, style: .strong)
        #expect(result == "left **" + selection + "** right\r\n")
        #expect(selected(result, plan) == selection)
        #expect(throws: DocumentServiceIssue.self) { try command(source, selecting: "amp", style: .strong) }
        #expect(throws: DocumentServiceIssue.self) { try command(source, selecting: "*", style: .strong) }
    }
    @Test func retainsBOMAndContainerPrefixes() throws {
        let source = "\u{FEFF}> - ## 😀 title\r\n"
        let (result, _) = try command(source, selecting: "😀 title", style: .strong)
        #expect(result == "\u{FEFF}> - ## **😀 title**\r\n")
    }
    @Test func plainParagraphSoftBreaksAreSupportedButProjectedPrefixesRefuse() throws {
        #expect(try command("one\r\ntwo\r\n", selecting: "one\r\ntwo", style: .strong).0 == "**one\r\ntwo**\r\n")
        #expect(throws: DocumentServiceIssue.self) { try command("> one\r\n> two\r\n", selecting: "one\r\n> two", style: .strong) }
        #expect(throws: DocumentServiceIssue.self) { try command("one\n\ntwo", selecting: "one\n\ntwo", style: .strong) }
    }
    @Test func explicitLinksAndReferenceKeysRemainBound() throws {
        let explicit = "[word](/url \"title\")"
        #expect(try command(explicit, selecting: "word", style: .emphasis).0 == "[*word*](/url \"title\")")
        let reference = "[word][r]\n\n[r]: /url\n"
        #expect(try command(reference, selecting: "word", style: .strong).0 == "[**word**][r]\n\n[r]: /url\n")
        let retarget = "[x]\n\n[x]: /same\n[*x*]: /same\n[_x_]: /same\n"
        #expect(throws: DocumentServiceIssue.self) { try command(retarget, selecting: "x", style: .emphasis) }
    }
    @Test func completeLinksAndImagesCanBeWrappedButDestinationsCannot() throws {
        let source = "a [word](/url) ![alt](/image) z"
        #expect(try command(source, selecting: "[word](/url)", style: .strong).0 == "a **[word](/url)** ![alt](/image) z")
        #expect(try command(source, selecting: "![alt](/image)", style: .strong).0 == "a [word](/url) **![alt](/image)** z")
        #expect(throws: DocumentServiceIssue.self) { try command(source, selecting: "/url", style: .strong) }
        #expect(throws: DocumentServiceIssue.self) { try command(source, selecting: "alt", style: .strong) }
    }
    @Test func partialAndMixedRemovalRefuseInsteadOfExpanding() throws {
        #expect(throws: DocumentServiceIssue.self) { try command("a **bold** c", selecting: "old** c", style: .emphasis) }
        for action in [MarkdownInlineEditAction.toggle, .remove] {
            #expect(throws: DocumentServiceIssue.self) { try command("**word**", selecting: "or", style: .strong, action: action) }
            #expect(throws: DocumentServiceIssue.self) { try command("`word`", selecting: "or", style: .code, action: action) }
        }
        #expect(try command("**word**", selecting: "or", style: .strong, action: .apply).1.edits.isEmpty)
        #expect(try command("word", selecting: "word", style: .strong, action: .remove).1.edits.isEmpty)
        #expect(throws: DocumentServiceIssue.self) { try command("a **bold** c", selecting: "a **bold** c", style: .strong, action: .remove) }
    }
    @Test func removalCoalescesAdjacentTextButCannotRetargetReferences() throws {
        #expect(try command("a*word*b", selecting: "word", style: .emphasis).0 == "awordb")
        let reference = "[_x_]\n\n[x]: /same\n[_x_]: /same\n"
        #expect(throws: DocumentServiceIssue.self) { try command(reference, selecting: "_x_", style: .emphasis, action: .remove) }
        let automatic = "word https://example.test/a and <https://example.test/b>"
        #expect(try command(automatic, selecting: "word", style: .strong).0 == "**word** https://example.test/a and <https://example.test/b>")
    }
    @Test func protectedSyntaxAndPartialCodeDoNotProducePlans() throws {
        for (source, selection) in [("```\nword\n```", "word"), ("<div>\nword\n</div>", "word"), ("a <b>word</b>", "<b>"), ("`word`", "or")] {
            #expect(throws: DocumentServiceIssue.self) { try command(source, selecting: selection, style: .strong) }
        }
        #expect(try command("a `word` z", selecting: "`word`", style: .strong).0 == "a **`word`** z")
    }
    @Test func intrawordPunctuationAndBackslashEdgesAreQualified() throws {
        #expect(try command("prewordpost", selecting: "word", style: .emphasis).0 == "pre*word*post")
        #expect(try command("* word", selecting: "word", style: .emphasis).0 == "* *word*")
        let (result, plan) = try command("word\\", selecting: "word\\", style: .emphasis)
        #expect(result == "*word\\\\*")
        #expect(selected(result, plan) == "word\\\\")
        #expect(throws: DocumentServiceIssue.self) { try command("before\\word", selecting: "word", style: .emphasis) }
    }
    @Test func codeUsesLongerBackticksAndPadding() throws {
        for (source, expected) in [("a`b", "``a`b``"), ("`a", "`` `a ``"), ("a`", "`` a` ``"), ("a```b", "````a```b````")] {
            let (result, plan) = try command(source, selecting: source, style: .code)
            #expect(result == expected)
            #expect(selected(result, plan) == source)
            #expect(MarkdownParser(profile: .gfm).parse(result).nodes.contains { $0.data == .code(source) })
        }
    }
    @Test func codePreservesSelectedWhitespaceWithExplicitPadding() throws {
        let (result, plan) = try command("before a after", selecting: " a ", style: .code)
        #expect(result == "before`  a  `after")
        #expect(selected(result, plan) == " a ")
        #expect(MarkdownParser().parse(result).nodes.contains { $0.data == .code(" a ") })
        #expect(try command("a   b", selecting: "   ", style: .code).0 == "a`   `b")
    }
    @Test func codeLiteralizesSourceRatherThanDecodedMarkup() throws {
        let source = "left &amp; \\* [x](/url) right"
        let raw = "&amp; \\* [x](/url)"
        let (result, _) = try command(source, selecting: raw, style: .code)
        #expect(result == "left `" + raw + "` right")
        #expect(MarkdownParser(profile: .gfm).parse(result).nodes.contains { $0.data == .code(raw) })
    }
    @Test func codeNormalizesOnlyItsDeclaredLineBreakSemantics() throws {
        let (result, _) = try command("one\r\ntwo\r\n", selecting: "one\r\ntwo", style: .code)
        #expect(result == "`one\r\ntwo`\r\n")
        #expect(MarkdownParser().parse(result).nodes.contains { $0.data == .code("one two") })
    }
    @Test func nulRepairAndCodeWhitespaceUseNativeLiteralSemantics() throws {
        for style in [MarkdownInlineStyle.emphasis, .strong, .strikethrough, .code] {
            let (result, _) = try command("a\0b", selecting: "a\0b", style: style)
            let parsed = MarkdownParser(profile: .gfm).parse(result)
            #expect(parsed.nodes.contains { $0.data == .text("a\u{FFFD}b") || $0.data == .code("a\u{FFFD}b") })
        }
        #expect(try command("`\t`", selecting: "`\t`", style: .code).0 == "&#9;")
    }
    @Test func codeRemovalEscapesLiteralMarkupAndKeepsOutsideReferences() throws {
        let source = "`[x][r] &amp; *x* <b> https://a`\n\n[r]: /url\n"
        let (result, plan) = try command(source, selecting: "`[x][r] &amp; *x* <b> https://a`", style: .code)
        let parsed = MarkdownParser(profile: .gfm).parse(result)
        #expect(!parsed.nodes.contains { [.link, .emphasis, .htmlInline, .code].contains($0.kind) })
        let text = parsed.nodes.compactMap { node -> String? in if case .text(let value) = node.data { value } else { nil } }.joined()
        #expect(text == "[x][r] &amp; *x* <b> https://a")
        #expect(result.hasSuffix("\n\n[r]: /url\n"))
        #expect(selected(result, plan).hasPrefix("\\[x\\]\\[r\\]"))
    }
    @Test func codeRemovalRetainsLeadingTrailingAndAllWhitespace() throws {
        #expect(try command("before`  a  `after", selecting: " a ", style: .code).0 == "before&#32;a&#32;after")
        #expect(try command("`    `", selecting: "`    `", style: .code).0 == "&#32;&#32;&#32;&#32;")
    }
    @Test func tableCellFormattingKeepsEscapedAndOtherCells() throws {
        let source = "| a\\|b | c |\n| --- | --- |\n| d | e |\n"
        #expect(try command(source, selecting: "a\\|b", style: .strong).0 == "| **a\\|b** | c |\n| --- | --- |\n| d | e |\n")
    }
    @Test func unrelatedOptionalPayloadsStayExact() throws {
        let source = "---\na: b\n---\n\nword\n"
        let parser = MarkdownParser(profile: .init(name: "front", extensions: [.init(FrontMatter.implementation.identifier)]),
                                    extensions: NativeExtensions.implementations, collectSyntaxDetails: true)
        let bytes = Array(source.utf8)
        let plan = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: range("word", in: source), style: .strong, parser: parser)
        #expect(String(decoding: try plan.applying(to: bytes), as: UTF8.self) == "---\na: b\n---\n\n**word**\n")
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: range("a: b", in: source), style: .strong, parser: parser) }
    }
    @Test func invalidPositionsGrammarDetailsAndCommandIdentitiesRefuse() {
        let source = Array("# 😀\r\n".utf8)
        for range in [SourceRange(0, 0), .init(3, 4), .init(7, 8), .init(0, 100)] {
            #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: source, selection: range, style: .strong) }
        }
        let bytes = Array("word".utf8), selection = SourceRange(0, 4)
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strikethrough, parser: .init(profile: .commonMark, collectSyntaxDetails: true)) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong, parser: .init(profile: .gfm)) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .init(rawValue: "unknown")) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong, action: .init(rawValue: "unknown")) }
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: [97, 255], selection: .init(0, 1), style: .strong) }
    }
    @Test func incompleteParsesAndStrippedNativeFactsRefuse() throws {
        let source = Array("> > word".utf8)
        let shallow = MarkdownParser(profile: .gfm, limits: .init(maximumContainerDepth: 1), collectSyntaxDetails: true)
        #expect(throws: DocumentServiceIssue.self) { try MarkdownSourceEdit.inlineFormat(bytes: source, selection: .init(4, 8), style: .strong, parser: shallow) }
        let strip = BlockTransform("strip") { document in
            try Document(source: document.source, nodes: document.nodes, diagnostics: document.diagnostics,
                         customLeafFallbacks: document.customLeafFallbacks, tokens: [], renderingPolicy: document.renderingPolicy)
        }
        let parser = MarkdownParser(profile: .init(name: "strip", extensions: [.init("test")]),
            extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [strip])], collectSyntaxDetails: true)
        #expect(parser.parse("**word**").diagnostics.isEmpty)
        for action in [MarkdownInlineEditAction.apply, .remove, .toggle] {
            do {
                _ = try MarkdownSourceEdit.inlineFormat(bytes: Array("**word**".utf8), selection: .init(2, 6), style: .strong, action: action, parser: parser)
                Issue.record("Missing native markers must refuse")
            } catch let issue as DocumentServiceIssue { #expect(issue.code == "edit.inline.missingMarkers") }
        }
        let reference = "[x]\n\n[x]: /same\n[*x*]: /same\n[_x_]: /same\n"
        do {
            _ = try MarkdownSourceEdit.inlineFormat(bytes: Array(reference.utf8), selection: .init(1, 2), style: .emphasis, parser: parser)
            Issue.record("Missing native reference components must refuse")
        } catch let issue as DocumentServiceIssue { #expect(issue.code == "edit.inline.missingBindings") }
    }
    @Test func unrelatedSemanticAttributesHaveAnExactDepthBound() throws {
        let kind = NodeKind("test.opaque")
        for depth in [64, 65] {
            var value = SyntaxValue.string("opaque")
            for _ in 0..<depth { value = .array([value]) }
            let attributes = ["value": value]
            let annotate = BlockTransform("annotate") { document in
                var fallbacks: [Int: String] = [:]
                let nodes = document.nodes.enumerated().map { i, node in
                    if node.data == .text("opaque") {
                        fallbacks[i] = "opaque"
                        return Node(data: .custom(kind: kind, role: .inline, attributes: attributes), range: node.range)
                    }
                    return node
                }
                return try Document(source: document.source, nodes: nodes, customLeafFallbacks: fallbacks,
                                    tokens: document.tokens, renderingPolicy: document.renderingPolicy)
            }
            let parser = MarkdownParser(profile: .init(name: "bounded", extensions: [.init("test")]),
                extensions: [MarkdownExtension("test", nodeKinds: [kind], postInlineTransforms: [annotate])], collectSyntaxDetails: true)
            let bytes = Array("word\n\nopaque\n".utf8)
            if depth == 64 {
                let plan = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: .init(0, 4), style: .strong, parser: parser)
                #expect(try plan.applying(to: bytes) == Array("**word**\n\nopaque\n".utf8))
            } else {
                do {
                    _ = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: .init(0, 4), style: .strong, parser: parser)
                    Issue.record("Excessive attribute depth must refuse")
                } catch let issue as DocumentServiceIssue { #expect(issue.code == "limit.attributeDepth" && issue.status == .limited) }
            }
        }
    }
    @Test func selectedGrammarDoesNotGainOptionalFeatures() throws {
        let bytes = Array("word ~~literal~~".utf8)
        let parser = MarkdownParser(profile: .commonMark, collectSyntaxDetails: true)
        for style in [MarkdownInlineStyle.emphasis, .strong, .code] {
            let plan = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: .init(0, 4), style: style, parser: parser)
            let result = try plan.applying(to: bytes)
            #expect(String(decoding: result, as: UTF8.self).hasSuffix(" ~~literal~~"))
            #expect(!parser.parse(bytes: result).nodes.contains { $0.kind == .strikethrough })
        }
    }
    @Test func validationFollowsTreeLinksAfterStorageReordering() throws {
        let reorder = BlockTransform("reorder") { document in
            let order = [0] + Array(document.nodes.indices.dropFirst().reversed())
            var mapping = [Int](repeating: 0, count: order.count)
            for (new, old) in order.enumerated() { mapping[old] = new }
            let nodes = order.map { old in
                let node = document.nodes[old]
                return Node(data: node.data, range: node.range, sourceSegments: node.sourceSegments,
                    firstChild: node.firstChild.map { mapping[$0] }, nextSibling: node.nextSibling.map { mapping[$0] })
            }
            return try Document(source: document.source, nodes: nodes,
                tokens: document.tokens?.map { .init($0.role, range: $0.range, owner: mapping[$0.owner]) },
                renderingPolicy: document.renderingPolicy)
        }
        let parser = MarkdownParser(profile: .init(name: "reorder", extensions: [.init("test")]),
            extensions: [MarkdownExtension("test", nodeKinds: [], postInlineTransforms: [reorder])], collectSyntaxDetails: true)
        let source = "before word [one][r] **two**\n\n[r]: /url\n", bytes = Array(source.utf8)
        let plan = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: range("word", in: source), style: .strong, parser: parser)
        #expect(String(decoding: try plan.applying(to: bytes), as: UTF8.self) == "before **word** [one][r] **two**\n\n[r]: /url\n")
    }
    @Test func finiteSourceAndServiceLimitsFailClosed() throws {
        let bytes = Array("word".utf8), selection = SourceRange(0, 4)
        #expect(try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong, control: .init(maximumSourceBytes: 4)).edits.count == 2)
        for control in [DocumentServiceControl(maximumSourceBytes: 3), .init(maximumVisitedNodes: 0), .init(maximumEntries: 0), .init(maximumOutputBytes: 0), .init(maximumWork: 0)] {
            do {
                _ = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong, control: control)
                Issue.record("Expected a resource refusal")
            } catch let issue as DocumentServiceIssue { #expect(issue.status == .limited) }
        }
    }
    @Test func cancellationAtEarlyMiddleAndFinalCheckpointsNeverReturnsAPlan() throws {
        let source = "before **existing** word after [x][r]\n\n[r]: /url\n", bytes = Array(source.utf8)
        let selection = try range("word", in: source), total = Mutex(0)
        _ = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong,
            control: .init(isCancelled: { total.withLock { $0 += 1; return false } }))
        let calls = total.withLock { $0 }
        for checkpoint in [1, calls / 3, 2 * calls / 3, calls - 1] {
            let count = Mutex(0)
            do {
                _ = try MarkdownSourceEdit.inlineFormat(bytes: bytes, selection: selection, style: .strong,
                    control: .init(isCancelled: { count.withLock { $0 += 1; return $0 >= checkpoint } }))
                Issue.record("Cancellation must not return an applicable plan")
            } catch let issue as DocumentServiceIssue { #expect(issue.status == .cancelled) }
        }
    }
}
