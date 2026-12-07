import SetzerSyntax

/// Validated host regions or the small native, top-level TOC marker grammar.
/// Marker-like prose/code/attributes/raw-text elements never select a body.
struct GeneratedRegionFacts {
    let regions: [LintGeneratedRegion]
    let ranges: LintRanges
    init(_ facts: RecommendedFacts, isCancelled: @escaping @Sendable () -> Bool) throws {
        if let supplied = facts.context.generatedRegions {
            guard supplied.count <= 1000 else { throw LintUnsupportedSyntax(detail: "Document generated regions exceed 1000 entries.") }
            let sorted = supplied.sorted { ($0.range.lowerBound, $0.range.upperBound) < ($1.range.lowerBound, $1.range.upperBound) }
            let index = SourceIndex(facts.document.source)
            var previous: SourceRange?
            for region in sorted {
                if isCancelled() { throw LintStop.cancelled }
                guard index.utf16Range(for: region.range) != nil else { throw LintWorkspaceError(detail: "Generated region splits source boundaries or is outside its snapshot.") }
                if let previous, previous.upperBound > region.range.lowerBound || (previous.isEmpty && previous.lowerBound == region.range.lowerBound) {
                    throw LintWorkspaceError(detail: "Generated regions overlap or repeat an insertion point.")
                }
                previous = region.range
                guard region.inputs.count <= 10_000, region.inputSnapshots.count <= 10_000 else { throw LintUnsupportedSyntax(detail: "Generated region inputs exceed 10000 entries.") }
            }
            regions = sorted
        } else {
            var values: [LintGeneratedRegion] = [], opening: LintLine?
            var comments = 0, scannedBytes = 0
            for node in facts.nodes(.htmlBlock) where facts.parents[node] == 0 {
                if isCancelled() { throw LintStop.cancelled }
                if case .htmlBlock(let block) = facts.document.nodes[node].data,
                   [.processingInstruction, .declaration, .cdata].contains(block.kind) { continue }
                let value = facts.document.nodes[node]
                let size = value.sourceSegments.isEmpty ? value.range.count : value.sourceSegments.reduce(0) { $0 + $1.count }
                guard size <= 1_000_000 - scannedBytes else { throw LintUnsupportedSyntax(detail: "Generated marker HTML projection exceeds 1000000 bytes.") }
                scannedBytes += size
                let projection = LintProjection(facts.document, node: node)
                try LintCommentScanner.scan(projection.bytes, isCancelled: isCancelled) { comment, closed in
                    comments += 1
                    guard comments <= 10_000 else { throw LintUnsupportedSyntax(detail: "Generated marker comment limit reached.") }
                    guard closed else { return }
                    let text = projection.bytes[comment.lowerBound..<comment.upperBound]
                    let start = text.elementsEqual("<!-- gmsetzer:toc:start -->".utf8)
                    let end = text.elementsEqual("<!-- gmsetzer:toc:end -->".utf8)
                    guard start || end else { return }
                    let range = projection.range(comment.lowerBound, comment.upperBound), line = facts.line(containing: range.lowerBound)
                    let source = facts.document.source
                    let beginning = line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
                    guard range.upperBound <= line.end,
                          source[beginning..<range.lowerBound].allSatisfy({ $0 == 32 || $0 == 9 }),
                          source[range.upperBound..<line.end].allSatisfy({ $0 == 32 || $0 == 9 }) else { return }
                    if start {
                        guard opening == nil else { throw LintUnsupportedSyntax(detail: "Nested native TOC markers.") }
                        opening = line
                    } else {
                        guard let first = opening else { throw LintUnsupportedSyntax(detail: "Native TOC closing marker has no opening marker.") }
                        guard values.count < 1000 else { throw LintUnsupportedSyntax(detail: "Document generated regions exceed 1000 entries.") }
                        values.append(.init(kind: .toc, range: SourceRange(first.next, line.start))); opening = nil
                    }
                }
            }
            guard opening == nil else { throw LintUnsupportedSyntax(detail: "Native TOC opening marker has no closing marker.") }
            regions = values
        }
        ranges = LintRanges(regions.map(\.range))
    }
}
