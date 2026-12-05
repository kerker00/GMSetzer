import GMSetzer
import Testing
@testable import SetzerAnalysis

struct HeadingStyleRuleTests {
    @Test func punctuationRemovalNeedsReviewAndClearsTheRule() throws {
        for (source, expected) in [("# Harbor.\n", "# Harbor\n"), ("> ## Sound .. ##\r\n", "> ## Sound ##\r\n"),
                                   ("Bay\nCove。\n===\n", "Bay\nCove\n===\n"), ("# Café 😀!\n", "# Café 😀\n")] {
            let report = try lintRecommended(source, rule: .headingTrailingPunctuation)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(report.findings.count == 1 && fix.safety == .reviewRequired && fix.reason != nil)
            #expect(try fix.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: .headingTrailingPunctuation).findings.isEmpty)
        }
    }

    @Test func punctuationRangesUseCompleteScalars() throws {
        let options = LintObject([("punctuation", .string("😀"))])!
        let report = try lintRecommended("\u{FEFF}# Harbor 😀😀\n", rule: .headingTrailingPunctuation, options: options)
        let finding = try #require(report.findings.first)
        #expect(finding.diagnostic.location == .source(SourceRange(11, 20)))
        #expect(finding.diagnostic.message.arguments["punctuation"] == .string("😀😀"))
    }

    @Test func styleFindingsNameBothStylesInGerman() throws {
        let report = try lintRecommended("Harbor\n===\n\n## Sound ##\n\n### Bay\n", rule: .headingStyle)
        #expect(report.findings.map { LintMessages.text(for: $0.diagnostic.message, languageTag: "de") } == [
            "Überschriftenstil setext erwartet; atx_closed gefunden.",
            "Überschriftenstil setext erwartet; atx gefunden.",
        ])
        #expect(report.findings.allSatisfy { $0.fixes.isEmpty })
        let descriptor = try #require(LintRuleCatalog.builtIn.descriptor(for: .headingStyle))
        let kind = try #require(descriptor.options.first?.kind)
        #expect(kind.control == .choice && kind.choices == RecommendedRule.headingStyleChoices)
        #expect(!kind.accepts(.string("setext_closed")))
    }

    @Test func structureRulesReportTheirSubjects() throws {
        let title = try lintRecommended("# Harbor\n\n# Sound 😀\n", rule: .singleTopLevelHeading)
        #expect(title.findings.map(\.diagnostic.location) == [.source(SourceRange(10, 22))])
        #expect(LintMessages.text(for: try #require(title.findings.first).diagnostic.message, languageTag: "de")
                == "Überschrift „Sound 😀“ wiederholt die Titelebene 1 des Dokuments.")
        let emphasis = try lintRecommended("**Harbor**\n", rule: .emphasisAsHeading)
        #expect(emphasis.findings.map(\.diagnostic.location) == [.source(SourceRange(0, 10))])
        let first = try lintRecommended("\u{FEFF}  Text  \n", rule: .firstLineHeading)
        #expect(first.findings.map(\.diagnostic.location) == [.source(SourceRange(3, 9))])
    }

    @Test func titleInferenceSharesTheHeadingIncrementPattern() throws {
        let source = "---\nTitle: Harbor\n---\n# Sound\n"
        for rule in [LintRuleID.singleTopLevelHeading, .headingIncrement] {
            let disabled = LintObject([("front_matter_title", .string(""))])!
            let titled = try lintRecommended(source, rule: rule, extensions: ["frontmatter"])
            let plain = try lintRecommended(source, rule: rule, options: disabled, extensions: ["frontmatter"])
            #expect(titled.findings.count == (rule == .singleTopLevelHeading ? 1 : 0) && plain.findings.isEmpty)
        }
        #expect(try lintRecommended(source, rule: .firstLineHeading, extensions: ["frontmatter"]).findings.isEmpty)
    }

    @Test func headingStyleJoinsConsistentAndAllFiveAliasesResolve() throws {
        let consistent = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", preset: .consistent)]).configuration
        let ids = consistent.effectiveRules(for: nil).map(\.id)
        #expect(ids.contains(.headingStyle))
        #expect(!ids.contains { [.singleTopLevelHeading, .headingTrailingPunctuation, .emphasisAsHeading, .firstLineHeading].contains($0) })
        let recommended = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", preset: .recommended)]).configuration
        #expect(!recommended.effectiveRules(for: nil).contains { RecommendedRule.headingStructure.map(\.descriptor.id).contains($0.id) })
        let catalog = LintRuleCatalog.builtIn
        for (name, id) in [("single-h1", LintRuleID.singleTopLevelHeading), ("single-title", .singleTopLevelHeading),
                           ("first-line-h1", .firstLineHeading), ("no-emphasis-as-heading", .emphasisAsHeading),
                           ("MD026", .headingTrailingPunctuation), ("heading-style", .headingStyle)] {
            #expect(catalog.resolve(name, profile: .markdownlint).rules == [id], "\(name)")
        }
        let document = lintParser().parse("### First\n\n##### Second\n\n### First\n")
        let legacy = try NativeAnalyzer.analyze(document, configuration: .init(rules: [.headingLevel, .duplicateHeading]))
        #expect(legacy.findings.count == 3 && NativeRule.allCases.count == 3)
    }

    @Test func cancellationAndSuppressionApply() throws {
        let configuration = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", assignments: [
            LintRuleAssignment(selector: LintRuleID.emphasisAsHeading.rawValue, setting: LintRuleSetting(enabled: true))])]).configuration
        var control = LintRunControl(); control.isCancelled = { true }
        let report = try LintAnalyzer.analyze(lintParser().parse("**Harbor**\n"), configuration: configuration, control: control)
        #expect(report.completeness == .cancelled)
        let suppressed = try lintRecommended("<!-- gmsetzer-disable-next-line gmsetzer.lint.emphasis-as-heading -->\n**Harbor**\n",
                                             rule: .emphasisAsHeading)
        #expect(suppressed.findings.isEmpty && suppressed.completeness == .complete)
    }
}
