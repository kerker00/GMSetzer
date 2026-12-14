import GMSetzer
import Synchronization
import Testing

struct LargeSchemaProfileTests {
    private func object(_ members: [(String, LintValue)]) -> LintValue {
        .object(LintObject(members)!)
    }

    private func schema(_ members: [(String, LintValue)] = []) throws -> LintSchema {
        try #require(LintSchema.read(object(members)).schema)
    }

    @Test(arguments: [10_000, 10_001, 100_000, 100_001])
    func completeInstanceNodeCeilingsRequireExplicitSelection(nodes: Int) throws {
        let rule = try schema()
        let data = LintMetadataNode(.array(Array(repeating: .init(.null), count: nodes - 1)))
        let legacy = rule.validate(data)
        let standard = rule.validate(data, profile: .standard)
        let large = rule.validate(data, profile: .largeDocument)
        #expect(legacy.isValid == (nodes <= 10_000))
        #expect(standard.isComplete == legacy.isComplete && standard.stopReason == legacy.stopReason)
        #expect(large.isValid == (nodes <= 100_000))
        if nodes > 100_000 { #expect(large.stopReason == .limitExceeded) }
        #expect(LintContext().schemaValidationProfile == .standard)
    }

    @Test(arguments: [65_536, 65_537, 1_048_576, 1_048_577])
    func decodedByteCeilingsRequireExplicitSelection(bytes: Int) throws {
        let rule = try schema()
        let text = String(repeating: "é", count: bytes / 2) + (bytes % 2 == 0 ? "" : "x")
        let data = LintMetadataNode(.string(text))
        #expect(text.utf8.count == bytes)
        #expect(rule.validate(data).isValid == (bytes <= 65_536))
        let large = rule.validate(data, profile: .largeDocument)
        #expect(large.isValid == (bytes <= 1_048_576))
        if bytes > 1_048_576 { #expect(large.stopReason == .limitExceeded) }
    }

    @Test func legacyLimitsCannotImplicitlySelectTheLargeProfile() throws {
        var limits = LintDataLimits()
        limits.maximumBytes = .max; limits.maximumNodes = .max; limits.maximumChecks = .max
        let rule = try schema()
        let data = LintMetadataNode(.string(String(repeating: "x", count: 65_537)))
        #expect(rule.validate(data, profile: .largeDocument).isValid)
        #expect(rule.validate(data, limits: limits).stopReason == .limitExceeded)
        #expect(LintSchema.read(object([("enum", .array([.string(String(repeating: "x", count: 65_537))]))])).schema == nil)
    }

    @Test(arguments: [32, 33])
    func largeProfileRetainsTheDepthCeiling(depth: Int) throws {
        let rule = try schema()
        var data = LintMetadataNode(.null)
        for _ in 0..<depth { data = .init(.array([data])) }
        let result = rule.validate(data, profile: .largeDocument)
        #expect(result.isValid == (depth == 32))
        if depth > 32 { #expect(result.stopReason == .limitExceeded) }
    }

    @Test func largeProfileRetainsTheIssueCeiling() throws {
        let rule = try schema([("items", object([("type", .string("integer"))]))])
        let data = LintMetadataNode(.array(Array(repeating: .init(.string("wrong")), count: 1_001)))
        let result = rule.validate(data, profile: .largeDocument)
        #expect(!result.isComplete && !result.isValid && result.stopReason == .limitExceeded)
        #expect(result.issues.count == 1_000 && result.issues.allSatisfy { $0.code == .type })
    }

    @Test func largeProfileStillBoundsValidationWork() throws {
        let data = LintMetadataNode(.string(String(repeating: "a", count: 1_000_000)))
        #expect(try schema().validate(data, profile: .largeDocument).isValid)
        let rule = try schema([("glob", .string("*z"))])
        let result = rule.validate(data, profile: .largeDocument)
        #expect(!result.isComplete && !result.isValid && result.stopReason == .limitExceeded)
    }

    @Test func unselectedLargeDataStillRejectsInvalidProgrammaticValues() throws {
        let rule = try schema([("type", .string("object"))])
        let duplicate = LintMetadataNode(.object([
            .init(name: "same", node: .init(.null)), .init(name: "same", node: .init(.null)),
        ]))
        for (invalid, code) in [(LintMetadataNode(.number(.nan)), LintDataIssueCode.invalidSyntax),
                                (duplicate, LintDataIssueCode.duplicateKey)] {
            var values = Array(repeating: LintMetadataNode(.null), count: 12_000)
            values.append(invalid)
            let data = LintMetadataNode(.object([.init(name: "unselected", node: .init(.array(values)))]))
            let result = rule.validate(data, profile: .largeDocument)
            #expect(!result.isComplete && !result.isValid && result.stopReason == code)
        }
    }

    @Test func wholeInstanceEnumStillObservesLargeUnselectedData() throws {
        let rule = try schema([("enum", .array([object([])]))])
        let data = LintMetadataNode(.object([.init(name: "unselected", node:
            .init(.array(Array(repeating: .init(.null), count: 12_000))))]))
        let result = rule.validate(data, profile: .largeDocument)
        #expect(result.isComplete && !result.isValid)
        #expect(result.issues.map(\.code) == [.enumeration])
    }

    @Test func agreementsCompareCompleteLargeValues() throws {
        let rule = try schema([("agreements", .array([object([
            ("left", .array([.string("left")])), ("right", .array([.string("right")])),
        ])]))])
        let left = Array(repeating: LintMetadataNode(.null), count: 12_000)
        for changed in [false, true] {
            var right = left
            if changed { right[right.count - 1] = .init(.integer(1)) }
            let data = LintMetadataNode(.object([
                .init(name: "left", node: .init(.array(left))), .init(name: "right", node: .init(.array(right))),
            ]))
            let result = rule.validate(data, profile: .largeDocument)
            #expect(result.isComplete && result.isValid == !changed)
            #expect(result.issues.map(\.code) == (changed ? [.agreement] : []))
        }
    }

    @Test func cancellationStillInterruptsLargeInstanceTraversal() throws {
        let rule = try schema()
        let data = LintMetadataNode(.array(Array(repeating: .init(.null), count: 12_000)))
        let visits = Mutex(0)
        let result = rule.validate(data, profile: .largeDocument, isCancelled: {
            visits.withLock { $0 += 1; return $0 > 1_000 }
        })
        #expect(!result.isComplete && !result.isValid && result.stopReason == .cancelled)
    }
}
