import Benchmark
import BenchmarkCorpus
import Foundation
import GMSetzer

private enum NativeBenchmarkError: Error { case ineligibleReport }

/// Separate native-default code-heavy scope. Parse, schema/context preparation
/// and input fingerprints are setup. Workspace fact/index construction, rule
/// execution and eligibility checks count inside the measured iteration.
let benchmarks: @Sendable () -> Void = {
    let parser = try! NativeLintWorkload.parser()
    let compiled = NativeLintWorkload.configuration()
    precondition(compiled.issues.isEmpty)
    let configuration = compiled.configuration
    precondition(configuration.effectiveRules(for: NativeLintWorkload.key).count == 168)
    var inventory: [[String: String]] = []
    for (label, bytes) in [("100 KB", 100_000), ("1 MB", 1_000_000), ("5 MB", 5_000_000)] {
        let input = NativeCodeLintWorkload.input(minimumBytes: bytes)
        let document = parser.parse(input.source)
        let snapshot = NativeLintWorkload.snapshot(document)
        let before = try! LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration)
        precondition(document.diagnostics.isEmpty && before.completeness == .complete && before.documents.count == 1)
        let report = before.documents[0].report
        precondition(report.skippedRules.isEmpty && report.directiveIssues.isEmpty && before.codedIssues.isEmpty)
        let row = NativeCodeLintWorkload.inventoryRow(input, document: document, result: before,
                                                    configuration: configuration, size: label)
        inventory.append(row)
        let expectedFindings = report.findings.count, expectedCross = before.crossDocumentFindings.count
        let settings = Benchmark.Configuration(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
            tags: ["bytes": String(document.source.count), "corpus": NativeCodeLintWorkload.name,
                   "profile": NativeLintWorkload.name, "lint-configuration": configuration.identity,
                   "findings": String(expectedFindings), "completeness": "complete"],
            warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
        Benchmark(NativeCodeLintWorkload.benchmarkName(size: label), configuration: settings) { benchmark in
            for _ in benchmark.scaledIterations {
                let result = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration)
                guard result.completeness == .complete, result.documents.count == 1,
                      result.documents[0].report.findings.count == expectedFindings,
                      result.documents[0].report.skippedRules.isEmpty,
                      result.documents[0].report.directiveIssues.isEmpty,
                      result.codedIssues.isEmpty, result.crossDocumentFindings.count == expectedCross else {
                    throw NativeBenchmarkError.ineligibleReport
                }
                blackHole(result)
            }
        }
    }
    if let path = ProcessInfo.processInfo.environment["GMSETZER_LINT_INVENTORY"] {
        let data = try! JSONSerialization.data(withJSONObject: inventory, options: [.prettyPrinted, .sortedKeys])
        try! data.write(to: URL(fileURLWithPath: path), options: .atomic)
    }
}
