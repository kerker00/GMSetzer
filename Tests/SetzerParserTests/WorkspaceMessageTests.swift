import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

struct WorkspaceMessageTests {
    private let key = LintDocumentKey(path: "Über.md")!

    private func document(_ context: LintContext = .init()) -> LintWorkspaceDocument {
        .init(key: key, document: MarkdownParser().parse("é\r\n"), context: context)
    }

    private func check(_ message: DiagnosticMessage, legacy: String) {
        #expect(message.defaultText == legacy)
        #expect(LintMessages.text(for: message, languageTag: "en-GB") == legacy)
        #expect(LintMessages.text(for: message, languageTag: "de-AT") != legacy)
        #expect(LintMessages.text(for: message, languageTag: "fr") == legacy)
    }

    @Test func reportIssuesKeepLegacyTextAndExposeCodes() throws {
        var noDocuments = LintRunControl(); noDocuments.maximumDocuments = 0
        var noBytes = LintRunControl(); noBytes.maximumWorkspaceBytes = 0
        var context = LintContext()
        let longKey = LintDocumentKey(path: String(repeating: "a", count: 4097))!
        context.generatedRegions = [.init(kind: .toc, range: SourceRange(0, 0), inputs: [longKey])]
        var manyInputs = LintContext()
        manyInputs.generatedRegions = [.init(kind: .toc, range: SourceRange(0, 0), inputs: Array(repeating: key, count: 100_001))]
        let resource = LintResourceFact(key: key, status: .unknown)
        let cases: [(LintWorkspaceSnapshot, LintRunControl, LintWorkspaceIssueCode, String)] = [
            (.init(documents: [document()], isComplete: true), noDocuments, .documentLimitReached, "Workspace document limit reached."),
            (.init(documents: [], resources: Array(repeating: resource, count: 100_001), isComplete: true), .init(), .factLimitReached, "Workspace fact limit reached."),
            (.init(documents: [document()], isComplete: true), noBytes, .sourceLimitReached, "Workspace source, node or key limit reached."),
            (.init(documents: [], generatedContent: [key: [1]], isComplete: true), noBytes, .generatedContentLimitReached, "Workspace generated-content byte/key limit reached."),
            (.init(documents: [document(manyInputs)], isComplete: true), .init(), .generatedRegionInputLimitReached, "Workspace generated-region input limit reached."),
            (.init(documents: [document(context)], isComplete: true), .init(), .generatedInputKeyLimitReached, "Workspace generated-input key limit reached."),
            (.init(documents: [], resources: [.init(key: longKey, status: .unknown)], isComplete: true), .init(), .factSpellingLimitReached, "Workspace fact spelling limit reached."),
            (.init(documents: [], isComplete: false), .init(), .partialInventory, "The supplied workspace inventory is partial."),
        ]
        for (snapshot, control, code, legacy) in cases {
            let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: .off, control: control)
            #expect(report.codedIssues.map(\.code) == [code])
            #expect(report.issues == [legacy])
            #expect(report.completeness == (code == .partialInventory ? .incompleteContext : .workspaceLimitReached))
            check(try #require(report.codedIssues.first).message, legacy: legacy)
        }
        let clean = try LintWorkspaceAnalyzer.analyze(.init(documents: [], isComplete: true), configuration: .off)
        #expect(clean.codedIssues.isEmpty && clean.issues.isEmpty)
    }

