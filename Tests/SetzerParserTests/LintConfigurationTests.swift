import GMSetzer
@testable import SetzerAnalysis
import Testing

private let revision = String(repeating: "b", count: 40)
private let verified = LintEquivalence(optionParity: .verified, findingParity: .verified, fixParity: .unverified)

private struct ConfigRule: LintRule {
    let descriptor: LintRuleDescriptor
    var messages: [LintMessageTemplate] { testMessages(for: descriptor) }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {}
}

private func rule(_ name: String, severity: DiagnosticSeverity = .warning, tags: [String] = [],
                  options: [LintOptionDescriptor] = [], extensions: Set<String> = [],
                  references: [LintForeignRuleReference] = []) -> ConfigRule {
    ConfigRule(descriptor: LintRuleDescriptor(id: LintRuleID("gmsetzer.lint." + name)!,
        displayName: DiagnosticMessage("gmsetzer.lint.\(name).name", defaultText: name),
        explanation: DiagnosticMessage("gmsetzer.lint.\(name).explanation", defaultText: name),
        category: .structure, tags: tags, defaultSeverity: severity, options: options,
        requiredExtensions: extensions, references: references))
}

private func option(_ name: String, _ kind: LintOptionKind, _ value: LintValue) -> LintOptionDescriptor {
    LintOptionDescriptor(name: name, kind: kind, defaultValue: value,
                         explanation: DiagnosticMessage("gmsetzer.lint.option.\(name)", defaultText: name))
}

private let catalog: LintRuleCatalog = {
    try! LintRuleCatalog(rules: [
        rule("heading-increment", tags: ["headings"],
             options: [option("maximum", .integer(in: 1...6), .integer(1))],
             references: [LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD001",
                                                   names: ["heading-increment"], revision: revision,
                                                   equivalence: verified)]),
        rule("trailing-spaces", severity: .information,
             options: [option("allowed", .integer(in: 0...4), .integer(0)), option("strict", .boolean, .boolean(false))],
             references: [LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD009",
                                                   names: ["no-trailing-spaces"], revision: revision)]),
        rule("footnote-undefined", extensions: ["footnotes"]),
        rule("heading-style", tags: ["headings"]),
        rule("final-newline"),
    ])
}()

private func id(_ name: String) -> LintRuleID { LintRuleID("gmsetzer.lint." + name)! }

private func summary(_ configuration: LintConfiguration, key: String? = nil) -> [String] {
    configuration.effectiveRules(for: key.flatMap(LintDocumentKey.init(path:))).map {
        $0.id.rawValue.dropFirst("gmsetzer.lint.".count) + ":" + LintConfiguration.severityName($0.severity)
            + ($0.options.isEmpty ? "" : LintValue.object($0.options).canonicalJSON)
    }
}

private func read(_ text: String, format: LintConfigurationFormat = .jsonc, origin: String = "lint.json",
                  limits: LintConfigurationLimits = .init()) -> LintConfigurationReadResult {
    LintConfigurationReader.read(LintConfigurationSource(origin: origin, bytes: Array(text.utf8), format: format),
                                 limits: limits)
}

private func codes(_ issues: [LintConfigurationIssue]) -> [String] { issues.map(\.code.rawValue) }

