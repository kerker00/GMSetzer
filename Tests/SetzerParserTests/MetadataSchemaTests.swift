import GMSetzer
import Testing
@testable import SetzerAnalysis

struct MetadataSchemaTests {
    private func object(_ members: [(String, LintValue)]) -> LintValue { .object(LintObject(members)!) }
    private func read(_ source: String, limits: LintDataLimits = .init()) -> LintMetadataReadResult {
        LintMetadataReader.read(lintParser(["frontmatter"]).parse(source), limits: limits)
    }
    private func schema(_ members: [(String, LintValue)]) throws -> LintSchema {
        let result = LintSchema.read(object(members))
        #expect(result.issues.isEmpty)
        return try #require(result.schema)
    }

    @Test func typedYAMLHasExactDecodedValuesAndSourceLocations() throws {
        let source = "\u{FEFF}---\r\ntitle: \"Harbor \\u263A\" # comment\r\nmeta:\r\n  tags: [one, 'two']\r\n  count: 9007199254740993\r\n  enabled: false\r\nbody: |-\r\n  line one\r\n  line two\r\n---\r\n"
        let result = read(source)
        #expect(result.isPresent && result.issues.isEmpty)
        let data = try #require(result.metadata)
        let title = try #require(data.root.member(named: "title"))
        #expect(title.node.value == .string("Harbor ☺"))
        #expect(title.node.style == .doubleQuoted)
        #expect(Array(source.utf8)[title.node.range.lowerBound..<title.node.range.upperBound].elementsEqual("\"Harbor \\u263A\"".utf8))
        let meta = try #require(data.root.member(named: "meta")?.node)
        #expect(meta.member(named: "count")?.node.value == .integer(9_007_199_254_740_993))
        #expect(meta.member(named: "enabled")?.node.value == .boolean(false))
        #expect(data.root.member(named: "body")?.node.value == .string("line one\nline two"))
    }

    @Test func typedYAMLSeparatorTabsPreserveQuotedContentAndOriginalRanges() throws {
        let source = "---\r\nenabled:\tfalse\r\nnames:\r\n  -\t'Harbor\tBay'\r\n---\r\n"
        let result = read(source)
        #expect(result.issues.isEmpty)
        let root = try #require(result.metadata?.root)
        #expect(root.member(named: "enabled")?.node.value == .boolean(false))
        let list = try #require(root.member(named: "names")?.node)
        guard case .array(let items) = list.value else { Issue.record("Expected names array"); return }
        let item = try #require(items.first)
        #expect(item.value == .string("Harbor\tBay"))
        #expect(item.style == .singleQuoted)
        #expect(Array(source.utf8)[item.range.lowerBound..<item.range.upperBound].elementsEqual("'Harbor\tBay'".utf8))
    }

