import Foundation

/// The sequential Linux M6 stage, RSS and allocation matrix.
public enum ProgressiveMatrix {
    public static let runnerSource = "Tools/SetzerTools/Sources/SetzerToolsCore/ProgressiveMatrix.swift"

    /// The runtime and measurement sources a matrix receipt records; the same
    /// inventory `progressive-html-budget --include-measurement-tools` requires.
    public static func measurementFiles(_ root: String) -> [String] {
        Files.sortedPaths(Array(ProgressiveHTMLBudget.sourceFiles(root: root, includeMeasurementTools: true)))
    }

    /// The checkout's revision and whether runtime sources differ from it;
    /// `(nil, nil)` for a source-only transfer without its own Git checkout.
    public static func sourceRevision(_ root: String) throws -> (revision: String?, changed: Bool?) {
        guard Processes.which("git") != nil else { return (nil, nil) }
        func git(_ arguments: String...) throws -> (code: Int32, output: String) {
            let scratch = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "setzer-tools-git-")
            defer { try? Files.remove(scratch) }
            let outcome = try ChildProcess.run(["git", "-C", root] + arguments, stdout: Paths.join(scratch, "out"),
                                               stderr: Paths.join(scratch, "err"), timeout: 60)
            return (outcome.code, try Files.text(Paths.join(scratch, "out")))
        }
        let top = try git("rev-parse", "--show-toplevel")
        guard top.code == 0, Paths.resolved(top.output.trimmingCharacters(in: .whitespacesAndNewlines)) == Paths.resolved(root) else {
            return (nil, nil)
        }
        let revision = try git("rev-parse", "HEAD").output.trimmingCharacters(in: .whitespacesAndNewlines)
        let diff = try git("diff", "--quiet", "HEAD", "--", "Package.swift", "Sources")
        guard diff.code == 0 || diff.code == 1 else { throw ToolError("cannot inspect runtime source changes") }
        let tracked = Set(Text.lines(try git("ls-tree", "-r", "--name-only", "HEAD", "--", "Package.swift", "Sources").output)
            .filter { $0 == "Package.swift" || $0.hasSuffix(".swift") })
        let actual = Set(["Package.swift"] + Files.sources(root, below: "Sources"))
        return (revision, diff.code == 1 || tracked != actual)
    }

    static func hostState() -> JSON {
        func text(_ path: String) -> JSON { Files.optionalText(path).map(JSON.string) ?? .null }
        return ["loadavg": Host.loadAverage(), "thermal_millidegrees_c": text("/sys/class/thermal/thermal_zone0/temp"),
                "scaling_governor": text("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"),
                "scaling_frequency_khz": text("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq")]
    }

    /// CPUs this process may run on, from `/proc/self/status`.
    static func affinity() -> JSON {
        guard let status = Files.optionalText("/proc/self/status"),
              let line = Text.lines(status).first(where: { $0.hasPrefix("Cpus_allowed_list:") }) else { return .null }
        var cpus: [Int] = []
        for part in line.dropFirst("Cpus_allowed_list:".count).trimmingCharacters(in: .whitespaces).split(separator: ",") {
            let bounds = part.split(separator: "-").compactMap { Int($0) }
            if bounds.count == 2 { cpus += Array(bounds[0]...bounds[1]) } else if let cpu = bounds.first { cpus.append(cpu) }
        }
        return .array(cpus.sorted().map { JSON($0) })
    }

    /// Replaces process-specific addresses so repeated messages compare equal.
    public static func normalizedMessage(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).replacing(/0x[0-9a-fA-F]+/, with: "0x<address>")
    }

    /// Validates one probe record against the requested allocation pipeline.
    public static func record(_ stdout: String, allocator: String?) throws -> JSON {
        let record = try JSON.parse(stdout)
        guard let interposed = record["allocation_interposition"]?.bool, interposed == (allocator != nil) else {
            throw ToolError("allocation interposition does not match the requested pipeline")
        }
        return record
    }

    static func execute(_ binary: String, _ size: Int, _ workload: String, _ syntax: String, _ mode: String,
                        iterations: Int = 1, allocator: String? = nil) throws -> (JSON, String) {
        var environment = ChildProcess.cleanEnvironment(removing: ["LD_PRELOAD"])
        if let allocator { environment["LD_PRELOAD"] = allocator }
        let start = Host.monotonicSeconds()
        let result = try ChildProcess.capture([binary, String(size), String(iterations), workload, syntax, mode],
                                              environment: environment, timeout: 240)
        var parsed = try record(String(decoding: result.stdout, as: UTF8.self), allocator: allocator)
        parsed["driver_wall_seconds"] = JSON(Host.monotonicSeconds() - start)
        // Runtime startup messages are preserved once in the receipt, not mixed into JSON.
        return (parsed, normalizedMessage(String(decoding: result.stderr, as: UTF8.self)))
    }

    static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        return sorted.count % 2 == 1 ? sorted[sorted.count / 2] : (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
    }

    /// The middle of an odd number of values, keeping integers as integers.
    static func medianValue(_ values: [JSON]) -> JSON {
        let sorted = values.sorted { ($0.double ?? 0) < ($1.double ?? 0) }
        return sorted.count % 2 == 1 ? sorted[sorted.count / 2]
            : JSON(((sorted[sorted.count / 2 - 1].double ?? 0) + (sorted[sorted.count / 2].double ?? 0)) / 2)
    }

    static func stageSums(_ samples: [JSON], _ stages: [String]) -> [Double] {
        samples.map { sample in stages.reduce(0.0) { $0 + (sample[$1]?["ms"]?.double ?? 0) } }
    }

    public static func run(binary requestedBinary: String, allocator requestedAllocator: String, output requested: String,
                           swift: String, smoke: Bool) throws {
        guard Host.isLinux else { throw ToolError("the progressive HTML matrix runs on native Linux") }
        let binary = Paths.resolved(requestedBinary), allocator = Paths.resolved(requestedAllocator)
        guard let compiler = swift.contains("/") ? swift : Processes.which(swift) else {
            throw ToolError("Swift compiler not found; pass --swift or set PATH")
        }
        let output = try BenchmarkRunners.makeOutput(requested)
        let root = try Repository.root()
        let (revision, changed) = try sourceRevision(root)
        func text(_ path: String) -> JSON { Files.optionalText(path).map(JSON.string) ?? .null }
        var receipt: JSON = [
            "schema": 2, "date_utc": .string(Host.utcNow()),
            "library_revision": revision.map(JSON.string) ?? .null, "library_changes_after_revision": changed.map(JSON.bool) ?? .null,
            "harness": "progressive-v2 (source hashes identify runtime and measurement tools)",
            "os_release": text("/etc/os-release"), "architecture": .string(Host.machine), "kernel": .string(Host.release),
            "hardware_model": text("/proc/device-tree/model"), "meminfo": text("/proc/meminfo"),
            "logical_cpus": JSON(Host.logicalCPUs), "affinity": affinity(), "before": hostState(),
            "swift": .string(try BenchmarkRunners.compilerVersion(compiler)),
            "cc": .string(Text.lines(String(decoding: try ChildProcess.capture(["cc", "--version"], timeout: 60).stdout, as: UTF8.self)).first ?? ""),
            "source_sha256": try Files.digests(root, measurementFiles(root)),
            "binary_sha256": .string(try Files.digest(binary)), "allocator_sha256": .string(try Files.digest(allocator)),
            "timing_iterations": 8, "timing_warmup_iterations": 1, "rss_fresh_process_repeats": 3, "allocation_fresh_process_repeats": 1,
            "scope": "Stage probe, not package-benchmark/C comparison. RSS is whole-process high-water memory including source generation and parsing. Allocation counts/bytes are successful requests on the synchronous calling thread, include realloc's full requested size, exclude frees, and are not live/retained memory. Instrumented timings are not used.",
        ]
        try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json"))
        var summaries: [JSON] = [], warnings: Set<String> = []
        var cases = ProgressiveHTMLBudget.workloads.flatMap { workload in
            ProgressiveHTMLBudget.sizes.flatMap { size in ["syntax-off", "syntax-on"].map { (workload, size, $0) } }
        }
        if smoke { cases = [("mixed", 100_000, "syntax-off")] }
        let started = Host.monotonicSeconds()
        for (offset, (workload, size, syntax)) in cases.enumerated() {
            let name = "\(workload)-\(size)-\(syntax)", path = Paths.join(output, name)
            try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
            func keep(_ value: JSON, _ file: String) throws { try Files.write(value.formatted(), to: Paths.join(path, file)) }
            let (verified, verifyWarning) = try execute(binary, size, workload, syntax, "verify")
            warnings.insert(verifyWarning)
            guard verified["samples"]?.array?.first?["exact_html_equal"] == true else { throw ToolError("full and grouped HTML differ") }
            try keep(verified, "verify.json")
            let (timing, timingWarning) = try execute(binary, size, workload, syntax, "timing", iterations: 8)
            warnings.insert(timingWarning)
            try keep(timing, "timing.json")
            var memory = JSONObject(), allocations = JSONObject()
            for mode in ProgressiveHTMLBudget.modes {
                var values: [JSON] = []
                for repeat_ in 1...3 {
                    let (rss, warning) = try execute(binary, size, workload, syntax, mode)
                    warnings.insert(warning)
                    values.append(rss["process_peak_rss_kib"] ?? .null)
                    try keep(rss, "rss-\(mode)-\(repeat_).json")
                }
                memory[mode] = .array(values)
                let (allocation, warning) = try execute(binary, size, workload, syntax, mode, allocator: allocator)
                warnings.insert(warning)
                allocations[mode] = allocation["samples"]?.array?.first ?? .null
                try keep(allocation, "allocations-\(mode).json")
            }
            let samples = timing["samples"]?.array ?? []
            guard let first = samples.first else { throw ToolError("timing record without samples: \(name)") }
            func p50(_ stages: String...) -> JSON { JSON(median(stageSums(samples, stages))) }
            let labels: [(String, [String])] = [("parse", ["parse"]), ("full", ["full"]), ("first_ready", ["prepare", "first"]),
                                                ("all_groups", ["prepare", "first", "remaining_groups"])]
            var summary: JSON = [
                "case": .string(name), "source_bytes": timing["source_bytes"] ?? .null, "syntax_details": timing["syntax_details"] ?? .null,
                "nodes": first["nodes"] ?? .null, "groups": first["groups"] ?? .null, "html_bytes": first["html_bytes"] ?? .null,
                "first_group_bytes": first["first_group_bytes"] ?? .null, "largest_group_source_bytes": first["largest_group_source_bytes"] ?? .null,
                "appendix_groups": first["appendix_groups"] ?? .null, "plan_mode": first["plan_mode"] ?? .null,
                "parse_ms_p50": p50("parse"), "full_ms_p50": p50("full"), "prepare_ms_p50": p50("prepare"),
                "first_render_ms_p50": p50("first"), "first_ready_ms_p50": p50("prepare", "first"),
                "all_groups_ms_p50": p50("prepare", "first", "remaining_groups"),
                "parse_plus_first_ms_p50": p50("parse", "prepare", "first"), "parse_plus_full_ms_p50": p50("parse", "full"),
                "timing_samples_ms": .object(JSONObject(labels.map { ($0.0, JSON.array(stageSums(samples, $0.1).map(JSON.init))) })),
                "rss_kib": .object(memory),
            ]
            summary["rss_kib_p50"] = .object(JSONObject(memory.members.map { ($0.key, medianValue($0.value.array ?? [])) }))
            summary["allocation_stage_samples"] = .object(allocations)
            summaries.append(summary)
            try Files.write(JSON.array(summaries).formatted(), to: Paths.join(output, "summary.json"))
            func number(_ key: String) -> String { String(format: "%.2f", summary[key]?.double ?? 0) }
            func rss(_ mode: String) -> String { summary["rss_kib_p50"]?[mode]?.compact() ?? "?" }
            print("\(offset + 1)/\(cases.count) \(name): parse \(number("parse_ms_p50")) ms; full \(number("full_ms_p50")) ms; first \(number("first_ready_ms_p50")) ms; all \(number("all_groups_ms_p50")) ms; RSS full/groups \(rss("full"))/\(rss("groups")) KiB")
        }
        receipt["after"] = hostState()
        receipt["elapsed_seconds"] = JSON(Host.monotonicSeconds() - started)
        receipt["cases_completed"] = JSON(summaries.count)
        // Preserve actual messages; only process-specific addresses are normalised.
        receipt["runtime_startup_messages"] = .array(warnings.filter { !$0.isEmpty }.sorted(by: Paths.precedes).map(JSON.string))
        try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json"))
    }
}