struct LintConfigurationTests {
    @Test func layersApplyFromOutermostToNearestWithDefaultsFilled() {
        let outer = LintConfigurationLayer(origin: "outer", assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.heading-increment", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "gmsetzer.lint.trailing-spaces",
                               setting: LintRuleSetting(enabled: true, severity: .error,
                                                        options: LintObject([(key: "strict", value: .boolean(true))])!)),
        ])
        let nearest = LintConfigurationLayer(origin: "nearest", assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.heading-increment", setting: LintRuleSetting(enabled: false)),
            LintRuleAssignment(selector: "gmsetzer.lint.trailing-spaces",
                               setting: LintRuleSetting(options: LintObject([(key: "allowed", value: .integer(2))])!)),
        ])
        let result = LintConfigurationCompiler.compile([outer, nearest], catalog: catalog)
        #expect(result.issues.isEmpty)
        #expect(summary(result.configuration) == [#"trailing-spaces:error{"allowed":2,"strict":true}"#])
        let rule = result.configuration.effectiveRules(for: nil)[0]
        #expect(rule.origins.map(\.layer) == ["outer", "nearest"])
        // Compiling the same layers again gives the same identity.
        #expect(LintConfigurationCompiler.compile([outer, nearest], catalog: catalog).configuration.identity
                == result.configuration.identity)
        #expect(result.configuration.identity
                == #"lint-v1|gmsetzer.lint.trailing-spaces:error:{"allowed":2,"strict":true}"#)
    }

    @Test func presetsResetAndEnableTheirKnownMembers() {
        let recommended = LintConfigurationCompiler.compile([
            LintConfigurationLayer(origin: "a", assignments: [
                LintRuleAssignment(selector: "gmsetzer.lint.final-newline", setting: LintRuleSetting(enabled: true))]),
            LintConfigurationLayer(origin: "b", preset: .recommended),
        ], catalog: catalog)
        #expect(recommended.issues.isEmpty)
        #expect(summary(recommended.configuration) == ["footnote-undefined:warning", "heading-increment:warning{\"maximum\":1}",
                                                       "trailing-spaces:information{\"allowed\":0,\"strict\":false}"])
        let consistent = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "c", preset: .consistent)],
                                                           catalog: catalog)
        #expect(summary(consistent.configuration).count == 5)
        let markdownlint = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "m", preset: .markdownlint)],
                                                             catalog: catalog)
        // The unverified MD009 mapping must not run through a foreign preset.
        #expect(markdownlint.configuration.effectiveRules(for: nil).map(\.id) == [id("heading-increment")])
        let none = LintConfigurationCompiler.compile([
            LintConfigurationLayer(origin: "a", preset: .consistent), LintConfigurationLayer(origin: "b", preset: LintPreset.none),
        ], catalog: catalog)
        #expect(summary(none.configuration).isEmpty)
        let unknown = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "x", preset: LintPreset(rawValue: "strict"))],
                                                        catalog: catalog)
        #expect(codes(unknown.issues) == ["unknown-preset"])
        #expect(unknown.configuration.identity == "lint-v1|")
    }

    @Test func presetMembersNeedingAbsentExtensionsDoNotApplySilently() throws {
        let configuration = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "p", preset: .recommended)],
                                                              catalog: catalog).configuration
        #expect(configuration.identity.contains("gmsetzer.lint.footnote-undefined:warning:{}:if-extensions"))
        let document = MarkdownParser().parse("# A\n")
        let report = try LintAnalyzer.analyze(document, configuration: configuration, catalog: catalog)
        #expect(report.skippedRules.isEmpty)
        #expect(report.completeness == .complete)
        // Enabled explicitly, the same rule is reported as skipped.
        let explicit = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "p", preset: .recommended, assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.footnote-undefined", setting: LintRuleSetting(enabled: true))])],
            catalog: catalog).configuration
        #expect(!explicit.identity.contains(":if-extensions"))
        let skipped = try LintAnalyzer.analyze(document, configuration: explicit, catalog: catalog).skippedRules
        #expect(skipped.map(\.rule) == [id("footnote-undefined")])
        #expect(skipped.map(\.reason) == [.missingExtension])
    }

    @Test func selectorsAndOptionsAreValidatedAndDroppedWhenInvalid() {
        let assignments = [
            ("headings", LintRuleSetting(enabled: true)),
            ("markdownlint/MD001", LintRuleSetting(severity: .error)),
            ("markdownlint/MD009", LintRuleSetting(enabled: true)),
            ("MD001", LintRuleSetting(enabled: true)),
            ("gmsetzer.lint.nothing", LintRuleSetting(enabled: true)),
            ("gmsetzer.lint.heading-increment", LintRuleSetting(options: LintObject([
                (key: "maximum", value: .integer(9)), (key: "colour", value: .string("red"))])!)),
        ].map { LintRuleAssignment(selector: $0.0, setting: $0.1, range: SourceRange(0, 1)) }
        let result = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "o", assignments: assignments)],
                                                       catalog: catalog)
        #expect(codes(result.issues) == ["unvalidated-alias", "ambiguous-selector", "unknown-rule",
                                         "invalid-value", "unknown-option"])
        #expect(result.issues.allSatisfy { $0.origin == "o" && $0.range == SourceRange(0, 1) })
        #expect(result.issues[1].message.defaultText.contains("markdownlint/MD001"))
        #expect(summary(result.configuration) == ["heading-increment:error{\"maximum\":1}", "heading-style:warning"])
        // In the markdownlint profile a bare name resolves case-insensitively,
        // and an enabled rule without a severity is an error, as in markdownlint.
        let imported = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "i", profile: .markdownlint, assignments: [
            LintRuleAssignment(selector: "md001", setting: LintRuleSetting(enabled: true))])], catalog: catalog)
        #expect(imported.issues.isEmpty)
        #expect(summary(imported.configuration) == ["heading-increment:error{\"maximum\":1}"])
    }

    @Test func pathOverridesApplyOnlyToMatchingKeys() {
        let layer = LintConfigurationLayer(origin: "o", assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.final-newline", setting: LintRuleSetting(enabled: true)),
        ], pathOverrides: [
            LintPathOverride(patterns: ["docs/**/*.md", "/abs", "a/../b", ""], assignments: [
                LintRuleAssignment(selector: "gmsetzer.lint.final-newline", setting: LintRuleSetting(severity: .error)),
            ]),
            LintPathOverride(patterns: ["CHANGELOG.?d"], assignments: [
                LintRuleAssignment(selector: "gmsetzer.lint.final-newline", setting: LintRuleSetting(enabled: false)),
            ]),
            LintPathOverride(patterns: ["\\bad"], assignments: [
                LintRuleAssignment(selector: "gmsetzer.lint.heading-style", setting: LintRuleSetting(enabled: true)),
            ]),
        ])
        let result = LintConfigurationCompiler.compile([layer], catalog: catalog)
        #expect(codes(result.issues) == ["invalid-value", "invalid-value", "invalid-value", "invalid-value"])
        let configuration = result.configuration
        #expect(summary(configuration) == ["final-newline:warning"])
        #expect(summary(configuration, key: "docs/guide.md") == ["final-newline:error"])
        #expect(summary(configuration, key: "docs/a/b/guide.md") == ["final-newline:error"])
        #expect(summary(configuration, key: "docs/guide.txt") == ["final-newline:warning"])
        #expect(summary(configuration, key: "notes/docs/guide.md") == ["final-newline:warning"])
        #expect(summary(configuration, key: "CHANGELOG.md").isEmpty)
        #expect(summary(configuration, key: "changelog.md") == ["final-newline:warning"])
        #expect(configuration.identity.contains("|steps:"))
        #expect(configuration.identity.contains(#"["docs/**/*.md"]"#))
    }

    @Test func globSubsetMatchesWholeSegments() {
        let cases: [(String, String, Bool)] = [
            ("**", "a/b/c.md", true), ("**/*.md", "c.md", true), ("a/**", "a", true), ("a/**/b", "a/b", true),
            ("a/**/b", "a/x/y/b", true), ("*.md", "a/b.md", false), ("a*", "abc", true), ("a?c", "abc", true),
            ("a?c", "ac", false), ("*b*", "abc", true), ("a/*", "a/b/c", false), ("A.md", "a.md", false),
        ]
        for (pattern, key, expected) in cases {
            #expect(LintConfiguration.matches(pattern: pattern, key: key) == expected, "\(pattern) \(key)")
        }
        for invalid in ["", "/a", "a//b", "./a", "a/..", "a\\b", "a**", "**b"] {
            #expect(!LintConfiguration.isValidPattern(invalid), "\(invalid)")
        }
    }

    @Test func pathGlobsKeepExactUnicodeSpellingAndConsumeScalars() {
        let cases: [(String, String, Bool)] = [
            ("Über/*.md", "U\u{308}ber/a.md", false), ("U\u{308}ber/*.md", "Über/a.md", false),
            ("Über/*.md", "Über/a.md", true), ("U\u{308}ber/*.md", "U\u{308}ber/a.md", true),
            ("Über/*.md", "über/a.md", false), ("?.md", "é.md", true), ("?.md", "e\u{301}.md", false),
            ("??.md", "e\u{301}.md", true), ("?.md", "🧭.md", true), ("?.md", "🇩🇪.md", false),
            ("??.md", "🇩🇪.md", true), ("e*.md", "é.md", false), ("e*.md", "e\u{301}.md", true),
            ("?\u{301}.md", "e\u{301}.md", true), ("*\u{301}.md", "e\u{301}.md", true),
            ("*\u{301}.md", "é.md", false), ("docs/*", "docs/\u{301}map.md", true),
            ("docs/?map.md", "docs/\u{301}map.md", true), ("**/map.md", "docs/\u{301}/map.md", true),
            ("a/*", "a/b/\u{301}c", false), ("a/?", "a/\u{301}", true),
        ]
        for (pattern, path, expected) in cases {
            #expect(LintConfiguration.isValidPattern(pattern))
            #expect(LintConfiguration.matches(pattern: pattern, key: path) == expected,
                    "\(pattern.debugDescription) / \(path.debugDescription)")
        }
        for invalid in ["/\u{301}a", "a//\u{301}b", "./\u{301}a", "../\u{301}a", "a**\u{301}"] {
            #expect(!LintConfiguration.isValidPattern(invalid), "\(invalid.debugDescription)")
        }
    }

    @Test func pathOverridesUseTheSameUnicodeIdentityAsDocumentKeys() throws {
        let composed = try #require(LintDocumentKey(path: "Über/map.md"))
        let decomposed = try #require(LintDocumentKey(path: "U\u{308}ber/map.md"))
        #expect(composed != decomposed)
        var configurations: [LintConfiguration] = []
        var overrides: [LintPathOverride] = []
        var layers: [LintConfigurationLayer] = []
        for (pattern, matching, other) in [("Über/*.md", composed, decomposed), ("U\u{308}ber/*.md", decomposed, composed)] {
            let override = LintPathOverride(patterns: [pattern], assignments: [
                .init(selector: "gmsetzer.lint.final-newline", setting: .init(enabled: true))
            ])
            let layer = LintConfigurationLayer(origin: "host", pathOverrides: [override])
            overrides.append(override); layers.append(layer)
            let result = LintConfigurationCompiler.compile([layer])
            #expect(result.issues.isEmpty)
            #expect(result.configuration.effectiveRules(for: matching).map(\.id) == [.finalNewline])
            #expect(result.configuration.effectiveRules(for: other).isEmpty)
            configurations.append(result.configuration)
        }
        #expect(Set(configurations).count == 2)
        #expect(Set(overrides).count == 2 && Set(layers).count == 2)
        var copy = try #require(overrides.first)
        #expect(Set([copy, overrides[0]]).count == 1)
        copy.range = SourceRange(1, 2)
        #expect(copy != overrides[0])
        copy = overrides[0]; copy.assignments = []
        #expect(copy != overrides[0])
        copy = overrides[0]; copy.patterns.append("*.txt")
        #expect(copy != overrides[0])
        #expect(!configurations[0].identity.utf8.elementsEqual(configurations[1].identity.utf8))
    }

    @Test func extendsGraphReportsMissingOriginsOrderAndCycles() {
        let layers = ["base", "team", "project"].map { LintConfigurationLayer(origin: $0) }
        let fine = LintConfigurationCompiler.compile(layers, graph: ["project": ["team"], "team": ["base"]], catalog: catalog)
        #expect(fine.issues.isEmpty)
        let broken = LintConfigurationCompiler.compile(layers, graph: [
            "base": ["project"], "project": ["team", "shared"], "team": ["base"],
        ], catalog: catalog)
        #expect(codes(broken.issues) == ["layer-order", "missing-origin", "cycle"])
        #expect(broken.issues.map(\.message.defaultText)[1] == "Extended configuration “shared” was not supplied.")
        let limited = LintConfigurationCompiler.compile(layers, catalog: catalog, limits: {
            var limits = LintConfigurationLimits()
            limits.maximumLayers = 2
            return limits
        }())
        #expect(codes(limited.issues) == ["limit-exceeded"])
        #expect(limited.issues[0].origin == "project")
    }

    @Test func directivePolicyComesFromTheNearestLayerThatSetsIt() {
        let result = LintConfigurationCompiler.compile([
            LintConfigurationLayer(origin: "a", directives: .disabled),
            LintConfigurationLayer(origin: "b"),
            LintConfigurationLayer(origin: "c", directives: LintDirectivePolicy(rawValue: "loose")),
        ], catalog: catalog)
        #expect(result.configuration.directives == .disabled)
        #expect(codes(result.issues) == ["invalid-value"])
        #expect(result.configuration.identity == "lint-v1||directives:disabled")
        #expect(LintConfiguration.off.directives == .native)
    }

    @Test func readerMapsTheNativeSchema() throws {
        let text = """
            \u{FEFF}{
              // Shared settings
              "$schema": "https://example.invalid/schema.json",
              "extends": ["../base.json", "team.json"],
              "preset": "recommended",
              "directives": "markdownlint",
              "rules": {
                "headings": "error",
                "gmsetzer.lint.final-newline": true,
                "gmsetzer.lint.trailing-spaces": { "severity": "warning", "options": { "allowed": 2, }, },
                "gmsetzer.lint.footnote-undefined": "off",
              },
              /* Generated docs are relaxed. */
              "overrides": [ { "files": "docs/**", "rules": { "gmsetzer.lint.final-newline": false } } ],
            }
            """
        let result = read(text)
        #expect(result.issues.isEmpty)
        #expect(result.extends == ["../base.json", "team.json"])
        let layer = try #require(result.layer)
        #expect(layer.origin == "lint.json")
        #expect(layer.preset == .recommended)
        #expect(layer.directives == .markdownlint)
        #expect(layer.assignments.map(\.selector) == ["headings", "gmsetzer.lint.final-newline",
                                                       "gmsetzer.lint.trailing-spaces", "gmsetzer.lint.footnote-undefined"])
        #expect(layer.assignments[0].setting == LintRuleSetting(enabled: true, severity: .error))
        #expect(layer.assignments[2].setting.options["allowed"] == .integer(2))
        let bytes = Array(text.utf8)
        let range = try #require(layer.assignments[1].range)
        #expect(String(decoding: bytes[range.lowerBound..<range.upperBound], as: UTF8.self)
                == "\"gmsetzer.lint.final-newline\": true")
        #expect(layer.pathOverrides.map(\.patterns) == [["docs/**"]])

        let compiled = LintConfigurationCompiler.compile([layer], catalog: catalog)
        #expect(compiled.issues.isEmpty)
        #expect(summary(compiled.configuration) == ["final-newline:warning", "heading-increment:error{\"maximum\":1}",
            "heading-style:error", "trailing-spaces:warning{\"allowed\":2,\"strict\":false}"])
        #expect(summary(compiled.configuration, key: "docs/a.md").count == 3)
        #expect(compiled.configuration.directives == .markdownlint)
    }

    @Test func readerReportsSchemaProblemsWithRanges() throws {
        let text = #"{"rules": {"a": 3, "b": "loud", "c": {"enabled": "yes", "level": 1}}, "colour": 1, "rules": {},"#
            + #" "overrides": [{"rules": {}}, 4, {"files": [], "extra": 1}], "extends": 5, "preset": 1, "directives": []}"#
        let result = read(text, format: .json)
        let layer = try #require(result.layer)
        #expect(codes(result.issues) == ["duplicate-key", "invalid-value", "invalid-value", "invalid-value", "unknown-key",
                                         "unknown-key", "invalid-value", "invalid-value", "unknown-key", "invalid-value",
                                         "invalid-value", "invalid-value", "invalid-value"])
        let bytes = Array(text.utf8)
        func excerpt(_ issue: LintConfigurationIssue) -> String {
            guard let range = issue.range else { return "" }
            return String(decoding: bytes[range.lowerBound..<range.upperBound], as: UTF8.self)
        }
        #expect(excerpt(result.issues[0]) == "\"rules\"")
        #expect(excerpt(result.issues[1]) == "3")
        #expect(excerpt(result.issues[2]) == "\"loud\"")
        #expect(excerpt(result.issues[5]) == "\"colour\"")
        #expect(layer.assignments.map(\.selector) == ["c"])
        #expect(layer.pathOverrides.isEmpty)
        #expect(result.extends.isEmpty)
    }

    @Test func readerRejectsSyntaxErrorsAndLimits() {
        let invalid = [
            "", "{", "{\"a\" 1}", "{\"a\":1,}", "[1,]", "{a:1}", "// c\n{}", "{\"a\":01}", "{\"a\":1.}", "{\"a\":-}",
            "{\"a\":\"\\x\"}", "{\"a\":\"\\ud800\"}", "{\"a\":\"\u{1}\"}", "{\"a\":tru}", "{} {}", "{\"a\":\"open}",
        ]
        for text in invalid {
            let result = read(text, format: .json)
            #expect(result.layer == nil, "\(text)")
            #expect(codes(result.issues) == ["invalid-syntax"], "\(text)")
        }
        #expect(codes(read("{/* open", format: .jsonc).issues) == ["invalid-syntax"])
        #expect(codes(read("{\"a\":1e999}", format: .json).issues) == ["invalid-value"])
        let invalidUTF8 = LintConfigurationReader.read(LintConfigurationSource(origin: "x",
            bytes: [0x7B, 0x22, 0xFF, 0x22, 0x3A, 0x31, 0x7D]))
        #expect(codes(invalidUTF8.issues) == ["invalid-syntax"])
        #expect(invalidUTF8.issues[0].range == SourceRange(1, 2))

        var limits = LintConfigurationLimits()
        limits.maximumDepth = 3
        #expect(codes(read(#"{"rules": {"x": {"enabled": true}}}"#, limits: limits).issues) == [])
        #expect(codes(read(#"{"rules": {"x": {"options": {}}}}"#, limits: limits).issues) == ["limit-exceeded"])
        limits.maximumBytes = 4
        #expect(codes(read("{  }", limits: limits).issues) == [])
        #expect(codes(read("{   }", limits: limits).issues) == ["limit-exceeded"])
        let deep = String(repeating: "[", count: 100_000)
        #expect(codes(read(deep).issues) == ["limit-exceeded"])
    }

    @Test func readerDecodesStringsAndNumbersExactly() throws {
        let text = #"{"rules": {"x": {"options": {"s": "a\"\\\/\b\f\n\r\t\u00e9\ud83d\ude00", "i": -12, "z": -0,"#
            + #" "e": 2E3, "d": 0.5, "big": 123456789012345678901234567890, "n": null, "l": [true, false]}}}}"#
        let layer = try #require(read(text, format: .json).layer)
        let options = layer.assignments[0].setting.options
        #expect(options["s"] == .string("a\"\\/\u{8}\u{C}\n\r\té😀"))
        #expect(options["i"] == .integer(-12))
        #expect(options["z"] == .integer(0))
        #expect(options["e"] == .integer(2000))
        #expect(options["d"] == .number(0.5))
        #expect(options["big"] == .number(1.2345678901234568e29))
        #expect(options["n"] == .null)
        #expect(options["l"] == .array([.boolean(true), .boolean(false)]))
    }

    @Test func otherFormatsAndProfilesAreReportedAsUnsupported() {
        // YAML is read only for markdownlint files; native files stay JSON/JSONC.
        let yaml = read("preset: recommended\n", format: .yamlSubset)
        #expect(yaml.layer == nil)
        #expect(codes(yaml.issues) == ["unsupported-construct"])
        let markdownlint = LintConfigurationReader.read(LintConfigurationSource(origin: ".markdownlint.json",
            bytes: Array("{}".utf8), profile: .markdownlint))
        #expect(markdownlint.issues.isEmpty && markdownlint.layer?.preset == .markdownlint)
        let other = LintConfigurationReader.read(LintConfigurationSource(origin: "o", bytes: Array("{}".utf8),
            profile: LintImportProfile(rawValue: "remark")))
        #expect(codes(other.issues) == ["unsupported-construct"])
        #expect(codes(read("[]", format: .json).issues) == ["invalid-value"])
    }

    @Test func configurationIssuesHaveEnglishAndGermanText() throws {
        let codes: [LintConfigurationIssueCode] = [.invalidSyntax, .unknownKey, .unknownRule, .unknownOption, .unknownPreset,
            .invalidValue, .duplicateKey, .ambiguousSelector, .unvalidatedAlias, .cycle, .missingOrigin, .layerOrder,
            .unsupportedConstruct, .limitExceeded, .unavailableRule]
        #expect(LintMessages.configurationTemplates.count == codes.count)
        for code in codes {
            let issue = LintConfigurationIssue(code, origin: "o", range: nil, subject: "S")
            #expect(issue.message.key == "gmsetzer.lint.configuration." + code.rawValue)
            #expect(issue.message.defaultText.contains("S"))
            #expect(LintMessages.text(for: issue.message, languageTag: "en") == issue.message.defaultText)
            let german = LintMessages.text(for: issue.message, languageTag: "de")
            #expect(german.contains("S") && german != issue.message.defaultText, "\(code.rawValue)")
        }
        for template in LintMessages.configurationTemplates {
            #expect(LintMessageTemplate.placeholders(in: template.english) == ["subject"])
            #expect(LintMessageTemplate.placeholders(in: template.german) == ["subject"])
        }
    }
}
