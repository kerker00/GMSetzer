import Foundation
import Testing
@testable import SetzerToolsCore

@Suite struct HardeningRunnerTests {
    static let name = "GMSetzer m5-composed-v1 parse syntax-off 16 KiB (bytes: 16500, corpus: m5-composed-v1)"
    static let result = """
        ## Baseline 'Current_run'
        ### \(name)
        | Metric | p0 | p25 | p50 | p75 | p90 | p99 | p100 | Samples |
        | Malloc (bytes total) (M) * | 1 | 1 | 2 | 2 | 2 | 3 | 3 | 8 |
        | Malloc (total) (K) * | 1 | 1 | 4 | 4 | 5 | 5 | 5 | 8 |
        | Time (wall clock) (μs) * | 100 | 200 | 1234 | 1500 | 1600 | 1700 | 1800 | 8 |

        """

    @Test func metricsPreserveUnitsAndConvertTime() throws {
        let parsed = try BenchmarkRunners.Hardening.parseResult(Self.result, expected: Self.name)
        #expect(parsed["wall_ms_p50"]?.string == "1.234")
        #expect(parsed["metrics"]?["Malloc (total) (K) *"]?["p50_display"]?.string == "4")
    }

    @Test(arguments: [
        "child crashed",
        result + result,
        result.replacingOccurrences(of: name, with: "another case"),
        result.replacingOccurrences(of: "| 1234 |", with: "| NaN |"),
        result.replacingOccurrences(of: "| 4 | 4 |", with: "| 0 | 4 |"),
        result.replacingOccurrences(of: "| 8 |", with: "| 0 |"),
        result + result.components(separatedBy: "\n")[3],
        result.replacingOccurrences(of: "Malloc (bytes total)", with: "Malloc (total)"),
    ])
    func failedOrAmbiguousExportsAreNotSamples(text: String) {
        #expect(throws: (any Error).self) { try BenchmarkRunners.Hardening.parseResult(text, expected: Self.name) }
    }

    @Test(arguments: [name, name.replacingOccurrences(of: "GMSetzer", with: "cmark-gfm (C)")])
    func literalFilterDoesNotMatchOtherNames(name: String) throws {
        let pattern = try Regex(BenchmarkRunners.exactFilter(name))
        let base = name.components(separatedBy: " (bytes: ")[0]
        #expect(base.wholeMatch(of: pattern) != nil)
        #expect(base.replacingOccurrences(of: "16 KiB", with: "64 KiB").wholeMatch(of: pattern) == nil)
        #expect(name.wholeMatch(of: pattern) == nil)
    }

    @Test func incompleteListingIsRejected() {
        #expect(throws: (any Error).self) { try BenchmarkRunners.Hardening.caseNames(Self.name) }
    }

    @Test func timeoutIsBoundedAndLogsSurvive() throws {
        let directory = try TemporaryDirectory()
        let out = Paths.join(directory.path, "out"), err = Paths.join(directory.path, "err")
        let start = Date()
        let outcome = try ChildProcess.run(["sh", "-c", "echo started; sleep 30"], stdout: out, stderr: err, timeout: 0.5)
        #expect(outcome.timedOut)
        #expect(outcome.code != 0)
        #expect(Date().timeIntervalSince(start) < 10)
        #expect(try Files.text(out).trimmingCharacters(in: .whitespacesAndNewlines) == "started")
    }

    @Test func sharedOutputInterleavesBothStreams() throws {
        let directory = try TemporaryDirectory()
        let log = Paths.join(directory.path, "log")
        let outcome = try ChildProcess.run(["sh", "-c", "echo out; echo err >&2; exit 3"], stdout: log, stderr: log, timeout: 10)
        #expect(outcome == ChildProcess.Outcome(code: 3, timedOut: false))
        #expect(try Files.text(log) == "out\nerr\n")
    }
}

@Suite struct DecimalTextTests {
    @Test func thousandthIsExact() {
        #expect(DecimalText.thousandth("1234") == "1.234")
        #expect(DecimalText.thousandth("1200") == "1.2")
        #expect(DecimalText.thousandth("1000") == "1")
        #expect(DecimalText.thousandth("1.50") == "0.0015")
        #expect(DecimalText.thousandth("7") == "0.007")
    }

