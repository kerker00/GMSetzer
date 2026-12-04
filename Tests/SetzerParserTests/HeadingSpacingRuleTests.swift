import GMSetzer
import Testing
@testable import SetzerAnalysis

struct HeadingSpacingRuleTests {
    @Test func safeFixesPreserveHTMLAndClearTheRule() throws {
        for (rule, source) in [
            (LintRuleID.atxHeadingMultipleSpaces, "  #  Harbor\n\n> ## \tSound\n\n- #  Boat\n\n##  \n"),
            (.closedATXHeadingMultipleSpaces, "> #  Harbor  #\n\n- ##  Sound  ##\n\n#  #\n"),
            (.headingIndentation, ">   # Harbor\n\n- text\n\n    ## Sound\n\n  Harbor\n===\n"),
        ] {
            let report = try lintRecommended(source, rule: rule)
            #expect(!report.findings.isEmpty)
            var bytes = report.source
            // Empty closed headings can report the same whitespace from both sides.
            var used = Set<SourceRange>()
            let fixes = report.findings.flatMap(\.fixes)
            #expect(fixes.allSatisfy { $0.safety == .safe })
            for edit in fixes.flatMap(\.fix.edits).sorted(by: { $0.range.lowerBound > $1.range.lowerBound }) {
                guard used.insert(edit.range).inserted else { continue }
                #expect(Array(bytes[edit.range.lowerBound..<edit.range.upperBound]) == edit.expected)
                bytes.replaceSubrange(edit.range.lowerBound..<edit.range.upperBound, with: edit.replacement)
            }
            #expect(HTMLRenderer().render(lintParser().parse(bytes: bytes)) == HTMLRenderer().render(lintParser().parse(source)))
            #expect(try lintRecommended(String(decoding: bytes, as: UTF8.self), rule: rule).findings.isEmpty)
        }
    }

    @Test func spellingFixesNeedReviewAndRepairBothSeparators() throws {
        for (source, rule, expected) in [("#Harbor\n", LintRuleID.atxHeadingMissingSpace, "# Harbor\n"),
                                         ("##Café😀##\r\n", .closedATXHeadingMissingSpace, "## Café😀 ##\r\n")] {
            let report = try lintRecommended(source, rule: rule)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(report.findings.count == 1 && fix.safety == .reviewRequired && fix.reason != nil)
            #expect(try fix.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: rule).findings.isEmpty)
        }
    }

    @Test func rangesKeepBOMUnicodeAndContainerPrefixes() throws {
        for ending in ["\n", "\r\n", "\r"] {
            let source = "\u{FEFF}> >   #  Café😀  #" + ending
            for (rule, range) in [(LintRuleID.headingIndentation, SourceRange(7, 9)),
                                  (.closedATXHeadingMultipleSpaces, SourceRange(11, 12))] {
                let report = try lintRecommended(source, rule: rule)
                #expect(report.findings.first?.diagnostic.location == .source(range))
                #expect(report.findings.first?.fixes.first?.fix.edits.first?.expected.allSatisfy { $0 == 32 } == true)
            }
        }
        let report = try lintRecommended("# Café😀#\n", rule: .closedATXHeadingMissingSpace)
        let finding = try #require(report.findings.first)
        #expect(finding.diagnostic.location == .source(SourceRange(7, 12)))
    }

