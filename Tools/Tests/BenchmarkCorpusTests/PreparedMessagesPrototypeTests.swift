#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Testing
@testable import SetzerAnalysis

@Suite(.serialized)
struct PreparedMessagesPrototypeTests {
    private let source = Array("abcdef\n".utf8)
    private func rule(_ id: LintRuleID) -> RecommendedRule {
        LintRuleCatalog.builtIn.rule(for: id)! as! RecommendedRule
    }
    private func setting(_ id: LintRuleID) -> LintEffectiveRule {
        NativeLintWorkload.configuration(rules: [id]).configuration.effectiveRules(for: nil)[0]
    }
    private func snapshot(_ sink: LintSink) throws -> LintReportSnapshot {
        let report = try DiagnosticReport(source: source, provider: LintAnalyzer.provider,
            providerVersion: LintAnalyzer.version, dialect: "gfm", configurationID: "test",
            findings: sink.findings.map(\.diagnostic))
        return .init(LintReport(source: source, configurationIdentity: "test", findings: sink.findings,
            completeness: .complete, skippedRules: [], directiveIssues: [], diagnosticReport: report))
    }
    private func emitted(_ rule: RecommendedRule, bundle: LintPreparedRuleMessages?, arguments: [String: SyntaxValue],
                         override: DiagnosticMessage?, safety: LintFixSafety?, effective: LintEffectiveRule? = nil) throws -> LintSink {
        var sink = LintSink(source: source, limit: 10, isCancelled: { false })
        sink.preparedRuleMessages = bundle
        try rule.emit(.init(0, 2), setting: effective ?? setting(rule.id), sink: &sink, arguments: arguments,
            related: [.init(.source(.init(2, 3)))],
            fix: safety.map { (.init(0, 1), [UInt8(120)], $0) }, consent: [.reflow],
            findingMessage: override,
            additionalEdits: [SuggestedEdit(range: .init(4, 5), expected: [101], replacement: [121])])
        return sink
    }

