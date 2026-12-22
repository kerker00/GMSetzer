#if GMSETZER_LINT_PROTOTYPE
import SetzerSyntax
#if GMSETZER_RULE_SCHEDULING_PROTOTYPE
import Synchronization

/// Ascending claims ensure the commit frontier is assigned before later jobs.
/// A producer blocked on a later page cannot strand an unassigned earlier job.
private final class LintBroadJobQueue: Sendable {
    private let cursor = Mutex(0)
    private let count: Int
    init(count: Int) { self.count = count }
    func take() -> Int? {
        cursor.withLock { next in
            guard next < count else { return nil }
            let result = next; next += 1
            return result
        }
    }
}
#endif

extension RecommendedRule {
    private static let serialPrototypeIDs = Set(frontmatter.map { $0.descriptor.id })
        .union([LintRuleID.frontmatterDuplicateKey, .tokenBudget])
    var isBroadPrototypeRule: Bool { !Self.serialPrototypeIDs.contains(id) }
}

struct LintBroadJob: Sendable {
    private enum Kernel: Sendable {
        case recommended(RecommendedRule)
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
        case completion(CompletionRule)
#endif
    }
    private let kernel: Kernel
    let setting: LintEffectiveRule
    init(rule: RecommendedRule, setting: LintEffectiveRule) { kernel = .recommended(rule); self.setting = setting }
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
    init(rule: CompletionRule, setting: LintEffectiveRule) { kernel = .completion(rule); self.setting = setting }
#endif
    var rule: any LintRule {
        switch kernel {
        case .recommended(let rule): rule
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
        case .completion(let rule): rule
#endif
        }
    }
    private var recommended: RecommendedRule? {
        if case .recommended(let rule) = kernel { return rule }
        return nil
    }
    static func select(_ rule: any LintRule, setting: LintEffectiveRule, options: LintPrototypeOptions) -> Self? {
        guard setting.profile == .native else { return nil }
        if let rule = rule as? RecommendedRule, rule.isBroadPrototypeRule { return .init(rule: rule, setting: setting) }
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
        if options.completionHeadings, let rule = rule as? CompletionRule, rule.isHeadingPrototypeRule {
            return .init(rule: rule, setting: setting)
        }
#endif
        return nil
    }
    var needsMetrics: Bool { recommended?.prototypeNeedsMetrics(setting) == true }
    var streams: Bool {
        guard recommended != nil else { return false }
        return setting.id == .lineContinuationBreak || setting.id == .hardBreakSpaces
            || setting.id == .flavorCompatibility
    }
    /// Resolve the audited concrete kernel once, outside the per-node loop.
    var stream: LintBroadStream? {
        guard streams, let rule = recommended else { return nil }
        return LintBroadStream(rule: rule, setting: setting)
    }
    func check(_ walk: LintWalk, options: LintPrototypeOptions, sink: inout LintSink) throws {
        switch kernel {
        case .recommended(let rule):
#if GMSETZER_WORD_REPETITION_PROTOTYPE
            if options.wordRepetition, rule.id == .wordRepetition, setting.profile == .native {
                try rule.wordRepetitionPrototype(walk.recommended, setting, &sink)
            } else { try rule.check(walk, setting: setting, into: &sink) }
#else
            try rule.check(walk, setting: setting, into: &sink)
#endif
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
        case .completion(let rule):
            options.trace?("completion-heading-worker:" + setting.id.rawValue, .zero)
            try rule.check(walk, setting: setting, into: &sink)
#endif
        }
    }
    func remainder(from cursor: Int, facts: RecommendedFacts, sink: inout LintSink) throws {
        guard let stream else { preconditionFailure("Only audited single-item streams have cursors") }
        try stream.remainder(from: cursor, facts: facts, sink: &sink)
    }
}

/// Private per-job values. No enum/existential kernel lookup for every node.
struct LintBroadStream: Sendable {
    private let rule: RecommendedRule
    private let setting: LintEffectiveRule
    fileprivate init(rule: RecommendedRule, setting: LintEffectiveRule) {
        self.rule = rule; self.setting = setting
    }
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
    var messages: LintPreparedRuleMessages { LintPreparedRuleMessages(rule, setting: setting) }
#endif
    func prepare(_ facts: RecommendedFacts) throws {
        if setting.id == .flavorCompatibility { try rule.codeHTMLPrerequisites(facts, setting) }
    }
    func nodes(_ facts: RecommendedFacts) -> [Int] {
        setting.id == .flavorCompatibility ? facts.indices : facts.nodes(setting.id == .hardBreakSpaces ? .hardBreak : .softBreak)
    }
    func item(_ index: Int, facts: RecommendedFacts, policy: RecommendedRule.FlavorPolicy, sink: inout LintSink) throws {
        if setting.id == .flavorCompatibility { try rule.flavorItem(facts, setting, &sink, index: index, policy: policy) }
        else { try rule.breakSpaceItem(facts, setting, &sink, index: index) }
    }
    func remainder(from cursor: Int, facts: RecommendedFacts, sink: inout LintSink) throws {
        let values = nodes(facts), policy = RecommendedRule.FlavorPolicy(setting)
        for position in cursor..<values.count { try item(values[position], facts: facts, policy: policy, sink: &sink) }
    }
}

