import Foundation
import GMSetzer
import Testing
@testable import SetzerAnalysis

private struct WorkspaceFixture: Decodable {
    struct Input: Decodable { let path: String; let source: String; let extensions: [String]? }
    struct Resource: Decodable { let path: String; let status: String; let directory: Bool? }
    struct Receipt: Decodable { let destination: String; let outcome: String; let status: Int? }
    struct Navigation: Decodable { let path: String; let destination: String }
    let name: String
    let rule: String
    let documents: [Input]
    let expected: [String]
    let options: [String: FixtureValue]?
    let resources: [Resource]?
    let receipts: [Receipt]?
    let navigation: [Navigation]?
    let complete: Bool?
    let completeness: String?
}

struct WorkspaceLintTests {
    private func key(_ path: String) -> LintDocumentKey { LintDocumentKey(path: path)! }
    private func input(_ path: String, _ source: String, extensions: [String] = []) -> LintWorkspaceDocument {
        var context = LintContext(); context.extensions = Set(extensions)
        return .init(key: key(path), document: lintParser(extensions).parse(source), context: context)
    }
    private func config(_ id: LintRuleID, _ pairs: [(String, LintValue)] = []) throws -> LintConfiguration {
        let result = LintConfigurationCompiler.compile([.init(origin: "workspace-tests", assignments: [
            .init(selector: id.rawValue, setting: .init(enabled: true, options: LintObject(pairs)!))])])
        #expect(result.issues.isEmpty)
        return result.configuration
    }
    private func label(_ key: LintDocumentKey, _ location: DiagnosticLocation, _ source: [UInt8]) -> String {
        let line: Int
        switch location {
        case .document: line = 0
        case .line(let offset): line = SourceIndex(source).position(atUTF8Offset: offset)!.line
        case .source(let range): line = SourceIndex(source).position(atUTF8Offset: range.lowerBound)!.line
        }
        return key.rawValue + ":" + String(line)
    }

