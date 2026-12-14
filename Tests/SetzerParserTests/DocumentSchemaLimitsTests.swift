import GMSetzer
import Testing

struct DocumentSchemaLimitsTests {
    private func schema(_ members: [(String, LintValue)] = []) throws -> LintSchema {
        try #require(LintSchema.read(.object(LintObject(members)!)).schema)
    }

    private func report(_ source: String, schema: LintSchema) throws -> LintReport {
        try lintRecommended(source, rule: .documentSchema, extensions: ["frontmatter"], schema: schema)
    }

    // Independently supplied typed data is the oracle for the rule's derived
    // instance; a permissive schema still validates the entire input envelope.
    private func instance(_ titles: [String]) -> LintMetadataNode {
        let range = SourceRange(0, 0)
        let headings: [LintMetadataNode] = titles.map { title in
            .init(.object([
                .init(name: "level", range: range, node: .init(.integer(1), range: range)),
                .init(name: "text", range: range, node: .init(.string(title), range: range)),
            ]), range: range)
        }
        return .init(.object([
            .init(name: "headings", range: range, node: .init(.array(headings), range: range)),
        ]), range: range)
    }

    @Test(arguments: [3332, 3333])
    func headingNodeBoundaryMatchesStrictPublicValidation(count: Int) throws {
        for rule in [try schema(), try schema([("type", .string("object"))])] {
            let reference = rule.validate(instance(Array(repeating: "H", count: count)))
            let result = try report(String(repeating: "# H\n", count: count), schema: rule)
            #expect(reference.isComplete == (count == 3332))
            #expect(result.findings.isEmpty)
            #expect((result.completeness == .complete) == reference.isComplete)
            #expect(result.skippedRules.isEmpty == reference.isComplete)
            if !reference.isComplete {
                #expect(reference.stopReason == .limitExceeded)
                #expect(result.skippedRules.contains { $0.rule == .documentSchema && $0.reason == .unsupportedSyntax })
            }
        }
    }

    @Test(arguments: [1, 3333])
    func fiveMegabyteSourceStillUsesTheDerivedInstanceAllowance(headings: Int) throws {
        let rule = try schema([("type", .string("object"))])
        let prefix = String(repeating: "# H\n", count: headings) + "\n"
        let source = prefix + String(repeating: "p", count: 5_000_000 - prefix.utf8.count - 1) + "\n"
        #expect(source.utf8.count == 5_000_000)
        let reference = rule.validate(instance(Array(repeating: "H", count: headings)))
        let result = try report(source, schema: rule)
        #expect(reference.isComplete == (headings == 1))
        #expect((result.completeness == .complete) == reference.isComplete)
        #expect(result.findings.isEmpty)
        #expect(result.skippedRules.isEmpty == reference.isComplete)
        if !reference.isComplete {
            #expect(reference.stopReason == .limitExceeded)
            #expect(result.skippedRules.contains { $0.rule == .documentSchema && $0.reason == .unsupportedSyntax })
        }
    }

    @Test func metadataStillConsumesTheSharedNodeAllowance() throws {
        // 9,998 heading/root nodes fit alone. A metadata object with two
        // scalar values takes the unchanged whole-instance total to 10,001.
        let headings = String(repeating: "# H\n", count: 3332)
        let rule = try schema()
        let fits = try report("---\na: 1\n---\n" + headings, schema: rule)
        let exceeds = try report("---\na: 1\nb: 2\n---\n" + headings, schema: rule)
        #expect(fits.completeness == .complete && fits.findings.isEmpty)
        #expect(exceeds.completeness == .incompleteContext && exceeds.findings.isEmpty)
        #expect(exceeds.skippedRules.contains { $0.rule == .documentSchema && $0.reason == .unsupportedSyntax })
    }

    @Test(arguments: [33_332, 33_333])
    func explicitLargeProfileMatchesTheIndependentHeadingNodeBoundary(count: Int) throws {
        let rule = try schema()
        let reference = rule.validate(instance(Array(repeating: "H", count: count)), profile: .largeDocument)
        let result = try lintRecommended(String(repeating: "# H\n", count: count), rule: .documentSchema,
            extensions: ["frontmatter"], schema: rule, schemaValidationProfile: .largeDocument)
        #expect(reference.isValid == (count == 33_332))
        #expect((result.completeness == .complete) == reference.isComplete)
        #expect(result.findings.isEmpty && result.skippedRules.isEmpty == reference.isComplete)
    }

    @Test func largeProfileStillChargesMetadataToTheSharedNodeAllowance() throws {
        let headings = String(repeating: "# H\n", count: 33_332)
        let rule = try schema()
        for fields in ["a: 1", "a: 1\nb: 2"] {
            let result = try lintRecommended("---\n" + fields + "\n---\n" + headings,
                rule: .documentSchema, extensions: ["frontmatter"], schema: rule,
                schemaValidationProfile: .largeDocument)
            #expect((result.completeness == .complete) == (fields == "a: 1"))
            #expect(result.findings.isEmpty)
        }
    }