    @Test func levelSpecificOptionsValidateAndRoundTrip() throws {
        let descriptor = try #require(LintRuleCatalog.builtIn.descriptor(for: .blankLinesAroundHeadings))
        let kind = try #require(descriptor.options.first { $0.name == "lines_above" }?.kind)
        #expect(kind.control == .oneOf && kind.alternatives?.map(\.control) == [.integer, .list])
        #expect(kind.accepts(.integer(-1)) && kind.accepts(.array([])))
        #expect(kind.accepts(.array([.integer(0), .integer(2), .integer(-1)])))
        for invalid in [LintValue.integer(-2), .array([.integer(-2)]), .array([.boolean(true)]), .string("1"), .number(1.5)] {
            #expect(!kind.accepts(invalid))
            let result = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", assignments: [
                LintRuleAssignment(selector: descriptor.id.rawValue,
                    setting: LintRuleSetting(enabled: true, options: LintObject([("lines_above", invalid)])!))])])
            #expect(result.issues.map(\.code) == [.invalidValue])
        }
        let source = "{\"rules\":{\"gmsetzer.lint.blank-lines-around-headings\":{\"enabled\":true,\"options\":{\"lines_above\":[0,2,-1],\"lines_below\":0}}}}"
        let read = LintConfigurationReader.read(LintConfigurationSource(origin: "host", bytes: Array(source.utf8)))
        let layer = try #require(read.layer)
        let compiled = LintConfigurationCompiler.compile([layer])
        #expect(read.issues.isEmpty && compiled.issues.isEmpty)
        let written = LintConfigurationWriter.write(layer)
        let roundTrip = LintConfigurationReader.read(LintConfigurationSource(origin: "host", bytes: try #require(written.bytes)))
        #expect(LintConfigurationCompiler.compile([try #require(roundTrip.layer)]).configuration.identity == compiled.configuration.identity)
    }

    @Test func blankLineFindingsExplainBothSidesInGerman() throws {
        let report = try lintRecommended("text\n## Harbor\nnext\n", rule: .blankLinesAroundHeadings)
        #expect(report.findings.map { LintMessages.text(for: $0.diagnostic.message, languageTag: "de") } == [
            "Mindestens 1 Leerzeilen vor der Überschrift erwartet; 0 gefunden.",
            "Mindestens 1 Leerzeilen nach der Überschrift erwartet; 0 gefunden.",
        ])
        #expect(report.findings.allSatisfy { $0.fixes.isEmpty })
        let maxOptions = LintObject([("lines_above", .integer(Int.max)), ("lines_below", .integer(Int.max))])!
        #expect(try lintRecommended("text\n# Harbor\nnext\n", rule: .blankLinesAroundHeadings, options: maxOptions).findings.count == 2)
    }

    @Test func findingLimitsAndSuppressionApplyToBothSides() throws {
        let configuration = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", assignments: [
            LintRuleAssignment(selector: LintRuleID.blankLinesAroundHeadings.rawValue, setting: LintRuleSetting(enabled: true))])]).configuration
        let document = lintParser().parse("text\n# Harbor\nnext\n")
        var control = LintRunControl(); control.maximumFindings = 1
        let limited = try LintAnalyzer.analyze(document, configuration: configuration, control: control)
        #expect(limited.findings.count == 1 && limited.completeness == .findingLimitReached)
        control.isCancelled = { true }
        #expect(try LintAnalyzer.analyze(document, configuration: configuration, control: control).completeness == .cancelled)
        let suppressed = try lintRecommended("text\n<!-- gmsetzer-disable-next-line gmsetzer.lint.blank-lines-around-headings -->\n# Harbor\nnext\n", rule: .blankLinesAroundHeadings)
        #expect(suppressed.findings.isEmpty && suppressed.completeness == .complete)
    }

    @Test func newRulesLeaveNativePresetsAndLegacyConfigurationAlone() throws {
        for preset in [LintPreset.recommended, .consistent] {
            let configuration = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", preset: preset)]).configuration
            #expect(!configuration.effectiveRules(for: nil).contains { RecommendedRule.headingSpacing.map(\.descriptor.id).contains($0.id) })
        }
        let document = lintParser().parse("### First\n\n##### Second\n\n### First\n")
        let legacy = try NativeAnalyzer.analyze(document, configuration: .init(rules: [.headingLevel, .duplicateHeading]))
        #expect(legacy.findings.count == 3 && NativeRule.allCases.count == 3)
        for reference in ["MD018", "MD020"] {
            #expect(LintRuleCatalog.builtIn.resolve("markdownlint/" + reference).status == .unvalidatedAlias)
        }
    }
}