    @Test func preparedFlavorVariantsKeepArgumentsOverridesLocalizationAndLogicalCharges() throws {
        let r = rule(.flavorCompatibility)
        for target in ["commonmark", "gfm"] {
            let config = LintConfigurationCompiler.compile([.init(origin: "flavor-messages", assignments: [
                .init(selector: r.id.rawValue, setting: .init(enabled: true, options: LintObject([("target", .string(target))])!))
            ])]).configuration
            let effective = config.effectiveRules(for: nil).first { $0.id == r.id }!
            let prepared = LintPreparedRuleMessages(r, setting: effective)
            #expect(prepared.flavorFinding(arguments: ["feature": .string("math"), "target": .string(target)]) != nil)
            let features = ["table", "tasklist", "strikethrough", "autolink", "frontmatter", "footnotes", "math", "alerts", "callouts", "unknown-é e\u{301}"]
            var cases = features.map { ["feature": SyntaxValue.string($0), "target": .string(target)] }
            cases += [["feature": .string("math"), "target": .string(target), "extra": .string("é e\u{301}")],
                      ["feature": .integer(7), "target": .string(target)],
                      ["feature": .string("math"), "target": .integer(7)],
                      ["feature": .string("math"), "target": .string(target == "gfm" ? "commonmark" : "gfm")]]
            for arguments in cases {
                for override in [nil, DiagnosticMessage("test.override", arguments: ["word": .string("é e\u{301}")], defaultText: "é e\u{301}")] {
                    let old = try emitted(r, bundle: nil, arguments: arguments, override: override, safety: nil, effective: effective)
                    let new = try emitted(r, bundle: prepared, arguments: arguments, override: override, safety: nil, effective: effective)
                    #expect(try snapshot(old).firstDifference(from: snapshot(new)) == nil)
                    for language in ["en", "de"] {
                        #expect(LintMessages.text(for: old.findings[0].diagnostic.message, languageTag: language)
                            == LintMessages.text(for: new.findings[0].diagnostic.message, languageTag: language))
                    }
                    for bytes in [0, 1, 128, 1024] {
                        var a = LintCandidateBudget(remainingCount: 1, remainingBytes: bytes), b = a
                        let acceptedA = (try? a.accept(old.findings[0])) != nil
                        let acceptedB = (try? b.accept(new.findings[0])) != nil
                        #expect(acceptedA == acceptedB)
                        #expect(a.remainingCount == b.remainingCount && a.remainingBytes == b.remainingBytes)
                    }
                }
            }
            for arguments in [["feature": SyntaxValue.boolean(true), "target": .string(target)], ["target": .string(target)]] {
                #expect(prepared.flavorFinding(arguments: arguments) == nil)
            }
        }
    }

    @Test func invariantParameterizedOverriddenAndMismatchedMessagesStayByteExact() throws {
        let cases: [(LintRuleID, [String: SyntaxValue])] = [
            (.lineContinuationBreak, [:]), (.lineContinuationBreak, ["extra": .string("é e\u{301}")]),
            (.headingIncrement, ["level": .integer(3), "maximum": .integer(1)]),
            (.hardBreakSpaces, ["expected": .integer(2), "actual": .integer(4)])]
        for (id, arguments) in cases {
            let r = rule(id)
            for override in [nil, DiagnosticMessage("test.override", arguments: ["word": .string("é e\u{301}")], defaultText: "é e\u{301}")] {
                for safety: LintFixSafety? in [nil, .safe, .reviewRequired] {
                    let old = try emitted(r, bundle: nil, arguments: arguments, override: override, safety: safety)
                    for bundle in [LintPreparedRuleMessages(r), LintPreparedRuleMessages(rule(.trailingSpaces))] {
                        let new = try emitted(r, bundle: bundle, arguments: arguments, override: override, safety: safety)
                        #expect(try snapshot(old).firstDifference(from: snapshot(new)) == nil)
                    }
                }
            }
        }
    }

    @Test func sharingDoesNotDiscountLogicalPagePayloadOrBypassValidation() throws {
        let r = rule(.lineContinuationBreak)
        let old = try emitted(r, bundle: nil, arguments: [:], override: nil, safety: .reviewRequired)
        let new = try emitted(r, bundle: .init(r), arguments: [:], override: nil, safety: .reviewRequired)
        for bytes in [0, 1, 128, 1024, 64 << 10] {
            for cap in [0, 1, 2] {
                var a = LintCandidateBudget(remainingCount: cap, remainingBytes: bytes), b = a
                let acceptedA = (try? a.accept(old.findings[0])) != nil
                let acceptedB = (try? b.accept(new.findings[0])) != nil
                #expect(acceptedA == acceptedB)
                #expect(a.remainingCount == b.remainingCount && a.remainingBytes == b.remainingBytes)
            }
        }
        for prepared in [false, true] {
            var sink = LintSink(source: source, limit: 10, isCancelled: { false })
            if prepared { sink.preparedRuleMessages = .init(r) }
            #expect(throws: DiagnosticError.invalidLocation) {
                try r.emit(.init(0, 100), setting: setting(r.id), sink: &sink)
            }
            #expect(sink.findings.isEmpty)
        }
    }

    @Test func streamedPagesSuppressionFindingLimitsAndFixOffersMatch() async throws {
        let document = MarkdownParser(profile: .gfm).parse(
            "<!-- gmsetzer-disable gmsetzer.lint.line-continuation-break -->\n\n" +
            String(repeating: "é e\u{301} line\nnext  \nthird\\\nfourth\n\n~~strike~~\n\n", count: 15) +
            "<!-- gmsetzer-enable gmsetzer.lint.line-continuation-break -->\n\nlast\nline\n")
        for fixes: LintFixOffer in [.none, .safe, .all] {
            let config = LintConfigurationCompiler.compile([.init(origin: "prepared-tests", assignments:
                [LintRuleID.lineContinuationBreak, .hardBreakSpaces, .flavorCompatibility, .unusedSuppression].map {
                    .init(selector: $0.rawValue, setting: .init(enabled: true))
                }, fixes: fixes)]).configuration
            for limit in [0, 7, 10_000] {
                var control = LintRunControl(); control.maximumFindings = limit
                let expected = LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: config, control: control))
                for workers in [1, 2, 4] {
                    for (cap, bytes) in [(0, 0), (1, 64 << 10), (256, 1), (256, 64 << 10)] {
                        for enabled in [false, true] {
                            var options = LintPrototypeOptions(workers: workers)
                            options.minimumParallelBytes = 0; options.maximumFindings = limit
                            options.candidateLimit = cap; options.candidateBytes = bytes
                            options.preparedMessages = enabled
                            let actual = try await LintAnalyzer.prototype(document, configuration: config, options: options)
                            #expect(expected.firstDifference(from: .init(actual)) == nil)
                        }
                    }
                }
            }
        }
        #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
    }

    @Test func fullNativeReportsMatchWithPreparationEnabledAndDisabled() async throws {
        let document = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 1_000_000))
        let input = NativeLintWorkload.snapshot(document), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for workers in [1, 2, 4] {
            for enabled in [false, true] {
                var options = LintPrototypeOptions(workers: workers); options.preparedMessages = enabled
                let actual = try await LintWorkspaceAnalyzer.prototype(input, configuration: config, options: options)
                #expect(expected.firstDifference(from: .init(actual)) == nil)
            }
        }
    }
}
#endif
