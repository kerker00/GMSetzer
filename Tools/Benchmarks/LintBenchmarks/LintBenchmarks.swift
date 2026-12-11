import Benchmark
import BenchmarkCorpus
import GMSetzer
import Foundation

private func measurement(_ text: String, configuration: String, findings: Int,
                         completeness: String, corpus: String = "mixed-v1") -> Benchmark.Configuration {
    .init(metrics: [.wallClock, .mallocCountTotal, .mallocBytesCount],
          tags: ["bytes": String(text.utf8.count), "corpus": corpus, "profile": "gfm",
                 "lint-configuration": configuration, "findings": String(findings), "completeness": completeness],
          warmupIterations: 1, maxDuration: .seconds(5), maxIterations: 10_000)
}

/// Pure GMSetzer Lint analysis cost (WP06/WP10 harness).
///
/// Parsing happens once outside the clock; each iteration analyses the same
/// immutable document, so the numbers exclude parsing and host I/O. Facts/indexes built by analysis count inside it.
/// The inputs are the frozen `mixed-v1` corpus at nominal 100 KB / 1 MB / 5 MB.
///
/// Configurations measured:
/// - `off`: the API default; the acceptance target is no measurable work.
/// - `native-legacy`: the three 1.0 rules through `NativeAnalyzer`, the
///   reference point for the legacy rules inside `LintAnalyzer`.
/// - `recommended`: twelve native preset members, extension-conditional. GFM
///   enables tables; footnotes and front matter are absent in this corpus.
/// All three modes use the same GFM parse, selected before the first measured
/// baseline. Parsing, configuration compilation and report preflight are setup.
/// A finding-limit result remains labelled partial, never a full-document gate.
/// Set GMSETZER_LINT_INVENTORY to a temporary JSON path during list/preflight.
private func sourceFingerprint(_ text: String) -> String {
    LintSnapshotIdentity(Array(text.utf8)).digest.map { String(format: "%02x", $0) }.joined()
}
private enum LintBenchmarkError: Error { case incompleteFullInput }

let benchmarks: @Sendable () -> Void = {
    let recommended = LintConfigurationCompiler.compile([
        LintConfigurationLayer(origin: "benchmark", preset: .recommended)]).configuration
    let context: LintContext = {
        var value = LintContext(); value.dialect = .gfm
        value.extensions = Set(Profile.gfm.extensions.map(\.identifier)); return value
    }()
    var inventory: [[String: String]] = []
    for (label, bytes) in [("100 KB", 100_000), ("1 MB", 1_000_000), ("5 MB", 5_000_000)] {
        let text = Corpus.document(bytes: bytes)
        let document = MarkdownParser(profile: .gfm).parse(text)
        let fingerprint = sourceFingerprint(text)
        let off = try! LintAnalyzer.analyze(document, context: context, configuration: .off)
        inventory.append(["name": "GMSetzer Lint off \(label)", "corpus": "mixed-v1", "profile": "gfm",
                          "inputSHA512": fingerprint, "skippedRules": String(off.skippedRules.count), "directiveIssues": String(off.directiveIssues.count),
                          "size": label, "bytes": String(text.utf8.count), "mode": "off",
                          "configuration": LintConfiguration.off.identity, "findings": String(off.findings.count),
                          "completeness": off.completeness.rawValue])
        Benchmark("GMSetzer Lint off \(label)",
                  configuration: measurement(text, configuration: LintConfiguration.off.identity,
                                             findings: off.findings.count, completeness: off.completeness.rawValue)) { benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try LintAnalyzer.analyze(document, context: context, configuration: .off))
            }
        }
        let legacy = NativeAnalysisConfiguration(rules: Set(NativeRule.allCases))
        let old = try! NativeAnalyzer.analyze(document, dialect: .gfm, configuration: legacy)
        inventory.append(["name": "GMSetzer native-legacy analysis \(label)", "corpus": "mixed-v1", "profile": "gfm",
                          "inputSHA512": fingerprint, "skippedRules": "0", "directiveIssues": "0",
                          "size": label, "bytes": String(text.utf8.count), "mode": "native-legacy",
                          "configuration": legacy.identity, "findings": String(old.findings.count), "completeness": "complete"])
        Benchmark("GMSetzer native-legacy analysis \(label)",
                  configuration: measurement(text, configuration: legacy.identity,
                                             findings: old.findings.count, completeness: "complete")) { benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try NativeAnalyzer.analyze(document, dialect: .gfm, configuration: legacy))
            }
        }
        let report = try! LintAnalyzer.analyze(document, context: context, configuration: recommended)
        inventory.append(["name": "GMSetzer Lint recommended \(label)", "corpus": "mixed-v1", "profile": "gfm",
                          "inputSHA512": fingerprint, "skippedRules": String(report.skippedRules.count), "directiveIssues": String(report.directiveIssues.count),
                          "size": label, "bytes": String(text.utf8.count), "mode": "recommended",
                          "configuration": recommended.identity, "findings": String(report.findings.count),
                          "completeness": report.completeness.rawValue])
        Benchmark("GMSetzer Lint recommended \(label)",
                  configuration: measurement(text, configuration: recommended.identity,
                                             findings: report.findings.count, completeness: report.completeness.rawValue)) { benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try LintAnalyzer.analyze(document, context: context, configuration: recommended))
            }
        }
    }
    for (label, bytes, expectedFindings) in [("100 KB", 100_000, 1), ("1 MB", 1_000_000, 18), ("5 MB", 5_000_000, 91)] {
        let text = LintWorkload.document(minimumBytes: bytes)
        let document = MarkdownParser(profile: .gfm).parse(text)
        let report = try! LintAnalyzer.analyze(document, context: context, configuration: recommended)
        precondition(document.diagnostics.isEmpty && report.completeness == .complete
            && report.findings.count == expectedFindings && report.skippedRules.isEmpty && report.directiveIssues.isEmpty)
        let name = "GMSetzer Lint recommended full GFM \(label)"
        inventory.append(["name": name, "corpus": LintWorkload.name, "profile": "gfm",
                          "inputSHA512": sourceFingerprint(text), "size": label,
                          "bytes": String(text.utf8.count), "mode": "recommended-full-gfm",
                          "configuration": recommended.identity, "findings": String(report.findings.count),
                          "completeness": report.completeness.rawValue,
                          "skippedRules": String(report.skippedRules.count), "directiveIssues": String(report.directiveIssues.count)])
        Benchmark(name, configuration: measurement(text, configuration: recommended.identity,
                  findings: report.findings.count, completeness: report.completeness.rawValue, corpus: LintWorkload.name)) { benchmark in
            for _ in benchmark.scaledIterations {
                let result = try LintAnalyzer.analyze(document, context: context, configuration: recommended)
                guard result.completeness == .complete, result.findings.count == expectedFindings,
                      result.skippedRules.isEmpty, result.directiveIssues.isEmpty else {
                    throw LintBenchmarkError.incompleteFullInput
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