    @Test func classification() {
        #expect(DecimalText.isPositive("0.1"))
        #expect(!DecimalText.isPositive("0"))
        #expect(DecimalText.isZero("0.00"))
        #expect(!DecimalText.isNumber("NaN"))
        #expect(DecimalText.normalized("007.50") == "7.50")
    }
}

@Suite struct ParserComparisonTests {
    func canonical(_ text: String) throws -> [ParserComparison.Event] { try ParserComparison.canonicalHTML(Array(text.utf8)) }

    @Test func structuralWhitespaceAndVoidSpellingAreEquivalent() throws {
        #expect(try canonical("<ul>\n<li>x<br /></li>\n</ul>\n") == canonical("<ul><li>x<br></li></ul>"))
    }

    @Test func inlineWhitespaceAndAttributesRemainSignificant() throws {
        #expect(try canonical("<p>a <em>b</em></p>") != canonical("<p>a<em>b</em></p>"))
        #expect(try canonical(#"<a href="a">x</a>"#) != canonical(#"<a href="b">x</a>"#))
    }

    @Test func nestedListBoundaryFormattingDoesNotHideInlineSpacing() throws {
        #expect(try canonical("<ul><li><em>x</em>\n<ul><li>y</li></ul></li></ul>")
            == canonical("<ul><li><em>x</em><ul><li>y</li></ul></li></ul>"))
        #expect(try canonical("<ul><li><em>x</em> <em>y</em></li></ul>") != canonical("<ul><li><em>x</em><em>y</em></li></ul>"))
    }

    @Test func preformattedWhitespaceAndUnicodeArePreserved() throws {
        #expect(try canonical("<pre><code>x\n</code></pre>") != canonical("<pre><code>x</code></pre>"))
        #expect(try canonical("<p>\u{e9}</p>") != canonical("<p>e\u{301}</p>"))
    }

    @Test func referencesAreDecoded() throws {
        #expect(try canonical("<p>&amp;&#38;&#x26;</p>") == canonical("<p>&&&</p>"))
        #expect(try canonical(#"<a title="&quot;">x</a>"#) == canonical(#"<a title='"'>x</a>"#))
    }

    @Test func declarationsAndProcessingInstructions() throws {
        #expect(try canonical("<!DOCTYPE html><p>a<![CDATA[>&<]]>b<?php c ?></p>") == canonical("<p>ab</p>"))
        #expect(try canonical("<p>foo <!ELEMENT br EMPTY></p>") == [.start("p", []), .text("foo "), .comment("ELEMENT br EMPTY"), .end("p")])
    }

    @Test(arguments: [Array("<p>".utf8), Array("</p>".utf8), Array("<p><em>x</p>".utf8), [0xFF]])
    func invalidHTMLIsRejected(bytes: [UInt8]) {
        #expect(throws: (any Error).self) { try ParserComparison.canonicalHTML(bytes) }
    }

    @Test func integerAdapterMetricsAreValidated() throws {
        let raw = #"{"elapsed_ns": 1000, "iterations": 2, "observed": 42}"#
        #expect(try ParserComparison.metric(raw, expectedIterations: 2) == JSON.parse(raw))
    }

    @Test(arguments: [
        #"{"elapsed_ns": 0, "iterations": 1, "observed": 1}"#,
        #"{"elapsed_ns": true, "iterations": 1, "observed": 1}"#,
        #"{"elapsed_ns": 1.5, "iterations": 1, "observed": 1}"#,
        #"{"elapsed_ns": 100, "iterations": 2, "observed": 1}"#,
        #"{"elapsed_ns": 100, "iterations": 1, "observed": -1}"#,
        #"{"elapsed_ns": 100, "iterations": 1, "observed": 1, "extra": 2}"#,
    ])
    func invalidOrMismatchedAdapterMetricsAreRejected(raw: String) {
        #expect(throws: (any Error).self) { try ParserComparison.metric(raw, expectedIterations: 1) }
    }
}

