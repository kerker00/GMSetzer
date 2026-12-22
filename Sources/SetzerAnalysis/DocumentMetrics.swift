public import SetzerSyntax

/// Metrics of one explicit projection, not of its Markdown source spelling.
public struct DocumentMetrics: Sendable {
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
    public let textPolicy: DocumentTextPolicy
    /// Existing native metric word policy: letters/numbers/marks/underscore,
    /// with straight/curly apostrophes retained between word scalars.
    public let countingPolicy = "gmsetzer.metric-words.v1"
    /// Word count under the named native metric policy.
    public let words: Int
    /// Replacement-decoded scalar count of the projected text, including separators.
    public let unicodeScalars: Int
    /// Swift grapheme-cluster count of projected text; distinct from source bytes/scalars.
    public let graphemeClusters: Int
    /// Native punctuation/decimal-aware sentence estimate.
    public let sentences: Int
    /// Estimated seconds at the explicit caller-supplied rate; not measured reading time.
    public let readingSecondsEstimate: Double
    /// Positive reading-rate input used for the estimate.
    public let wordsPerMinute: Int

    /// Reuses native lint word/sentence counting without changing lint defaults.
    /// Pass a prose projection for prose metrics; inclusion is always explicit.
    public static func measure(_ projection: DocumentTextProjection, wordsPerMinute: Int = 200,
                               control: DocumentServiceControl = .init()) -> DocumentServiceResult<Self> {
        var budget: DocumentServiceBudget
        do { budget = try .init(control, sourceBytes: projection.source.byteCount) }
        catch let issue as DocumentServiceIssue {
            return .init(value: nil, status: issue.status, issues: [issue], progress: .init(visitedNodes: 0, producedEntries: 0, work: 0))
        } catch { preconditionFailure("Unexpected metrics budget failure") }
        budget.scope = projection.source
        do {
            guard wordsPerMinute > 0 else {
                throw DocumentServiceIssue("metrics.invalidRate", "wordsPerMinute must be positive.", status: .unsupported)
            }
            try budget.write(projection.text.utf8.count)
            var units: [MetricText.Unit] = []
            for run in projection.runs {
                for scalar in run.text.unicodeScalars {
                    try budget.emit()
                    units.append(.init(scalar: scalar, range: SourceRange(0, 0), exact: false))
                }
            }
            // Bound the native counter's linear passes before entering it.
            for _ in 0..<4 { try budget.step(projection.text.utf8.count) }
            let counted = MetricText(units)
            try budget.check()
            let result = Self(source: projection.source, textPolicy: projection.policy, words: counted.words.count,
                              unicodeScalars: units.count, graphemeClusters: counted.characters, sentences: counted.sentences,
                              readingSecondsEstimate: Double(counted.words.count) * 60 / Double(wordsPerMinute), wordsPerMinute: wordsPerMinute)
            let issues: [DocumentServiceIssue] = projection.hasParserDiagnostics ? [
                .init("parse.incomplete", "Projection comes from a document with parser diagnostics.", status: .incompleteParse)
            ] : []
            return .init(value: result, status: issues.isEmpty ? .complete : .incompleteParse, issues: issues, progress: budget.progress,
                         coverage: .init(requested: budget.scope, completed: issues.isEmpty ? budget.scope : nil))
        } catch let issue as DocumentServiceIssue {
            return .init(value: nil, status: issue.status, issues: [issue], progress: budget.progress,
                         coverage: .init(requested: budget.scope, completed: nil))
        } catch { preconditionFailure("Unexpected metrics failure") }
    }
}
