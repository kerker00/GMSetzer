#if GMSETZER_PARSER_PROBE
import SetzerSyntax

enum ParserProbePhase: Int, CaseIterable {
    case transformCallbacks
    case transformBoundaryChecks
    case utf8Copy
    case blockInitAndLineScan
    case blockTotalInclusive
    case preInlineTransforms
    case inlineTotalInclusive
    case postInlineTransforms
    case renderingPolicy
    case parseTotalInclusive
    case inlineReferenceAndRulePreparation
    case inlineRebuildSetup
    case inlineTriggerScan
    case inlineProjection
    case inlineKernel
    case inlineItemSyntax
    case inlineEmissionInclusive
    case inlineLoopInclusive
    case inlineBlockTokenRemap
    case inlineBuildValidation
    case blockBuildValidation
    var name: String { Self.names[rawValue] }
    private static let names = ["transform-callbacks", "transform-boundary-checks", "utf8-copy", "block-init-and-line-scan", "block-total-inclusive", "pre-inline-transforms", "inline-total-inclusive", "post-inline-transforms", "rendering-policy", "parse-total-inclusive", "inline-reference-and-rule-preparation", "inline-rebuild-setup", "inline-trigger-scan", "inline-projection", "inline-kernel", "inline-item-syntax", "inline-emission-inclusive", "inline-loop-inclusive", "inline-block-token-remap", "inline-build-validation", "block-build-validation"]
}

/// One synchronous parse owns this diagnostic recorder. It never crosses into
/// callbacks or another parse. Inclusive intervals are explicitly named.
final class ParserPhaseTrace {
    private var values = Array(repeating: Duration.zero, count: ParserProbePhase.allCases.count)
    var phases: [String: Duration] {
        var result = Dictionary(uniqueKeysWithValues: ParserProbePhase.allCases.map { ($0.name, values[$0.rawValue]) })
        for (key, value) in callbacks { result["callback:" + key] = value }
        for (key, value) in checks { result["checks:" + key] = value }
        return result
    }
    private var callbacks: [String: Duration] = [:], checks: [String: Duration] = [:]
    var unchangedTransforms = 0, checkedTransforms = 0, rejectedTransforms = 0
    func transformCallback<T>(_ key: String, _ operation: () throws -> T) rethrows -> T {
        let start = ContinuousClock.now
        defer { let duration = start.duration(to: .now); record(.transformCallbacks, duration); callbacks[key, default: .zero] += duration }
        return try operation()
    }
    func transformChecks<T>(_ key: String, _ operation: () -> T) -> T {
        let start = ContinuousClock.now
        defer { let duration = start.duration(to: .now); record(.transformBoundaryChecks, duration); checks[key, default: .zero] += duration }
        return operation()
    }
    var projectedBytes = 0, provisionalItems = 0, emittedNodes = 0
    var counts: [String: Int] = [:]
    var jobs: [Duration] = []
    @inline(__always) func record(_ phase: ParserProbePhase, _ duration: Duration) { values[phase.rawValue] += duration }
    @inline(__always)
    func measure<T>(_ phase: ParserProbePhase, _ operation: () throws -> T) rethrows -> T {
        let start = ContinuousClock.now
        defer { record(phase, start.duration(to: .now)) }
        return try operation()
    }
}

extension MarkdownParser {
    /// Development instrumentation only; normal parse and extension dispatch
    /// remain the oracle. Intervals include recorder overhead and are not an
    /// acceptance benchmark or a prediction of parallel speedup.
    func probeParse(_ text: String) -> (document: Document, phases: [String: Duration], counts: [String: Int], jobs: [Duration]) {
        let probe = ParserPhaseTrace(), start = ContinuousClock.now
        let bytes = probe.measure(.utf8Copy) { Array(text.utf8) }
        var parser = probe.measure(.blockInitAndLineScan) {
            BlockParser(source: bytes, registry: registry, limits: limits, collectSyntaxDetails: collectSyntaxDetails)
        }
        parser.phaseProbe = probe
        var document: Document
        if usesCoreDraft {
            parser.deferText = true
            let draft = probe.measure(.blockTotalInclusive) { parser.parseDraft() }
            probe.counts["block-nodes"] = draft.nodes.count
            document = probe.measure(.inlineTotalInclusive) { parseInlinesProbed(draft, probe: probe) }
        } else {
            document = probe.measure(.blockTotalInclusive) { parser.parse() }
            probe.counts["block-nodes"] = document.nodes.count
            document = probe.measure(.preInlineTransforms) { applyTransformsProbed(to: document, probe: probe) }
            document = probe.measure(.inlineTotalInclusive) { parseInlinesProbed(document, probe: probe) }
        }
        document = probe.measure(.postInlineTransforms) { applyTransformsProbed(to: document, afterInlines: true, probe: probe) }
        let policy = registry.renderingPolicy
        document = probe.measure(.renderingPolicy) { policy.isEmpty ? document : document.with(renderingPolicy: policy) }
        probe.counts["nodes"] = document.nodes.count
        probe.counts["tokens"] = document.tokens?.count ?? 0
        probe.counts["transform-unchanged"] = probe.unchangedTransforms
        probe.counts["transform-checked"] = probe.checkedTransforms
        probe.counts["transform-rejected"] = probe.rejectedTransforms
        probe.counts["inline-jobs"] = probe.jobs.count
        probe.counts["inline-projected-bytes"] = probe.projectedBytes
        probe.counts["inline-provisional-items"] = probe.provisionalItems
        probe.counts["inline-emitted-nodes"] = probe.emittedNodes
        probe.record(.parseTotalInclusive, start.duration(to: .now))
        return (document, probe.phases, probe.counts, probe.jobs)
    }
}
#endif
