import BenchmarkCorpus
import Testing

struct ReleaseLintWorkloadTests {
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
