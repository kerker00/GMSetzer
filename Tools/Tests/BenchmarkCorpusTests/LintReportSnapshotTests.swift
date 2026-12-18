import GMSetzer
import Testing
@testable import BenchmarkCorpus
@testable import SetzerAnalysis

struct LintReportSnapshotTests {
    private func snapshot(_ write: (inout LintReportEncoder) throws -> Void) rethrows -> LintReportSnapshot {
        var e = LintReportEncoder(); try write(&e); return .init(fields: e.fields)
    }
    private func message(_ text: String, arguments: [String: SyntaxValue] = [:]) -> DiagnosticMessage {
        .init("test.message", arguments: arguments, defaultText: text)
    }
    @Test func canonicalStringsKeysAndTypedArgumentsRemainDistinct() {
        let a = message("é", arguments: ["é": .string("é")])
        let b = message("e\u{301}", arguments: ["e\u{301}": .string("e\u{301}")])
        let left = snapshot { $0.message(a, "message") }, right = snapshot { $0.message(b, "message") }
        #expect(left.firstDifference(from: right) == "message.defaultText")
        #expect(left.bytes != right.bytes)
        let pairs: [(SyntaxValue, SyntaxValue)] = [(.integer(1), .string("1")), (.boolean(true), .integer(1)),
                       (.array([.integer(1), .integer(2)]), .array([.integer(2), .integer(1)])),
                       (.object(["é": .string("a")]), .object(["e\u{301}": .string("a")]))]
        for (a, b) in pairs {
            #expect(snapshot { $0.value(a, "argument") }.firstDifference(from: snapshot { $0.value(b, "argument") }) != nil)
        }
        let one = message("text", arguments: ["z": .integer(Int.min), "a": .integer(Int.max)])
        let two = message("text", arguments: ["a": .integer(Int.max), "z": .integer(Int.min)])
        #expect(snapshot { $0.message(one, "message") }.bytes == snapshot { $0.message(two, "message") }.bytes)
        #expect(snapshot { $0.text("a\u{0}b", "x") }.bytes != snapshot { $0.text("a", "x"); $0.text("b", "y") }.bytes)
    }
    @Test func editsRelatedLocationsAndOptionalMessagesAreCompared() throws {
        func diagnostic(_ replacement: String, location: DiagnosticLocation, note: DiagnosticMessage?) throws -> DocumentDiagnostic {
            let fix = try SuggestedFix(message: message("fix"), edits: [.init(range: .init(0, 1), expected: "x", replacement: replacement)])
            return try .init(provider: "test", code: "rule", category: .style, severity: .warning,
                message: message("finding"), location: .source(.init(0, 1)), related: [.init(location, message: note)], fixes: [fix])
        }
        let original = try snapshot { $0.diagnostic(try diagnostic("é", location: .line(start: 0), note: nil), "diagnostic") }
        let replacement = try snapshot { $0.diagnostic(try diagnostic("e\u{301}", location: .line(start: 0), note: nil), "diagnostic") }
        #expect(original.firstDifference(from: replacement) == "diagnostic.fixes[0].edits[0].replacement")
        let related = try snapshot { $0.diagnostic(try diagnostic("é", location: .source(.init(0, 0)), note: nil), "diagnostic") }
        #expect(original.firstDifference(from: related) == "diagnostic.related[0].location.kind")
        let note = try snapshot { $0.diagnostic(try diagnostic("é", location: .line(start: 0), note: message("")), "diagnostic") }
        #expect(original.firstDifference(from: note) == "diagnostic.related[0].message.present")
    }
    @Test func completeReportsDetectLimitsOrderingAndFixMetadata() throws {
        let document = MarkdownParser().parse("one   \ntwo   \n")
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", preset: .recommended)]).configuration
        let report = try LintAnalyzer.analyze(document, configuration: configuration)
        let original = LintReportSnapshot(report)
        #expect(original.firstDifference(from: LintReportSnapshot(try LintAnalyzer.analyze(document, configuration: configuration))) == nil)
        func changed(findings: [LintFinding]? = nil, completeness: LintCompleteness? = nil) -> LintReport {
            .init(source: report.source, configurationIdentity: report.configurationIdentity,
                  findings: findings ?? report.findings, completeness: completeness ?? report.completeness,
                  skippedRules: report.skippedRules, directiveIssues: report.directiveIssues, diagnosticReport: report.diagnosticReport)
        }
        #expect(original.firstDifference(from: LintReportSnapshot(changed(completeness: .cancelled))) == "report.completeness")
        #expect(report.findings.count >= 2)
        #expect(original.firstDifference(from: LintReportSnapshot(changed(findings: Array(report.findings.reversed())))) != nil)
        let finding = try #require(report.findings.first { !$0.fixes.isEmpty })
        let fix = finding.fixes[0]
        let modified = LintFinding(rule: finding.rule, diagnostic: finding.diagnostic, discriminator: finding.discriminator,
            fixes: [.init(fix: fix.fix, safety: .reviewRequired, reason: message("review"), consent: [.reflow, .caseChange])])
        #expect(snapshot { $0.finding(finding, "finding") }.firstDifference(from: snapshot { $0.finding(modified, "finding") }) == "finding.fixes[0].safety")
    }
    @Test func workspaceResultsCoverCrossFindingsEdgesAndIssues() throws {
        let key = LintDocumentKey(path: "one.md")!
        let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: MarkdownParser().parse("[link](missing.md)\n"))], isComplete: true)
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: [.init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: true))])]).configuration
        let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration)
        let original = LintReportSnapshot(report)
        #expect(original.firstDifference(from: LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration))) == nil)
        #expect(!report.crossDocumentFindings.isEmpty)
        let changed = WorkspaceLintReport(documents: report.documents, crossDocumentFindings: [], dependencies: report.dependencies,
            completeness: report.completeness, codedIssues: report.codedIssues)
        #expect(original.firstDifference(from: LintReportSnapshot(changed)) == "workspace.crossDocumentFindings.count")
        let issue = WorkspaceLintReport(documents: report.documents, crossDocumentFindings: report.crossDocumentFindings,
            dependencies: report.dependencies, completeness: report.completeness,
            codedIssues: [.init(.partialInventory)])
        #expect(original.firstDifference(from: LintReportSnapshot(issue)) != nil)
    }
    @Test func thrownOutcomesUseTypedPayloadsAndRejectUnknownErrors() throws {
        let a = try LintReportSnapshot(error: DiagnosticError.staleEdit)
        #expect(a.firstDifference(from: try LintReportSnapshot(error: DiagnosticError.staleEdit)) == nil)
        #expect(a.firstDifference(from: try LintReportSnapshot(error: DiagnosticError.invalidEdit)) == "error.code")
        let b = LintWorkspaceError(.duplicateDocumentKey, document: "é.md")
        let c = LintWorkspaceError(.duplicateDocumentKey, document: "e\u{301}.md")
        #expect(try LintReportSnapshot(error: b).firstDifference(from: LintReportSnapshot(error: c)) != nil)
        struct Unknown: Error {}
        #expect(throws: LintReportSnapshot.Failure.self) { try LintReportSnapshot(error: Unknown()) }
    }

}
