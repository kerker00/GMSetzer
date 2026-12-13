import Foundation
import Testing
@testable import SetzerToolsCore

struct ParseBudgetTests {
    typealias Key = ParseBudget.Key

    // Synthetic formatter inputs exercise the gate; they are not actual timings.
    func fixture(_ stage: String = "after") -> String {
        var rows: [String] = []
        for profile in ["CommonMark", "GFM"] {
            for (size, count, control) in [("100 KB", 100_284, 1.0), ("1 MB", 1_000_100, 10.0), ("5 MB", 5_000_500, 50.0)] {
                for engine in ["GMSetzer", "cmark-gfm (C)"] {
                    let factor = engine == "cmark-gfm (C)" ? 1.0 : stage == "before" && profile == "CommonMark" ? 3.0 : 1.5
                    let micros = control * factor * 1000
                    rows.append("### \(engine) \(profile) parse \(size) (bytes: \(count), corpus: mixed-v1)\n| Time (wall clock) (μs) * | 1 | 1 | \(micros) | 1 | 1 | 1 | 1 | 20 |\n")
                }
            }
        }
        return rows.joined(separator: "\n")
    }

    func recorded(_ stage: String = "after") throws -> ParseBudget.Results {
        try ParseBudget.parseResults(fixture(stage))
    }

    func failures(_ report: JSON) -> [String] { report["failures"]!.array!.map { $0.string! } }

    func row(_ value: String, unit: String = "ms") -> String {
        "### GMSetzer CommonMark parse 100 KB (bytes: 100284, corpus: mixed-v1)\n| Time (wall clock) (\(unit)) * | 0 | 0 | \(value) | 0 | 0 | 0 | 0 | 10 |\n"
    }

    @Test func syntheticRegressionAndPassingCasesAreDistinguished() throws {
        let before = try ParseBudget.evaluate(recorded("before"))
        let after = try ParseBudget.evaluate(recorded())
        #expect(failures(before).count == 3)
        #expect(before["cases"]!.array!.filter { $0["profile"] == "CommonMark" }.allSatisfy { $0["budget_passed"] == false })
        #expect(failures(after) == [] && after["cases"]!.array!.count == 6)
    }

    @Test(arguments: [("ns", "3000000"), ("μs", "3000"), ("µs", "3000"), ("ms", "3"), ("s", "0.003")])
    func timeUnitsConvertToTheSameDuration(unit: String, value: String) throws {
        let timing = try #require(try ParseBudget.parseResults(row(value, unit: unit))[Key("GMSetzer", "CommonMark", "100 KB")])
        #expect(abs(timing.milliseconds - 3.0) < 1e-7)
    }

    @Test func ratioBoundaryIsInclusiveButAbsoluteLimitIsStrict() throws {
        var results = try recorded()
        let key = Key("GMSetzer", "CommonMark", "100 KB"), control = Key("cmark-gfm (C)", "CommonMark", "100 KB")
        let reference = results[control]!
        results[key]!.milliseconds = 2 * reference.milliseconds
        #expect(failures(try ParseBudget.evaluate(results)) == [])
        results[key]!.milliseconds = 2 * reference.milliseconds + 0.001
        #expect(failures(try ParseBudget.evaluate(results)).count == 1)
        results[key]!.milliseconds = 10.0
        results[control]!.milliseconds = 10.0
        #expect(failures(try ParseBudget.evaluate(results)).count == 1)
    }

    @Test func incompleteDuplicateInvalidAndNonmatchingInputsAreRejected() throws {
        let results = try recorded()
        let key = Key("cmark-gfm (C)", "CommonMark", "1 MB")
        for change in [{ (timing: inout ParseBudget.Timing) in timing.byteCount = 1 }, { $0.corpus = "different-v1" }] {
            var changed = results
            change(&changed[key]!)
            #expect(throws: ToolError.self) { try ParseBudget.evaluate(changed) }
        }
        var missing = results
        missing[key] = nil
        #expect(throws: ToolError.self) { try ParseBudget.evaluate(missing) }
        let raw = fixture()
        #expect(throws: ToolError.self) { try ParseBudget.parseResults(raw + raw) }
        for value in ["nan", "inf", "-1", "0"] {
            #expect(throws: ToolError.self) { try ParseBudget.parseResults(row(value)) }
        }
        #expect(throws: ToolError.self) { try ParseBudget.parseResults(raw.replacingOccurrences(of: "(μs)", with: "(unsupported)")) }
    }

