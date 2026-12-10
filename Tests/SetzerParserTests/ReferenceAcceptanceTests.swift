import Foundation
import GMSetzer
import Testing

private struct AcceptanceFixture: Decodable {
    let name: String
    let rule: String
    let source: String
    let options: [String: FixtureValue]?
    let alsoEnabled: [String]?
    let lines: [Int]
    let completeness: String?
}

struct ReferenceAcceptanceTests {
    @Test func nativeProfilesAndSuppressionWitnesses() throws {
        let url = try #require(Bundle.module.url(forResource: "reference-acceptance-cases", withExtension: "json", subdirectory: "LintFixtures"))
        let cases = try JSONDecoder().decode([AcceptanceFixture].self, from: Data(contentsOf: url))
        #expect(cases.count == 19)
        for item in cases {
            let id = try #require(LintRuleID("gmsetzer.lint." + item.rule))
            let options = LintObject((item.options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })!
            let assignments = [LintRuleAssignment(selector: id.rawValue, setting: .init(enabled: true, options: options))]
                + (item.alsoEnabled ?? []).map { .init(selector: $0, setting: .init(enabled: true)) }
            let compiled = LintConfigurationCompiler.compile([.init(origin: "reference-witness", assignments: assignments)])
            #expect(compiled.issues.isEmpty, "\(item.name)")
            var context = LintContext(); context.dialect = .gfm
            let report = try LintAnalyzer.analyze(lintParser().parse(item.source), context: context, configuration: compiled.configuration)
            let index = SourceIndex(report.source)
            let lines = report.findings.filter { $0.rule == id }.compactMap { finding -> Int? in
                guard case .source(let range) = finding.diagnostic.location else { return nil }
                return index.position(atUTF8Offset: range.lowerBound)?.line
            }
            #expect(lines == item.lines, "\(item.name): \(lines)")
            #expect(report.completeness.rawValue == (item.completeness ?? "complete"), "\(item.name)")
        }
    }
    @Test func executedNativeDifferencesHaveAnExplicitCompatibilityProfile() throws {
        let catalog = LintRuleCatalog.builtIn
        for (rule, number) in [(LintRuleID.lineLength, "MD013"), (.requiredHeadings, "MD043"), (.properNames, "MD044")] {
            let descriptor = try #require(catalog.descriptor(for: rule))
            let reference = try #require(descriptor.references.first { $0.catalogue == "markdownlint" && $0.identifier == number })
            #expect(reference.equivalence.optionParity == .verified)
            #expect(reference.equivalence.findingParity == .verified)
            #expect(reference.equivalence.fixParity == .unverified)
            #expect(reference.profile == "markdownlint-0.42.2")
            #expect(catalog.descriptor(for: rule, profile: .markdownlint)?.options != descriptor.options)
            #expect(catalog.resolve(number, profile: .markdownlint).status == .alias)
        }
    }

}
