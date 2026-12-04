import Foundation
import GMSetzer
@testable import SetzerAnalysis
import Testing

private let revision = String(repeating: "a", count: 40)

private struct TestRule: LintRule {
    let descriptor: LintRuleDescriptor
    var messages: [LintMessageTemplate] { testMessages(for: descriptor) }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {}
}

private func rule(_ name: String, tags: [String] = [], options: [LintOptionDescriptor] = [],
                  references: [LintForeignRuleReference] = []) -> TestRule {
    TestRule(descriptor: LintRuleDescriptor(id: LintRuleID("gmsetzer.lint." + name)!,
        displayName: DiagnosticMessage("gmsetzer.lint.\(name).name", defaultText: name),
        explanation: DiagnosticMessage("gmsetzer.lint.\(name).explanation", defaultText: name),
        category: .structure, tags: tags, options: options, references: references))
}

private let verified = LintEquivalence(optionParity: .notApplicable, findingParity: .verified, fixParity: .unverified)

struct LintCatalogTests {
    @Test func ruleIDsAcceptOnlyCanonicalAndLegacyForms() {
        for valid in ["gmsetzer.lint.heading-increment", "gmsetzer.lint.md2", "gmsetzer.heading-level",
                      "gmsetzer.duplicate-heading", "gmsetzer.trailing-whitespace"] {
            #expect(LintRuleID(valid)?.rawValue == valid)
        }
        for invalid in ["", "MD001", "markdownlint/MD001", "gmsetzer.lint.", "gmsetzer.lint.Heading",
                        "gmsetzer.lint.-a", "gmsetzer.lint.a-", "gmsetzer.lint.a--b", "gmsetzer.lint.a_b",
                        "gmsetzer.lint.a.b", "gmsetzer.other", "acme.lint.rule", "gmsetzer.lint.überschrift"] {
            #expect(LintRuleID(invalid) == nil, "\(invalid)")
        }
        #expect(LintRuleID(.headingLevel).isLegacy)
        #expect(!(LintRuleID("gmsetzer.lint.heading-level")!.isLegacy))
        #expect(LintRuleID("gmsetzer.lint.b")! > LintRuleID("gmsetzer.lint.a")!)
    }

