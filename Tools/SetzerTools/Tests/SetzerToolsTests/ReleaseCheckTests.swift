import Testing
@testable import SetzerToolsCore

struct ReleaseVersionTests {
    let directory: TemporaryDirectory

    init() throws {
        directory = try TemporaryDirectory()
        try directory.write("public static let current = \"1.0.0\"\n", to: "Sources/SetzerSyntax/LibraryIdentity.swift")
        try directory.write("# GMSetzer 1.0.0\n\nRelease details.\n", to: "Docs/Releases/1.0.0.md")
    }

    @Test func matchingFinalReleaseIsAccepted() throws {
        try ReleaseVersion.validate(root: directory.path, tag: "v1.0.0")
    }

    @Test func aDevelopmentIdentityCannotBeAStableTag() throws {
        try directory.write("public static let current = \"1.0.0-dev.1\"\n", to: "Sources/SetzerSyntax/LibraryIdentity.swift")
        let error = #expect(throws: ToolError.self) { try ReleaseVersion.validate(root: directory.path, tag: "v1.0.0") }
        #expect(error?.description.contains("runtime identity") == true)
    }

    @Test func draftNotesCannotBePublishedAsFinal() throws {
        try directory.write("# GMSetzer 1.0.0 — draft\n\nPreparation.\n", to: "Docs/Releases/1.0.0.md")
        let error = #expect(throws: ToolError.self) { try ReleaseVersion.validate(root: directory.path, tag: "v1.0.0") }
        #expect(error?.description.contains("final matching title") == true)
    }

    @Test(arguments: ["v01.0.0", "1.0.0", "v1.0", "v1.0.0-dev.1", "../1.0.0"])
    func nonSemVerOrPathTagsAreRejected(tag: String) {
        #expect(throws: ToolError.self) { try ReleaseVersion.validate(root: directory.path, tag: tag) }
    }
}

struct LintLedgerTests {
    static let revision = String(repeating: "0", count: 40)

    func minimal() -> JSON {
        [
            "schemaVersion": 1,
            "classes": .object(JSONObject(LintLedger.classes.map { ($0, JSON.string($0)) })),
            "references": [["key": "ref", "revision": .string(Self.revision), "entries": 2]],
            "rules": [["id": "gmsetzer.lint.heading-increment", "packet": "L11-C", "title": "Heading level jump"]],
            "entries": [
                ["reference": "ref", "entry": "A", "packet": "L11-C", "class": "native",
                 "rules": ["gmsetzer.lint.heading-increment"], "equivalence": "unverified"],
                ["reference": "ref", "entry": "B", "packet": "L11-E", "class": "unsupported-syntax",
                 "rules": [], "equivalence": "none", "note": "Foreign grammar."],
            ],
        ]
    }

    func reports(_ data: JSON, _ fragment: String) -> Bool { LintLedger.validate(data).contains { $0.contains(fragment) } }

    @Test func minimalLedgerIsAccepted() { #expect(LintLedger.validate(minimal()) == []) }

    @Test func unclassifiedEntryIsRejected() {
        var data = minimal()
        data["entries"]![0]["class"] = "compatible"
        #expect(reports(data, "unclassified"))
    }

    @Test func unknownRuleAndBadIdentifierAreRejected() {
        var data = minimal()
        data["entries"]![0]["rules"] = ["gmsetzer.lint.missing"]
        data["rules"] = .array(data["rules"]!.array! + [["id": "MD001", "packet": "L11-C", "title": "Foreign number"]])
        #expect(reports(data, "unknown rules"))
        #expect(reports(data, "invalid rule ID 'MD001'"))
    }

    @Test func boundaryClassesCannotClaimRulesAndNeedRationale() {
        var data = minimal()
        data["entries"]![1]["rules"] = ["gmsetzer.lint.heading-increment"]
        data["entries"]![1]["note"] = nil
        #expect(reports(data, "cannot map to rules"))
        #expect(reports(data, "rationale"))
    }

    @Test func executedEquivalencesApplyOnlyToMappedEntries() {
        var data = minimal()
        data["entries"]![0]["equivalence"] = "verified"
        #expect(LintLedger.validate(data) == [])
        data["entries"]![0]["equivalence"] = "differs"
        #expect(reports(data, "needs a note"))
        data["entries"]![0]["note"] = "Deliberate difference."
        #expect(LintLedger.validate(data) == [])
        data["entries"]![1]["equivalence"] = "verified"
        #expect(reports(data, "equivalence none"))
    }

    @Test func nativeEntryPacketMustMatchItsRule() {
        var data = minimal()
        data["entries"]![0]["packet"] = "L11-F"
        #expect(reports(data, "packet differs"))
    }

    @Test func declaredCountsAndUnusedRulesAreChecked() {
        var data = minimal()
        data["references"]![0]["entries"] = 3
        data["rules"] = .array(data["rules"]!.array! + [["id": "gmsetzer.lint.orphan", "packet": "L11-C", "title": "Unused"]])
        #expect(reports(data, "declares 3 entries"))
        #expect(reports(data, "gmsetzer.lint.orphan: not referenced"))
        data["rules"]![1]["origin"] = "gmsetzer"
        #expect(!reports(data, "orphan"))
    }

    @Test func duplicateEntriesAreRejected() {
        var data = minimal()
        data["entries"] = .array(data["entries"]!.array! + [data["entries"]![0]])
        #expect(reports(data, "duplicate entry"))
    }

    @Test func developmentTableMustMatchLedgerCounts() throws {
        let text = "#### Frozen reference ledger\n\n| ref | `\(Self.revision)` | 2 | [doc](x) |\n"
        #expect(try LintLedger.validateDevelopment(minimal(), text) == [])
        #expect(try !LintLedger.validateDevelopment(minimal(), text.replacingOccurrences(of: "| 2 |", with: "| 5 |")).isEmpty)
        #expect(throws: ToolError.self) { try LintLedger.developmentCounts("no table") }
    }

    @Test func repositoryLedgerIsConsistent() throws {
        let data = try LintLedger.check(root: repositoryRoot)
        #expect(data["entries"]?.array?.count == 427)
        #expect(LintLedger.summary(data).hasPrefix("427 reference entries map to"))
    }
}

struct ReferenceCatalogueTests {
    @Test func headingsInsideFencesAreIgnored() {
        // A shorter fence never closes a longer one; tildes never close backticks.
        let text = "## Rule one\n\n````md\n## Not a rule\n```\n~~~~\n## Still code\n````\n\n## Rule two\n~~~\n## x\n~~~\n"
        #expect(ReferenceCatalogues.levelTwoHeadings(text) == ["Rule one", "Rule two"])
    }

