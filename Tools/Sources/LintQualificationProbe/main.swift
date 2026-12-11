import BenchmarkCorpus
import Foundation
import GMSetzer

// One analysis per input, without a clock, warmup or sampling loop. This is
// eligibility evidence for a future benchmark, not a latency measurement.
enum PreflightError: Error {
    case arguments, outputExists, configuration, unexpectedReport(String)
}
let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 2, arguments[0] == "--output" else { throw PreflightError.arguments }
let output = URL(fileURLWithPath: arguments[1], isDirectory: true)
guard !FileManager.default.fileExists(atPath: output.path) else { throw PreflightError.outputExists }
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let compiled = LintConfigurationCompiler.compile([.init(origin: "preflight", preset: .recommended)])
guard compiled.issues.isEmpty else { throw PreflightError.configuration }
var context = LintContext()
context.dialect = .gfm
context.extensions = Set(Profile.gfm.extensions.map(\.identifier))
var entries: [[String: Any]] = []

@MainActor
func inspect(_ text: String, corpus: String, nominalBytes: Int, expected: LintCompleteness) throws {
    let document = MarkdownParser(profile: .gfm).parse(text)
    guard document.diagnostics.isEmpty else { throw PreflightError.unexpectedReport("parse diagnostics") }
    let report = try LintAnalyzer.analyze(document, context: context, configuration: compiled.configuration)
    guard report.completeness == expected, report.directiveIssues.isEmpty else {
        throw PreflightError.unexpectedReport(corpus + ": " + report.completeness.rawValue)
    }
    let filename = corpus + "-" + String(nominalBytes) + ".md"
    try Data(text.utf8).write(to: output.appendingPathComponent(filename), options: .withoutOverwriting)
    var entry: [String: Any] = [:]
    entry["corpus"] = corpus
    entry["nominalBytes"] = nominalBytes
    entry["actualBytes"] = document.source.count
    entry["inputFile"] = filename
    entry["configurationIdentity"] = compiled.configuration.identity
    entry["enabledRuleCount"] = compiled.configuration.effectiveRules(for: nil).count
    entry["findings"] = report.findings.count
    entry["findingsByRule"] = Dictionary(grouping: report.findings, by: { $0.rule.rawValue }).mapValues(\.count)
    entry["completeness"] = report.completeness.rawValue
    entry["skippedRules"] = report.skippedRules.map {
        ["rule": $0.rule.rawValue, "reason": $0.reason.rawValue, "detail": $0.detail]
    }
    entries.append(entry)
    print("\(corpus) \(nominalBytes): \(document.source.count) bytes, \(report.findings.count) findings, \(report.completeness.rawValue)")
}
for bytes in [100_000, 1_000_000, 5_000_000] {
    try inspect(LintWorkload.document(minimumBytes: bytes), corpus: LintWorkload.name,
                nominalBytes: bytes, expected: .complete)
}
try inspect(Corpus.document(bytes: 5_000_000), corpus: "mixed-v1", nominalBytes: 5_000_000,
            expected: .findingLimitReached)
let result: [String: Any] = [
    "schemaVersion": 1, "preflightOnly": true, "timingSamples": 0,
    "profile": "gfm", "declaredExtensions": context.extensions.sorted(),
    "conditionalRulesAbsent": ["footnote-undefined", "frontmatter-duplicate-key"],
    "maximumFindings": LintRunControl.defaultMaximumFindings, "inputs": entries,
]
let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
try data.write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