@Suite struct ProgressiveMatrixTests {
    @Test func runnerCoversProbeSourcesAndIgnoresBuildArtifacts() throws {
        let directory = try TemporaryDirectory()
        let names: Set = ["Package.swift", "Sources/Example.swift", "Tools/ProgressiveHTMLProbe/Package.swift",
                          "Tools/ProgressiveHTMLProbe/Sources/Probe/main.swift",
                          "Tools/ProgressiveHTMLProbe/Sources/Probe/Added.swift",
                          "Tools/ProgressiveHTMLProbe/Support/allocator.c", ProgressiveMatrix.runnerSource]
        for name in names.union(["Tools/ProgressiveHTMLProbe/.build/Generated.swift"]) { try directory.write("", to: name) }
        #expect(Set(ProgressiveMatrix.measurementFiles(directory.path)) == names)
    }

    @Test func instrumentationMismatchFails() {
        #expect(throws: (any Error).self) {
            try ProgressiveMatrix.record(#"{"allocation_interposition": true}"#, allocator: nil)
        }
        #expect(throws: (any Error).self) {
            try ProgressiveMatrix.record(#"{"allocation_interposition": false}"#, allocator: "/test/allocator.so")
        }
        #expect(throws: (any Error).self) { try ProgressiveMatrix.record("{}", allocator: nil) }
        #expect(throws: Never.self) { try ProgressiveMatrix.record(#"{"allocation_interposition": false}"#, allocator: nil) }
    }

    @Test func runtimeMessagesKeepTextWithAddressesNormalised() {
        #expect(ProgressiveMatrix.normalizedMessage("other warning at 0xABC123\n") == "other warning at 0x<address>")
    }

    @Test(.enabled(if: Processes.which("git") != nil))
    func revisionAndDirtyStateFollowTheCheckout() throws {
        let directory = try TemporaryDirectory()
        let root = directory.path
        @discardableResult
        func git(_ arguments: String...) throws -> String {
            let output = try ChildProcess.capture(["git", "-C", root, "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null",
                                                   "-c", "user.name=Test", "-c", "user.email=test@example.invalid"] + arguments,
                                                  timeout: 60)
            return String(decoding: output.stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        func state(_ path: String = root) throws -> [String?] {
            let value = try ProgressiveMatrix.sourceRevision(path)
            return [value.revision, value.changed.map { "\($0)" }]
        }
        #expect(try state() == [nil, nil])
        try git("init", "--template=", "-q")
        try directory.write("// manifest", to: "Package.swift")
        try directory.write("enum Example {}", to: "Sources/Example.swift")
        try git("add", "Package.swift", "Sources")
        try git("commit", "-qm", "Initial test sources")
        let revision = try git("rev-parse", "HEAD")
        #expect(try state() == [revision, "false"])
        try directory.write("enum Extra {}", to: "Sources/Extra.swift")
        #expect(try state() == [revision, "true"])
        try Files.remove(Paths.join(root, "Sources/Extra.swift"))
        try directory.write("enum Changed {}", to: "Sources/Example.swift")
        try git("add", "Sources")
        #expect(try state() == [revision, "true"])
        try git("commit", "-qm", "Changed runtime")
        #expect(try state() == [try git("rev-parse", "HEAD"), "false"])
        let nested = Paths.join(root, "source-transfer")
        try Files.createDirectory(nested)
        #expect(try state(nested) == [nil, nil])
    }
}

@Suite struct ProbeRunnerTests {
    @Test func executedUnitsNeedCoverageEvidence() {
        let log = "INFO: Loaded 1 modules (42 inline 8-bit counters)\nstat::number_of_executed_units: 123456\n"
        #expect(FuzzCampaign.executedUnits(log) == 123456)
        #expect(FuzzCampaign.executedUnits("stat::number_of_executed_units: 5\n") == nil)
        #expect(FuzzCampaign.executedUnits("INFO: Loaded 1 modules (42 inline 8-bit counters)\n") == nil)
    }
}
