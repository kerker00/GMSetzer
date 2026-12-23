import Testing
@testable import SetzerToolsCore

struct ReleaseQualificationTests {
    let commit = String(repeating: "a", count: 40)

    func run() -> JSON {
        ["id": 71, "workflow_id": 9, "path": ".github/workflows/ci.yml", "run_attempt": 1,
         "head_sha": .string(commit), "head_branch": "main", "event": "workflow_dispatch",
         "status": "completed", "conclusion": "success",
         "repository": ["id": 1464237850, "full_name": "kerker00/GMSetzer"],
         "head_repository": ["id": 1464237850, "full_name": "kerker00/GMSetzer"]]
    }

    func jobs() -> [JSON] {
        ReleaseQualification.requiredSteps.sorted { $0.key < $1.key }.enumerated().map { index, item in
            ["id": JSON(index + 1), "run_id": 71, "run_attempt": 1, "head_sha": .string(commit),
             "head_branch": "main", "name": .string(item.key), "status": "completed", "conclusion": "success",
             "steps": .array(item.value.map { ["name": .string($0), "status": "completed", "conclusion": "success"] })]
        }
    }

    func verify(run: JSON? = nil, jobs: [JSON]? = nil, fresh: JSON? = nil, explicit: Bool = false) throws -> JSON {
        let run = run ?? self.run(), jobs = jobs ?? self.jobs()
        var reads = 0
        return try ReleaseQualification.verify(commit: commit, runID: explicit ? 71 : nil) { endpoint in
            if endpoint.hasSuffix("/workflows/ci.yml") {
                return ["id": 9, "path": ".github/workflows/ci.yml", "state": "active"]
            }
            if endpoint.contains("/workflows/9/runs?") { return ["total_count": 1, "workflow_runs": [run]] }
            if endpoint.hasSuffix("/runs/71") {
                reads += 1
                return reads > 1 ? fresh ?? run : run
            }
            if endpoint.contains("/runs/71/attempts/1/jobs?") {
                return ["total_count": JSON(jobs.count), "jobs": .array(jobs)]
            }
            throw ToolError("unexpected test API endpoint: \(endpoint)")
        }
    }

    @Test(arguments: [false, true]) func completeExactCommitIsAccepted(explicit: Bool) throws {
        let receipt = try verify(explicit: explicit)
        #expect(receipt["commit"]?.string == commit)
        #expect(receipt["runID"]?.int == 71)
        #expect(receipt["jobs"]?.array?.count == 6)
    }

    @Test(arguments: ["id", "workflow_id", "path", "head_sha", "head_branch", "event", "status", "conclusion", "repository", "head_repository"])
    func wrongRunCannotQualify(field: String) {
        var run = run()
        run[field] = field == "id" || field == "workflow_id" ? 99 : "wrong"
        #expect(throws: ToolError.self) { try verify(run: run) }
    }

    @Test(arguments: ["repository", "head_repository"])
    func renamedOrReplacedRepositoryCannotQualify(field: String) {
        var run = run()
        run[field] = ["id": 1, "full_name": "kerker00/GMSetzer"]
        #expect(throws: ToolError.self) { try verify(run: run) }
    }

    @Test(arguments: ["cancelled", "skipped", "failure", "timed_out"])
    func unsuccessfulRequiredJobCannotQualify(conclusion: String) {
        var jobs = jobs()
        jobs[0]["conclusion"] = .string(conclusion)
        #expect(throws: ToolError.self) { try verify(jobs: jobs) }
    }

    @Test(arguments: ["run_id", "run_attempt", "head_sha", "head_branch", "status", "name", "id"])
    func wrongJobIdentityCannotQualify(field: String) {
        var jobs = jobs()
        jobs[0][field] = jobs[1][field] == jobs[0][field] ? .null : jobs[1][field]
        #expect(throws: ToolError.self) { try verify(jobs: jobs) }
    }

    @Test(arguments: ["missing", "skipped", "duplicate"])
    func consumerStepMustHaveRunExactlyOnce(change: String) {
        var jobs = jobs()
        let index = jobs.firstIndex { $0["name"]?.string == "Swift 6.2 / ubuntu-24.04" }!
        var steps = jobs[index]["steps"]!.array!
        let step = steps.removeLast()
        if change == "duplicate" { steps += [step, step] }
        if change == "skipped" {
            var skipped = step
            skipped["conclusion"] = "skipped"
            steps.append(skipped)
        }
        jobs[index]["steps"] = .array(steps)
        #expect(throws: ToolError.self) { try verify(jobs: jobs) }
    }