/// One queued page and at most one producer-owned page per job. A terminal
/// oversized item carries its cursor for serial continuation without replay.
struct LintBroadPage: Sendable {
    let outcome: LintRuleOutcome
    let finished: Bool
    var remainder: Int? = nil
}

actor LintPageChannel {
#if GMSETZER_ANALYSIS_PROBE
    private let rule: String
    init(rule: String = "") { self.rule = rule }
#endif
    private var queued: LintBroadPage?
    private var receiver: CheckedContinuation<LintBroadPage?, Never>?
    private var sender: CheckedContinuation<Bool, Never>?
    private var closed = false

    func send(_ page: LintBroadPage) async -> Bool {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("channel-send-inclusive", rule: rule)
        defer { timer.stop() }
#endif
        if closed { return false }
        if queued != nil {
            let proceed = await withCheckedContinuation { sender = $0 }
            guard proceed, !closed else { return false }
        }
        if let receiver { self.receiver = nil; receiver.resume(returning: page) }
        else { queued = page }
        return true
    }
    func receive() async -> LintBroadPage? {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("channel-receive-inclusive", rule: rule)
        defer { timer.stop() }
#endif
        if let queued {
            self.queued = nil
            let sender = sender; self.sender = nil; sender?.resume(returning: true)
            return queued
        }
        if closed { return nil }
        return await withCheckedContinuation { receiver = $0 }
    }
    func close() {
        closed = true; queued = nil
        let receiver = receiver; self.receiver = nil; receiver?.resume(returning: nil)
        let sender = sender; self.sender = nil; sender?.resume(returning: false)
    }
}

enum LintBroadPrototype {
    static func produce(_ job: LintBroadJob, walk: LintWalk, channel: LintPageChannel,
                        options: LintPrototypeOptions, isCancelled: @escaping @Sendable () -> Bool) async {
#if GMSETZER_ANALYSIS_PROBE
        let producerTimer = AnalysisProbeTimer("rule-producer-wall-inclusive", rule: job.setting.id.rawValue)
        defer { producerTimer.stop() }
#endif
        let stream = job.stream
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
        let messages = options.preparedMessages ? stream?.messages : nil
#endif
        func freshSink() -> LintSink {
            var sink = LintSink(source: walk.document.source, limit: 0, isCancelled: isCancelled)
            sink.recording = .init(remainingCount: max(0, options.candidateLimit), remainingBytes: max(0, options.candidateBytes))
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
            sink.preparedRuleMessages = messages
#endif
#if GMSETZER_ANALYSIS_PROBE
            if stream != nil, AnalysisPhaseTrace.current?.batchedStreamFindings == true { sink.streamProbe = .init() }
#endif
            return sink
        }
        var sink = freshSink()
#if GMSETZER_ANALYSIS_PROBE
        var streamTotals: LintStreamProbe? = sink.streamProbe == nil ? nil : .init()
        defer {
            if let page = sink.streamProbe { streamTotals?.add(page) }
            streamTotals?.flush(rule: job.setting.id.rawValue)
        }
#endif
        guard let stream else {
            var outcome: LintRuleOutcome
            do {
#if GMSETZER_ANALYSIS_PROBE
                let timer = AnalysisProbeTimer("rule-compute-inclusive", rule: job.setting.id.rawValue)
                defer { timer.stop() }
#endif
                try job.check(walk, options: options, sink: &sink)
                outcome = .init(findings: sink.findings, terminal: nil, overflow: false)
            } catch is LintCandidateBudget.Stop {
                outcome = .init(findings: [], terminal: nil, overflow: true)
            } catch { outcome = .failed(error, sink: sink) }
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
            outcome = serialRetryIfRelated(outcome, sink: sink)
#endif
            _ = await channel.send(.init(outcome: outcome, finished: true))
            return
        }
        let facts = walk.recommended
#if GMSETZER_ANALYSIS_PROBE
        var streamTimer: AnalysisProbeTimer?
        defer { streamTimer?.stop() }
#endif
        do {
            // Exactly the prerequisite used by the original dispatcher.
            try stream.prepare(facts)
            let values = stream.nodes(facts), policy = RecommendedRule.FlavorPolicy(job.setting)
            var cursor = 0
#if GMSETZER_ANALYSIS_PROBE
            streamTimer = AnalysisProbeTimer("rule-stream-active-inclusive", rule: job.setting.id.rawValue)
#endif
            while cursor < values.count {
                do {
                    try stream.item(values[cursor], facts: facts, policy: policy, sink: &sink)
                    cursor += 1
                } catch is LintCandidateBudget.Stop {
                    if sink.findings.isEmpty {
#if GMSETZER_ANALYSIS_PROBE
                        streamTimer?.stop(); streamTimer = nil
#endif
                        _ = await channel.send(.init(outcome: .init(findings: [], terminal: nil, overflow: false), finished: true, remainder: cursor))
                        return
                    }
#if GMSETZER_ANALYSIS_PROBE
                    streamTimer?.stop(); streamTimer = nil
#endif
                    guard await channel.send(.init(outcome: .init(findings: sink.findings, terminal: nil, overflow: false), finished: false)) else { return }
#if GMSETZER_ANALYSIS_PROBE
                    if let page = sink.streamProbe { streamTotals?.add(page) }
#endif
                    sink = freshSink()
#if GMSETZER_ANALYSIS_PROBE
                    streamTimer = AnalysisProbeTimer("rule-stream-active-inclusive", rule: job.setting.id.rawValue)
#endif
                }
            }
#if GMSETZER_ANALYSIS_PROBE
            streamTimer?.stop(); streamTimer = nil
#endif
            _ = await channel.send(.init(outcome: .init(findings: sink.findings, terminal: nil, overflow: false), finished: true))
        } catch {
#if GMSETZER_ANALYSIS_PROBE
            streamTimer?.stop(); streamTimer = nil
#endif
            _ = await channel.send(.init(outcome: .init(findings: sink.findings, terminal: error, overflow: false), finished: true))
        }
    }

