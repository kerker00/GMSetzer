#if GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

extension LintWorkspaceAnalyzer {
    static func prototype(_ snapshot: LintWorkspaceSnapshot, configuration: LintConfiguration,
                          catalog: LintRuleCatalog = .builtIn, options: LintPrototypeOptions,
                          serialControl: LintRunControl? = nil) async throws -> WorkspaceLintReport {
        if let serialControl { return try analyze(snapshot, configuration: configuration, catalog: catalog, control: serialControl) }
        let cancellation = LintPrototypeCancellation()
        return try await withTaskCancellationHandler {
            try await prototypeWorkspaceRun(snapshot, configuration: configuration,
                catalog: catalog, options: options, control: options.control(cancellation))
        } onCancel: { cancellation.cancel() }
    }

    private static func prototypeWorkspaceRun(_ snapshot: LintWorkspaceSnapshot, configuration: LintConfiguration,
                    catalog: LintRuleCatalog, options: LintPrototypeOptions, control: LintRunControl) async throws -> WorkspaceLintReport {
        func stopped(_ status: LintCompleteness, _ code: LintWorkspaceIssueCode) -> WorkspaceLintReport {
            .init(documents: [], crossDocumentFindings: [], dependencies: [], completeness: status, codedIssues: [.init(code)])
        }
        if control.isCancelled() { return stopped(.cancelled, .cancelledBeforeIndexing) }
        let documentLimit = max(0, min(control.maximumDocuments, LintRunControl.defaultMaximumDocuments))
        let byteLimit = max(0, min(control.maximumWorkspaceBytes, LintRunControl.defaultMaximumWorkspaceBytes))
        guard snapshot.documents.count <= documentLimit else { return stopped(.workspaceLimitReached, .documentLimitReached) }
        guard snapshot.resources.count <= 100_000, snapshot.linkReceipts.count <= 100_000,
              (snapshot.navigation?.count ?? 0) <= 100_000, snapshot.generatedContent.count <= 100_000 else { return stopped(.workspaceLimitReached, .factLimitReached) }
        var bytes = 0, nodes = 0, factBytes = 0, regions = 0, inputs = 0
        for input in snapshot.documents {
            if control.isCancelled() { return stopped(.cancelled, .cancelledDuringPreflight) }
            guard input.document.source.count <= byteLimit - bytes,
                  input.document.nodes.count <= 1_000_000 - nodes,
                  input.key.rawValue.utf8.count <= 4096 else { return stopped(.workspaceLimitReached, .sourceLimitReached) }
            bytes += input.document.source.count; nodes += input.document.nodes.count
        }
        for (key, content) in snapshot.generatedContent {
            if control.isCancelled() { return stopped(.cancelled, .cancelledDuringGeneratedContentPreflight) }
            guard content.count <= byteLimit - bytes, key.rawValue.utf8.count <= 4096 else { return stopped(.workspaceLimitReached, .generatedContentLimitReached) }
            bytes += content.count
        }
        for input in snapshot.documents {
            for region in input.context.generatedRegions ?? [] {
                if control.isCancelled() { return stopped(.cancelled, .cancelledDuringGeneratedRegionPreflight) }
                regions += 1
                guard regions <= 100_000, region.inputs.count <= 100_000 - inputs, region.inputSnapshots.count <= 10_000 else { return stopped(.workspaceLimitReached, .generatedRegionInputLimitReached) }
                inputs += region.inputs.count
                guard region.inputSnapshots.count <= 100_000 - inputs else { return stopped(.workspaceLimitReached, .generatedRegionInputLimitReached) }
                inputs += region.inputSnapshots.count
                for key in region.inputs + Array(region.inputSnapshots.keys) + (region.contentKey.map { [$0] } ?? []) {
                    let count = key.rawValue.utf8.count
                    guard count <= 4096, count <= (16 << 20) - factBytes else { return stopped(.workspaceLimitReached, .generatedInputKeyLimitReached) }
                    factBytes += count
                }
            }
        }
        for count in snapshot.resources.map({ $0.key.rawValue.utf8.count })
            + snapshot.linkReceipts.map({ $0.destination.utf8.count })
            + (snapshot.navigation ?? []).map({ $0.destination.utf8.count }) {
            if control.isCancelled() { return stopped(.cancelled, .cancelledDuringFactPreflight) }
            guard count <= 4096, count <= (16 << 20) - factBytes else { return stopped(.workspaceLimitReached, .factSpellingLimitReached) }
            factBytes += count
        }
#if GMSETZER_ANALYSIS_PROBE
        let indexingTimer = AnalysisProbeTimer("workspace-indexing")
#endif
        let workspace: WorkspaceFacts
        do { workspace = try WorkspaceFacts(snapshot, control: control) }
        catch LintStop.cancelled { return stopped(.cancelled, .cancelledDuringIndexing) }
#if GMSETZER_TEXT_FACTS_PROTOTYPE
        workspace.textFacts = options.textFacts
#endif
#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
        workspace.textProjection = options.textProjection
#endif
#if GMSETZER_ANALYSIS_PROBE
        indexingTimer.stop()
#endif
        var reports: [LintDocumentReport] = [], cross: [LintWorkspaceFinding] = []
        var completeness: LintCompleteness = snapshot.isComplete ? .complete : .incompleteContext
        for input in workspace.documents {
            if control.isCancelled() { completeness = .cancelled; break }
            let result = try await LintAnalyzer.prototypeRun(input.document, context: workspace.byKey[input.key]!.context,
                configuration: configuration, catalog: catalog, control: control, workspace: workspace, options: options)
            reports.append(.init(key: input.key, report: result.report)); cross.append(contentsOf: result.cross)
            if result.report.completeness == .cancelled { completeness = .cancelled; break }
            // Preserve the most consequential stop reason across documents.
            if Self.rank(result.report.completeness) > Self.rank(completeness) { completeness = result.report.completeness }
        }
        return .init(documents: reports, crossDocumentFindings: cross, dependencies: workspace.dependencies,
            completeness: completeness, codedIssues: snapshot.isComplete ? [] : [.init(.partialInventory)])
    }
}
#endif
