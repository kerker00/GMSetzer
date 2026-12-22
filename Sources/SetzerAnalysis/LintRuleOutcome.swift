#if GMSETZER_LINT_PROTOTYPE
import SetzerSyntax
import Synchronization

/// Explicit development controls, separate from the frozen synchronous API.
struct LintPrototypeOptions: Sendable {
    let workers: Int
    var maximumFindings = LintRunControl.defaultMaximumFindings
    var maximumDirectives = LintRunControl.defaultMaximumDirectives
    var candidateLimit = 256
    var candidateBytes = 64 << 10
    var schedulingSeed: UInt64 = 0
    var broadRules = true
    var windowSize = 16
    var minimumParallelBytes = 32 << 10
#if GMSETZER_TEXT_FACTS_PROTOTYPE
    var textFacts = true
#endif
#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
    var textProjection = true
#endif
#if GMSETZER_METRIC_FACTS_PROTOTYPE
    var metricFacts = true
    var metricMinimumRoots = 1024
    var metricBatchSize = 256
#endif
#if GMSETZER_RULE_SCHEDULING_PROTOTYPE
    var dynamicScheduling = true
#endif
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
    var preparedMessages = true
#endif
#if GMSETZER_WORD_REPETITION_PROTOTYPE
    var wordRepetition = true
#endif
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
    var completionHeadings = true
#endif
    var trace: (@Sendable (String, Duration) -> Void)?
    func control(_ cancellation: LintPrototypeCancellation) -> LintRunControl {
        var control = LintRunControl()
        control.maximumFindings = maximumFindings
        control.maximumDirectives = maximumDirectives
        control.isCancelled = { cancellation.isCancelled }
        return control
    }
}

/// The task cancellation handler sets this one atomic flag. Every existing
/// polling site remains active, with no arbitrary host observer in workers.
final class LintPrototypeCancellation: Sendable {
    private let cancelled = Atomic(false)
    var isCancelled: Bool { cancelled.load(ordering: .relaxed) }
    func cancel() { cancelled.store(true, ordering: .relaxed) }
}

struct LintParagraphJob: Sendable {
    let rule: RecommendedRule
    let setting: LintEffectiveRule
}

/// Count and logical payload caps bound speculative candidates, including ones
/// that will be suppressed. Source/fact COW storage is counted separately by RSS.
struct LintCandidateBudget {
    enum Stop: Error { case overflow }
    var remainingCount: Int
    var remainingBytes: Int
    mutating func charge(_ bytes: Int) throws {
        guard bytes <= remainingBytes else { throw Stop.overflow }
        remainingBytes -= bytes
    }
    mutating func message(_ message: DiagnosticMessage) throws {
        try charge(message.key.utf8.count); try charge(message.defaultText.utf8.count)
        for (key, value) in message.arguments { try charge(key.utf8.count); try valueBytes(value) }
    }
    mutating func valueBytes(_ value: SyntaxValue) throws {
        try charge(MemoryLayout<SyntaxValue>.stride)
        switch value {
        case .string(let text): try charge(text.utf8.count)
        case .array(let array): for value in array { try valueBytes(value) }
        case .object(let object): for (key, value) in object { try charge(key.utf8.count); try valueBytes(value) }
        default: break
        }
    }
    mutating func fixBytes(_ fix: SuggestedFix) throws {
        try charge(MemoryLayout<SuggestedFix>.stride)
        try message(fix.message)
        for edit in fix.edits {
            try charge(MemoryLayout<SuggestedEdit>.stride)
            try charge(edit.expected.count); try charge(edit.replacement.count)
        }
    }
    mutating func accept(_ finding: LintFinding) throws {
        guard remainingCount > 0 else { throw Stop.overflow }
        remainingCount -= 1
        try charge(MemoryLayout<LintFinding>.stride)
        let d = finding.diagnostic
        try charge(finding.rule.rawValue.utf8.count); try charge(finding.discriminator.utf8.count)
        try charge(d.provider.utf8.count); try charge(d.code.utf8.count); try message(d.message)
        for related in d.related {
            try charge(MemoryLayout<RelatedDiagnosticLocation>.stride)
            if let text = related.message { try message(text) }
        }
        for fix in d.fixes { try fixBytes(fix) }
        for descriptor in finding.fixes {
            try charge(MemoryLayout<LintFixDescriptor>.stride)
            try charge(descriptor.safety.rawValue.utf8.count)
            if let reason = descriptor.reason { try message(reason) }
            for consent in descriptor.consent { try charge(consent.rawValue.utf8.count) }
            try fixBytes(descriptor.fix)
        }
    }
}

