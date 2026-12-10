import Foundation
import GMSetzer
import Testing
@testable import SetzerAnalysis

/// Findings and option schema of the pinned markdownlint release, recorded by
/// `Scripts/compare_markdownlint_aliases.mjs` from our own fixture cases.
private struct ReferenceRecord: Decodable {
    struct Reference: Decodable { let catalogue: String; let revision: String; let version: String }
    struct Option: Decodable {
        let type: FixtureValue
        let `default`: FixtureValue
        let minimum: Int?
        let maximum: Int?
        let items: String?
        let `enum`: [String]?

        var typeName: String {
            if case .string(let name) = type.value { return name }
            return "integer|array"
        }
    }
    struct Case: Decodable {
        let file: String
        let name: String
        let reference: String
        let source: String
        let options: [String: FixtureValue]
        let findings: [[Int]]
    }
    let reference: Reference
    let options: [String: [String: Option]]
    let cases: [Case]
}

private func resource(_ name: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "LintFixtures")))
}

/// How a rule's native source range corresponds to the reference's
/// `[line, UTF-16 column, UTF-16 length]`. Only these two rules use a
/// different convention; every other range is compared exactly.
enum RangeConvention {
    case exact
    /// The reference marks only the last character of the last line.
    case lastCharacter
    /// The reference marks the whole first line of the definition, including
    /// indentation and container markers.
    case firstLine

    init(_ reference: String) {
        switch reference {
        case "MD047": self = .lastCharacter
        case "MD053": self = .firstLine
        default: self = .exact
        }
    }
}

/// Physical lines and UTF-16 columns as the reference counts them: LF, CRLF and
/// CR end a line, the empty text after a final line ending is a line, and a
/// leading byte-order mark is removed before columns are counted.
struct ReferenceLines {
    let source: [UInt8]
    let starts: [Int]

    init(_ source: [UInt8]) {
        self.source = source
        var starts = [source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0], offset = starts[0]
        while offset < source.count {
            if source[offset] == 13 || source[offset] == 10 {
                offset += source[offset] == 13 && offset + 1 < source.count && source[offset + 1] == 10 ? 2 : 1
                starts.append(offset)
            } else { offset += 1 }
        }
        self.starts = starts
    }

    func line(_ offset: Int) -> Int { (starts.lastIndex { $0 <= offset } ?? 0) + 1 }

    func units(_ lower: Int, _ upper: Int) -> Int {
        String(decoding: source[lower..<upper], as: UTF8.self).utf16.count
    }

    func contentEnd(_ line: Int) -> Int {
        var end = line < starts.count ? starts[line] : source.count
        while end > starts[line - 1], source[end - 1] == 10 || source[end - 1] == 13 { end -= 1 }
        return end
    }

    func normalise(_ range: SourceRange, _ convention: RangeConvention) -> [Int] {
        let line = line(range.lowerBound), start = starts[line - 1]
        switch convention {
        case .exact:
            return [line, units(start, range.lowerBound) + 1, units(range.lowerBound, range.upperBound)]
        case .lastCharacter:
            let last = self.line(max(range.lowerBound, range.upperBound - 1))
            return [last, units(starts[last - 1], range.upperBound), 1]
        case .firstLine:
            return [line, 1, units(start, contentEnd(line))]
        }
    }
}

struct AliasAcceptanceTests {
    static let mapped = ["MD001", "MD003", "MD004", "MD009", "MD010", "MD012", "MD014", "MD019", "MD021", "MD022", "MD023", "MD024", "MD025",
                         "MD026", "MD029", "MD031", "MD032", "MD034", "MD035", "MD036", "MD038", "MD039", "MD041", "MD042", "MD045", "MD046", "MD047", "MD048",
                         "MD051", "MD052", "MD053", "MD054", "MD055", "MD056", "MD058", "MD059", "MD060"]

    private static func fixtures() throws -> [String: [String: RecommendedFixture]] {
        var result: [String: [String: RecommendedFixture]] = [:]
        for file in ["recommended-cases", "whitespace-cases", "alias-cases", "length-cases", "heading-spacing-cases", "heading-style-cases", "list-cases", "inline-style-cases", "code-html-cases", "link-detail-cases", "table-footnote-cases"] {
            let values = try JSONDecoder().decode([RecommendedFixture].self, from: resource(file))
            result[file] = Dictionary(values.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        }
        return result
    }

    @Test func nativeFindingsMatchTheReferenceForEveryRecordedCase() throws {
        let record = try JSONDecoder().decode(ReferenceRecord.self, from: resource("markdownlint-reference"))
        #expect(record.reference.revision == "92992da11c2da77f8c4261378563098f3dc77f80")
        let fixtures = try Self.fixtures()
        var recorded = Set<String>()
        for item in record.cases {
            let fixture = try #require(fixtures[item.file]?[item.name], "\(item.file): \(item.name)")
            recorded.insert(item.file + "/" + item.name)
            // A changed fixture needs a fresh reference run.
            #expect(fixture.source == item.source && (fixture.options ?? [:]) == item.options && fixture.reference == item.reference,
                    "\(item.name): reference record is stale")
            if fixture.divergence != nil { continue }
            let rule = try #require(LintRuleID("gmsetzer.lint." + fixture.rule))
            let report = try lintRecommended(fixture.source, rule: rule, options: fixture.lintOptions, extensions: fixture.extensions ?? [])
            let lines = ReferenceLines(report.source), convention = RangeConvention(item.reference)
            let native = report.findings.compactMap { finding -> [Int]? in
                guard case .source(let range) = finding.diagnostic.location else { return nil }
                return lines.normalise(range, convention)
            }.sorted { $0.lexicographicallyPrecedes($1) }
            let expected = item.findings.sorted { $0.lexicographicallyPrecedes($1) }
            // The reference omits a range for some findings; then only the line is compared.
            let comparable = native.count == expected.count ? zip(native, expected).map { $1.count == 1 ? [$0[0]] : $0 } : native
            #expect(comparable == expected, "\(item.reference) \(item.name): native \(native), reference \(expected)")
        }
        for (file, cases) in fixtures {
            for fixture in cases.values where fixture.reference != nil {
                #expect(recorded.contains(file + "/" + fixture.name), "\(fixture.name) has no reference record")
            }
        }
    }