    @Test(arguments: ["", "x"])
    func largeProfileSharesTheDecodedTitleByteAllowance(extra: String) throws {
        let title = String(repeating: "é", count: 524_279) + "x" + extra
        let rule = try schema()
        let reference = rule.validate(instance([title]), profile: .largeDocument)
        let result = try lintRecommended("# " + title + "\n", rule: .documentSchema,
            extensions: ["frontmatter"], schema: rule, schemaValidationProfile: .largeDocument)
        #expect(reference.isValid == extra.isEmpty)
        #expect((result.completeness == .complete) == reference.isComplete)
        #expect(result.findings.isEmpty && result.skippedRules.isEmpty == reference.isComplete)
    }

    @Test func largeSchemaProfileDoesNotRelaxMetadataReading() throws {
        let result = try lintRecommended("---\na: " + String(repeating: "x", count: 65_537) + "\n---\n# H\n",
            rule: .documentSchema, extensions: ["frontmatter"], schema: try schema(),
            schemaValidationProfile: .largeDocument)
        #expect(result.completeness == .incompleteContext && result.findings.isEmpty)
        #expect(result.skippedRules.contains { $0.rule == .documentSchema && $0.reason == .unsupportedSyntax })
    }

    @Test func decodedUTF8ByteBoundaryRemainsIndependentOfHeadingCount() throws {
        let rule = try schema()
        // "headings", "level" and "text" consume 17 bytes. The UTF-8 title
        // fits exactly; one further ASCII byte exceeds the 65,536-byte cap.
        let title = String(repeating: "é", count: 32_759) + "x"
        for extra in ["", "x"] {
            let text = title + extra
            let reference = rule.validate(instance([text]))
            let result = try report("# " + text + "\n", schema: rule)
            #expect(reference.isComplete == extra.isEmpty)
            #expect((result.completeness == .complete) == reference.isComplete)
            #expect(result.findings.isEmpty)
            if !extra.isEmpty { #expect(reference.stopReason == .limitExceeded) }
        }
    }

    @Test func wholeInstanceEnumStillObservesUnselectedHeadings() throws {
        let expected = LintValue.object(LintObject([("headings", .array([
            .object(LintObject([("level", .integer(1)), ("text", .string("H"))])!),
        ]))])!)
        let rule = try schema([("enum", .array([expected]))])
        let valid = try report("# H\n", schema: rule)
        let changed = try report("# Other\n", schema: rule)
        #expect(valid.completeness == .complete && valid.findings.isEmpty)
        #expect(changed.completeness == .complete && changed.findings.count == 1)
        #expect(changed.findings.first?.diagnostic.message.key == "gmsetzer.lint.data.enum")
        #expect(changed.findings.first?.fixes.isEmpty == true)
    }

    @Test func allTitlesShareTheByteAllowanceIncludingEmptyFinalTitles() throws {
        let rule = try schema()
        let first = String(repeating: "a", count: 32_755)
        let second = String(repeating: "é", count: 16_377) + "b"
        for extra in ["", "x"] {
            let reference = rule.validate(instance([first, second + extra]))
            let result = try report("# " + first + "\n\n# " + second + extra + "\n", schema: rule)
            #expect(reference.isComplete == extra.isEmpty)
            #expect((result.completeness == .complete) == reference.isComplete)
            #expect(result.findings.isEmpty)
        }
        let title = String(repeating: "x", count: 65_510)
        let reference = rule.validate(instance([title, ""]))
        let result = try report("# " + title + "\n\n# <b></b>\n", schema: rule)
        #expect(reference.isValid && result.completeness == .complete && result.findings.isEmpty)
    }

    @Test func metadataBytesStillConsumeTheFullInstanceAllowance() throws {
        let rule = try schema()
        // Root member names (16), heading keys (9), metadata key/value (2).
        let title = String(repeating: "x", count: 65_509)
        for extra in ["", "x"] {
            let result = try report("---\na: b\n---\n\n# " + title + extra + "\n", schema: rule)
            #expect((result.completeness == .complete) == extra.isEmpty)
            #expect(result.findings.isEmpty)
            #expect(result.skippedRules.isEmpty == extra.isEmpty)
        }
    }

    @Test func largeSourceSpellingDoesNotReplaceTheDecodedByteLimit() throws {
        let rule = try schema()
        for title in [String(repeating: "&amp;", count: 20_000),
                      "<span title=\"" + String(repeating: "x", count: 100_000) + "\">ok</span>"] {
            #expect(title.utf8.count > 65_536)
            let result = try report("# " + title + "\n", schema: rule)
            #expect(result.completeness == .complete && result.findings.isEmpty && result.skippedRules.isEmpty)
        }
    }
}
