#if GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

/// Internal async experiment only. Arbitrary cancellation observers explicitly
/// select the serial oracle. Worker counts are never inferred from callbacks.
extension LintAnalyzer {
    static func prototype(_ document: Document, context: LintContext = .init(),
                          configuration: LintConfiguration, catalog: LintRuleCatalog = .builtIn,
                          options: LintPrototypeOptions, serialControl: LintRunControl? = nil) async throws -> LintReport {
        if let serialControl { return try analyze(document, context: context, configuration: configuration, catalog: catalog, control: serialControl) }
        let cancellation = LintPrototypeCancellation()
        return try await withTaskCancellationHandler {
            try await prototypeRun(document, context: context, configuration: configuration,
                catalog: catalog, control: options.control(cancellation), options: options).report
        } onCancel: { cancellation.cancel() }
    }
    static func prototypeRun(_ document: Document, context: LintContext, configuration: LintConfiguration,
                    catalog: LintRuleCatalog, control: LintRunControl, workspace: WorkspaceFacts? = nil, options: LintPrototypeOptions) async
        throws -> (report: LintReport, cross: [LintWorkspaceFinding]) {
        guard document.source.count >= options.minimumParallelBytes else {
            return try run(document, context: context, configuration: configuration,
                catalog: catalog, control: control, workspace: workspace)
        }
        // metricRules rejects these grammars before demanding metrics. The
        // direct pure kernel must not bypass that prerequisite or prepare facts
        // for a rule that would have declined the grammar without reading them.
        let declared = Set(context.extensions.map(RecommendedRule.asciiLowercased))
            .union([RecommendedRule.asciiLowercased(context.dialect.identifier)])
        guard declared.isDisjoint(with: RecommendedRule.foreignGrammars) else {
            return try run(document, context: context, configuration: configuration,
                catalog: catalog, control: control, workspace: workspace)
        }
#if GMSETZER_ANALYSIS_PROBE
        let totalTimer = AnalysisProbeTimer("document-total-inclusive")
        defer { totalTimer.stop() }
#endif
        let enabled = configuration.effectiveRules(for: context.key)
        var skipped: [LintSkippedRule] = []
        var runnable: [(rule: any LintRule, setting: LintEffectiveRule)] = []
        for setting in enabled {
            guard let rule = catalog.rule(for: setting.id) else {
                skipped.append(LintSkippedRule(rule: setting.id, reason: .unknownRule, detail: ""))
                continue
            }
            if let reason = skipReason(rule.descriptor, context: context, options: setting.options, workspace: workspace) {
                // Preset members that need an absent extension simply do not apply.
                if reason.reason == .missingExtension && setting.whenExtensionsPresent { continue }
                skipped.append(LintSkippedRule(rule: setting.id, reason: reason.reason, detail: reason.detail))
            } else {
                runnable.append((rule, setting))
            }
        }

        var completeness: LintCompleteness = skipped.isEmpty ? .complete : .incompleteContext
        var sink = LintSink(source: document.source, limit: control.findingLimit, isCancelled: control.isCancelled,
                            fixes: configuration.fixes)
        var directives: LintDirectives?
        if !runnable.isEmpty {
            let walk = LintWalk(document: document, context: context,
                                enabled: Set(runnable.map(\.setting.id)), workspace: workspace,
                                preferRecommendedIndex: runnable.contains { $0.rule is RecommendedRule })
            do {
#if GMSETZER_ANALYSIS_PROBE
                let timer = AnalysisProbeTimer("directives")
                defer { timer.stop() }
#endif
                directives = try LintDirectives(walk: walk, policy: configuration.directives,
                                               catalog: catalog, control: control)
                walk.directives = directives
                sink.directives = directives
            } catch LintStop.cancelled { completeness = .cancelled }
            catch LintStop.directiveLimit { completeness = .directiveLimitReached }
            // Unused suppressions can be judged only after all ordinary rules.
            let ordered = runnable.filter { $0.setting.id != .unusedSuppression }
                + runnable.filter { $0.setting.id == .unusedSuppression }
            var unusedSuppressionStarted = false
            var prepared = false
            var outcomes: [LintRuleID: LintRuleOutcome] = [:]
            var broadPrepared: RecommendedFacts.Prepared?
            var position = 0
            while position < ordered.count {
                let (rule, setting) = ordered[position]
                if options.broadRules, completeness != .cancelled, completeness != .directiveLimitReached,
                   let first = LintBroadJob.select(rule, setting: setting, options: options) {
                    var jobs = [first]
                    let window = min(16, max(1, options.windowSize))
                    for entry in ordered[(position + 1)..<min(position + window, ordered.count)] {
                        guard let job = LintBroadJob.select(entry.rule, setting: entry.setting, options: options) else { break }
                        jobs.append(job)
                    }
                    do {
                        guard !control.isCancelled() else { throw LintStop.cancelled }
                        if broadPrepared == nil {
                            let start = ContinuousClock.now
#if GMSETZER_TEXT_FACTS_PROTOTYPE
                            broadPrepared = await walk.recommended.preparePrototype(options: options)
#else
                            broadPrepared = walk.recommended.preparePrototype()
#endif
                            options.trace?("broad-preparation", start.duration(to: .now))
                        }
#if GMSETZER_METRIC_FACTS_PROTOTYPE
                        await walk.recommended.seedMetricPrototype(&broadPrepared!, jobs: jobs, options: options, isCancelled: control.isCancelled)
#else
                        walk.recommended.seedPrototype(&broadPrepared!, jobs: jobs, isCancelled: control.isCancelled)
#endif
                        try await LintBroadPrototype.run(jobs, prepared: broadPrepared!, options: options, isCancelled: control.isCancelled) { job, page in
                            let before = sink.findings.count
                            defer {
#if GMSETZER_ANALYSIS_PROBE
                                let timer = AnalysisProbeTimer("page-translation-check-inclusive", rule: job.setting.id.rawValue)
                                defer { timer.stop() }
#endif
                                assertTranslated(sink.findings[before...], rule: job.rule, catalog: catalog)
                            }
                            do {
#if GMSETZER_ANALYSIS_PROBE
                                let timer = AnalysisProbeTimer("ordered-commit-inclusive", rule: job.setting.id.rawValue)
                                defer { timer.stop() }
#endif
                                if page.outcome.overflow {
                                    try job.rule.check(walk, setting: job.setting, into: &sink)
                                } else {
                                    try page.outcome.commit(into: &sink)
                                    if let cursor = page.remainder { try job.remainder(from: cursor, facts: walk.recommended, sink: &sink) }
                                }
                            } catch let problem as LintUnsupportedSyntax {
                                skipped.append(LintSkippedRule(rule: job.setting.id, reason: .unsupportedSyntax,
                                                               detail: problem.detail, message: problem.message))
                                completeness = .incompleteContext
                            }
                        }
                    } catch LintStop.cancelled { completeness = .cancelled; break }
                    catch LintStop.findingLimit { completeness = .findingLimitReached; break }
                    position += jobs.count
                    continue
                }
                position += 1
                guard completeness != .cancelled && completeness != .directiveLimitReached else { break }
                if setting.id == .unusedSuppression && completeness != .complete { continue }
                do {
                    guard !control.isCancelled() else { throw LintStop.cancelled }
                    if setting.id == .unusedSuppression { unusedSuppressionStarted = true }
                    let before = sink.findings.count
                    defer { assertTranslated(sink.findings[before...], rule: rule, catalog: catalog) }
                    if !prepared, let kernel = rule as? RecommendedRule,
                       kernel.isParagraphMetric, setting.profile == .native {
                        prepared = true
                        // Demand at the first eligible rule, never as global
                        // preflight. Existing earlier metric consumers reuse
                        // this same analysis-local cache.
                        if case .success(let metrics) = Result(catching: { try walk.recommended.metrics(isCancelled: control.isCancelled) }) {
                            options.trace?("metric-preparation", walk.recommended.prototypeMetricPreparation)
                            let jobs = ordered.compactMap { rule, setting -> LintParagraphJob? in
                                guard let kernel = rule as? RecommendedRule,
                                      kernel.isParagraphMetric, setting.profile == .native else { return nil }
                                return .init(rule: kernel, setting: setting)
                            }
                            outcomes = await LintRuleOutcome.evaluate(metrics, source: document.source, jobs: jobs, options: options, isCancelled: control.isCancelled)
                        }
                    }
                    if let outcome = outcomes.removeValue(forKey: setting.id), !outcome.overflow {
                        let start = ContinuousClock.now
                        defer { options.trace?("merge", start.duration(to: .now)) }
                        try outcome.commit(into: &sink)
                    } else {
                        // Overflow is an uncommitted pure-kernel retry. The
                        // original finding quota and callback semantics apply.
#if GMSETZER_ANALYSIS_PROBE
                        let timer = AnalysisProbeTimer("serial-rule-inclusive", rule: setting.id.rawValue)
                        defer { timer.stop() }
#endif
                        try rule.check(walk, setting: setting, into: &sink)
                    }
                } catch LintStop.cancelled {
                    completeness = .cancelled
                    break
                } catch LintStop.findingLimit {
                    completeness = .findingLimitReached
                    break
                } catch let problem as LintUnsupportedSyntax {
                    skipped.append(LintSkippedRule(rule: setting.id, reason: .unsupportedSyntax,
                                                   detail: problem.detail, message: problem.message))
                    completeness = .incompleteContext
                }
            }
            // Early stops can bypass the final rule entirely. Report its
            // deferral once, without replacing an earlier prerequisite skip.
            if !unusedSuppressionStarted && completeness != .complete,
               runnable.contains(where: { $0.setting.id == .unusedSuppression }) {
                skipped.append(LintSkippedRule(rule: .unusedSuppression, reason: .incompleteRun,
                                               detail: completeness.rawValue))
            }
        }

#if GMSETZER_ANALYSIS_PROBE
        let finalTimer = AnalysisProbeTimer("final-assembly-inclusive")
        defer { finalTimer.stop() }
#endif
        let ordered = order(sink.findings)
        let findings = ordered.map { sink.findings[$0] }.filter { catalog.descriptor(for: $0.rule)?.scope != .workspace }
        let cross = ordered.compactMap { index -> LintWorkspaceFinding? in
            let finding = sink.findings[index]
            guard catalog.descriptor(for: finding.rule)?.scope == .workspace else { return nil }
            return LintWorkspaceFinding(finding: finding,
                location: .init(document: context.key!, location: finding.diagnostic.location),
                related: sink.workspaceRelated[index] ?? [])
        }
        let configurationIdentity = configuration.identity
#if GMSETZER_ANALYSIS_PROBE
        let reportTimer = AnalysisProbeTimer("diagnostic-report-inclusive")
#endif
        let diagnostics = try DiagnosticReport(source: document.source, provider: provider,
            providerVersion: version, dialect: context.dialect.identifier,
            configurationID: configurationIdentity, findings: findings.map(\.diagnostic))
#if GMSETZER_ANALYSIS_PROBE
        reportTimer.stop()
#endif
        return (LintReport(source: document.source, configurationIdentity: configurationIdentity,
                          findings: findings, completeness: completeness,
                          skippedRules: skipped.sorted { $0.rule < $1.rule },
                          directiveIssues: directives?.issues ?? [], diagnosticReport: diagnostics), cross)
    }

}
#endif