    @Test func missingJobAndPartialRerunCannotQualify() {
        #expect(throws: ToolError.self) { try verify(jobs: Array(jobs().dropLast())) }
        var fresh = run()
        fresh["run_attempt"] = 2
        #expect(throws: ToolError.self) { try verify(fresh: fresh) }
    }

    @Test func transportFailureIsNeverQualification() {
        #expect(throws: ToolError.self) {
            try ReleaseQualification.verify(commit: commit) { _ in throw ToolError("HTTP 403") }
        }
    }

    @Test func emptySearchAndWrongWorkflowFailClosed() {
        #expect(throws: ToolError.self) {
            try ReleaseQualification.verify(commit: commit) { endpoint in
                endpoint.hasSuffix("ci.yml") ? ["id": 9, "path": ".github/workflows/ci.yml", "state": "active"] :
                    ["total_count": 0, "workflow_runs": []]
            }
        }
        #expect(throws: ToolError.self) {
            try ReleaseQualification.verify(commit: commit) { _ in
                ["id": 9, "path": ".github/workflows/other.yml", "state": "active"]
            }
        }
    }

    @Test func paginationIsCompleteAndBounded() throws {
        var requests = 0
        let rows = try ReleaseQualification.pages("test", key: "jobs") { endpoint in
            requests += 1
            return ["total_count": 101, "jobs": .array(Array(repeating: .null, count: endpoint.hasSuffix("page=1") ? 100 : 1))]
        }
        #expect(rows.count == 101 && requests == 2)
        for response: JSON in [
            ["total_count": 101, "jobs": []], ["total_count": 0, "jobs": [1]],
            ["total_count": 1001, "jobs": []], ["jobs": []],
        ] {
            #expect(throws: ToolError.self) { try ReleaseQualification.pages("test", key: "jobs") { _ in response } }
        }
        var page = 0
        #expect(throws: ToolError.self) {
            try ReleaseQualification.pages("test", key: "jobs") { _ in
                page += 1
                return ["total_count": JSON(page == 1 ? 101 : 102), "jobs": .array(Array(repeating: .null, count: 100))]
            }
        }
    }

    @Test(arguments: ["", "main", "aaaa", String(repeating: "A", count: 40), "$(true)"])
    func invalidCommitNeverCallsAPI(commit: String) {
        var calls = 0
        #expect(throws: ToolError.self) {
            try ReleaseQualification.verify(commit: commit) { _ in calls += 1; return .null }
        }
        #expect(calls == 0)
    }
}

struct ReleaseConsumerTests {
    let revision = String(repeating: "b", count: 40)

    func pin() -> JSON {
        ["pins": [["identity": "gmsetzer", "kind": "remoteSourceControl",
                   "location": "https://github.com/kerker00/GMSetzer.git",
                   "state": ["revision": .string(revision), "version": "1.3.0"]]]]
    }

    @Test func correctRevisionAndVersionAreAccepted() throws {
        try ReleaseConsumer.validatePin(pin(), revision: revision, version: "1.3.0")
        try ReleaseConsumer.validatePin(pin(), revision: revision, version: nil)
    }

    @Test(arguments: ["identity", "kind", "location", "state"])
    func incorrectPinIsRejected(field: String) {
        var pin = pin()["pins"]![0]
        pin[field] = "wrong"
        #expect(throws: ToolError.self) { try ReleaseConsumer.validatePin(["pins": .array([pin])], revision: revision, version: "1.3.0") }
    }

    @Test func wrongVersionRevisionOrAdditionalDependencyIsRejected() {
        #expect(throws: ToolError.self) { try ReleaseConsumer.validatePin(pin(), revision: revision, version: "1.2.0") }
        #expect(throws: ToolError.self) { try ReleaseConsumer.validatePin(pin(), revision: String(repeating: "c", count: 40), version: nil) }
        #expect(throws: ToolError.self) { try ReleaseConsumer.validatePin(["pins": []], revision: revision, version: nil) }
        #expect(throws: ToolError.self) { try ReleaseConsumer.validatePin(["pins": .array([pin()["pins"]![0], pin()["pins"]![0]])], revision: revision, version: nil) }
    }

    @Test func unsafeOutputOrVersionCannotStartResolution() throws {
        let directory = try TemporaryDirectory()
        try directory.write("public static let current = \"1.3.0\"\n", to: "Sources/SetzerSyntax/LibraryIdentity.swift")
        #expect(throws: ToolError.self) { try ReleaseConsumer.run(root: directory.path, revision: revision, version: "1.2.0", output: directory.path + "/client") }
        #expect(!Files.exists(directory.path + "/client"))
        #expect(throws: ToolError.self) { try ReleaseConsumer.run(root: directory.path, revision: revision, output: directory.path) }
    }
}
