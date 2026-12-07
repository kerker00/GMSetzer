import Foundation
import GMSetzer
import Testing
@testable import SetzerAnalysis

private func fixtureData(_ name: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "LintFixtures")))
}

private func readMarkdownlint(_ text: String, format: LintConfigurationFormat = .json) -> LintConfigurationReadResult {
    LintConfigurationReader.read(LintConfigurationSource(origin: ".markdownlint", bytes: Array(text.utf8),
                                                         format: format, profile: .markdownlint))
}

private func codes(_ issues: [LintConfigurationIssue]) -> [String] { issues.map(\.code.rawValue) }

/// The markdownlint rule number of a native rule, from its verified reference.
private func markdownlintNumber(_ id: LintRuleID) -> String? {
    LintRuleCatalog.builtIn.descriptor(for: id)?.references.first { $0.catalogue == "markdownlint" }?.identifier
}

struct MarkdownlintImportTests {
    /// Whole markdownlint configurations, extends chains and inline comments
    /// give the same findings, ranges and severities as the pinned release for
    /// the mapped rules. A documented divergence must still differ, so its
    /// description cannot go stale.
    @Test func configurationsSelectTheSameRulesOptionsAndSeverities() throws {
        let record = try #require(try JSONSerialization.jsonObject(with: fixtureData("markdownlint-reference")) as? [String: Any])
        let configurations = try #require(record["configurations"] as? [[String: Any]])
        let cases = try #require(try JSONSerialization.jsonObject(with: fixtureData("markdownlint-config-cases")) as? [[String: Any]])
        #expect(configurations.count == cases.count)
        var divergences = 0
        for item in configurations {
            let name = try #require(item["name"] as? String)
            let fixture = try #require(cases.first { $0["name"] as? String == name }, "\(name)")
            let source = try #require(fixture["source"] as? String)
            #expect(source == item["source"] as? String, "\(name): reference record is stale")
            // Configurations are JSON text: key order matters to markdownlint.
            // A chain lists the extended file first; each later file extends it.
            let texts = try (fixture["chain"] as? [String]) ?? [#require(fixture["config"] as? String)]
            #expect(texts == ((item["chain"] as? [String]) ?? [item["config"] as? String ?? ""]), "\(name): reference record is stale")
            var layers: [LintConfigurationLayer] = []
            for (index, text) in texts.enumerated() {
                var layer = try #require(readMarkdownlint(text).layer, "\(name)")
                layer.origin = "file\(index)"
                layers.append(layer)
            }
            let compiled = LintConfigurationCompiler.compile(layers)
            var context = LintContext(); context.dialect = .gfm
            let report = try LintAnalyzer.analyze(lintParser().parse(source), context: context, configuration: compiled.configuration)
            let lines = ReferenceLines(report.source)
            var native: [[String]] = []
            for finding in report.findings {
                guard let number = markdownlintNumber(finding.rule), case .source(let range) = finding.diagnostic.location else {
                    Issue.record("\(name): unexpected finding of \(finding.rule)"); continue
                }
                let position = lines.normalise(range, RangeConvention(number)).map(String.init)
                let severity = finding.diagnostic.severity == .error ? "error" : finding.diagnostic.severity == .warning ? "warning" : "other"
                native.append([number, severity] + position)
            }
            var expected: [[String]] = []
            for entry in try #require(item["findings"] as? [Any]) {
                let values = try #require(entry as? [Any])
                expected.append(values.map { "\($0)" })
            }
            // A finding without a reference range is compared by line.
            native = native.map { row in
                expected.contains { $0.count == 3 && Array($0) == Array(row.prefix(3)) } ? Array(row.prefix(3)) : row
            }
            let same = native.sorted { $0.lexicographicallyPrecedes($1) } == expected.sorted { $0.lexicographicallyPrecedes($1) }
            if fixture["divergence"] != nil {
                divergences += 1
                #expect(!same, "\(name): documented divergence no longer differs")
            } else {
                #expect(same, "\(name): native \(native), reference \(expected)")
            }
        }
        #expect(divergences == 4)
    }

