import GMSetzer
@testable import SetzerAnalysis
import Testing

private struct MessageRule: LintRule {
    let descriptor: LintRuleDescriptor
    let messages: [LintMessageTemplate]
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {}

    init(extra: [LintMessageTemplate], described: Bool = true) {
        descriptor = LintRuleDescriptor(id: LintRuleID("gmsetzer.lint.sample")!,
            displayName: DiagnosticMessage("gmsetzer.lint.sample.name", defaultText: "Sample"),
            explanation: DiagnosticMessage("gmsetzer.lint.sample.explanation", defaultText: "Explains."),
            category: .structure)
        messages = (described ? testMessages(for: descriptor) : []) + extra
    }
}

private let jump = LintMessageTemplate("gmsetzer.lint.sample",
    english: "Expected at most level {maximum} in {scope}.",
    german: "Höchstens Ebene {maximum} in {scope} erwartet.")

struct LintMessagesTests {
    @Test func literalRunsPreserveBytesAndPlaceholderBoundaries() {
        let arguments: [String: SyntaxValue] = ["word": .string("é e\u{301} 😀 {count}"), "count": .integer(-12)]
        for (template, expected) in [
            ("", ""),
            ("Plain é e\u{301} 😀 text.", "Plain é e\u{301} 😀 text."),
            ("{word}{count}!", "é e\u{301} 😀 {count}-12!"),
            ("Before {count}, after {count}.", "Before -12, after -12."),
            ("{count}", "-12"),
            ("Literal {\u{301}} brace.", "Literal {\u{301}} brace."),
        ] {
            let actual = LintMessageTemplate.render(template, arguments: arguments)
            #expect(actual?.utf8.elementsEqual(expected.utf8) == true)
        }
        #expect(LintMessageTemplate.render("{missing}", arguments: arguments) == nil)
        #expect(LintMessageTemplate.render("Before {count}.", arguments: ["count": .boolean(true)]) == nil)
    }

    @Test func renderingKeepsLegacyMalformedTemplateBehavior() {
        // Catalog validation still rejects these; rendering alone historically
        // leaves stray closing braces and omits an unfinished placeholder.
        #expect(LintMessageTemplate.render("a}b", arguments: [:]) == "a}b")
        #expect(LintMessageTemplate.render("before {unfinished", arguments: [:]) == "before ")
        #expect(LintMessageTemplate.render("{}", arguments: ["": .integer(0)]) == "0")
        #expect(LintMessageTemplate.render("{a{b}}", arguments: ["a{b": .string("x")]) == "x}")
    }

    @Test func placeholdersAreFilledInTheChosenLanguage() throws {
        let catalog = try LintRuleCatalog(rules: [MessageRule(extra: [jump])])
        let message = DiagnosticMessage(jump.key, arguments: ["maximum": .integer(2), "scope": .string("intro")],
                                        defaultText: "fallback")
        #expect(LintMessages.text(for: message, languageTag: "en", catalog: catalog) == "Expected at most level 2 in intro.")
        #expect(LintMessages.text(for: message, languageTag: "DE-at", catalog: catalog) == "Höchstens Ebene 2 in intro erwartet.")
        #expect(LintMessages.text(for: message, languageTag: "fr", catalog: catalog) == "fallback")
        #expect(LintMessages.text(for: message, languageTag: "", catalog: catalog) == "fallback")
        let missing = DiagnosticMessage(jump.key, arguments: ["maximum": .integer(2)], defaultText: "fallback")
        #expect(LintMessages.text(for: missing, languageTag: "de", catalog: catalog) == "fallback")
        let wrongType = DiagnosticMessage(jump.key, arguments: ["maximum": .boolean(true), "scope": .string("x")],
                                          defaultText: "fallback")
        #expect(LintMessages.text(for: wrongType, languageTag: "en", catalog: catalog) == "fallback")
        let unknown = DiagnosticMessage("gmsetzer.lint.unknown", defaultText: "plain")
        #expect(LintMessages.text(for: unknown, languageTag: "de", catalog: catalog) == "plain")
    }

    @Test func catalogueRejectsIncompleteOrInconsistentTranslations() {
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [MessageRule(extra: [], described: false)]) }
        for bad in [
            LintMessageTemplate("k", english: "{a}", german: "{b}"),
            LintMessageTemplate("k", english: "{a", german: "{a"),
            LintMessageTemplate("k", english: "a}", german: "a}"),
            LintMessageTemplate("k", english: "{}", german: "{}"),
            LintMessageTemplate("k", english: "{a{b}}", german: "{a{b}}"),
            LintMessageTemplate("k", english: "text", german: ""),
        ] {
            #expect(throws: LintCatalogError.self, "\(bad)") { try LintRuleCatalog(rules: [MessageRule(extra: [bad])]) }
        }
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [MessageRule(extra: [jump, jump])]) }
        let mismatch = MessageRule(extra: []).messages.map {
            $0.key.hasSuffix(".name") ? LintMessageTemplate($0.key, english: "Other", german: "Andere") : $0
        }
        #expect(throws: LintCatalogError.self) {
            try LintRuleCatalog(rules: [MessageRule(extra: mismatch, described: false)])
        }
    }

    @Test func everyBuiltInDescriptorHasEnglishAndGermanText() throws {
        for descriptor in LintRuleCatalog.builtIn.descriptors {
            for message in LintRuleCatalog.describedMessages(descriptor) {
                let template = try #require(LintRuleCatalog.builtIn.messages[message.key])
                #expect(LintMessages.text(for: message, languageTag: "en") == message.defaultText)
                #expect(LintMessages.text(for: message, languageTag: "de") == template.german)
                #expect(template.german != template.english)
            }
        }
        #expect(LintMessages.text(for: try #require(LintRuleCatalog.builtIn.descriptor(for: LintRuleID(.duplicateHeading)))
            .displayName, languageTag: "de") == "Doppelte Überschrift")
        #expect(LintMessages.supportedLanguages == ["de", "en"])
    }

    @Test func legacyFindingsKeepTheirNativeTranslations() throws {
        let document = MarkdownParser().parse("# A\n\n### B\n\n# A\n\ntext \n")
        let configuration = LintConfiguration(rules: NativeRule.allCases.map {
            LintEffectiveRule(id: LintRuleID($0), severity: .warning)
        })
        let report = try LintAnalyzer.analyze(document, configuration: configuration)
        let messages = report.findings.flatMap { [$0.diagnostic.message] + $0.diagnostic.fixes.map(\.message) }
        #expect(messages.count == 4)
        for message in messages {
            for language in ["de", "en", "fr"] {
                #expect(LintMessages.text(for: message, languageTag: language)
                        == NativeAnalysisMessages.text(for: message, languageTag: language))
            }
        }
        #expect(LintMessages.text(for: messages[0], languageTag: "de").hasPrefix("Überschrift überspringt"))
    }
}
