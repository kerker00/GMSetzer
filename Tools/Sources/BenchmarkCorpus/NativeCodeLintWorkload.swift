import GMSetzer

/// A separate low-node-density candidate: a fixed mixed prefix plus opaque
/// fenced-code bytes. It never replaces the prose-heavy native partial control.
public enum NativeCodeLintWorkload {
    public static let name = "native-code-heavy-v1"
    public static let codeLine = "print(\"" + String(repeating: "x", count: 64) + "\")\n"

    public struct Input: Sendable {
        public let source: String
        public let mixedPrefixBytes: Int
        public let codePayloadBytes: Int
        public let codeLines: Int
    }

    public static func input(minimumBytes: Int) -> Input {
        precondition((100_000...5_000_000).contains(minimumBytes))
        let prefix = NativeLintWorkload.document(minimumBytes: 16_384)
        let opening = "```swift\n", closing = "```\n"
        let fixed = prefix.utf8.count + opening.utf8.count + closing.utf8.count
        let lineBytes = codeLine.utf8.count
        let lines = max(1, (minimumBytes - fixed + lineBytes - 1) / lineBytes)
        let payload = String(repeating: codeLine, count: lines)
        return Input(source: prefix + opening + payload + closing,
                     mixedPrefixBytes: prefix.utf8.count, codePayloadBytes: payload.utf8.count,
                     codeLines: lines)
    }
    public static func benchmarkName(size: String) -> String { "GMSetzer Lint native-all code-heavy " + size }

    /// Deterministic metadata shared by preflight and timing registration.
    /// Callers establish single-document, complete-report eligibility first.
    public static func inventoryRow(_ input: Input, document: Document, result: WorkspaceLintReport,
                                    configuration: LintConfiguration, size: String) -> [String: String] {
        precondition(result.documents.count == 1)
        let report = result.documents[0].report
        let digits = Array("0123456789abcdef".utf8)
        let hex = LintSnapshotIdentity(document.source).digest.flatMap { [digits[Int($0 >> 4)], digits[Int($0 & 15)]] }
        return ["name": benchmarkName(size: size), "size": size, "mode": "native-all-code-heavy",
            "corpus": name, "profile": NativeLintWorkload.name, "bytes": String(document.source.count),
            "inputSHA512": String(decoding: hex, as: UTF8.self), "configuration": configuration.identity,
            "findings": String(report.findings.count), "completeness": result.completeness.rawValue,
            "skippedRules": String(report.skippedRules.count), "directiveIssues": String(report.directiveIssues.count),
            "crossDocumentFindings": String(result.crossDocumentFindings.count), "codedIssues": String(result.codedIssues.count),
            "enabledRuleCount": String(configuration.effectiveRules(for: NativeLintWorkload.key).count),
            "workspaceDocuments": String(result.documents.count), "mixedPrefixBytes": String(input.mixedPrefixBytes),
            "codePayloadBytes": String(input.codePayloadBytes), "codeLines": String(input.codeLines)]
    }

}
