import Foundation

/// A sequence of retained, timed phases in one output directory.
struct PhaseLog {
    let root: String
    let output: String
    var receipt: JSON

    func save() throws { try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json")) }

    /// Runs one phase with retained output; returns its standard output.
    mutating func run(_ label: String, _ command: [String], timeout: Double) throws -> String {
        let start = Host.monotonicSeconds()
        let stdout = Paths.join(output, label + ".stdout")
        let outcome = try ChildProcess.run(command, stdout: stdout, stderr: Paths.join(output, label + ".stderr"),
                                           directory: root, timeout: timeout, grace: 5)
        receipt["phases"]![label] = ["command": .array(command.map(JSON.string)),
                                     "exit_code": outcome.timedOut ? .null : JSON(Int(outcome.code)),
                                     "timed_out": .bool(outcome.timedOut), "elapsed_seconds": JSON(Host.monotonicSeconds() - start)]
        try save()
        guard outcome.code == 0, !outcome.timedOut else { throw ToolError(label + " failed; inspect retained logs") }
        return try Files.text(stdout)
    }
}

// MARK: - Fuzzing

/// Bounded coverage-guided Swift checks using an existing Linux Clang runtime.
///
/// No packages or toolchains are installed. AddressSanitizer is not enabled
/// by this runner; the separate Mac ASan checks retain their own scope.
public enum FuzzCampaign {
    static let harness = "Tools/ParserStressProbe/Fuzzing/ParserFuzz.swift"
    static let toolSources = ["Tools/SetzerTools/Sources/SetzerToolsCore/ProbeRunners.swift",
                              "Tools/SetzerTools/Sources/SetzerToolsCore/ChildProcess.swift"]
    public static let seeds: [[UInt8]] = [
        [], Array("text ä😀 日本語\r\n".utf8), [255, 128, 192, 175, 0, 240, 159, 152, 13, 10],
        Array("x ".utf8) + [UInt8](repeating: UInt8(ascii: "["), count: 4000),
        Array(String(repeating: "> ", count: 256).utf8) + Array("body\n".utf8),
        Array("x ".utf8) + [UInt8](repeating: UInt8(ascii: "*"), count: 1023) + [UInt8(ascii: "a")]
            + [UInt8](repeating: UInt8(ascii: "*"), count: 1022),
        Array("---\ntitle: test\n---\n\nText $x$ [^a].\n\n> [!tip]- title\n> body\n\n[^a]: note [^a]\n\n| a | b |\n| - | - |\n| x | y |\n\n```math\nx + y\n```\n".utf8),
    ]

    /// Executed units from libFuzzer's final statistics, if the log has coverage evidence.
    public static func executedUnits(_ log: String) -> Int? {
        guard log.contains("inline 8-bit counters"),
              let match = log.firstMatch(of: /stat::number_of_executed_units:\s*(\d+)/) else { return nil }
        return Int(match.output.1)
    }

