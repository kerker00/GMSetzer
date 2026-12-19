import BenchmarkCorpus
import Foundation
import GMSetzer
#if GMSETZER_LINT_PROTOTYPE || GMSETZER_ANALYSIS_PROBE
@testable import SetzerAnalysis
#endif

private enum Failure: Error { case arguments, unavailable, different(String), incomplete }
private func ms(_ d: Duration) -> Double { Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15 }
private final class Holder {
    var report: WorkspaceLintReport?
    init(_ report: WorkspaceLintReport) { self.report = report }
    @inline(never) func clear() { report = nil }
}
private struct Sample {
    let holder: Holder
    let durations: [String: Double]
    let counts: [String: Int]
}
private func execute(_ input: LintWorkspaceSnapshot, configuration: LintConfiguration, workers: Int) async throws -> WorkspaceLintReport {
    if workers == 0 { return try LintWorkspaceAnalyzer.analyze(input, configuration: configuration) }
#if GMSETZER_LINT_PROTOTYPE
    return try await LintWorkspaceAnalyzer.prototype(input, configuration: configuration, options: LintPrototypeOptions(workers: workers))
#else
    throw Failure.unavailable
#endif
}
private func run(_ input: LintWorkspaceSnapshot, configuration: LintConfiguration, workers: Int, traced: Bool) async throws -> Sample {
    let report: WorkspaceLintReport, durations: [String: Double], counts: [String: Int]
    if traced {
#if GMSETZER_ANALYSIS_PROBE
        if workers == 0 {
            let result = try LintAnalysisProbe.measure { try LintWorkspaceAnalyzer.analyze(input, configuration: configuration) }
            report = result.value; durations = result.durations.mapValues(ms); counts = result.counts
        } else {
            let result = try await LintAnalysisProbe.measureAsync { try await execute(input, configuration: configuration, workers: workers) }
            report = result.value; durations = result.durations.mapValues(ms); counts = result.counts
        }
#else
        throw Failure.unavailable
#endif
    } else { report = try await execute(input, configuration: configuration, workers: workers); durations = [:]; counts = [:] }
    guard report.completeness == .complete, report.codedIssues.isEmpty, report.crossDocumentFindings.isEmpty,
          report.documents.count == 1 else { throw Failure.incomplete }
    return .init(holder: Holder(report), durations: durations, counts: counts)
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count == 5, let size = Int(args[0]), [100_000,1_000_000].contains(size),
      ["verify","baseline","phases"].contains(args[1]), let workers = Int(args[2]), [0,1,4].contains(workers),
      let iterations = Int(args[3]), (1...10).contains(iterations) else { throw Failure.arguments }
let mode = args[1], output = URL(fileURLWithPath: args[4], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
let document = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: size))
let workspace = NativeLintWorkload.snapshot(document), configuration = NativeLintWorkload.configuration().configuration
if mode == "verify" {
    let a = try await run(workspace, configuration: configuration, workers: 0, traced: false)
    let b = try await run(workspace, configuration: configuration, workers: workers, traced: true)
    let expected = LintReportSnapshot(a.holder.report!), actual = LintReportSnapshot(b.holder.report!)
    if let difference = expected.firstDifference(from: actual) { throw Failure.different(difference) }
    let frozen = try ReleaseLintWorkload.make("native-prose.analysis.\(size)")
    guard case .workspace(let r) = try frozen.run(), expected.firstDifference(from: .init(r)) == nil else { throw Failure.different("frozen scope") }
    try Data(expected.bytes).write(to: output.appendingPathComponent("report.bin"), options: .withoutOverwriting)
    try JSONSerialization.data(withJSONObject: [frozen.inventory], options: [.sortedKeys,.prettyPrinted])
        .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
} else {
    var samples: [[String:Any]] = []
    for i in 0...iterations {
        let start = ContinuousClock.now
        let result = try await run(workspace, configuration: configuration, workers: workers, traced: mode == "phases")
        let total = ms(start.duration(to: .now))
        let findings = result.holder.report!.documents[0].report.findings.count
        let release = ContinuousClock.now; result.holder.clear()
        let destruction = ms(release.duration(to: .now))
        guard result.holder.report == nil else { throw Failure.incomplete }
        if i > 0 { samples.append(["operationUntilReturnMs":total,"returnedReportDestructionMs":destruction,
            "phasesMs":result.durations,"counts":result.counts,"findings":findings]) }
    }
    try JSONSerialization.data(withJSONObject:["mode":mode,"workers":workers,"nominalBytes":size,
        "actualBytes":document.source.count,"iterations":iterations,"warmup":1,"acceptanceTiming":false,"samples":samples], options:[.sortedKeys,.prettyPrinted])
        .write(to:output.appendingPathComponent("samples.json"),options:.withoutOverwriting)
}
