import GMSetzer
import Testing
@testable import SetzerAnalysis

private func lint(_ bytes: [UInt8], rule: LintRuleID, options: LintObject = .empty) throws -> LintReport {
    let result = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "test", assignments: [
        LintRuleAssignment(selector: rule.rawValue, setting: LintRuleSetting(enabled: true, options: options))])])
    #expect(result.issues.isEmpty)
    return try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: result.configuration)
}

private let ten = LintObject([("line_length", .integer(10))])!

struct LengthRuleTests {
    @Test func visibleCharactersAreGraphemeClusters() {
        func count(_ text: String) -> Int {
            let bytes = Array(text.utf8)
            return RecommendedRule.characterStarts(bytes, SourceRange(0, bytes.count)).count
        }
        #expect(count("") == 0)
        #expect(count("Café") == 4 && count("Cafe\u{301}") == 4)
        #expect(count("👍🏽") == 1 && count("👩‍👩‍👧") == 1 && count("🇩🇪") == 1)
        #expect(count("漢字") == 2 && count("a\tb") == 3)
        // Each maximal invalid subpart is one character; valid neighbours keep theirs.
        let invalid: [UInt8] = [0x61, 0xFF, 0xE2, 0x82, 0x62, 0xC3, 0xA9]
        #expect(RecommendedRule.characterStarts(invalid, SourceRange(0, invalid.count)) == [0, 1, 2, 4, 5])
        let starts = RecommendedRule.characterStarts(Array("ae\u{301}b".utf8), SourceRange(0, 5))
        #expect(starts == [0, 1, 4])
    }

    @Test func findingsCoverTheExcessAndExplainTheCount() throws {
        let report = try lint(Array("Hafenbecké und Kai\n".utf8), rule: .lineLength, options: ten)
        let finding = try #require(report.findings.first)
        #expect(report.findings.count == 1)
        guard case .source(let range) = finding.diagnostic.location else { Issue.record("no range"); return }
        #expect(String(decoding: report.source[range.lowerBound..<range.upperBound], as: UTF8.self) == " und Kai")
        #expect(finding.diagnostic.message.arguments == ["actual": .integer(18), "maximum": .integer(10)])
        #expect(LintMessages.text(for: finding.diagnostic.message, languageTag: "de")
            == "Zeile ist 18 Zeichen lang; erlaubt sind höchstens 10.")
        #expect(finding.fixes.isEmpty)
    }

    @Test func invalidUTF8CountsOneCharacterPerSubpart() throws {
        // Nine valid characters, two invalid bytes, a space and a word: 13 characters.
        let bytes = Array("Harborsou".utf8) + [0xFF, 0xFE] + Array(" x\n".utf8)
        let report = try lint(bytes, rule: .lineLength, options: ten)
        #expect(report.findings.map(\.diagnostic.message.arguments["actual"]) == [.integer(13)])
        guard case .source(let range)? = report.findings.first?.diagnostic.location else { Issue.record("no range"); return }
        #expect(range == SourceRange(10, 13))
    }

    @Test func headingLengthCountsPlainTextAndCoversTheHeading() throws {
        let source = "Intro\n\n## Harbor [sound bay](https://example.com/a/very/long/path) `code`\n"
        let report = try lint(Array(source.utf8), rule: .headingLength, options: LintObject([("maximum", .integer(20))])!)
        let finding = try #require(report.findings.first)
        #expect(finding.diagnostic.message.arguments == ["actual": .integer(21), "maximum": .integer(20)])
        guard case .source(let range) = finding.diagnostic.location else { Issue.record("no range"); return }
        #expect(String(decoding: report.source[range.lowerBound..<range.upperBound], as: UTF8.self)
            == "## Harbor [sound bay](https://example.com/a/very/long/path) `code`")
        #expect(try lint(Array(source.utf8), rule: .headingLength).findings.isEmpty)
    }

    @Test func importedMarkdownlintLengthSettingsAreNotRunYet() throws {
        // The mapping exists, but MD013 is not an accepted alias: native counting differs.
        let read = LintConfigurationReader.read(LintConfigurationSource(origin: ".markdownlint.json",
            bytes: Array(#"{"MD013": {"line_length": 120}}"#.utf8), profile: .markdownlint))
        let compiled = LintConfigurationCompiler.compile([try #require(read.layer)])
        #expect(compiled.issues.map(\.code) == [.unvalidatedAlias])
        #expect(!compiled.configuration.effectiveRules(for: nil).map(\.id).contains(.lineLength))
    }

    @Test func largeDocumentsStayLinear() throws {
        let line = String(repeating: "Harbor Café 中文 [link](https://example.com) ", count: 6) + "\n"
        let source = Array(String(repeating: line, count: 5_000).utf8)
        let lines = try lint(source, rule: .lineLength)
        #expect(lines.completeness == .complete && lines.findings.count == 5_000)
        let headings = Array(String(repeating: "# " + line + "\n", count: 2_500).utf8)
        #expect(try lint(headings, rule: .headingLength).findings.count == 2_500)
    }
}
