import Foundation
import Testing
@testable import SetzerToolsCore

@Suite struct NativeCodeRunnerTests {
    private func fixture() throws -> (JSON, JSON, [String]) {
        let contract = try JSON.parse(Files.text(Paths.join(repositoryRoot, BenchmarkRunners.Lint.nativeInputContractPath)))
        let rows = contract["cases"]!.array!.map { item -> JSON in
            var row = item
            row["inputSHA256"] = nil
            return row
        }
        return (contract, .array(rows), rows.map { $0["name"]!.string! + " (bytes: " + $0["bytes"]!.string! + ")" })
    }
    @Test func completeNativeScopeIsExplicitAndSeparate() throws {
        let (contract, inventory, names) = try fixture()
        try BenchmarkRunners.Lint.validateInventory(inventory, listedNames: names, contract: contract, nativeCodeHeavy: true)
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(inventory, listedNames: names, contract: contract)
        }
        let recommended = try JSON.parse(Files.text(Paths.join(repositoryRoot, BenchmarkRunners.Lint.inputContractPath)))
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(inventory, listedNames: names, contract: recommended, nativeCodeHeavy: true)
        }
    }
    @Test(arguments: ["inputSHA512", "mixedPrefixBytes", "codePayloadBytes", "codeLines", "enabledRuleCount",
                      "workspaceDocuments", "configuration", "findings", "completeness", "skippedRules",
                      "directiveIssues", "crossDocumentFindings", "codedIssues"])
    func changedNativeCoverageOrInputIsRejected(field: String) throws {
        let (contract, original, names) = try fixture()
        var changed = original
        changed[0][field] = "wrong"
        #expect(throws: (any Error).self) {
            try BenchmarkRunners.Lint.validateInventory(changed, listedNames: names, contract: contract, nativeCodeHeavy: true)
        }
    }
}
