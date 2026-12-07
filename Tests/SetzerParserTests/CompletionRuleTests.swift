import Foundation
import GMSetzer
import Testing
import Synchronization
@testable import SetzerAnalysis

private struct CompletionFixture: Decodable {
    struct Region: Decodable {
        let kind: String; let lower: Int; let upper: Int; let inputs: [String]
        let inputLower: Int?; let inputUpper: Int?; let contentKey: String?; let snapshots: [String: String]?
        var value: LintGeneratedRegion {
            .init(kind: .init(rawValue: kind), range: .init(lower, upper), inputs: inputs.map { LintDocumentKey(path: $0)! },
                  inputRange: inputLower.map { .init($0, inputUpper!) }, contentKey: contentKey.map { LintDocumentKey(path: $0)! },
                  inputSnapshots: Dictionary(uniqueKeysWithValues: (snapshots ?? [:]).map { (LintDocumentKey(path: $0.key)!, LintSnapshotIdentity(Array($0.value.utf8))) }))
        }
    }
    struct Input: Decodable { let path: String; let source: String; let regions: [Region]? }
    let name: String; let rule: String; let documents: [Input]; let expected: [String]
    let options: [String: FixtureValue]?; let mode: String?; let completeness: String?; let generatedContent: [String: String]?
}

struct CompletionRuleTests {
    private func key(_ path: String) -> LintDocumentKey { LintDocumentKey(path: path)! }
    private func config(_ id: LintRuleID, _ pairs: [(String, LintValue)] = []) throws -> LintConfiguration {
        let result = LintConfigurationCompiler.compile([.init(origin: "completion-tests", assignments: [
            .init(selector: id.rawValue, setting: .init(enabled: true, options: LintObject(pairs)!))])])
        #expect(result.issues.isEmpty); return result.configuration
    }
    private func input(_ path: String, _ source: String, regions: [LintGeneratedRegion]? = []) -> LintWorkspaceDocument {
        var context = LintContext(); context.generatedRegions = regions
        return .init(key: key(path), document: lintParser(["strikethrough"]).parse(source), context: context)
    }
    private func label(_ key: LintDocumentKey, _ location: DiagnosticLocation, _ source: [UInt8]) -> String {
        let offset: Int?
        switch location { case .document: offset = nil; case .source(let r): offset = r.lowerBound; case .line(let n): offset = n }
        return key.rawValue + ":" + String(offset.map { SourceIndex(source).position(atUTF8Offset: $0)!.line } ?? 0)
    }

    @Test func independentRemainingRuleFixtures() throws {
        let url = try #require(Bundle.module.url(forResource: "completion-cases", withExtension: "json", subdirectory: "LintFixtures"))
        let fixtures = try JSONDecoder().decode([CompletionFixture].self, from: Data(contentsOf: url))
        #expect(fixtures.count == 125)
        for fixture in fixtures {
            let id = try #require(LintRuleID("gmsetzer.lint." + fixture.rule))
            let configuration = try config(id, (fixture.options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.value) })
            var documents = fixture.documents.map { input($0.path, $0.source, regions: $0.regions.map { $0.map(\.value) }) }
            for i in documents.indices { documents[i].context.key = documents[i].key }
            var actual: [String] = [], status: LintCompleteness
            if fixture.mode == "workspace" {
                let content = Dictionary(uniqueKeysWithValues: (fixture.generatedContent ?? [:]).map { (key($0.key), Array($0.value.utf8)) })
                let report = try LintWorkspaceAnalyzer.analyze(.init(documents: documents, generatedContent: content, isComplete: true), configuration: configuration)
                status = report.completeness
                for doc in report.documents { actual += doc.report.findings.map { label(doc.key, $0.diagnostic.location, doc.report.source) } }
                let sources = Dictionary(uniqueKeysWithValues: documents.map { ($0.key, $0.document.source) })
                for finding in report.crossDocumentFindings {
                    actual.append(label(finding.location.document, finding.location.location, sources[finding.location.document]!))
                    try finding.finding.diagnostic.validate(in: sources[finding.location.document]!)
                    #expect(finding.finding.fixes.isEmpty)
                    for related in finding.related {
                        if case .source(let range) = related.location { #expect(SourceIndex(sources[related.document]!).utf16Range(for: range) != nil) }
                    }
                }
            } else {
                let doc = documents[0], report = try LintAnalyzer.analyze(doc.document, context: doc.context, configuration: configuration)
                status = report.completeness
                actual = report.findings.map { label(doc.key, $0.diagnostic.location, report.source) }
                for finding in report.findings {
                    try finding.diagnostic.validate(in: report.source)
                    #expect(finding.fixes.isEmpty)
                    #expect(LintMessages.text(for: finding.diagnostic.message, languageTag: "de") != finding.diagnostic.message.defaultText)
                }
            }
            #expect(actual == fixture.expected, "\(fixture.name): \(actual)")
            #expect(status.rawValue == (fixture.completeness ?? "complete"), "\(fixture.name): \(status)")
        }
    }

