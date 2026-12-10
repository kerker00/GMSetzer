import Foundation
import Testing
@testable import LintReferenceCore

struct ProbeTests {
    private func run(_ input: String) throws -> [[String: Any]] {
        let output = try LintReferenceProbe.run(Data(input.utf8))
        let record = try #require(JSONSerialization.jsonObject(with: output) as? [String: Any])
        return try #require(record["cases"] as? [[String: Any]])
    }
    @Test func recordsByteCoordinatesAndPreconditionsWithoutChangingTheInput() throws {
        let cases = try run(#"[{"id":"a","rule":"gmsetzer.lint.trailing-spaces","source":"é a \r\n"}]"#)
        #expect(cases[0]["status"] as? String == "complete")
        let findings = try #require(cases[0]["findings"] as? [[String: Any]])
        let location = try #require(findings[0]["location"] as? [String: Any])
        #expect(location["lower"] as? Int == 4 && location["upper"] as? Int == 5)
        let fixes = try #require(findings[0]["fixes"] as? [[String: Any]])
        let edits = try #require(fixes[0]["edits"] as? [[String: Any]])
        #expect(edits[0]["expected"] as? [Int] == [32])
        #expect(edits[0]["replacement"] as? [Int] == [])
    }
    @Test func unavailableFactsAndBadOptionsAreNeverCleanReferencePasses() throws {
        let missing = try run(#"[{"id":"a","rule":"gmsetzer.lint.file-extension","source":"a\n"}]"#)
        #expect(missing[0]["status"] as? String == "incomplete-context")
        #expect((missing[0]["skippedRules"] as? [[String: Any]])?.count == 1)
        let invalid = try run(#"[{"id":"a","rule":"gmsetzer.lint.final-newline","source":"a","options":{"bogus":true}}]"#)
        #expect(invalid[0]["status"] as? String == "configuration-error")
        #expect(invalid[0]["findings"] == nil)
    }
    @Test func rejectsAmbiguousOrUnidentifiedInputs() throws {
        for input in [#"[{"id":"a","rule":"gmsetzer.lint.final-newline","source":"a","bytes":[97]}]"#,
                      #"[{"id":"a","rule":"gmsetzer.lint.final-newline"}]"#,
                      #"[{"id":"a","rule":"MD047","source":"a"}]"#,
                      #"[{"id":"a","rule":"gmsetzer.lint.final-newline","source":"a","dialect":"foreign"}]"#,
                      #"[{"id":"a","rule":"gmsetzer.lint.final-newline","source":"a"},{"id":"a","rule":"gmsetzer.lint.final-newline","source":"b"}]"#] {
            #expect(throws: (any Error).self) { try LintReferenceProbe.run(Data(input.utf8)) }
        }
    }
    @Test func rawMalformedBytesAreRetainedInFixPreconditions() throws {
        let result = try run(#"[{"id":"a","rule":"gmsetzer.lint.trailing-spaces","bytes":[255,32,10]}]"#)
        let findings = try #require(result[0]["findings"] as? [[String: Any]])
        let location = try #require(findings[0]["location"] as? [String: Any])
        #expect(location["lower"] as? Int == 1)
        #expect(result[0]["status"] as? String == "complete")
    }
    @Test func catalogueExportsRuntimeOptionsAndSeparateParityDimensions() throws {
        let record = try #require(JSONSerialization.jsonObject(with: LintReferenceProbe.catalogue()) as? [String: Any])
        let rules = try #require(record["rules"] as? [[String: Any]])
        #expect(rules.count == 171)
        let heading = try #require(rules.first { $0["id"] as? String == "gmsetzer.lint.heading-increment" })
        let references = try #require(heading["references"] as? [[String: Any]])
        let md001 = try #require(references.first { $0["catalogue"] as? String == "markdownlint" })
        #expect(md001["optionParity"] as? String == "verified")
        #expect(md001["findingParity"] as? String == "verified")
        #expect(md001["fixParity"] as? String == "unverified")
        #expect(md001["executableAlias"] as? Bool == true)
    }
    @Test func workspaceSnapshotsPreserveBothResolutionAndIncompleteStates() throws {
        let complete = try run(##"[{"id":"a","rule":"gmsetzer.lint.cross-file-links","documents":[{"path":"a.md","source":"[Map](b.md)\n"},{"path":"b.md","source":"# B\n"}]}]"##)
        #expect(complete[0]["status"] as? String == "complete")
        #expect((complete[0]["findings"] as? [Any])?.isEmpty == true)
        let missing = try run(#"[{"id":"a","rule":"gmsetzer.lint.cross-file-links","documents":[{"path":"a.md","source":"[Map](b.md)\n"}]}]"#)
        let findings = try #require(missing[0]["findings"] as? [[String: Any]])
        let location = try #require(findings[0]["location"] as? [String: Any])
        #expect(location["document"] as? String == "a.md" && location["line"] as? Int == 1)
        let unknown = try run(#"[{"id":"a","rule":"gmsetzer.lint.cross-file-links","complete":false,"documents":[{"path":"a.md","source":"[Map](b.md)\n"}]}]"#)
        #expect(unknown[0]["status"] as? String == "incomplete-context")
        #expect((unknown[0]["findings"] as? [Any])?.isEmpty == true)
    }
    @Test func selectedExtensionNamesComeFromTheActualImplementationRegistry() throws {
        let cases = try run(#"[{"id":"a","rule":"gmsetzer.lint.callout-type","extensions":["callouts"],"source":"> [!custom]\n> Harbor\n"}]"#)
        #expect(cases[0]["status"] as? String == "complete")
        #expect((cases[0]["findings"] as? [Any])?.count == 1)
        #expect((cases[0]["unsupportedContextExtensions"] as? [String])?.isEmpty == true)
    }

    @Test func workspaceDialectAndNormalizedMapKeysCannotBeSilentlyChanged() throws {
        let source = "a | b\n--- | ---\n1 | 2 | 3\n"
        func input(_ dialect: String) throws -> String {
            String(decoding: try JSONSerialization.data(withJSONObject: [["id": "a", "rule": "gmsetzer.lint.table-column-count", "dialect": dialect,
                "documents": [["path": "a.md", "source": source]]]]), as: UTF8.self)
        }
        let commonmark = try run(input("commonmark")), gfm = try run(input("gfm"))
        #expect((commonmark[0]["findings"] as? [Any])?.isEmpty == true)
        #expect((gfm[0]["findings"] as? [Any])?.count == 1)
        #expect(throws: (any Error).self) { try run(input("foreign")) }
        #expect(throws: (any Error).self) {
            try run(#"[{"id":"a","rule":"gmsetzer.lint.cross-file-links","documents":[{"path":"a.md","source":"plain"}],"generatedContent":{"b.md":"one","./b.md":"two"}}]"#)
        }
    }

}
