/// Checks the GMSetzer Lint 1.1 reference ledger for complete, consistent
/// classification.
public enum LintLedger {
    public static let path = "Docs/Validation/L11/reference-ledger.json"
    /// Original frozen table, relocated intact when the handbook was shortened.
    public static let referenceTablePath = "Docs/Releases/DevelopmentRoadmapHistory.md"
    public static let classes = ["native", "alias", "host-input", "unsupported-syntax", "host-product", "excluded"]
    static let ruleClasses: Set = ["native", "alias", "host-input"]
    static let equivalences: Set = ["unverified", "verified", "differs", "none"]
    static let packets = Set("ABCDEFGHIJK".map { "L11-\($0)" })

    /// The problems found; an empty list means the ledger is consistent.
    public static func validate(_ data: JSON) -> [String] {
        var problems: [String] = []
        if data["schemaVersion"]?.int != 1 {
            problems.append("schemaVersion must be 1")
        }
        if (data["classes"]?.object?.keys ?? []) != classes {
            problems.append("classes must be exactly \(classes.joined(separator: ", ")) in this order")
        }

        let ruleID = Text.regex(#"gmsetzer\.lint\.[a-z0-9]+(?:-[a-z0-9]+)*"#)
        var rules: [String: JSON] = [:]
        let ruleList = data["rules"]?.array ?? []
        for rule in ruleList {
            let id = rule["id"]?.string ?? ""
            if id.wholeMatch(of: ruleID) == nil { problems.append("invalid rule ID \(Text.quoted(id))") }
            if rules[id] != nil { problems.append("duplicate rule ID \(id)") }
            if !packets.contains(rule["packet"]?.string ?? "") {
                problems.append("\(id): unknown packet \(Text.quoted(rule["packet"]))")
            }
            if (rule["title"]?.string ?? "").isEmpty { problems.append("\(id): missing title") }
            rules[id] = rule
        }
        let ids = ruleList.map { $0["id"]?.string ?? "" }
        if ids != ids.sorted(by: Paths.precedes) { problems.append("rules must be sorted by ID") }

        let revision = Text.regex("[0-9a-f]{40}")
        var references: [(key: String, reference: JSON)] = []
        for reference in data["references"]?.array ?? [] {
            let key = reference["key"]?.string ?? "None"
            if references.contains(where: { $0.key == key }) { problems.append("duplicate reference \(key)") }
            if (reference["revision"]?.string ?? "").wholeMatch(of: revision) == nil {
                problems.append("\(key): revision must be a full commit hash")
            }
            references.removeAll { $0.key == key }
            references.append((key, reference))
        }

        var seen: Set<[String]> = []
        var used: Set<String> = []
        var counts: [String: Int] = [:]
        for entry in data["entries"]?.array ?? [] {
            let reference = entry["reference"]?.string ?? "None", name = entry["entry"]?.string ?? "None"
            let label = "\(reference)/\(name)"
            if !references.contains(where: { $0.key == reference }) { problems.append("\(label): unknown reference") }
            if !seen.insert([reference, name]).inserted { problems.append("\(label): duplicate entry") }
            counts[reference, default: 0] += 1
            guard let kind = entry["class"]?.string, classes.contains(kind) else {
                problems.append("\(label): unclassified (\(Text.quoted(entry["class"])))")
                continue
            }
            if !packets.contains(entry["packet"]?.string ?? "") {
                problems.append("\(label): unknown packet \(Text.quoted(entry["packet"]))")
            }
            let mapped = (entry["rules"]?.array ?? []).map { $0.string ?? "" }
            let unknown = mapped.filter { rules[$0] == nil }
            if !unknown.isEmpty { problems.append("\(label): unknown rules \(unknown.joined(separator: ", "))") }
            if Set(mapped).count != mapped.count { problems.append("\(label): repeated rule") }
            used.formUnion(mapped)
            let equivalence = entry["equivalence"]?.string
            if ruleClasses.contains(kind) {
                if mapped.isEmpty { problems.append("\(label): class \(kind) needs at least one rule") }
                if !equivalences.subtracting(["none"]).contains(equivalence ?? "") {
                    problems.append("\(label): mapped entry needs a verified, differing or unverified equivalence")
                }
                if equivalence == "differs" && (entry["note"]?.string ?? "").isEmpty {
                    problems.append("\(label): a differing equivalence needs a note")
                }
            } else {
                if !mapped.isEmpty { problems.append("\(label): class \(kind) cannot map to rules") }
                if equivalence != "none" { problems.append("\(label): unmapped entry must have equivalence none") }
                if (entry["note"]?.string ?? "").isEmpty { problems.append("\(label): class \(kind) needs a rationale note") }
            }
            if kind == "native", unknown.isEmpty, !mapped.isEmpty {
                let rulePackets = Set(mapped.compactMap { rules[$0]?["packet"]?.string })
                if !rulePackets.contains(entry["packet"]?.string ?? "") {
                    problems.append("\(label): packet differs from every mapped rule's packet")
                }
            }
        }

        for (key, reference) in references where reference["entries"]?.int != counts[key, default: 0] {
            problems.append("\(key): declares \(Text.quoted(reference["entries"])) entries, ledger has \(counts[key, default: 0])")
        }
        var reported: Set<String> = []
        for id in ids where reported.insert(id).inserted {
            if !used.contains(id), rules[id]?["origin"]?.string != "gmsetzer" {
                problems.append("\(id): not referenced by any entry and not marked origin gmsetzer")
            }
        }
        return problems
    }

    /// The reference revisions and entry counts from the frozen-ledger table in
    /// the relocated development roadmap, in table order.
    public static func developmentCounts(_ text: String) throws -> [(revision: String, count: Int)] {
        guard let range = text.range(of: "#### Frozen reference ledger") else {
            throw ToolError("Frozen reference table has no ledger section")
        }
        let row = Text.regex(#"^\| ([^|\n]+?) \| `([0-9a-f]{40})` \| (\d+) \|"#, multiline: true)
        var result: [(String, Int)] = []
        for match in text[range.upperBound...].matches(of: row) {
            let revision = String(match.output[2].substring!), count = Int(match.output[3].substring!)!
            result.removeAll { $0.0 == revision }
            result.append((revision, count))
        }
        return result
    }

    public static func validateDevelopment(_ data: JSON, _ text: String) throws -> [String] {
        let expected = (data["references"]?.array ?? []).map { ($0["revision"]?.string ?? "", $0["entries"]?.int ?? -1) }
        let actual = try developmentCounts(text)
        func table(_ pairs: [(String, Int)]) -> String {
            "{" + pairs.map { "\(Text.quoted($0.0)): \($0.1)" }.joined(separator: ", ") + "}"
        }
        let same = expected.count == actual.count && expected.allSatisfy { pair in
            actual.contains { $0.revision == pair.0 && $0.count == pair.1 }
        }
        return same ? [] : ["Frozen reference table \(table(actual)) does not match ledger \(table(expected))"]
    }

    public static func summary(_ data: JSON) -> String {
        let entries = data["entries"]?.array ?? [], rules = data["rules"]?.array ?? []
        var classCounts: [String: Int] = [:], packetCounts: [String: Int] = [:]
        for entry in entries { classCounts[entry["class"]?.string ?? "", default: 0] += 1 }
        for rule in rules { packetCounts[rule["packet"]?.string ?? "", default: 0] += 1 }
        return [
            "\(entries.count) reference entries map to \(rules.count) planned native rules.",
            "Entries by class: " + classes.compactMap { name in classCounts[name].map { "\(name) \($0)" } }.joined(separator: ", "),
            "Rules by packet: " + packetCounts.keys.sorted(by: Paths.precedes).map { "\($0) \(packetCounts[$0]!)" }
                .joined(separator: ", "),
        ].joined(separator: "\n")
    }

    /// Checks the repository's ledger and relocated frozen reference table.
    public static func check(root: String) throws -> JSON {
        let data = try Files.json(Paths.join(root, path))
        let problems = try validate(data) + validateDevelopment(data, Files.text(Paths.join(root, referenceTablePath)))
        guard problems.isEmpty else { throw ToolError(problems.joined(separator: "\n")) }
        return data
    }
}
