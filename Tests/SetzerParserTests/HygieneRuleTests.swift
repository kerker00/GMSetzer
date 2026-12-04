import GMSetzer
import Testing
@testable import SetzerAnalysis

private func lintBytes(_ bytes: [UInt8], rule: LintRuleID) throws -> LintReport {
    let config = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "fixture", assignments: [
        LintRuleAssignment(selector: rule.rawValue, setting: LintRuleSetting(enabled: true))])]).configuration
    return try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: config)
}

private func ranges(_ report: LintReport) -> [SourceRange] {
    report.findings.compactMap { if case .source(let range) = $0.diagnostic.location { range } else { nil } }
}

struct HygieneRuleTests {
    @Test func invalidUTF8ReportsMaximalSubpartsWithoutFixes() throws {
        // Lone continuation, truncated three-byte lead, overlong lead, surrogate, valid é.
        let bytes: [UInt8] = [0x61, 0x80, 0x62, 0xE2, 0x82, 0x63, 0xC0, 0xAF, 0xED, 0xA0, 0x80, 0xC3, 0xA9, 0x0A]
        let report = try lintBytes(bytes, rule: .invalidUTF8)
        #expect(ranges(report) == [SourceRange(1, 2), SourceRange(3, 5), SourceRange(6, 7), SourceRange(7, 8),
                                   SourceRange(8, 9), SourceRange(9, 10), SourceRange(10, 11)])
        #expect(report.findings.allSatisfy { $0.fixes.isEmpty })
        #expect(report.findings.first?.diagnostic.message.defaultText == "Invalid UTF-8 byte sequence 0x80.")
        #expect(report.findings[1].diagnostic.message.arguments["bytes"] == .string("0xE2 0x82"))
        #expect(try lintBytes(Array("Café 😀\n".utf8), rule: .invalidUTF8).findings.isEmpty)
    }

    @Test func utf8DecoderAgreesWithTheStandardLibrary() {
        var bytes: [UInt8] = []
        for value in [0x41, 0xE9, 0x20AC, 0x1F600, 0x10FFFF] { bytes += Array(String(Unicode.Scalar(value)!).utf8) }
        let items = LintUTF8.scalars(bytes, in: SourceRange(0, bytes.count))
        #expect(items.map(\.scalar.value) == [0x41, 0xE9, 0x20AC, 0x1F600, 0x10FFFF])
        #expect(LintUTF8.scalar(endingAt: bytes.count, in: bytes)?.value == 0x10FFFF)
        for lead: UInt8 in [0xC0, 0xC1, 0xF5, 0xFF] { #expect(LintUTF8.sequence([lead, 0x80], at: 0, end: 2) == (1, false)) }
        #expect(LintUTF8.sequence([0xF4, 0x90, 0x80, 0x80], at: 0, end: 4) == (1, false))
    }

    @Test func proposedEditsAllNeedReviewAndHaveTheExpectedText() throws {
        let cases: [(LintRuleID, String, String)] = [
            (.characterSpacing, "Harbor , Sound\n", "Harbor, Sound\n"),
            (.cjkLatinSpacing, "日本語english\n", "日本語 english\n"),
            (.ellipsisCharacter, "Wait...\n", "Wait…\n"),
            (.hyphenatedLineBreak, "Harbor pre-\n   sent\n", "Harbor present\n"),
            (.invisibleCharacters, "Harbor \u{200B} Sound\n", "Harbor  Sound\n"),
            (.mojibake, "a â€“ b\n", "a – b\n"),
        ]
        for (rule, source, expected) in cases {
            let report = try lintRecommended(source, rule: rule)
            #expect(report.findings.count == 1, "\(rule.rawValue)")
            let fix = try #require(report.findings.first?.fixes.first, "\(rule.rawValue)")
            #expect(fix.safety == .reviewRequired)
            #expect(fix.reason != nil)
            #expect(String(decoding: try fix.fix.applying(to: report.source), as: UTF8.self) == expected, "\(rule.rawValue)")
        }
        let mojibake = try lintRecommended("CafÃ©\n", rule: .mojibake)
        #expect(mojibake.findings.first?.diagnostic.message.arguments["text"] == .string("é"))
        for (rule, source) in [(LintRuleID.mergeConflictMarkers, "<<<<<<< HEAD\n"), (.unclosedHTMLComment, "<!-- x\n")] {
            let report = try lintRecommended(source, rule: rule)
            #expect(report.findings.count == 1)
            #expect(report.findings.allSatisfy { $0.fixes.isEmpty })
        }
    }

    @Test func invisibleCharactersInsideMalformedBytesKeepTheirRange() throws {
        let bytes: [UInt8] = [0xFF, 0x20] + Array("\u{200B}".utf8) + [0x20, 0x61, 0x0A]
        let report = try lintBytes(bytes, rule: .invisibleCharacters)
        #expect(ranges(report) == [SourceRange(2, 5)])
        #expect(report.findings.first?.diagnostic.message.arguments["code"] == .string("U+200B"))
    }

    @Test func hygieneRulesAreOptInAndDescribed() throws {
        let ids: [LintRuleID] = [.characterSpacing, .cjkLatinSpacing, .ellipsisCharacter, .hyphenatedLineBreak,
                                 .invalidUTF8, .invisibleCharacters, .mojibake, .mergeConflictMarkers, .unclosedHTMLComment]
        for preset in [LintPreset.recommended, .consistent] {
            let enabled = Set(LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: preset)])
                .configuration.effectiveRules(for: nil).map(\.id))
            #expect(enabled.isDisjoint(with: ids))
        }
        for id in ids {
            let descriptor = try #require(LintRuleCatalog.builtIn.descriptor(for: id))
            #expect(descriptor.references.isEmpty)
            #expect(LintMessages.text(for: descriptor.explanation, languageTag: "de") != descriptor.explanation.defaultText)
        }
        let compiled = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", assignments: [
            LintRuleAssignment(selector: LintRuleID.characterSpacing.rawValue,
                               setting: LintRuleSetting(enabled: true, options: LintObject([("dashes", .string("yes"))])!))])])
        #expect(compiled.issues.map(\.code) == [.invalidValue])
    }

    @Test func largeDocumentsStayLinear() throws {
        let line = "Harbor Café 中文 text with “quotes” and – dashes.\n"
        let source = String(repeating: line, count: 20_000)
        for rule in [LintRuleID.invisibleCharacters, .mojibake, .invalidUTF8, .characterSpacing, .cjkLatinSpacing] {
            let report = try lintRecommended(source, rule: rule)
            #expect(report.completeness == .complete, "\(rule.rawValue)")
            #expect(report.findings.isEmpty, "\(rule.rawValue)")
        }
    }
}
