import BenchmarkCorpus
import Foundation
import GMSetzer
import Testing

struct WorkspaceLintWorkloadTests {
    @Test func closedRingHasExactGraphAndFinding() throws {
        let inputs = WorkspaceLintWorkload.inputs(count: 12)
        let documents = try WorkspaceLintWorkload.parse(inputs)
        let configuration = WorkspaceLintWorkload.configuration()
        #expect(configuration.issues.isEmpty)
        #expect(Set(inputs.map(\.key)).count == 12)
        #expect(documents.allSatisfy { $0.diagnostics.isEmpty })
        let snapshot = WorkspaceLintWorkload.snapshot(inputs, documents: documents)
        let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration.configuration)
        #expect(WorkspaceLintWorkload.eligible(report, count: 12))
        #expect(report.dependencies.filter { $0.kind == .link }.count == 13)
        #expect(report.dependencies.filter { $0.kind == .navigation }.count == 12)
        #expect(report.dependencies.filter { $0.kind == .include }.count == 12)
        #expect(report.dependencies.filter { $0.kind == .build }.count == 12)
        #expect(report.crossDocumentFindings.first?.location.document == WorkspaceLintWorkload.key(0))
        #expect(inputs.map(\.source) == WorkspaceLintWorkload.inputs(count: 12).map(\.source))
    }

    @Test func missingReceiptAndPartialInventoryCannotQualify() throws {
        let inputs = WorkspaceLintWorkload.inputs(count: 3)
        let snapshot = WorkspaceLintWorkload.snapshot(inputs, documents: try WorkspaceLintWorkload.parse(inputs))
        for complete in [true, false] {
            let incomplete = LintWorkspaceSnapshot(documents: snapshot.documents, resources: snapshot.resources,
                generatedContent: snapshot.generatedContent, isComplete: complete, navigation: snapshot.navigation)
            let report = try LintWorkspaceAnalyzer.analyze(incomplete,
                configuration: WorkspaceLintWorkload.configuration().configuration)
            #expect(!WorkspaceLintWorkload.eligible(report, count: 3))
            #expect(report.completeness != .complete)
        }
    }

    @Test func staleBuildOutputIsDetected() throws {
        let inputs = WorkspaceLintWorkload.inputs(count: 3)
        let snapshot = WorkspaceLintWorkload.snapshot(inputs, documents: try WorkspaceLintWorkload.parse(inputs))
        let changed = LintWorkspaceSnapshot(documents: snapshot.documents, resources: snapshot.resources,
            linkReceipts: snapshot.linkReceipts, generatedContent: [WorkspaceLintWorkload.key(10_000): Array("wrong\n".utf8)],
            isComplete: true, navigation: snapshot.navigation)
        let report = try LintWorkspaceAnalyzer.analyze(changed,
            configuration: WorkspaceLintWorkload.configuration().configuration)
        #expect(report.completeness == .complete)
        #expect(report.crossDocumentFindings.filter { $0.finding.rule == .buildSectionSync }.count == 3)
        #expect(!WorkspaceLintWorkload.eligible(report, count: 3))
    }

    @Test func metadataAndAnchorChangesProduceFindings() throws {
        let inputs = WorkspaceLintWorkload.inputs(count: 3)
        var documents = try WorkspaceLintWorkload.parse(inputs)
        let parser = try NativeLintWorkload.parser()
        // Same-width changes retain valid supplied source ranges.
        documents[1] = parser.parse(inputs[1].source
            .replacingOccurrences(of: "id: record-1", with: "id: record-0")
            .replacingOccurrences(of: "# Record 1", with: "# Broken 1"))
        let report = try LintWorkspaceAnalyzer.analyze(
            WorkspaceLintWorkload.snapshot(inputs, documents: documents),
            configuration: WorkspaceLintWorkload.configuration().configuration)
        #expect(report.completeness == .complete)
        #expect(report.crossDocumentFindings.filter { $0.finding.rule == .crossFileUniqueFrontmatter }.count == 2)
        #expect(report.crossDocumentFindings.filter { $0.finding.rule == .crossFileLinks }.count == 2)
        #expect(report.crossDocumentFindings.filter { $0.finding.rule == .includeSync }.count == 1)
        #expect(!WorkspaceLintWorkload.eligible(report, count: 3))
    }

    @Test func documentLimitCannotQualify() throws {
        let inputs = WorkspaceLintWorkload.inputs(count: 3)
        var control = LintRunControl()
        control.maximumDocuments = 2
        let report = try LintWorkspaceAnalyzer.analyze(
            WorkspaceLintWorkload.snapshot(inputs, documents: try WorkspaceLintWorkload.parse(inputs)),
            configuration: WorkspaceLintWorkload.configuration().configuration, control: control)
        #expect(report.completeness == .workspaceLimitReached)
        #expect(!WorkspaceLintWorkload.eligible(report, count: 3))
    }
}
