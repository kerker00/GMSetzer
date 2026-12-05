import GMSetzer
import Testing
@testable import SetzerAnalysis

struct ListRuleTests {
    @Test func presetsKeepListsOptInAndExposeTypedSettings() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(RecommendedRule.lists.count == 15)
        for rule in RecommendedRule.lists {
            let descriptor = try #require(catalog.descriptor(for: rule.descriptor.id))
            #expect(descriptor.defaultSeverity == .warning)
            #expect(!LintMessages.text(for: descriptor.explanation, languageTag: "de").isEmpty)
            for option in descriptor.options { #expect(option.kind.accepts(option.defaultValue)) }
        }
        let consistent = LintConfigurationCompiler.compile([.init(origin: "host", preset: .consistent)]).configuration
        #expect(consistent.effectiveRules(for: nil).contains { $0.id == .unorderedListMarker })
        #expect(consistent.effectiveRules(for: nil).contains { $0.id == .orderedListPrefix })
        let recommended = LintConfigurationCompiler.compile([.init(origin: "host", preset: .recommended)]).configuration
        #expect(!recommended.effectiveRules(for: nil).contains { setting in RecommendedRule.lists.contains { $0.descriptor.id == setting.id } })
    }

    @Test func structuralCorrectionsRequireReviewAndClearTheTrigger() throws {
        let samples: [(LintRuleID, String, LintObject, String)] = [
            (.unorderedListMarker, "- Harbor\n+ Sound\n", .empty, "- Harbor\n- Sound\n"),
            (.orderedListPrefix, "01. Harbor\n03. Sound\n", .empty, "01. Harbor\n02. Sound\n"),
            (.orderedListDelimiter, "1) Harbor\n", LintObject([("style", .string("dot"))])!, "1. Harbor\n"),
            (.checkboxCharacter, "- [X] Harbor\n", LintObject([("style", .string("lowercase"))])!, "- [x] Harbor\n"),
            (.checkboxContentIndent, "- [ ]   Harbor\n", .empty, "- [ ] Harbor\n"),
            (.duplicateListMarkers, "- - Harbor\n", .empty, "- Harbor\n"),
            (.duplicateListMarkers, "- [ ] [x] Harbor\n", .empty, "- [ ] Harbor\n"),
            (.listMarkerSpace, "-  Harbor\n", .empty, "- Harbor\n"),
            (.nonMarkdownBullet, "• Harbor\n", .empty, "- Harbor\n"),
        ]
        for (rule, source, options, expected) in samples {
            let report = try lintRecommended(source, rule: rule, options: options)
            let fix = try #require(report.findings.first?.fixes.first, "\(rule)")
            #expect(fix.safety == .reviewRequired && fix.reason != nil)
            #expect(try fix.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: rule, options: options).findings.isEmpty)
            var stale = report.source
            stale[try #require(fix.fix.edits.first).range.lowerBound] = 63
            #expect(throws: DiagnosticError.self) { try fix.fix.applying(to: stale) }
        }
    }

    @Test func sourceCoordinatesRetainBOMUnicodeQuotesAndLineEndings() throws {
        for ending in ["\n", "\r\n", "\r"] {
            let source = "\u{FEFF}> - Ä😀\n> + 中文\n".replacingOccurrences(of: "\n", with: ending)
            let report = try lintRecommended(source, rule: .unorderedListMarker)
            let finding = try #require(report.findings.first)
            let offset = Array(("\u{FEFF}> - Ä😀" + ending + "> ").utf8).count
            #expect(finding.diagnostic.location == .source(SourceRange(offset, offset + 1)))
            let fix = try #require(finding.fixes.first)
            #expect(try fix.fix.applying(to: report.source) == Array(source.replacingOccurrences(of: "+", with: "-").utf8))
        }
    }

    @Test func nativeTabMeasurementsKeepAliasesBlocked() throws {
        let report = try lintRecommended("- Harbor\n\t- Sound\n", rule: .unorderedListIndent)
        let finding = try #require(report.findings.first)
        #expect(finding.diagnostic.message.arguments["actual"] == .integer(4))
        #expect(finding.diagnostic.message.arguments["expected"] == .integer(2))
        let gap = try lintRecommended("-\tHarbor\n", rule: .listMarkerSpace)
        #expect(gap.findings.first?.diagnostic.message.arguments["actual"] == .integer(3))
        for rule in ["MD005", "MD007", "MD030"] {
            #expect(LintRuleCatalog.builtIn.resolve("markdownlint/" + rule).status == .unvalidatedAlias)
        }
    }

    @Test func largeOptionsDoNotOverflowOrAllocateUnboundedFixes() throws {
        let indent = LintObject([("indent", .integer(Int.max)), ("start_indented", .boolean(true)), ("start_indent", .integer(Int.max))])!
        let report = try lintRecommended("- Harbor\n  - Sound\n    - Bay\n", rule: .unorderedListIndent, options: indent)
        #expect(report.findings.count == 3 && report.completeness == .complete)
        #expect(report.findings.allSatisfy { $0.diagnostic.message.arguments["expected"] == .integer(Int.max) && $0.fixes.isEmpty })
        for (rule, option, source) in [(LintRuleID.listMarkerSpace, "ul_single", "- Harbor\n"),
                                       (.checkboxContentIndent, "spaces", "- [ ] Harbor\n")] {
            let result = try lintRecommended(source, rule: rule, options: LintObject([(option, .integer(Int.max))])!)
            #expect(result.findings.count == 1 && result.findings.first?.fixes.isEmpty == true)
        }
    }

    @Test func suppressedListFindingsDoNotConsumeTheBudget() throws {
        let config = LintConfigurationCompiler.compile([.init(origin: "test", assignments: [
            .init(selector: LintRuleID.orderedListPrefix.rawValue, setting: .init(enabled: true))])]).configuration
        let source = "<!-- gmsetzer-disable-next-line gmsetzer.lint.ordered-list-prefix -->\n2. Harbor\n3. Sound\n4. Bay\n"
        var control = LintRunControl(); control.maximumFindings = 1
        let report = try LintAnalyzer.analyze(lintParser().parse(source), configuration: config, control: control)
        #expect(report.findings.count == 1 && report.completeness == .findingLimitReached)
        #expect(report.findings.first?.diagnostic.message.arguments["actual"] == .integer(3))
        control.isCancelled = { true }
        #expect(try LintAnalyzer.analyze(lintParser().parse(source), configuration: config, control: control).completeness == .cancelled)
        #expect(try LintAnalyzer.analyze(lintParser().parse(source), configuration: .off).findings.isEmpty)
    }

    @Test func listsInsideUnknownExtensionsStayOpaque() throws {
        let kind = NodeKind("opaque.container")
        let implementation = MarkdownExtension("opaque", nodeKinds: [kind], blockRules: [
            BlockRule("opaque.block", trigger: 64) { context in
                guard context.isDocumentStart else { return nil }
                return BlockMatch(consumedLines: 1, data: .custom(kind: kind, role: .block, attributes: [:]),
                                  children: [context.droppingASCII(1, from: context.line)!])
            }])
        let parser = try MarkdownParser(profile: Profile(name: "opaque", extensions: [.init("opaque")]), extensions: [implementation]).validated()
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: RecommendedRule.lists.map {
            .init(selector: $0.descriptor.id.rawValue, setting: .init(enabled: true))
        })]).configuration
        #expect(try LintAnalyzer.analyze(parser.parse("@-  [X] - Harbor\n"), configuration: configuration).findings.isEmpty)
    }

    @Test func footnoteColumnChecksAreExplicitlyIncomplete() throws {
        for rule in [LintRuleID.listIndentConsistency, .unorderedListIndent, .listContentIndent, .topLevelListIndent, .blankLinesAroundLists] {
            let report = try lintRecommended("[^a]: - Harbor\n    - Sound\n", rule: rule, extensions: ["footnotes"])
            #expect(report.findings.isEmpty && report.completeness == .incompleteContext)
            #expect(report.skippedRules.count == 1 && report.skippedRules.first?.reason == .unsupportedSyntax)
        }
        // Source-only marker style remains usable inside the same projection.
        let report = try lintRecommended("[^a]: - Harbor\n    + Sound\n", rule: .unorderedListMarker, extensions: ["footnotes"])
        #expect(report.completeness == .complete && report.findings.count == 1)
    }

    @Test func arbitraryBytesKeepFindingsAndEditsWithinTheirSource() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: RecommendedRule.lists.map {
            .init(selector: $0.descriptor.id.rawValue, setting: .init(enabled: true))
        })]).configuration
        var state: UInt64 = 4711
        let alphabet = Array("-+*0123456789.) []xX>\t\r\nHarbor •😀".utf8) + [0, 255]
        for _ in 0..<64 {
            var bytes: [UInt8] = []
            for _ in 0..<256 {
                state = state &* 6_364_136_223_846_793_005 &+ 1
                bytes.append(alphabet[Int((state >> 32) % UInt64(alphabet.count))])
            }
            let report = try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: configuration)
            #expect(report.completeness == .complete)
            for finding in report.findings {
                try finding.diagnostic.validate(in: bytes)
                for fix in finding.fixes {
                    #expect(fix.safety == .reviewRequired)
                    _ = try fix.fix.applying(to: bytes)
                }
            }
        }
    }
}
