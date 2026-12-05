import GMSetzer
import Testing
@testable import SetzerAnalysis

struct InlineStyleRuleTests {
    @Test func emptyProgrammaticLinkTextDoesNotIndexBeyondTheSnapshot() throws {
        var builder = DocumentBuilder(source: [])
        let paragraph = try builder.append(.paragraph, range: SourceRange(0, 0))
        let link = try builder.append(.link(destination: "", title: nil), range: SourceRange(0, 0), to: paragraph)
        try builder.append(.text(""), range: SourceRange(0, 0), to: link)
        let document = try builder.build()
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: [
            .init(selector: LintRuleID.quoteAndDashStyle.rawValue, setting: .init(enabled: true))])]).configuration
        #expect(try LintAnalyzer.analyze(document, configuration: configuration).findings.isEmpty)
    }
    @Test func pairedMarkerFixesKeepTheWholeCorrectionTogether() throws {
        let samples: [(LintRuleID, String, String, String)] = [
            (.emphasisMarker, "*Harbor* and _Sound_\n", "consistent", "*Harbor* and *Sound*\n"),
            (.strongMarker, "__Harbor__\n", "asterisk", "**Harbor**\n"),
            (.strikethroughMarker, "~Harbor~\n", "double", "~~Harbor~~\n"),
            (.emphasisMarker, "\u{FEFF}> *Ä😀\r\n> 中文*\r\n", "underscore", "\u{FEFF}> _Ä😀\r\n> 中文_\r\n"),
        ]
        for (rule, source, style, expected) in samples {
            let options = LintObject([("style", .string(style))])!
            let report = try lintRecommended(source, rule: rule, options: options)
            #expect(report.findings.count == 2)
            let first = try #require(report.findings.first?.fixes.first)
            #expect(first.fix.edits.count == 2 && first.safety == .reviewRequired && first.reason != nil)
            #expect(report.findings.last?.fixes.first == first)
            #expect(try first.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: rule, options: options).findings.isEmpty)
            var stale = report.source
            stale[first.fix.edits.last!.range.lowerBound] = 63
            #expect(throws: DiagnosticError.self) { try first.fix.applying(to: stale) }
        }
    }

    @Test func suspectedEmphasisAndTypographyFixesAreAtomicAndNeedReview() throws {
        for (rule, source, options, expected) in [
            (LintRuleID.spaceInEmphasis, "Here ** Harbor ** ends\n", LintObject.empty, "Here **Harbor** ends\n"),
            (.quoteAndDashStyle, "\"Harbor\"\n", LintObject([("style", .string("typographic"))])!, "“Harbor”\n"),
        ] {
            let report = try lintRecommended(source, rule: rule, options: options)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired && fix.fix.edits.count == 2)
            #expect(try fix.fix.applying(to: report.source) == Array(expected.utf8))
            #expect(try lintRecommended(expected, rule: rule, options: options).findings.isEmpty)
        }
    }

    @Test func safeHardBreakTrimmingPreservesRenderedOutput() throws {
        for ending in ["\n", "\r\n", "\r"] {
            let source = "\u{FEFF}> Ä😀   \n> 中文\n".replacingOccurrences(of: "\n", with: ending)
            let report = try lintRecommended(source, rule: .hardBreakSpaces)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .safe)
            let changed = try fix.fix.applying(to: report.source), parser = lintParser()
            #expect(HTMLRenderer().render(parser.parse(bytes: changed)) == HTMLRenderer().render(parser.parse(source)))
            #expect(changed == Array(source.replacingOccurrences(of: "   ", with: "  ").utf8))
        }
        for style in ["spaces", "backslash"] {
            let options = LintObject([("style", .string(style))])!
            let report = try lintRecommended("Harbor \r\nSound\r\n", rule: .lineContinuationBreak, options: options)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired)
            let changed = try fix.fix.applying(to: report.source)
            #expect(changed == Array(("Harbor" + (style == "spaces" ? "  " : "\\") + "\r\nSound\r\n").utf8))
            #expect(try lintRecommended(String(decoding: changed, as: UTF8.self), rule: .lineContinuationBreak).findings.isEmpty)
        }
    }

    @Test func presetsExposeNativeStylesWithoutClaimingForeignParity() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(RecommendedRule.inlineStyle.count == 15)
        let config = LintConfigurationCompiler.compile([.init(origin: "host", preset: .consistent)]).configuration
        #expect(config.effectiveRules(for: nil).contains { $0.id == .emphasisMarker })
        #expect(config.effectiveRules(for: nil).contains { $0.id == .strongMarker })
        #expect(catalog.resolve("markdownlint/MD035").status == .alias)
        for alias in ["MD027", "MD028", "MD037", "MD049", "MD050"] {
            #expect(catalog.resolve("markdownlint/" + alias).status == .unvalidatedAlias)
        }
        for rule in RecommendedRule.inlineStyle {
            for option in rule.descriptor.options { #expect(option.kind.accepts(option.defaultValue)) }
            #expect(LintMessages.text(for: rule.descriptor.explanation, languageTag: "de") != rule.descriptor.explanation.defaultText)
        }
    }

    @Test func metricCountsUnicodeScalarsAndNestedTextOnce() throws {
        let options = LintObject([("minimum_characters", .integer(1)), ("maximum_percentage", .integer(50))])!
        let report = try lintRecommended("***A\u{301}***\n", rule: .excessiveEmphasis, options: options)
        let finding = try #require(report.findings.first)
        #expect(finding.diagnostic.message.arguments["total"] == .integer(2))
        #expect(finding.diagnostic.message.arguments["emphasized"] == .integer(2))
        #expect(finding.fixes.isEmpty)
        let none = LintObject([("minimum_characters", .integer(Int.max))])!
        #expect(try lintRecommended("**Harbor**\n", rule: .excessiveEmphasis, options: none).findings.isEmpty)
    }

    @Test func quoteFactsDistinguishPrefixesFromQuotedLiteralCode() throws {
        let report = try lintRecommended("> ```\n> >  Harbor\n> ```\n", rule: .blockquoteIndentation)
        #expect(report.findings.isEmpty && report.completeness == .complete)
        let nested = try lintRecommended("> > Harbor\n> Sound\n", rule: .blockquoteLazyContinuation)
        #expect(nested.findings.count == 1)
        #expect(nested.findings.first?.diagnostic.location == .source(SourceRange(13, 18)))
        for rule in [LintRuleID.blockquoteIndentation, .blockquoteLazyContinuation] {
            let skipped = try lintRecommended("[^a]: > Harbor\n", rule: rule, extensions: ["footnotes"])
            #expect(skipped.completeness == .incompleteContext && skipped.skippedRules.first?.reason == .unsupportedSyntax)
        }
    }

    @Test func deeplyNestedQuotesKeepLazyLineFindingsAtOriginalOffsets() throws {
        let opening = String(repeating: "> ", count: 32) + "Harbor\n"
        let source = opening + String(repeating: "Sound\n", count: 1000)
        let report = try lintRecommended(source, rule: .blockquoteLazyContinuation)
        #expect(report.completeness == .complete && report.findings.count == 1000)
        #expect(report.findings.first?.diagnostic.location == .source(SourceRange(opening.utf8.count, opening.utf8.count + 5)))
        #expect(report.findings.last?.diagnostic.location == .source(SourceRange(source.utf8.count - 6, source.utf8.count - 1)))
    }

    @Test func fixFilteringSuppressionLimitsAndOffModeApplyToPairedFindings() throws {
        func configuration(_ offer: LintFixOffer) -> LintConfiguration {
            LintConfigurationCompiler.compile([.init(origin: "test", assignments: [
                .init(selector: LintRuleID.strongMarker.rawValue, setting: .init(enabled: true,
                    options: LintObject([("style", .string("asterisk"))])!))], fixes: offer)]).configuration
        }
        let parser = lintParser(), document = parser.parse("__Harbor__\n")
        let safe = try LintAnalyzer.analyze(document, configuration: configuration(.safe))
        #expect(safe.findings.count == 2 && safe.findings.allSatisfy { $0.fixes.isEmpty })
        var control = LintRunControl(); control.maximumFindings = 1
        let capped = try LintAnalyzer.analyze(document, configuration: configuration(.all), control: control)
        #expect(capped.findings.count == 1 && capped.completeness == .findingLimitReached)
        let source = "<!-- gmsetzer-disable-next-line gmsetzer.lint.strong-marker -->\n__Harbor__\n"
        #expect(try LintAnalyzer.analyze(parser.parse(source), configuration: configuration(.all)).findings.isEmpty)
        #expect(try LintAnalyzer.analyze(document, configuration: .off).findings.isEmpty)
        control.isCancelled = { true }
        #expect(try LintAnalyzer.analyze(document, configuration: configuration(.all), control: control).completeness == .cancelled)
    }

    @Test func arbitraryBytesKeepNewFindingsAndEditsValid() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: RecommendedRule.inlineStyle.map {
            .init(selector: $0.descriptor.id.rawValue, setting: .init(enabled: true))
        })]).configuration
        let alphabet = Array("*_~>-+012.)#[]\\\"' \t\r\nHarbor“”Ä😀".utf8) + [0, 255]
        var state: UInt64 = 4711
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
                for fix in finding.fixes { _ = try fix.fix.applying(to: bytes) }
            }
        }
    }
}
