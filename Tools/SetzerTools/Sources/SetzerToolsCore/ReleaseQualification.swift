/// Verifies complete main CI evidence through the canonical GitHub API.
/// A receipt is descriptive output; it is never accepted as authorization.
public enum ReleaseQualification {
    static let repository = "kerker00/GMSetzer"
    static let workflowPath = ".github/workflows/ci.yml"
    static let apiRoot = "repos/\(repository)"

    /// The reviewed six-job scope. Job success alone can hide skipped steps.
    static var requiredSteps: [String: [String]] {
        var jobs = [
            "Apple deployment targets / Swift 6.2": [
                "Select Xcode 26.2", "Report existing toolchain and SDKs",
                "Build all library modules for each deployment variant"],
            "DocC / Swift 6.2": [
                "Select Xcode 26.2", "Report documentation toolchain",
                "Build all public documentation with warnings as errors",
                "Check the public source API against the reviewed candidate"],
        ]
        for os in ["macos-26-intel", "ubuntu-24.04"] {
            let setup = os == "ubuntu-24.04" ? "Install Swift 6.2" : "Select Xcode 26.2"
            jobs["Swift 6.2 / \(os)"] = [setup, "Report toolchain",
                "Test library and protected specification corpora",
                "Test optimized library and protected specification corpora",
                "Test repository tools",
                "Test independent public-HTTPS consumer in Debug and Release"]
            jobs["Development tools / Swift 6.2 / \(os)"] = [setup, "Report toolchain",
                "Install Swift 6.2 benchmark allocator on \(os == "ubuntu-24.04" ? "Linux" : "macOS")",
                "Test development tools in Debug and Release",
                "List Release benchmarks without sampling", "Report effective development dependency pins"]
        }
        return jobs
    }

    /// Uses gh's authenticated API transport. Every endpoint is constructed here;
    /// no endpoint or shell command is taken from a remote response.
    public static func verify(commit: String, runID: Int? = nil) throws -> JSON {
        try verify(commit: commit, runID: runID) { endpoint in
            try JSON.parse(Processes.output(["gh", "api", "--hostname", "github.com", endpoint]))
        }
    }

    static func verify(commit: String, runID: Int? = nil,
                       api: (String) throws -> JSON) throws -> JSON {
        guard commit.wholeMatch(of: Text.regex("[0-9a-f]{40}")) != nil else {
            throw ToolError("qualification requires a full lowercase commit SHA")
        }
        let workflow = try api("\(apiRoot)/actions/workflows/ci.yml")
        guard let workflowID = workflow["id"]?.int, workflowID > 0,
              workflow["path"]?.string == workflowPath, workflow["state"]?.string == "active"
        else { throw ToolError("canonical CI workflow is unavailable") }
        let ids: [Int]
        if let runID {
            guard runID > 0 else { throw ToolError("run ID must be positive") }
            ids = [runID]
        } else {
            let runs = try pages("\(apiRoot)/actions/workflows/\(workflowID)/runs?head_sha=\(commit)&branch=main&event=workflow_dispatch&status=success", key: "workflow_runs", api: api)
            ids = try runs.map {
                guard let id = $0["id"]?.int, id > 0 else { throw ToolError("invalid workflow run ID") }
                return id
            }
        }
        for id in ids {
            // API/transport failures propagate; only incomplete qualifications
            // may be bypassed in favor of another successful exact-commit run.
            let run = try api("\(apiRoot)/actions/runs/\(id)")
            guard let attempt = run["run_attempt"]?.int, attempt > 0,
                  valid(run: run, id: id, workflowID: workflowID, commit: commit) else { continue }
            let jobs = try pages("\(apiRoot)/actions/runs/\(id)/attempts/\(attempt)/jobs", key: "jobs", api: api)
            guard valid(jobs: jobs, id: id, attempt: attempt, commit: commit) else { continue }
            // Reject a concurrent rerun that invalidated the evidence just read.
            let fresh = try api("\(apiRoot)/actions/runs/\(id)")
            guard valid(run: fresh, id: id, workflowID: workflowID, commit: commit),
                  fresh["run_attempt"]?.int == attempt else { continue }
            return ["repository": .string(repository), "commit": .string(commit),
                    "workflowID": .number(String(workflowID)), "runID": .number(String(id)),
                    "attempt": .number(String(attempt)),
                    "jobs": .array(requiredSteps.keys.sorted().map(JSON.string))]
        }
        throw ToolError("no complete six-job main qualification for \(commit); run full ci.yml on main with development_tools, apple_targets and release_consumer enabled")
    }

    static func valid(run: JSON, id: Int, workflowID: Int, commit: String) -> Bool {
        run["id"]?.int == id && run["workflow_id"]?.int == workflowID &&
        run["path"]?.string == workflowPath && run["head_sha"]?.string == commit &&
        run["head_branch"]?.string == "main" && run["event"]?.string == "workflow_dispatch" &&
        run["status"]?.string == "completed" && run["conclusion"]?.string == "success" &&
        run["repository"]?["full_name"]?.string == repository &&
        run["head_repository"]?["full_name"]?.string == repository &&
        run["repository"]?["id"]?.int == 1464237850 &&
        run["head_repository"]?["id"]?.int == 1464237850
    }

    static func valid(jobs: [JSON], id: Int, attempt: Int, commit: String) -> Bool {
        guard jobs.count == requiredSteps.count,
              Set(jobs.compactMap { $0["name"]?.string }) == Set(requiredSteps.keys),
              Set(jobs.compactMap { $0["id"]?.int }).count == jobs.count else { return false }
        return jobs.allSatisfy { job in
            guard job["run_id"]?.int == id, job["run_attempt"]?.int == attempt,
                  job["head_sha"]?.string == commit, job["head_branch"]?.string == "main",
                  job["status"]?.string == "completed", job["conclusion"]?.string == "success",
                  let name = job["name"]?.string, let steps = job["steps"]?.array else { return false }
            return requiredSteps[name]!.allSatisfy { required in
                let matching = steps.filter { $0["name"]?.string == required }
                return matching.count == 1 && matching[0]["status"]?.string == "completed" &&
                    matching[0]["conclusion"]?.string == "success"
            }
        }
    }

    /// Bounded, counted pagination. Never silently accept a truncated inventory.
    static func pages(_ endpoint: String, key: String, api: (String) throws -> JSON) throws -> [JSON] {
        var result: [JSON] = []
        var total: Int?
        for page in 1...10 {
            let response = try api(endpoint + (endpoint.contains("?") ? "&" : "?") + "per_page=100&page=\(page)")
            guard let count = response["total_count"]?.int, count >= 0, count <= 1000,
                  total == nil || total == count, let entries = response[key]?.array,
                  entries.count <= 100 else { throw ToolError("inconsistent or excessive API pagination") }
            total = count
            result += entries
            guard result.count <= count else { throw ToolError("API inventory exceeds total_count") }
            if result.count == count { return result }
            guard entries.count == 100 else { throw ToolError("truncated API inventory") }
        }
        throw ToolError("API pagination limit exceeded")
    }
}
