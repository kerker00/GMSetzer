import Foundation
import Testing
@testable import SetzerToolsCore

struct ReleaseLintAcceptanceTests {
    private var row: JSON { ["id": "example", "name": "GMSetzer release example", "completeness": "complete"] }
    private func contract(_ rows: [JSON]) -> JSON {
        ["cases": .array(rows.map { ["inventory": $0, "wallP50Milliseconds": 5, "peakRSSBytes": 1000] })]
    }

    @Test func inventoryMustMatchEntireFrozenCaseAndUniqueName() throws {
        let names = ["GMSetzer release example (bytes: 123)"]
        try ReleaseLintAcceptance.validate(.array([row]), names: names, contract: contract([row]))
        for rows in [[], [row, row]] {
            #expect(throws: ToolError.self) {
                try ReleaseLintAcceptance.validate(.array(rows), names: names, contract: contract([row]))
            }
        }
        for names in [[], names + names, ["GMSetzer release other"]] {
            #expect(throws: ToolError.self) {
                try ReleaseLintAcceptance.validate(.array([row]), names: names, contract: contract([row]))
            }
        }
        for field in ["inputSHA512", "configurationSHA512", "findings", "completeness"] {
            var changed = row; changed[field] = "changed"
            #expect(throws: ToolError.self) {
                try ReleaseLintAcceptance.validate(.array([changed]), names: names, contract: contract([row]))
            }
        }
        var partial = row; partial["completeness"] = "partial"
        #expect(throws: ToolError.self) {
            try ReleaseLintAcceptance.validate(.array([partial]), names: names, contract: contract([partial]))
        }
    }

    @Test func samplingApprovalIsBoundToRevisionHostMatrixAndExplicitBoundary() throws {
        let approval: JSON = ["status": "owner-approved", "revision": "abc", "contractSHA256": "def",
                              "platform": "host", "nativeProse5MB": "known-overload-not-full-gate"]
        try ReleaseLintAcceptance.validateApproval(approval, revision: "abc", contractSHA256: "def", host: "host")
        for key in ["status", "revision", "contractSHA256", "platform", "nativeProse5MB"] {
            var invalid = approval; invalid[key] = "wrong"
            #expect(throws: ToolError.self) {
                try ReleaseLintAcceptance.validateApproval(invalid, revision: "abc", contractSHA256: "def", host: "host")
            }
        }
    }

    @Test func observedProcessRetainsExitAndTimeoutWithoutKillingCaller() throws {
        let scratch = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "rss-test-")
        defer { try? Files.remove(scratch) }
        let out = Paths.join(scratch, "out"), err = Paths.join(scratch, "err")
        let exited = try ChildProcess.runObserved(["/bin/sh", "-c", "exit 7"], stdout: out, stderr: err, timeout: 2)
        #expect(exited.outcome == .init(code: 7, timedOut: false))
        #expect(exited.peakRSSBytes >= 0)
        let timed = try ChildProcess.runObserved(["/bin/sh", "-c", "trap '' TERM; sleep 5 & wait"],
                                                 stdout: out, stderr: err, timeout: 0.05, grace: 0.05)
        #expect(timed.outcome.timedOut)
        #expect(timed.outcome.code != 0)
    }

    @Test func checkedInMatrixHasAll35CompleteUniqueCasesAndPositiveBudgets() throws {
        let frozen = try Files.json(Paths.join(repositoryRoot, ReleaseLintAcceptance.contractPath))
        try ReleaseLintAcceptance.validatePolicy(frozen)
        for field in ["repetitions", "warmupIterations", "maximumIterations", "maximumDurationSeconds", "timeoutSecondsPerProcess"] {
            var changed = frozen; changed[field] = 0
            #expect(throws: ToolError.self) { try ReleaseLintAcceptance.validatePolicy(changed) }
        }
        let rows = frozen["cases"]!.array!.map { $0["inventory"]! }
        #expect(rows.count == 35)
        try ReleaseLintAcceptance.validate(.array(rows), names: rows.map { $0["name"]!.string! }, contract: frozen)
        #expect(!rows.contains { $0["id"]?.string == "native-prose.analysis.5000000" })
    }
}