    /// Both strided queues and ascending shared claims keep the commit frontier
    /// reachable under page backpressure. No task per catalog rule.
    static func run(_ jobs: [LintBroadJob], prepared: RecommendedFacts.Prepared, options: LintPrototypeOptions,
                    isCancelled: @escaping @Sendable () -> Bool,
                    consume: (LintBroadJob, LintBroadPage) throws -> Void) async throws {
#if GMSETZER_ANALYSIS_PROBE
        let windowTimer = AnalysisProbeTimer("broad-window-wall-inclusive")
        defer { windowTimer.stop() }
        let firstRule = jobs.first?.setting.id.rawValue ?? ""
        let namedWindowTimer = AnalysisProbeTimer("broad-window-first-rule-wall-inclusive", rule: firstRule)
        defer { namedWindowTimer.stop() }
        if let trace = AnalysisPhaseTrace.current {
            for job in jobs { trace.record("window-member:" + firstRule, rule: job.setting.id.rawValue, duration: .zero) }
        }
#endif
        let requested = min(4, max(1, options.workers), jobs.count)
        let reserved = LintRuleOutcome.availableWorkers.withLock { available -> Int in
            guard available >= requested else { return 0 }
            available -= requested; return requested
        }
        defer { if reserved > 0 { LintRuleOutcome.availableWorkers.withLock { $0 += reserved } } }
        guard reserved > 0 else {
            // The caller handles this as an uncommitted serial retry.
            for job in jobs { try consume(job, .init(outcome: .init(findings: [], terminal: nil, overflow: true), finished: true)) }
            return
        }
#if GMSETZER_ANALYSIS_PROBE
        let channels = jobs.map { LintPageChannel(rule: $0.setting.id.rawValue) }
#else
        let channels = jobs.map { _ in LintPageChannel() }
#endif
        let stop = LintPrototypeCancellation()
#if GMSETZER_RULE_SCHEDULING_PROTOTYPE
        let queue = LintBroadJobQueue(count: jobs.count)
#endif
        let start = ContinuousClock.now
        options.trace?("workers-start", .zero)
        defer { options.trace?("broad-worker-wall", start.duration(to: .now)) }
        try await withThrowingTaskGroup(of: Void.self) { group in
            for worker in 0..<reserved {
                group.addTask {
                    let walk = LintWalk(prepared: prepared, enabled: Set(jobs.map(\.setting.id)))
                    var position = worker
                    while position < jobs.count {
                        let i: Int
#if GMSETZER_RULE_SCHEDULING_PROTOTYPE
                        if options.dynamicScheduling {
                            guard let claimed = queue.take() else { return }
                            i = claimed
                        } else {
                            i = position; position += reserved
                        }
#else
                        i = position; position += reserved
#endif
                        if stop.isCancelled { return }
                        if options.schedulingSeed != 0 { await Task.yield() }
                        await produce(jobs[i], walk: walk, channel: channels[i], options: options,
                                      isCancelled: { stop.isCancelled || isCancelled() })
                    }
                }
            }
            do {
                for i in jobs.indices {
                    while let page = await channels[i].receive() {
                        try consume(jobs[i], page)
                        if page.finished { break }
                    }
                }
            } catch {
                // Release suspended producers BEFORE structured task-group exit.
                stop.cancel()
                for channel in channels { await channel.close() }
                group.cancelAll()
                throw error
            }
            stop.cancel()
            for channel in channels { await channel.close() }
            try await group.waitForAll()
        }
    }
}
#endif
