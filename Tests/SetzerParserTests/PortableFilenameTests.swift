import GMSetzer
import Testing

struct PortableFilenameTests {
    private func findings(_ path: String, portable: Bool) throws -> [LintFinding] {
        let compiled = LintConfigurationCompiler.compile([.init(origin: "portable-names", preset: LintPreset.none,
            assignments: [.init(selector: LintRuleID.fileNameCharacters.rawValue,
                setting: .init(enabled: true, options: LintObject([("unicode", .boolean(true)), ("portable", .boolean(portable))])!))])])
        #expect(compiled.issues.isEmpty)
        var context = LintContext(); context.key = try #require(LintDocumentKey(path: path))
        let report = try MarkdownLint.lint(bytes: Array("body\n".utf8), context: context, configuration: compiled.configuration)
        #expect(report.completeness == .complete)
        return report.findings
    }
    @Test func deviceNamesAndExtensionsUseASCIIInsensitiveIdentity() throws {
        for path in ["CON", "con.md", "NuL.tar.gz", "PRN.txt", "AUX.md", "COM1.md", "com9.md", "LPT9.md",
                     "COM¹.txt", "LPT².log", "LPT³.md"] {
            #expect(try findings(path, portable: false).isEmpty)
            let actual = try findings(path, portable: true)
            #expect(actual.count == 1 && actual[0].fixes.isEmpty, "\(path)")
            #expect(actual.first?.diagnostic.location == .document)
        }
    }
    @Test func wholeComponentsIncludeSuffixesAndParents() throws {
        for path in ["good.md:stream", "good.md*", "good.md.", "good.md ", "NUL/readme.md",
                     "bad?/note.md", "ends./readme.md", "space /readme.md"] {
            #expect(try findings(path, portable: false).isEmpty)
            #expect(try findings(path, portable: true).count == 1, "\(path)")
        }
    }
    @Test func similarNamesUnicodeAndDotPrefixesRemainAdmissible() throws {
        for path in ["console.md", "NUL-file.md", "COM0.md", "COM10.md", "LPT0.md", "LPT10.md",
                     "COM⁴.md", "Über.md", "é.md", ".hidden/guide.md", "docs/guide.txt"] {
            #expect(try findings(path, portable: true).isEmpty, "\(path)")
        }
    }
    @Test func portableDefaultsOffAndLegacyCharacterPolicyStillApplies() throws {
        let compiled = LintConfigurationCompiler.compile([.init(origin: "portable-default", preset: LintPreset.none,
            assignments: [.init(selector: LintRuleID.fileNameCharacters.rawValue, setting: .init(enabled: true))])])
        var context = LintContext(); context.key = try #require(LintDocumentKey(path: "CON.md"))
        #expect(try MarkdownLint.lint(bytes: [], context: context, configuration: compiled.configuration).findings.isEmpty)
        #expect(try findings("not allowed.md", portable: false).count == 1)
        #expect(try findings("not allowed.md", portable: true).count == 1)
    }
}
