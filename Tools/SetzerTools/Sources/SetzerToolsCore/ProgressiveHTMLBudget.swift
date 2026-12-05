/// Evaluates the complete M6 progressive-v2 matrix against post-baseline targets.
///
/// This is a same-host stage/RSS check, not a C comparison, a controlled
/// statistical regression test, or a first-visible-output measurement.
public enum ProgressiveHTMLBudget {
    static let workloads = ["mixed", "prose", "small-blocks", "tables", "long-code", "multibyte", "extensions"]
    static let sizes = [100_000, 1_000_000, 5_000_000]
    static let modes = ["parse", "full", "first", "groups"]
    static let expectedCases = Set(workloads.flatMap { workload in
        sizes.flatMap { size in ["off", "on"].map { "\(workload)-\(size)-syntax-\($0)" } }
    })

    // MARK: Values

    static func member(_ value: JSON?, _ key: String) throws -> JSON {
        guard let member = value?[key] else { throw ToolError("missing field: \(key)") }
        return member
    }

    static func positive(_ value: JSON?) throws -> Double {
        guard case .number? = value, let number = value?.double, number.isFinite, number > 0 else {
            throw ToolError("expected a positive finite measurement")
        }
        return number
    }

    static func median(_ values: JSON?, count: Int) throws -> Double {
        guard let list = values?.array, list.count == count else { throw ToolError("expected exactly \(count) measurement samples") }
        let sorted = try list.map(positive).sorted()
        return sorted.count % 2 == 1 ? sorted[sorted.count / 2] : (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
    }

    static func isClose(_ lhs: Double, _ rhs: Double, relative: Double) -> Bool {
        lhs == rhs || abs(lhs - rhs) <= relative * max(abs(lhs), abs(rhs))
    }

    static func integer(_ value: JSON?) -> Int? { value?.isInteger == true ? value?.int : nil }

    /// Workload, nominal size and annotation of a case name; workload names may contain `-`.
    static func parts(_ name: String) throws -> (workload: String, size: Int, annotation: String) {
        let pieces = name.split(separator: "-", omittingEmptySubsequences: false)
        guard pieces.count >= 4, let size = Int(pieces[pieces.count - 3]) else { throw ToolError("invalid case name: \(name)") }
        return (pieces.dropLast(3).joined(separator: "-"), size, String(pieces[pieces.count - 1]))
    }

    // MARK: Evaluation

    /// No faster case can compensate for another case exceeding its target.
    public static func evaluate(_ rows: JSON) throws -> JSON {
        guard let rows = rows.array, rows.count == expectedCases.count else { throw ToolError("expected the complete 42-case matrix") }
        guard Set(try rows.map { try member($0, "case").string ?? "" }) == expectedCases else {
            throw ToolError("missing, duplicate or unexpected matrix case")
        }
        var results: [JSON] = [], failures: [String] = []
        for row in rows {
            let name = try member(row, "case").string!
            let (workload, size, annotation) = try parts(name)
            guard let syntax = try member(row, "syntax_details").bool, syntax == (annotation == "on") else {
                throw ToolError("syntax configuration changed: \(name)")
            }
            guard let sourceBytes = integer(try member(row, "source_bytes")), size <= sourceBytes, sourceBytes < size + 1024 else {
                throw ToolError("unexpected input size: \(name)")
            }
            guard try member(row, "plan_mode") == "structural" else { throw ToolError("unexpected whole-document fallback: \(name)") }
            for key in ["groups", "nodes", "html_bytes", "first_group_bytes", "largest_group_source_bytes"] {
                guard let value = integer(try member(row, key)), value > 0 else { throw ToolError("invalid structural metadata: \(name)/\(key)") }
            }
            guard integer(try member(row, "appendix_groups")) == (workload == "extensions" ? 1 : 0) else {
                throw ToolError("unexpected appendix count: \(name)")
            }
            let samples = try member(row, "timing_samples_ms")
            let full = try median(member(samples, "full"), count: 8)
            let first = try median(member(samples, "first_ready"), count: 8)
            let complete = try median(member(samples, "all_groups"), count: 8)
            for (key, measured) in [("full_ms_p50", full), ("first_ready_ms_p50", first), ("all_groups_ms_p50", complete)] {
                guard isClose(try positive(member(row, key)), measured, relative: 1e-9) else {
                    throw ToolError("summary/sample mismatch: \(name)/\(key)")
                }
            }
            var rss: [String: Double] = [:]
            for mode in modes { rss[mode] = try median(member(member(row, "rss_kib"), mode), count: 3) }
            for mode in modes where try positive(member(member(row, "rss_kib_p50"), mode)) != rss[mode] {
                throw ToolError("RSS summary/sample mismatch: \(name)/\(mode)")
            }
            let latencyLimit: Double? = workload == "long-code" ? nil : size == 100_000 ? 0.75 : workload == "extensions" ? 0.50 : 0.25
            let groups = integer(row["groups"])!
            if workload == "long-code" && groups != 1 { throw ToolError("indivisible code-block workload changed: \(name)") }
            if latencyLimit != nil && groups < 2 { throw ToolError("independent-block workload has no progressive output: \(name)") }
            let checks: [(String, Bool)] = [
                ("first_output", latencyLimit.map { first <= $0 * full } ?? true),
                ("completion", complete <= 1.10 * full),
                ("peak_rss", max(rss["first"]!, rss["groups"]!) <= max(1.10 * rss["full"]!, rss["full"]! + 8192)),
            ]
            failures += checks.filter { !$0.1 }.map { "\(name): \($0.0)" }
            results.append([
                "case": .string(name), "first_over_full": JSON(first / full), "first_limit": latencyLimit.map(JSON.init) ?? .null,
                "complete_over_full": JSON(complete / full), "checks": .object(JSONObject(checks.map { ($0.0, JSON.bool($0.1)) })),
            ])
        }
        return ["cases": .array(results), "failures": .array(failures.map(JSON.string)),
                "scope": "M6 post-baseline stage/RSS targets only; parsing precedes output; no UI latency or memory-reduction claim."]
    }

    // MARK: Evidence

    /// The source files a measurement receipt must cover, relative to `root`:
    /// the runtime and, with measurement tools, the probe and its runner.
    static func sourceFiles(root: String, includeMeasurementTools: Bool) -> Set<String> {
        var paths: Set<String> = ["Package.swift"]
        paths.formUnion(Files.find(below: Paths.join(root, "Sources"), suffix: ".swift").map { "Sources/" + $0 })
        if includeMeasurementTools {
            let probe = "Tools/ProgressiveHTMLProbe"
            paths.insert(probe + "/Package.swift")
            let top = (try? Files.list(Paths.join(root, probe))) ?? []
            paths.formUnion(top.filter { $0.hasSuffix(".py") && !Files.isDirectory(Paths.join(root, probe, $0)) }.map { "\(probe)/\($0)" })
            paths.formUnion(Files.find(below: Paths.join(root, probe, "Sources"), suffix: ".swift").map { "\(probe)/Sources/\($0)" })
            let support = (try? Files.list(Paths.join(root, probe, "Support"))) ?? []
            paths.formUnion(support.filter { $0.hasSuffix(".c") }.map { "\(probe)/Support/\($0)" })
            // The matrix runner moved from the probe directory into the tools package.
            if Files.exists(Paths.join(root, ProgressiveMatrix.runnerSource)) { paths.insert(ProgressiveMatrix.runnerSource) }
        }
        return paths
    }

    /// Verifies archived evidence without extracting files or executing the probe.
    public static func loadEvidence(_ directory: String, sourceRoot: String? = nil, includeMeasurementTools: Bool = false) throws -> JSON {
        let hashes = try Files.json(Paths.join(directory, "sha256.json"))
        for name in ["raw-results.tar.gz", "receipt.json", "summary.csv", "summary.json"] {
            guard SHA256.hex(try Files.bytes(Paths.join(directory, name))) == hashes[name]?.string else {
                throw ToolError("archived artifact hash mismatch: \(name)")
            }
        }
        let receipt = try Files.json(Paths.join(directory, "receipt.json"))
        let rows = try Files.json(Paths.join(directory, "summary.json"))
        guard receipt.object != nil, let sources = receipt["source_sha256"]?.object else { throw ToolError("invalid source measurement receipt") }
        guard let schema = integer(receipt["schema"]), [1, 2].contains(schema) else { throw ToolError("unsupported measurement receipt schema") }
        // Validate shape, case identity and measurements before opening raw members.
        _ = try evaluate(rows)
        guard try member(receipt, "cases_completed").double == 42, try member(receipt, "timing_iterations").double == 8,
              try member(receipt, "rss_fresh_process_repeats").double == 3
        else { throw ToolError("incomplete measurement receipt") }
        if let sourceRoot {
            let root = Paths.resolved(sourceRoot)
            let recorded = sources.members.filter { name, _ in
                name == "Package.swift" || name.hasPrefix("Sources/") || (includeMeasurementTools && name.hasPrefix("Tools/"))
            }
            guard Set(recorded.map(\.key)) == sourceFiles(root: root, includeMeasurementTools: includeMeasurementTools) else {
                throw ToolError("measured source file inventory changed")
            }
            for (name, expected) in recorded {
                let path = Paths.resolved(Paths.join(root, name))
                guard Paths.isWithin(path, root) else { throw ToolError("source path outside checkout") }
                guard SHA256.hex(try Files.bytes(path)) == expected.string else { throw ToolError("measured source changed: \(name)") }
            }
        }
        let archive = try TarArchive.readGzip(Paths.join(directory, "raw-results.tar.gz"))
        func record(_ row: JSON, _ filename: String) throws -> JSON {
            let name = try member(row, "case").string!
            guard let bytes = archive["results/\(name)/\(filename).json"] else { throw ToolError("missing raw record: \(name)/\(filename)") }
            let value = try JSON.parse(bytes)
            let (workload, size, annotation) = try parts(name)
            let mode = filename.hasPrefix("rss-") ? String(filename.split(separator: "-")[1]) : filename
            let expected: [(String, JSON)] = [
                ("corpus", .string("progressive-\(workload)-v2")), ("requested_source_bytes", JSON(size)),
                ("source_bytes", try member(row, "source_bytes")), ("syntax_details", .bool(annotation == "on")),
                ("source_ranges", true), ("source_anchor_prefix", "block-"), ("group_source_budget", 32768),
                ("profile", .string(workload == "prose" ? "commonmark" : "gfm")),
                ("mode", .string(mode)), ("iterations", JSON(mode == "timing" ? 8 : 1)), ("allocation_interposition", false),
            ]
            guard value.object != nil, try expected.allSatisfy({ key, setting in try member(value, key).equalsStrictly(setting) }) else {
                throw ToolError("raw record configuration changed: \(name)/\(filename)")
            }
            guard let samples = try member(value, "samples").array, samples.count == (mode == "timing" ? 8 : 1) else {
                throw ToolError("invalid raw sample count: \(name)/\(filename)")
            }
            guard samples.allSatisfy({ $0.object != nil }) else { throw ToolError("invalid raw samples: \(name)/\(filename)") }
            return value
        }

        for row in rows.array! {
            let name = row["case"]!.string!
            let verified = try record(row, "verify")
            let first = verified["samples"]![0]
            guard try member(first, "exact_html_equal") == true else { throw ToolError("HTML equality failed: \(name)") }
            for key in ["nodes", "groups", "html_bytes"] where try !member(first, key).equalsNumerically(member(row, key)) {
                throw ToolError("verification structure changed: \(name)/\(key)")
            }
            let samples = try record(row, "timing")["samples"]!.array!
            guard try samples.map({ try member($0, "order") }) == Array(repeating: ["full-first", "groups-first"] as [JSON], count: 4).flatMap({ $0 }) else {
                throw ToolError("timing order changed: \(name)")
            }
            for sample in samples {
                for key in ["nodes", "groups", "html_bytes", "first_group_bytes", "largest_group_source_bytes", "appendix_groups", "plan_mode"]
                where try !member(sample, key).equalsStrictly(member(row, key)) {
                    throw ToolError("raw structure/summary mismatch: \(name)/\(key)")
                }
                guard try member(sample, "grouped_html_bytes").equalsNumerically(member(row, "html_bytes")) else {
                    throw ToolError("grouped output size changed: \(name)")
                }
            }
            let stages: [(String, [String])] = [("parse", ["parse"]), ("full", ["full"]), ("first_ready", ["prepare", "first"]),
                                                 ("all_groups", ["prepare", "first", "remaining_groups"])]
            for (label, parts) in stages {
                let raw = try samples.map { sample in try parts.reduce(0.0) { $0 + (try positive(member(member(sample, $1), "ms"))) } }
                let summary = try member(member(row, "timing_samples_ms"), label).array ?? []
                guard raw.count == summary.count,
                      zip(raw, summary).allSatisfy({ measured, recorded in recorded.double.map { isClose(measured, $0, relative: 1e-12) } ?? false })
                else { throw ToolError("raw timing/summary mismatch: \(name)/\(label)") }
            }
            for mode in modes {
                let memory = try (1...3).map { try member(record(row, "rss-\(mode)-\($0)"), "process_peak_rss_kib") }
                guard JSON.array(memory).equalsNumerically(try member(member(row, "rss_kib"), mode)) else {
                    throw ToolError("raw RSS/summary mismatch: \(name)/\(mode)")
                }
            }
        }
        return rows
    }

    /// The report for an evidence directory, with the source verification performed.
    public static func check(directory: String, sourceRoot: String?, includeMeasurementTools: Bool) throws -> JSON {
        guard !includeMeasurementTools || sourceRoot != nil else { throw ToolError("--include-measurement-tools requires --source-root") }
        var report = try evaluate(loadEvidence(directory, sourceRoot: sourceRoot, includeMeasurementTools: includeMeasurementTools))
        report["source_verification"] = .string(sourceRoot == nil ? "not requested"
                                                : includeMeasurementTools ? "runtime and measurement tools" : "runtime")
        return report
    }
}
