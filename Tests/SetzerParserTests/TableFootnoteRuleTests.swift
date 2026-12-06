import GMSetzer
import Testing
@testable import SetzerAnalysis

struct TableFootnoteRuleTests {
    private func render(_ bytes: [UInt8], _ extensions: [String] = []) -> String {
        HTMLRenderer().render(lintParser(extensions).parse(bytes: bytes))
    }

    @Test func paddingCorrectionsAreSafeAndConverge() throws {
        let cases: [(String, String, String)] = [
            ("compact", "| a |b|\n|---|  ---|\n|1 |  2 |\n", "| a | b |\n| --- | --- |\n| 1 | 2 |\n"),
            ("tight", "| a | b |\n| --- | --- |\n|  1|2 |\n", "|a|b|\n|---|---|\n|1|2|\n"),
            ("compact", "> |a||\n> |---|---|\n", "> | a | |\n> | --- | --- |\n"),
            ("tight", "| a\\ | b |\n|---|---|\n", "|a\\ |b|\n|---|---|\n"),
        ]
        for (style, source, expected) in cases {
            let options = LintObject([("style", .string(style))])!
            let report = try lintRecommended(source, rule: .tableColumnStyle, options: options)
            #expect(!report.findings.isEmpty)
            var edits: [SuggestedEdit] = []
            for finding in report.findings {
                for fix in finding.fixes {
                    #expect(fix.safety == .safe)
                    let changed = try fix.fix.applying(to: report.source)
                    #expect(render(changed) == render(report.source), "\(source)")
                    for edit in fix.fix.edits where !edits.contains(where: { $0.range == edit.range }) { edits.append(edit) }
                }
            }
            // Removing the space after a backslash would escape the pipe.
            if source.contains("\\") { #expect(report.findings.contains { $0.fixes.isEmpty }) }
            let combined = try SuggestedFix(message: DiagnosticMessage("fixture", defaultText: "All"), edits: edits)
            let changed = try combined.applying(to: report.source)
            #expect(changed == Array(expected.utf8), "\(String(decoding: changed, as: UTF8.self))")
            #expect(render(changed) == render(report.source))
            let remaining = try lintRecommended(expected, rule: .tableColumnStyle, options: options).findings
            #expect(remaining.allSatisfy { $0.fixes.isEmpty }, "\(expected)")
        }
        let aligned = try lintRecommended("| a  | b |\n|----|---|\n| 1 | 2 |\n", rule: .tableColumnStyle, options: LintObject([("style", .string("aligned"))])!)
        #expect(aligned.findings.count == 2 && aligned.findings.allSatisfy { $0.fixes.isEmpty })
    }

    @Test func boundaryProposalsRepeatQuoteMarkersAndLineEndings() throws {
        for (source, expected) in [("Text\r\n| a |\r\n|---|\r\n", "Text\r\n\r\n| a |\r\n|---|\r\n"),
                                   ("> t\n> | a |\n> |---|\n", "> t\n>\n> | a |\n> |---|\n"),
                                   ("| a |\n|---|\n# H\n", "| a |\n|---|\n\n# H\n")] {
            let report = try lintRecommended(source, rule: .blankLinesAroundTables)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired)
            let changed = try fix.fix.applying(to: report.source)
            #expect(changed == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: .blankLinesAroundTables).findings.isEmpty)
        }
        // A list marker on the table's line cannot be repeated as a blank line.
        let item = try lintRecommended("- x\n- | a |\n  |---|\n", rule: .blankLinesAroundTables)
        #expect(item.findings.count == 1 && item.findings[0].fixes.isEmpty)
    }

