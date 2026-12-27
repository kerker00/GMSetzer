public import SetzerSyntax

/// A located native fragment identifier in the supplied immutable snapshot.
public struct LintDocumentAnchor: Sendable {
    public let identifier: String
    public let source: SourceRange
}
public enum LintAnchorFactsError: Error, Sendable {
    case incomplete, limited, cancelled
}
public enum LintDocumentAnchors {
    /// Reuses native heading deduplication, explicit IDs and HTML anchor facts.
    /// Does not read destinations, documents or resources from a filesystem.
    public static func collect(in document: Document, policy: LintSlugPolicy = .native,
                               control: DocumentServiceControl = .init()) throws -> [LintDocumentAnchor] {
        guard !control.isCancelled() else { throw LintAnchorFactsError.cancelled }
        guard document.diagnostics.isEmpty else { throw LintAnchorFactsError.incomplete }
        guard document.source.count <= control.maximumSourceBytes, document.nodes.count <= control.maximumVisitedNodes,
              document.nodes.count <= control.maximumWork else { throw LintAnchorFactsError.limited }
        let facts = RecommendedFacts(document: document, context: .init())
        var bytes = 0, entries = 0
        let result = try LintHeadingAnchors(facts, policy: policy, isCancelled: control.isCancelled, reserve: { size in
            guard entries < control.maximumEntries, size <= control.maximumOutputBytes - bytes,
                  entries < control.maximumWork - document.nodes.count else { throw LintAnchorFactsError.limited }
            entries += 1; bytes += size
        }, collectLocations: true)
        guard !control.isCancelled() else { throw LintAnchorFactsError.cancelled }
        guard result.complete else { throw LintAnchorFactsError.incomplete }
        return result.locations
    }
}
