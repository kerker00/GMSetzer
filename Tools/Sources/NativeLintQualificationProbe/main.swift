import BenchmarkCorpus
import Foundation
import GMSetzer

enum NativePreflightError: Error { case arguments, outputExists, configuration, skippedRule(String) }
let supplied = Array(CommandLine.arguments.dropFirst())
let codeHeavy = supplied.first == "--code-heavy"
let arguments = codeHeavy ? Array(supplied.dropFirst()) : supplied
guard arguments.count == 2, arguments[0] == "--output" else { throw NativePreflightError.arguments }
let output = URL(fileURLWithPath: arguments[1], isDirectory: true)
guard !FileManager.default.fileExists(atPath: output.path) else { throw NativePreflightError.outputExists }
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
if codeHeavy {
    try codeHeavyQualification(output: output)
} else {
    let parser = try NativeLintWorkload.parser()
    let compiled = NativeLintWorkload.configuration()
    guard compiled.issues.isEmpty, NativeLintWorkload.ruleIDs.count == 168 else { throw NativePreflightError.configuration }
    var audit: [[String: Any]] = []
    let smallSource = NativeLintWorkload.document(minimumBytes: 1024)
    let small = parser.parse(smallSource)
    for id in NativeLintWorkload.ruleIDs {
        let configuration = NativeLintWorkload.configuration(rules: [id])
        guard configuration.issues.isEmpty else { throw NativePreflightError.configuration }
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(small), configuration: configuration.configuration)
        let report = result.documents[0].report
        guard result.completeness == .complete, report.skippedRules.isEmpty else {
            throw NativePreflightError.skippedRule(id.rawValue + ": " + String(describing: report.skippedRules))
        }
        audit.append(["rule": id.rawValue, "configurationIdentity": configuration.configuration.identity,
                      "completeness": result.completeness.rawValue, "findings": report.findings.count])
    }
    try Data(smallSource.utf8).write(to: output.appendingPathComponent("audit.md"), options: .withoutOverwriting)
    var inputs: [[String: Any]] = []
    for bytes in [100_000, 1_000_000, 5_000_000] {
        let text = NativeLintWorkload.document(minimumBytes: bytes)
        let document = parser.parse(text)
        let result = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(document), configuration: compiled.configuration)
        let report = result.documents[0].report
        let filename = NativeLintWorkload.name + "-" + String(bytes) + ".md"
        try Data(text.utf8).write(to: output.appendingPathComponent(filename), options: .withoutOverwriting)
        inputs.append(["nominalBytes": bytes, "actualBytes": document.source.count, "inputFile": filename,
                       "completeness": result.completeness.rawValue, "findings": report.findings.count,
                       "skippedRules": report.skippedRules.map { ["rule": $0.rule.rawValue, "reason": $0.reason.rawValue, "detail": $0.detail] },
                       "findingsByRule": Dictionary(grouping: report.findings, by: { $0.rule.rawValue }).mapValues(\.count)])
        print("\(NativeLintWorkload.name) \(bytes): \(document.source.count) bytes, \(report.findings.count) findings, \(result.completeness.rawValue)")
    }
    let controlText = NativeLintWorkload.footnoteControl()
    let controlDocument = parser.parse(controlText)
    let controlResult = try LintWorkspaceAnalyzer.analyze(NativeLintWorkload.snapshot(controlDocument), configuration: compiled.configuration)
    let controlReport = controlResult.documents[0].report
    guard controlResult.completeness == .complete, controlReport.skippedRules.isEmpty,
          controlReport.directiveIssues.isEmpty, controlResult.codedIssues.isEmpty else {
        throw NativePreflightError.skippedRule("retained footnote input: " + controlResult.completeness.rawValue)
    }
    try Data(controlText.utf8).write(to: output.appendingPathComponent("footnote-control.md"), options: .withoutOverwriting)
    let control: [String: Any] = ["inputFile": "footnote-control.md", "completeness": controlResult.completeness.rawValue,
        "findings": controlReport.findings.count,
        "skippedRules": controlReport.skippedRules.map { ["rule": $0.rule.rawValue, "reason": $0.reason.rawValue, "detail": $0.detail] }]
    let inventory: [String: Any] = ["schemaVersion": 1, "preflightOnly": true, "timingSamples": 0,
        "profile": NativeLintWorkload.name, "ruleCount": NativeLintWorkload.ruleIDs.count,
        "collectSyntaxDetails": true, "options": "all native catalogue defaults; no overrides",
        "configurationIdentity": compiled.configuration.identity, "auditBytes": small.source.count,
        "audit": audit, "inputs": inputs, "footnoteControl": control,
        "context": ["key": NativeLintWorkload.key.rawValue, "title": NativeLintWorkload.title,
                    "timestamp": NativeLintWorkload.timestamp, "tokenizer": "benchmark-utf8-div4-v1",
                    "schema": ["type": "object"], "pasteFragment": "whole source [0, sourceByteCount)",
                    "generatedRegions": [], "navigation": [],
                    "closedWorkspaceDocuments": 1, "httpReceipts": [["destination": NativeLintWorkload.destination,
                        "outcome": "reachable", "statusCode": 200, "scope": "synthetic supplied fact; no network request"]],
                    "declaredExtensions": NativeLintWorkload.context(for: small).extensions.sorted()]]
    let data = try JSONSerialization.data(withJSONObject: inventory, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
    print("Audited \(audit.count) native rules individually without skips; combined reports retain explicit completeness.")
}