    @Test func snapshotDigestMatchesIndependentByteFixturesAndKnownVectors() throws {
        struct Fixture: Decodable { let bytes: [UInt8]; let digest: String }
        let url = try #require(Bundle.module.url(forResource: "snapshot-sha512-cases", withExtension: "json", subdirectory: "LintFixtures"))
        let fixtures = try JSONDecoder().decode([Fixture].self, from: Data(contentsOf: url))
        #expect(fixtures.count == 267)
        for fixture in fixtures {
            let identity = LintSnapshotIdentity(fixture.bytes)
            let hex = identity.digest.map { let digit = String($0, radix: 16); return digit.count == 1 ? "0" + digit : digit }.joined()
            #expect(identity.byteCount == fixture.bytes.count && hex == fixture.digest)
        }
        let abc = LintSnapshotIdentity(Array("abc".utf8))
        let hex = abc.digest.map { let digit = String($0, radix: 16); return digit.count == 1 ? "0" + digit : digit }.joined()
        #expect(hex == "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f")
        #expect(abc != LintSnapshotIdentity(Array("abd".utf8)))
        #expect(Set([abc, LintSnapshotIdentity(Array("abc".utf8))]).count == 1)
    }

    @Test func all168PlannedRulesArePresentWithoutPresetOrAliasExpansion() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Docs/Validation/L11/reference-ledger.json")
        let json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let planned = Set(try #require(json["rules"] as? [[String: Any]]).compactMap { $0["id"] as? String })
        let catalog = LintRuleCatalog.builtIn
        let actual = Set(catalog.descriptors.filter { !$0.id.isLegacy }.map { $0.id.rawValue })
        #expect(planned.count == 168 && actual == planned)
        #expect(try config(.firstHeadingLevel).effectiveRules(for: nil).count == 1)
        let defaults = LintConfigurationCompiler.compile([.init(origin: "test", preset: .markdownlint)]).configuration
        #expect(defaults.effectiveRules(for: nil).count == 37)
        #expect(CompletionRule.all.allSatisfy { $0.descriptor.fixes == .none && $0.descriptor.references.isEmpty })
    }

    @Test func explicitGeneratedRegionsAreAuthoritativeAndSourceValidated() throws {
        let source = "é\r\n", config = try config(.tocSync)
        for range in [SourceRange(1, 2), SourceRange(0, 3), SourceRange(0, 99)] {
            let doc = input("doc.md", source, regions: [.init(kind: .toc, range: range)])
            #expect(throws: LintWorkspaceError.self) { try LintAnalyzer.analyze(doc.document, context: doc.context, configuration: config) }
        }
        let doc = input("doc.md", "text", regions: [.init(kind: .toc, range: .init(0, 3)), .init(kind: .toc, range: .init(2, 4))])
        #expect(throws: LintWorkspaceError.self) { try LintAnalyzer.analyze(doc.document, context: doc.context, configuration: config) }
        let markers = "<!-- gmsetzer:toc:start -->\nold\n<!-- gmsetzer:toc:end -->\n\n## H\n"
        let empty = input("doc.md", markers, regions: [])
        #expect(try LintAnalyzer.analyze(empty.document, context: empty.context, configuration: config).findings.isEmpty)
    }

