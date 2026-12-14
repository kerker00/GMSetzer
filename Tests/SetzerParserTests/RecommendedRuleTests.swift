import Foundation
import GMSetzer
import Testing
@testable import SetzerAnalysis

struct FixtureValue: Decodable, Equatable {
    let value: LintValue
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { value = .null }
        else if let result = try? container.decode(Bool.self) { value = .boolean(result) }
        else if let result = try? container.decode(Int.self) { value = .integer(result) }
        else if let result = try? container.decode(String.self) { value = .string(result) }
        else if let result = try? container.decode([FixtureValue].self) { value = .array(result.map(\.value)) }
        else { value = .object(LintObject(try container.decode([String: FixtureValue].self).sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })!) }
    }
}

struct RecommendedFixture: Decodable {
    let name: String
    let rule: String
    let source: String
    let lines: [Int]
    let options: [String: FixtureValue]?
    let extensions: [String]?
    let completeness: String?
    /// The pinned markdownlint rule this case is also executed against.
    let reference: String?
    /// Why native findings knowingly differ from the reference for this case.
    let divergence: String?
    let expectedTitle: String?
    let expectedTimestamp: String?
    let schema: FixtureValue?
    let tokenCount: Int?
    let tokenizerName: String?
    let lexicons: [String: [String]]?

    var lintOptions: LintObject {
        LintObject((options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })!
    }
}

func lintParser(_ extensions: [String] = []) -> MarkdownParser {
    MarkdownParser(profile: Profile(name: "recommended-fixture", extensions: Profile.gfm.extensions
        + extensions.map { ExtensionConfiguration($0) }),
        extensions: [FrontMatter.implementation, Footnotes.implementation, Math.implementation,
                     Alert.implementation, Callout.implementation])
}

func lintRecommended(_ source: String, rule: LintRuleID, options: LintObject = .empty,
                             extensions: [String] = [], expectedTitle: String? = nil,
                             expectedTimestamp: String? = nil, schema: LintSchema? = nil,
                             schemaValidationProfile: LintSchemaValidationProfile = .standard,
                             tokenizer: LintTokenizer? = nil, lexicons: [String: [String]] = [:]) throws -> LintReport {
    let result = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "fixture", assignments: [
        LintRuleAssignment(selector: rule.rawValue, setting: LintRuleSetting(enabled: true, options: options))])])
    #expect(result.issues.isEmpty)
    var context = LintContext(); context.extensions = Set(extensions); context.dialect = .gfm
    context.expectedTitle = expectedTitle; context.expectedTimestamp = expectedTimestamp; context.schema = schema
    context.schemaValidationProfile = schemaValidationProfile
    context.tokenizer = tokenizer; context.lexicons = lexicons
    return try LintAnalyzer.analyze(lintParser(extensions).parse(source), context: context, configuration: result.configuration)
}

struct RecommendedRuleTests {
    @Test(arguments: ["recommended-cases", "whitespace-cases", "hygiene-cases", "alias-cases", "length-cases", "heading-spacing-cases",
                           "heading-style-cases", "list-cases", "inline-style-cases", "code-html-cases", "link-detail-cases", "table-footnote-cases", "frontmatter-cases", "metric-structure-cases"])
    func independentlyAuthoredRuleFixtures(file: String) throws {
        let url = try #require(Bundle.module.url(forResource: file, withExtension: "json", subdirectory: "LintFixtures"))
        let fixtures = try JSONDecoder().decode([RecommendedFixture].self, from: Data(contentsOf: url))
        for fixture in fixtures {
            let rule = try #require(LintRuleID("gmsetzer.lint." + fixture.rule))
            let schema = fixture.schema.map { LintSchema.read($0.value) }
            #expect(schema == nil || schema?.issues.isEmpty == true)
            let tokenizer = fixture.tokenCount.map { count in LintTokenizer(name: fixture.tokenizerName ?? "fixture-counter", count: { _ in count }) }
            let report = try lintRecommended(fixture.source, rule: rule, options: fixture.lintOptions, extensions: fixture.extensions ?? [],
                                            expectedTitle: fixture.expectedTitle, expectedTimestamp: fixture.expectedTimestamp, schema: schema?.schema,
                                            tokenizer: tokenizer, lexicons: fixture.lexicons ?? [:])
            let sourceIndex = SourceIndex(report.source)
            let lines = report.findings.compactMap { finding -> Int? in
                if case .source(let range) = finding.diagnostic.location { return sourceIndex.position(atUTF8Offset: range.lowerBound)?.line }
                return nil
            }
            #expect(lines == fixture.lines, "\(fixture.name): expected \(fixture.lines), got \(lines)")
            #expect(report.completeness.rawValue == (fixture.completeness ?? "complete"), "\(fixture.name)")
            for finding in report.findings {
                #expect(finding.rule == rule)
                #expect(LintMessages.text(for: finding.diagnostic.message, languageTag: "de") != finding.diagnostic.message.defaultText)
                try finding.diagnostic.validate(in: report.source)
            }
        }
        #expect(fixtures.count >= (file == "recommended-cases" ? 50 : 40))
    }

