import Benchmark
import BenchmarkCorpus
import Foundation

/// All parsing/configuration/preflight is setup except where phase tags say
/// otherwise. A selected case avoids unrelated setup in each fresh process.
let benchmarks: @Sendable () -> Void = {
    let selected = ProcessInfo.processInfo.environment["GMSETZER_RELEASE_CASE"]
    precondition(selected == nil || ReleaseLintWorkload.identifiers.contains(selected!))
    var inventory: [[String: String]] = []
    for id in ReleaseLintWorkload.identifiers where selected == nil || id == selected {
        let operation = try! ReleaseLintWorkload.make(id)
        inventory.append(operation.inventory)
        let settings = Benchmark.Configuration(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
            tags: ["bytes": operation.inventory["bytes"]!, "id": id, "corpus": operation.inventory["corpus"]!],
            warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
        Benchmark(operation.name, configuration: settings) { benchmark in
            for _ in benchmark.scaledIterations { blackHole(try operation.run()) }
        }
    }
    if let path = ProcessInfo.processInfo.environment["GMSETZER_RELEASE_INVENTORY"] {
        let data = try! JSONSerialization.data(withJSONObject: inventory, options: [.prettyPrinted, .sortedKeys])
        try! data.write(to: URL(fileURLWithPath: path), options: .atomic)
    }
}