    @Test func cancellationStagesHaveStableLocalizedKeys() throws {
        let legacy: [LintWorkspaceIssueCode: String] = [
            .cancelledBeforeIndexing: "Cancelled before workspace indexing.",
            .cancelledDuringPreflight: "Cancelled during workspace preflight.",
            .cancelledDuringGeneratedContentPreflight: "Cancelled during generated-content preflight.",
            .cancelledDuringGeneratedRegionPreflight: "Cancelled during generated-region preflight.",
            .cancelledDuringFactPreflight: "Cancelled during workspace fact preflight.",
            .cancelledDuringIndexing: "Cancelled during workspace indexing.",
        ]
        var context = LintContext()
        context.generatedRegions = [.init(kind: .toc, range: SourceRange(0, 0))]
        let snapshot = LintWorkspaceSnapshot(documents: [document(context)],
            resources: [.init(key: key, status: .present)], generatedContent: [key: []], isComplete: true)
        var codes: Set<LintWorkspaceIssueCode> = []
        for stopAt in 1...7 {
            let calls = Mutex(0)
            var control = LintRunControl()
            control.isCancelled = { calls.withLock { $0 += 1; return $0 >= stopAt } }
            let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: .off, control: control)
            #expect(report.completeness == .cancelled)
            #expect(report.codedIssues.count == 1)
            #expect(report.issues == report.codedIssues.map(\.message.defaultText))
            for issue in report.codedIssues {
                codes.insert(issue.code)
                #expect(issue.message.key == "gmsetzer.lint.workspace.issue." + issue.code.rawValue)
                check(issue.message, legacy: try #require(legacy[issue.code]))
            }
        }
        #expect(codes == [.cancelledBeforeIndexing, .cancelledDuringPreflight,
            .cancelledDuringGeneratedContentPreflight, .cancelledDuringGeneratedRegionPreflight,
            .cancelledDuringFactPreflight, .cancelledDuringIndexing])
    }

    @Test func invalidHostSnapshotsExposeCodesWithoutChangingDetails() throws {
        var context = LintContext(); context.key = LintDocumentKey(path: "other.md")!
        let absent = LintDocumentKey(path: "absent.md")!
        let cases: [(LintWorkspaceSnapshot, LintWorkspaceErrorCode, String)] = [
            (.init(documents: [document(), document()], isComplete: true), .duplicateDocumentKey, "Duplicate document key: Über.md"),
            (.init(documents: [document(context)], isComplete: true), .contextKeyMismatch, "Document context key disagrees with snapshot key: Über.md"),
            (.init(documents: [], resources: [.init(key: key, status: .present), .init(key: key, status: .missing)], isComplete: true), .conflictingResourceFacts, "Conflicting resource facts: Über.md"),
            (.init(documents: [document()], resources: [.init(key: key, status: .missing)], isComplete: true), .resourceDocumentConflict, "Resource fact contradicts a supplied document: Über.md"),
            (.init(documents: [], linkReceipts: [.init(destination: "https://example.invalid", outcome: .reachable), .init(destination: "https://example.invalid", outcome: .serverError)], isComplete: true), .conflictingLinkReceipts, "Conflicting link receipts."),
            (.init(documents: [], isComplete: true, navigation: [.init(source: .init(document: absent, location: .document), destination: "x.md")]), .missingNavigationSource, "Navigation source is not a supplied document."),
            (.init(documents: [document()], isComplete: true, navigation: [.init(source: .init(document: key, location: .source(SourceRange(1, 2))), destination: "x.md")]), .invalidNavigationRange, "Navigation range splits a scalar, malformed subpart or CRLF."),
        ]
        for (snapshot, code, legacy) in cases {
            do {
                _ = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: .off)
                Issue.record("Accepted invalid host snapshot")
            } catch let error as LintWorkspaceError {
                #expect(error.code == code)
                #expect(error.message.key == "gmsetzer.lint.workspace.error." + code.rawValue)
                #expect(error.detail == legacy)
                check(error.message, legacy: legacy)
                if code == .duplicateDocumentKey {
                    #expect(error.message.arguments["document"] == .string(key.rawValue))
                    #expect(LintMessages.text(for: error.message, languageTag: "de") == "Doppelter Dokumentschlüssel: Über.md")
                }
            }
        }
    }

    @Test func generatedAndIncludeRangeErrorsAlsoCarryMessages() throws {
        let workspace = try WorkspaceFacts(.init(documents: [document()], isComplete: true), control: .init())
        do {
            try workspace.validateInputRange(SourceRange(1, 2), key: key)
            Issue.record("Accepted split include range")
        } catch let error as LintWorkspaceError {
            #expect(error.code == .invalidIncludeInputRange)
            check(error.message, legacy: "Include input range is outside its snapshot or splits source boundaries.")
        }
        let cases: [([LintGeneratedRegion], LintWorkspaceErrorCode, String)] = [
            ([.init(kind: .toc, range: SourceRange(1, 2))], .invalidGeneratedRegionRange, "Generated region splits source boundaries or is outside its snapshot."),
            ([.init(kind: .toc, range: SourceRange(0, 0)), .init(kind: .toc, range: SourceRange(0, 0))], .overlappingGeneratedRegions, "Generated regions overlap or repeat an insertion point."),
        ]
        for (regions, code, legacy) in cases {
            var context = LintContext(); context.generatedRegions = regions
            let facts = RecommendedFacts(document: document().document, context: context)
            do {
                _ = try GeneratedRegionFacts(facts, isCancelled: { false })
                Issue.record("Accepted invalid generated region")
            } catch let error as LintWorkspaceError {
                #expect(error.code == code)
                #expect(error.detail == legacy)
                check(error.message, legacy: legacy)
            }
        }
    }

    @Test func workspaceTemplatesAreCompleteAndDoNotTranslateUnknownMessages() throws {
        let templates = LintMessages.workspaceTemplates
        #expect(templates.count == 24)
        #expect(Set(templates.map(\.key)).count == templates.count)
        for template in templates {
            let english = try #require(LintMessageTemplate.placeholders(in: template.english))
            #expect(english == LintMessageTemplate.placeholders(in: template.german))
        }
        let unknown = DiagnosticMessage("gmsetzer.lint.workspace.issue.future", defaultText: "Host fallback")
        #expect(LintMessages.text(for: unknown, languageTag: "de") == "Host fallback")
        let missingArgument = DiagnosticMessage("gmsetzer.lint.workspace.error.duplicate-document-key", defaultText: "Host fallback")
        #expect(LintMessages.text(for: missingArgument, languageTag: "de") == "Host fallback")
    }
}
