import GMSetzer
import Testing
import Synchronization
@testable import SetzerAnalysis
@testable import GMSetzer

struct LintFixAllTests {
    private func config(_ id: LintRuleID, _ pairs: [(String, LintValue)] = []) throws -> LintConfiguration {
        let result = LintConfigurationCompiler.compile([.init(origin: "fix-all-tests", assignments: [
            .init(selector: id.rawValue, setting: .init(enabled: true, options: LintObject(pairs)!))])])
        #expect(result.issues.isEmpty); return result.configuration
    }
    private func fixes(_ source: String, _ id: LintRuleID, pairs: [(String, LintValue)] = [], policy: LintFixPolicy = .init(), rounds: Int = 10) throws -> LintFixAllResult {
        try MarkdownLint.fixAll(bytes: Array(source.utf8), configuration: config(id, pairs), policy: policy, maximumRounds: rounds)
    }
    private func replacement(_ term: String, _ replacement: String) -> LintValue {
        .object(LintObject([("term", .string(term)), ("replacement", .string(replacement))])!)
    }
    @Test func facadeMatchesOneExplicitParseAndAnalysis() throws {
        let source = Array("# H\n\n### Deep\n".utf8), parser = MarkdownParser(), configuration = try config(.headingIncrement)
        let direct = try LintAnalyzer.analyze(parser.parse(bytes: source), configuration: configuration)
        let facade = try MarkdownLint.lint(bytes: source, parser: parser, configuration: configuration)
        #expect(direct.findings == facade.findings && direct.configurationIdentity == facade.configurationIdentity)
        #expect(facade.source == source)
    }
    @Test func safeWhitespaceConvergesAndEveryReturnedReportOwnsItsBytes() throws {
        for (source, rule, expected) in [("a \n", LintRuleID.trailingSpaces, "a\n"), ("a\tb\n", .hardTabs, "a b\n"), ("# H", .finalNewline, "# H\n"), ("a\n\n\n\nb\n", .multipleBlankLines, "a\n\nb\n")] {
            let result = try fixes(source, rule)
            #expect(result.source == Array(expected.utf8), "\(rule): \(result.issue?.code.rawValue ?? result.stopReason.rawValue)")
            #expect(result.stopReason == .converged && result.rounds == 1)
            #expect(result.report?.source == result.source && result.findings.isEmpty)
            #expect(result.history[0].before == LintSnapshotIdentity(Array(source.utf8)))
            #expect(result.history[0].after == LintSnapshotIdentity(result.source))
        }
    }
    @Test func repeatedExecutionIsIdempotentAfterConvergence() throws {
        let first = try fixes("a \n", .trailingSpaces)
        let second = try MarkdownLint.fixAll(bytes: first.source, configuration: config(.trailingSpaces))
        #expect(second.source == first.source && second.rounds == 0 && second.stopReason == .converged)
    }
    @Test func noProposalIsDistinctFromACompletelyFixedDocument() throws {
        let result = try fixes("### Heading\n", .firstHeadingLevel)
        #expect(result.stopReason == .noApplicableFixes && result.rounds == 0 && result.findings.count == 1)
        #expect(result.source == Array("### Heading\n".utf8))
    }
    @Test func reviewAndConsentAreIndependentRequirements() throws {
        let denied = try fixes("github\n", .properNames, pairs: [("names", .array([.string("GitHub")]))])
        #expect(denied.stopReason == .noApplicableFixes && denied.lastPlan?.skipped.first?.reason == .reviewRequired)
        var review = LintFixPolicy(); review.allowReviewRequired = true
        let consentMissing = try fixes("github\n", .properNames, pairs: [("names", .array([.string("GitHub")]))], policy: review)
        #expect(consentMissing.lastPlan?.skipped.first?.reason == .consentRequired)
        review.consent = [.caseChange]
        let allowed = try fixes("github\n", .properNames, pairs: [("names", .array([.string("GitHub")]))], policy: review)
        #expect(allowed.source == Array("GitHub\n".utf8) && allowed.stopReason == .converged)
    }
    @Test func contradictoryReplacementCyclesStopBeforeReapplyingASeenState() throws {
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let result = try fixes("foo\n", .forbiddenTerms, pairs: [("replacements", .array([replacement("foo", "bar"), replacement("bar", "foo")]))], policy: policy)
        #expect(result.rounds == 1 && result.stopReason == .repeatedState)
        #expect(result.source == Array("bar\n".utf8) && result.findings.count == 1)
        #expect(result.lastPlan?.targets.first?.snapshot == LintSnapshotIdentity(result.source))
    }
    @Test func roundLimitReturnsFreshRemainingFindings() throws {
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let pairs = [("replacements", LintValue.array([replacement("foo", "bar"), replacement("bar", "baz")]))]
        let zero = try fixes("foo\n", .forbiddenTerms, pairs: pairs, policy: policy, rounds: -1)
        #expect(zero.rounds == 0 && zero.stopReason == .roundLimit && zero.findings.count == 1)
        let one = try fixes("foo\n", .forbiddenTerms, pairs: pairs, policy: policy, rounds: 1)
        #expect(one.rounds == 1 && one.stopReason == .roundLimit && one.source == Array("bar\n".utf8))
        #expect(one.report?.source == one.source)
        let all = try fixes("foo\n", .forbiddenTerms, pairs: pairs, policy: policy, rounds: Int.max)
        #expect(all.rounds == 2 && all.stopReason == .converged && all.source == Array("baz\n".utf8))
    }
    @Test func overlappingSafeFixesDoNotPickAWinner() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: [
            .init(selector: LintRuleID.trailingSpaces.rawValue, setting: .init(enabled: true)),
            .init(selector: LintRuleID.finalNewline.rawValue, setting: .init(enabled: true))])]).configuration
        let result = try MarkdownLint.fixAll(bytes: Array("a ".utf8), configuration: configuration)
        #expect(result.stopReason == .conflict && result.rounds == 0 && result.lastPlan?.conflicts.count == 1)
        #expect(result.source == Array("a ".utf8))
    }
    @Test func fixedSnapshotBoundContextRequiresARefreshProvider() throws {
        var context = LintContext(); context.pasteFragment = .init(0, 3)
        let source = Array("a \n".utf8), configuration = try config(.trailingSpaces)
        let fixed = try MarkdownLint.fixAll(bytes: source, context: context, configuration: configuration)
        #expect(fixed.source == source && fixed.issue?.code == .contextNeedsRefresh)
        let refreshed = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { bytes in
            var value = LintContext(); value.pasteFragment = .init(0, bytes.count); return value
        }, configuration: configuration)
        #expect(refreshed.stopReason == .converged && refreshed.source == Array("a\n".utf8))
    }
    @Test func decliningOrRenamingAContextDoesNotAcceptCandidateBytes() throws {
        let source = Array("a \n".utf8), configuration = try config(.trailingSpaces)
        let declined = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { bytes in bytes.count == 3 ? LintContext() : nil }, configuration: configuration)
        #expect(declined.source == source && declined.issue?.code == .contextNeedsRefresh)
        let renamed = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { bytes in
            var context = LintContext(); context.key = LintDocumentKey(path: bytes.count == 3 ? "a.md" : "b.md"); return context
        }, configuration: configuration)
        #expect(renamed.source == source && renamed.issue?.code == .contextKeyChanged)
    }
    @Test func cancellationAndSourceLimitsStopBeforeParsing() throws {
        var control = LintRunControl(); control.isCancelled = { true }
        let configuration = try config(.finalNewline)
        let cancelled = try MarkdownLint.fixAll(bytes: Array("a".utf8), configuration: configuration, control: control)
        #expect(cancelled.issue?.code == .cancelled && cancelled.report == nil && cancelled.rounds == 0)
        #expect(throws: MarkdownLintError.self) { try MarkdownLint.lint(bytes: Array("a".utf8), configuration: configuration, control: control) }
        control = .init(); control.maximumWorkspaceBytes = 0
        let limited = try MarkdownLint.fixAll(bytes: [97], configuration: configuration, control: control)
        #expect(limited.issue?.code == .sourceLimit && limited.report == nil)
    }
    @Test func cancellationAfterContextCallbackDoesNotParseOrMutate() throws {
        let cancelled = Mutex(false)
        var control = LintRunControl(); control.isCancelled = { cancelled.withLock { $0 } }
        let result = try MarkdownLint.fixAll(bytes: [97], contextForSnapshot: { _ in cancelled.withLock { $0 = true }; return LintContext() }, configuration: config(.finalNewline), control: control)
        #expect(result.source == [97] && result.report == nil && result.issue?.code == .cancelled)
    }
    @Test func incompleteNewSnapshotAnalysisRetainsTheLastAcceptedSource() throws {
        let source = Array("a \n".utf8), configuration = try config(.trailingSpaces)
        let result = try MarkdownLint.fixAll(bytes: source, contextForSnapshot: { _ in LintContext() }, configuration: configuration, control: .init())
        #expect(result.stopReason == .converged)
        let unavailable = try MarkdownLint.fixAll(bytes: source, configuration: config(.fileExtension))
        #expect(unavailable.source == source && unavailable.issue?.code == .analysisIncomplete)
    }
    @Test func malformedDirectivesBlockAutomaticEdits() throws {
        let source = Array("<!-- gmsetzer-disable unknown-rule -->\na \n".utf8)
        let result = try MarkdownLint.fixAll(bytes: source, configuration: config(.trailingSpaces))
        #expect(result.source == source && result.rounds == 0 && result.issue?.code == .analysisIncomplete)
        #expect(result.report?.directiveIssues.isEmpty == false)
    }
    @Test func safeSemanticGuardPreservesSpacingAroundInlineMarkupAndRawPayloads() throws {
        let parser = lintParser()
        for (a, b, same) in [("a\tb\n", "a    b\n", true), ("a **b**\n", "a**b**\n", false), ("`é`\n", "`é`\n", false), ("[x](é)\n", "[x](é)\n", false), ("<b>é</b>\n", "<b>é</b>\n", false), ("a \n", "a\n", true), ("- a\n- b\n", "- a\n\n- b\n", false)] {
            #expect(LintFixSemantics.equal(parser.parse(a), parser.parse(b)) == same, "\(a) / \(b)")
        }
    }
    @Test func atMostTenTransformationsAndOneParsePerCandidate() throws {
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let pairs = [("replacements", LintValue.array((0..<14).map { replacement("word" + String($0), "word" + String($0 + 1)) }))]
        let calls = Mutex(0), parses = Mutex(0)
        let implementation = MarkdownExtension("counting", nodeKinds: [], transforms: [BlockTransform("count") { document in
            parses.withLock { $0 += 1 }; return document
        }])
        let parser = MarkdownParser(profile: Profile(name: "test", extensions: [.init("counting")]), extensions: [implementation])
        let result = try MarkdownLint.fixAll(bytes: Array("word0 word0\n".utf8), parser: parser, contextForSnapshot: { _ in calls.withLock { $0 += 1 }; return LintContext() }, configuration: config(.forbiddenTerms, pairs), policy: policy, maximumRounds: 100)
        #expect(result.rounds == 10 && result.stopReason == .roundLimit && result.source == Array("word10 word10\n".utf8))
        #expect(result.history.allSatisfy { $0.fixesApplied == 2 })
        #expect(calls.withLock { $0 } == 11 && parses.withLock { $0 } == 11)
    }
    @Test func parserDiagnosticsPreventAutomaticChangesAndHaveSnapshotIdentity() throws {
        let parser = MarkdownParser(limits: ParserLimits(maximumContainerDepth: 1))
        let source = Array("> > a\n".utf8), configuration = try config(.finalNewline)
        #expect(throws: MarkdownLintError.self) { try MarkdownLint.lint(bytes: source, parser: parser, configuration: configuration) }
        let initial = try MarkdownLint.fixAll(bytes: source, parser: parser, configuration: configuration)
        #expect(initial.source == source && initial.rounds == 0 && initial.issue?.code == .parseDiagnostics)
        #expect(initial.issue?.snapshot == LintSnapshotIdentity(source))
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let candidate = try MarkdownLint.fixAll(bytes: Array("a\n".utf8), parser: parser, configuration: config(.forbiddenTerms, [("replacements", .array([replacement("a", "> > a")]))]), policy: policy)
        #expect(candidate.source == Array("a\n".utf8) && candidate.rounds == 0 && candidate.issue?.code == .parseDiagnostics)
        #expect(candidate.issue?.snapshot != LintSnapshotIdentity(candidate.source))
    }
    @Test func incompleteCandidateReportNeverReplacesTheCurrentSnapshot() throws {
        let original = Array("---\ntitle: A\n---\n".utf8)
        var policy = LintFixPolicy(); policy.allowReviewRequired = true
        let result = try MarkdownLint.fixAll(bytes: original, parser: lintParser(["frontmatter"]), contextForSnapshot: { bytes in
            var context = LintContext(); context.extensions = ["frontmatter"]
            context.expectedTitle = String(decoding: bytes, as: UTF8.self).contains("title: A") ? "B" : nil
            return context
        }, configuration: config(.frontmatterTitle), policy: policy)
        #expect(result.source == original && result.rounds == 0 && result.issue?.code == .analysisIncomplete)
        let rejected = try #require(result.rejectedReport)
        #expect(rejected.source != original && rejected.completeness == .incompleteContext)
        #expect(result.issue?.snapshot == LintSnapshotIdentity(rejected.source))
        #expect(try result.lastPlan?.applying(to: [nil: original])[nil] == rejected.source)
    }

    @Test func outputGrowthReturnsAnIncompleteResultWithoutAcceptingBytes() throws {
        var control = LintRunControl(); control.maximumWorkspaceBytes = 1
        let result = try MarkdownLint.fixAll(bytes: [97], configuration: config(.finalNewline), control: control)
        #expect(result.source == [97] && result.rounds == 0 && result.stopReason == .incomplete)
        #expect(result.issue?.code == .sourceLimit && result.report?.source == [97])
        #expect(result.lastPlan?.targets.count == 1)
    }
    @Test func safeRoundRejectsAnExtensionSemanticChangeBeforeAcceptingBytes() throws {
        let implementation = MarkdownExtension("changing", nodeKinds: [], transforms: [BlockTransform("rewrite") { document in
            guard document.source.last == 10 else { return document }
            var builder = DocumentBuilder(source: document.source)
            builder.renderingPolicy = document.renderingPolicy
            var pending = document.children(of: 0).reversed().map { ($0, 0) }
            while let (old, parent) = pending.popLast() {
                let node = document.nodes[old]
                let data: NodeData = node.kind == .text ? .text("changed") : node.data
                let new = try builder.append(data, range: node.range, sourceSegments: node.sourceSegments,
                    fallbackLiteral: document.customLeafFallbacks[old], to: parent)
                pending.append(contentsOf: document.children(of: old).reversed().map { ($0, new) })
            }
            return try builder.build()
        }])
        let parser = MarkdownParser(profile: Profile(name: "test", extensions: [.init("changing")]), extensions: [implementation])
        let result = try MarkdownLint.fixAll(bytes: [97], parser: parser, configuration: config(.finalNewline))
        #expect(result.source == [97] && result.rounds == 0 && result.stopReason == .incomplete)
        #expect(result.issue?.code == .semanticChange)
        #expect(result.issue?.snapshot == LintSnapshotIdentity([97, 10]))
        #expect(result.report?.source == [97] && result.lastPlan?.targets.count == 1)
    }

    @Test func invalidParserConfigurationIsRejectedByBothFacades() throws {
        let parser = MarkdownParser(profile: Profile(name: "invalid", extensions: [ExtensionConfiguration("unknown-extension")]))
        let configuration = try config(.finalNewline)
        #expect(throws: ConfigurationError.self) { try MarkdownLint.lint(bytes: [97], parser: parser, configuration: configuration) }
        #expect(throws: ConfigurationError.self) { try MarkdownLint.fixAll(bytes: [97], parser: parser, configuration: configuration) }
    }
}
