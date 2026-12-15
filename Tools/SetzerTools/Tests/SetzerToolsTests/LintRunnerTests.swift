import Foundation
import Testing
@testable import SetzerToolsCore

@Suite struct LintRunnerTests {
    private func fixture() throws -> (JSON, JSON, [String]) {
        let contract = try JSON.parse(Files.text(Paths.join(repositoryRoot, BenchmarkRunners.Lint.inputContractPath)))
        let rows = contract["cases"]!.array!.map { item -> JSON in
            var row = item
            row["inputSHA256"] = nil
            if row["configuration"] == nil { row["configuration"] = "control-identity" }
            if row["findings"] == nil { row["findings"] = "5" }
            return row
        }
        return (contract, .array(rows), rows.map { $0["name"]!.string! + " (tags: fixture)" })
    }

    @Test func frozenInputsAndAllNineControlsAreRequired() throws {
        let (contract, inventory, names) = try fixture()
        try BenchmarkRunners.Lint.validateInventory(inventory, listedNames: names, contract: contract)
        #expect(inventory.array!.count == 12)
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(.array(Array(inventory.array!.prefix(9))), listedNames: names, contract: contract)
        }
        var duplicate = names
        duplicate[0] = names[1]
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(inventory, listedNames: duplicate, contract: contract)
        }
    }

    @Test func legacyControlRetainsItsOwnFindingScope() throws {
        let (contract, original, names) = try fixture()
        var legacy = original
        legacy[7]["findings"] = "20000"
        try BenchmarkRunners.Lint.validateInventory(legacy, listedNames: names, contract: contract)
        var recommended = original
        recommended[2]["findings"] = "20000"
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(recommended, listedNames: names, contract: contract)
        }
    }

    @Test(arguments: ["inputSHA512", "bytes", "completeness", "findings", "configuration", "skippedRules", "directiveIssues", "corpus", "profile"])
    func staleOrPartialFullInputIsRejected(field: String) throws {
        let (contract, original, names) = try fixture()
        var changed = original
        changed[9][field] = .string(field == "completeness" ? "finding-limit-reached" : "wrong")
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(changed, listedNames: names, contract: contract)
        }
    }

    @Test func duplicateInventoryAndUnexpectedCasesAreRejected() throws {
        let (contract, original, names) = try fixture()
        var changed = original
        changed[11] = changed[9]
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(changed, listedNames: names, contract: contract)
        }
        var replaced = names
        replaced[0] = "GMSetzer unexpected"
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(original, listedNames: replaced, contract: contract)
        }
    }

    private static let name = "GMSetzer Lint recommended full GFM 5 MB (bytes: 5000249)"
    private static let result = """
    ### \(name)
    | Metric | p0 | p25 | p50 | p75 | p90 | p99 | p100 | Samples |
    | Malloc (bytes total) * | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 8 |
    | Malloc (total) * | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 8 |
    | Time (wall clock) (μs) * | 0 | 1 | 0 | 3 | 4 | 5 | 6 | 8 |
    """

    @Test func nanosecondExportPreservesFastNonzeroMeasurements() throws {
        let text = Self.result.replacingOccurrences(of: "(μs)", with: "(ns)")
            .replacingOccurrences(of: "| 0 | 1 | 0 |", with: "| 0 | 1 | 125 |")
        let metrics = try BenchmarkRunners.Lint.resultMetrics(text, expected: Self.name, nanoseconds: true)
        #expect(Double(metrics["wallMillisecondsP50"]!.string!) == 0.000125)
        #expect(metrics["wallP50DisplayRoundedToZero"]?.bool == false)
        #expect(throws: ToolError.self) {
            try BenchmarkRunners.Lint.resultMetrics(Self.result, expected: Self.name, nanoseconds: true)
        }
        #expect(throws: ToolError.self) {
            try BenchmarkRunners.Lint.resultMetrics(text, expected: Self.name)
        }
    }

    @Test func zeroDisplayWithRealSamplesIsAccepted() throws {
        let metrics = try BenchmarkRunners.Lint.resultMetrics(Self.result, expected: Self.name)
        #expect(metrics["wallP50DisplayRoundedToZero"]?.bool == true)
        #expect(Double(metrics["wallMillisecondsP50"]!.string!) == 0)
    }

    @Test(arguments: [result.replacingOccurrences(of: "| 8 |", with: "| 0 |"), result + "\n" + result, "child failed"])
    func emptyAmbiguousOrFailedOutputsAreNotSamples(text: String) {
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.resultMetrics(text, expected: Self.name)
        }
    }
}