    @Test func builtInCatalogueDescribesTheLegacyRulesUnchanged() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(catalog.descriptors.filter { $0.id.isLegacy }.map(\.id.rawValue) == NativeRule.allCases.map(\.rawValue).sorted())
        for legacy in NativeRule.allCases {
            let descriptor = try #require(catalog.descriptor(for: LintRuleID(legacy)))
            #expect(descriptor.references.isEmpty)
            #expect(descriptor.defaultSeverity == .warning)
            #expect(descriptor.scope == .document)
            #expect(descriptor.options.isEmpty)
            #expect(descriptor.fixes == (legacy == .trailingWhitespace ? .safe : .none))
            #expect(catalog.resolve(legacy.rawValue).status == .canonical)
        }
    }

    @Test func objectsPreserveOrderAndRejectDuplicateKeys() throws {
        let object = try #require(LintObject([("b", .integer(1)), ("a", .null)]))
        #expect(object.keys == ["b", "a"])
        #expect(object["a"] == .null)
        #expect(object["c"] == nil)
        #expect(object.map(\.key) == ["b", "a"])
        #expect(LintObject([("a", .integer(1)), ("a", .integer(2))]) == nil)
        #expect(object != LintObject([("a", .null), ("b", .integer(1))]))
        #expect(LintObject.empty.isEmpty)
    }

    @Test func optionKindsAcceptOnlyMatchingValues() {
        #expect(LintOptionKind.integer(in: 1...6).accepts(.integer(6)))
        #expect(!LintOptionKind.integer(in: 1...6).accepts(.integer(7)))
        #expect(!LintOptionKind.integer(in: 1...6).accepts(.number(2.5)))
        #expect(LintOptionKind.number(in: 0...1).accepts(.integer(1)))
        #expect(!LintOptionKind.number(in: 0...1).accepts(.number(.nan)))
        #expect(LintOptionKind.choice(["atx", "setext"]).accepts(.string("atx")))
        #expect(!LintOptionKind.choice(["atx"]).accepts(.string("ATX")))
        #expect(LintOptionKind.stringList.accepts(.array([.string("a")])))
        #expect(!LintOptionKind.stringList.accepts(.array([.integer(1)])))
        #expect(LintOptionKind.list(of: .boolean).accepts(.array([])))
        let field = LintOptionDescriptor(name: "level", kind: .integer(in: 1...6), defaultValue: .integer(1),
                                         explanation: DiagnosticMessage("k", defaultText: "level"))
        let object = LintOptionKind.object([field])
        #expect(object.accepts(.object(LintObject([("level", .integer(2))])!)))
        #expect(object.accepts(.object(.empty)))
        #expect(!object.accepts(.object(LintObject([("other", .integer(2))])!)))
        #expect(!LintOptionKind.boolean.accepts(.null))
    }

    @Test func catalogueRejectsInvalidDescriptors() {
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [rule("a"), rule("a")]) }
        let badDefault = LintOptionDescriptor(name: "x", kind: .boolean, defaultValue: .integer(1),
                                              explanation: DiagnosticMessage("k", defaultText: "x"))
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [rule("a", options: [badDefault])]) }
        #expect(throws: LintCatalogError.self) {
            try LintRuleCatalog(rules: [rule("a", options: [badDefault.withName("y"), badDefault.withName("y")])])
        }
        let shortRevision = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD001", revision: "abc")
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [rule("a", references: [shortRevision])]) }
        let reference = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD001", revision: revision)
        #expect(throws: LintCatalogError.self) { try LintRuleCatalog(rules: [rule("a", references: [reference, reference])]) }
    }

    @Test func foreignSelectorsResolveOnlyQualifiedOrInsideTheirProfile() throws {
        let md001 = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD001",
                                             names: ["heading-increment"], revision: revision)
        let remark = LintForeignRuleReference(catalogue: "remark-lint", identifier: "remark-lint-heading-increment",
                                              revision: revision, equivalence: verified)
        let md009 = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD009",
                                             names: ["no-trailing-spaces"], revision: revision, equivalence: verified)
        let catalog = try LintRuleCatalog(rules: [
            rule("heading-increment", tags: ["headings"], references: [md001, remark]),
            rule("trailing-spaces", tags: ["whitespace"], references: [md009]),
        ])
        let increment = LintRuleID("gmsetzer.lint.heading-increment")!
        #expect(catalog.resolve("gmsetzer.lint.heading-increment").status == .canonical)
        #expect(catalog.resolve("gmsetzer.lint.missing").status == .unknown)
        // Unverified mappings are reported but never executable.
        #expect(catalog.resolve("markdownlint/MD001") ==
            LintSelectorResolution(selector: "markdownlint/MD001", rules: [increment], status: .unvalidatedAlias))
        #expect(catalog.resolve("remark-lint/remark-lint-heading-increment").status == .alias)
        #expect(catalog.resolve("markdownlint/heading-increment").status == .unvalidatedAlias)
        // Bare foreign names never resolve globally.
        #expect(catalog.resolve("MD009") ==
            LintSelectorResolution(selector: "MD009", rules: [], status: .ambiguous))
        #expect(catalog.resolve("md009", profile: .markdownlint).status == .alias)
        #expect(catalog.resolve("No-Trailing-Spaces", profile: .markdownlint).status == .alias)
        #expect(catalog.resolve("MD999", profile: .markdownlint).status == .unknown)
        #expect(catalog.resolve("headings").rules == [increment])
        #expect(catalog.resolve("headings").status == .tag)
        #expect(catalog.resolve("markdownlint/MD999").status == .unknown)
    }

    @Test func equivalenceNeedsVerifiedFindings() {
        #expect(!LintEquivalence.unverified.isExecutableAlias)
        #expect(verified.isExecutableAlias)
        #expect(!LintEquivalence(optionParity: .differs, findingParity: .verified, fixParity: .verified).isExecutableAlias)
    }

    @Test func categoriesMapToPortableDiagnosticCategories() {
        #expect(LintCategory.accessibility.diagnosticCategory == .accessibility)
        #expect(LintCategory.whitespace.diagnosticCategory == .style)
        #expect(LintCategory(rawValue: "future").diagnosticCategory == .style)
    }

    /// Every built-in non-legacy rule must be a planned rule in the reference ledger.
    @Test func builtInRulesArePlannedInTheReferenceLedger() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Docs/Validation/L11/reference-ledger.json"))
        let ledger = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let planned = Set(try #require(ledger["rules"] as? [[String: Any]]).compactMap { $0["id"] as? String })
        #expect(planned.count == 168)
        for descriptor in LintRuleCatalog.builtIn.descriptors where !descriptor.id.isLegacy {
            #expect(planned.contains(descriptor.id.rawValue), "\(descriptor.id) is not in the ledger")
        }
    }
}

private extension LintOptionDescriptor {
    func withName(_ name: String) -> LintOptionDescriptor {
        LintOptionDescriptor(name: name, kind: kind, defaultValue: defaultValue, explanation: explanation)
    }
}

/// Templates whose English text equals every described default text.
func testMessages(for descriptor: LintRuleDescriptor) -> [LintMessageTemplate] {
    LintRuleCatalog.describedMessages(descriptor).map {
        LintMessageTemplate($0.key, english: $0.defaultText, german: "DE " + $0.defaultText)
    }
}
