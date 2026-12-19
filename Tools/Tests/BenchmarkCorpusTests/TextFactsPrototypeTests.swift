#if GMSETZER_TEXT_FACTS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

struct TextFactsPrototypeTests {
    @Test func paragraphKeyKeepsTheOriginalBytePolicy() {
        let inputs = ["", " \t\r\n", " a\t b\r\nc ", "a\0b", "é e\u{301}", "a\u{a0}b", "\t中\r\n🙂\t", "a\u{b}b\u{c}c"]
        for text in inputs {
            let expected: [UInt8]? = text.utf8.contains(0) ? nil
                : Array(text.utf8.split(whereSeparator: { [UInt8(32),9,10,13].contains($0) }).joined(separator: [32]))
            #expect(MetricParagraphKey.normalized(text) == expected)
        }
    }

    @Test func factPreparationAndSerialObserversPreserveCompleteReports() async throws {
        let parser = try NativeLintWorkload.parser()
        let document = parser.parse(NativeLintWorkload.document(minimumBytes: 100_000))
        let input = NativeLintWorkload.snapshot(document), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for workers in [1,2,4] {
            for enabled in [false,true] {
                let report = try await LintWorkspaceAnalyzer.prototype(input, configuration: config,
                    options: .init(workers: workers, textFacts: enabled))
                #expect(expected.firstDifference(from: .init(report)) == nil)
            }
        }
        let plainCalls = Mutex(0), prototypeCalls = Mutex(0)
        var plain = LintRunControl(), serial = LintRunControl()
        plain.isCancelled = { plainCalls.withLock { $0 += 1 }; return false }
        serial.isCancelled = { prototypeCalls.withLock { $0 += 1 }; return false }
        let a = try LintWorkspaceAnalyzer.analyze(input, configuration: config, control: plain)
        let b = try await LintWorkspaceAnalyzer.prototype(input, configuration: config,
            options: .init(workers: 4), serialControl: serial)
        #expect(LintReportSnapshot(a).firstDifference(from: .init(b)) == nil)
        #expect(plainCalls.withLock { $0 } == prototypeCalls.withLock { $0 })
    }
}
#endif