    public static func run(output requested: String, seconds: Int) throws {
        guard Host.isLinux, (1...3600).contains(seconds) else { throw ToolError("requires native Linux and a 1–3600 second campaign") }
        let root = try Repository.root()
        let output = try BenchmarkRunners.makeOutput(requested)
        let files = ["Package.swift"] + Files.sources(root, below: "Sources") + [harness] + toolSources
        var log = PhaseLog(root: root, output: output, receipt: [
            "status": "running", "sanitizer": "coverage-guided libFuzzer; no AddressSanitizer",
            "maximum_input_bytes": 4096, "seed": 7348327, "requested_seconds": JSON(seconds),
            "source_sha256": try Files.digests(root, files), "phases": [:],
        ])
        try log.save()
        do {
            log.receipt["swift"] = .string(try log.run("swift-version", ["swift", "--version"], timeout: 240))
            log.receipt["clang"] = .string(try log.run("clang-version", ["clang", "--version"], timeout: 240))
            let triple = try log.run("clang-target", ["clang", "-dumpmachine"], timeout: 240).trimmingCharacters(in: .whitespacesAndNewlines)
            let architecture = String(triple.split(separator: "-")[0])
            let runtimes = try ["fuzzer", "ubsan_standalone"].map { name in
                try log.run("runtime-" + name, ["clang", "--print-file-name=libclang_rt.\(name)-\(architecture).a"], timeout: 240)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard runtimes.allSatisfy({ $0.hasPrefix("/") && Files.exists($0) && !Files.isDirectory($0) }) else {
                throw ToolError("existing Clang fuzzer/UBSan runtimes are required")
            }
            log.receipt["runtime_sha256"] = .object(JSONObject(try runtimes.map { ($0, JSON.string(try Files.digest($0))) }))
            let build = Paths.join(output, "build")
            _ = try log.run("build", ["swift", "build", "--target", "GMSetzer", "--scratch-path", build, "--build-system", "native",
                                      "--jobs", "2", "--disable-sandbox", "-Xswiftc", "-sanitize=fuzzer"], timeout: 240)
            let candidates = try Files.list(build).filter { $0.hasSuffix("-unknown-linux-gnu") && Files.isDirectory(Paths.join(build, $0, "debug")) }
            guard candidates.count == 1 else { throw ToolError("ambiguous native build directory") }
            let binary = Paths.join(build, candidates[0], "debug")
            let objects = try Files.list(binary).filter { $0.hasSuffix(".build") }.flatMap { directory in
                try Files.list(Paths.join(binary, directory)).filter { $0.hasSuffix(".swift.o") }.map { Paths.join(binary, directory, $0) }
            }.sorted(by: Paths.precedes)
            guard !objects.isEmpty else { throw ToolError("no instrumented library objects") }
            guard try log.run("coverage-symbols", ["nm"] + objects, timeout: 240).contains("__sanitizer_cov_") else {
                throw ToolError("library objects lack coverage instrumentation")
            }
            let harnessObject = Paths.join(output, "ParserFuzz.o")
            _ = try log.run("harness", ["swiftc", "-Onone", "-g", "-sanitize=fuzzer", "-parse-as-library", "-I", Paths.join(binary, "Modules"),
                                        "-c", Paths.join(root, harness), "-o", harnessObject], timeout: 240)
            let executable = Paths.join(output, "ParserFuzz")
            // Compile instrumentation without invoking Swift's unavailable bundled
            // sanitizer linker runtimes. Link the installed system archives directly.
            _ = try log.run("link", ["swiftc", "-g", harnessObject] + objects + runtimes.flatMap { ["-Xlinker", $0] }
                            + ["-lstdc++", "-lpthread", "-ldl", "-lrt", "-lm", "-o", executable], timeout: 240)
            log.receipt["binary_sha256"] = .string(try Files.digest(executable))
            let corpus = Paths.join(output, "corpus"), crashes = Paths.join(output, "crashes")
            try Files.createDirectory(corpus)
            try Files.createDirectory(crashes)
            for (index, seed) in seeds.enumerated() { try Data(seed).write(to: URL(fileURLWithPath: Paths.join(corpus, "seed-\(index)"))) }
            log.receipt["initial_corpus_sha256"] = .object(JSONObject(try Files.list(corpus).map { ($0, JSON.string(try Files.digest(Paths.join(corpus, $0)))) }))
            _ = try log.run("campaign", [executable, corpus, "-max_total_time=\(seconds)", "-max_len=4096", "-timeout=5", "-rss_limit_mb=2048",
                                         "-seed=7348327", "-use_value_profile=1", "-print_final_stats=1", "-artifact_prefix=\(crashes)/"],
                            timeout: Double(seconds + 60))
            guard let units = executedUnits(try Files.text(Paths.join(output, "campaign.stderr"))), units > seeds.count else {
                throw ToolError("campaign lacks executed-unit/coverage evidence")
            }
            guard try Files.list(crashes).isEmpty else { throw ToolError("campaign produced a failure artifact") }
            try Files.verifyDigests(root, log.receipt["source_sha256"], message: "source changed")
            log.receipt["status"] = "passed"
            log.receipt["executed_units"] = JSON(units)
            log.receipt["source_hashes_unchanged"] = true
            log.receipt["final_corpus_files"] = JSON(try Files.list(corpus).count)
            try log.save()
        } catch {
            log.receipt["status"] = "failed"
            log.receipt["error"] = .string("\(error)")
            try log.save()
            throw error
        }
        let summary: JSON = ["status": log.receipt["status"]!, "executed_units": log.receipt["executed_units"]!,
                             "maximum_input_bytes": log.receipt["maximum_input_bytes"]!]
        print(summary.compact())
    }
}

// MARK: - Scan probe

/// The bounded native scan experiment, separate from the production parser package.
public enum ScanProbe {
    static let files = ["Sources/SetzerSyntax/ByteSearch.swift", "Tools/ScanProbe/Scanning.swift", "Tools/ScanProbe/main.swift",
                        "Tools/SetzerTools/Sources/SetzerToolsCore/ProbeRunners.swift"]
    static let corpora = ["lines-80-v1", "dense-crlf-v1", "multibyte-v1", "long-line-v1"]
    static let sizes = [65_536, 1_048_576, 5_242_880]
    static let strategies = ["buffer-scalar", "span-scalar", "word8-current", "raw-span-word8", "simd16", "simd32"]

