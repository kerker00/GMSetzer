#if GMSETZER_ANALYSIS_PROBE
import SetzerSyntax

/// Separate internal execution scope; arbitrary host observers remain governed
/// by the normal analyzer. No trace state can enter another explicit scope.
enum LintAnalysisProbe {
    struct Output<T: Sendable>: Sendable {
        let value: T
        let durations: [String: Duration]
        let counts: [String: Int]
    }
    private static func output<T: Sendable>(_ value: T, trace: AnalysisPhaseTrace) -> Output<T> {
        var durations: [String: Duration] = [:], counts: [String: Int] = [:]
        for (key, measurement) in trace.snapshot() {
            let name = key.phase + (key.rule.isEmpty ? "" : ":" + key.rule)
            durations[name] = measurement.duration; counts[name] = measurement.count
        }
        return .init(value: value, durations: durations, counts: counts)
    }
    static func measure<T: Sendable>(_ operation: () throws -> T) rethrows -> Output<T> {
        let trace = AnalysisPhaseTrace()
        let value = try AnalysisPhaseTrace.$current.withValue(trace) { try operation() }
        return output(value, trace: trace)
    }
    static func measureAsync<T: Sendable>(batchedStreams: Bool = false, _ operation: () async throws -> T) async rethrows -> Output<T> {
        let trace = AnalysisPhaseTrace(batchedStreamFindings: batchedStreams)
        let value = try await AnalysisPhaseTrace.$current.withValue(trace) { try await operation() }
        return output(value, trace: trace)
    }
}

/// Worker-local scalar counters, flushed once per audited stream producer.
/// No per-node clock, shared lock, finding payload or mutable fact is retained.
struct LintStreamProbe {
    struct Interval {
        var duration: Duration = .zero
        var count = 0
        mutating func record(since start: ContinuousClock.Instant?) {
            guard let start else { return }
            duration += start.duration(to: .now); count += 1
        }
        mutating func add(_ other: Self) { duration += other.duration; count += other.count }
    }
    var emission = Interval(), sink = Interval(), fix = Interval(), diagnostic = Interval()
    var message = Interval(), finding = Interval()
    mutating func add(_ other: Self) {
        emission.add(other.emission); sink.add(other.sink); fix.add(other.fix); diagnostic.add(other.diagnostic)
        message.add(other.message); finding.add(other.finding)
    }
    func flush(rule: String) {
        guard let trace = AnalysisPhaseTrace.current else { return }
        for (phase, interval) in [("stream-emit-inclusive", emission), ("stream-sink-inclusive", sink),
                                  ("stream-fix-build", fix), ("stream-diagnostic-build", diagnostic),
                                  ("stream-message-select", message), ("stream-finding-build", finding)] {
            trace.record(phase, rule: rule, duration: interval.duration, count: interval.count)
        }
    }
}
#endif