    @Test func regressionToleranceRequiresSameBaselineCaseAndExplicitPercentage() throws {
        var baseline = try recorded()
        var current = baseline
        let key = Key("GMSetzer", "CommonMark", "1 MB")
        current[key]!.milliseconds *= 1.2
        let report = try ParseBudget.evaluate(current, baseline: baseline, regressionPercent: 10)
        #expect(report["cases"]!.array!.allSatisfy { $0["budget_passed"] == true })
        #expect(failures(report).count == 1)
        for percentage in [nil, -1, Double.nan, Double.infinity] as [Double?] {
            #expect(throws: ToolError.self) { try ParseBudget.evaluate(current, baseline: baseline, regressionPercent: percentage) }
        }
        baseline[key]!.name += " changed"
        #expect(throws: ToolError.self) { try ParseBudget.evaluate(current, baseline: baseline, regressionPercent: 10) }
    }

    @Test func reportsKeepTheEstablishedLayout() throws {
        let report = try ParseBudget.evaluate(recorded())
        #expect(report.object?.keys == ["cases", "failures", "scope"])
        #expect(report["cases"]![0].object?.keys == ["profile", "size", "bytes", "corpus", "gm_ms", "c_ms", "ratio", "limit_ms",
                                                    "remaining_ms", "budget_passed"])
    }
}

struct M2BudgetTests {
    typealias Key = ParseBudget.Key
    let limits: JSONObject = JSONObject([("100 KB", 0.5), ("1 MB", 8.0), ("5 MB", 40.0)].map { ($0.0, JSON($0.1)) })
    let baseline: ParseBudget.Results = {
        var results: ParseBudget.Results = [:]
        for (size, time, count) in [("100 KB", 2.0, 100_000), ("1 MB", 20.0, 1_000_000), ("5 MB", 100.0, 5_000_000)] {
            for engine in ["GMSetzer", "cmark-gfm (C)"] {
                results[Key(engine, "CommonMark", size)] = .init(name: engine + size, milliseconds: time, samples: 20,
                                                                  byteCount: count, corpus: "mixed-v1")
            }
        }
        return results
    }()

    func failures(_ current: ParseBudget.Results, _ allowances: JSONObject? = nil) throws -> Int {
        try ParseBudget.evaluateM2(current, baseline: baseline, allowances: allowances ?? limits)["failures"]!.array!.count
    }

    func limits(_ size: String, _ value: JSON) -> JSONObject {
        var changed = limits
        changed[size] = value
        return changed
    }

    func text(selectedExtra: Double? = nil) -> String {
        var rows: [String] = []
        for (key, value) in baseline.sorted(by: { $0.key.size + $0.key.engine < $1.key.size + $1.key.engine }) {
            rows.append("### \(key.engine) \(key.profile) parse \(key.size) (bytes: \(value.byteCount), corpus: \(value.corpus))\n"
                        + "| Time (wall clock) (ms) * | 1 | 1 | \(value.milliseconds) | 1 | 1 | 1 | 1 | 20 |\n")
            if key.engine == "GMSetzer", let selectedExtra {
                for name in ["selected inline", "selected registry"] {
                    let time = value.milliseconds + limits[key.size]!.double! + selectedExtra
                    rows.append("### GMSetzer \(name) parse \(key.size) (bytes: \(value.byteCount), corpus: \(value.corpus))\n"
                                + "| Time (wall clock) (ms) * | 1 | 1 | \(time) | 1 | 1 | 1 | 1 | 20 |\n")
                }
            }
        }
        return rows.joined(separator: "\n")
    }

