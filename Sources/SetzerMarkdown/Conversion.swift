public import SetzerSyntax

/// Loss handling shared by HTML import and Markdown writing.
public enum ConversionMode: Sendable, Hashable {
    /// Refuse any unsupported semantics, including removed unsafe content.
    case strict
    /// Permit documented fallbacks, retaining all loss counts in the report.
    case bestEffort
}

/// Completion is independent of diagnostic storage truncation.
public enum ConversionStatus: Sendable, Hashable {
    /// Complete within the declared semantic contract.
    case complete
    /// Complete using explicitly permitted, reported losses.
    case completeWithLoss
    /// Unsupported semantics, invalid options or unverified output.
    case refused
    /// A size, nesting or cooperative work bound stopped conversion.
    case limited
    /// The caller's cancellation callback stopped conversion.
    case cancelled
}

/// A located conversion decision. Codes, rather than messages, identify findings.
public struct ConversionDiagnostic: Sendable, Hashable {
    /// Stage that made the decision; composition preserves this value.
    public enum Stage: Sendable, Hashable {
        /// HTML bytes to generated semantic tree.
        case htmlReader
        /// Validated tree to verified Markdown.
        case markdownWriter
    }
    /// Effect on the input's semantic model.
    public enum Action: Sendable, Hashable {
        /// Spelling or caller-requested mapping within the declared model.
        case normalized
        /// Unsupported structure reduced under an explicit loss policy.
        case simplified
        /// Unsupported or unsafe content removed.
        case omitted
        /// A conversion decision cannot be accepted under this policy.
        case refused
    }
    /// Severity independent of the caller's presentation language.
    public enum Severity: Sendable, Hashable {
        /// A semantic-preserving normalization.
        case information
        /// A permitted semantic loss.
        case warning
        /// A refused or incomplete conversion.
        case error
    }
    /// Stable machine-readable finding identifier.
    public let code: String
    /// Pipeline stage that recorded this finding.
    public let stage: Stage
    /// Decision made under the selected loss policy.
    public let action: Action
    /// Presentation-independent finding severity.
    public let severity: Severity
    /// Explanatory English text, not a stable identifier.
    public let message: String
    /// Node in this stage's input tree, when one exists.
    public let node: Int?
    /// Bytes in this stage's original input; nil for generated content.
    public let range: SourceRange?
}

/// Bounded diagnostics with uncapped totals and explicit storage completeness.
public struct ConversionReport: Sendable, Hashable {
    /// Retained findings in deterministic stage/source order.
    public internal(set) var diagnostics: [ConversionDiagnostic] = []
    /// All findings, including entries omitted by the storage cap.
    public internal(set) var diagnosticCount: Int = 0
    /// Loss findings, not a count of distinct affected nodes.
    public internal(set) var lossCount: Int = 0
    /// Whether storage retained every recorded finding.
    public var diagnosticsComplete: Bool { diagnosticCount == diagnostics.count }
    internal init() {}
}

/// Portable size/work limits. Callback execution is a caller trust boundary.
public struct ConversionLimits: Sendable, Hashable {
    /// Original input and aggregate writer string-payload cap.
    public var maximumInputBytes: Int
    /// Emitted Markdown or decoded imported string-payload cap.
    public var maximumOutputBytes: Int
    /// Maximum input/imported nodes, including the root.
    public var maximumNodes: Int
    /// Per-stage nesting limit, valid in 1...256.
    public var maximumDepth: Int
    /// Cooperative work counter cap; not a wall-clock deadline.
    public var maximumWork: Int
    /// Maximum retained findings; aggregate counters remain uncapped.
    public var maximumDiagnostics: Int
    /// Invalid values produce a refused result rather than a precondition trap.
    public init(maximumInputBytes: Int = 8_000_000, maximumOutputBytes: Int = 16_000_000,
                maximumNodes: Int = 200_000, maximumDepth: Int = 128,
                maximumWork: Int = 64_000_000, maximumDiagnostics: Int = 256) {
        self.maximumInputBytes = maximumInputBytes; self.maximumOutputBytes = maximumOutputBytes
        self.maximumNodes = maximumNodes; self.maximumDepth = maximumDepth
        self.maximumWork = maximumWork; self.maximumDiagnostics = maximumDiagnostics
    }
    internal var valid: Bool {
        maximumInputBytes >= 0 && maximumOutputBytes >= 0 && maximumNodes > 0 &&
        (1...256).contains(maximumDepth) && maximumWork > 0 && maximumDiagnostics >= 0
    }
}

/// A refused/limited/cancelled operation has no usable Markdown buffer.
public struct MarkdownWriteResult: Sendable {
    /// Complete verified Markdown, or nil on refusal/limit/cancellation.
    public let markdown: String?
    /// Completion and loss state of the operation.
    public let status: ConversionStatus
    /// Stage-aware findings and aggregate counts.
    public let report: ConversionReport
}

internal enum ConversionStop: Error { case refused, limited, cancelled }

internal struct ConversionControl {
    let mode: ConversionMode
    let limits: ConversionLimits
    let stage: ConversionDiagnostic.Stage
    let cancellation: @Sendable () -> Bool
    var report = ConversionReport()
    var work = 0

    mutating func tick(_ cost: Int = 1) throws {
        if cancellation() { throw ConversionStop.cancelled }
        guard cost >= 0, cost <= limits.maximumWork - work else { throw ConversionStop.limited }
        work += cost
    }

    mutating func note(_ code: String, _ message: String,
                       action: ConversionDiagnostic.Action = .normalized,
                       node: Int? = nil, range: SourceRange? = nil) throws {
        let loss = action == .simplified || action == .omitted
        let refuse = action == .refused || (loss && mode == .strict)
        report.diagnosticCount += 1
        if loss { report.lossCount += 1 }
        if report.diagnostics.count < limits.maximumDiagnostics {
            report.diagnostics.append(ConversionDiagnostic(code: code, stage: stage,
                action: refuse ? .refused : action,
                severity: refuse ? .error : loss ? .warning : .information,
                message: message, node: node, range: range))
        }
        if refuse { throw ConversionStop.refused }
    }

    mutating func terminal(_ error: any Error) -> ConversionStatus {
        let status: ConversionStatus
        switch error {
        case ConversionStop.cancelled: status = .cancelled
        case ConversionStop.limited: status = .limited
        default: status = .refused
        }
        report.diagnosticCount += 1
        if report.diagnostics.count < limits.maximumDiagnostics {
            report.diagnostics.append(ConversionDiagnostic(code: "conversion.\(status)", stage: stage,
                action: .refused, severity: .error, message: "Conversion did not complete: \(status).",
                node: nil, range: nil))
        }
        return status
    }

    var status: ConversionStatus { report.lossCount == 0 ? .complete : .completeWithLoss }
}

/// Source-free construction for importers. Empty ranges mean no original
/// Markdown provenance; HTML/page coordinates must remain separate metadata.
/// Existing source-backed DocumentBuilder contracts remain unchanged.
public struct GeneratedDocumentBuilder: Sendable {
    private var builder = DocumentBuilder(source: [])
    /// Start a source-free document with root index zero.
    public init() {}
    /// Append semantic content to root zero or an earlier parent. Validation
    /// at build checks the same payload/topology rules as parsed documents.
    @discardableResult
    public mutating func append(_ data: NodeData, to parent: Int = 0,
                                fallbackLiteral: String? = nil) throws -> Int {
        try builder.append(data, range: SourceRange(0, 0), fallbackLiteral: fallbackLiteral, to: parent)
    }
    /// Return a validated, immutable source-free document.
    public func build() throws -> Document { try builder.build() }
}
