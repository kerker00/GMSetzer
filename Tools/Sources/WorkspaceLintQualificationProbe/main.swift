import BenchmarkCorpus
import Foundation
import GMSetzer

enum PreflightError: Error { case arguments, outputExists, configuration, ineligible(String) }

// Frozen WP25d3c contract; changes require a new reviewed corpus version.
let frozen: [Int: (bytes: Int, input: String, graph: String)] = [
    1_000: (142_480,
        "2335b0d4e6f215b39330484a873da481578b15c1cbbf785a1e5da16825e0d6898598fdc74f6267e41a67d6f30d5f64367c141ce41c3a34d157d5b1de5f100545",
        "d197835a4a2f170c1de8732ccb06f5ef5e537ba6190bf770c99e93ee8039f1a38d9aa2927fb4c194df45fc53d039a41d202cd724f32e3fb6fb414708c8d8e860"),
    10_000: (1_474_480,
        "535990adc97818769aee51a7510de5126d4a9f7a50287f696e8b6c844d200d92ce36a058c2503cb9a3295939e06fe7c3d0fc5633a2cf4cad250e833cb05e6358",
        "0ece47a2593d75a1b67b814ddcdf8cbd9b945e098f41e8f50176dc279d5521faade5ca1e560071d5087864c48cfc2661d1118476714359f26ef6903101f0a09b")]

func hex(_ bytes: [UInt8]) -> String {
    bytes.map { String(format: "%02x", $0) }.joined()
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 5, ["--list", "--preflight"].contains(arguments[0]),
      arguments[1] == "--documents", let count = Int(arguments[2]), [1_000, 10_000].contains(count),
      arguments[3] == "--output" else { throw PreflightError.arguments }
let output = URL(fileURLWithPath: arguments[4], isDirectory: true)
guard !FileManager.default.fileExists(atPath: output.path) else { throw PreflightError.outputExists }
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let compiled = WorkspaceLintWorkload.configuration()
guard compiled.issues.isEmpty,
      Set(compiled.configuration.effectiveRules(for: WorkspaceLintWorkload.key(0)).map(\.id))
        == Set(WorkspaceLintWorkload.rules) else { throw PreflightError.configuration }
let inputs = WorkspaceLintWorkload.inputs(count: count)
var framed: [UInt8] = []
var rows: [[String: Any]] = []
for input in inputs {
    let bytes = Array(input.source.utf8)
    // Length-prefixed UTF-8 framing binds order, identity and exact source bytes.
    framed += Array("\(input.key.rawValue.utf8.count):\(input.key.rawValue)\(bytes.count):".utf8) + bytes
    rows.append(["key": input.key.rawValue, "bytes": bytes.count,
        "sha512": hex(LintSnapshotIdentity(bytes).digest), "next": input.next.rawValue,
        "includeRange": [input.includeRange.lowerBound, input.includeRange.upperBound],
        "buildRange": [input.buildRange.lowerBound, input.buildRange.upperBound]])
}
guard inputs.reduce(0, { $0 + $1.source.utf8.count }) == frozen[count]!.bytes,
      hex(LintSnapshotIdentity(framed).digest) == frozen[count]!.input else {
    throw PreflightError.ineligible("frozen input mismatch")
}
var inventory: [String: Any] = ["schemaVersion": 1, "corpus": WorkspaceLintWorkload.name,
    "mode": arguments[0], "timingSamples": 0, "documents": count,
    "sourceBytes": inputs.reduce(0) { $0 + $1.source.utf8.count },
    "framedInputSHA512": hex(LintSnapshotIdentity(framed).digest),
    "configurationIdentity": compiled.configuration.identity,
    "rules": WorkspaceLintWorkload.rules.map(\.rawValue),
    "expectedDocumentFindings": 0, "expectedCrossDocumentFindings": 1,
    "expectedDependencies": 4 * count + 1,
    "resources": count, "navigation": count, "httpReceipts": 1,
    "generatedRegions": 2 * count, "generatedOutputBytes": WorkspaceLintWorkload.output.count,
    "generatedOutputSHA512": hex(LintSnapshotIdentity(WorkspaceLintWorkload.output).digest),
    "inputFraming": "UTF8 decimal key byte count, colon, key, decimal source byte count, colon, source; input order",
    "slugPolicy": "gmsetzer", "closedInventory": true, "collectSyntaxDetails": true,
    "maximumDocuments": LintRunControl.defaultMaximumDocuments,
    "maximumWorkspaceBytes": LintRunControl.defaultMaximumWorkspaceBytes,
    "maximumFindingsPerDocument": LintRunControl.defaultMaximumFindings,
    "inputs": rows]
if arguments[0] == "--preflight" {
    let documents = try WorkspaceLintWorkload.parse(inputs)
    guard documents.allSatisfy({ $0.diagnostics.isEmpty }) else { throw PreflightError.ineligible("parse diagnostics") }
    let snapshot = WorkspaceLintWorkload.snapshot(inputs, documents: documents)
    let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: compiled.configuration)
    guard WorkspaceLintWorkload.eligible(report, count: count) else {
        throw PreflightError.ineligible("\(report.completeness.rawValue); documents=\(report.documents.count); findings=\(report.documents.reduce(0) { $0 + $1.report.findings.count }); edges=\(report.dependencies.count); skips=\(report.documents.flatMap { $0.report.skippedRules })")
    }
    inventory["completeness"] = report.completeness.rawValue
    inventory["documentFindings"] = report.documents.reduce(0) { $0 + $1.report.findings.count }
    inventory["crossDocumentFindings"] = report.crossDocumentFindings.count
    inventory["dependencies"] = report.dependencies.count
    inventory["parseNodes"] = documents.reduce(0) { $0 + $1.nodes.count }
    let graph = report.dependencies.map { edge in
        [edge.source.rawValue, edge.target.rawValue, edge.kind.rawValue,
         edge.sourceRange.map { "\($0.lowerBound):\($0.upperBound)" } ?? "document"]
    }
    let graphData = try JSONSerialization.data(withJSONObject: graph, options: [.sortedKeys])
    let graphHash = hex(LintSnapshotIdentity(Array(graphData)).digest)
    guard graphHash == frozen[count]!.graph else { throw PreflightError.ineligible("frozen graph mismatch") }
    inventory["graphSHA512"] = graphHash
    try graphData.write(to: output.appendingPathComponent("graph.json"), options: .withoutOverwriting)
    inventory["eligible"] = true
} else {
    inventory["eligible"] = false
    inventory["status"] = "listed-only"
}
try Data(framed).write(to: output.appendingPathComponent("inputs.bin"), options: .withoutOverwriting)
try JSONSerialization.data(withJSONObject: inventory, options: [.prettyPrinted, .sortedKeys])
    .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
print("\(WorkspaceLintWorkload.name): \(count) documents; \(arguments[0]); no timing samples")
