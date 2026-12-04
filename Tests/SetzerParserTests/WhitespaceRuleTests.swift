import GMSetzer
import Testing
@testable import SetzerAnalysis

/// Rendered HTML with whitespace runs collapsed, as browsers display text
/// outside preformatted content. Safe whitespace fixes never touch code.
private func render(_ bytes: [UInt8]) -> String {
    var result = "", pending = false
    for character in HTMLRenderer().render(lintParser().parse(bytes: bytes)) {
        if character == " " || character == "\t" || character == "\n" || character == "\r" || character == "\r\n" {
            pending = true
        } else {
            if pending { result.append(" "); pending = false }
            result.append(character)
        }
    }
    return result
}

/// Applies every fix of a report at once; the edits of one rule never overlap.
private func applyingAll(_ report: LintReport) throws -> [UInt8] {
    var bytes = report.source
    let edits = report.findings.flatMap { $0.fixes.flatMap(\.fix.edits) }.sorted { $0.range.lowerBound > $1.range.lowerBound }
    for edit in edits {
        #expect(Array(bytes[edit.range.lowerBound..<edit.range.upperBound]) == edit.expected)
        bytes.replaceSubrange(edit.range.lowerBound..<edit.range.upperBound, with: edit.replacement)
    }
    return bytes
}

