import GMSetzer
import Testing
@testable import SetzerAnalysis

struct FootnoteParagraphIndentTests {
    private func parser(tokens: Bool = false) throws -> MarkdownParser {
        try MarkdownParser(profile: Profile(name: "footnote-indent", extensions: [.init("footnotes")]),
            extensions: [Footnotes.implementation], collectSyntaxDetails: tokens).validated()
    }
    private func configuration() -> LintConfiguration {
        let compiled = LintConfigurationCompiler.compile([.init(origin: "footnote-indent", assignments: [
            .init(selector: LintRuleID.paragraphIndentation.rawValue, setting: .init(enabled: true))])])
        #expect(compiled.issues.isEmpty)
        return compiled.configuration
    }
    private func report(_ source: [UInt8], tokens: Bool = false) throws -> LintReport {
        let document = try parser(tokens: tokens).parse(bytes: source)
        #expect(document.diagnostics.isEmpty)
        var context = LintContext(); context.extensions = ["footnotes"]
        return try LintAnalyzer.analyze(document, context: context, configuration: configuration())
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func correctionsKeepEveryContainerAndSourceBoundary(_ eol: String) throws {
        let cases = [
            ("[^n]: one\n      two\n", "[^n]: one\n    two\n"),
            ("  [^n]: one\n      two\n", "  [^n]: one\n    two\n"),
            ("[^n]: > one\n    >   two\n", "[^n]: > one\n    > two\n"),
            ("> [^n]: one\n>       two\n", "> [^n]: one\n>     two\n"),
            ("- [^n]: one\n        two\n", "- [^n]: one\n      two\n"),
            ("[^n]: - one\n        two\n", "[^n]: - one\n      two\n"),
            ("[^n]: 12. one\n          two\n", "[^n]: 12. one\n        two\n"),
            ("[^n]: > - one\n    >     two\n", "[^n]: > - one\n    >   two\n"),
            ("[^n]: - > one\n      >   two\n", "[^n]: - > one\n      > two\n"),
            ("[^n]: [^inner]: one\n          two\n", "[^n]: [^inner]: one\n        two\n"),
            ("[^n]: one\n\n    second\n      third\n", "[^n]: one\n\n    second\n    third\n"),
            ("[^n]: one\n\t  two\n", "[^n]: one\n\ttwo\n"),
            ("[^n]: - [ ] one\n        two\n", "[^n]: - [ ] one\n      two\n"),
            ("[^日\\]]: one\n      two\n", "[^日\\]]: one\n    two\n")]
        for tokens in [false, true] {
            for (input, expected) in cases {
                func bytes(_ text: String) -> [UInt8] {
                    Array(("\u{FEFF}Use[^n].\n\n" + text).split(separator: "\n", omittingEmptySubsequences: false).joined(separator: eol).utf8)
                }
                let source = bytes(input), output = bytes(expected)
                let result = try report(source, tokens: tokens)
                #expect(result.completeness == .complete && result.skippedRules.isEmpty, "\(input)")
                #expect(result.findings.count == 1, "\(input)")
                let finding = try #require(result.findings.first), fix = try #require(finding.fixes.first)
                #expect(fix.safety == .reviewRequired && fix.consent == [.reflow])
                try finding.diagnostic.validate(in: source)
                let selection = LintFixSelection(snapshot: LintSnapshotIdentity(source), finding: finding)
                #expect(LintFixPlanner.plan([selection]).skipped.first?.reason == .reviewRequired)
                var policy = LintFixPolicy(); policy.allowReviewRequired = true
                #expect(LintFixPlanner.plan([selection], policy: policy).skipped.first?.reason == .consentRequired)
                policy.consent = [.reflow]
                let plan = LintFixPlanner.plan([selection], policy: policy)
                #expect(try plan.applying(to: [nil: source])[nil] == output, "\(input)")
                for edit in plan.targets.flatMap(\.edits) {
                    #expect(SourceIndex(source).utf16Range(for: edit.range) != nil)
                    #expect(edit.expected.allSatisfy { $0 == 32 || $0 == 9 })
                }
                let parsed = try parser(tokens: tokens)
                #expect(FootnotesHTMLRenderer().render(parsed.parse(bytes: source)) == FootnotesHTMLRenderer().render(parsed.parse(bytes: output)))
                #expect(try report(output, tokens: tokens).findings.isEmpty)
                var stale = source; stale[3] = 88
                #expect(throws: LintFixPlanError.self) { try plan.applying(to: [nil: stale]) }
            }
        }
    }

    @Test func requiredAndLazyPrefixesAreNotExcessIndentation() throws {
        for source in ["[^n]: one\n    two\n", "[^n]: one\n\ttwo\n", "[^n]: > one\n    > two\n",
                       "[^n]: > one\n    two\n", "[^n]: - one\n    two\n", "[^n]: - one\n     two\n",
                       "[^n]: - one\n      two\n", "- [^n]: one\n      two\n",
                       "[^n]: -\n      one\n      two\n", "[^n]: 1.\n       one\n       two\n",
                       "[^long-label]: -\tone\n         two\n", "[^n]:\n\n        code\n        block\n"] {
            let result = try report(Array(source.utf8))
            #expect(result.completeness == .complete && result.skippedRules.isEmpty, "\(source)")
            #expect(result.findings.isEmpty, "\(source)")
        }
    }

    @Test func partialTabsAreReportedWithoutUnsafeProposals() throws {
        for (source, excess) in [("[^n]: > one\n    >\ttwo\n", 2), ("[^n]: - one\n    \t two\n", 3)] {
            let result = try report(Array(source.utf8))
            #expect(result.completeness == .complete && result.skippedRules.isEmpty)
            #expect(result.findings.count == 1)
            let finding = try #require(result.findings.first)
            #expect(finding.fixes.isEmpty)
            #expect(finding.diagnostic.message.arguments["actual"] == .integer(excess))
            try finding.diagnostic.validate(in: result.source)
        }
    }

    @Test func invalidOriginalBytesRemainOutsideEdits() throws {
        let source = Array("Use[^n].\n\n[^n]: ".utf8) + [0xF0, 0x9F, 0x92] + Array("\n      two\n".utf8)
        let result = try report(source)
        #expect(result.completeness == .complete && result.findings.count == 1)
        let changed = try #require(result.findings.first?.fixes.first).fix.applying(to: source)
        #expect(changed == Array("Use[^n].\n\n[^n]: ".utf8) + [0xF0, 0x9F, 0x92] + Array("\n    two\n".utf8))
    }

    @Test func projectionUsesTheExistingWorkAndCancellationBudget() throws {
        let document = try parser().parse("[^n]: one\n      two\n")
        let facts = RecommendedFacts(document: document, context: .init())
        let paragraph = try #require(facts.nodes(.paragraph).first)
        var geometry = FootnoteParagraphGeometry(facts)
        var budget = MetricBudget(isCancelled: { false }); budget.remaining = 1
        #expect(throws: LintUnsupportedSyntax.self) { try geometry.prefixes(for: paragraph, budget: &budget) }
        var cancelled = MetricBudget(isCancelled: { true })
        #expect(throws: LintStop.self) { try geometry.prefixes(for: paragraph, budget: &cancelled) }
    }

    @Test func unknownHostContainersRemainOpaque() throws {
        let source = Array("  [^n]: one\n      two\n".utf8)
        let parsed = try parser().parse(bytes: source)
        var builder = DocumentBuilder(source: source)
        let host = try builder.append(.custom(kind: NodeKind("host.container"), role: .block, attributes: [:]),
            range: SourceRange(0, source.count), to: 0)
        var pending = parsed.children(of: 0).reversed().map { ($0, host) }
        while let (old, parent) = pending.popLast() {
            let node = parsed.nodes[old]
            let new = try builder.append(node.data, range: node.range, sourceSegments: node.sourceSegments, to: parent)
            pending.append(contentsOf: parsed.children(of: old).reversed().map { ($0, new) })
        }
        let report = try LintAnalyzer.analyze(builder.build(), configuration: configuration())
        #expect(report.completeness == .complete && report.findings.isEmpty && report.skippedRules.isEmpty)
    }

    @Test func mismatchedDefinitionMetadataDeclinesPrefixGeometry() throws {
        let parsed = try parser().parse("[^n]: one\n      two\n")
        var nodes = parsed.nodes
        let index = try #require(nodes.firstIndex { $0.kind == Footnotes.definitionKind })
        let old = nodes[index]
        nodes[index] = Node(data: .custom(kind: Footnotes.definitionKind, role: .block,
            attributes: ["label": .string("other")]), range: old.range, sourceSegments: old.sourceSegments,
            firstChild: old.firstChild, nextSibling: old.nextSibling)
        let document = try Document(source: parsed.source, nodes: nodes, diagnostics: parsed.diagnostics)
        let report = try LintAnalyzer.analyze(document, configuration: configuration())
        #expect(report.completeness == .incompleteContext && report.findings.isEmpty)
        #expect(report.skippedRules.contains { $0.rule == .paragraphIndentation && $0.reason == .unsupportedSyntax })
    }
}
