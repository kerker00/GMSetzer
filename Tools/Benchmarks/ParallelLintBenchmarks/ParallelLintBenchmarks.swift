import Benchmark
import BenchmarkCorpus
import Foundation

private enum Failure: Error { case unavailable }

/// Experimental async path; never substitutes for ReleaseLintBenchmarks or its
/// synchronous API acceptance. workers=0 keeps the unchanged serial operation.
/// Full-output comparison and phase instrumentation run in ParallelLintProbe,
/// in separate processes so their allocations cannot inflate measured RSS.
let benchmarks: @Sendable () -> Void = {
    let environment = ProcessInfo.processInfo.environment
    guard let id = environment["GMSETZER_RELEASE_CASE"] else { return }
    guard let workers = environment["GMSETZER_PROTOTYPE_WORKERS"].flatMap(Int.init), [0, 1, 2, 4].contains(workers) else {
        fatalError("Select GMSETZER_PROTOTYPE_WORKERS=0|1|2|4")
    }
    let prepared = try! ReleaseLintWorkload.preparedMessagesOverride(environment["GMSETZER_PROTOTYPE_PREPARED_MESSAGES"])
    let words = try! ReleaseLintWorkload.wordRepetitionOverride(environment["GMSETZER_PROTOTYPE_WORD_REPETITION"])
    let headings = try! ReleaseLintWorkload.completionHeadingsOverride(environment["GMSETZER_PROTOTYPE_COMPLETION_HEADINGS"])
    let operation = try! ReleaseLintWorkload.make(id, preparedMessages: prepared, wordRepetition: words, completionHeadings: headings)
    let selected = prepared.map { $0 ? "1" : "0" } ?? "default"
    let selectedWords = words.map { $0 ? "1" : "0" } ?? "default"
    let selectedHeadings = headings.map { $0 ? "1" : "0" } ?? "default"
    let settings = Benchmark.Configuration(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
        tags: ["id": id, "workers": String(workers), "scope": "experimental-async", "preparedMessages": selected, "wordRepetition": selectedWords, "completionHeadings": selectedHeadings],
        warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
    if let path = environment["GMSETZER_RELEASE_INVENTORY"] {
        try! JSONSerialization.data(withJSONObject: [operation.inventory], options: [.prettyPrinted, .sortedKeys])
            .write(to: URL(fileURLWithPath: path), options: .atomic)
    }
    if let path = environment["GMSETZER_PROTOTYPE_RECEIPT"] {
        try! JSONSerialization.data(withJSONObject: ["case": id, "workers": String(workers),
            "preparedMessagesOverride": selected, "wordRepetitionOverride": selectedWords, "completionHeadingsOverride": selectedHeadings], options: [.prettyPrinted, .sortedKeys])
            .write(to: URL(fileURLWithPath: path), options: .atomic)
    }
    if workers == 0 {
        Benchmark(operation.name, configuration: settings) { benchmark in
            for _ in benchmark.scaledIterations { blackHole(try operation.run()) }
        }
    } else {
        Benchmark(operation.name, configuration: settings) { benchmark in
            guard let run = operation.prototype else { throw Failure.unavailable }
            for _ in benchmark.scaledIterations { blackHole(try await run(workers, nil)) }
        }
    }
}