    @Test func headerAndIndentationProposalsKeepTheTable() throws {
        let header = try lintRecommended("| **Name** | *b* |\n|---|---|\n", rule: .tableHeaderFormatting)
        var changed = header.source
        for finding in header.findings.reversed() { changed = try #require(finding.fixes.first).fix.applying(to: changed) }
        #expect(changed == Array("| Name | b |\n|---|---|\n".utf8))
        let indented = try lintRecommended("   | a |\n  |---|\n | 1 |\n", rule: .tableIndentation)
        changed = indented.source
        for finding in indented.findings.reversed() { changed = try #require(finding.fixes.first).fix.applying(to: changed) }
        #expect(changed == Array("| a |\n|---|\n| 1 |\n".utf8))
        #expect(render(changed) == render(indented.source))
    }

    @Test func punctuationMovesBeforeTheWholeReferenceRun() throws {
        let footnotes = ["footnotes"]
        for (source, expected) in [("Text[^1].\n\n[^1]: A\n", "Text.[^1]\n\n[^1]: A\n"),
                                   ("Text[^1][^2]?!\n\n[^1]: A\n[^2]: B\n", "Text?![^1][^2]\n\n[^1]: A\n[^2]: B\n")] {
            let report = try lintRecommended(source, rule: .footnoteAfterPunctuation, extensions: footnotes)
            #expect(report.findings.count == 1)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(try fix.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: .footnoteAfterPunctuation, extensions: footnotes).findings.isEmpty)
        }
        let doubled = try lintRecommended("End.[^1].\n\n[^1]: A\n", rule: .footnoteAfterPunctuation, extensions: footnotes)
        #expect(doubled.findings.count == 1 && doubled.findings[0].fixes.isEmpty)
    }

    @Test func extensionRequirementsAndForeignGrammarsAreExplicit() throws {
        for rule in [LintRuleID.footnoteUnused, .emptyFootnoteDefinition, .footnoteDefinitionOrder, .footnoteLabelSequence, .footnoteAfterPunctuation] {
            let skipped = try lintRecommended("Harbor\n", rule: rule)
            #expect(skipped.completeness == .incompleteContext && skipped.skippedRules.first?.reason == .missingExtension)
        }
        for grammar in RecommendedRule.foreignGrammars {
            var context = LintContext(); context.extensions = [grammar]
            let config = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
                .init(selector: LintRuleID.tablePipeStyle.rawValue, setting: .init(enabled: true))])]).configuration
            let report = try LintAnalyzer.analyze(lintParser().parse("| a |\n|---|\n"), context: context, configuration: config)
            #expect(report.completeness == .incompleteContext && report.findings.isEmpty)
            #expect(report.skippedRules.first?.reason == .unsupportedSyntax)
        }
    }

    @Test func displayWidthCountsWideAndInvisibleScalars() {
        #expect(RecommendedRule.displayWidth("a") == 1)
        #expect(RecommendedRule.displayWidth("\t") == 0)
        #expect(RecommendedRule.displayWidth("\u{0301}") == 0)
        #expect(RecommendedRule.displayWidth("日") == 2)
        #expect(RecommendedRule.displayWidth("✅") == 2)
        #expect(RecommendedRule.displayWidth("😀") == 2)
        #expect(RecommendedRule.displayWidth("é") == 1)
    }

    @Test func nonspacingMarksOutsideTheOriginalIntervalsDoNotShiftPipes() throws {
        let options = LintObject([("style", .string("aligned"))])!
        for mark in ["\u{05C7}", "\u{0670}"] {
            let source = "| a" + mark + " | b |\n| - | - |\n"
            #expect(try lintRecommended(source, rule: .tableColumnStyle, options: options).findings.isEmpty)
            #expect(RecommendedRule.displayWidth(mark.unicodeScalars.first!) == 0)
        }
        // Spacing vowel signs keep a display column in this native profile.
        #expect(RecommendedRule.displayWidth("\u{093E}") == 1)
    }

    @Test func sourceFreeFootnoteReferenceReportsIncompleteContext() throws {
        var builder = DocumentBuilder(source: [46])
        let paragraph = try builder.append(.paragraph, range: SourceRange(0, 1))
        try builder.append(.custom(kind: NodeKind("footnotes.reference"), role: .inline,
            attributes: ["label": .string("1"), "number": .integer(1), "occurrence": .integer(1)]),
            range: SourceRange(0, 0), to: paragraph)
        let configuration = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: LintRuleID.footnoteAfterPunctuation.rawValue, setting: .init(enabled: true))])]).configuration
        var context = LintContext(); context.extensions = ["footnotes"]
        let report = try LintAnalyzer.analyze(builder.build(), context: context, configuration: configuration)
        #expect(report.completeness == .incompleteContext && report.findings.isEmpty)
        #expect(report.skippedRules.first?.reason == .unsupportedSyntax)
    }

    @Test func emojiSequencesOccupyOneDisplayCellPair() throws {
        let options = LintObject([("style", .string("aligned"))])!
        for emoji in ["👩‍💻", "1️⃣", "1⃣", "#️⃣", "*️⃣", "❤️", "👩🏽", "🇩🇪"] {
            let source = "| " + emoji + " | b |\n| -- | - |\n"
            #expect(try lintRecommended(source, rule: .tableColumnStyle, options: options).findings.isEmpty)
        }
        #expect(try lintRecommended("| a\u{20E3} | b |\n| - | - |\n", rule: .tableColumnStyle, options: options).findings.isEmpty)
    }

    @Test func arbitraryRowBytesKeepFindingsAndSafeEditsValid() throws {
        let rules = RecommendedRule.tablesFootnotes + RecommendedRule.footnoteRules
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: rules.map {
            .init(selector: $0.descriptor.id.rawValue, setting: .init(enabled: true))
        })]).configuration
        let parser = lintParser(["footnotes"])
        var context = LintContext(); context.extensions = ["footnotes"]; context.dialect = .gfm
        let alphabet = Array("|`*~[]^:!\\ \t\r\n012Ä😀".utf8) + [0, 255]
        var state: UInt64 = 4718
        for _ in 0..<32 {
            var bytes = Array("| a | b |\n|---|---|\n| ".utf8)
            for _ in 0..<128 {
                state = state &* 6_364_136_223_846_793_005 &+ 1
                bytes.append(alphabet[Int((state >> 32) % UInt64(alphabet.count))])
            }
            bytes.append(contentsOf: Array(" | x |\n\nText[^n].\n\n[^n]: Body\n".utf8))
            let report = try LintAnalyzer.analyze(parser.parse(bytes: bytes), context: context, configuration: configuration)
            #expect(report.completeness == .complete)
            for finding in report.findings {
                try finding.diagnostic.validate(in: bytes)
                for fix in finding.fixes {
                    let changed = try fix.fix.applying(to: bytes)
                    if fix.safety == .safe { #expect(HTMLRenderer().render(parser.parse(bytes: changed)) == HTMLRenderer().render(parser.parse(bytes: bytes))) }
                }
            }
        }
    }

    @Test func sortComparesNumbersNumericallyAndTextWithoutCase() {
        #expect(RecommendedRule.compareCells("9", "10") < 0)
        #expect(RecommendedRule.compareCells("-2.5", "1") < 0)
        #expect(RecommendedRule.compareCells("apple", "Banana") < 0)
        #expect(RecommendedRule.compareCells("Zebra", "apple") > 0)
        #expect(RecommendedRule.compareCells("1.2.3", "1.10") > 0)
        #expect(RecommendedRule.compareCells("same", "SAME") == 0)
    }
}
