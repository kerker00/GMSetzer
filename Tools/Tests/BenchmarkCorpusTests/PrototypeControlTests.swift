import BenchmarkCorpus
import GMSetzer
import Synchronization
import Testing

struct PrototypeControlTests {
    @Test func preparedMessageInputIsStrictAndAbsenceRetainsTheDefault() throws {
        #expect(try ReleaseLintWorkload.preparedMessagesOverride(nil) == nil)
        #expect(try ReleaseLintWorkload.preparedMessagesOverride("0") == false)
        #expect(try ReleaseLintWorkload.preparedMessagesOverride("1") == true)
        #expect(try ReleaseLintWorkload.wordRepetitionOverride(nil) == nil)
        #expect(try ReleaseLintWorkload.wordRepetitionOverride("0") == false)
        #expect(try ReleaseLintWorkload.wordRepetitionOverride("1") == true)
        #expect(try ReleaseLintWorkload.completionHeadingsOverride(nil) == nil)
        #expect(try ReleaseLintWorkload.completionHeadingsOverride("0") == false)
        #expect(try ReleaseLintWorkload.completionHeadingsOverride("1") == true)
        for value in ["", "true", "false", "01", " 1", "1 ", "2"] {
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.preparedMessagesOverride(value)
            }
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.wordRepetitionOverride(value)
            }
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.completionHeadingsOverride(value)
            }
        }
    }

    @Test func unsupportedControlsFailInsteadOfSilentlyMeasuringAnotherPath() throws {
        for id in ["off.analysis.100000", "workspace.analysis.1000", "fix.plan.100"] {
            for enabled in [false, true] {
                #expect(throws: ReleaseLintWorkload.Failure.self) {
                    try ReleaseLintWorkload.make(id, preparedMessages: enabled)
                }
                #expect(throws: ReleaseLintWorkload.Failure.self) {
                    try ReleaseLintWorkload.make(id, wordRepetition: enabled)
                }
                #expect(throws: ReleaseLintWorkload.Failure.self) {
                    try ReleaseLintWorkload.make(id, completionHeadings: enabled)
                }
            }
        }
#if !GMSETZER_PREPARED_MESSAGES_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        for enabled in [false, true] {
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.make("native-prose.analysis.100000", preparedMessages: enabled)
            }
        }
#endif
#if !GMSETZER_COMPLETION_HEADINGS_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        for enabled in [false, true] {
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.make("native-prose.analysis.100000", completionHeadings: enabled)
            }
        }
#endif
#if !GMSETZER_WORD_REPETITION_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        for enabled in [false, true] {
            #expect(throws: ReleaseLintWorkload.Failure.self) {
                try ReleaseLintWorkload.make("native-prose.analysis.100000", wordRepetition: enabled)
            }
        }
#endif
    }

#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
    private func report(_ value: ReleaseLintWorkload.Output) throws -> LintReportSnapshot {
        switch value {
        case .analysis(let r), .composed(_, _, _, _, let r): return .init(r)
        case .workspace(let r), .composedWorkspace(_, _, _, _, let r): return .init(r)
        default: throw ReleaseLintWorkload.Failure.changedResult
        }
    }
    @Test func overridesReachThePrototypeWithoutChangingFrozenInputsOrOutputs() async throws {
        for id in ["native-prose.analysis.100000", "native-prose.composed.100000", "markdownlint.analysis.100000"] {
            let original = try ReleaseLintWorkload.make(id)
            let expected = try report(original.run())
            for enabled: Bool? in [nil, false, true] {
                let operation = try ReleaseLintWorkload.make(id, preparedMessages: enabled)
                #expect(operation.inventory == original.inventory)
                #expect(try expected.firstDifference(from: report(operation.run())) == nil)
                let run = try #require(operation.prototype)
                for workers in [1, 2, 4] {
                    let phases = Mutex<[String]>([])
                    let result = try await run(workers, { name, _ in phases.withLock { $0.append(name) } })
                    #expect(try expected.firstDifference(from: report(result)) == nil)
                    let selected = enabled ?? true
                    #expect(phases.withLock { $0.filter { $0 == (selected ? "prepared-messages:on" : "prepared-messages:off") }.count } == 1)
                    #expect(phases.withLock { !$0.contains(selected ? "prepared-messages:off" : "prepared-messages:on") })
                    if id.hasPrefix("markdownlint.") {
                        // Option markers do not establish native worker execution.
                        #expect(phases.withLock { !$0.contains("workers-start") })
                        #expect(phases.withLock { !$0.contains("broad-preparation") })
                        #expect(phases.withLock { !$0.contains("broad-worker-wall") })
                    }
                }
            }
        }
    }
#endif
}