    @Test func catalogueLedgerAndPresetAgreeOnTheAcceptedAliases() throws {
        let catalog = LintRuleCatalog.builtIn
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Docs/Validation/L11/reference-ledger.json"))
        let ledger = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let entries = try #require(ledger["entries"] as? [[String: Any]]).filter { $0["reference"] as? String == "markdownlint" }
        var accepted: [LintRuleID] = []
        for identifier in Self.mapped {
            let resolution = catalog.resolve("markdownlint/" + identifier)
            let id = try #require(resolution.rules.first, "\(identifier)")
            let reference = try #require(catalog.descriptor(for: id)?.references.first { $0.identifier == identifier })
            let state = entries.first { $0["entry"] as? String == identifier }?["equivalence"] as? String
            #expect(reference.equivalence.fixParity == .unverified)
            #expect(reference.equivalence.isExecutableAlias, "\(identifier)")
            #expect(resolution.status == .alias, "\(identifier)")
            #expect(state == "verified", "\(identifier)")
            accepted.append(id)
        }
        // WP24 supplies an explicit profile for the additional frozen rules.
        for descriptor in catalog.descriptors {
            for reference in descriptor.references where !Self.mapped.contains(reference.identifier) {
                #expect(reference.equivalence.isExecutableAlias && reference.profile == "markdownlint-0.42.2", "\(reference.qualifiedName)")
            }
        }
        let preset = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: .markdownlint)])
        #expect(preset.configuration.effectiveRules(for: nil).count == 53)
        let bare = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "i", profile: .markdownlint, assignments: [
            LintRuleAssignment(selector: "md047", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "reference-links-images", setting: LintRuleSetting(enabled: true))])])
        #expect(bare.configuration.effectiveRules(for: nil).map(\.id) == [.finalNewline, .undefinedReference])
        #expect(bare.issues.isEmpty)
    }

    @Test func optionProfilesMatchThePublishedSchema() throws {
        let record = try JSONDecoder().decode(ReferenceRecord.self, from: resource("markdownlint-reference"))
        let catalog = LintRuleCatalog.builtIn
        for identifier in Self.mapped + ["MD005", "MD007", "MD030", "MD027", "MD028", "MD037", "MD049", "MD050", "MD033", "MD040", "MD011"] {
            let resolution = catalog.resolve("markdownlint/" + identifier)
            let id = try #require(resolution.rules.first, "\(identifier)")
            let descriptor = try #require(catalog.descriptor(for: id))
            let schema = try #require(record.options[identifier], "\(identifier)")
            let foreignOptions = descriptor.options.filter { identifier != "MD040" || $0.name != "default_language" }
            #expect(Set(foreignOptions.map(\.name)) == Set(schema.keys), "\(identifier) option names")
            for option in foreignOptions {
                guard let profile = schema[option.name] else { continue }
                #expect(option.defaultValue == profile.default.value, "\(identifier).\(option.name) default")
                switch (option.kind.shape, profile.typeName) {
                case (.boolean, "boolean"), (.string, "string"), (.regularExpression, "string"): break
                case (.choice(let values), "string"):
                    #expect(values == profile.enum, "\(identifier).\(option.name) choices")
                case (.stringList, "array"): #expect(profile.items == "string", "\(identifier).\(option.name) items")
                case (.integer(let range), "integer"):
                    #expect(range.lowerBound == (profile.minimum ?? Int.min) && range.upperBound == (profile.maximum ?? Int.max),
                            "\(identifier).\(option.name) range \(range)")
                case (.oneOf(let alternatives), "integer|array"):
                    #expect(profile.type.value == .array([.string("integer"), .string("array")]))
                    #expect(alternatives == [.integer(in: (profile.minimum ?? Int.min)...(profile.maximum ?? Int.max)),
                                              .list(of: .integer(in: (profile.minimum ?? Int.min)...(profile.maximum ?? Int.max)))])
                    #expect(profile.items == "integer")
                default: Issue.record("\(identifier).\(option.name): \(option.kind.shape) is not \(profile.typeName)")
                }
            }
            // Every option is set by at least one recorded case.
            let exercised = record.cases.filter { $0.reference == identifier }.flatMap(\.options.keys)
            #expect(Set(exercised) == Set(schema.keys), "\(identifier) option coverage")
        }
    }
}
