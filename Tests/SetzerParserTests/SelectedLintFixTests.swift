import GMSetzer
import Testing

@Suite struct SelectedLintFixTests {
    @Test func workspaceNavigationRangesRequireRefreshAfterByteChanges() throws {
        let bytes = Array("first \n\nsecond \n".utf8), config = configuration()
        let key = try #require(LintDocumentKey(path: "a.md")), document = MarkdownParser().parse(bytes: bytes)
        var context = LintContext(); context.key = key
        let finding = try #require(try MarkdownLint.lint(bytes: bytes, context: context, configuration: config).findings.first { $0.rule == .trailingSpaces })
        let selection = LintFixSelection(document: key, snapshot: .init(bytes), finding: finding)
        for location in [DiagnosticLocation.source(.init(9, 12)), .line(start: 8)] {
            let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: document, context: context)], isComplete: true,
                navigation: [.init(source: .init(document: key, location: location), destination: "#target")])
            do {
                _ = try MarkdownLint.applySelected(bytes: bytes, selections: [selection], context: context, configuration: config, workspace: snapshot)
                Issue.record("Accepted stale caller navigation coordinates")
            } catch let error as MarkdownLintError { #expect(error.issue.code == .contextNeedsRefresh) }
        }
        let documentOnly = LintWorkspaceSnapshot(documents: [.init(key: key, document: document, context: context)], isComplete: true,
            navigation: [.init(source: .init(document: key, location: .document), destination: "#target")])
        #expect(try MarkdownLint.applySelected(bytes: bytes, selections: [selection], context: context, configuration: config, workspace: documentOnly).source != bytes)
    }
    @Test func workspaceRulesAndLocalSelectionsShareCompleteNativeContext() throws {
        let config = LintConfigurationCompiler.compile([.init(origin: "workspace-selected", preset: LintPreset.none, assignments: [
            .init(selector: LintRuleID.trailingSpaces.rawValue, setting: .init(enabled: true)),
            .init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: true))])]).configuration
        let parser = MarkdownParser(), bytes = Array("[x](b.md#target)\n\nbody \n".utf8)
        let key = try #require(LintDocumentKey(path: "a.md")), target = try #require(LintDocumentKey(path: "b.md"))
        var context = LintContext(); context.key = key
        let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: parser.parse(bytes: bytes), context: context),
            .init(key: target, document: parser.parse("# Target\n"))], isComplete: true)
        let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: config)
        #expect(report.completeness == .complete)
        let finding = try #require(report.documents.first { $0.key == key }?.report.findings.first { $0.rule == .trailingSpaces })
        let selection = LintFixSelection(document: key, snapshot: .init(bytes), finding: finding)
        let result = try MarkdownLint.applySelected(bytes: bytes, selections: [selection], context: context, configuration: config, workspace: snapshot)
        #expect(result.source == Array("[x](b.md#target)\n\nbody\n".utf8))
        #expect(result.report.skippedRules.isEmpty && result.report.completeness == .complete)
        #expect(throws: MarkdownLintError.self) {
            try MarkdownLint.applySelected(bytes: bytes, selections: [selection], context: context, configuration: config,
                workspace: .init(documents: snapshot.documents, isComplete: false))
        }
        #expect(throws: MarkdownLintError.self) {
            try MarkdownLint.applySelected(bytes: Array("stale\n".utf8), selections: [selection], context: context, configuration: config, workspace: snapshot)
        }
        var bound = context; bound.pasteFragment = .init(0, bytes.count)
        let boundSnapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: parser.parse(bytes: bytes), context: bound), snapshot.documents[1]], isComplete: true)
        do {
            _ = try MarkdownLint.applySelected(bytes: bytes, selections: [selection], context: context, configuration: config, workspace: boundSnapshot)
            Issue.record("Ignored workspace snapshot-bound context")
        } catch let error as MarkdownLintError { #expect(error.issue.code == .contextNeedsRefresh) }
    }
    private func configuration() -> LintConfiguration {
        LintConfigurationCompiler.compile([.init(origin: "selected-tests", assignments: [
            .init(selector: LintRuleID.trailingSpaces.rawValue, setting: .init(enabled: true))])]).configuration
    }
    @Test func oneFindingChangesOnlyItsOwnBytesAndReportOwnsCandidate() throws {
        let bytes = Array("first \n\nsecond \n".utf8), config = configuration()
        let report = try MarkdownLint.lint(bytes: bytes, configuration: config)
        let finding = try #require(report.findings.first { $0.rule == .trailingSpaces })
        let result = try MarkdownLint.applySelected(bytes: bytes,
            selections: [.init(snapshot: .init(bytes), finding: finding)], configuration: config)
        #expect(result.source == Array("first\n\nsecond \n".utf8))
        #expect(result.report.source == result.source)
        #expect(result.report.findings.filter { $0.rule == .trailingSpaces }.count == 1)
    }
    @Test func staleForeignAndInvalidFixSelectionsAreRefused() throws {
        let bytes = Array("body \n".utf8), config = configuration()
        let finding = try #require(try MarkdownLint.lint(bytes: bytes, configuration: config).findings.first { $0.rule == .trailingSpaces })
        let selections: [LintFixSelection] = [
            .init(snapshot: .init(Array("old \n".utf8)), finding: finding),
            .init(document: LintDocumentKey(path: "other.md"), snapshot: .init(bytes), finding: finding),
            .init(snapshot: .init(bytes), finding: finding, fixIndex: 999)]
        for selection in selections {
            do {
                _ = try MarkdownLint.applySelected(bytes: bytes, selections: [selection], configuration: config)
                Issue.record("Accepted invalid selection")
            } catch let error as MarkdownLintError { #expect(error.issue.code == .invalidSelection) }
        }
    }
    @Test func emptySelectionIsNoOpAndCancellationIsNotSuccess() throws {
        let bytes = Array("body \n".utf8)
        #expect(try MarkdownLint.applySelected(bytes: bytes, selections: [], configuration: configuration()).source == bytes)
        var control = LintRunControl(); control.isCancelled = { true }
        do {
            _ = try MarkdownLint.applySelected(bytes: bytes, selections: [], configuration: configuration(), control: control)
            Issue.record("Accepted cancellation")
        } catch let error as MarkdownLintError { #expect(error.issue.code == .cancelled) }
    }
    @Test func candidateRespectsSourceLimitAndSnapshotBoundContext() throws {
        let bytes = Array("body \n".utf8), config = configuration()
        var control = LintRunControl(); control.maximumWorkspaceBytes = 1
        do {
            _ = try MarkdownLint.applySelected(bytes: bytes, selections: [], configuration: config, control: control)
            Issue.record("Accepted oversized source")
        } catch let error as MarkdownLintError { #expect(error.issue.code == .sourceLimit) }
        var context = LintContext(); context.pasteFragment = .init(0, bytes.count)
        let report = try MarkdownLint.lint(bytes: bytes, context: context, configuration: config)
        let finding = try #require(report.findings.first { $0.rule == .trailingSpaces })
        do {
            _ = try MarkdownLint.applySelected(bytes: bytes, selections: [.init(snapshot: .init(bytes), finding: finding)],
                context: context, configuration: config)
            Issue.record("Accepted stale snapshot context")
        } catch let error as MarkdownLintError { #expect(error.issue.code == .contextNeedsRefresh) }
    }
}
