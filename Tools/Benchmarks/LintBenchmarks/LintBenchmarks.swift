import Benchmark
import BenchmarkCorpus
import GMSetzer

private func measurement(_ text: String, corpus: String, configuration: String) -> Benchmark.Configuration {
    .init(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
          tags: ["bytes": String(text.utf8.count), "corpus": corpus, "lint-configuration": configuration],
          maxDuration: .seconds(5))
}

/// Pure GMSetzer Lint analysis cost (WP06 harness).
///
/// Parsing happens once outside the clock; each iteration analyses the same
/// immutable document, so the numbers exclude parse, index and loading time.
/// The inputs are the frozen `mixed-v1` corpus at nominal 100 KB / 1 MB / 5 MB.
///
/// Configurations measured:
/// - `off`: the API default; the acceptance target is no measurable work.
/// - `native-legacy`: the three 1.0 rules through `NativeAnalyzer`, the
///   reference point for the legacy rules inside `LintAnalyzer`.
/// The `.recommended` preset (acceptance ceilings 5 / 50 / 250 ms additional
/// analysis) and the all-rules `.markdownlint` preset are added here once the
/// configuration compiler (WP07) and the first rules (WP10) exist.
let benchmarks: @Sendable () -> Void = {
    for (label, bytes) in [("100 KB", 100_000), ("1 MB", 1_000_000), ("5 MB", 5_000_000)] {
        let text = Corpus.document(bytes: bytes)
        let document = MarkdownParser().parse(text)
        Benchmark("GMSetzer Lint off \(label)",
                  configuration: measurement(text, corpus: "mixed-v1", configuration: LintConfiguration.off.identity)) { benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try LintAnalyzer.analyze(document, configuration: .off))
            }
        }
        let legacy = NativeAnalysisConfiguration(rules: Set(NativeRule.allCases))
        Benchmark("GMSetzer native-legacy analysis \(label)",
                  configuration: measurement(text, corpus: "mixed-v1", configuration: legacy.identity)) { benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try NativeAnalyzer.analyze(document, configuration: legacy))
            }
        }
    }
}