    @Test func includesCompareInvalidBytesExactlyAndRejectSubpartInteriors() throws {
        let source = lintParser().parse(bytes: [0xF0, 0x9F, 0x92, 0x0A]), main = input("doc.md", "bad\n", regions: [.init(kind: .include, range: .init(0, 4), inputs: [key("input.md")])])
        var inputContext = LintContext(); inputContext.generatedRegions = []
        let target = LintWorkspaceDocument(key: key("input.md"), document: source, context: inputContext)
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [main, target], isComplete: true), configuration: config(.includeSync))
        #expect(report.crossDocumentFindings.contains { $0.location.document == key("doc.md") })
        let split = input("doc.md", "bad\n", regions: [.init(kind: .include, range: .init(0, 4), inputs: [key("input.md")], inputRange: .init(1, 3))])
        var empty = LintContext(); empty.generatedRegions = []
        #expect(throws: LintWorkspaceError.self) {
            try LintWorkspaceAnalyzer.analyze(.init(documents: [split, .init(key: key("input.md"), document: source, context: empty)], isComplete: true), configuration: config(.includeSync))
        }
    }

    @Test func generatedInputsAreCountedWithinWorkspaceByteLimits() throws {
        var control = LintRunControl(); control.maximumWorkspaceBytes = 2
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("doc.md", "a")], generatedContent: [key("output.bin"): [1, 2]], isComplete: true), configuration: config(.buildSectionSync), control: control)
        #expect(report.completeness == .workspaceLimitReached)
    }

    @Test func tocUsesCallerSlugsAndCancellationAfterCallback() throws {
        let source = "<!-- gmsetzer:toc:start -->\n- [Map](#MAP)\n<!-- gmsetzer:toc:end -->\n\n## Map\n"
        let doc = input("doc.md", source, regions: nil), config = try config(.tocSync)
        let upper = try LintWorkspaceAnalyzer.analyze(.init(documents: [doc], isComplete: true, slugPolicy: .init(name: "uppercase") { $0.uppercased() }), configuration: config)
        #expect(upper.completeness == .complete && upper.documents[0].report.findings.isEmpty)
        let flag = Mutex(false)
        var control = LintRunControl(); control.isCancelled = { flag.withLock { $0 } }
        let policy = LintSlugPolicy(name: "cancel") { title in flag.withLock { $0 = true }; return title }
        let cancelled = try LintWorkspaceAnalyzer.analyze(.init(documents: [doc], isComplete: true, slugPolicy: policy), configuration: config, control: control)
        #expect(cancelled.completeness == .cancelled)
    }

    @Test func generatedDependenciesSurviveSuppressionsAndKeepSourceKeys() throws {
        let text = "<!-- gmsetzer-disable-file gmsetzer.lint.include-sync -->\n\nold\n"
        let lower = text.utf8.count - 4
        let main = input("doc.md", text, regions: [.init(kind: .include, range: .init(lower, text.utf8.count), inputs: [key("input.md")])])
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [main, input("input.md", "new\n")], isComplete: true), configuration: config(.includeSync))
        #expect(report.crossDocumentFindings.isEmpty && report.dependencies.count == 1)
        #expect(report.dependencies[0].target == key("input.md") && report.dependencies[0].kind == .include)
    }

    @Test func findingBudgetAndMissingContextRemainExplicit() throws {
        var control = LintRunControl(); control.maximumFindings = 0
        let report = try LintAnalyzer.analyze(lintParser().parse("## H\n"), configuration: config(.firstHeadingLevel), control: control)
        #expect(report.completeness == .findingLimitReached)
        let missing = try LintAnalyzer.analyze(lintParser().parse("# H\n"), configuration: config(.fileNameHeading))
        #expect(missing.skippedRules.first?.reason == .missingRequirement)
        #expect(LintRuleCatalog.builtIn.availability(of: .includeSync, in: .init()).reason == .workspaceScope)
    }
    @Test func malformedAndRepeatedGeneratedInputsAreExplained() throws {
        let regions: [LintGeneratedRegion] = [
            .init(kind: .include, range: .init(0, 4), inputs: [key("missing.md")]),
            .init(kind: .include, range: .init(4, 8), inputs: [key("input.md")]),
        ]
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("doc.md", "old\nold\n", regions: regions), input("input.md", "new\n")], isComplete: true), configuration: config(.includeSync))
        #expect(report.completeness == .incompleteContext && report.crossDocumentFindings.count == 1)
        #expect(report.crossDocumentFindings[0].finding.diagnostic.location == .source(SourceRange(4, 8)))
        #expect(report.dependencies.count == 2)
        let repeated = input("doc.md", "old\n", regions: [.init(kind: .catalog, range: .init(0, 4), inputs: [key("input.md"), key("input.md")])])
        let duplicate = try LintWorkspaceAnalyzer.analyze(.init(documents: [repeated, input("input.md", "# Title\n")], isComplete: true), configuration: config(.catalogSync))
        #expect(duplicate.completeness == .incompleteContext && duplicate.crossDocumentFindings.isEmpty)
    }

    @Test func boundsApplyToEmptyRegionsAndEmptyHeadings() throws {
        let tooMany = Array(repeating: LintValue.string("kept"), count: 257)
        let report = try LintAnalyzer.analyze(lintParser().parse(""), configuration: config(.headingCapitalization, [("exceptions", .array(tooMany))]))
        #expect(report.completeness == .incompleteContext)
        let samePoint = input("doc.md", "", regions: [.init(kind: .toc, range: .init(0, 0)), .init(kind: .toc, range: .init(0, 0))])
        #expect(throws: LintWorkspaceError.self) { try LintAnalyzer.analyze(samePoint.document, context: samePoint.context, configuration: config(.tocSync)) }
        let tooManyRegions = input("doc.md", "", regions: Array(repeating: .init(kind: .toc, range: .init(0, 0)), count: 1001))
        let limited = try LintAnalyzer.analyze(tooManyRegions.document, context: tooManyRegions.context, configuration: config(.tocSync))
        #expect(limited.completeness == .incompleteContext)
    }

    @Test func headingRulesKeepCRLFUnicodeAndProtectedInlineRanges() throws {
        for source in ["\u{FEFF}> ####### 😀\r\n", "- ####### é\r\n"] {
            let report = try LintAnalyzer.analyze(lintParser().parse(source), configuration: config(.headingLikeParagraph))
            let range = try #require(report.findings.first?.diagnostic.location.rangeForCompletionTest)
            #expect(report.source[range.lowerBound..<range.upperBound].elementsEqual(Array(repeating: UInt8(35), count: 7)))
            #expect(SourceIndex(report.source).utf16Range(for: range) != nil)
        }
        let allowed = try LintAnalyzer.analyze(lintParser().parse("# ~~Blue~~\n"), configuration: config(.headingFormatting, [("allowed", .array([.string("strikethrough")]))]))
        #expect(allowed.findings.isEmpty)
    }

    @Test func catalogPathsRoundTripWithoutDroppingTargetFilename() throws {
        let paths = ["docs/index.md", "docs", "doc.md", "docs/map.md", "über#map.md", "café/map?.md", "é.md", "mailto:blue.md"]
        for source in paths {
            for target in paths {
                let destination = try CompletionRule.relativeDestination(from: key(source), to: key(target))
                #expect(!destination.isEmpty)
                #expect(try WorkspaceDestination(destination, from: key(source)).target == key(target))
            }
        }
        #expect(try CompletionRule.relativeDestination(from: key("docs/index.md"), to: key("docs")) == "../docs")
    }

    @Test func exhaustedComparisonBudgetStopsBeforeLaterIncludesAreRead() throws {
        let source = String(repeating: "x", count: 1_000_000)
        let regions = (0..<18).map { index in
            LintGeneratedRegion(kind: .include, range: .init(index, index + 1), inputs: [key("input.md")],
                inputRange: index == 17 ? .init(1_000_001, 1_000_002) : nil)
        }
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("doc.md", String(repeating: "a", count: 18), regions: regions), input("input.md", source)], isComplete: true), configuration: config(.includeSync))
        #expect(report.completeness == .incompleteContext)
        #expect(report.crossDocumentFindings.count == 16)
        #expect(report.documents[0].report.skippedRules.first?.detail == "Generated comparison exceeds 16 MiB per rule and document.")
    }

    @Test func receiptIdentityKeysConsumeTheGlobalInputReferenceBudget() throws {
        let identity = LintSnapshotIdentity([])
        let identities = Dictionary(uniqueKeysWithValues: (0..<10_000).map { (key("i" + String($0)), identity) })
        let regions = (0..<11).map { LintGeneratedRegion(kind: .build, range: .init($0, $0 + 1), contentKey: key("out.bin"), inputSnapshots: identities) }
        let report = try LintWorkspaceAnalyzer.analyze(.init(documents: [input("doc.md", "abcdefghijk", regions: regions)], isComplete: true), configuration: config(.buildSectionSync))
        #expect(report.completeness == .workspaceLimitReached)
    }

    @Test func sharedAnchorBudgetStopsFurtherHostSlugCallbacks() throws {
        let calls = Mutex(0)
        let policy = LintSlugPolicy(name: "count") { title in calls.withLock { $0 += 1 }; return title }
        let workspace = try WorkspaceFacts(.init(documents: [input("a.md", String(repeating: "[x](a)\n", count: 100_000)), input("b.md", "# A\n\n# B\n\n# C\n")], isComplete: true, slugPolicy: policy), control: .init())
        #expect(try workspace.links(key("a.md")).count == 100_000)
        #expect(throws: LintUnsupportedSyntax.self) { try workspace.anchors(key("b.md")) }
        #expect(throws: LintUnsupportedSyntax.self) { try workspace.anchors(key("b.md")) }
        #expect(calls.withLock { $0 } == 1)
    }

}

private extension DiagnosticLocation {
    var rangeForCompletionTest: SourceRange? { if case .source(let range) = self { range } else { nil } }
}