    @Test func exactAllowancePassesButAFasterSmallCaseCannotHideAnOverrun() throws {
        var current = baseline
        for (size, allowance) in limits.members { current[Key("GMSetzer", "CommonMark", size)]!.milliseconds += allowance.double! }
        #expect(try failures(current) == 0)
        current[Key("GMSetzer", "CommonMark", "1 MB")]!.milliseconds = 28.1
        #expect(try failures(current) == 1)
    }

    @Test func missingChangedOrInvalidInputsAreRejected() throws {
        var current = baseline
        current[Key("GMSetzer", "CommonMark", "1 MB")] = nil
        #expect(throws: ToolError.self) { try failures(current) }
        for change in [{ (timing: inout ParseBudget.Timing) in timing.byteCount = 999 }, { $0.corpus = "changed" }] {
            var changed = baseline
            change(&changed[Key("GMSetzer", "CommonMark", "1 MB")]!)
            #expect(throws: ToolError.self) { try failures(changed) }
        }
        for invalid: JSON in [-1, .number("NaN"), .number("Infinity"), true, "8"] {
            #expect(throws: ToolError.self) { try failures(baseline, limits("1 MB", invalid)) }
        }
        #expect(throws: ToolError.self) { try failures(baseline, JSONObject([("1 MB", 8)])) }
    }

    @Test func controlDriftIsNotCountedAsInlineHeadroom() throws {
        var current = baseline
        current[Key("cmark-gfm (C)", "CommonMark", "1 MB")]!.milliseconds = 25
        #expect(try failures(current) == 1)
    }

    @Test func totalParseCeilingStillAppliesWithALargeAllowance() throws {
        var current = baseline
        current[Key("GMSetzer", "CommonMark", "1 MB")]!.milliseconds = 41
        #expect(try failures(current, limits("1 MB", 30)) == 1)
    }

    @Test func selectedRulesCannotHideBehindFasterCoreMeasurements() throws {
        let text = text(selectedExtra: 1)
        #expect(try failures(ParseBudget.variantResults(text, variant: "core")) == 0)
        for variant in ["selected-inline", "selected-registry"] {
            #expect(try failures(ParseBudget.variantResults(text, variant: variant)) == 3)
        }
    }

    @Test func missingSelectedCasesDoNotFallBackToCore() throws {
        let text = "### GMSetzer CommonMark parse 1 MB (bytes: 1000000, corpus: mixed-v1)\n| Time (wall clock) (ms) * | 1 | 1 | 20 | 1 | 1 | 1 | 1 | 20 |\n"
        for variant in ["selected-inline", "selected-registry"] {
            #expect(throws: ToolError.self) { try failures(ParseBudget.variantResults(text, variant: variant)) }
        }
    }

    @Test func aTamperedFrozenBaselineIsRejected() throws {
        let directory = try TemporaryDirectory()
        try directory.write(text(), to: "baseline.md")
        let digest = SHA256.hex(try Files.bytes(Paths.join(directory.path, "baseline.md")))
        let settings: JSON = ["baseline_sha256": .string(digest), "additional_parse_ms": .object(limits)]
        try directory.write(settings.compact(), to: "allowance.json")
        let baselinePath = Paths.join(directory.path, "baseline.md"), allowance = Paths.join(directory.path, "allowance.json")
        let report = try ParseBudget.checkM2(results: baselinePath, baseline: baselinePath, allowance: allowance, variant: "core")
        #expect(report["failures"] == [] && report["variant"] == "core")
        try directory.write(text() + "\nChanged receipt\n", to: "baseline.md")
        let error = #expect(throws: ToolError.self) {
            try ParseBudget.checkM2(results: baselinePath, baseline: baselinePath, allowance: allowance, variant: "core")
        }
        #expect(error?.description == "frozen M1 baseline hash changed")
    }

    @Test func theRecordedM2BaselineMatchesItsFrozenDigest() throws {
        let acceptance = Paths.join(repositoryRoot, "Docs/Validation/M1Acceptance")
        let baseline = Paths.join(acceptance, "m2-baseline.md")
        let report = try ParseBudget.checkM2(results: baseline, baseline: baseline,
                                             allowance: Paths.join(acceptance, "inline-budget.json"), variant: "core")
        #expect(report["cases"]?.array?.count == 3)
    }
}

