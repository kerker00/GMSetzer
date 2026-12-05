import Foundation
import Testing
@testable import SetzerToolsCore

@Suite struct InlineTableTests {
    @Test func generatedTablesMatchTheirTrackedInputs() throws {
        #expect(try InlineTables.generate(root: repositoryRoot) == Files.text(Paths.join(repositoryRoot, InlineTables.output)))
    }

    @Test func referenceDataStaysPinned() throws {
        for (path, digest) in InlineTables.pinned {
            #expect(try Files.digest(Paths.join(repositoryRoot, path)) == digest)
        }
    }

    @Test func literalsSpellEveryScalar() {
        #expect(InlineTables.literal("a\u{1F600}") == #""\u{61}\u{1F600}""#)
    }
}

@Suite struct SpecFixtureTests {
    static let fence = String(repeating: "`", count: 32)
    static let gfm = Array("# Paragraphs\n\(fence) example\nhello\n.\n<p>hello</p>\n\(fence)\n".utf8)
    static let commonMark = Array(#"[{"example": 1}]"#.utf8)

    func fixture() throws -> TemporaryDirectory {
        let directory = try TemporaryDirectory()
        try directory.write("original fixture", to: SpecFixtures.commonMarkPath)
        try directory.write("original fixture", to: SpecFixtures.gfmPath)
        return directory
    }

    func contents(_ directory: TemporaryDirectory) throws -> [String] {
        try [SpecFixtures.commonMarkPath, SpecFixtures.gfmPath].map { try Files.text(Paths.join(directory.path, $0)) }
    }

    @Test func verifiedDownloadsReplaceBothFixtures() throws {
        let directory = try fixture()
        try SpecFixtures.install(root: directory.path, commonMark: Self.commonMark, gfm: Self.gfm,
                                 digests: (SHA256.hex(Self.commonMark), SHA256.hex(Self.gfm)))
        let written = try contents(directory)
        #expect(written[0] == #"[{"example": 1}]"#)
        #expect(written[1].contains(#""markdown": "hello\n""#))
    }

    @Test(arguments: ["commonmark", "gfm"])
    func changedDownloadLeavesBothFixturesUntouched(source: String) throws {
        let directory = try fixture()
        let tamper = Array("tampered".utf8)
        #expect(throws: ToolError.self) {
            try SpecFixtures.install(root: directory.path,
                                     commonMark: Self.commonMark + (source == "commonmark" ? tamper : []),
                                     gfm: Self.gfm + (source == "gfm" ? tamper : []),
                                     digests: (SHA256.hex(Self.commonMark), SHA256.hex(Self.gfm)))
        }
        #expect(try contents(directory) == ["original fixture", "original fixture"])
    }

    @Test func pinnedDigestsMatchTheCheckedInCommonMarkFixture() throws {
        #expect(try Files.digest(Paths.join(repositoryRoot, SpecFixtures.commonMarkPath)) == SpecFixtures.pinned.commonMark)
    }

    @Test func conversionKeepsLayoutExtensionAndUnicode() throws {
        let fence = Self.fence
        let text = "# Tables (extension)\n\(fence) example table\n| a\u{2192}b |\n.\n<p>\u{e9}</p>\n\(fence)\n\n\(fence) example\n.\n\(fence)\n"
        let output = try SpecFixtures.convertGFM(text).formatted(indentWidth: 1, asciiOnly: false)
        #expect(output == """
            [
             {
              "markdown": "| a\\tb |\\n",
              "html": "<p>\u{e9}</p>\\n",
              "example": 1,
              "start_line": 2,
              "end_line": 6,
              "section": "Tables (extension)",
              "extension": "table"
             },
             {
              "markdown": "",
              "html": "",
              "example": 2,
              "start_line": 8,
              "end_line": 10,
              "section": "Tables (extension)",
              "extension": null
             }
            ]
            """)
    }

    @Test func unterminatedExampleIsRejected() {
        #expect(throws: ToolError.self) { try SpecFixtures.convertGFM("\(Self.fence) example\nhello\n") }
    }

    @Test func checkedInGFMFixtureRoundTrips() throws {
        let text = try Files.text(Paths.join(repositoryRoot, SpecFixtures.gfmPath))
        #expect(try JSON.parse(text).formatted(indentWidth: 1, asciiOnly: false) == text)
    }
}