    @Test func independentMultiDocumentAndFilenameFixtures() throws {
        let url = try #require(Bundle.module.url(forResource: "workspace-cases", withExtension: "json", subdirectory: "LintFixtures"))
        let fixtures = try JSONDecoder().decode([WorkspaceFixture].self, from: Data(contentsOf: url))
        #expect(fixtures.count == 143)
        for fixture in fixtures {
            let id = try #require(LintRuleID("gmsetzer.lint." + fixture.rule))
            let documents = fixture.documents.map { input($0.path, $0.source, extensions: $0.extensions ?? []) }
            let snapshot = LintWorkspaceSnapshot(documents: documents,
                resources: (fixture.resources ?? []).map { .init(key: key($0.path), isDirectory: $0.directory ?? false, status: .init(rawValue: $0.status)) },
                linkReceipts: (fixture.receipts ?? []).map { .init(destination: $0.destination, outcome: .init(rawValue: $0.outcome), statusCode: $0.status) },
                isComplete: fixture.complete ?? true,
                navigation: fixture.navigation.map { $0.map { .init(source: .init(document: key($0.path), location: .document), destination: $0.destination) } })
            let configuration = try config(id, (fixture.options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })
            let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration)
            let sources = Dictionary(uniqueKeysWithValues: documents.map { ($0.key, $0.document.source) })
            let actual = report.documents.flatMap { doc in doc.report.findings.map { label(doc.key, $0.diagnostic.location, doc.report.source) } }
                + report.crossDocumentFindings.map { label($0.location.document, $0.location.location, sources[$0.location.document]!) }
            #expect(actual == fixture.expected, "\(fixture.name): \(actual)")
            #expect(report.completeness.rawValue == (fixture.completeness ?? "complete"), "\(fixture.name): \(report.documents.map { $0.report.skippedRules })")
            for finding in report.crossDocumentFindings {
                try finding.finding.diagnostic.validate(in: sources[finding.location.document]!)
                #expect(finding.finding.fixes.isEmpty)
                #expect(LintMessages.text(for: finding.finding.diagnostic.message, languageTag: "de") != finding.finding.diagnostic.message.defaultText)
                for related in finding.related {
                    let diagnostic = try DocumentDiagnostic(provider: "test", code: "related", category: .style, severity: .warning,
                        message: .init("test", defaultText: "Test"), location: related.location)
                    try diagnostic.validate(in: sources[related.document]!)
                }
            }
        }
    }

    @Test func keysUseASCIISeparatorsAndExactUTF8Identity() throws {
        #expect(LintDocumentKey(path: "/\u{301}map.md") == nil)
        #expect(key("docs/\u{301}map.md").fileName == "\u{301}map.md")
        #expect(key("docs//./map.md").rawValue == "docs/map.md")
        #expect(key("é.md") != key("é.md"))
        #expect(Set([key("é.md"), key("é.md")]).count == 2)
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("é.md", ""), input("é.md", "")], isComplete: true), configuration: config(.crossFileLinks))
        #expect(report.documents.count == 2 && report.completeness == .complete)
    }

    @Test func standaloneAvailabilityRequiresKeyOrWorkspace() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(catalog.availability(of: .fileExtension, in: .init()).detail == "document-key")
        #expect(catalog.availability(of: .crossFileLinks, in: .init()).reason == .workspaceScope)
        let report = try LintAnalyzer.analyze(lintParser().parse("[x](missing.md)\n"), configuration: config(.crossFileLinks))
        #expect(report.skippedRules.map(\.reason) == [.workspaceScope])
        #expect(report.completeness == .incompleteContext)
    }

    @Test func inexactHostPathSpellingsNeedExplicitUnknownFacts() throws {
        for (destination, supplied) in [("Über.md", "U\u{308}ber.md"), ("readme.md", "README.md")] {
            let documents = [input("index.md", "[guide](\(destination))\n"), input(supplied, "# Guide\n")]
            let configuration = try config(.crossFileLinks)
            let closed = try LintWorkspaceAnalyzer.analyze(.init(documents: documents, isComplete: true), configuration: configuration)
            #expect(closed.crossDocumentFindings.count == 1)
            #expect(closed.completeness == .complete)
            let unknown = try LintWorkspaceAnalyzer.analyze(.init(documents: documents,
                resources: [.init(key: key(destination), status: .unknown)], isComplete: true), configuration: configuration)
            #expect(unknown.crossDocumentFindings.isEmpty)
            #expect(unknown.completeness == .incompleteContext)
        }
    }

    @Test func ambiguousHostSnapshotsAreRejectedBeforeAnalysis() throws {
        let a = input("a.md", "x\n"), configuration = try config(.crossFileLinks)
        #expect(throws: LintWorkspaceError.self) { try LintWorkspaceAnalyzer.analyze(.init(documents: [a, a], isComplete: true), configuration: configuration) }
        var context = LintContext(); context.key = key("other.md")
        let mismatch = LintWorkspaceDocument(key: key("a.md"), document: a.document, context: context)
        #expect(throws: LintWorkspaceError.self) { try LintWorkspaceAnalyzer.analyze(.init(documents: [mismatch], isComplete: true), configuration: configuration) }
        #expect(throws: LintWorkspaceError.self) {
            try LintWorkspaceAnalyzer.analyze(.init(documents: [a], resources: [.init(key: a.key, status: .missing)], isComplete: true), configuration: configuration)
        }
        #expect(throws: LintWorkspaceError.self) {
            try LintWorkspaceAnalyzer.analyze(.init(documents: [a], linkReceipts: [.init(destination: "https://a.invalid", outcome: .reachable), .init(destination: "https://a.invalid", outcome: .serverError)], isComplete: true), configuration: configuration)
        }
    }

    @Test func navigationLocationsBelongToTheirExactSnapshot() throws {
        let doc = input("nav.md", "é\r\n"), configuration = try config(.siteNavigationTargets)
        for location in [DiagnosticLocation.source(SourceRange(1, 2)), .source(SourceRange(0, 3)), .line(start: 1), .source(SourceRange(0, 99))] {
            #expect(throws: (any Error).self) {
                try LintWorkspaceAnalyzer.analyze(.init(documents: [doc], isComplete: true,
                    navigation: [.init(source: .init(document: doc.key, location: location), destination: "missing.md")]), configuration: configuration)
            }
        }
        #expect(throws: LintWorkspaceError.self) {
            try LintWorkspaceAnalyzer.analyze(.init(documents: [doc], isComplete: true,
                navigation: [.init(source: .init(document: key("absent.md"), location: .document), destination: "x.md")]), configuration: configuration)
        }
    }

    @Test func slugPolicyIsCallerSelectedAndDeclinesWithoutInventingMissingAnchors() throws {
        let docs = [input("a.md", "[x](b.md#HEADING)\n"), input("b.md", "# Heading\n")]
        let configuration = try config(.crossFileLinks)
        let upper = LintSlugPolicy(name: "uppercase") { $0.uppercased() }
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: docs, isComplete: true, slugPolicy: upper), configuration: configuration)
        #expect(report.crossDocumentFindings.isEmpty && report.completeness == .complete)
        let declined = try LintWorkspaceAnalyzer.analyze(.init(documents: docs, isComplete: true, slugPolicy: .init(name: "decline") { _ in nil }), configuration: configuration)
        #expect(declined.crossDocumentFindings.isEmpty && declined.completeness == .incompleteContext)
        let explicit = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", "[x](b.md#chosen)\n"), input("b.md", "# Heading {#chosen}\n")], isComplete: true, slugPolicy: .init(name: "decline") { _ in nil }), configuration: configuration)
        #expect(explicit.crossDocumentFindings.isEmpty && explicit.completeness == .complete)
    }

    @Test func dependencyOrderAndFindingsIgnoreInputOrderAndCycles() throws {
        let docs = [input("z.md", "[a](a.md) [missing](none.md)\n"), input("a.md", "[z](z.md)\n")]
        let configuration = try config(.crossFileLinks)
        let first = try LintWorkspaceAnalyzer.analyze(.init(documents: docs, isComplete: true), configuration: configuration)
        let second = try LintWorkspaceAnalyzer.analyze(.init(documents: docs.reversed(), isComplete: true), configuration: configuration)
        #expect(first.documents.map(\.key) == [key("a.md"), key("z.md")])
        #expect(first.crossDocumentFindings == second.crossDocumentFindings)
        #expect(first.dependencies == second.dependencies)
        #expect(first.dependencies.map(\.target) == [key("z.md"), key("a.md"), key("none.md")])
    }

    @Test func inlineSuppressionsAffectWorkspaceFindingsAndRetainDependencies() throws {
        let source = "<!-- gmsetzer-disable gmsetzer.lint.cross-file-links -->\n\n[x](missing.md)\n"
        let configuration = try config(.crossFileLinks)
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", source)], isComplete: true), configuration: configuration)
        #expect(report.documents[0].report.directiveIssues.isEmpty)
        #expect(report.crossDocumentFindings.isEmpty)
        #expect(report.dependencies.count == 1)
    }

    @Test func workspaceLimitsAndCancellationNeverBecomeCleanPasses() throws {
        let snapshot = LintWorkspaceSnapshot(documents: [input("a.md", "x\n")], isComplete: true)
        let configuration = try config(.crossFileLinks)
        var control = LintRunControl(); control.maximumDocuments = 0
        #expect(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration, control: control).completeness == .workspaceLimitReached)
        control = .init(); control.maximumWorkspaceBytes = 1
        #expect(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration, control: control).completeness == .workspaceLimitReached)
        control = .init(); control.isCancelled = { true }
        #expect(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration, control: control).completeness == .cancelled)
        control = .init(); control.maximumDocuments = Int.max; control.maximumWorkspaceBytes = Int.max
        #expect(try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration, control: control).completeness == .complete)
    }

    @Test func oneFindingBudgetCoversDocumentAndWorkspaceRulesTogether() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "test", assignments: [
            .init(selector: LintRuleID.fileExtension.rawValue, setting: .init(enabled: true)),
            .init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: true))])]).configuration
        var control = LintRunControl(); control.maximumFindings = 1
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.txt", "[x](missing.md)\n")], isComplete: true), configuration: configuration, control: control)
        #expect(report.documents[0].report.findings.count + report.crossDocumentFindings.count == 1)
        #expect(report.completeness == .findingLimitReached)
    }

    @Test func repeatedParagraphPeersDoNotScanOneDocumentQuadratically() throws {
        let repeated = String(repeating: "same paragraph.\n\n", count: 1000)
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", repeated), input("b.md", "same paragraph.\n")], isComplete: true), configuration: config(.crossFileDuplicateContent, [("minimum_bytes", .integer(1))]))
        #expect(report.crossDocumentFindings.count == 1001)
        #expect(report.crossDocumentFindings.first?.related.first?.document == key("b.md"))
    }

    @Test func malformedSourceBytesKeepValidDiagnosticCoordinates() throws {
        let document = lintParser().parse(bytes: [0xFF, 0x0A] + Array("[x](missing.md)\n".utf8))
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [.init(key: key("a.md"), document: document)], isComplete: true), configuration: config(.crossFileLinks))
        let finding = try #require(report.crossDocumentFindings.first)
        try finding.finding.diagnostic.validate(in: document.source)
        #expect(finding.location.location == .source(SourceRange(2, 17)))
    }
    @Test func pathOverridesApplyToWorkspaceSourcesAndKeepTargetsAvailable() throws {
        let configuration = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [
            .init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: true, severity: .error))],
            pathOverrides: [.init(patterns: ["drafts/**"], assignments: [
                .init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: false))])])]).configuration
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", "[x](drafts/target.md#title) [y](missing.md)\n"), input("drafts/target.md", "# Title\n\n[x](missing.md)\n")], isComplete: true), configuration: configuration)
        #expect(report.crossDocumentFindings.count == 1)
        #expect(report.crossDocumentFindings[0].finding.diagnostic.severity == .error)
        #expect(report.crossDocumentFindings[0].location.document == key("a.md"))
        #expect(report.dependencies.count == 2)
    }

    @Test func unsupportedSharedIndexesRemainIncompleteOnRepeatedUse() throws {
        let snapshot = LintWorkspaceSnapshot(documents: [input("a.md", "---\nid: [x\n---\n", extensions: ["frontmatter"])], isComplete: true)
        let workspace = try WorkspaceFacts(snapshot, control: .init())
        #expect(throws: LintUnsupportedSyntax.self) { try workspace.metadata(key("a.md")) }
        #expect(throws: LintUnsupportedSyntax.self) { try workspace.metadata(key("a.md")) }
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", String(repeating: "a", count: 1_000_001)), input("b.md", "x")], isComplete: true), configuration: config(.crossFileDuplicateContent))
        #expect(report.completeness == .incompleteContext)
        #expect(report.documents.allSatisfy { $0.report.skippedRules.first?.reason == .unsupportedSyntax })
    }

    @Test func optionBoundsAreCheckedForEmptyDocuments() throws {
        let huge = LintValue.array(Array(repeating: .string("md"), count: 257))
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", "")], isComplete: true), configuration: config(.fileExtension, [("extensions", huge)]))
        #expect(report.completeness == .incompleteContext)
        #expect(report.documents[0].report.skippedRules.first?.reason == .unsupportedSyntax)
        let unknownDirectory = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", "[x](private/map.md)\n")], resources: [.init(key: key("private"), isDirectory: true, status: .unknown)], isComplete: true), configuration: config(.crossFileLinks))
        #expect(unknownDirectory.crossDocumentFindings.isEmpty && unknownDirectory.completeness == .incompleteContext)
    }

    @Test func httpReceiptRuleIgnoresUnsupportedLocalPathSyntax() throws {
        let source = "[escape](../outside.md) [percent](bad%ZZ.md) [separator](dir%2Fmap.md) [mail](mailto:a@example.invalid)\n"
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("a.md", source)], isComplete: true), configuration: config(.externalLinkStatus))
        #expect(report.completeness == .complete && report.crossDocumentFindings.isEmpty)
        #expect(WorkspaceDestination.isHTTP("HtTpS://example.invalid"))
        #expect(!WorkspaceDestination.isHTTP("httpx://example.invalid"))
    }

    @Test func failedMetadataSelectorsConsumeTheSharedSelectorBudget() throws {
        let snapshot = LintWorkspaceSnapshot(documents: [input("a.md", "---\nid: [x\n---\n", extensions: ["frontmatter"])], isComplete: true)
        let workspace = try WorkspaceFacts(snapshot, control: .init())
        for index in 0..<256 {
            #expect(throws: LintUnsupportedSyntax.self) { try workspace.uniqueValues(["field" + String(index)]) }
        }
        do {
            _ = try workspace.uniqueValues(["another"])
            Issue.record("Expected selector budget stop.")
        } catch let problem as LintUnsupportedSyntax {
            #expect(problem.detail == "Workspace metadata selector index exceeds 256 fields.")
        }
        let disabled = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config(.crossFileUniqueFrontmatter, [("fields", .array([]))]))
        #expect(disabled.completeness == .complete)
    }

    @Test func excludedParagraphsStillConsumeTheVisitedParagraphBudget() throws {
        let doc = input("a.md", String(repeating: "`x`\n\n", count: 100_001))
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [doc], isComplete: true), configuration: config(.crossFileDuplicateContent))
        #expect(report.completeness == .incompleteContext)
        #expect(report.documents[0].report.skippedRules.first?.detail == "Workspace paragraph index exceeds 100000 paragraphs.")
    }

    @Test func canonicalNavigationSpellingsKeepTheirOwnRelatedKeysAndByteOrder() throws {
        let documents = [input("index.md", ""), input("é.md", "# Title\n"), input("é.md", "# Title\n")]
        let entries = ["é.md#missing", "é.md#missing"].map {
            LintNavigationEntry(source: .init(document: key("index.md"), location: .document), destination: $0)
        }
        let configuration = try config(.siteNavigationTargets)
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: documents, isComplete: true, navigation: entries), configuration: configuration)
        let reversed = try LintWorkspaceAnalyzer.analyze(.init(documents: documents, isComplete: true, navigation: entries.reversed()), configuration: configuration)
        #expect(report.crossDocumentFindings == reversed.crossDocumentFindings)
        #expect(report.crossDocumentFindings.map { $0.related[0].document } == [key("é.md"), key("é.md")])
        #expect(report.crossDocumentFindings.map { Array($0.finding.discriminator.utf8) } == [Array("é.md#missing".utf8), Array("é.md#missing".utf8)])
    }

}