struct ProgressiveHTMLBudgetTests {
    var rows: JSON

    init() { rows = ProgressiveBudgetFixture.rows }

    func index(_ name: String) -> Int { rows.array!.firstIndex { $0["case"]?.string == name }! }

    static func changeTiming(_ row: inout JSON, _ stage: String, _ value: Double) {
        row["timing_samples_ms"]![stage] = .array(Array(repeating: JSON(value), count: 8))
        row[stage == "first_ready" ? "first_ready_ms_p50" : "all_groups_ms_p50"] = JSON(value)
    }

    func failures(_ rows: JSON) throws -> [String] {
        try ProgressiveHTMLBudget.evaluate(rows)["failures"]!.array!.map { $0.string! }
    }

    /// A copy of the evidence with a schema 2 receipt over a small source checkout.
    final class Fixture {
        let directory: TemporaryDirectory
        var evidence: String { Paths.join(directory.path, "evidence") }
        var source: String { Paths.join(directory.path, "checkout") }

        init() throws {
            directory = try TemporaryDirectory()
            try ProgressiveBudgetFixture.write(to: evidence)
            let files = ["Package.swift": "// manifest", "Sources/Example.swift": "enum Example {}",
                         "Tools/ProgressiveHTMLProbe/Package.swift": "// tool manifest",
                         "Tools/ProgressiveHTMLProbe/run-linux-matrix.py": "# measurement tool"]
            for (name, content) in files { try directory.write(content, to: "checkout/" + name) }
            var receipt = try Files.json(Paths.join(evidence, "receipt.json"))
            receipt["schema"] = 2
            receipt["source_sha256"] = .object(JSONObject(try files.keys.sorted().map { name in
                (name, JSON.string(SHA256.hex(try Files.bytes(Paths.join(source, name)))))
            }))
            try write(receipt, "receipt.json")
        }

        /// Replaces an evidence file and records its new digest.
        func write(_ value: JSON, _ name: String) throws {
            try writeBytes(Array(value.compact().utf8), name)
        }

        func writeBytes(_ bytes: [UInt8], _ name: String) throws {
            try Data(bytes).write(to: URL(fileURLWithPath: Paths.join(evidence, name)))
            var hashes = try Files.json(Paths.join(evidence, "sha256.json"))
            hashes[name] = .string(SHA256.hex(bytes))
            try Files.write(hashes.compact(), to: Paths.join(evidence, "sha256.json"))
        }

        func changeRawRecord(_ member: String, _ change: (inout JSON) -> Void) throws {
            var archive = try TarArchive.readGzip(Paths.join(evidence, "raw-results.tar.gz"))
            var record = try JSON.parse(try #require(archive[member]))
            change(&record)
            archive.add(member, Array(record.compact().utf8))
            let tar = Paths.join(directory.path, "changed.tar")
            try Data(archive.tarBytes()).write(to: URL(fileURLWithPath: tar))
            try writeBytes(try Processes.data(["gzip", "-c", tar]), "raw-results.tar.gz")
        }
    }

    @Test func completeSyntheticArchivePassesWithoutSourceVerification() throws {
        let fixture = try Fixture()
        let report = try ProgressiveHTMLBudget.check(directory: fixture.evidence, sourceRoot: nil, includeMeasurementTools: false)
        #expect(report["failures"] == [] && report["cases"]?.array?.count == 42 && report["source_verification"] == "not requested")
    }

    @Test(arguments: ["first_ready", "all_groups"])
    func aFastCaseCannotHideAnotherCasesLatencyOrCompletionOverrun(stage: String) throws {
        var rows = rows
        let position = index("mixed-1000000-syntax-off")
        let full = rows[position]["full_ms_p50"]!.double!
        Self.changeTiming(&rows[position], stage, 2 * full)
        let found = try failures(rows)
        #expect(found.count == 1 && found[0].contains("mixed-1000000-syntax-off"))
    }