    @Test func remarkReadsOnlyTheMaintainedRuleList() throws {
        let readme = "`remark-lint-intro`\n<!--rules start-->\n* [`remark-lint-a`](x)\n* [`remark-lint-b`](x)\n"
            + "<!--rules end-->\n* [`remark-lint-community`](x)\n"
        #expect(try ReferenceCatalogues.parse("remark-lint", ["remark-lint-readme.md": readme]) == ["remark-lint-a", "remark-lint-b"])
    }

    @Test func gomarklintIgnoresSlugOptionTables() throws {
        let rules = "| `final-blank-line` | x |\n| `max-line-length` | x |\n\n## external-link\n\n| `github` | slug |\n"
        #expect(try ReferenceCatalogues.parse("gomarklint", ["gomarklint-rules.md": rules]) == ["final-blank-line", "max-line-length"])
    }

    @Test func mdsmithUsesRuleDirectoriesOnly() throws {
        let listing = #"[{"name": "MDS001-a", "type": "dir"}, {"name": "astutil", "type": "dir"}, {"name": "MDS002.md", "type": "file"}]"#
        #expect(try ReferenceCatalogues.parse("mdsmith", ["mdsmith-rules-listing.json": listing]) == ["MDS001-a"])
    }

    @Test func compareReportsMissingAndExtraEntries() throws {
        let ledger = try Files.json(Paths.join(repositoryRoot, LintLedger.path))
        let directory = try TemporaryDirectory()
        for sources in try ReferenceCatalogues.sources(ledger["references"]!.array!).values {
            for source in sources { try directory.write(source.name.hasSuffix(".json") ? "[]" : "", to: source.name) }
        }
        try directory.write("## `MD001` - x\n## `MD999` - y\n", to: "markdownlint-Rules.md")
        let (results, problems) = try ReferenceCatalogues.compare(ledger: ledger, directory: directory.path)
        let markdownlint = try #require(problems.first { $0.hasPrefix("markdownlint") })
        #expect(markdownlint.contains("MD999") && markdownlint.contains("MD003"))
        #expect(results.map { $0["reference"]?.string } == ledger["references"]!.array!.map { $0["key"]?.string })
        #expect(!results.contains { $0["matches"]?.bool == true })
        #expect(problems.contains { $0.contains("remark-lint: unreadable catalogue") })
    }

    @Test func catalogueFixtureMatchesTheLedgerPinsAndCounts() throws {
        let ledger = try Files.json(Paths.join(repositoryRoot, LintLedger.path))
        // Small independent expectation from the pinned catalogue comparison.
        // Fresh run receipts go to .artifacts; this fixture changes with pins.
        let receipt = try Files.json(Paths.join(repositoryRoot, "Tools/SetzerTools/Tests/Fixtures/reference-catalogues.json"))
        let expected = ledger["references"]!.array!.map { [$0["key"], $0["revision"], $0["entries"]] }
        let actual = receipt["references"]!.array!.map { [$0["reference"], $0["revision"], $0["entries"]] }
        #expect(actual == expected)
        for reference in receipt["references"]!.array! {
            #expect(reference["matches"]?.bool == true)
            for file in reference["files"]!.array! {
                #expect(file["url"]!.string!.contains(reference["revision"]!.string!))
                #expect(file["sha256"]!.string!.wholeMatch(of: /[0-9a-f]{64}/) != nil)
            }
        }
    }
}
