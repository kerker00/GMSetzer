import Foundation

/// A frozen release matrix. Listing checks inputs; sampling requires a separate,
/// revision/host/contract-bound owner approval. Raw evidence stays outside Git.
public enum ReleaseLintAcceptance {
    public static let contractPath = "Tools/ReleaseAcceptance/contract.json"

    public static func validatePolicy(_ contract: JSON) throws {
        guard contract["format"]?.int == 1, contract["repetitions"]?.int == 3,
              contract["warmupIterations"]?.int == 1, contract["maximumIterations"]?.int == 10000,
              contract["maximumDurationSeconds"]?.int == 5, contract["timeoutSecondsPerProcess"]?.int == 180,
              contract["budgetStatus"]?.string == "proposed-owner-approval-required",
              contract["nativeProse5MB"]?.string == "known-overload-not-full-gate" else {
            throw ToolError("Unsupported release sampling policy")
        }
    }

    public static func validate(_ inventory: JSON, names: [String], contract: JSON) throws {
        guard let expected = contract["cases"]?.array, !expected.isEmpty,
              let rows = inventory.array, rows.count == expected.count,
              names.count == expected.count, Set(names).count == names.count else {
            throw ToolError("Missing or duplicate release cases")
        }
        var ids = Set<String>()
        for entry in expected {
            guard let frozen = entry["inventory"], let id = frozen["id"]?.string,
                  ids.insert(id).inserted, frozen["completeness"]?.string == "complete",
                  let name = frozen["name"]?.string,
                  rows.filter({ $0["id"]?.string == id }).count == 1,
                  let row = rows.first(where: { $0["id"]?.string == id }),
                  row.compact(sortedKeys: true) == frozen.compact(sortedKeys: true),
                  names.filter({ $0.components(separatedBy: " (")[0] == name }).count == 1,
                  let wall = entry["wallP50Milliseconds"]?.double, wall.isFinite, wall > 0,
                  let rss = entry["peakRSSBytes"]?.int, rss > 0 else {
                throw ToolError("Changed, partial or invalid release case")
            }
        }
    }

    public static func validateApproval(_ approval: JSON, revision: String, contractSHA256: String,
                                        host: String) throws {
        guard approval["status"]?.string == "owner-approved",
              approval["revision"]?.string == revision,
              approval["contractSHA256"]?.string == contractSHA256,
              approval["platform"]?.string == host,
              approval["nativeProse5MB"]?.string == "known-overload-not-full-gate" else {
            throw ToolError("Sampling requires explicit owner approval of this revision, contract, host and retained 5 MB prose boundary")
        }
    }