/// Uncommitted rule output, never a shared sink or mutable facts object.
struct LintRuleOutcome: Sendable {
    let findings: [LintFinding]
    let terminal: (any Error)?
    let overflow: Bool

    func commit(into sink: inout LintSink) throws {
        for finding in findings { try sink.emit(finding) }
        if let terminal { throw terminal }
    }

    /// Terminal messages are retained output too. Unknown error payloads use
    /// the original serial rule before any part of a whole outcome commits.
    static func failed(_ error: any Error, sink: LintSink) -> Self {
        do {
            var budget = sink.recording!
            if let problem = error as? LintUnsupportedSyntax {
                try budget.charge(MemoryLayout<LintUnsupportedSyntax>.stride)
                try budget.message(problem.message)
            } else if !(error is LintStop) && !(error is DiagnosticError) {
                throw LintCandidateBudget.Stop.overflow
            }
            return .init(findings: sink.findings, terminal: error, overflow: false)
        } catch { return .init(findings: [], terminal: nil, overflow: true) }
    }

    static func record(_ job: LintParagraphJob, metrics: MetricFacts, source: [UInt8], options: LintPrototypeOptions, isCancelled: @escaping @Sendable () -> Bool) -> Self {
        var sink = LintSink(source: source, limit: 0, isCancelled: isCancelled)
        sink.recording = .init(remainingCount: max(0, options.candidateLimit), remainingBytes: max(0, options.candidateBytes))
        do {
            try job.rule.paragraphMetrics(metrics, job.setting, &sink)
            return .init(findings: sink.findings, terminal: nil, overflow: false)
        } catch is LintCandidateBudget.Stop {
            return .init(findings: [], terminal: nil, overflow: true)
        } catch {
            return failed(error, sink: sink)
        }
    }

    // Four worker reservations across all prototype calls, including nested or
    // concurrent document callers. No worker waits for another worker's facts.
    static let availableWorkers = Mutex(4)

    static func evaluate(_ metrics: MetricFacts, source: [UInt8], jobs: [LintParagraphJob], options: LintPrototypeOptions, isCancelled: @escaping @Sendable () -> Bool) async -> [LintRuleID: Self] {
        var ordered = jobs
        if options.schedulingSeed != 0 {
            var seed = options.schedulingSeed
            for i in ordered.indices.reversed() {
                seed = seed &* 6364136223846793005 &+ 1
                ordered.swapAt(i, Int(seed % UInt64(i + 1)))
            }
        } else {
            // Repetition scans every word and maintains a dictionary. Schedule
            // this generally heavier family first, independent of corpus bytes.
            ordered.sort { $0.rule.id == .wordRepetition && $1.rule.id != .wordRepetition }
        }
        let requested = min(4, max(1, options.workers), ordered.count)
        let reserved = requested > 1 ? availableWorkers.withLock { available -> Int in
            guard available >= requested else { return 0 }
            available -= requested; return requested
        } : 0
        defer { if reserved > 0 { availableWorkers.withLock { $0 += reserved } } }
        let start = ContinuousClock.now
        options.trace?("workers-start", .zero)
        defer { options.trace?("worker-wall", start.duration(to: .now)) }
        guard reserved > 1 else {
            return Dictionary(uniqueKeysWithValues: ordered.map { ($0.setting.id, record($0, metrics: metrics, source: source, options: options, isCancelled: isCancelled)) })
        }
        let immutableJobs = ordered
        return await withTaskGroup(of: [(LintRuleID, Self)].self) { group in
            // Bounded workers consume strided queues; no task per enabled rule.
            for worker in 0..<reserved {
                group.addTask {
                    var results: [(LintRuleID, Self)] = []
                    for i in stride(from: worker, to: immutableJobs.count, by: reserved) {
                        let job = immutableJobs[i]
                        results.append((job.setting.id, record(job, metrics: metrics, source: source, options: options, isCancelled: isCancelled)))
                    }
                    return results
                }
            }
            var results: [LintRuleID: Self] = [:]
            for await batch in group { for (id, result) in batch { results[id] = result } }
            return results
        }
    }
}
#endif
