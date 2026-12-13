import GMSetzer
import Testing
import Synchronization
@testable import SetzerAnalysis

struct MetricSectionFactsTests {
    private func facts(_ source: String) -> RecommendedFacts {
        RecommendedFacts(document: lintParser(["frontmatter", "footnotes"]).parse(source), context: .init())
    }
    private func empty(_ source: String, subsections: Bool = true) throws -> LintReport {
        try lintRecommended(source, rule: .emptySection,
            options: LintObject([("include_subsections", .boolean(subsections))])!, extensions: ["frontmatter", "footnotes"])
    }

    @Test func largeProseDoesNotRequireTextProjectionForBodyPresence() throws {
        let source = "# Full\n\n" + String(repeating: "word ", count: 220_001) + "\n\n# Empty\n"
        let result = try empty(source)
        #expect(result.completeness == .complete && result.skippedRules.isEmpty)
        #expect(result.findings.count == 1)
        #expect(result.findings.first?.diagnostic.message.arguments["section"] == .string("Empty"))
        let prose = try lintRecommended(source, rule: .paragraphStructure)
        #expect(prose.completeness == .incompleteContext)
        #expect(prose.skippedRules.contains { $0.rule == .paragraphStructure && $0.reason == .unsupportedSyntax })
        let withoutHeadings = try empty(String(repeating: "word ", count: 220_001))
        #expect(withoutHeadings.completeness == .complete && withoutHeadings.findings.isEmpty)
    }

    @Test func manyProjectionRootsDoNotExhaustTheStructuralIndex() throws {
        // 100,002 prose roots exceed the unchanged 100,000 projection-root
        // allowance, while 50,001 headings/body blocks fit their own ceilings.
        let source = String(repeating: "# H\n\nbody\n\n", count: 50_001)
        let view = facts(source)
        #expect(throws: LintUnsupportedSyntax.self) { try view.metrics(isCancelled: { false }) }
        let structural = try view.metricSections(isCancelled: { false })
        #expect(structural.sections.count == 50_001)
        #expect(structural.sections.allSatisfy { structural.hasContent($0, subsections: true) })
        let result = try empty(source)
        #expect(result.completeness == .complete && result.skippedRules.isEmpty && result.findings.isEmpty)
    }

    @Test func independentCachesPreserveFailureInEitherRequestOrder() throws {
        let source = "# Full\n\n" + String(repeating: "x", count: 1_000_001) + "\n"
        for structureFirst in [false, true] {
            let view = facts(source)
            if structureFirst { _ = try view.metricSections(isCancelled: { false }) }
            #expect(throws: LintUnsupportedSyntax.self) { try view.metrics(isCancelled: { false }) }
            let structure = try view.metricSections(isCancelled: { false })
            #expect(structure.sections.count == 1)
            #expect(structure.hasContent(structure.sections[0], subsections: true))
            #expect(throws: LintUnsupportedSyntax.self) { try view.metrics(isCancelled: { false }) }
        }
    }

    @Test func structuralAnswersMatchAnIndependentRangeOracle() throws {
        let source = """
        ---
        title: example
        ---

        # Parent

        ## Child

        > text

        ## Empty

        <!-- comment -->

        [ref]: /path

        # Other

        ```text
        opaque
        ```

        # Last
        """
        let view = facts(source), document = view.document
        let structure = try view.metricSections(isCancelled: { false })
        let expected = [true, true, false, true, false]
        for (index, section) in structure.sections.enumerated() {
            #expect(structure.hasContent(section, subsections: true) == expected[index])
            for subsections in [false, true] {
                let end = subsections ? section.end : section.directEnd
                let found = view.indices.contains { i in
                    let node = document.nodes[i]
                    guard node.range.lowerBound >= section.bodyStart && node.range.lowerBound < end else { return false }
                    switch node.data {
                    case .paragraph, .codeBlock, .table, .thematicBreak: return true
                    case .htmlBlock(let block): return block.kind != .comment
                    case .custom(_, let role, _): return role == .block && node.kind != NodeKind("frontmatter.block")
                    default: return false
                    }
                }
                #expect(structure.hasContent(section, subsections: subsections) == found)
            }
        }
        #expect(!structure.hasContent(structure.sections[0], subsections: false))
        #expect(try empty(source).findings.count == 2)
        #expect(try empty(source, subsections: false).findings.count == 3)
        // Prose metrics reuse the same ranges/titles and retain word counts.
        let metrics = try view.metrics(isCancelled: { false })
        #expect(metrics.sections.map(\.heading) == structure.sections.map(\.heading))
        #expect(metrics.wordCount(metrics.blockRange(metrics.sections[0])) == 1)
    }

    @Test func titleProjectionAndCancellationRemainBounded() throws {
        let title = String(repeating: "x", count: 1_000_000)
        let accepted = try empty("# " + title + "\n\nbody\n")
        #expect(accepted.completeness == .complete && accepted.findings.isEmpty)
        let declined = try empty("# " + title + "x\n\nbody\n")
        #expect(declined.completeness == .incompleteContext && !declined.skippedRules.isEmpty)
        #expect(throws: LintStop.self) { try facts("# H\n\nbody\n").metricSections(isCancelled: { true }) }
    }

    @Test func programmaticTitlesShareTheSameDecodedByteLimit() throws {
        let title = String(repeating: "é", count: 250_000)
        for extra in ["", "x"] {
            var builder = DocumentBuilder(source: [])
            for text in [title, title + extra] {
                let heading = try builder.append(.heading(level: 1), range: SourceRange(0, 0))
                try builder.append(.text(text), range: SourceRange(0, 0), to: heading)
            }
            let view = RecommendedFacts(document: try builder.build(), context: .init())
            if extra.isEmpty {
                let structure = try view.metricSections(isCancelled: { false })
                #expect(structure.sections.map(\.title) == [title, title])
            } else {
                do {
                    _ = try view.metricSections(isCancelled: { false })
                    Issue.record("Accepted oversized programmatic titles")
                } catch let error as LintUnsupportedSyntax {
                    #expect(error.message.key == LintUnsupportedCode.metricProjectionLimit.template.key)
                }
            }
        }
    }

    @Test func cancellationInterruptsOversizedProgrammaticTitleBeforeLimitFailure() throws {
        var builder = DocumentBuilder(source: [])
        let heading = try builder.append(.heading(level: 1), range: SourceRange(0, 0))
        let text = String(repeating: "x", count: 100_000)
        for _ in 0..<30 { try builder.append(.text(text), range: SourceRange(0, 0), to: heading) }
        let view = RecommendedFacts(document: try builder.build(), context: .init())
        let calls = Mutex(0)
        // The old whole-title projection made no cancellation calls between
        // these fragments and returned a limit error after concatenating 3 MB.
        #expect(throws: LintStop.self) {
            try view.metricSections(isCancelled: {
                calls.withLock { $0 += 1; return $0 >= 12 }
            })
        }
    }

    @Test(arguments: [NodeKind.heading, .paragraph])
    func structuralCountLimitsAreNotRaised(_ kind: NodeKind) throws {
        var builder = DocumentBuilder(source: [])
        for _ in 0..<100_001 {
            _ = try builder.append(kind == .heading ? .heading(level: 1) : .paragraph, range: SourceRange(0, 0), to: 0)
        }
        let view = RecommendedFacts(document: try builder.build(), context: .init())
        #expect(throws: LintUnsupportedSyntax.self) { try view.metricSections(isCancelled: { false }) }
    }
}
