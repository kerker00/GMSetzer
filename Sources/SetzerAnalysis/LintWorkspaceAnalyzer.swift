import SetzerSyntax

/// Pure joint analysis of caller-supplied parses and facts. No reparse or I/O.
public enum LintWorkspaceAnalyzer {
    /// Rejects ambiguous identities and invalid supplied navigation locations.
    /// Budget/cancellation stops return a partial report with explicit status.
    public static func analyze(_ snapshot: LintWorkspaceSnapshot, configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> WorkspaceLintReport {
        func stopped(_ status: LintCompleteness, _ detail: String) -> WorkspaceLintReport {
            .init(documents: [], crossDocumentFindings: [], dependencies: [], completeness: status, issues: [detail])
        }
        if control.isCancelled() { return stopped(.cancelled, "Cancelled before workspace indexing.") }
        let documentLimit = max(0, min(control.maximumDocuments, LintRunControl.defaultMaximumDocuments))
        let byteLimit = max(0, min(control.maximumWorkspaceBytes, LintRunControl.defaultMaximumWorkspaceBytes))
        guard snapshot.documents.count <= documentLimit else { return stopped(.workspaceLimitReached, "Workspace document limit reached.") }
        guard snapshot.resources.count <= 100_000, snapshot.linkReceipts.count <= 100_000,
              (snapshot.navigation?.count ?? 0) <= 100_000, snapshot.generatedContent.count <= 100_000 else { return stopped(.workspaceLimitReached, "Workspace fact limit reached.") }
        var bytes = 0, nodes = 0, factBytes = 0, regions = 0, inputs = 0
        for input in snapshot.documents {
            if control.isCancelled() { return stopped(.cancelled, "Cancelled during workspace preflight.") }
            guard input.document.source.count <= byteLimit - bytes,
                  input.document.nodes.count <= 1_000_000 - nodes,
                  input.key.rawValue.utf8.count <= 4096 else { return stopped(.workspaceLimitReached, "Workspace source, node or key limit reached.") }
            bytes += input.document.source.count; nodes += input.document.nodes.count
        }
        for (key, content) in snapshot.generatedContent {
            if control.isCancelled() { return stopped(.cancelled, "Cancelled during generated-content preflight.") }
            guard content.count <= byteLimit - bytes, key.rawValue.utf8.count <= 4096 else { return stopped(.workspaceLimitReached, "Workspace generated-content byte/key limit reached.") }
            bytes += content.count
        }
        for input in snapshot.documents {
            for region in input.context.generatedRegions ?? [] {
                if control.isCancelled() { return stopped(.cancelled, "Cancelled during generated-region preflight.") }
                regions += 1
                guard regions <= 100_000, region.inputs.count <= 100_000 - inputs, region.inputSnapshots.count <= 10_000 else { return stopped(.workspaceLimitReached, "Workspace generated-region input limit reached.") }
                inputs += region.inputs.count
                guard region.inputSnapshots.count <= 100_000 - inputs else { return stopped(.workspaceLimitReached, "Workspace generated-region input limit reached.") }
                inputs += region.inputSnapshots.count
                for key in region.inputs + Array(region.inputSnapshots.keys) + (region.contentKey.map { [$0] } ?? []) {
                    let count = key.rawValue.utf8.count
                    guard count <= 4096, count <= (16 << 20) - factBytes else { return stopped(.workspaceLimitReached, "Workspace generated-input key limit reached.") }
                    factBytes += count
                }
            }
        }
        for count in snapshot.resources.map({ $0.key.rawValue.utf8.count })
            + snapshot.linkReceipts.map({ $0.destination.utf8.count })
            + (snapshot.navigation ?? []).map({ $0.destination.utf8.count }) {
            if control.isCancelled() { return stopped(.cancelled, "Cancelled during workspace fact preflight.") }
            guard count <= 4096, count <= (16 << 20) - factBytes else { return stopped(.workspaceLimitReached, "Workspace fact spelling limit reached.") }
            factBytes += count
        }
        let workspace: WorkspaceFacts
        do { workspace = try WorkspaceFacts(snapshot, control: control) }
        catch LintStop.cancelled { return stopped(.cancelled, "Cancelled during workspace indexing.") }
        var reports: [LintDocumentReport] = [], cross: [LintWorkspaceFinding] = []
        var completeness: LintCompleteness = snapshot.isComplete ? .complete : .incompleteContext
        for input in workspace.documents {
            if control.isCancelled() { completeness = .cancelled; break }
            let result = try LintAnalyzer.run(input.document, context: workspace.byKey[input.key]!.context,
                configuration: configuration, catalog: catalog, control: control, workspace: workspace)
            reports.append(.init(key: input.key, report: result.report)); cross.append(contentsOf: result.cross)
            if result.report.completeness == .cancelled { completeness = .cancelled; break }
            // Preserve the most consequential stop reason across documents.
            if Self.rank(result.report.completeness) > Self.rank(completeness) { completeness = result.report.completeness }
        }
        return .init(documents: reports, crossDocumentFindings: cross, dependencies: workspace.dependencies,
            completeness: completeness, issues: snapshot.isComplete ? [] : ["The supplied workspace inventory is partial."])
    }
    private static func rank(_ status: LintCompleteness) -> Int {
        switch status {
        case .complete: 0
        case .incompleteContext: 1
        case .findingLimitReached: 2
        case .directiveLimitReached: 3
        case .workspaceLimitReached: 4
        case .cancelled: 5
        default: 1
        }
    }
}