    public static func run(tool: String, binary: String, output requested: String,
                           measure: Bool, approvalPath: String?) throws {
        let root = try Repository.root(), output = Paths.absolute(requested)
        // Never allow raw execution records to enter the tracked source tree.
        guard Paths.isWithin(output, Paths.join(root, ".artifacts")), !Files.exists(output) else {
            throw ToolError("Choose a new output directory below .artifacts")
        }
        let paths = try BenchmarkRunners.requireExecutables(tool, binary)
        let tool = paths[0], binary = paths[1]
        let revision = try BenchmarkRunners.gitLines(root, "rev-parse", "HEAD").first ?? ""
        let contractFile = Paths.join(root, contractPath), contract = try Files.json(contractFile)
        let contractHash = try Files.digest(contractFile)
        try validatePolicy(contract)
        var approval: JSON = .null
        if measure {
            guard try BenchmarkRunners.gitLines(root, "status", "--porcelain").isEmpty else {
                throw ToolError("Commit the measurement source and keep the tree clean")
            }
            guard let approvalPath else { throw ToolError("--run requires --approval <owner-approved.json>") }
            approval = try Files.json(approvalPath)
            try validateApproval(approval, revision: revision, contractSHA256: contractHash, host: Host.platform)
        }
        let sources = Files.sortedPaths(Files.sources(root, below: "Sources")
            + Files.sources(root, below: "Tools/Sources/BenchmarkCorpus")
            + Files.sources(root, below: "Tools/Benchmarks/ReleaseLintBenchmarks")
            + Files.sources(root, below: "Tools/SetzerTools/Sources")
            + ["Package.swift", "Tools/Package.swift", "Tools/Package.resolved", "Tools/SetzerTools/Package.swift", contractPath])
        let sourceHashes = try Files.digests(root, sources)
        let binaryHashes: JSON = ["tool": .string(try Files.digest(tool)), "benchmark": .string(try Files.digest(binary))]
        let allocators = try BenchmarkRunners.allocatorDigests(binary)
        var receipt: JSON = ["revision": .string(revision), "contractSHA256": .string(contractHash),
            "sourceSHA256": sourceHashes, "binarySHA256": binaryHashes, "allocatorSHA256": allocators,
            "startedUTC": .string(Host.utcNow()), "platform": .string(Host.platform),
            "logicalCPUs": JSON(Host.logicalCPUs), "physicalMemoryBytes": JSON(Int(ProcessInfo.processInfo.physicalMemory)),
            "swift": .string(try BenchmarkRunners.compilerVersion("swift")), "loadBefore": Host.loadAverage(),
            "timeUnits": "nanoseconds for off controls; microseconds otherwise", "approval": approval, "status": "listing", "samples": [],
            "workingTreeStatusBeforeOutput": .array(try BenchmarkRunners.gitLines(root, "status", "--short").map(JSON.string))]
        #if os(macOS)
        receipt["cpu"] = .string(String(decoding: try ChildProcess.capture(["sysctl", "-n", "machdep.cpu.brand_string"], timeout: 10).stdout, as: UTF8.self))
        #else
        receipt["cpu"] = .string(try Files.text("/proc/cpuinfo"))
        #endif
        try Files.createDirectory(output)
        func save() throws { try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json")) }
        try save()
        defer {
            receipt["finishedUTC"] = .string(Host.utcNow()); receipt["loadAfter"] = Host.loadAverage()
            try? save()
            let hashes = try? Files.digests(output, Files.sortedPaths(Files.find(below: output, suffix: "")))
            if let hashes { try? Files.write(hashes.formatted(), to: Paths.join(output, "sha256.json")) }
        }
        var environment = ChildProcess.cleanEnvironment(removing: ["GMSETZER_RELEASE_CASE", "GMSETZER_RELEASE_INVENTORY"])
        let common = ["--baseline-storage-path", output, "--format", "markdown", "--grouping", "benchmark",
                      "--no-progress", "--targets", "ReleaseLintBenchmarks",
                      "--benchmark-executable-paths", binary]
        func execute(_ stem: String, command: String, filter: String? = nil) throws -> ChildProcess.ObservedOutcome {
            let inventory = Paths.join(output, stem + ".inventory.json")
            environment["GMSETZER_RELEASE_INVENTORY"] = inventory
            let started = Host.monotonicSeconds(), load = Host.loadAverage()
            let units = environment["GMSETZER_RELEASE_CASE"]?.hasPrefix("off.") == true ? "nanoseconds" : "microseconds"
            let result = try ChildProcess.runObserved([tool, "--command", command] + common + ["--time-units", units]
                + (filter.map { ["--filter", BenchmarkRunners.exactFilter($0)] } ?? []),
                stdout: Paths.join(output, stem + ".stdout"), stderr: Paths.join(output, stem + ".stderr"),
                environment: environment, timeout: 180, grace: 2)
            let process: JSON = ["timeUnits": .string(units), "exit": JSON(Int(result.outcome.code)), "timedOut": .bool(result.outcome.timedOut),
                                 "peakRSSBytes": JSON(result.peakRSSBytes), "loadBefore": load,
                                 "loadAfter": Host.loadAverage(), "elapsedSeconds": JSON(Host.monotonicSeconds() - started)]
            try Files.create(process.formatted(), at: Paths.join(output, stem + ".process.json"))
            guard !result.outcome.timedOut, result.outcome.code == 0 else {
                throw ToolError("\(stem) failed/timed out; retained output is not an accepted sample")
            }
            return result
        }
        func stable() throws {
            try Files.verifyDigests(root, sourceHashes, message: "Measurement source changed")
            guard try Files.digest(tool) == binaryHashes["tool"]?.string,
                  try Files.digest(binary) == binaryHashes["benchmark"]?.string,
                  try BenchmarkRunners.allocatorDigests(binary) == allocators,
                  try BenchmarkRunners.gitLines(root, "rev-parse", "HEAD").first == revision else {
                throw ToolError("Measurement binaries, allocator or revision changed")
            }
            if measure, !(try BenchmarkRunners.gitLines(root, "status", "--porcelain")).isEmpty {
                throw ToolError("Working tree changed during measurement")
            }
        }
        do {
            _ = try execute("list", command: "list")
            let names = Text.lines(try Files.text(Paths.join(output, "list.stdout"))).filter { $0.hasPrefix("GMSetzer release ") }
            try validate(Files.json(Paths.join(output, "list.inventory.json")), names: names, contract: contract)
            receipt["listedCases"] = .array(names.map(JSON.string)); try save()
            var samples: [JSON] = []
            for entry in measure ? contract["cases"]!.array! : [] {
                let frozen = entry["inventory"]!, id = frozen["id"]!.string!, base = frozen["name"]!.string!
                let name = names.first { $0.components(separatedBy: " (")[0] == base }!
                for repetition in 1...3 {
                    try stable()
                    environment["GMSETZER_RELEASE_CASE"] = id
                    let stem = id + "-" + String(repetition)
                    receipt["status"] = .string("running " + stem); try save()
                    let observed = try execute(stem, command: "run", filter: base)
                    let single: JSON = ["cases": [entry]]
                    try validate(Files.json(Paths.join(output, stem + ".inventory.json")), names: [name], contract: single)
                    let metrics = try BenchmarkRunners.Lint.resultMetrics(Files.text(Paths.join(output, stem + ".stdout")), expected: name, nanoseconds: id.hasPrefix("off."))
                    let wall = Double(metrics["wallMillisecondsP50"]!.string!)!
                    let passed = metrics["wallP50DisplayRoundedToZero"]?.bool == false
                        && wall <= entry["wallP50Milliseconds"]!.double!
                        && observed.peakRSSBytes > 0 && observed.peakRSSBytes <= entry["peakRSSBytes"]!.int!
                    samples.append(["id": .string(id), "repetition": JSON(repetition), "metrics": metrics,
                                    "peakRSSBytes": JSON(observed.peakRSSBytes), "passed": .bool(passed)])
                    receipt["samples"] = .array(samples); try save()
                    print("Completed \(stem): \(passed ? "within budgets" : "FAILED budget/precision")")
                }
            }
            try stable()
            receipt["status"] = .string(measure
                ? (samples.allSatisfy { $0["passed"]?.bool == true } ? "sampled-within-approved-scope" : "failed-budgets")
                : "listed-not-measured")
            try save()
            if measure, samples.contains(where: { $0["passed"]?.bool != true }) { throw ToolError("Release performance budget failed") }
        } catch {
            receipt["status"] = "failed"; receipt["error"] = .string(String(describing: error)); try? save()
            throw error
        }
    }
}
