import Foundation
import GMSetzer
import Testing
@testable import SetzerAnalysis

private struct ProfileReference: Decodable {
    struct Location: Decodable, Equatable {
        let line: Int
        let column: Int?
        let length: Int?
    }
    struct Case: Decodable {
        let id: String
        let entry: String
        let rule: String
        let source: String
        let options: [String: FixtureValue]
        let extensions: [String]
        let findings: [Location]
    }
    let profile: String
    let revision: String
    let rules: Int
    let cases: [Case]
}

struct MarkdownlintProfileTests {
    private func compile(_ selector: String, _ options: LintObject = .empty) -> LintConfiguration {
        let result = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: selector, setting: .init(enabled: true, options: options))])])
        #expect(result.issues.isEmpty)
        return result.configuration
    }

    @Test func all53RulesAndPublishedOptionsMatchExecutedReference() throws {
        let url = try #require(Bundle.module.url(forResource: "markdownlint-profile-reference", withExtension: "json", subdirectory: "LintFixtures"))
        let record = try JSONDecoder().decode(ProfileReference.self, from: Data(contentsOf: url))
        #expect(record.profile == "markdownlint-0.42.2")
        #expect(record.revision == "92992da11c2da77f8c4261378563098f3dc77f80")
        #expect(record.rules == 53 && record.cases.count == 1336)
        #expect(Set(record.cases.map(\.entry)).count == 53)
        for item in record.cases {
            let options = LintObject(item.options.sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })!
            let configuration = compile("markdownlint/" + item.entry, options)
            #expect(configuration.effectiveRules(for: nil).first?.id.rawValue == item.rule)
            var context = LintContext(); context.dialect = .gfm; context.extensions = Set(item.extensions)
            let document = lintParser(item.extensions).parse(item.source)
            let report = try LintAnalyzer.analyze(document, context: context, configuration: configuration)
            #expect(report.completeness == .complete, "\(item.id)")
            let source = report.source, index = SourceIndex(source)
            let actual = try report.findings.map { finding -> ProfileReference.Location in
                try finding.diagnostic.validate(in: source)
                guard case .source(let range) = finding.diagnostic.location else { throw ProfileTestError.location }
                let line = try #require(index.position(atUTF8Offset: range.lowerBound)?.line)
                var start = range.lowerBound
                while start > 0 && source[start - 1] != 10 && source[start - 1] != 13 { start -= 1 }
                let column = String(decoding: source[start..<range.lowerBound], as: UTF8.self).utf16.count + 1
                let length = String(decoding: source[range.lowerBound..<range.upperBound], as: UTF8.self).utf16.count
                return .init(line: line, column: column, length: length)
            }.sorted { ($0.line, $0.column ?? 0) < ($1.line, $1.column ?? 0) }
            #expect(actual.map(\.line) == item.findings.map(\.line), "\(item.id)")
            for (native, reference) in zip(actual, item.findings) where reference.column != nil {
                #expect(native == reference, "\(item.id)")
            }
        }
    }

    @Test func nativeDefaultsAndFullCompatibilityPresetRemainDistinct() throws {
        let catalog = LintRuleCatalog.builtIn
        let preset = LintConfigurationCompiler.compile([.init(origin: "host", preset: .markdownlint)]).configuration
        #expect(preset.effectiveRules(for: nil).count == 53)
        #expect(preset.effectiveRules(for: nil).allSatisfy { $0.profile == .markdownlint && $0.severity == .error })
        #expect(catalog.descriptor(for: .properNames)?.options.first { $0.name == "code_blocks" }?.defaultValue == .boolean(false))
        #expect(catalog.descriptor(for: .properNames, profile: .markdownlint)?.options.first { $0.name == "code_blocks" }?.defaultValue == .boolean(true))
        #expect(catalog.descriptor(for: .properNames, profile: .markdownlint)?.options.contains { $0.name == "lexicon" } == false)
        #expect(catalog.descriptor(for: .fencedCodeLanguage, profile: .markdownlint)?.options.contains { $0.name == "default_language" } == false)
        #expect(catalog.descriptor(for: .tokenBudget, profile: .markdownlint) == nil)
        let options = LintObject([("line_length", .integer(10))])!
        let native = compile(LintRuleID.lineLength.rawValue, options), foreign = compile("markdownlint/MD013", options)
        #expect(native.identity != foreign.identity)
        #expect(native.effectiveRules(for: nil).first?.options["heading_line_length"] == .integer(0))
        #expect(foreign.effectiveRules(for: nil).first?.options["heading_line_length"] == .integer(10))
        #expect(foreign.differences(from: native, for: nil).first?.profileChanged == true)
        let document = lintParser().parse("😀😀😀😀😀😀 x\n")
        #expect(try LintAnalyzer.analyze(document, configuration: native).findings.isEmpty)
        #expect(try LintAnalyzer.analyze(document, configuration: foreign).findings.count == 1)
    }

    @Test func importedReplacementDefaultsAndCanonicalProfileSwitchesAreExplicit() throws {
        let result = LintConfigurationCompiler.compile([.init(origin: "foreign", profile: .markdownlint, assignments: [
            .init(selector: "MD013", setting: .init(enabled: true, options: LintObject([("line_length", .integer(10)), ("heading_line_length", .integer(80))])!)),
            .init(selector: "MD013", setting: .init(enabled: true, options: LintObject([("line_length", .integer(20))])!)),
            .init(selector: "MD044", setting: .init(enabled: true)),
            .init(selector: LintRuleID.properNames.rawValue, setting: .init(options: LintObject([("names", .array([.string("Harbor")]))])!)),
        ])])
        #expect(result.issues.isEmpty)
        let rules = result.configuration.effectiveRules(for: nil)
        #expect(rules.first { $0.id == .lineLength }?.options["heading_line_length"] == .integer(20))
        let native = try #require(rules.first { $0.id == .properNames })
        #expect(native.profile == .native && native.options["code_blocks"] == .boolean(false))
    }

    @Test func profileMetadataValidatesNullAndHeadingLanguageAndIsTranslated() throws {
        let descriptor = try #require(LintRuleCatalog.builtIn.descriptor(for: .requiredHeadings, profile: .markdownlint))
        let option = try #require(descriptor.options.first { $0.name == "headings" })
        #expect(option.kind.accepts(.null))
        #expect(option.kind.accepts(.array(["# Harbor", "?", "% ^Map$", "^", "^"].map(LintValue.string))))
        #expect(!option.kind.accepts(.array([.string("Harbor")])))
        #expect(LintMessages.text(for: descriptor.explanation, languageTag: "de") != descriptor.explanation.defaultText)
        let result = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: "markdownlint/MD043", setting: .init(enabled: true, options: LintObject([("headings", .array([.string("Harbor")]))])!))])])
        #expect(result.issues.map(\.code) == [.invalidValue])
    }

    @Test func resetOfAnotherRuleDropsInvalidProfileSwitchesWhenFolding() throws {
        let layer = LintConfigurationLayer(origin: "host", assignments: [
            .init(selector: "markdownlint/MD013", setting: .init(enabled: true, options: LintObject([("line_length", .integer(20))])!)),
            .init(selector: LintRuleID.lineLength.rawValue, setting: .init(options: LintObject([("line_length", .integer(0))])!)),
            .init(selector: LintRuleID.lineLength.rawValue, setting: .init(options: LintObject([("unknown", .boolean(true))])!)),
            .init(selector: LintRuleID.finalNewline.rawValue, setting: .init(enabled: true)),
        ])
        let before = LintConfigurationCompiler.compile([layer]).configuration
        let after = LintConfigurationCompiler.compile([layer.resetting([.finalNewline])]).configuration
        let old = try #require(before.effectiveRules(for: nil).first { $0.id == .lineLength })
        let new = try #require(after.effectiveRules(for: nil).first { $0.id == .lineLength })
        #expect(new.profile == old.profile && new.options == old.options && new.severity == old.severity)
        let reset = LintConfigurationCompiler.compile([layer.resetting([.lineLength], to: .ruleDefaults)]).configuration
        #expect(reset.effectiveRules(for: nil).first { $0.id == .lineLength }?.profile == .markdownlint)
    }

    @Test func foreignSnapshotGrammarIsNeverReportedAsClean() throws {
        var context = LintContext(); context.extensions = ["mdx"]
        let report = try LintAnalyzer.analyze(lintParser().parse("# Harbor\n"), context: context,
            configuration: compile("markdownlint/MD043"))
        #expect(report.completeness == .incompleteContext)
        #expect(report.skippedRules.first?.reason == .unsupportedSyntax)
    }

    @Test func nativeWriterAndPathOverridesPreserveForeignProfiles() throws {
        let layer = LintConfigurationLayer(origin: "host", preset: .markdownlint, assignments: [
            .init(selector: "markdownlint/MD013", setting: .init(enabled: true, options: LintObject([("line_length", .integer(20))])!))],
            pathOverrides: [.init(patterns: ["native/**"], assignments: [
                .init(selector: LintRuleID.lineLength.rawValue, setting: .init(enabled: true))])])
        let original = LintConfigurationCompiler.compile([layer]).configuration
        let bytes = try #require(LintConfigurationWriter.write(layer).bytes)
        let read = LintConfigurationReader.read(.init(origin: "written", bytes: bytes))
        let written = LintConfigurationCompiler.compile([try #require(read.layer)]).configuration
        #expect(original.identity == written.identity)
        #expect(written.effectiveRules(for: LintDocumentKey(path: "native/a.md")).first { $0.id == .lineLength }?.profile == .native)
        #expect(written.effectiveRules(for: nil).first { $0.id == .lineLength }?.profile == .markdownlint)
        let reset = layer.resetting([.lineLength], to: .ruleDefaults)
        let resetConfiguration = LintConfigurationCompiler.compile([reset]).configuration
        #expect(resetConfiguration.effectiveRules(for: nil).first { $0.id == .lineLength }?.profile == .markdownlint)
        #expect(LintConfigurationWriter.write(reset).bytes != nil)
    }
}

private enum ProfileTestError: Error { case location }
