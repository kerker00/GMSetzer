/// Local parse budgets from package-benchmark's Markdown output (M1), and M2
/// total-parse growth against M1's frozen, hashed baseline.
public enum ParseBudget {
    public struct Timing: Equatable, Sendable {
        public var name: String
        public var milliseconds: Double
        public var samples: Int
        public var byteCount: Int
        public var corpus: String

        public init(name: String, milliseconds: Double, samples: Int, byteCount: Int, corpus: String) {
            (self.name, self.milliseconds, self.samples, self.byteCount, self.corpus) = (name, milliseconds, samples, byteCount, corpus)
        }
    }

    public struct Key: Hashable, Sendable {
        public var engine: String, profile: String, size: String
        public init(_ engine: String, _ profile: String, _ size: String) { (self.engine, self.profile, self.size) = (engine, profile, size) }
    }

    public typealias Results = [Key: Timing]

    /// Nominal sizes with their absolute limits in milliseconds, in report order.
    public static let absolute: [(size: String, limit: Double)] = [("100 KB", 10.0), ("1 MB", 60.0), ("5 MB", 300.0)]
    static let milliseconds: [String: Double] = ["ns": 0.000001, "μs": 0.001, "µs": 0.001, "ms": 1, "s": 1000]

    public static func parseResults(_ text: String) throws -> Results {
        let caseName = Text.regex(#"(GMSetzer|cmark-gfm \(C\)) (CommonMark|GFM) parse (100 KB|1 MB|5 MB) \(bytes: (\d+), corpus: ([^)]+)\)"#)
        let time = Text.regex(#"Time \(wall clock\) \(([^)]+)\)(?: \*)?"#)
        var results: Results = [:]
        var current: (name: String, groups: [String])?
        var headers: Set<String> = []
        for line in Text.lines(text) {
            if line.hasPrefix("### ") {
                let name = String(line.dropFirst(4)).trimmingCharacters(in: .whitespaces)
                guard headers.insert(name).inserted else { throw ToolError("duplicate case: " + name) }
                current = name.wholeMatch(of: caseName).map { match in
                    (name, (1...5).map { String(match.output[$0].substring!) })
                }
                continue
            }
            guard let current, line.hasPrefix("|") else { continue }
            var row = line.trimmingCharacters(in: .whitespaces)
            while row.hasPrefix("|") { row.removeFirst() }
            while row.hasSuffix("|") { row.removeLast() }
            let cells = row.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard let metric = cells[0].wholeMatch(of: time) else { continue }
            let unit = String(metric.output[1].substring!)
            guard cells.count == 9, let factor = milliseconds[unit] else { throw ToolError("unsupported timing row: " + line) }
            guard let raw = Double(cells[3]), let samples = Int(cells[8]) else { throw ToolError("invalid timing or sample count: " + line) }
            let value = raw * factor
            guard value.isFinite, value > 0, samples > 0 else { throw ToolError("invalid timing or sample count: " + line) }
            let key = Key(current.groups[0], current.groups[1], current.groups[2])
            guard results[key] == nil else { throw ToolError("ambiguous timing: " + current.name) }
            results[key] = Timing(name: current.name, milliseconds: value, samples: samples,
                                  byteCount: Int(current.groups[3])!, corpus: current.groups[4])
        }
        return results
    }

    static func required(_ results: Results, _ key: Key) throws -> Timing {
        guard let timing = results[key] else {
            throw ToolError("missing required case: ('\(key.engine)', '\(key.profile)', '\(key.size)')")
        }
        return timing
    }

    /// The M1 report; no faster case compensates for another case's overrun.
    public static func evaluate(_ results: Results, baseline: Results? = nil, regressionPercent: Double? = nil) throws -> JSON {
        if baseline != nil, regressionPercent.map({ !$0.isFinite || $0 < 0 }) ?? true {
            throw ToolError("baseline comparison requires a finite non-negative regression percentage")
        }
        var rows: [JSON] = [], failures: [String] = []
        for profile in ["CommonMark", "GFM"] {
            for (size, absolute) in absolute {
                let gm = try required(results, Key("GMSetzer", profile, size))
                let c = try required(results, Key("cmark-gfm (C)", profile, size))
                guard gm.byteCount > 0, gm.byteCount == c.byteCount, gm.corpus == c.corpus else {
                    throw ToolError("non-matching input: " + gm.name)
                }
                let limit = min(absolute, 2 * c.milliseconds)
                let passed = gm.milliseconds < absolute && gm.milliseconds <= 2 * c.milliseconds
                var row: JSON = [
                    "profile": .string(profile), "size": .string(size), "bytes": JSON(gm.byteCount), "corpus": .string(gm.corpus),
                    "gm_ms": JSON(gm.milliseconds), "c_ms": JSON(c.milliseconds), "ratio": JSON(gm.milliseconds / c.milliseconds),
                    "limit_ms": JSON(limit), "remaining_ms": JSON(limit - gm.milliseconds), "budget_passed": .bool(passed),
                ]
                if !passed { failures.append("parse budget exceeded: " + gm.name) }
                if let baseline, let regressionPercent {
                    guard let previous = baseline[Key("GMSetzer", profile, size)], previous.name == gm.name else {
                        throw ToolError("baseline case/input changed: " + gm.name)
                    }
                    let regression = (gm.milliseconds / previous.milliseconds - 1) * 100
                    row["regression_percent"] = JSON(regression)
                    if regression > regressionPercent { failures.append("regression tolerance exceeded: " + gm.name) }
                }
                rows.append(row)
            }
        }
        return ["cases": .array(rows), "failures": .array(failures.map(JSON.string)),
                "scope": "Current configured parser; GFM ratios remain informational until full GFM conformance. M2 has a separate frozen additional-work gate."]
    }

    // MARK: M2

    public static let variants: [String: String?] = ["core": nil, "selected-registry": "selected registry", "selected-inline": "selected inline"]

    /// Uses the same frozen core baseline for all selected-rule total costs.
    ///
    /// Selected cases must exist at every size; absence must not silently fall
    /// back to the cheaper core measurement. C controls remain from the same run.
    public static func variantResults(_ text: String, variant: String) throws -> Results {
        guard let selected = variants[variant] else { throw ToolError("unknown variant \(variant)") }
        var text = text
        if let selected {
            text = text.replacing(Text.regex("^### GMSetzer CommonMark parse ", multiline: true),
                                  with: "### Unselected GMSetzer CommonMark parse ")
            text = text.replacing(Text.regex("^### GMSetzer " + Text.escapedPattern(selected) + " parse ", multiline: true),
                                  with: "### GMSetzer CommonMark parse ")
        }
        return try parseResults(text)
    }

    public static func evaluateM2(_ results: Results, baseline: Results, allowances: JSONObject) throws -> JSON {
        guard Set(allowances.keys) == Set(absolute.map(\.size)) else {
            throw ToolError("allowances must cover exactly 100 KB, 1 MB and 5 MB")
        }
        var rows: [JSON] = [], failures: [String] = []
        for (size, absolute) in absolute {
            guard let allowanceValue = allowances[size], case .number = allowanceValue, let allowance = allowanceValue.double,
                  allowance.isFinite, allowance >= 0
            else { throw ToolError("invalid allowance: " + size) }
            let key = Key("GMSetzer", "CommonMark", size), control = Key("cmark-gfm (C)", "CommonMark", size)
            let gm = try required(results, key), previous = try required(baseline, key)
            let c = try required(results, control), previousC = try required(baseline, control)
            guard gm.byteCount > 0, [previous, c, previousC].allSatisfy({ $0.byteCount == gm.byteCount && $0.corpus == gm.corpus }) else {
                throw ToolError("non-matching input: " + size)
            }
            // A changed control invalidates the comparison rather than silently
            // crediting an easier run or a different machine to inline work.
            let drift = (c.milliseconds / previousC.milliseconds - 1) * 100
            let limit = min(absolute, 2 * c.milliseconds)
            let delta = gm.milliseconds - previous.milliseconds
            let passed = delta <= allowance && gm.milliseconds < absolute && gm.milliseconds <= 2 * c.milliseconds && abs(drift) <= 10
            if !passed { failures.append("M2 allowance, total ceiling or control stability failed: " + size) }
            rows.append([
                "size": .string(size), "bytes": JSON(gm.byteCount), "corpus": .string(gm.corpus), "block_ms": JSON(previous.milliseconds),
                "current_ms": JSON(gm.milliseconds), "additional_ms": JSON(delta), "allowance_ms": allowanceValue,
                "total_ceiling_ms": JSON(limit), "c_control_drift_percent": JSON(drift), "passed": .bool(passed),
            ])
        }
        return ["cases": .array(rows), "failures": .array(failures.map(JSON.string)),
                "scope": "CommonMark, annotations off; total parse delta includes all new work, not isolated inline attribution. GFM remains a later acceptance gate."]
    }

    /// The M2 report for a results file, its frozen baseline and allowance settings.
    public static func checkM2(results: String, baseline: String, allowance: String, variant: String) throws -> JSON {
        let settings = try Files.json(allowance)
        let frozen = try Files.bytes(baseline)
        guard let expected = settings["baseline_sha256"]?.string else { throw ToolError("allowance has no baseline_sha256") }
        guard SHA256.hex(frozen) == expected else { throw ToolError("frozen M1 baseline hash changed") }
        guard let allowances = settings["additional_parse_ms"]?.object else { throw ToolError("allowance has no additional_parse_ms") }
        var report = try evaluateM2(variantResults(Files.text(results), variant: variant),
                                    baseline: parseResults(String(decoding: frozen, as: UTF8.self)), allowances: allowances)
        report["variant"] = .string(variant)
        return report
    }
}
