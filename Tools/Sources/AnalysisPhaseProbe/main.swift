import BenchmarkCorpus
import Foundation
import GMSetzer
#if GMSETZER_LINT_PROTOTYPE || GMSETZER_ANALYSIS_PROBE
@testable import SetzerAnalysis
#endif

private enum Failure: Error { case arguments, unavailable, different(String), incomplete }
private func ms(_ d: Duration) -> Double { Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15 }
private struct Payload: Sendable {
    let report: WorkspaceLintReport
    let document: Document?
    let positions: SourceIndex?
    let tree: DocumentIndex?
    let outline: [OutlineEntry]?
}
private final class Holder {
    var payload: Payload?
    init(_ payload: Payload) { self.payload = payload }
    @inline(never) func clear() { payload = nil }
}
private struct Sample {
    let holder: Holder
    let durations: [String: Double]
    let counts: [String: Int]
    let coarse: [String: Double]
}
private func execute(_ input: LintWorkspaceSnapshot, parser: MarkdownParser, text: String,
                     configuration: LintConfiguration, workers: Int, scope: String) async throws -> (Payload, [String: Double]) {
    var coarse: [String: Double] = [:]
    let document: Document
    var positions: SourceIndex?, tree: DocumentIndex?, outline: [OutlineEntry]?
    if scope == "composed" {
        var start = ContinuousClock.now
        document = parser.parse(text); coarse["parse-call"] = ms(start.duration(to: .now))
        guard document.diagnostics.isEmpty else { throw Failure.incomplete }
        start = .now; positions = SourceIndex(document); coarse["source-index"] = ms(start.duration(to: .now))
        start = .now; tree = DocumentIndex(document); coarse["document-index"] = ms(start.duration(to: .now))
        start = .now; outline = tree!.outline(); coarse["outline"] = ms(start.duration(to: .now))
    } else { document = input.documents[0].document }
    let start = ContinuousClock.now
    let workspace = scope == "composed" ? NativeLintWorkload.snapshot(document) : input
    coarse["workspace-snapshot"] = ms(start.duration(to: .now))
    let analysisStart = ContinuousClock.now
    let report: WorkspaceLintReport
    if workers == 0 { report = try LintWorkspaceAnalyzer.analyze(workspace, configuration: configuration) }
    else {
#if GMSETZER_LINT_PROTOTYPE
        report = try await LintWorkspaceAnalyzer.prototype(workspace, configuration: configuration, options: LintPrototypeOptions(workers: workers))
#else
        throw Failure.unavailable
#endif
    }
    coarse["analysis-call-inclusive"] = ms(analysisStart.duration(to: .now))
    return (.init(report: report, document: scope == "composed" ? document : nil,
                  positions: positions, tree: tree, outline: outline), coarse)
}
private func run(_ input: LintWorkspaceSnapshot, parser: MarkdownParser, text: String, configuration: LintConfiguration,
                 workers: Int, traced: Bool, scope: String, batchedStreams: Bool = false) async throws -> Sample {
    let value: (Payload, [String: Double]), durations: [String: Double], counts: [String: Int]
    if traced {
#if GMSETZER_ANALYSIS_PROBE
        let result = try await LintAnalysisProbe.measureAsync(batchedStreams: batchedStreams) {
            try await execute(input, parser: parser, text: text, configuration: configuration, workers: workers, scope: scope)
        }
        value = result.value; durations = result.durations.mapValues(ms); counts = result.counts
#else
        throw Failure.unavailable
#endif
    } else {
        value = try await execute(input, parser: parser, text: text, configuration: configuration, workers: workers, scope: scope)
        durations = [:]; counts = [:]
    }
    let report = value.0.report
    guard report.completeness == .complete, report.codedIssues.isEmpty, report.crossDocumentFindings.isEmpty,
          report.documents.count == 1 else { throw Failure.incomplete }
    return .init(holder: Holder(value.0), durations: durations, counts: counts, coarse: value.1)
}

