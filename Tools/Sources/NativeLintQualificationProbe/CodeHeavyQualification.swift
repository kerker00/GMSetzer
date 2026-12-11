import BenchmarkCorpus
import Foundation
import GMSetzer

@MainActor
func codeHeavyQualification(output: URL) throws {
    let parser = try NativeLintWorkload.parser()
    let compiled = NativeLintWorkload.configuration()
    guard compiled.issues.isEmpty,
          compiled.configuration.effectiveRules(for: NativeLintWorkload.key).count == 168 else {
        throw NativePreflightError.configuration
    }
    var cases: [[String: String]] = []
    for (label, bytes) in [("100 KB", 100_000), ("1 MB", 1_000_000), ("5 MB", 5_000_000)] {
        let input = NativeCodeLintWorkload.input(minimumBytes: bytes)
        let document = parser.parse(input.source)
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document), configuration: compiled.configuration)
        guard document.diagnostics.isEmpty, result.completeness == .complete, result.documents.count == 1,
              result.documents[0].report.skippedRules.isEmpty,
              result.documents[0].report.directiveIssues.isEmpty, result.codedIssues.isEmpty else {
            throw NativePreflightError.skippedRule("code-heavy: " + result.completeness.rawValue)
        }
        let report = result.documents[0].report
        let filename = NativeCodeLintWorkload.name + "-" + String(bytes) + ".md"
        try Data(input.source.utf8).write(to: output.appendingPathComponent(filename), options: .withoutOverwriting)
        var row = NativeCodeLintWorkload.inventoryRow(input, document: document, result: result,
            configuration: compiled.configuration, size: label)
        row["inputFile"] = filename
        cases.append(row)
        print("\(NativeCodeLintWorkload.name) \(label): \(document.source.count) bytes, \(report.findings.count) findings, complete")
    }
    let value: [String: Any] = ["schemaVersion": 1, "preflightOnly": true, "timingSamples": 0,
        "scope": "Fixed mixed prefix plus opaque code bytes, all 168 native defaults and the WP25d3a explicit host context. Not a prose-heavy or exhaustive feature workload.", "cases": cases]
    try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
        .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
}