    @Test func recommendedPresetHasTwelveMembersAndExtensionsAreConditional() throws {
        let config = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: .recommended)]).configuration
        #expect(config.effectiveRules(for: nil).count == 12)
        let source = "## Harbor\n\n#### Deep\n"
        let report = try LintAnalyzer.analyze(MarkdownParser().parse(source), configuration: config)
        #expect(report.findings.map(\.rule) == [.headingIncrement])
        #expect(report.skippedRules.isEmpty)
        #expect(report.completeness == .complete)
        #expect(LintRuleCatalog.builtIn.resolve("markdownlint/MD001").status == .alias)
    }

    @Test func safeWhitespaceAndDefinitionFixesPreserveRenderedMeaning() throws {
        for source in ["harbor \n", "harbor   \nnext\n", "[unused]: https://example.invalid\n\n# Harbor\n"] {
            for rule in [LintRuleID.trailingSpaces, .unusedDefinition] {
                let report = try lintRecommended(source, rule: rule)
                for finding in report.findings {
                    for fix in finding.fixes where fix.safety == .safe {
                        let changed = try fix.fix.applying(to: report.source)
                        let parser = lintParser()
                        #expect(HTMLRenderer().render(parser.parse(bytes: changed)) == HTMLRenderer().render(parser.parse(source)))
                        #expect(try lintRecommended(String(decoding: changed, as: UTF8.self), rule: rule).findings.isEmpty)
                    }
                }
            }
        }
    }

    @Test func semanticEditsNeedReviewAndNativeLegacyRulesStaySeparate() throws {
        let source = "### First\n\n##### Second\n"
        let fresh = try lintRecommended(source, rule: .headingIncrement)
        #expect(fresh.findings.count == 1)
        #expect(fresh.findings.first?.fixes.first?.safety == .reviewRequired)
        #expect(fresh.findings.first?.fixes.first?.reason != nil)
        let old = try NativeAnalyzer.analyze(MarkdownParser().parse(source), configuration: .init(rules: [.headingLevel]))
        #expect(old.findings.count == 2)
        #expect(NativeRule.allCases.count == 3)
    }

    @Test func invalidRegexOptionsAreConfigurationIssues() {
        let compiled = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", assignments: [
            LintRuleAssignment(selector: LintRuleID.linkFragments.rawValue,
                setting: LintRuleSetting(enabled: true, options: LintObject([("ignored_pattern", .string("["))])!))])])
        #expect(compiled.issues.map(\.code) == [.invalidValue])
    }

    @Test func fragmentFixesDoNotRewriteLabelsOrReferenceUses() throws {
        let report = try lintRecommended("# Harbor\n\n[(#Harbor)](#Harbor)\n\n[(#Harbor)][ref]\n\n[ref]: #Harbor\n", rule: .linkFragments)
        #expect(report.findings.count == 2)
        let edit = try #require(report.findings.first?.fixes.first?.fix.edits.first)
        #expect(String(decoding: report.source[edit.range.lowerBound..<edit.range.upperBound], as: UTF8.self) == "#Harbor")
        #expect(report.findings.last?.fixes.isEmpty == true)
    }

    @Test func referenceImagesInsideLinksKeepTheirDefinitions() throws {
        for source in ["[![Harbor][map]](/guide)\n\n[map]: /harbor.png\n",
                       "[![Harbor][map]][guide]\n\n[map]: /harbor.png\n[guide]: /guide\n"] {
            let report = try lintRecommended(source, rule: .unusedDefinition)
            #expect(report.findings.isEmpty)
        }
    }

    @Test func rawHTMLContentDoesNotHideFollowingRealImages() throws {
        let report = try lintRecommended("<script><!-- <img src='fake'> </script><img src='real'>\n", rule: .imageAltText)
        #expect(report.findings.count == 1)
        let finding = try #require(report.findings.first)
        if case .source(let range) = finding.diagnostic.location {
            #expect(String(decoding: report.source[range.lowerBound..<range.upperBound], as: UTF8.self) == "<img src='real'>")
        } else { Issue.record("Expected the actual image source range") }
    }

    @Test func lineEndingsBOMAndProjectedUnicodeKeepFindingCoordinates() throws {
        for newline in ["\n", "\r\n", "\r"] {
            let source = "\u{FEFF}> # Café 😀\n>\n> #### 中文\n>\n> [route][unlisted]\n>\n> text \n"
                .replacingOccurrences(of: "\n", with: newline)
            for (rule, line) in [(LintRuleID.headingIncrement, 3), (.undefinedReference, 5), (.trailingSpaces, 7)] {
                let report = try lintRecommended(source, rule: rule)
                #expect(report.findings.count == 1)
                let finding = try #require(report.findings.first)
                if case .source(let range) = finding.diagnostic.location {
                    #expect(SourceIndex(report.source).position(atUTF8Offset: range.lowerBound)?.line == line)
                } else { Issue.record("Expected an original source range") }
            }
        }
    }

    @Test func whitespaceFixRetainsMalformedBytes() throws {
        let bytes: [UInt8] = [0xFF, 0x20, 0x0D, 0x0A]
        let config = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "fixture", assignments: [
            LintRuleAssignment(selector: LintRuleID.trailingSpaces.rawValue, setting: LintRuleSetting(enabled: true))])]).configuration
        let report = try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: config)
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(fix.safety == .safe)
        #expect(try fix.fix.applying(to: bytes) == [0xFF, 0x0D, 0x0A])
    }

    @Test func quotedMetadataValuesAndCommentsAreNotFlowMaps() throws {
        for source in ["---\nname: \"{harbor}\"\nname: 'sound' # {comment}\n---\n",
                       "+++\nname = '{harbor}'\nname = \"sound\" # {comment}\n+++\n"] {
            let report = try lintRecommended(source, rule: .frontmatterDuplicateKey, extensions: ["frontmatter"])
            #expect(report.completeness == .complete)
            #expect(report.findings.count == 1)
        }
    }

    @Test func fragmentAnchorsDoNotNormalizeUnicodeScalars() throws {
        let report = try lintRecommended("# Café\n\n[route](#cafe%CC%81)\n", rule: .linkFragments)
        #expect(report.findings.count == 1)
        let distinct = try lintRecommended("# Café\n\n# Cafe\u{301}\n\n[one](#caf%C3%A9)\n[two](#cafe%CC%81)\n", rule: .linkFragments)
        #expect(distinct.findings.isEmpty)
    }

    @Test func definitionRemovalProtectsParagraphContextAndBOM() throws {
        let report = try lintRecommended("[unused]: /route\n    Harbor\n", rule: .unusedDefinition)
        let proposal = try #require(report.findings.first?.fixes.first)
        #expect(proposal.safety == .reviewRequired)
        let changed = try proposal.fix.applying(to: report.source)
        #expect(HTMLRenderer().render(lintParser().parse(bytes: changed)) != HTMLRenderer().render(lintParser().parse(bytes: report.source)))
        let bom = try lintRecommended("\u{FEFF}[unused]: /route\n\n# Harbor\n", rule: .unusedDefinition)
        let fix = try #require(bom.findings.first?.fixes.first)
        #expect(fix.safety == .safe)
        let retained = try fix.fix.applying(to: bom.source)
        #expect(retained.starts(with: [0xEF, 0xBB, 0xBF]))
        #expect(HTMLRenderer().render(lintParser().parse(bytes: retained)) == HTMLRenderer().render(lintParser().parse(bytes: bom.source)))
    }

    @Test func fullReferenceTextCanExceedTheLabelLimit() throws {
        for text in [String(repeating: "Harbor ", count: 1000),
                     String(repeating: "[", count: 5000) + "Harbor" + String(repeating: "]", count: 5000)] {
            let report = try lintRecommended("[" + text + "][missing]\n", rule: .undefinedReference)
            #expect(report.completeness == .complete)
            #expect(report.findings.count == 1)
        }
    }

    @Test func unknownContainerContentsRemainOpaqueToWhitespace() throws {
        let kind = NodeKind("opaque.container")
        let extensionValue = MarkdownExtension("opaque", nodeKinds: [kind], blockRules: [
            BlockRule("opaque.block", trigger: 64) { context in
                guard context.isDocumentStart else { return nil }
                return BlockMatch(consumedLines: 1, data: .custom(kind: kind, role: .block, attributes: [:]),
                                  children: [context.droppingASCII(1, from: context.line)!])
            }])
        let parser = try MarkdownParser(profile: Profile(name: "opaque", extensions: [ExtensionConfiguration("opaque")]), extensions: [extensionValue]).validated()
        let config = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: .recommended)]).configuration
        let report = try LintAnalyzer.analyze(parser.parse("@Harbor \n"), configuration: config)
        #expect(report.findings.isEmpty)
    }

    @Test func inlineHTMLAttributeWhitespaceRequiresReview() throws {
        let report = try lintRecommended("Harbor <span data-label=\"a \nb\">text</span>\n", rule: .trailingSpaces)
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(fix.safety == .reviewRequired)
        #expect(fix.reason != nil)
    }
}