    @Test func giantBlockHasNoLatencyTargetButStillHasACompletionTarget() throws {
        var rows = rows
        let position = index("long-code-5000000-syntax-off")
        let full = rows[position]["full_ms_p50"]!.double!
        Self.changeTiming(&rows[position], "first_ready", 2 * full)
        #expect(try failures(rows) == [])
        Self.changeTiming(&rows[position], "all_groups", 2 * full)
        #expect(try failures(rows) == ["long-code-5000000-syntax-off: completion"])
    }

    @Test func missingDuplicateCasesAndIncompleteOrNonfiniteSamplesAreRejected() throws {
        let list = rows.array!
        for changed in [Array(list.dropLast()), Array(list.dropLast()) + [list[0]]] {
            #expect(throws: ToolError.self) { try failures(.array(changed)) }
        }
        for invalid: JSON in [-1, 0, true, "1", .number("NaN"), .number("Infinity")] {
            var changed = rows
            changed[0]["timing_samples_ms"]!["full"]![0] = invalid
            #expect(throws: ToolError.self) { try failures(changed) }
        }
        var shortened = rows
        shortened[0]["timing_samples_ms"]!["full"] = .array(Array(rows[0]["timing_samples_ms"]!["full"]!.array!.dropLast()))
        #expect(throws: ToolError.self) { try failures(shortened) }
    }

    @Test func changedConfigurationOrSummaryCannotSilentlyPass() throws {
        for (key, value) in [("syntax_details", JSON.bool(true)), ("source_bytes", 1), ("plan_mode", "wholeDocument(rawHTML)"),
                             ("groups", 1), ("full_ms_p50", 1)] {
            var changed = rows
            changed[0][key] = value
            #expect(throws: ToolError.self, "\(key)") { try failures(changed) }
        }
    }

    @Test(arguments: ["first", "groups"])
    func peakMemoryRegressionIsCheckedForFirstAndCompleteConsumption(mode: String) throws {
        var rows = rows
        let high = JSON(2 * rows[0]["rss_kib_p50"]!["full"]!.double! + 8192)
        rows[0]["rss_kib"]![mode] = [high, high, high]
        rows[0]["rss_kib_p50"]![mode] = high
        #expect(try failures(rows) == [rows[0]["case"]!.string! + ": peak_rss"])
    }

    @Test func corruptedArchivesAndChangedSourceAreRejected() throws {
        let fixture = try Fixture()
        try Files.write("changed", to: Paths.join(fixture.source, "Package.swift"))
        var error = #expect(throws: ToolError.self) { try ProgressiveHTMLBudget.loadEvidence(fixture.evidence, sourceRoot: fixture.source) }
        #expect(error?.description.contains("measured source changed") == true)
        try Files.write("[]", to: Paths.join(fixture.evidence, "summary.json"))
        error = #expect(throws: ToolError.self) { try ProgressiveHTMLBudget.loadEvidence(fixture.evidence) }
        #expect(error?.description.contains("hash mismatch") == true)
        // Updating a summary's checksum cannot hide disagreement with raw samples.
        var rows = rows
        Self.changeTiming(&rows[0], "first_ready", 0.1)
        try fixture.write(rows, "summary.json")
        error = #expect(throws: ToolError.self) { try ProgressiveHTMLBudget.loadEvidence(fixture.evidence) }
        #expect(error?.description.contains("raw timing/summary mismatch") == true)
    }