    static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        return sorted.count % 2 == 1 ? sorted[sorted.count / 2] : (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
    }

    /// Validates the probe's report and returns the per-case summary.
    public static func summarize(_ report: JSON, asan: Bool) throws -> [JSON] {
        func require(_ condition: Bool, _ message: String) throws { if !condition { throw ToolError("invalid scan report: " + message) } }
        try require(report["verifiedViews"]?.int == 15_520, "verified views")
        try require(report["rounds"]?.int == (asan ? 0 : 12), "rounds")
        let rows = report["rows"]?.array ?? []
        try require(report["rows"]?.array != nil && rows.count == (asan ? 0 : 72), "row count")
        guard !asan else { return [] }
        func key(_ row: JSON) -> String { "\(row["corpus"]?.string ?? "")|\(row["bytes"]?.int ?? -1)|\(row["strategy"]?.string ?? "")" }
        let expected = Set(corpora.flatMap { corpus in sizes.flatMap { size in strategies.map { "\(corpus)|\(size)|\($0)" } } })
        try require(Set(rows.map(key)) == expected, "case set")
        let byKey = Dictionary(rows.map { (key($0), $0) }) { first, _ in first }
        return try rows.map { row in
            let values = try (row["samplesNanosecondsPerScan"]?.array ?? []).map { value -> Double in
                guard case .number = value, let number = value.double, number.isFinite, number > 0 else { throw ToolError("invalid scan report: sample") }
                return number
            }
            try require(values.count == 12 && row["checksums"]?.array?.count == 12, "sample count")
            let baseline = byKey["\(row["corpus"]!.string!)|\(row["bytes"]!.int!)|word8-current"]!
            try require(row["checksums"] == baseline["checksums"], "checksums")
            try require(row["iterationsPerSample"] == baseline["iterationsPerSample"], "iterations")
            let middle = median(values)
            let baselineMedian = median(baseline["samplesNanosecondsPerScan"]!.array!.compactMap(\.double))
            return ["corpus": row["corpus"]!, "bytes": row["bytes"]!, "strategy": row["strategy"]!, "median_us": JSON(middle / 1000),
                    "decimal_MB_per_second": JSON(Double(row["bytes"]!.int!) * 1000 / middle),
                    "time_over_current_word8": JSON(middle / baselineMedian)]
        }
    }

    public static func run(output requested: String, asan: Bool) throws {
        let root = try Repository.root()
        let output = try BenchmarkRunners.makeOutput(requested)
        let runtime = ["Package.swift"] + Files.sources(root, below: "Sources")
        var log = PhaseLog(root: root, output: output, receipt: [
            "status": "running", "architecture": .string(Host.machine), "os": .string(Host.platform), "logical_cpus": JSON(Host.logicalCPUs),
            "sanitizer": asan ? "AddressSanitizer" : .null, "source_sha256": try Files.digests(root, files),
            "runtime_source_sha256": try Files.digests(root, runtime), "phases": [:],
        ])
        try log.save()
        do {
            log.receipt["compiler"] = .string(try log.run("compiler", ["swiftc", "--version"], timeout: 180))
            var flags = ["-swift-version", "6", "-package-name", "GMSetzer"]
            #if os(macOS)
            let sdk = try log.run("sdk", ["xcrun", "--show-sdk-path"], timeout: 180).trimmingCharacters(in: .whitespacesAndNewlines)
            flags += ["-target", Host.machine + "-apple-macosx15.0", "-sdk", sdk]
            #endif
            flags += ["-module-cache-path", Paths.join(output, "module-cache")]
            flags += asan ? ["-Onone", "-g", "-sanitize=address"] : ["-O", "-whole-module-optimization"]
            let binary = Paths.join(output, "ScanProbe")
            _ = try log.run("build", ["swiftc"] + flags + files.prefix(3).map { Paths.join(root, $0) } + ["-o", binary], timeout: 180)
            log.receipt["binary_sha256"] = .string(try Files.digest(binary))
            log.receipt["load_before"] = Host.loadAverage()
            let report = try JSON.parse(try log.run("probe", [binary] + (asan ? ["--verify-only"] : []), timeout: 180))
            log.receipt["load_after"] = Host.loadAverage()
            let summary = try summarize(report, asan: asan)
            try Files.verifyDigests(root, log.receipt["source_sha256"], message: "source changed")
            try Files.verifyDigests(root, log.receipt["runtime_source_sha256"], message: "source changed")
            guard try Files.digest(binary) == log.receipt["binary_sha256"]?.string else { throw ToolError("binary changed") }
            try Files.write(JSON.array(summary).formatted(), to: Paths.join(output, "summary.json"))
            log.receipt["status"] = "passed"
            log.receipt["verified_views"] = report["verifiedViews"]!
            log.receipt["measured_cases"] = JSON(summary.count)
            log.receipt["source_and_binary_hashes_unchanged"] = true
            try log.save()
        } catch {
            log.receipt["status"] = "failed"
            log.receipt["error"] = .string("\(error)")
            try log.save()
            throw error
        }
        let result: JSON = ["status": log.receipt["status"]!, "verified_views": log.receipt["verified_views"]!,
                            "measured_cases": log.receipt["measured_cases"]!]
        print(result.compact())
    }
}

// MARK: - Portability probe

/// Runs a prebuilt static ARM64 probe in a temporary, network-free QEMU guest.
public enum PortabilityProbe {
    public static let initScript = """
        #!/bin/sh
        /bin/busybox mount -t proc proc /proc
        /bin/busybox mount -t sysfs sysfs /sys
        /bin/busybox mount -t devtmpfs devtmpfs /dev
        /bin/busybox mkdir -p /tmp
        /bin/busybox uname -a
        /probe /fixtures
        result=$?
        echo GMSETZER_LINUX_EXIT=$result
        /bin/busybox poweroff -f

        """

