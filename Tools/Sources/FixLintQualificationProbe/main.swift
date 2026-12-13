import BenchmarkCorpus
import Foundation
import GMSetzer

enum PreflightError: Error { case arguments, outputExists, ineligible(String) }
let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 3, ["--list", "--preflight"].contains(arguments[0]), arguments[1] == "--output" else {
    throw PreflightError.arguments
}
let preflight = arguments[0] == "--preflight"
let contractData = try Data(contentsOf: Bundle.module.url(forResource: "fix-contract", withExtension: "json")!)
let contract = try JSONDecoder().decode([[String: String]].self, from: contractData)
guard contract.count == 16, Set(contract.compactMap { $0["name"] }).count == 16 else {
    throw PreflightError.ineligible("invalid frozen contract")
}
let output = URL(fileURLWithPath: arguments[2], isDirectory: true)
guard !FileManager.default.fileExists(atPath: output.path) else { throw PreflightError.outputExists }
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
var rows: [[String: String]] = []
func save(_ bytes: [UInt8], _ name: String) throws {
    try Data(bytes).write(to: output.appendingPathComponent(name), options: .withoutOverwriting)
}
func require(_ value: Bool, _ detail: String) throws {
    guard value else { throw PreflightError.ineligible(detail) }
}
for count in [100, 1_000] {
    let input = try FixLintWorkload.planInput(count: count)
    let source = FixLintWorkload.snapshotBytes(input.snapshots)
    let expected = FixLintWorkload.snapshotBytes(input.expected)
    try save(source, "plan-\(count)-input.bin")
    try save(expected, "plan-\(count)-expected.bin")
    for kind in FixLintWorkload.PlanKind.allCases {
        let name = "plan-\(kind.rawValue)-\(count)"
        var row = ["name": name, "documents": String(count), "kind": kind.rawValue,
            "inputSHA512": FixLintWorkload.digest(source), "inputBytes": String(input.snapshots.values.reduce(0) { $0 + $1.count }),
            "configuration": try FixLintWorkload.whitespaceConfiguration().identity,
            "selections": String(2 * count + (kind == .clean ? 0 : 1))]
        if preflight {
            let selections = try FixLintWorkload.selections(input, kind: kind)
            let plan = LintFixPlanner.plan(selections)
            try require(FixLintWorkload.eligible(plan, input: input, kind: kind), name)
            let bytes = FixLintWorkload.planBytes(plan)
            try save(bytes, name + ".bin")
            row["planSHA512"] = FixLintWorkload.digest(bytes)
            row["completeness"] = plan.completeness.rawValue
            row["edits"] = String(plan.targets.reduce(0) { $0 + $1.edits.count })
            row["conflicts"] = String(plan.conflicts.count)
            row["skips"] = String(plan.skipped.count)
            if kind == .clean || kind == .duplicate {
                let result = try plan.applying(to: input.snapshots)
                try require(result == input.expected, name + " output")
                row["outputSHA512"] = FixLintWorkload.digest(FixLintWorkload.snapshotBytes(result))
            } else {
                do {
                    _ = try plan.applying(to: input.snapshots)
                    throw PreflightError.ineligible(name + " applied")
                } catch let error as LintFixPlanError {
                    try require(error.code == (kind == .conflict ? .conflict : .incompletePlan), name + " rejection")
                    row["applicationError"] = error.code.rawValue
                }
            }
        }
        rows.append(row)
    }
    var application = ["name": "apply-clean-\(count)", "documents": String(count),
        "inputSHA512": FixLintWorkload.digest(source), "expectedOutputSHA512": FixLintWorkload.digest(expected)]
    if preflight {
        let plan = LintFixPlanner.plan(input.selections)
        try require(FixLintWorkload.eligible(plan, input: input, kind: .clean), "application plan")
        let result = try plan.applying(to: input.snapshots)
        try require(result == input.expected, "application output")
        try save(FixLintWorkload.snapshotBytes(result), "apply-\(count)-output.bin")
        application["outputSHA512"] = FixLintWorkload.digest(FixLintWorkload.snapshotBytes(result))
        var changed = input.snapshots
        changed[FixLintWorkload.key(count - 1)]![0] = 33
        let before = changed
        do {
            _ = try plan.applying(to: changed)
            throw PreflightError.ineligible("stale application accepted")
        } catch let error as LintFixPlanError {
            try require(error.code == .staleSnapshot && changed == before, "stale application rejection")
            application["staleApplicationError"] = error.code.rawValue
        }
    }
    rows.append(application)
    for kind in FixLintWorkload.AllKind.allCases {
        let input = try FixLintWorkload.allInput(count: count, kind: kind)
        let name = "all-\(kind.rawValue)-\(count)"
        try save(input.source, name + "-input.md")
        try save(input.expected, name + "-expected.md")
        var row = ["name": name, "paragraphs": String(count), "kind": kind.rawValue,
            "inputBytes": String(input.source.count), "inputSHA512": FixLintWorkload.digest(input.source),
            "expectedOutputSHA512": FixLintWorkload.digest(input.expected), "configuration": input.configuration.identity,
            "allowReviewRequired": String(input.policy.allowReviewRequired), "consent": "[]", "maximumRounds": "3"]
        if preflight {
            let result = try FixLintWorkload.run(input)
            try require(FixLintWorkload.eligible(result, input: input), name)
            try save(result.source, name + "-output.md")
            row["outputSHA512"] = FixLintWorkload.digest(result.source)
            row["rounds"] = String(result.rounds)
            row["termination"] = result.stopReason.rawValue
            row["remainingFindings"] = String(result.findings.count)
            row["fixesApplied"] = String(result.history.reduce(0) { $0 + $1.fixesApplied })
            row["deferredFixes"] = String(result.history.reduce(0) { $0 + $1.deferredFixes })
            let history = result.history.flatMap {
                [$0.before.digest.map(String.init).joined(separator: ","), $0.after.digest.map(String.init).joined(separator: ","),
                 String($0.fixesApplied), String($0.deferredFixes)]
            }
            let historyBytes = FixLintWorkload.framed(history)
            try save(historyBytes, name + "-history.bin")
            row["historySHA512"] = FixLintWorkload.digest(historyBytes)
            if kind == .chain {
                let limited = try FixLintWorkload.run(input, maximumRounds: 1)
                try require(limited.rounds == 1 && limited.stopReason == .roundLimit
                    && limited.findings.count == count && limited.report?.source == limited.source, name + " round limit")
                row["limitedTermination"] = limited.stopReason.rawValue
                let denied = try MarkdownLint.fixAll(bytes: input.source, configuration: input.configuration)
                try require(denied.stopReason == .noApplicableFixes && denied.rounds == 0
                    && denied.source == input.source && denied.lastPlan?.skipped.count == count
                    && denied.lastPlan?.skipped.allSatisfy { $0.reason == .reviewRequired } == true, name + " review policy")
                row["deniedSkips"] = String(denied.lastPlan!.skipped.count)
            }
        }
        rows.append(row)
    }
}
try require(rows.count == contract.count, "frozen case count")
for row in rows {
    guard let expected = contract.first(where: { $0["name"] == row["name"] }) else {
        throw PreflightError.ineligible("unknown case")
    }
    try require(row.allSatisfy { expected[$0.key] == $0.value }, "frozen fields: " + row["name"]!)
    if preflight { try require(row == expected, "frozen result: " + row["name"]!) }
}
let inventory: [String: Any] = ["schemaVersion": 1, "corpus": FixLintWorkload.name,
    "mode": arguments[0], "timingSamples": 0, "status": preflight ? "preflight-only" : "listed-only",
    "contractSHA512": FixLintWorkload.digest(Array(contractData)), "preflightPassed": preflight,
    "measurementCases": [100, 1_000].flatMap { count in
        ["GMSetzer fix plan \(count) documents", "GMSetzer fix apply \(count) documents",
         "GMSetzer fix all whitespace \(count) paragraphs", "GMSetzer fix all chain \(count) paragraphs"]
    }, "cases": rows]
try JSONSerialization.data(withJSONObject: inventory, options: [.prettyPrinted, .sortedKeys])
    .write(to: output.appendingPathComponent("inventory.json"), options: .withoutOverwriting)
print("\(FixLintWorkload.name): \(rows.count) workload/control cases; \(arguments[0]); no timing samples")
