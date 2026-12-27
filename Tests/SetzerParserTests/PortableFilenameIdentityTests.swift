import GMSetzer
import Testing

struct PortableFilenameIdentityTests {
    private func assignment(_ portable: Bool?) -> LintRuleAssignment {
        .init(selector: LintRuleID.fileNameCharacters.rawValue,
            setting: .init(enabled: true, options: portable.map { LintObject([("portable", .boolean($0))])! } ?? .empty))
    }

    @Test func disabledPortablePolicyPreservesTheIndependentLegacyIdentity() {
        let legacy = "lint-v1|gmsetzer.lint.file-name-characters:warning:{\"unicode\":false}"
        for portable: Bool? in [nil, false] {
            let compiled = LintConfigurationCompiler.compile([.init(origin: "legacy-policy", preset: LintPreset.none,
                assignments: [assignment(portable)])])
            #expect(compiled.issues.isEmpty)
            #expect(compiled.configuration.identity == legacy)
            // Metadata still exposes the real accepted default; only the
            // effective behavior identity retains its pre-option spelling.
            #expect(compiled.configuration.effectiveRules(for: nil).first?.options["portable"] == .boolean(false))
        }
        let enabled = LintConfigurationCompiler.compile([.init(origin: "portable-policy", preset: LintPreset.none,
            assignments: [assignment(true)])])
        #expect(enabled.issues.isEmpty && enabled.configuration.identity != legacy)
        #expect(enabled.configuration.identity.contains("\"portable\":true"))
    }

    @Test func orderedFalseOverridesRemainMeaningfulAndCannotShareTheEnabledIdentity() throws {
        func configuration(_ reset: Bool?) -> LintConfiguration {
            let compiled = LintConfigurationCompiler.compile([.init(origin: "portable-overrides", preset: LintPreset.none,
                assignments: [assignment(true)], pathOverrides: [.init(patterns: ["docs/**"], assignments: [assignment(reset)])])])
            #expect(compiled.issues.isEmpty)
            return compiled.configuration
        }
        let reset = configuration(false), inherited = configuration(nil)
        #expect(reset.identity != inherited.identity)
        var context = LintContext(); context.key = try #require(LintDocumentKey(path: "docs/CON.md"))
        #expect(try MarkdownLint.lint(bytes: [], context: context, configuration: reset).findings.isEmpty)
        #expect(try MarkdownLint.lint(bytes: [], context: context, configuration: inherited).findings.count == 1)
        context.key = try #require(LintDocumentKey(path: "other/CON.md"))
        #expect(try MarkdownLint.lint(bytes: [], context: context, configuration: reset).findings.count == 1)
    }
}