struct WhitespaceRuleTests {
    @Test func safeFixesPreserveRenderingAndClearTheFindings() throws {
        let cases: [(LintRuleID, String, LintObject)] = [
            (.hardTabs, "Harbor\tSound\n\n# Deep\tWater\n", .empty),
            (.multipleBlankLines, "Harbor\n\n\n\nSound\n\n \t\n\n- a\n\n\n- b\n", .empty),
            (.finalNewline, "Harbor\n\nSound", .empty),
            (.lineEndingStyle, "a\nb\r\nc\rd\n", .empty),
            (.lineEndingStyle, "a\nb\n", LintObject([("style", .string("crlf"))])!),
            (.indentationCharacter, "- a\n\n  b\n\n- c\n\n\td\n", .empty),
            (.indentationCharacter, "- a\n\n    b\n\n  - c\n", LintObject([("style", .string("tabs"))])!),
            (.multipleConsecutiveSpaces, "Harbor  Sound\n\n# Deep   Water\n\n| a  b | c |\n|---|---|\n", .empty),
        ]
        for (rule, source, options) in cases {
            let report = try lintRecommended(source, rule: rule, options: options)
            #expect(!report.findings.isEmpty, "\(rule.rawValue)")
            #expect(report.findings.allSatisfy { $0.fixes.allSatisfy { $0.safety == .safe } }, "\(rule.rawValue)")
            let changed = try applyingAll(report)
            #expect(render(changed) == render(report.source), "\(rule.rawValue): \(source.debugDescription)")
            #expect(try lintRecommended(String(decoding: changed, as: UTF8.self), rule: rule, options: options).findings.isEmpty,
                    "\(rule.rawValue)")
        }
    }

    @Test func structuralAndLiteralEditsNeedReview() throws {
        for (source, rule) in [("- a\n\n\tb\n", LintRuleID.hardTabs), ("```\n\tx\n```\n", .hardTabs), ("`a\tb`\n", .hardTabs), ("-\tHarbor\n\n  Sound\n", .hardTabs), (">\tHarbor\n", .hardTabs),
                               ("<span title=\"a\tb\">x</span>\n", .hardTabs)] {
            let report = try lintRecommended(source, rule: rule)
            let fix = try #require(report.findings.first?.fixes.first, "\(source.debugDescription)")
            #expect(fix.safety == .reviewRequired, "\(source.debugDescription)")
            #expect(fix.reason != nil)
        }
        let code = try lintRecommended("```\n\tx\n```\n", rule: .indentationCharacter,
                                       options: LintObject([("style", .string("spaces")), ("code_blocks", .boolean(true))])!)
        #expect(code.findings.map { $0.fixes.first?.safety } == [.reviewRequired])
        let spaces = try lintRecommended("a\tb\n", rule: .hardTabs, options: LintObject([("spaces_per_tab", .integer(4))])!)
        #expect(spaces.findings.first?.fixes.first?.fix.edits.first?.replacement == Array("    ".utf8))
    }

    @Test func finalNewlineFixUsesTheDocumentsLineEnding() throws {
        for (source, ending) in [("a\r\nb", "\r\n"), ("a\rb", "\r"), ("a", "\n")] {
            let report = try lintRecommended(source, rule: .finalNewline)
            let edit = try #require(report.findings.first?.fixes.first?.fix.edits.first)
            #expect(edit.range == SourceRange(report.source.count, report.source.count))
            #expect(edit.replacement == Array(ending.utf8))
        }
    }

    @Test func findingRangesCoverTheOffendingBytes() throws {
        func excerpts(_ source: String, _ rule: LintRuleID, _ options: LintObject = .empty) throws -> [String] {
            let report = try lintRecommended(source, rule: rule, options: options)
            return report.findings.compactMap {
                guard case .source(let range) = $0.diagnostic.location else { return nil }
                return String(decoding: report.source[range.lowerBound..<range.upperBound], as: UTF8.self)
            }
        }
        #expect(try excerpts("a\t\tb\n", .hardTabs) == ["\t\t"])
        #expect(try excerpts("a\n\n \n\n\nb\n", .multipleBlankLines) == [" ", "", ""])
        #expect(try excerpts("a\nb\r\n", .lineEndingStyle) == ["\r\n"])
        #expect(try excerpts("- a\n\n \tb\n", .indentationCharacter, LintObject([("style", .string("tabs"))])!) == [" \t"])
        #expect(try excerpts("a   b\n", .multipleConsecutiveSpaces) == ["   "])
        #expect(try excerpts("a\nlast", .finalNewline) == ["last"])
    }

    @Test func catalogueAndPresetsIncludeTheCoreWhitespaceRules() throws {
        let catalog = LintRuleCatalog.builtIn
        let ids: [LintRuleID] = [.hardTabs, .multipleBlankLines, .finalNewline, .lineEndingStyle,
                                 .indentationCharacter, .multipleConsecutiveSpaces]
        for id in ids {
            let descriptor = try #require(catalog.descriptor(for: id))
            #expect(descriptor.category == .whitespace)
            #expect(LintMessages.text(for: descriptor.displayName, languageTag: "de") != descriptor.displayName.defaultText)
            #expect(descriptor.references.allSatisfy { $0.equivalence.fixParity == .unverified })
        }
        #expect(catalog.resolve("markdownlint/MD010").status == .alias)
        #expect(catalog.resolve("markdownlint/MD009").status == .alias)
        #expect(catalog.resolve("whitespace").rules.contains(.multipleConsecutiveSpaces))
        let consistent = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: .consistent)])
        #expect(consistent.configuration.effectiveRules(for: nil).map(\.id).contains(.finalNewline))
        let recommended = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: .recommended)])
        #expect(recommended.configuration.effectiveRules(for: nil).count == 12)
    }

    @Test func malformedBytesAndBOMKeepCoordinates() throws {
        let tabs = try lintRecommended(String(decoding: [0xEF, 0xBB, 0xBF, 0x09, 0x61, 0x0A], as: UTF8.self),
                                       rule: .indentationCharacter, options: LintObject([("style", .string("spaces")), ("code_blocks", .boolean(true))])!)
        if case .source(let range)? = tabs.findings.first?.diagnostic.location { #expect(range == SourceRange(3, 4)) }
        else { Issue.record("Expected a finding after the BOM") }
        let config = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "fixture", assignments: [
            LintRuleAssignment(selector: LintRuleID.hardTabs.rawValue, setting: LintRuleSetting(enabled: true))])]).configuration
        let bytes: [UInt8] = [0xFF, 0x09, 0xFE, 0x0A]
        let report = try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: config)
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(try fix.fix.applying(to: bytes) == [0xFF, 0x20, 0xFE, 0x0A])
    }
}
