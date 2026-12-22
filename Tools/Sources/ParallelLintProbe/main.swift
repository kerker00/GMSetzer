import BenchmarkCorpus
import Foundation
import Synchronization

private enum Failure: Error { case arguments, unavailable, output, different(String) }
private func snapshot(_ output: ReleaseLintWorkload.Output) throws -> LintReportSnapshot {
    switch output {
    case .analysis(let report), .composed(_, _, _, _, let report): return .init(report)
    case .workspace(let report), .composedWorkspace(_, _, _, _, let report): return .init(report)
    default: throw Failure.output
    }
}
private final class Phases: Sendable {
    let values = Mutex<[String: Duration]>([:])
    func record(_ key: String, _ value: Duration) { values.withLock { $0[key, default: .zero] += value } }
    func milliseconds() -> [String: Double] {
        values.withLock { values in values.mapValues { Double($0.components.seconds) * 1000 + Double($0.components.attoseconds) / 1e15 } }
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 3, let workers = Int(arguments[1]), [0, 1, 2, 4].contains(workers) else { throw Failure.arguments }
let prepared = try ReleaseLintWorkload.preparedMessagesOverride(ProcessInfo.processInfo.environment["GMSETZER_PROTOTYPE_PREPARED_MESSAGES"])
let words = try ReleaseLintWorkload.wordRepetitionOverride(ProcessInfo.processInfo.environment["GMSETZER_PROTOTYPE_WORD_REPETITION"])
let headings = try ReleaseLintWorkload.completionHeadingsOverride(ProcessInfo.processInfo.environment["GMSETZER_PROTOTYPE_COMPLETION_HEADINGS"])
let operation = try ReleaseLintWorkload.make(arguments[0], preparedMessages: prepared, wordRepetition: words, completionHeadings: headings)
let output = URL(fileURLWithPath: arguments[2], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
let oracle = try snapshot(operation.run())
let candidate: LintReportSnapshot
private let phases = Phases()
if workers == 0 { candidate = try snapshot(operation.run()) }
else {
    guard let run = operation.prototype else { throw Failure.unavailable }
    let start = ContinuousClock.now
    let result = try await run(workers, { phases.record($0, $1) })
    phases.record("total", start.duration(to: .now))
    candidate = try snapshot(result)
}
if let difference = oracle.firstDifference(from: candidate) { throw Failure.different(difference) }
try Data(candidate.bytes).write(to: output.appendingPathComponent("report.bin"), options: .withoutOverwriting)
try JSONSerialization.data(withJSONObject: [operation.inventory], options: [.prettyPrinted, .sortedKeys])
    .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
try JSONSerialization.data(withJSONObject: phases.milliseconds(), options: [.prettyPrinted, .sortedKeys])
    .write(to: output.appendingPathComponent("phases.json"), options: .withoutOverwriting)
try JSONSerialization.data(withJSONObject: ["case": arguments[0], "workers": String(workers),
    "preparedMessagesOverride": prepared.map { $0 ? "1" : "0" } ?? "default",
    "wordRepetitionOverride": words.map { $0 ? "1" : "0" } ?? "default",
    "completionHeadingsOverride": headings.map { $0 ? "1" : "0" } ?? "default"], options: [.prettyPrinted, .sortedKeys])
    .write(to: output.appendingPathComponent("prototype-controls.json"), options: .withoutOverwriting)
