#if GMSETZER_METRIC_FACTS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import SetzerSyntax

extension MetricFacts {
    private struct Input: Sendable {
        let node: Int
        let range: SourceRange
        let kind: NodeKind
        let projection: MetricText.Projection
    }
    private struct Batch: Sendable {
        let index: Int
        let blocks: [Block]
    }

    /// Only pure lexical derivation crosses tasks. The parent keeps every
    /// projection/cache mutation, quota check and original cancellation poll.
    static func preparePrototype(_ facts: RecommendedFacts, options: LintPrototypeOptions,
                                 isCancelled: @escaping @Sendable () -> Bool) async throws -> MetricFacts {
        guard options.metricFacts, options.workers > 1 else { return try MetricFacts(facts, isCancelled: isCancelled) }
        let count = facts.nodes(.paragraph).count + facts.nodes(.heading).count + facts.nodes(.tableCell).count
        guard count >= max(1, options.metricMinimumRoots) else { return try MetricFacts(facts, isCancelled: isCancelled) }
        let requested = min(3, options.workers - 1)
        let reserved = LintRuleOutcome.availableWorkers.withLock { available -> Int in
            guard requested > 0, available >= requested else { return 0 }
            available -= requested; return requested
        }
        guard reserved > 0 else { return try MetricFacts(facts, isCancelled: isCancelled) }
        defer { LintRuleOutcome.availableWorkers.withLock { $0 += reserved } }

        let document = facts.document
        let roots = (facts.nodes(.paragraph) + facts.nodes(.heading) + facts.nodes(.tableCell)).sorted {
            let a = document.nodeRange(at: $0).lowerBound, b = document.nodeRange(at: $1).lowerBound
            return a == b ? $0 < $1 : a < b
        }
        guard roots.count <= 100_000 else { throw LintUnsupportedSyntax(.metricBlockLimit) }
        let capacity = min(256, max(1, options.metricBatchSize)), stop = LintPrototypeCancellation()
        return try await withThrowingTaskGroup(of: Batch.self) { group in
            var chunks: [[Block]?] = [], pending: [Input] = [], inFlight = 0, bytes = 0
            var announced = false
            func submit() {
                let input = pending, index = chunks.count
                pending = []; chunks.append(nil); inFlight += 1
                group.addTask {
                    var blocks: [Block] = []
                    blocks.reserveCapacity(input.count)
                    for item in input {
                        if stop.isCancelled { break }
                        blocks.append(.init(node: item.node, range: item.range, kind: item.kind,
                            text: MetricText(item.projection)))
                    }
                    return Batch(index: index, blocks: blocks)
                }
                if !announced {
                    announced = true
                    options.trace?("metric-block-workers-start", .zero)
                }
            }
            do {
                for root in roots {
                    if isCancelled() { throw LintStop.cancelled }
                    let node = document.nodes[root]
                    let size = node.sourceSegments.reduce(0, { $0 + $1.count })
                    guard size <= 1_000_000 - bytes else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
                    let projection = try facts.metricProjection(root, isCancelled: isCancelled)
                    bytes += max(size, projection.text.utf8.count)
                    guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(.metricProjectionLimit) }
                    pending.append(.init(node: root, range: node.range, kind: node.kind, projection: projection))
                    if pending.count == capacity {
                        if inFlight == reserved, let batch = try await group.next() {
                            chunks[batch.index] = batch.blocks; inFlight -= 1
                        }
                        submit()
                    }
                }
                if !pending.isEmpty {
                    if inFlight == reserved, let batch = try await group.next() {
                        chunks[batch.index] = batch.blocks; inFlight -= 1
                    }
                    submit()
                }
                for try await batch in group { chunks[batch.index] = batch.blocks }
                // Every submitted batch completes fully on the success path.
                // Error teardown can stop work, but never returns partial facts.
                let blocks = chunks.flatMap { $0! }
                let structure = try facts.metricSections(isCancelled: isCancelled)
                return MetricFacts(prototypeBlocks: blocks, structure: structure)
            } catch {
                stop.cancel(); group.cancelAll()
                throw error
            }
        }
    }
}
#endif
