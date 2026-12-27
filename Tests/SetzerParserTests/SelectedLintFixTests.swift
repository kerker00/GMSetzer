import GMSetzer
import Testing

@Suite struct SelectedLintFixTests {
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
