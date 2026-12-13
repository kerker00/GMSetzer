import Foundation
@testable import SetzerToolsCore

/// Synthetic protocol records for validator tests, never measured evidence.
/// The 42 names, repeat counts and structural fields follow the documented
/// progressive-v2 format; values are deliberately simple and independent of a host.
enum ProgressiveBudgetFixture {
    static let rows: JSON = {
        var rows: [JSON] = []
        for workload in ["mixed", "prose", "small-blocks", "tables", "long-code", "multibyte", "extensions"] {
            for size in [100_000, 1_000_000, 5_000_000] {
                for syntax in [false, true] {
                    let groups = workload == "long-code" ? 1 : (size + 32_767) / 32_768
                    let memory: JSON = ["parse": 1000, "full": 2000, "first": 1500, "groups": 1800]
                    var samples = JSONObject()
                    for (key, value) in memory.object!.members { samples[key] = .array(Array(repeating: value, count: 3)) }
                    rows.append([
                        "case": .string("\(workload)-\(size)-syntax-\(syntax ? "on" : "off")"),
                        "syntax_details": .bool(syntax), "source_bytes": JSON(size), "plan_mode": "structural",
                        "groups": JSON(groups), "nodes": JSON(groups * 3 + 1), "html_bytes": JSON(size + groups * 16),
                        "first_group_bytes": JSON(min(size, 32_768) + 16),
                        "largest_group_source_bytes": JSON(workload == "long-code" ? size : 32_768),
                        "appendix_groups": JSON(workload == "extensions" ? 1 : 0),
                        "timing_samples_ms": ["parse": repeated(1, count: 8), "full": repeated(10, count: 8),
                                              "first_ready": repeated(0.5, count: 8), "all_groups": repeated(9.5, count: 8)],
                        "full_ms_p50": 10, "first_ready_ms_p50": JSON(0.5), "all_groups_ms_p50": JSON(9.5),
                        "rss_kib": .object(samples), "rss_kib_p50": memory,
                    ])
                }
            }
        }
        return .array(rows)
    }()

    private static func repeated(_ value: Double, count: Int) -> JSON {
        .array(Array(repeating: JSON(value), count: count))
    }

    /// Writes a complete small archive for the real evidence validator. No
    /// historical measurement files, checkouts, network or probe execution.
    static func write(to directory: String) throws {
        try Files.createDirectory(directory)
        var archive = TarArchive()
        for row in rows.array! {
            let name = row["case"]!.string!
            let pieces = name.split(separator: "-")
            let size = row["source_bytes"]!.int!
            let suffix = "-\(size)-syntax-\(pieces.last!)"
            let workload = String(name.dropLast(suffix.count))
            func record(_ mode: String) -> JSON {
                ["corpus": .string("progressive-\(workload)-v2"), "requested_source_bytes": JSON(size),
                 "source_bytes": JSON(size), "syntax_details": row["syntax_details"]!,
                 "source_ranges": true, "source_anchor_prefix": "block-", "group_source_budget": 32768,
                 "profile": .string(workload == "prose" ? "commonmark" : "gfm"), "mode": .string(mode),
                 "iterations": JSON(mode == "timing" ? 8 : 1), "allocation_interposition": false]
            }
            func add(_ value: JSON, _ filename: String) {
                archive.add("results/\(name)/\(filename).json", Array(value.compact().utf8))
            }
            var verify = record("verify")
            verify["samples"] = [["exact_html_equal": true, "nodes": row["nodes"]!,
                                  "groups": row["groups"]!, "html_bytes": row["html_bytes"]!]]
            add(verify, "verify")
            var timing = record("timing"), samples: [JSON] = []
            for iteration in 0..<8 {
                var sample: JSON = ["order": .string(iteration % 2 == 0 ? "full-first" : "groups-first"),
                    "parse": ["ms": 1], "full": ["ms": 10], "prepare": ["ms": JSON(0.25)],
                    "first": ["ms": JSON(0.25)], "remaining_groups": ["ms": 9], "grouped_html_bytes": row["html_bytes"]!]
                for key in ["nodes", "groups", "html_bytes", "first_group_bytes", "largest_group_source_bytes", "appendix_groups", "plan_mode"] {
                    sample[key] = row[key]!
                }
                samples.append(sample)
            }
            timing["samples"] = .array(samples); add(timing, "timing")
            for mode in ["parse", "full", "first", "groups"] {
                for iteration in 1...3 {
                    var rss = record(mode)
                    rss["samples"] = [.object(JSONObject())]
                    rss["process_peak_rss_kib"] = row["rss_kib_p50"]![mode]!
                    add(rss, "rss-\(mode)-\(iteration)")
                }
            }
        }
        let tar = Paths.join(directory, "synthetic.tar")
        try Data(archive.tarBytes()).write(to: URL(fileURLWithPath: tar))
        let bytes = try Processes.data(["gzip", "-c", tar])
        try Files.remove(tar)
        try Data(bytes).write(to: URL(fileURLWithPath: Paths.join(directory, "raw-results.tar.gz")))
        let receipt: JSON = ["schema": 1, "source_sha256": .object(JSONObject()),
                             "cases_completed": 42, "timing_iterations": 8, "rss_fresh_process_repeats": 3,
                             "fixture": "synthetic validator test data; not a measurement"]
        try Files.write(receipt.compact(), to: Paths.join(directory, "receipt.json"))
        try Files.write(rows.compact(), to: Paths.join(directory, "summary.json"))
        try Files.write("synthetic validator fixture\n", to: Paths.join(directory, "summary.csv"))
        var hashes = JSONObject()
        for name in ["raw-results.tar.gz", "receipt.json", "summary.json", "summary.csv"] {
            hashes[name] = .string(SHA256.hex(try Files.bytes(Paths.join(directory, name))))
        }
        try Files.write(JSON.object(hashes).compact(), to: Paths.join(directory, "sha256.json"))
    }
}
