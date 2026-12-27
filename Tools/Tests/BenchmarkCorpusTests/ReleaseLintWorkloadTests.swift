import BenchmarkCorpus
import Foundation
import Testing

struct ReleaseLintWorkloadTests {
    @Test func nativeDefaultOptionsRetainTheFrozenReleaseInventory() throws {
        let tools = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: tools.appendingPathComponent("ReleaseAcceptance/contract.json"))
        let contract = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let cases = try #require(contract["cases"] as? [[String: Any]])
        for id in ["native-code.analysis.100000", "native-prose.analysis.100000"] {
            let rows = cases.compactMap { $0["inventory"] as? [String: Any] }.filter { $0["id"] as? String == id }
            #expect(rows.count == 1)
            let expected = try #require(rows.first)
            let operation = try ReleaseLintWorkload.make(id)
            #expect(NSDictionary(dictionary: operation.inventory) == NSDictionary(dictionary: expected))
        }
    }
    @Test func composedCompatibilityAndFixOperationsReturnEligibleResults() throws {
        #expect(ReleaseLintWorkload.identifiers.count == 35)
        #expect(Set(ReleaseLintWorkload.identifiers).count == 35)
        #expect(!ReleaseLintWorkload.identifiers.contains("native-prose.analysis.5000000"))
        for id in ["recommended.composed.100000", "markdownlint.composed.100000",
                   "native-code.composed.100000", "fix.plan.100", "fix.apply.100", "fix.chain.100"] {
            let operation = try ReleaseLintWorkload.make(id)
            #expect(operation.inventory["completeness"] == "complete")
            #expect(operation.inventory["configurationSHA512"]?.count == 128)
            _ = try operation.run()
        }
        #expect(throws: ReleaseLintWorkload.Failure.self) { try ReleaseLintWorkload.make("missing") }
    }
}
