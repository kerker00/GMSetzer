import GMSetzer
import Testing
@testable import SetzerAnalysis

struct LintSiblingTraversalTests {
    private func reversedStorage(_ document: Document) throws -> Document {
        let order = [0] + document.nodes.indices.dropFirst().reversed()
        var mapped = Array(repeating: 0, count: order.count)
        for (index, old) in order.enumerated() { mapped[old] = index }
        let nodes = order.map { old in
            let node = document.nodes[old]
            return Node(data: node.data, range: node.range, sourceSegments: node.sourceSegments,
                        firstChild: node.firstChild.map { mapped[$0] }, nextSibling: node.nextSibling.map { mapped[$0] })
        }
        return try Document(source: document.source, nodes: nodes, diagnostics: document.diagnostics,
                            customLeafFallbacks: Dictionary(uniqueKeysWithValues: document.customLeafFallbacks.map { (mapped[$0.key], $0.value) }),
                            tokens: document.tokens.map { tokens in tokens.map { SyntaxToken($0.role, range: $0.range, owner: mapped[$0.owner]) } },
                            renderingPolicy: document.renderingPolicy)
    }

    private func report(_ document: Document, rule: LintRuleID) throws -> LintReport {
        let compiled = LintConfigurationCompiler.compile([.init(origin: "sibling-fixture", assignments: [
            .init(selector: rule.rawValue, setting: .init(enabled: true)),
        ])])
        #expect(compiled.issues.isEmpty)
        var context = LintContext(); context.dialect = .gfm
        return try LintAnalyzer.analyze(document, context: context, configuration: compiled.configuration)
    }

    @Test func rulesFollowSiblingLinksInValidatedNoncanonicalStorage() throws {
        let fixtures: [(String, [LintRuleID])] = [
            ("- [X] One\n- [x] Two\n- [ ]\n- [ ]\n\n  nested\n",
             [.checkboxCharacter, .emptyListItem, .listContentIndent, .listMarkerSpace]),
            ("- - nested\n", [.duplicateListMarkers]),
            ("first\n\n\nsecond\n\n\nthird\n", [.blankLinesAroundParagraphs]),
            ("| A | B |\n|---|---|\n| c | d |\n| e | f |\n", [.tablePipeStyle, .tableColumnStyle]),
        ]
        for (source, rules) in fixtures {
            let document = lintParser().parse(source), reordered = try reversedStorage(document)
            #expect(document.nodes[0].firstChild != reordered.nodes[0].firstChild)
            for rule in rules {
                let expected = try report(document, rule: rule), actual = try report(reordered, rule: rule)
                #expect(actual.findings == expected.findings)
                #expect(actual.completeness == expected.completeness)
                #expect(actual.skippedRules == expected.skippedRules)
                #expect(actual.directiveIssues == expected.directiveIssues)
                if rule == .checkboxCharacter || rule == .emptyListItem || rule == .duplicateListMarkers {
                    #expect(actual.findings.count == 1)
                }
                if rule == .blankLinesAroundParagraphs { #expect(actual.findings.count == 2) }
            }
            let facts = RecommendedFacts(document: reordered, context: .init())
            for table in facts.nodes(.table) {
                let lines = facts.tableLines(table)
                #expect(lines.map { String(decoding: reordered.source[$0.line.start..<$0.line.end], as: UTF8.self) }
                        == ["| A | B |", "|---|---|", "| c | d |", "| e | f |"])
            }
        }
    }

    @Test func referenceScratchDoesNotLeakAcrossGroupsOrEnterProtectedChildren() throws {
        let source = "**[shown][missing]** [outer ![pic][image]](/url) `[hidden]`\n\nplain\n\n[late][later]\n\n[image]: /img\n"
        let document = try reversedStorage(lintParser().parse(source))
        let facts = RecommendedFacts(document: document, context: .init())
        for references in [facts.references, facts.markdownlintReferences] {
            #expect(references.candidates.map(\.spelling) == ["missing", "later"])
            #expect(references.candidates.map { String(decoding: document.source[$0.range.lowerBound..<$0.range.upperBound], as: UTF8.self) }
                    == ["[shown][missing]", "[late][later]"])
            #expect(references.definitions.map(\.spelling) == ["image"])
            #expect(references.used.count == 1)
        }
    }
}