    @Test func sourceInventoryDetectsAdditionsDeletionsAndHarnessChanges() throws {
        let fixture = try Fixture()
        let load = { (tools: Bool) in
            try ProgressiveHTMLBudget.loadEvidence(fixture.evidence, sourceRoot: fixture.source, includeMeasurementTools: tools)
        }
        _ = try load(true)
        let extra = Paths.join(fixture.source, "Sources/Unmeasured.swift"), original = Paths.join(fixture.source, "Sources/Example.swift")
        func inventoryChanged() -> Bool {
            (#expect(throws: ToolError.self) { try load(false) })?.description.contains("inventory changed") == true
        }
        try Files.write("enum Unmeasured {}", to: extra)
        #expect(inventoryChanged())
        try Files.remove(extra)
        try FileManager.default.moveItem(atPath: original, toPath: extra)
        #expect(inventoryChanged())
        try FileManager.default.moveItem(atPath: extra, toPath: original)
        try Files.remove(original)
        #expect(inventoryChanged())
        try Files.write("enum Example {}", to: original)
        try Files.write("# improved harness", to: Paths.join(fixture.source, "Tools/ProgressiveHTMLProbe/run-linux-matrix.py"))
        _ = try load(false)
        let error = #expect(throws: ToolError.self) { try load(true) }
        #expect(error?.description.contains("measured source changed") == true)
    }

    @Test(arguments: ["verify", "rss-first-1"])
    func incompleteVerificationAndMislabelledRSSFailAsInvalidEvidence(filename: String) throws {
        let fixture = try Fixture()
        try fixture.changeRawRecord("results/\(rows[0]["case"]!.string!)/\(filename).json") { record in
            if filename == "verify" { record["samples"] = [] } else { record["mode"] = "full" }
        }
        let error = #expect(throws: ToolError.self) { try ProgressiveHTMLBudget.loadEvidence(fixture.evidence) }
        let message = error?.description ?? ""
        #expect(message.contains("invalid raw sample count") || message.contains("raw record configuration changed"))
    }

    @Test func structuralMetadataIsCheckedAgainstRawOutput() throws {
        let fixture = try Fixture()
        var rows = rows
        rows[0]["groups"] = JSON(rows[0]["groups"]!.int! + 1)
        try fixture.write(rows, "summary.json")
        let error = #expect(throws: ToolError.self) { try ProgressiveHTMLBudget.loadEvidence(fixture.evidence) }
        #expect(error?.description.contains("verification structure changed") == true)
    }

    @Test func sourceInventoryCoversNewProbeSourcesAndIgnoresBuildArtifacts() throws {
        // The same inventory as the measurement runner's `measurement_files`.
        let directory = try TemporaryDirectory()
        let names: Set = ["Package.swift", "Sources/Example.swift", "Tools/ProgressiveHTMLProbe/Package.swift",
                          "Tools/ProgressiveHTMLProbe/Sources/Probe/main.swift", "Tools/ProgressiveHTMLProbe/Sources/Probe/Added.swift",
                          "Tools/ProgressiveHTMLProbe/run-linux-matrix.py", "Tools/ProgressiveHTMLProbe/Support/allocator.c"]
        for name in names { try directory.write("", to: name) }
        for ignored in ["Tools/ProgressiveHTMLProbe/.build/x.swift", "Tools/ProgressiveHTMLProbe/Support/notes.txt",
                        "Tools/ProgressiveHTMLProbe/Sources/Probe/README.md"] {
            try directory.write("", to: ignored)
        }
        #expect(ProgressiveHTMLBudget.sourceFiles(root: directory.path, includeMeasurementTools: true) == names)
        #expect(ProgressiveHTMLBudget.sourceFiles(root: directory.path, includeMeasurementTools: false) == ["Package.swift", "Sources/Example.swift"])
    }

    @Test func tarArchivesRoundTrip() throws {
        var archive = TarArchive()
        archive.add("results/a.json", Array("{}".utf8))
        archive.add("results/" + String(repeating: "b", count: 90) + ".json", [UInt8](repeating: 7, count: 1000))
        let copy = try TarArchive(tar: archive.tarBytes())
        #expect(copy.names == archive.names && copy["results/a.json"] == Array("{}".utf8))
        var corrupted = archive.tarBytes()
        corrupted[0] ^= 1
        #expect(throws: ToolError.self) { try TarArchive(tar: corrupted) }
    }
}