    @Test func markdownlintTableMatchesTheRecordedSchema() throws {
        let record = try #require(try JSONSerialization.jsonObject(with: fixtureData("markdownlint-reference")) as? [String: Any])
        let catalogue = try #require(record["catalogue"] as? [String: [String: [String]]])
        #expect(MarkdownlintNames.rules.count == catalogue.count)
        for rule in MarkdownlintNames.rules {
            #expect(catalogue[rule.identifier]?["names"] == rule.names, "\(rule.identifier)")
            #expect(catalogue[rule.identifier]?["tags"] == rule.tags, "\(rule.identifier)")
        }
    }

    @Test func profileVocabularyResolvesOnlyMarkdownlintMeanings() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(catalog.resolve("Single-Trailing-Newline", profile: .markdownlint).rules == [.finalNewline])
        #expect(catalog.resolve("MD043", profile: .markdownlint).status == .unvalidatedAlias)
        #expect(catalog.resolve("required-headings", profile: .markdownlint).status == .unvalidatedAlias)
        let empty = try LintRuleCatalog(rules: [])
        #expect(empty.resolve("MD043", profile: .markdownlint).status == .unavailable)
        // Mapped natively but not accepted as an alias.
        #expect(catalog.resolve("line-length", profile: .markdownlint)
            == LintSelectorResolution(selector: "line-length", rules: [.lineLength], status: .unvalidatedAlias))
        // Only verified markdownlint members, excluding native-only checks.
        #expect(catalog.resolve("whitespace", profile: .markdownlint).rules == [.trailingSpaces, .hardTabs, .multipleBlankLines, .spaceInCodeSpan, .linkTextWhitespace].sorted())
        #expect(catalog.resolve("hr", profile: .markdownlint) == LintSelectorResolution(selector: "hr", rules: [.thematicBreakStyle], status: .tag))
        #expect(catalog.resolve("DEFAULT", profile: .markdownlint).rules.count == AliasAcceptanceTests.mapped.count)
        #expect(catalog.resolve("custom-rule", profile: .markdownlint).status == .unknown)
        #expect(catalog.resolve("gmsetzer.lint.mojibake", profile: .markdownlint).status == .canonical)
        #expect(catalog.resolve("MD043").status == .ambiguous)
        #expect(catalog.resolve("MD013").status == .ambiguous)
    }

    @Test func readerMapsMarkdownlintFiles() throws {
        let root = readMarkdownlint(#"{"default": "warning", "MD009": {"br_spaces": 3, "severity": "error"}, "MD010": false, "headings": {"x": 1}}"#)
        let layer = try #require(root.layer)
        #expect(layer.profile == .markdownlint && layer.directives == .markdownlint && layer.preset == .markdownlint)
        #expect(layer.assignments.map(\.selector) == ["default", "MD009", "MD010", "headings"])
        #expect(layer.assignments[0].setting == LintRuleSetting(enabled: true, severity: .warning))
        // markdownlint's implicit `default: true` becomes an assignment so that it carries its severity.
        #expect(readMarkdownlint(#"{"MD009": true}"#).layer?.assignments.map(\.selector) == ["default", "MD009"])
        #expect(layer.assignments[1].setting == LintRuleSetting(enabled: true, severity: .error,
                                                                options: LintObject([("br_spaces", .integer(3))])!))
        #expect(codes(root.issues) == ["unknown-option"])

        let child = readMarkdownlint(#"{"extends": "base.json", "default": false, "MD009": null}"#)
        #expect(child.extends == ["base.json"] && child.layer?.preset == nil)
        #expect(child.layer?.assignments.map(\.selector) == ["default", "MD009"])
        #expect(readMarkdownlint(#"{"default": false}"#).layer?.preset == LintPreset.none)
        #expect(readMarkdownlint(#"{"extends": null}"#).layer?.preset == .markdownlint)

        let invalid = readMarkdownlint(#"{"MD009": 1, "MD010": "info", "extends": 3, "MD012": {"enabled": "no"}}"#)
        #expect(codes(invalid.issues) == ["invalid-value", "invalid-value", "invalid-value", "invalid-value"])
        #expect(readMarkdownlint("// comment\n{\"MD009\": true,}", format: .jsonc).issues.isEmpty)
        #expect(codes(readMarkdownlint("[]").issues) == ["invalid-value"])
    }

    @Test func importedRulesAreErrorsUnlessASeverityIsGiven() throws {
        func severities(_ text: String) throws -> [LintRuleID: DiagnosticSeverity] {
            let layer = try #require(readMarkdownlint(text).layer)
            let rules = LintConfigurationCompiler.compile([layer]).configuration.effectiveRules(for: nil)
            return Dictionary(uniqueKeysWithValues: rules.map { ($0.id, $0.severity) })
        }
        let implicit = try severities("{}")
        #expect(implicit.count == AliasAcceptanceTests.mapped.count && implicit.values.allSatisfy { $0 == .error })
        let mixed = try severities(#"{"default": "warning", "MD009": true, "links": true, "MD010": {"spaces_per_tab": 2}, "MD047": "warning"}"#)
        #expect(mixed[.trailingSpaces] == .error && mixed[.hardTabs] == .error && mixed[.emptyLink] == .error)
        #expect(mixed[.finalNewline] == .warning && mixed[.headingIncrement] == .warning)
        #expect(try severities(#"{"whitespace": "warning", "MD009": {"br_spaces": 1}}"#)[.trailingSpaces] == .error)
        // Native configuration keeps GMSetzer's default severity.
        let native = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "n", preset: .markdownlint)])
        #expect(native.configuration.effectiveRules(for: nil).allSatisfy { $0.severity == .warning })
    }

    @Test func compilerReportsUnverifiedAndUnknownRules() throws {
        let read = readMarkdownlint(#"{"MD043": true, "required-headings": false, "MD999": true, "MD052": {"shortcut_syntax": true}}"#)
        let compiled = LintConfigurationCompiler.compile([try #require(read.layer)])
        #expect(codes(compiled.issues) == ["unvalidated-alias", "unvalidated-alias", "unknown-rule"])
        #expect(compiled.issues.first?.range.map { Array(read.layer!.assignments[0].selector.utf8).count <= $0.count } == true)
        let reference = try #require(compiled.configuration.effectiveRules(for: nil).first { $0.id == .undefinedReference })
        #expect(reference.options["shortcut_syntax"] == .boolean(true))
        #expect(LintMessages.text(for: compiled.issues[0].message, languageTag: "de").contains("MD043"))
    }

    @Test func yamlFilesMeanTheSameAsJSON() throws {
        let yaml = """
        # markdownlint configuration
        ---
        default: true
        MD009:
          br_spaces: 3   # hard breaks
          strict: false
        no-hard-tabs: false
        MD052: { ignored_labels: [x, "TODO", 'it''s'], shortcut_syntax: yes }
        MD059:
          prohibited_texts:
            - click here
            - "mehr"
        MD012: {maximum: 0x2}
        extends: ~
        ...
        """
        let json = #"{"default": true, "MD009": {"br_spaces": 3, "strict": false}, "no-hard-tabs": false, "MD052": {"ignored_labels": ["x", "TODO", "it's"], "shortcut_syntax": "yes"}, "MD059": {"prohibited_texts": ["click here", "mehr"]}, "MD012": {"maximum": 2}, "extends": null}"#
        let fromYAML = readMarkdownlint(yaml, format: .yamlSubset), fromJSON = readMarkdownlint(json)
        #expect(fromYAML.issues.isEmpty && fromJSON.issues.isEmpty)
        #expect(fromYAML.layer?.assignments.map(\.setting) == fromJSON.layer?.assignments.map(\.setting))
        #expect(fromYAML.layer?.assignments.map(\.selector) == fromJSON.layer?.assignments.map(\.selector))
        #expect(fromYAML.layer?.preset == fromJSON.layer?.preset)
        // Ranges point into the YAML bytes.
        let range = try #require(fromYAML.layer?.assignments.first { $0.selector == "no-hard-tabs" }?.range)
        #expect(String(decoding: Array(yaml.utf8)[range.lowerBound..<range.upperBound], as: UTF8.self) == "no-hard-tabs: false")
    }

    @Test func yamlScalarsSequencesAndBlockScalars() throws {
        func parse(_ text: String) throws -> LintValue {
            var parser = ConfigurationYAML(bytes: Array(text.utf8), maximumDepth: 64)
            return try parser.parse().lintValue
        }
        #expect(try parse("a: [1, -2, +3, 0o17, 1.5, 1e2, .5, null, ~, True, FALSE, plain text, '', \"\\u00e9\\t\"]")
                == .object(LintObject([("a", .array([.integer(1), .integer(-2), .integer(3), .integer(15), .number(1.5),
                    .integer(100), .number(0.5), .null, .null, .boolean(true), .boolean(false), .string("plain text"),
                    .string(""), .string("é\t")]))])!))
        #expect(try parse("- a\n- - b\n  - c\n- key: 1\n  other: x # note\n-\n") == .array([.string("a"),
            .array([.string("b"), .string("c")]), .object(LintObject([("key", .integer(1)), ("other", .string("x"))])!), .null]))
        #expect(try parse("list:\n- a\n- b\nnext: 1\r\n") == .object(LintObject([("list", .array([.string("a"), .string("b")])),
                                                                            ("next", .integer(1))])!))
        #expect(try parse("a: |\n  one\n  two\n\nb: >-\n  folded\n  text\n\n  para\nc: |+\n  keep\n\n") == .object(LintObject([
            ("a", .string("one\ntwo\n")), ("b", .string("folded text\npara")), ("c", .string("keep\n\n"))])!))
        #expect(try parse("url: http://example.invalid/a#b\nkey with spaces: v\n\"quoted: key\": 1") == .object(LintObject([
            ("url", .string("http://example.invalid/a#b")), ("key with spaces", .string("v")), ("quoted: key", .integer(1))])!))
        #expect(try parse("") == .null)
        #expect(try parse("{a: {b: [1, {c: d}]},\n e: f}") == .object(LintObject([
            ("a", .object(LintObject([("b", .array([.integer(1), .object(LintObject([("c", .string("d"))])!)]))])!)),
            ("e", .string("f"))])!))
    }

    @Test func yamlConstructsOutsideTheSubsetAreReported() {
        func failure(_ text: String) -> (String, Int)? {
            var parser = ConfigurationYAML(bytes: Array(text.utf8), maximumDepth: 3)
            do { _ = try parser.parse(); return nil } catch { return (error.code.rawValue, error.offset) }
        }
        for (text, offset) in [("a: &x 1", 3), ("a: *x", 3), ("a: !!str 1", 3), ("<<: {}", 0), ("? a\n: b", 0),
                               ("a: 1\n---\nb: 2", 5), ("%YAML 1.2\n---\na: 1", 0), ("a: one\n  two", 9),
                               ("a: \"open\n  end\"", 3), ("a: |2\n   x", 4), ("a: 1\n...\nb: 2", 9)] {
            #expect(failure(text)?.0 == "unsupported-construct", "\(text.debugDescription)")
            #expect(failure(text)?.1 == offset, "\(text.debugDescription)")
        }
        for text in ["a:\n\tb: 1", "a: [1, 2", "a: 1\n b: 2", "a: .inf"] {
            #expect(failure(text) != nil, "\(text.debugDescription)")
        }
        #expect(failure("a:\n  b:\n    c:\n      d: 1")?.0 == "limit-exceeded")
        var duplicates = ConfigurationYAML(bytes: Array("a: 1\na: 2\nb: {c: 1, c: 2}".utf8), maximumDepth: 8)
        _ = try? duplicates.parse()
        #expect(duplicates.duplicates.map(\.key) == ["a", "c"])
        let read = readMarkdownlint("MD009: &anchor true", format: .yamlSubset)
        #expect(read.layer == nil && codes(read.issues) == ["unsupported-construct"])
        #expect(read.issues.first?.range == SourceRange(7, 8))
        // Native configuration stays JSON/JSONC.
        let native = LintConfigurationReader.read(LintConfigurationSource(origin: "n", bytes: Array("a: 1".utf8), format: .yamlSubset))
        #expect(codes(native.issues) == ["unsupported-construct"])
    }
}
