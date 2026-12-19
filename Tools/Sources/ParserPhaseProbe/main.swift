import BenchmarkCorpus
import Foundation
import GMSetzer
#if GMSETZER_PARSER_PROBE
@testable import SetzerParser
#endif
#if GMSETZER_LINT_PROTOTYPE
@testable import SetzerAnalysis
#endif

private enum Failure: Error { case arguments, unavailable, different(String), incomplete }
private func ms(_ d: Duration) -> Double { Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15 }
private struct Payload {
    let document: Document
    let positions: SourceIndex?
    let tree: DocumentIndex?
    let outline: [OutlineEntry]?
    let report: WorkspaceLintReport?
}
private final class Holder {
    var payload: Payload?
    init(_ payload: Payload) { self.payload = payload }
    @inline(never) func clear() { payload = nil }
}
private struct Sample {
    var phases: [String: Double]
    let counts: [String: Int]
    let jobSummary: [String: Double]
}
private func snapshot(_ document: Document, context: LintContext) -> LintWorkspaceSnapshot {
    .init(documents: [.init(key: NativeLintWorkload.key, document: document, context: context)],
          linkReceipts: [.init(destination: NativeLintWorkload.destination, outcome: .reachable, statusCode: 200)],
          isComplete: true, navigation: [])
}
private func perform(_ text: String, parser: MarkdownParser, context: LintContext, configuration: LintConfiguration,
                     mode: String, workers: Int) async throws -> (Holder, Sample) {
    var phases: [String: Double] = [:], counts: [String: Int] = [:], jobs: [Double] = []
    let parseStart = ContinuousClock.now
    let document: Document
    let parseMilliseconds: Double
    if mode == "phases" {
#if GMSETZER_PARSER_PROBE
        let result = parser.probeParse(text)
        parseMilliseconds = ms(parseStart.duration(to: .now))
        document = result.document; phases = result.phases.mapValues(ms); counts = result.counts
        jobs = result.jobs.map(ms).sorted()
#else
        throw Failure.unavailable
#endif
    } else { document = parser.parse(text); parseMilliseconds = ms(parseStart.duration(to: .now)) }
    phases["parse-call"] = parseMilliseconds
    counts["nodes"] = document.nodes.count; counts["tokens"] = document.tokens?.count ?? 0
    counts["source-bytes"] = document.source.count
    var positions: SourceIndex?, tree: DocumentIndex?, outline: [OutlineEntry]?, report: WorkspaceLintReport?
    if mode != "syntax-off" && mode != "parse-only" {
        var start = ContinuousClock.now
        positions = SourceIndex(document); phases["source-index"] = ms(start.duration(to: .now))
        start = .now; tree = DocumentIndex(document); phases["document-index"] = ms(start.duration(to: .now))
        start = .now; outline = tree!.outline(); phases["outline"] = ms(start.duration(to: .now))
        start = .now; let workspace = snapshot(document, context: context)
        phases["workspace-snapshot"] = ms(start.duration(to: .now)); start = .now
        if workers == 0 { report = try LintWorkspaceAnalyzer.analyze(workspace, configuration: configuration) }
        else {
#if GMSETZER_LINT_PROTOTYPE
            report = try await LintWorkspaceAnalyzer.prototype(workspace, configuration: configuration, options: LintPrototypeOptions(workers: workers))
#else
            throw Failure.unavailable
#endif
        }
        phases["analysis-inclusive"] = ms(start.duration(to: .now))
        guard report!.completeness == .complete, report!.codedIssues.isEmpty,
              report!.documents.count == 1, report!.crossDocumentFindings.isEmpty else { throw Failure.incomplete }
        counts["findings"] = report!.documents[0].report.findings.count
    }
    let summary: [String: Double] = jobs.isEmpty ? [:] : ["count": Double(jobs.count), "sumMs": jobs.reduce(0,+),
        "p50Ms": jobs[jobs.count / 2], "p95Ms": jobs[min(jobs.count - 1, jobs.count * 95 / 100)], "maxMs": jobs.last!]
    return (Holder(.init(document: document, positions: positions, tree: tree, outline: outline, report: report)),
            .init(phases: phases, counts: counts, jobSummary: summary))
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count == 5, let size = Int(args[0]), [100_000, 1_000_000].contains(size),
      ["verify", "baseline", "phases", "parse-only", "syntax-off"].contains(args[1]),
      let workers = Int(args[2]), [0,4].contains(workers), let iterations = Int(args[3]), (1...10).contains(iterations) else { throw Failure.arguments }
let mode = args[1], output = URL(fileURLWithPath: args[4], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
let text = NativeLintWorkload.document(minimumBytes: size)
let parser = try NativeLintWorkload.parser(collectSyntaxDetails: mode != "syntax-off")
let configuration = NativeLintWorkload.configuration().configuration
let seed = parser.parse(text), context = NativeLintWorkload.context(for: seed)
if mode == "verify" {
    let (a, _) = try await perform(text, parser: parser, context: context, configuration: configuration, mode: "baseline", workers: 0)
    let (b, _) = try await perform(text, parser: parser, context: context, configuration: configuration, mode: "phases", workers: workers)
    let expected = ParserDocumentSnapshot(a.payload!.document), actual = ParserDocumentSnapshot(b.payload!.document)
    if let difference = expected.firstDifference(from: actual) { throw Failure.different(difference) }
    let noSyntax = try NativeLintWorkload.parser(collectSyntaxDetails: false).parse(text)
    let sourceDocument = a.payload!.document
    let stripped = try Document(source: sourceDocument.source, nodes: sourceDocument.nodes, diagnostics: sourceDocument.diagnostics,
        customLeafFallbacks: sourceDocument.customLeafFallbacks, tokens: nil, renderingPolicy: sourceDocument.renderingPolicy)
    if let difference = ParserDocumentSnapshot(stripped).firstDifference(from: .init(noSyntax)) { throw Failure.different("syntax ablation: " + difference) }
    let report = LintReportSnapshot(a.payload!.report!)
    if let difference = report.firstDifference(from: .init(b.payload!.report!)) { throw Failure.different(difference) }
    guard a.payload!.outline == b.payload!.outline else { throw Failure.different("outline") }
    // Independently verify the full frozen composed input and original services.
    let frozen = try ReleaseLintWorkload.make("native-prose.composed.\(size)")
    guard case .composedWorkspace(let d, _, _, let outline, let r) = try frozen.run(),
          ParserDocumentSnapshot(d).firstDifference(from: expected) == nil,
          report.firstDifference(from: .init(r)) == nil, outline == a.payload!.outline else { throw Failure.different("frozen scope") }
    try Data(expected.bytes).write(to: output.appendingPathComponent("document.bin"), options: .withoutOverwriting)
    try Data(report.bytes).write(to: output.appendingPathComponent("report.bin"), options: .withoutOverwriting)
    try JSONSerialization.data(withJSONObject: [frozen.inventory], options: [.sortedKeys, .prettyPrinted])
        .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
} else {
    // Verification/export belongs in a separate process. These samples retain
    // only primitive summaries; no report/document encoder runs in this mode.
    var samples: [[String: Any]] = []
    for i in 0...iterations {
        let start = ContinuousClock.now
        let (holder, initial) = try await perform(text, parser: parser, context: context, configuration: configuration, mode: mode, workers: workers)
        var sample = initial
        sample.phases["operation-until-return"] = ms(start.duration(to: .now))
        guard holder.payload!.document.source.count == text.utf8.count else { throw Failure.incomplete }
        let destruction = ContinuousClock.now
        holder.clear()
        sample.phases["returned-output-destruction"] = ms(destruction.duration(to: .now))
        guard holder.payload == nil else { throw Failure.incomplete }
        if i > 0 { samples.append(["phasesMs": sample.phases, "counts": sample.counts, "inlineJobs": sample.jobSummary]) }
    }
    let result: [String: Any] = ["mode": mode, "workers": workers, "nominalBytes": size,
        "actualBytes": text.utf8.count, "warmup": 1, "iterations": iterations, "samples": samples,
        "acceptanceTiming": false, "syntaxDetails": mode != "syntax-off"]
    try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys, .prettyPrinted])
        .write(to: output.appendingPathComponent("samples.json"), options: .withoutOverwriting)
}