let args = Array(CommandLine.arguments.dropFirst())
guard [5, 6].contains(args.count), let size = Int(args[0]), [100_000,1_000_000].contains(size),
      ["verify","verify-streams","baseline","phases","streams"].contains(args[1]), let workers = Int(args[2]), [0,1,2,4].contains(workers),
      let iterations = Int(args[3]), (1...10).contains(iterations) else { throw Failure.arguments }
let scope = args.count == 6 ? args[5] : "analysis"
guard ["analysis", "composed"].contains(scope) else { throw Failure.arguments }
let mode = args[1], output = URL(fileURLWithPath: args[4], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
let parser = try NativeLintWorkload.parser(), text = NativeLintWorkload.document(minimumBytes: size)
let document = parser.parse(text)
let workspace = NativeLintWorkload.snapshot(document), configuration = NativeLintWorkload.configuration().configuration
if mode == "verify" || mode == "verify-streams" {
    let a = try await run(workspace, parser: parser, text: text, configuration: configuration, workers: 0, traced: false, scope: scope)
    let b = try await run(workspace, parser: parser, text: text, configuration: configuration, workers: workers,
                          traced: true, scope: scope, batchedStreams: mode == "verify-streams")
    let expected = LintReportSnapshot(a.holder.payload!.report), actual = LintReportSnapshot(b.holder.payload!.report)
    if let difference = expected.firstDifference(from: actual) { throw Failure.different(difference) }
    let frozen = try ReleaseLintWorkload.make("native-prose.\(scope).\(size)")
    switch try frozen.run() {
    case .workspace(let r):
        guard scope == "analysis", expected.firstDifference(from: .init(r)) == nil else { throw Failure.different("frozen analysis") }
    case .composedWorkspace(let d, _, _, _, let r):
        guard scope == "composed", expected.firstDifference(from: .init(r)) == nil,
              let before = a.holder.payload?.document, let after = b.holder.payload?.document else { throw Failure.different("frozen composition") }
        let snapshot = ParserDocumentSnapshot(d)
        guard snapshot.firstDifference(from: .init(before)) == nil, snapshot.firstDifference(from: .init(after)) == nil
        else { throw Failure.different("composed document") }
        try Data(snapshot.bytes).write(to: output.appendingPathComponent("document.bin"), options: .withoutOverwriting)
    default: throw Failure.incomplete
    }
    try Data(expected.bytes).write(to: output.appendingPathComponent("report.bin"), options: .withoutOverwriting)
    try JSONSerialization.data(withJSONObject: [frozen.inventory], options: [.sortedKeys,.prettyPrinted])
        .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
} else {
    var samples: [[String:Any]] = []
    for i in 0...iterations {
        let start = ContinuousClock.now
        let result = try await run(workspace, parser: parser, text: text, configuration: configuration,
                                   workers: workers, traced: mode != "baseline", scope: scope, batchedStreams: mode == "streams")
        let total = ms(start.duration(to: .now))
        let findings = result.holder.payload!.report.documents[0].report.findings.count
        let release = ContinuousClock.now; result.holder.clear()
        let destruction = ms(release.duration(to: .now))
        guard result.holder.payload == nil else { throw Failure.incomplete }
        if i > 0 {
            var sample: [String: Any] = ["operationUntilReturnMs": total, "returnedOutputDestructionMs": destruction,
                "coarseMs": result.coarse, "phasesMs": result.durations, "counts": result.counts, "findings": findings]
            if scope == "analysis" { sample["returnedReportDestructionMs"] = destruction }
            samples.append(sample)
        }
    }
    try JSONSerialization.data(withJSONObject:["mode":mode,"workers":workers,"nominalBytes":size,
        "actualBytes":document.source.count,"iterations":iterations,"warmup":1,"acceptanceTiming":false,
        "scope":scope,"coarseTimers":true,"samples":samples], options:[.sortedKeys,.prettyPrinted])
        .write(to:output.appendingPathComponent("samples.json"),options:.withoutOverwriting)
}
