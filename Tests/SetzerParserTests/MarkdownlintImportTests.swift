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
    @Test(arguments: [LintConfigurationFormat.json, .jsonc])
    func duplicateJSONImportKeysUseLastValuesAtTheirOriginalPosition(_ format: LintConfigurationFormat) throws {
        let source = #"{"default":true,"MD013":false,"MD009":true,"MD013":{"line_length":72,"line_length":96},"default":false,"extends":"old.json","extends":"new.json"}"#
        let result = readMarkdownlint(source, format: format)
        let layer = try #require(result.layer)
        #expect(result.extends == ["new.json"])
        #expect(layer.assignments.map(\.selector) == ["default", "MD013", "MD009"])
        #expect(layer.assignments[0].setting.enabled == false)
        #expect(layer.assignments[1].setting.options["line_length"] == .integer(96))
        #expect(result.issues.map(\.code) == Array(repeating: .duplicateKey, count: 4))
        for (issue, key) in zip(result.issues, ["line_length", "MD013", "default", "extends"]) {
            let range = try #require(issue.range)
            let spelling = "\"" + key + "\""
            #expect(String(decoding: Array(source.utf8)[range.lowerBound..<range.upperBound], as: UTF8.self) == spelling)
            let occurrence = try #require(source.range(of: spelling, options: .backwards))
            #expect(range.lowerBound == source[..<occurrence.lowerBound].utf8.count)
        }
        let range = try #require(layer.assignments[1].range)
        #expect(String(decoding: Array(source.utf8)[range.lowerBound..<range.upperBound], as: UTF8.self)
            == #""MD013":{"line_length":72,"line_length":96}"#)
        let compiled = LintConfigurationCompiler.compile([layer])
        #expect(compiled.issues.isEmpty)
        #expect(compiled.configuration.effectiveRules(for: nil).first { $0.id == .lineLength }?.options["line_length"] == .integer(96))
    }

    @Test(arguments: [LintConfigurationFormat.json, .jsonc])
    func duplicateJSONImportObjectsAreReplacedRatherThanMerged(_ format: LintConfigurationFormat) throws {
        let result = readMarkdownlint(#"{"default":false,"MD013":{"line_length":72,"tables":false},"MD013":{"line_length":96}}"#, format: format)
        let layer = try #require(result.layer)
        #expect(result.issues.map(\.code) == [.duplicateKey])
        #expect(layer.assignments.count == 1)
        #expect(layer.assignments[0].setting.options == LintObject([("line_length", .integer(96))]))
    }

    @Test(arguments: [LintConfigurationFormat.json, .jsonc])
    func nativeDuplicateJSONKeysKeepFirstValues(_ format: LintConfigurationFormat) throws {
        let source = #"{"preset":"none","rules":{"gmsetzer.lint.line-length":{"enabled":true,"enabled":false,"options":{"maximum":72,"maximum":96}}},"rules":{}}"#
        let result = LintConfigurationReader.read(LintConfigurationSource(origin: "native", bytes: Array(source.utf8), format: format))
        let layer = try #require(result.layer)
        #expect(result.issues.map(\.code) == [.duplicateKey, .duplicateKey, .duplicateKey])
        #expect(layer.assignments.count == 1)
        #expect(layer.assignments[0].setting.enabled == true)
        #expect(layer.assignments[0].setting.options["maximum"] == .integer(72))
    }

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
        #expect(catalog.resolve("MD043", profile: .markdownlint).status == .alias)
        #expect(catalog.resolve("required-headings", profile: .markdownlint).status == .alias)
        let empty = try LintRuleCatalog(rules: [])
        #expect(empty.resolve("MD043", profile: .markdownlint).status == .unavailable)
        // The foreign selector chooses the separate compatibility profile.
        #expect(catalog.resolve("line-length", profile: .markdownlint)
            == LintSelectorResolution(selector: "line-length", rules: [.lineLength], status: .alias))
        // Only verified markdownlint members, excluding native-only checks.
        #expect(catalog.resolve("whitespace", profile: .markdownlint).rules == [.trailingSpaces, .hardTabs, .multipleBlankLines, .spaceInCodeSpan, .linkTextWhitespace, .spaceInEmphasis, .blockquoteIndentation, .blankLineInBlockquote, .listMarkerSpace].sorted())
        #expect(catalog.resolve("hr", profile: .markdownlint) == LintSelectorResolution(selector: "hr", rules: [.thematicBreakStyle], status: .tag))
        #expect(catalog.resolve("DEFAULT", profile: .markdownlint).rules.count == 53)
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
        #expect(implicit.count == 53 && implicit.values.allSatisfy { $0 == .error })
        let mixed = try severities(#"{"default": "warning", "MD009": true, "links": true, "MD010": {"spaces_per_tab": 2}, "MD047": "warning"}"#)
        #expect(mixed[.trailingSpaces] == .error && mixed[.hardTabs] == .error && mixed[.emptyLink] == .error)
        #expect(mixed[.finalNewline] == .warning && mixed[.headingIncrement] == .warning)
        #expect(try severities(#"{"whitespace": "warning", "MD009": {"br_spaces": 1}}"#)[.trailingSpaces] == .error)
        // Native configuration keeps GMSetzer's default severity.
        let native = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "n", preset: .recommended)])
        #expect(native.configuration.effectiveRules(for: nil).allSatisfy { $0.severity == .warning })
    }

    @Test func compilerAcceptsProfileRulesAndReportsUnknownRules() throws {
        let read = readMarkdownlint(#"{"MD043": true, "required-headings": false, "MD999": true, "MD052": {"shortcut_syntax": true}}"#)
        let compiled = LintConfigurationCompiler.compile([try #require(read.layer)])
        #expect(codes(compiled.issues) == ["unknown-rule"])
        #expect(compiled.issues.first?.range != nil && compiled.issues.first?.selector == "MD999")
        let reference = try #require(compiled.configuration.effectiveRules(for: nil).first { $0.id == .undefinedReference })
        #expect(reference.options["shortcut_syntax"] == .boolean(true))
        #expect(LintMessages.text(for: compiled.issues[0].message, languageTag: "de").contains("MD999"))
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

    @Test(arguments: ["\t", " \t", "\t \t"])
    func yamlMappingSeparatorTabsKeepTypesAndRanges(_ separator: String) throws {
        let source = "\u{FEFF}enabled:\(separator)false\t# disabled\r\nquoted:\(separator)'Harbor\tBay'\t# content\r\nempty:\(separator)# empty\r\n"
        for preserve in [false, true] {
            var parser = ConfigurationYAML(bytes: Array(source.utf8), maximumDepth: 64, preserveMembers: preserve)
            let root = try parser.parse()
            #expect(root.lintValue == .object(LintObject([("enabled", .boolean(false)), ("quoted", .string("Harbor\tBay")), ("empty", .null)])!))
            guard case .object(let members) = root.value else { Issue.record("Expected mapping"); return }
            let enabled = try #require(members.first { $0.key == "enabled" }?.node)
            let quoted = try #require(members.first { $0.key == "quoted" }?.node)
            let bytes = Array(source.utf8)
            #expect(bytes[enabled.range.lowerBound..<enabled.range.upperBound].elementsEqual("false".utf8))
            #expect(bytes[quoted.range.lowerBound..<quoted.range.upperBound].elementsEqual("'Harbor\tBay'".utf8))
        }
    }

    @Test(arguments: ["\t", " \t", "\t \t"])
    func yamlSequenceSeparatorTabsKeepScalarAndFlowValues(_ separator: String) throws {
        let source = "-\(separator)Harbor\n-\(separator)'Bay\tMap'\t# content\n-\(separator)false\n-\(separator)-2\n-\(separator)[Café, Bay]\n-\(separator){flag:\ttrue}\n-\(separator)|-\n  body\n"
        for preserve in [false, true] {
            var parser = ConfigurationYAML(bytes: Array(source.utf8), maximumDepth: 64, preserveMembers: preserve)
            #expect(try parser.parse().lintValue == .array([.string("Harbor"), .string("Bay\tMap"), .boolean(false), .integer(-2),
                .array([.string("Café"), .string("Bay")]), .object(LintObject([("flag", .boolean(true))])!), .string("body")]))
        }
    }

    @Test func yamlTabsCannotSupplyLeadingOrCompactBlockIndentation() {
        for source in ["\tMD013: false\n", "  \tMD013: false\n", "MD044:\n\tnames: []\n",
                       "-\tflag: true\n  other: false\n", "- \t- Harbor\n", "-\t'flag': true\n"] {
            for preserve in [false, true] {
                var parser = ConfigurationYAML(bytes: Array(source.utf8), maximumDepth: 64, preserveMembers: preserve)
                do { _ = try parser.parse(); Issue.record("Accepted tab indentation: \(source.debugDescription)") }
                catch {
                    #expect(error.code == .invalidSyntax)
                    #expect(error.subject == "tab in indentation")
                }
            }
        }
    }

    @Test func markdownlintYAMLTabSeparatorsMatchJSONSettings() throws {
        let source = "default:\tfalse\nMD013:\tfalse\t# disabled\nMD044:\n  names:\n    -\tHarbor\n    - \t'Bay\tMap'\t# content\n"
        let yaml = readMarkdownlint(source, format: .yamlSubset)
        let json = readMarkdownlint(#"{"default": false, "MD013": false, "MD044": {"names": ["Harbor", "Bay\tMap"]}}"#)
        #expect(yaml.issues.isEmpty)
        let fromYAML = LintConfigurationCompiler.compile([try #require(yaml.layer)])
        let fromJSON = LintConfigurationCompiler.compile([try #require(json.layer)])
        #expect(fromYAML.issues.isEmpty && fromJSON.issues.isEmpty)
        #expect(fromYAML.configuration.identity == fromJSON.configuration.identity)
        #expect(fromYAML.configuration.effectiveRules(for: nil).map(\.id) == [.properNames])
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func ordinaryFoldedYAMLStillSupportsChompingAndByteRanges(_ ending: String) throws {
        for (indicator, expected) in [(">", "Harbor Bay\n"), (">-", "Harbor Bay"), (">+", "Harbor Bay\n\n")] {
            let source = ["\u{FEFF}value: " + indicator, "  Harbor", "  Bay", "", "next: true", ""].joined(separator: ending)
            for preserve in [false, true] {
                var parser = ConfigurationYAML(bytes: Array(source.utf8), maximumDepth: 64, preserveMembers: preserve)
                let root = try parser.parse()
                #expect(root.lintValue == .object(LintObject([("value", .string(expected)), ("next", .boolean(true))])!))
                guard case .object(let members) = root.value else { Issue.record("Expected mapping"); return }
                let value = try #require(members.first { $0.key == "value" }?.node)
                #expect(value.range.lowerBound == Array(source.utf8).firstIndex(of: UInt8(ascii: ">")))
            }
        }
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func moreIndentedFoldedYAMLIsExplicitlyUnsupportedInBothReaderModes(_ ending: String) {
        for indicator in [">", ">-", ">+"] {
            for middle in ["    Map", "    ", "    # literal content"] {
                for header in ["\u{FEFF}value: " + indicator, "- " + indicator] {
                    let source = [header, "  Harbor", middle, "  Bay", ""].joined(separator: ending)
                    for preserve in [false, true] {
                        var parser = ConfigurationYAML(bytes: Array(source.utf8), maximumDepth: 64, preserveMembers: preserve)
                        do { _ = try parser.parse(); Issue.record("Accepted unsupported folded content: \(source.debugDescription)") }
                        catch {
                            #expect(error.code == .unsupportedConstruct)
                            #expect(error.offset == Array(source.utf8).firstIndex(of: UInt8(ascii: ">")))
                        }
                    }
                }
            }
        }
    }

    @Test func literalYAMLRetainsMoreIndentedContent() throws {
        for preserve in [false, true] {
            var mapping = ConfigurationYAML(bytes: Array("value: |-\n  Harbor\n    Map\n  Bay\n".utf8), maximumDepth: 64, preserveMembers: preserve)
            #expect(try mapping.parse().lintValue == .object(LintObject([("value", .string("Harbor\n  Map\nBay"))])!))
            var sequence = ConfigurationYAML(bytes: Array("- |-\n  Harbor\n    Map\n".utf8), maximumDepth: 64, preserveMembers: preserve)
            #expect(try sequence.parse().lintValue == .array([.string("Harbor\n  Map")]))
        }
    }

    @Test func markdownlintYAMLDeclinesUnsupportedFoldingInsteadOfChangingRegexes() throws {
        let source = "default: false\nMD051:\n  ignored_pattern: >-\n    Harbor\n    Bay\n"
        let supported = readMarkdownlint(source, format: .yamlSubset)
        #expect(supported.issues.isEmpty)
        let compiled = LintConfigurationCompiler.compile([try #require(supported.layer)])
        #expect(compiled.issues.isEmpty)
        #expect(compiled.configuration.effectiveRules(for: nil).first { $0.id == .linkFragments }?.options["ignored_pattern"] == .string("Harbor Bay"))
        let unsupported = readMarkdownlint(source.replacingOccurrences(of: "    Bay", with: "      Bay"), format: .yamlSubset)
        #expect(unsupported.layer == nil)
        #expect(unsupported.issues.map(\.code) == [.unsupportedConstruct])
        let offset = try #require(Array(source.utf8).firstIndex(of: UInt8(ascii: ">")))
        #expect(unsupported.issues.first?.range == SourceRange(offset, offset + 1))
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
