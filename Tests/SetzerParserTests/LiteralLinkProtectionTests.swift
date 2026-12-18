import GMSetzer
import Testing

struct LiteralLinkProtectionTests {
    @Test func lazyURLProtectionKeepsParsedAndRegexFindingsAndFixes() throws {
        let prefix = "[label](https://kept.example)\n\n[https://hidden.example]\n\n"
        let target = "https://shown.example", source = prefix + target + "\n"
        for selector in [LintRuleID.bareURL.rawValue, "markdownlint/MD034"] {
            let result = LintConfigurationCompiler.compile([.init(origin: "fixture", assignments: [
                .init(selector: selector, setting: .init(enabled: true))])])
            #expect(result.issues.isEmpty)
            for parser in [MarkdownParser(), lintParser()] {
                let report = try LintAnalyzer.analyze(parser.parse(source), configuration: result.configuration)
                #expect(report.completeness == .complete && report.findings.count == 1)
                let finding = try #require(report.findings.first)
                guard case .source(let range) = finding.diagnostic.location else { Issue.record("source range missing"); continue }
                #expect(range == SourceRange(prefix.utf8.count, prefix.utf8.count + target.utf8.count))
                let fix = try #require(finding.fixes.first)
                #expect(try fix.fix.applying(to: report.source) == Array((prefix + "<" + target + ">\n").utf8))
            }
        }
    }
}
