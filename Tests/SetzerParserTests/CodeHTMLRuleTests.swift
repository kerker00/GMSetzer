import GMSetzer
import Testing
@testable import SetzerAnalysis

struct CodeHTMLRuleTests {
    @Test func flavorCompatibilityRetainsCustomNamespacesAndOrdinaryNodes() throws {
        let features = ["frontmatter", "footnotes", "math", "alerts", "callouts"]
        let kinds = features.map { $0 + ".sample" } + ["unrelated.sample"]
        var nodes = [Node(data: .document, range: SourceRange(0, 7), firstChild: 1)]
        for (index, kind) in kinds.enumerated() {
            nodes.append(Node(data: .custom(kind: NodeKind(kind), role: .block, attributes: [:]),
                range: SourceRange(index, index + 1), nextSibling: index + 2))
        }
        nodes.append(Node(data: .paragraph, range: SourceRange(6, 7)))
        let document = try Document(source: Array("abcdefg".utf8), nodes: nodes)
        for allowed in [false, true] {
            let options = LintObject([("allowed_extensions", .array(allowed ? features.map(LintValue.string) : []))])!
            let configuration = LintConfigurationCompiler.compile([.init(origin: "fixture", assignments: [
                .init(selector: LintRuleID.flavorCompatibility.rawValue, setting: .init(enabled: true, options: options))])]).configuration
            let report = try LintAnalyzer.analyze(document, configuration: configuration)
            #expect(report.completeness == .complete)
            #expect(report.findings.map { $0.diagnostic.message.arguments["feature"] }
                == (allowed ? [] : features.map(SyntaxValue.string)))
            for finding in report.findings { try finding.diagnostic.validate(in: report.source) }
        }
    }

    @Test func fenceChangesArePairedAndProtectBodyDelimiters() throws {
        let options = LintObject([("style", .string("tilde"))])!
        for (source, expected) in [("```\n~~~\n```\n", "~~~~\n~~~\n~~~~\n"),
                                   ("\u{FEFF}> ```swift\r\n> Ä😀\r\n> ```\r\n", "\u{FEFF}> ~~~swift\r\n> Ä😀\r\n> ~~~\r\n")] {
            let report = try lintRecommended(source, rule: .codeFenceMarker, options: options)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired && fix.fix.edits.count == 2)
            let changed = try fix.fix.applying(to: report.source)
            #expect(changed == Array(expected.utf8))
            #expect(HTMLRenderer().render(lintParser().parse(bytes: changed)) == HTMLRenderer().render(lintParser().parse(source)))
            #expect(try lintRecommended(expected, rule: .codeFenceMarker, options: options).findings.isEmpty)
            var stale = report.source
            stale[fix.fix.edits.last!.range.lowerBound] = 63
            #expect(throws: DiagnosticError.self) { try fix.fix.applying(to: stale) }
        }
        let huge = "```\n" + String(repeating: "~", count: 4096) + "\n```\n"
        #expect(try lintRecommended(huge, rule: .codeFenceMarker, options: options).findings.first?.fixes.isEmpty == true)
        let backtick = LintObject([("style", .string("backtick"))])!
        #expect(try lintRecommended("~~~lang`flag\ncode\n~~~\n", rule: .codeFenceMarker, options: backtick).findings.first?.fixes.isEmpty == true)
    }

    @Test func codeSpanCorrectionsPreserveRequiredBacktickPadding() throws {
        for (source, expected) in [("` Harbor`\n", "`Harbor`\n"), ("`  Harbor  `\n", "`Harbor`\n"),
                                   ("``  `Harbor`  ``\n", "`` `Harbor` ``\n")] {
            let report = try lintRecommended(source, rule: .spaceInCodeSpan)
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired)
            let changed = try fix.fix.applying(to: report.source)
            #expect(changed == Array(expected.utf8))
            #expect(lintParser().parse(bytes: changed).nodes.filter { $0.kind == .code }.count == 1)
            #expect(try lintRecommended(expected, rule: .spaceInCodeSpan).findings.isEmpty)
        }
    }

    @Test func deeplyIndentedBodyMarkersCannotThreatenOuterFence() throws {
        for source in ["```markdown\n    ```js\n    x\n    ```\n```\n",
                       " ```markdown\n    ```js\n    x\n    ```\n ```\n",
                       "```markdown\n\t```js\n\tx\n```\n",
                       "> ```markdown\n>     ```js\n>     x\n>     ```\n> ```\n"] {
            #expect(try lintRecommended(source, rule: .nestedCodeFence).findings.isEmpty)
        }
        #expect(try lintRecommended(" ```markdown\n   ```js\n   x\n ```\n", rule: .nestedCodeFence).findings.count == 1)
    }

    @Test func defaultLanguageStaysNativeToItsProfile() throws {
        let source = "\u{FEFF}> ```\r\n> Ä😀\r\n> ```\r\n"
        #expect(try lintRecommended(source, rule: .fencedCodeLanguage).findings.first?.fixes.isEmpty == true)
        let options = LintObject([("default_language", .string("swift")), ("allowed_languages", .array([.string("swift")]))])!
        let report = try lintRecommended(source, rule: .fencedCodeLanguage, options: options)
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(fix.safety == .reviewRequired)
        #expect(try fix.fix.applying(to: report.source) == Array(source.replacingOccurrences(of: "> ```\r\n", with: "> ```swift\r\n", options: [], range: source.startIndex..<source.index(source.startIndex, offsetBy: 8)).utf8))
        let reference = try #require(LintRuleCatalog.builtIn.descriptor(for: .fencedCodeLanguage)?.references.first)
        #expect(reference.equivalence.optionParity == .verified && reference.equivalence.findingParity == .verified)
        #expect(LintRuleCatalog.builtIn.resolve("markdownlint/MD040").status == .alias)
        for invalid in ["swift\n```", "swift flag", "`swift`"] {
            let invalidOptions = LintObject([("default_language", .string(invalid))])!
            #expect(try lintRecommended("```\ncode\n```\n", rule: .fencedCodeLanguage, options: invalidOptions).findings.first?.fixes.isEmpty == true)
        }
    }

    @Test func HTMLRawTextStateSurvivesSeparateInlineNodes() throws {
        let source = "Text <script> <img src='fake'> </script> <img src='real'>\n"
        let images = try lintRecommended(source, rule: .imageAltText)
        #expect(images.findings.count == 1)
        let finding = try #require(images.findings.first)
        guard case .source(let range) = finding.diagnostic.location else { Issue.record("Expected source location"); return }
        #expect(String(decoding: images.source[range.lowerBound..<range.upperBound], as: UTF8.self) == "<img src='real'>")
        let policy = try lintRecommended(source, rule: .inlineHTML)
        #expect(policy.findings.map { $0.diagnostic.message.arguments["element"] } == [.string("script"), .string("img")])
        #expect(LintRuleCatalog.builtIn.resolve("markdownlint/MD033").status == .alias)
    }

    @Test func extensionRequirementsAndForeignGrammarsAreExplicit() throws {
        for rule in [LintRuleID.blankLinesAroundMath, .mathBlockDelimiterLines, .calloutType] {
            let skipped = try lintRecommended("Harbor\n", rule: rule)
            #expect(skipped.completeness == .incompleteContext && skipped.skippedRules.first?.reason == .missingExtension)
        }
        for grammar in RecommendedRule.foreignGrammars {
            var context = LintContext(); context.extensions = [grammar]
            let config = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
                .init(selector: LintRuleID.flavorCompatibility.rawValue, setting: .init(enabled: true))])]).configuration
            let report = try LintAnalyzer.analyze(lintParser().parse("Harbor\n"), context: context, configuration: config)
            #expect(report.completeness == .incompleteContext && report.findings.isEmpty)
            #expect(report.skippedRules.first?.reason == .unsupportedSyntax)
        }
        let chunk = try lintRecommended("```{python label}\n$ run\n```\n", rule: .shellPromptWithoutOutput)
        #expect(chunk.completeness == .incompleteContext && chunk.findings.isEmpty && chunk.skippedRules.first?.reason == .unsupportedSyntax)
    }

    @Test func nativeConsistencyPresetNowIncludesEveryPlannedStyleMember() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "host", preset: .consistent)]).configuration
        let ids = Set(configuration.effectiveRules(for: nil).map(\.id))
        #expect(Set(LintConfigurationCompiler.consistentAdditions).isSubset(of: ids))
        let recommended = LintConfigurationCompiler.compile([.init(origin: "host", preset: .recommended)]).configuration
        #expect(recommended.effectiveRules(for: nil).count == 12)
        #expect(RecommendedRule.codeHTML.count == 15)
        for name in ["MD014", "MD031", "MD038", "MD046", "MD048"] { #expect(LintRuleCatalog.builtIn.resolve("markdownlint/" + name).status == .alias) }
    }

    @Test func shellCorrectionsOnlyExistWithoutOutputAndNeedReview() throws {
        let report = try lintRecommended("```sh\n$ ls\n$ pwd\n```\n", rule: .shellPromptWithoutOutput)
        #expect(report.findings.count == 2)
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(fix.safety == .reviewRequired)
        #expect(try fix.fix.applying(to: report.source) == Array("```sh\nls\n$ pwd\n```\n".utf8))
        #expect(try lintRecommended("```sh\n$ ls\nmap.md\n$ pwd\n```\n", rule: .shellPromptWithoutOutput).findings.isEmpty)
    }

    @Test func cancellationLimitsSuppressionAndFixFilteringStillApply() throws {
        let config = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: LintRuleID.shellPromptWithoutOutput.rawValue, setting: .init(enabled: true))])]).configuration
        let source = "<!-- gmsetzer-disable-next-line gmsetzer.lint.shell-prompt-without-output -->\n```\n$ ls\n$ pwd\n```\n"
        var control = LintRunControl(); control.maximumFindings = 1
        let capped = try LintAnalyzer.analyze(lintParser().parse(source), configuration: config, control: control)
        #expect(capped.findings.count == 1 && capped.completeness == .findingLimitReached)
        let disabled = "<!-- gmsetzer-disable gmsetzer.lint.shell-prompt-without-output -->\n```\n$ ls\n```\n"
        #expect(try LintAnalyzer.analyze(lintParser().parse(disabled), configuration: config).findings.isEmpty)
        let safeConfig = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: LintRuleID.shellPromptWithoutOutput.rawValue, setting: .init(enabled: true))], fixes: .safe)]).configuration
        #expect(try LintAnalyzer.analyze(lintParser().parse("```\n$ ls\n```\n"), configuration: safeConfig).findings.first?.fixes.isEmpty == true)
        control.isCancelled = { true }
        #expect(try LintAnalyzer.analyze(lintParser().parse(source), configuration: config, control: control).completeness == .cancelled)
        #expect(try LintAnalyzer.analyze(lintParser().parse(source), configuration: .off).findings.isEmpty)
    }

    @Test func manyHTMLBlocksAreCheckedAtTheirOwnSourceLocations() throws {
        let source = String(repeating: "<div>\n**Harbor**\n</div>\n\n", count: 1000)
        let report = try lintRecommended(source, rule: .markdownInHTML)
        #expect(report.completeness == .complete && report.findings.count == 1000)
        #expect(report.findings.first?.diagnostic.location == .source(SourceRange(6, 16)))
        #expect(report.findings.last?.diagnostic.location == .source(SourceRange(source.utf8.count - 19, source.utf8.count - 9)))
    }

    @Test func arbitraryBytesKeepCodeHTMLFindingsAndEditsValid() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: RecommendedRule.codeHTML.map {
            .init(selector: $0.descriptor.id.rawValue, setting: .init(enabled: true))
        })]).configuration
        let parser = lintParser(["math", "callouts"])
        var context = LintContext(); context.extensions = ["math", "callouts"]; context.dialect = .gfm
        let alphabet = Array("`~$<>/*_.{}[]!012.)#\\\"' \t\r\nHarborÄ😀".utf8) + [0, 255]
        var state: UInt64 = 4711
        for _ in 0..<64 {
            var bytes: [UInt8] = []
            for _ in 0..<256 {
                state = state &* 6_364_136_223_846_793_005 &+ 1
                bytes.append(alphabet[Int((state >> 32) % UInt64(alphabet.count))])
            }
            let report = try LintAnalyzer.analyze(parser.parse(bytes: bytes), context: context, configuration: configuration)
            #expect(report.completeness == .complete || report.skippedRules.allSatisfy { $0.reason == .unsupportedSyntax })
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
