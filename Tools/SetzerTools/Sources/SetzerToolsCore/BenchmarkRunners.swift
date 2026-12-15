import Foundation

/// Drivers for already built package-benchmark executables: one fresh process
/// group per case, no SwiftPM or build parent, and a receipt that records
/// sources, binaries, host and every case's retained output.
public enum BenchmarkRunners {
    static let toolSources = ["Tools/SetzerTools/Sources/SetzerToolsCore/BenchmarkRunners.swift",
                              "Tools/SetzerTools/Sources/SetzerToolsCore/ChildProcess.swift"]

    /// A regular expression matching exactly the case's base name.
    ///
    /// The pinned tool filters the base name, but lists and exports names with
    /// tags. Swift Regex consumes the complete base name; only metacharacters
    /// are escaped.
    public static func exactFilter(_ name: String) -> String {
        let base = name.components(separatedBy: " (bytes: ")[0]
        var escaped = ""
        for character in base {
            if "\\.^$*+?{}[]|()".contains(character) { escaped.append("\\") }
            escaped.append(character)
        }
        return escaped
    }

    static func tableCells(_ line: String) -> [String] {
        var row = Substring(line)
        while row.hasPrefix("|") { row = row.dropFirst() }
        while row.hasSuffix("|") { row = row.dropLast() }
        return row.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    static let metricPrefixes = ["Time (wall clock)", "Malloc (total)", "Malloc (bytes total)"]

    static func headers(_ text: String) -> [String] {
        Text.lines(text).filter { $0.hasPrefix("### ") }.map { String($0.dropFirst(4)) }
    }

    static func allocatorDigests(_ binary: String) throws -> JSON {
        let directory = (binary as NSString).deletingLastPathComponent
        return .object(JSONObject(try Files.list(directory).filter { $0.hasSuffix(".dylib") || $0.hasSuffix(".so") }
            .map { ($0, JSON.string(try Files.digest(Paths.join(directory, $0)))) }))
    }

    static func requireExecutables(_ paths: String...) throws -> [String] {
        try paths.map { path in
            let resolved = Paths.resolved(path)
            guard Files.exists(resolved), !Files.isDirectory(resolved) else {
                throw ToolError("build the Release executables before using this driver: \(path)")
            }
            return resolved
        }
    }

    static func gitLines(_ root: String, _ arguments: String...) throws -> [String] {
        Text.lines(String(decoding: try ChildProcess.capture(["git", "-C", root] + arguments, timeout: 60).stdout, as: UTF8.self))
    }

    static func compilerVersion(_ swift: String) throws -> String {
        String(decoding: try ChildProcess.capture([swift, "--version"], timeout: 60).stdout, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func makeOutput(_ path: String) throws -> String {
        let output = Paths.absolute(path)
        guard !Files.exists(output) else { throw ToolError("\(output) already exists") }
        try Files.createDirectory(output)
        return output
    }

    // MARK: Hardening

    public enum Hardening {
        public static let target = "HardeningBenchmarks"
        public static let expectedCases = 69
        static let smokePrefixes = [
            "GMSetzer m5-composed-v1 parse syntax-off 16 KiB (",
            "GMSetzer m5-composed-v1 parse-render syntax-on 16 KiB (",
            "GMSetzer footnotes-repeated-v1 parse-render syntax-off 16 KiB (",
            "GMSetzer open-brackets-v1 parse syntax-off 16 KiB (",
            "cmark-gfm (C) open-brackets-v1 parse 16 KiB (",
        ]

        public enum Mode: String, Sendable { case list, smoke, full }

        public static func caseNames(_ text: String) throws -> [String] {
            let names = Text.lines(text).filter { ($0.hasPrefix("GMSetzer ") || $0.hasPrefix("cmark-gfm (C) ")) && $0.contains(" (bytes: ") }
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard names.count == expectedCases, Set(names).count == names.count else {
                throw ToolError("expected 69 unique hardening cases, got \(names.count)")
            }
            return names
        }

        /// Wall-clock microseconds and both malloc metrics of one exported case.
        public static func parseResult(_ text: String, expected: String) throws -> JSON {
            guard headers(text) == [expected], let range = text.range(of: "### " + expected + "\n") else {
                throw ToolError("missing, duplicate or unexpected case in benchmark export")
            }
            var metrics = JSONObject()
            for line in Text.lines(String(text[range.upperBound...])) where line.hasPrefix("|") {
                let cells = tableCells(line)
                guard metricPrefixes.contains(where: cells[0].hasPrefix) else { continue }
                guard cells.count == 9, metrics[cells[0]] == nil else { throw ToolError("invalid or duplicate metric row") }
                guard DecimalText.isNumber(cells[3]) || ["nan", "inf", "infinity"].contains(cells[3].lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "+-"))),
                      let samples = Int(cells[8])
                else { throw ToolError("invalid metric value/sample count") }
                guard DecimalText.isPositive(cells[3]), samples > 0 else {
                    throw ToolError("timing/allocation metrics must be positive and supported")
                }
                metrics[cells[0]] = ["p50_display": .string(cells[3]), "samples": JSON(samples)]
            }
            let times = metrics.keys.filter { $0.hasPrefix("Time") }
            guard metrics.count == 3, times.count == 1, metrics.keys.filter({ $0.hasPrefix("Malloc (total)") }).count == 1,
                  metrics.keys.filter({ $0.hasPrefix("Malloc (bytes total)") }).count == 1, times[0].contains("(μs)")
            else { throw ToolError("expected wall-clock microseconds and both malloc metrics") }
            return ["wall_ms_p50": .string(DecimalText.thousandth(metrics[times[0]]!["p50_display"]!.string!)), "metrics": .object(metrics)]
        }

        public static func measurementFiles(_ root: String) -> [String] {
            Files.sortedPaths(["Package.swift", "Tools/Package.swift", "Tools/Package.resolved",
                               "Tools/Benchmarks/HardeningBenchmarks/HardeningBenchmarks.swift"]
                              + Files.sources(root, below: "Sources") + Files.sources(root, below: "Tools/Sources") + toolSources)
        }

        /// Lists, smoke-tests or runs the matrix; returns false after a recorded failure.
        public static func run(tool: String, binary: String, output requested: String, swift: String,
                               timeout: Double, mode: Mode) throws -> Bool {
            guard timeout.isFinite, timeout > 0 else { throw ToolError("timeout must be finite and positive") }
            let executables = try requireExecutables(tool, binary)
            let (tool, binary) = (executables[0], executables[1])
            let output = try makeOutput(requested)
            let root = try Repository.root()
            let files = measurementFiles(root)
            var receipt: JSON = [
                "schema": 1, "started_utc": .string(Host.utcNow()),
                "git_revision": .string(try gitLines(root, "rev-parse", "HEAD").first ?? ""),
                "working_tree_status": .array(try gitLines(root, "status", "--short").map(JSON.string)),
                "mode": .string(mode.rawValue), "target": .string(target), "architecture": .string(Host.machine),
                "os": .string(Host.platform), "logical_cpus": JSON(Host.logicalCPUs), "load_before": Host.loadAverage(),
                "compiler": .string(try compilerVersion(swift)),
                "source_sha256": try Files.digests(root, files),
                "binary_sha256": ["tool": .string(try Files.digest(tool)), "benchmark": .string(try Files.digest(binary))],
                "allocator_sha256": try allocatorDigests(binary),
                "timeout_seconds_per_case": timeout == timeout.rounded() && abs(timeout) < 1e15 ? JSON(Int(timeout)) : JSON(timeout), "max_sampling_seconds_per_case": 5,
                "cases": [], "status": "listing",
                "scope": "Fresh process group per case, direct existing Release tool; no SwiftPM/build parent. A timeout stops the series and retains logs; it is not a pass or a timing sample. Malloc values are gross requests/volume, not live heap or peak RSS. C controls are informational; quote depth policies differ and M5 has no matching C profile.",
            ]
            let receiptPath = Paths.join(output, "receipt.json")
            func save() throws { try Files.write(receipt.formatted(), to: receiptPath) }
            try save()
            let common = ["--baseline-storage-path", output, "--format", "markdown", "--grouping", "benchmark",
                          "--time-units", "microseconds", "--no-progress", "--targets", target,
                          "--benchmark-executable-paths", binary]
            let environment = ChildProcess.cleanEnvironment()
            var succeeded = true
            do {
                let listing = try ChildProcess.run([tool, "--command", "list"] + common, stdout: Paths.join(output, "list.stdout"),
                                                   stderr: Paths.join(output, "list.stderr"), environment: environment, timeout: timeout)
                guard listing.code == 0, !listing.timedOut else { throw ToolError("case listing failed or timed out") }
                let names = try caseNames(Files.text(Paths.join(output, "list.stdout")))
                try Files.write(names.joined(separator: "\n") + "\n", to: Paths.join(output, "cases.txt"))
                receipt["cases_listed"] = JSON(names.count)
                var selected = mode == .list ? [] : names
                if mode == .smoke {
                    selected = smokePrefixes.flatMap { prefix in names.filter { $0.hasPrefix(prefix) } }
                    guard selected.count == smokePrefixes.count, Set(selected).count == selected.count else {
                        throw ToolError("smoke selection does not match all five expected cases")
                    }
                }
                for (offset, name) in selected.enumerated() {
                    let number = offset + 1
                    receipt["status"] = "running"
                    var cases = receipt["cases"]!.array!
                    cases.append(["name": .string(name), "status": "running", "ordinal": JSON(number)])
                    receipt["cases"] = .array(cases)
                    try save()
                    func update(_ change: (inout JSON) -> Void) {
                        var cases = receipt["cases"]!.array!
                        change(&cases[cases.count - 1])
                        receipt["cases"] = .array(cases)
                    }
                    let label = String(repeating: "0", count: max(0, 3 - String(number).count)) + String(number)
                    let stdout = Paths.join(output, "case-\(label).md"), stderr = Paths.join(output, "case-\(label).stderr")
                    let outcome = try ChildProcess.run([tool, "--command", "run"] + common + ["--filter", exactFilter(name)],
                                                       stdout: stdout, stderr: stderr, environment: environment, timeout: timeout)
                    let stdoutDigest = try Files.digest(stdout), stderrDigest = try Files.digest(stderr)
                    update {
                        $0["exit_code"] = JSON(Int(outcome.code)); $0["timed_out"] = .bool(outcome.timedOut)
                        $0["stdout_sha256"] = .string(stdoutDigest); $0["stderr_sha256"] = .string(stderrDigest)
                    }
                    if outcome.timedOut || outcome.code != 0 {
                        update { $0["status"] = .string(outcome.timedOut ? "timeout" : "process-failed") }
                        throw ToolError("case did not complete: " + name)
                    }
                    let result: JSON
                    do { result = try parseResult(Files.text(stdout), expected: name) } catch {
                        update { $0["status"] = "invalid-output"; $0["error"] = .string("\(error)") }
                        throw error
                    }
                    update { entry in
                        for (key, value) in result.object!.members { entry[key] = value }
                        entry["status"] = "complete"
                    }
                    print("\(number)/\(selected.count) \(name): \(result["wall_ms_p50"]!.string!) ms")
                }
                try Files.verifyDigests(root, receipt["source_sha256"], message: "measurement source changed during execution")
                guard try Files.digest(tool) == receipt["binary_sha256"]?["tool"]?.string,
                      try Files.digest(binary) == receipt["binary_sha256"]?["benchmark"]?.string
                else { throw ToolError("measurement executable changed during execution") }
                receipt["status"] = .string(mode == .list ? "listed" : "complete")
                receipt["cases_completed"] = JSON(selected.count)
                receipt["source_hashes_unchanged"] = true
            } catch {
                receipt["status"] = "failed"
                receipt["error"] = .string("\(error)")
                succeeded = false
            }
            receipt["finished_utc"] = .string(Host.utcNow())
            receipt["load_after"] = Host.loadAverage()
            try save()
            return succeeded
        }
    }

    // MARK: Lint

    public enum Lint {
        /// Wall time and allocation metrics of one exported case; a zero display is allowed.
        public static func resultMetrics(_ text: String, expected: String, nanoseconds: Bool = false) throws -> JSON {
            guard headers(text) == [expected] else {
                throw ToolError("Missing, duplicate or unexpected benchmark output; no valid timing sample")
            }
            var metrics = JSONObject()
            for line in Text.lines(text) {
                let cells = tableCells(line.trimmingCharacters(in: .whitespaces))
                guard metricPrefixes.contains(where: cells[0].hasPrefix) else { continue }
                guard cells.count == 9, metrics[cells[0]] == nil else { throw ToolError("Invalid/duplicate metric row") }
                guard DecimalText.isNumber(cells[3]), let samples = Int(cells[8]) else { throw ToolError("Unsupported metric or empty samples") }
                guard !cells[3].hasPrefix("-") || DecimalText.isZero(cells[3]), samples > 0 else {
                    throw ToolError("Unsupported metric or empty samples")
                }
                metrics[cells[0]] = ["p50": .string(DecimalText.normalized(cells[3])), "samples": JSON(samples)]
            }
            let wall = metrics.keys.filter { $0.hasPrefix("Time (wall clock)") }
            guard metrics.count == 3, wall.count == 1, wall[0].contains(nanoseconds ? "(ns)" : "(μs)") else {
                throw ToolError("Expected wall time in the requested units and both allocation metrics")
            }
            let value = metrics[wall[0]]!["p50"]!.string!
            return ["wallMillisecondsP50": .string(nanoseconds ? DecimalText.thousandth(DecimalText.thousandth(value)) : DecimalText.thousandth(value)),
                    "wallP50DisplayRoundedToZero": .bool(DecimalText.isZero(value)), "metrics": .object(metrics)]
        }

        public static func measurementFiles(_ root: String, nativeCodeHeavy: Bool = false) -> [String] {
            let benchmarkPath = nativeCodeHeavy ? "Tools/Benchmarks/NativeLintBenchmarks" : "Tools/Benchmarks/LintBenchmarks"
            let contractPath = nativeCodeHeavy ? nativeInputContractPath : inputContractPath
            return Files.sortedPaths(Files.sources(root, below: "Sources") + Files.sources(root, below: benchmarkPath)
                              + Files.sources(root, below: "Tools/Sources/BenchmarkCorpus")
                              + ["Package.swift", "Tools/Package.swift", "Tools/Package.resolved", contractPath,
                                 "Tools/SetzerTools/Sources/SetzerToolsCLI/main.swift",
                                 "Tools/SetzerTools/Sources/SetzerToolsCore/LintBenchmarkInventory.swift"] + toolSources)
        }

        /// Lists/validates the selected frozen scope; sampling requires `measure`.
        public static func run(tool: String, binary: String, output requested: String, measure: Bool, nativeCodeHeavy: Bool = false) throws {
            let executables = try requireExecutables(tool, binary)
            let (tool, binary) = (executables[0], executables[1])
            let root = try Repository.root()
            let contractPath = nativeCodeHeavy ? nativeInputContractPath : inputContractPath
            let target = nativeCodeHeavy ? "NativeLintBenchmarks" : "LintBenchmarks"
            if measure, !(try gitLines(root, "status", "--porcelain")).isEmpty {
                throw ToolError("Commit the measurement source and keep the tree clean before running lint timings")
            }
            let output = Paths.absolute(requested)
            guard !Files.exists(output) else { throw ToolError("\(output) already exists") }
            var system: JSON = ["os": .string(Host.platform), "architecture": .string(Host.machine), "logicalCPUs": JSON(Host.logicalCPUs),
                                "loadBefore": Host.loadAverage(), "swift": .string(try compilerVersion("swift"))]
            #if os(macOS)
            system["cpu"] = .string(String(decoding: try ChildProcess.capture(["sysctl", "-n", "machdep.cpu.brand_string"], timeout: 10).stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
            system["memoryBytes"] = .number(String(decoding: try ChildProcess.capture(["sysctl", "-n", "hw.memsize"], timeout: 10).stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
            system["xcode"] = .string(String(decoding: try ChildProcess.capture(["xcodebuild", "-version"], timeout: 60).stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
            #endif
            var receipt: JSON = [
                "startedUTC": .string(Host.utcNow()),
                "revision": .string(try gitLines(root, "rev-parse", "HEAD").first ?? ""),
                "workingTreeStatusBeforeOutput": .array(try gitLines(root, "status", "--short").map(JSON.string)),
                "sourceSHA256": try Files.digests(root, measurementFiles(root, nativeCodeHeavy: nativeCodeHeavy)),
                "binarySHA256": ["tool": .string(try Files.digest(tool)), "benchmark": .string(try Files.digest(binary))],
                "allocatorSHA256": try allocatorDigests(binary),
                "system": system,
                "sampling": ["warmupIterations": 1, "maximumIterations": 10000, "maximumDurationSeconds": 5,
                             "units": "microseconds", "timeoutSecondsPerProcess": 60],
                "scope": nativeCodeHeavy ? "Native-code-heavy-v1 only: fixed mixed prefix plus opaque code, all 168 native defaults in one closed supplied-document workspace. Parse, configuration/context preparation and fingerprints are setup. Workspace facts/indexes, rule callbacks and eligibility checks count inside analysis. Not a prose-heavy or exhaustive-feature gate. Gross malloc requests/bytes, not live heap/RSS." : "Pure analysis, GFM, nine mixed-v1 controls and three frozen lint-full-gfm-v1 recommended cases, pre-parsed immutable documents. Internal fact/index construction and per-iteration completeness checks count inside analysis. Fresh direct-driver process per case. Setup includes configuration, parse and report preflight. Malloc metrics are gross requests/bytes, not live heap. A finding-limit result is partial and cannot satisfy the full-document acceptance gate.",
                "cases": [], "status": "listing",
            ]
            try Files.createDirectory(output)
            var environment = ProcessInfo.processInfo.environment
            environment["GMSETZER_LINT_INVENTORY"] = Paths.join(output, "inventory.json")
            let common = ["--baseline-storage-path", output, "--format", "markdown", "--grouping", "benchmark",
                          "--time-units", "microseconds", "--no-progress", "--targets", target,
                          "--benchmark-executable-paths", binary]
            func save() throws { try Files.write(receipt.formatted(), to: Paths.join(output, "receipt.json")) }
            func execute(_ command: [String], _ stem: String) throws {
                let outcome = try ChildProcess.run(command, stdout: Paths.join(output, stem + ".stdout"), stderr: Paths.join(output, stem + ".stderr"),
                                                   environment: environment, timeout: 60, grace: 0)
                if outcome.timedOut { throw ToolError("Timed out: \(stem); retained output is not a timing sample") }
                if outcome.code != 0 { throw ToolError("Exit \(outcome.code): \(stem); inspect retained output") }
            }
            let contract = try JSON.parse(Files.text(Paths.join(root, contractPath)))
            receipt["inputContract"] = contract
            try save()
            defer {
                receipt["finishedUTC"] = .string(Host.utcNow())
                receipt["loadAfter"] = Host.loadAverage()
                try? save()
            }
            do {
                try execute([tool, "--command", "list"] + common, "list")
                let names = Text.lines(try Files.text(Paths.join(output, "list.stdout"))).filter { $0.hasPrefix("GMSetzer ") }
                let inventoryPath = Paths.join(output, "inventory.json")
                try validateInventory(JSON.parse(Files.text(inventoryPath)), listedNames: names, contract: contract, nativeCodeHeavy: nativeCodeHeavy)
                let inventoryDigest = try Files.digest(inventoryPath)
                receipt["inventorySHA256"] = .string(inventoryDigest)
                receipt["validatedInputInventory"] = try JSON.parse(Files.text(inventoryPath))
                receipt["listedCases"] = .array(names.map(JSON.string))
                for (offset, name) in (measure ? names : []).enumerated() {
                    let number = offset + 1
                    var cases = receipt["cases"]!.array!
                    cases.append(["name": .string(name), "ordinal": JSON(number), "status": "running"])
                    receipt["cases"] = .array(cases)
                    receipt["status"] = "running"
                    try save()
                    let stem = "case-" + (number < 10 ? "0" : "") + String(number)
                    try execute([tool, "--command", "run"] + common + ["--filter", exactFilter(name)], stem)
                    try validateInventory(JSON.parse(Files.text(inventoryPath)), listedNames: names, contract: contract, nativeCodeHeavy: nativeCodeHeavy)
                    guard try Files.digest(inventoryPath) == inventoryDigest else {
                        throw ToolError("Lint preflight changed between processes; retained output is not an accepted sample")
                    }
                    let stdout = Paths.join(output, stem + ".stdout")
                    var entry = cases[cases.count - 1]
                    for (key, value) in try resultMetrics(Files.text(stdout), expected: name).object!.members { entry[key] = value }
                    entry["status"] = "completed"
                    entry["stdoutSHA256"] = .string(try Files.digest(stdout))
                    entry["stderrSHA256"] = .string(try Files.digest(Paths.join(output, stem + ".stderr")))
                    cases[cases.count - 1] = entry
                    receipt["cases"] = .array(cases)
                    try save()
                    print("Completed \(number)/\(names.count): \(name.components(separatedBy: " (")[0])")
                }
                try Files.verifyDigests(root, receipt["sourceSHA256"], message: "Measurement source changed during execution")
                guard try Files.digest(tool) == receipt["binarySHA256"]?["tool"]?.string,
                      try Files.digest(binary) == receipt["binarySHA256"]?["benchmark"]?.string
                else { throw ToolError("Measurement executable changed during execution") }
                receipt["sourceAndBinaryHashesUnchanged"] = true
                receipt["status"] = .string(measure ? "completed" : "listed-only")
            } catch {
                receipt["status"] = "failed"
                receipt["error"] = .string("\(error)")
                throw error
            }
        }
    }
}