    public static func run(kernel: String, initramfs: String, binary: String, fixtures: String, log: String,
                           qemu: String, timeout: Int) throws {
        guard timeout > 0 else { throw ToolError("--timeout must be positive") }
        for path in [kernel, initramfs, binary] where !Files.exists(path) || Files.isDirectory(path) {
            throw ToolError("missing file: " + path)
        }
        let logPath = Paths.absolute(log)
        try Files.createDirectory((logPath as NSString).deletingLastPathComponent)
        let directory = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "gmsetzer-linux-")
        defer { try? Files.remove(directory) }
        let guest = Paths.join(directory, "guest")
        try Files.createDirectory(guest)
        // Inputs are trusted Alpine netboot artifacts; no package is installed
        // on the host and no host filesystem is shared with the guest.
        let unpacked = Paths.join(directory, "initramfs.cpio")
        try Data(try Processes.data(["gzip", "-dc", Paths.absolute(initramfs)])).write(to: URL(fileURLWithPath: unpacked))
        try shell("cpio -idm < \"$1\"", unpacked, in: guest)
        try Files.copyFile(Paths.absolute(binary), to: Paths.join(guest, "probe"))
        try Files.createDirectory(Paths.join(guest, "fixtures"))
        for name in ["baseline.json", "commonmark-0.31.2.json", "gfm-0.29.json"] {
            try Files.copyFile(Paths.join(Paths.absolute(fixtures), name), to: Paths.join(guest, "fixtures", name))
        }
        try Files.remove(Paths.join(guest, "init"))
        try Files.write(initScript, to: Paths.join(guest, "init"))
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: Paths.join(guest, "init"))
        let archive = Paths.join(directory, "guest.cpio")
        try shell("find . -print0 | LC_ALL=C sort -z | cpio -0 -o -H newc > \"$1\"", archive, in: guest)
        try shell("gzip -1 -c \"$1\" > \"$1.gz\"", archive, in: directory)
        let command = [qemu, "-machine", "virt", "-cpu", "cortex-a72", "-accel", "tcg", "-m", "1536", "-smp", "2", "-nographic",
                       "-monitor", "none", "-nic", "none", "-no-reboot", "-kernel", Paths.resolved(kernel), "-initrd", archive + ".gz",
                       "-append", "console=ttyAMA0 rdinit=/init panic=-1"]
        let outcome = try ChildProcess.run(command, stdout: logPath, stderr: logPath, timeout: Double(timeout))
        let text = String(decoding: try Files.bytes(logPath), as: UTF8.self)
        print(Text.lines(text).suffix(10).joined(separator: "\n"))
        guard !outcome.timedOut, outcome.code == 0, text.contains("GMSETZER_LINUX_EXIT=0"), text.contains("PORTABILITY_PROBE_PASSED") else {
            throw ToolError("Linux probe did not complete successfully; inspect \(logPath)")
        }
    }

    private static func shell(_ script: String, _ argument: String, in directory: String) throws {
        let scratch = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "setzer-tools-shell-")
        defer { try? Files.remove(scratch) }
        let outcome = try ChildProcess.run(["sh", "-c", script, "sh", argument], stdout: Paths.join(scratch, "out"),
                                           stderr: Paths.join(scratch, "err"), directory: directory, timeout: 600)
        guard outcome.code == 0, !outcome.timedOut else {
            throw ToolError("\(script) failed: \(String(decoding: (try? Files.bytes(Paths.join(scratch, "err"))) ?? [], as: UTF8.self))")
        }
    }
}
