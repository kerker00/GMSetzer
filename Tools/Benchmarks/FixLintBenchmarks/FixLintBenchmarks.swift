import Benchmark
import BenchmarkCorpus
import GMSetzer

/// No sampling is performed by registration/listing. Every case has a setup
/// preflight; per-iteration eligibility checks are part of driver overhead.
let benchmarks: @Sendable () -> Void = {
    for count in [100, 1_000] {
        let input = try! FixLintWorkload.planInput(count: count)
        let plan = LintFixPlanner.plan(input.selections)
        precondition(FixLintWorkload.eligible(plan, input: input, kind: .clean))
        precondition(try! plan.applying(to: input.snapshots) == input.expected)
        let settings = Benchmark.Configuration(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
            tags: ["corpus": FixLintWorkload.name, "documents": String(count)],
            warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
        Benchmark("GMSetzer fix plan \(count) documents", configuration: settings) { benchmark in
            for _ in benchmark.scaledIterations {
                let result = LintFixPlanner.plan(input.selections)
                guard FixLintWorkload.eligible(result, input: input, kind: .clean) else { throw FixLintWorkload.Failure.ineligible }
                blackHole(result)
            }
        }
        Benchmark("GMSetzer fix apply \(count) documents", configuration: settings) { benchmark in
            for _ in benchmark.scaledIterations {
                let result = try plan.applying(to: input.snapshots)
                guard result == input.expected else { throw FixLintWorkload.Failure.ineligible }
                blackHole(result)
            }
        }
        for kind in [FixLintWorkload.AllKind.whitespace, .chain] {
            let all = try! FixLintWorkload.allInput(count: count, kind: kind)
            precondition(FixLintWorkload.eligible(try! FixLintWorkload.run(all), input: all))
            let settings = Benchmark.Configuration(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
                tags: ["corpus": FixLintWorkload.name, "paragraphs": String(count),
                       "lint-configuration": all.configuration.identity, "maximum-rounds": "3"],
                warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
            Benchmark("GMSetzer fix all \(kind.rawValue) \(count) paragraphs", configuration: settings) { benchmark in
                for _ in benchmark.scaledIterations {
                    let result = try FixLintWorkload.run(all)
                    guard FixLintWorkload.eligible(result, input: all) else { throw FixLintWorkload.Failure.ineligible }
                    blackHole(result)
                }
            }
        }
    }
}