    @Test func typedTOMLSupportsDottedKeysSectionsAndCommentedArrays() throws {
        let result = read("+++\ntitle = 'Harbor'\na.b = -2\n[meta]\ntags = [\n \"one\", # first\n 'two',\n]\nvalue = 1.5\n+++\n")
        #expect(result.issues.isEmpty)
        let root = try #require(result.metadata?.root)
        #expect(root.member(named: "title")?.node.value == .string("Harbor"))
        #expect(root.member(named: "a")?.node.member(named: "b")?.node.value == .integer(-2))
        let meta = try #require(root.member(named: "meta")?.node)
        #expect(meta.member(named: "value")?.node.value == .number(1.5))
        if case .array(let array) = meta.member(named: "tags")?.node.value { #expect(array.map(\.value) == [.string("one"), .string("two")]) }
        else { Issue.record("Expected typed array") }
    }

    @Test func absentEmptyDuplicateAndUnicodeKeysAreDistinctStates() throws {
        #expect(!read("# H\n").isPresent)
        let empty = read("---\n---\n")
        #expect(empty.isPresent && empty.metadata?.root.value == .object([]))
        for source in ["---\na: 1\na: 2\n---\n", "---\nx: {a: 1, a: 2}\n---\n", "+++\na.b = 1\na.b = 2\n+++\n"] {
            let result = read(source)
            #expect(result.metadata == nil && result.issues.map(\.code) == [.duplicateKey])
            let issue = try #require(result.issues.first)
            #expect(issue.original!.lowerBound < issue.range!.lowerBound)
        }
        let unicode = try #require(read("---\n\"é\": one\n\"é\": two\n---\n").metadata)
        #expect(unicode.root.member(named: "é")?.node.value == .string("one"))
        #expect(unicode.root.member(named: "é")?.node.value == .string("two"))
        #expect(LintMetadataValue.string("é") != .string("é"))
        #expect(Set([LintMetadataValue.string("é"), .string("é")]).count == 2)
    }

    @Test(arguments: ["a: *ref", "a: &ref v", "a: !tag v", "a: @bad", "a: b: c", "a: 1e9999", "a: 0xFFFFFFFFFFFFFFFFFFFFFFFF", "a: >\n  one\n    indented", "a: - b", "a: [foo[bar]", "a: {<<: 1}", "@key: value"])
    func rejectedYAMLIsNeverAValidEmptyResult(body: String) {
        let result = read("---\n" + body + "\n---\n")
        #expect(result.isPresent && result.metadata == nil && !result.issues.isEmpty)
    }

    @Test(arguments: ["a = {b = 1}", "[[a]]\nb = 1", "a = 2026-12-06", "a = 0xff", "a = 1_000", "a = 01", "a = inf", "a = \"\"\"text\"\"\"", "[a]\nb = 1\n[a]\nc = 2", "a.b = 1\n[a]\nc = 2"])
    func rejectedTOMLDoesNotGuessStrings(body: String) {
        let result = read("+++\n" + body + "\n+++\n")
        #expect(result.metadata == nil && !result.issues.isEmpty)
    }

    @Test func metadataLimitsCancellationAndMalformedBytesStayExplicit() {
        let doc = lintParser(["frontmatter"]).parse("---\na: [1, 2]\n---\n")
        for limits in [withLimits(bytes: 3), withLimits(nodes: 1), withLimits(depth: 0)] {
            let result = LintMetadataReader.read(doc, limits: limits)
            #expect(result.metadata == nil && result.issues.first?.code == .limitExceeded)
        }
        #expect(LintMetadataReader.read(doc, isCancelled: { true }).issues.first?.code == .cancelled)
        for invalid: [UInt8] in [[0xFF], [0], [1], [127]] {
            let bytes = Array("---\na: ".utf8) + invalid + Array("\n---\n".utf8)
            let result = LintMetadataReader.read(lintParser(["frontmatter"]).parse(bytes: bytes))
            #expect(result.metadata == nil && result.issues.first?.code == .invalidSyntax)
        }
    }
    private func withLimits(bytes: Int = 65_536, nodes: Int = 10_000, depth: Int = 32, checks: Int = 100_000, findings: Int = 1_000) -> LintDataLimits {
        var limits = LintDataLimits(); limits.maximumBytes = bytes; limits.maximumNodes = nodes
        limits.maximumDepth = depth; limits.maximumChecks = checks; limits.maximumFindings = findings; return limits
    }

    @Test func schemaCompilerRejectsUnknownAndInvalidConstructs() {
        let invalid: [LintValue] = [
            .boolean(true), object([("$ref", .string("file:///schema"))]), object([("$schema", .string("other"))]),
            object([("type", .string("date"))]), object([("type", .array([]))]), object([("type", .array([.integer(1)]))]),
            object([("minimum", .number(.infinity))]), object([("minimum", .integer(3)), ("maximum", .integer(2))]),
            object([("minItems", .integer(-1))]), object([("minLength", .integer(4)), ("maxLength", .integer(3))]),
            object([("enum", .array([]))]), object([("glob", .string("[a-z]"))]), object([("glob", .string("a\\*"))]),
            object([("properties", .array([]))]), object([("additionalProperties", object([]))]),
            object([("agreements", .array([object([("left", .array([])), ("right", .array([.string("b")]))])]))])
        ]
        for definition in invalid {
            let result = LintSchema.read(definition)
            #expect(result.schema == nil && !result.issues.isEmpty, "\(definition)")
        }
        #expect(LintSchema.read(object([]), limits: withLimits(nodes: 0)).schema == nil)
    }

    @Test func schemaValidatesNestedRequiredTypesAndAdditionalKeys() throws {
        let tag = object([("type", .string("string"))])
        let title = object([("type", .string("string")), ("minLength", .integer(3))])
        let tags = object([("type", .string("array")), ("items", tag)])
        let properties = object([("title", title), ("tags", tags)])
        let rule = try schema([("type", .string("object")), ("required", .array([.string("title")])),
                               ("additionalProperties", .boolean(false)), ("properties", properties)])
        let root = try #require(read("---\ntags: [ok, 1]\nextra: true\n---\n").metadata?.root)
        let result = rule.validate(root)
        #expect(result.isComplete && !result.isValid)
        #expect(Set(result.issues.map(\.code)) == [.required, .additional, .type])
        #expect(result.issues.first(where: { $0.code == .type })?.path == ["tags", "1"])
        for issue in result.issues { #expect(LintMessages.text(for: issue.message, languageTag: "de") != issue.message.defaultText) }
    }

    @Test func numericBoundsAndEnumsKeepIntegerPrecision() throws {
        let exact = try schema([("minimum", .integer(9_007_199_254_740_993))])
        #expect(exact.validate(.init(.integer(9_007_199_254_740_993))).isValid)
        #expect(exact.validate(.init(.integer(9_007_199_254_740_992))).issues.map(\.code) == [.range])
        #expect(exact.validate(.init(.number(9_007_199_254_740_992))).issues.map(\.code) == [.range])
        let fractional = try schema([("maximum", .number(-0.5))])
        #expect(fractional.validate(.init(.integer(-1))).isValid)
        #expect(!fractional.validate(.init(.integer(0))).isValid)
        let enumeration = try schema([("enum", .array([.integer(1), .string("é"), object([("a", .integer(1)), ("b", .integer(2))])]))])
        #expect(enumeration.validate(.init(.number(1))).isValid)
        #expect(!enumeration.validate(.init(.boolean(true))).isValid)
        #expect(!enumeration.validate(.init(.string("é"))).isValid)
        let reversed = LintMetadataNode(.object([.init(name: "b", node: .init(.integer(2))), .init(name: "a", node: .init(.integer(1)))]))
        #expect(enumeration.validate(reversed).isValid)
    }

    @Test func patternsAndCountsHaveDefinedUnicodeAndArraySemantics() throws {
        let one = try schema([("type", .string("string")), ("minLength", .integer(1)), ("maxLength", .integer(1)), ("glob", .string("?"))])
        for text in ["👨‍👩‍👧‍👦", "é", "日"] { #expect(one.validate(.init(.string(text))).isValid) }
        #expect(!one.validate(.init(.string("ab"))).isValid)
        let glob = try schema([("glob", .string("a*b?"))])
        #expect(glob.validate(.init(.string("axb日"))).isValid)
        #expect(!glob.validate(.init(.string("axb"))).isValid)
        let literal = try schema([("literal", .string("é"))])
        #expect(!literal.validate(.init(.string("é"))).isValid)
        let array = try schema([("minItems", .integer(1)), ("maxItems", .integer(2))])
        #expect(!array.validate(.init(.array([]))).isValid)
        #expect(array.validate(.init(.array([.init(.null)]))).isValid)
    }

    @Test func agreementsUseLiteralPathsAndSemanticValues() throws {
        let rule = try schema([("agreements", .array([object([("left", .array([.string("a.b")])), ("right", .array([.string("tags"), .string("0")]))])]))])
        let good = try #require(read("---\na.b: 1\ntags: [1.0]\n---\n").metadata?.root)
        #expect(rule.validate(good).isValid)
        let bad = try #require(read("---\na.b: 1\ntags: [2]\n---\n").metadata?.root)
        #expect(rule.validate(bad).issues.map(\.code) == [.agreement])
    }

    @Test func schemaBudgetAndInvalidProgrammaticValuesNeverPass() throws {
        let rule = try schema([("type", .string("string"))])
        #expect(rule.validate(.init(.string("ok")), isCancelled: { true }).stopReason == .cancelled)
        for limits in [withLimits(checks: 0), withLimits(bytes: 0), withLimits(nodes: 0)] {
            let result = rule.validate(.init(.string("ok")), limits: limits)
            #expect(!result.isComplete && !result.isValid && result.stopReason == .limitExceeded)
        }
        let capped = rule.validate(.init(.integer(1)), limits: withLimits(findings: 0))
        #expect(capped.issues.isEmpty && !capped.isValid && capped.stopReason == .limitExceeded)
        #expect(rule.validate(.init(.number(.nan))).stopReason == .invalidSyntax)
        let duplicate = LintMetadataNode(.object([.init(name: "a", node: .init(.null)), .init(name: "a", node: .init(.null))]))
        #expect(rule.validate(duplicate).stopReason == .duplicateKey)
    }

    @Test func proposalsPreserveCommentsBOMAndEOLAndRejectStaleBytes() throws {
        for eol in ["\n", "\r\n", "\r"] {
            let source = "\u{FEFF}---" + eol + "title: old # keep" + eol + "---" + eol
            let report = try lintRecommended(source, rule: .frontmatterTitle, extensions: ["frontmatter"], expectedTitle: "Harbor")
            let fix = try #require(report.findings.first?.fixes.first)
            #expect(fix.safety == .reviewRequired)
            let changed = try fix.fix.applying(to: report.source)
            let expected = "\u{FEFF}---" + eol + "title: \"Harbor\" # keep" + eol + "---" + eol
            #expect(changed == Array(expected.utf8))
            #expect(read(expected).metadata?.root.member(named: "title")?.node.value == .string("Harbor"))
            var stale = report.source; stale[fix.fix.edits[0].range.lowerBound] = 88
            #expect(throws: (any Error).self) { try fix.fix.applying(to: stale) }
        }
        let clock = try lintRecommended("---\nupdated: old\n---\n", rule: .frontmatterTimestamp, extensions: ["frontmatter"], expectedTimestamp: "2026-12-06T12:00:00Z")
        #expect(clock.findings.first?.fixes.first?.consent == [.clockEdit])
        let casing = try lintRecommended("---\ntitle: harbor\n---\n", rule: .frontmatterTitle, extensions: ["frontmatter"], expectedTitle: "Harbor")
        #expect(casing.findings.first?.fixes.first?.consent == [.caseChange])
    }

    @Test func missingFieldsGetOnlyExplicitDefaultsAndNoInventedContainers() throws {
        let defaults = LintValue.array([object([("field", .string("title")), ("value", .string("Harbor"))])])
        for source in ["# H\n", "\u{FEFF}# H\r\n", "---\ntitle:\n---\n", "---\nother: 1 # keep\n---\n"] {
            let plain = try lintRecommended(source, rule: .frontmatterRequiredFields, extensions: ["frontmatter"])
            #expect(plain.findings.count == 1 && plain.findings[0].fixes.isEmpty)
            let report = try lintRecommended(source, rule: .frontmatterRequiredFields, options: LintObject([("defaults", defaults)])!, extensions: ["frontmatter"])
            let fix = try #require(report.findings.first?.fixes.first)
            let changed = try fix.fix.applying(to: report.source)
            #expect(LintMetadataReader.read(lintParser(["frontmatter"]).parse(bytes: changed)).metadata?.root.member(named: "title")?.node.value == .string("Harbor"))
            #expect(try lintRecommended(String(decoding: changed, as: UTF8.self), rule: .frontmatterRequiredFields, extensions: ["frontmatter"]).findings.isEmpty)
        }
        let nested = try lintRecommended("---\nmeta: {}\n---\n", rule: .frontmatterTitle, options: LintObject([("key", .string("/meta/title"))])!, extensions: ["frontmatter"], expectedTitle: "Harbor")
        #expect(nested.findings.count == 1 && nested.findings[0].fixes.isEmpty)
    }

    @Test func aliasAndCollectionProposalsPreserveTypedValues() throws {
        let alias = try lintRecommended("---\naliases: [Old, Other]\n---\n", rule: .frontmatterTitleAlias, extensions: ["frontmatter"], expectedTitle: "Harbor")
        let changed = try #require(alias.findings.first?.fixes.first).fix.applying(to: alias.source)
        let root = try #require(LintMetadataReader.read(lintParser(["frontmatter"]).parse(bytes: changed)).metadata?.root)
        if case .array(let values) = root.member(named: "aliases")?.node.value { #expect(values.map(\.value) == [.string("Old"), .string("Other"), .string("Harbor")]) }
        else { Issue.record("Expected retained aliases") }
        for (source, style) in [("---\na: [one, 2]\n---\n", "block"), ("---\na:\n  - one\n  - 2\n---\n", "flow")] {
            let report = try lintRecommended(source, rule: .frontmatterArrayStyle, options: LintObject([("style", .string(style))])!, extensions: ["frontmatter"])
            let fix = try #require(report.findings.first?.fixes.first)
            let changed = try fix.fix.applying(to: report.source)
            let updated = LintMetadataReader.read(lintParser(["frontmatter"]).parse(bytes: changed))
            #expect(updated.issues.isEmpty, "\(String(decoding: changed, as: UTF8.self))")
            #expect(MetadataSemantics.fingerprint(updated.metadata!.root.value) == MetadataSemantics.fingerprint(read(source).metadata!.root.value))
        }
    }

    @Test func sourceSensitiveProposalsStayConservative() throws {
        for (source, rule, options) in [
            ("---\ntitle: |\n  old\n---\n", LintRuleID.frontmatterTitle, LintObject.empty),
            ("---\naliases: [old, # keep\n other]\n---\n", .frontmatterTitleAlias, .empty),
            ("---\na:\n  - one # keep\n  - two\n---\n", .frontmatterArrayStyle, LintObject([("style", .string("flow"))])!),
        ] {
            let report = try lintRecommended(source, rule: rule, options: options, extensions: ["frontmatter"], expectedTitle: "Harbor")
            #expect(report.findings.allSatisfy { $0.fixes.isEmpty })
        }
        let tooLong = try lintRecommended("---\ntitle: old\n---\n", rule: .frontmatterTitle, extensions: ["frontmatter"], expectedTitle: String(repeating: "a", count: 4097))
        #expect(tooLong.findings.count == 1 && tooLong.findings[0].fixes.isEmpty)
    }

    @Test func expandedDuplicateKeyGrammarKeepsLegacyProposalsSeparate() throws {
        for source in ["---\nx: {a: 1, a: 2}\n---\n", "---\nx:\n  - a: 1\n    a: 2\n---\n"] {
            let report = try lintRecommended(source, rule: .frontmatterDuplicateKey, extensions: ["frontmatter"])
            #expect(report.completeness == .complete && report.findings.count == 1)
            #expect(report.findings[0].fixes.isEmpty && report.findings[0].diagnostic.related.count == 1)
        }
        let valid = try lintRecommended("---\nx: [{a: 1}, {a: 2}]\n---\n", rule: .frontmatterDuplicateKey, extensions: ["frontmatter"])
        #expect(valid.completeness == .complete && valid.findings.isEmpty)
    }

    @Test func rulesRequireExplicitGrammarAndHostFacts() throws {
        for rule in RecommendedRule.frontmatter.map({ $0.descriptor.id }) {
            let report = try lintRecommended("# H\n", rule: rule)
            #expect(report.completeness == .incompleteContext && report.findings.isEmpty)
            let foreign = try lintRecommended("---\na: 1\n---\n", rule: rule, extensions: ["frontmatter", "mdx"],
                                               expectedTitle: "H", expectedTimestamp: "today", schema: try schema([]))
            #expect(foreign.completeness == .incompleteContext && foreign.findings.isEmpty)
        }
    }

    @Test func arbitraryMetadataBytesKeepDeterministicRangedOutcomes() throws {
        let rules: [LintRuleID] = [.frontmatterDuplicateArrayValue, .frontmatterRequiredFields, .frontmatterKeyOrder]
        var seed: UInt64 = 0xC0FFEE
        for _ in 0..<120 {
            seed = seed &* 6364136223846793005 &+ 1
            let count = Int(seed % 64)
            let body = (0..<count).map { _ -> UInt8 in seed = seed &* 6364136223846793005 &+ 1; return UInt8(truncatingIfNeeded: seed >> 32) }
            let bytes = Array("---\nvalue: ".utf8) + body + Array("\n---\n".utf8)
            let document = lintParser(["frontmatter"]).parse(bytes: bytes)
            let first = LintMetadataReader.read(document), second = LintMetadataReader.read(document)
            #expect(first.metadata == second.metadata && first.issues == second.issues)
            for issue in first.issues {
                if let range = issue.range { #expect(range.lowerBound >= 0 && range.upperBound <= bytes.count) }
            }
            let layer = LintConfigurationLayer(origin: "fuzz", assignments: rules.map { .init(selector: $0.rawValue, setting: .init(enabled: true)) })
            let config = LintConfigurationCompiler.compile([layer]).configuration
            var context = LintContext(); context.extensions = ["frontmatter"]
            let report = try LintAnalyzer.analyze(document, context: context, configuration: config)
            for finding in report.findings { try finding.diagnostic.validate(in: bytes) }
        }
    }

    @Test func combiningMarksDoNotAbsorbPointerOrTagSyntaxBytes() throws {
        let name = "\u{301}name", selector = "/" + name
        #expect(try NativeMetadataView.path(selector) == [name])
        #expect(try NativeMetadataView.path("/meta/" + name) == ["meta", name])
        #expect(try NativeMetadataView.path("/a~1\u{301}b") == ["a/\u{301}b"])
        #expect(try NativeMetadataView.path(LintDataIssue.pointer([name, "a~\u{301}/b"])) == [name, "a~\u{301}/b"])
        let source = "---\n\"" + name + "\": Harbor\n---\n"
        let required = try lintRecommended(source, rule: .frontmatterRequiredFields,
            options: LintObject([("fields", .array([.string(selector)]))])!, extensions: ["frontmatter"])
        #expect(required.findings.isEmpty && required.completeness == .complete)
        let tag = try lintRecommended("---\ntags: \"#\u{301}tag\"\n---\n", rule: .frontmatterTagFormat, extensions: ["frontmatter"])
        #expect(tag.findings.count == 1)
        let changed = try #require(tag.findings.first?.fixes.first).fix.applying(to: tag.source)
        let root = try #require(LintMetadataReader.read(lintParser(["frontmatter"]).parse(bytes: changed)).metadata?.root)
        #expect(root.member(named: "tags")?.node.value == .string("\u{301}tag"))
    }
}
