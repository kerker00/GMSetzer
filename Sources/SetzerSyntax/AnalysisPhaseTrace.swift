#if GMSETZER_ANALYSIS_PROBE
import Synchronization

/// Diagnostic state only. It never contains mutable analysis facts, callbacks
/// or findings. Child tasks inherit the recorder; summed intervals can overlap.
package final class AnalysisPhaseTrace: Sendable {
    @TaskLocal package static var current: AnalysisPhaseTrace?
    package struct Key: Hashable, Sendable {
        package let phase: String
        package let rule: String
    }
    package struct Measurement: Sendable {
        package var duration: Duration = .zero
        package var count = 0
    }
    private let storage = Mutex<[Key: Measurement]>([:])
    package let batchedStreamFindings: Bool
    package init(batchedStreamFindings: Bool = false) { self.batchedStreamFindings = batchedStreamFindings }
    package func record(_ phase: String, rule: String, duration: Duration, count: Int = 1) {
        storage.withLock { values in
            let key = Key(phase: phase, rule: rule)
            values[key, default: .init()].duration += duration
            values[key, default: .init()].count += count
        }
    }
    package func snapshot() -> [Key: Measurement] { storage.withLock { $0 } }
}

package struct AnalysisProbeTimer {
    private let recorder: AnalysisPhaseTrace?
    private let phase: String
    private let rule: String
    private let start: ContinuousClock.Instant?
    package init(_ phase: String, rule: String = "", recorder: AnalysisPhaseTrace? = AnalysisPhaseTrace.current) {
        self.recorder = recorder; self.phase = phase; self.rule = rule
        start = recorder == nil ? nil : ContinuousClock.now
    }
    package func stop() {
        if let recorder, let start { recorder.record(phase, rule: rule, duration: start.duration(to: .now)) }
    }
}
#endif
