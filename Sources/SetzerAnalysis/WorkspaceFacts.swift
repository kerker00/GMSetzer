import SetzerSyntax

/// Analysis-local reference storage. It never escapes the synchronous run;
/// public inputs/outputs are Sendable values, and callbacks are polled at bounds.
final class WorkspaceFacts {
    let snapshot: LintWorkspaceSnapshot
    let documents: [LintWorkspaceDocument]
    let control: LintRunControl
    let byKey: [LintDocumentKey: LintWorkspaceDocument]
    let resources: [LintDocumentKey: LintResourceFact]
    let receipts: [[UInt8]: LintLinkReceipt]
    let navigation: [LintDocumentKey: [LintNavigationEntry]]
    private var factCache: [LintDocumentKey: RecommendedFacts] = [:]
#if GMSETZER_TEXT_FACTS_PROTOTYPE
    var textFacts = false
#endif
#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
    var textProjection = false
#endif
    private var linkCache: [LintDocumentKey: [(String, SourceRange)]] = [:]
    private var anchorCache: [LintDocumentKey: (values: Set<[UInt8]>, complete: Bool)] = [:]
    private var metadataCache: [LintDocumentKey: NativeMetadataView] = [:]
    private var paragraphCache: [LintDocumentKey: [([UInt8], SourceRange)]] = [:]
    private var duplicateCache: [[UInt8]: [LintLocation]]?
    private var uniqueCache: [[[UInt8]]: [[UInt8]: [LintLocation]]] = [:]
    private var edgeSet: Set<LintDependencyEdge> = []
    private var edgeOrder: [LintDependencyEdge] = []
    private var linkCount = 0
    private var anchorFailures: [LintDocumentKey: LintUnsupportedSyntax] = [:]
    private var metadataFailures: [LintDocumentKey: LintUnsupportedSyntax] = [:]
    private var uniqueFailures: [[[UInt8]]: LintUnsupportedSyntax] = [:]
    private var identityCache: [LintDocumentKey: LintSnapshotIdentity] = [:]
    private var generatedPositions: [LintDocumentKey: SourceIndex] = [:]
    func identity(_ key: LintDocumentKey) -> LintSnapshotIdentity {
        if let value = identityCache[key] { return value }
        let value = LintSnapshotIdentity(byKey[key]!.document.source)
        identityCache[key] = value; return value
    }
    func validateInputRange(_ range: SourceRange, key: LintDocumentKey) throws {
        let index = generatedPositions[key] ?? SourceIndex(byKey[key]!.document.source)
        generatedPositions[key] = index
        guard index.utf16Range(for: range) != nil else { throw LintWorkspaceError(.invalidIncludeInputRange) }
    }
    private var paragraphFailure: LintUnsupportedSyntax?
    private var budgetFailure: LintUnsupportedSyntax?
    private var derivedCount = 0
    private var derivedBytes = 0
    private func reserve(_ bytes: Int) throws {
        try poll()
        if let budgetFailure { throw budgetFailure }
        guard derivedCount < 100_000, bytes <= (16 << 20) - derivedBytes else {
            budgetFailure = LintUnsupportedSyntax(.workspaceDerivedLimit)
            throw budgetFailure!
        }
        derivedCount += 1; derivedBytes += bytes
    }

    init(_ snapshot: LintWorkspaceSnapshot, control: LintRunControl) throws {
        self.snapshot = snapshot; self.control = control
        documents = snapshot.documents.sorted { $0.key < $1.key }
        var indexed: [LintDocumentKey: LintWorkspaceDocument] = [:]
        for var input in documents {
            if control.isCancelled() { throw LintStop.cancelled }
            guard indexed[input.key] == nil else { throw LintWorkspaceError(.duplicateDocumentKey, document: input.key.rawValue) }
            guard input.context.key == nil || input.context.key == input.key else {
                throw LintWorkspaceError(.contextKeyMismatch, document: input.key.rawValue)
            }
            input.context.key = input.key; indexed[input.key] = input
        }
        byKey = indexed
        var resourceIndex: [LintDocumentKey: LintResourceFact] = [:]
        for resource in snapshot.resources {
            if control.isCancelled() { throw LintStop.cancelled }
            if let old = resourceIndex[resource.key], old != resource { throw LintWorkspaceError(.conflictingResourceFacts, document: resource.key.rawValue) }
            if indexed[resource.key] != nil && (resource.status != .present || resource.isDirectory) {
                throw LintWorkspaceError(.resourceDocumentConflict, document: resource.key.rawValue)
            }
            resourceIndex[resource.key] = resource
        }
        resources = resourceIndex
        var receiptIndex: [[UInt8]: LintLinkReceipt] = [:]
        for receipt in snapshot.linkReceipts {
            if control.isCancelled() { throw LintStop.cancelled }
            let key = Array(receipt.destination.utf8)
            if let old = receiptIndex[key], old != receipt { throw LintWorkspaceError(.conflictingLinkReceipts) }
            receiptIndex[key] = receipt
        }
        receipts = receiptIndex
        var nav: [LintDocumentKey: [LintNavigationEntry]] = [:]
        var sourceIndices: [LintDocumentKey: SourceIndex] = [:]
        for entry in snapshot.navigation ?? [] {
            if control.isCancelled() { throw LintStop.cancelled }
            guard let input = indexed[entry.source.document] else { throw LintWorkspaceError(.missingNavigationSource) }
            let probe = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: LintRuleID.siteNavigationTargets.rawValue,
                category: .style, severity: .warning, message: .init("workspace.location", defaultText: "Location"), location: entry.source.location)
            try probe.validate(in: input.document.source)
            let index = sourceIndices[input.key] ?? SourceIndex(input.document.source)
            sourceIndices[input.key] = index
            if case .source(let range) = entry.source.location, index.utf16Range(for: range) == nil {
                throw LintWorkspaceError(.invalidNavigationRange)
            }
            nav[entry.source.document, default: []].append(entry)
        }
        navigation = nav
    }
    func poll() throws { if control.isCancelled() { throw LintStop.cancelled } }
    func facts(_ key: LintDocumentKey) -> RecommendedFacts {
        if let value = factCache[key] { return value }
        let input = byKey[key]!, value = RecommendedFacts(document: input.document, context: input.context)
        factCache[key] = value; return value
    }
    func links(_ key: LintDocumentKey) throws -> [(String, SourceRange)] {
        if let value = linkCache[key] { return value }
        let view = facts(key)
        var links: [(String, SourceRange)] = []
        for index in view.indices {
            try poll()
            let node = view.document.nodes[index]
            let destination: String
            switch node.data {
            case .link(let target, _), .image(let target, _): destination = target
            default: continue
            }
            linkCount += 1
            guard linkCount <= 100_000 else { throw LintUnsupportedSyntax(.workspaceLinkLimit) }
            try reserve(destination.utf8.count)
            links.append((destination, node.range))
        }
        linkCache[key] = links; return links
    }
    func anchors(_ key: LintDocumentKey) throws -> (values: Set<[UInt8]>, complete: Bool) {
        if let detail = anchorFailures[key] { throw detail }
        do { return try computeAnchors(key) }
        catch let problem as LintUnsupportedSyntax { anchorFailures[key] = problem; throw problem }
    }
    private func computeAnchors(_ key: LintDocumentKey) throws -> (values: Set<[UInt8]>, complete: Bool) {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("workspace-anchors")
        defer { timer.stop() }
#endif
        if let value = anchorCache[key] { return value }
        let anchors = try LintHeadingAnchors(facts(key), policy: snapshot.slugPolicy, isCancelled: control.isCancelled, reserve: reserve)
        let result = (Set(anchors.entries.map { Array($0.utf8) }), anchors.complete)
        anchorCache[key] = result; return result
    }

    func resourceStatus(_ key: LintDocumentKey) -> LintResourceStatus {
        if byKey[key] != nil { return .present }
        if let resource = resources[key] { return resource.status }
        var parts = key.rawValue.utf8.split(separator: 47).map(Array.init)
        while parts.count > 1 {
            parts.removeLast()
            let parent = LintDocumentKey(path: String(decoding: Array(parts.joined(separator: [47])), as: UTF8.self))!
            if let resource = resources[parent], resource.isDirectory, resource.status != .present { return resource.status }
        }
        return snapshot.isComplete ? .missing : .unknown
    }
    func edge(from source: LintDocumentKey, to target: LintDocumentKey, kind: LintDependencyKind, location: DiagnosticLocation) throws {
        let range: SourceRange? = if case .source(let range) = location { range } else { nil }
        let edge = LintDependencyEdge(source: source, target: target, kind: kind, sourceRange: range)
        guard !edgeSet.contains(edge) else { return }
        guard edgeSet.count < 100_000 else { throw LintUnsupportedSyntax(.workspaceDependencyLimit) }
        try reserve(0)
        edgeSet.insert(edge); edgeOrder.append(edge)
    }
    var dependencies: [LintDependencyEdge] {
        edgeOrder.sorted { left, right in
            if left.source != right.source { return left.source < right.source }
            let a = (left.sourceRange?.lowerBound ?? -1, left.sourceRange?.upperBound ?? -1)
            let b = (right.sourceRange?.lowerBound ?? -1, right.sourceRange?.upperBound ?? -1)
            if a != b { return a < b }
            if left.kind != right.kind { return left.kind.rawValue.utf8.lexicographicallyPrecedes(right.kind.rawValue.utf8) }
            return left.target < right.target
        }
    }

    func metadata(_ key: LintDocumentKey) throws -> NativeMetadataView {
        if let detail = metadataFailures[key] { throw detail }
        do { return try computeMetadata(key) }
        catch let problem as LintUnsupportedSyntax { metadataFailures[key] = problem; throw problem }
    }
    private func computeMetadata(_ key: LintDocumentKey) throws -> NativeMetadataView {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("workspace-metadata")
        defer { timer.stop() }
#endif
        if let value = metadataCache[key] { return value }
        guard byKey[key]!.context.extensions.contains("frontmatter") else { throw LintUnsupportedSyntax(.missingWorkspaceFrontmatter, arguments: ["document": .string(key.rawValue)]) }
        try poll()
        let document = byKey[key]!.document
        let result = LintMetadataReader.read(document, isCancelled: control.isCancelled)
        if result.issues.contains(where: { $0.code == .cancelled }) { throw LintStop.cancelled }
        guard result.issues.isEmpty else { throw LintUnsupportedSyntax(.unsupportedWorkspaceMetadata, arguments: ["document": .string(key.rawValue)]) }
        let value = NativeMetadataView(result.metadata, insertion: 0)
        metadataCache[key] = value; return value
    }
    func uniqueValues(_ path: [String]) throws -> [[UInt8]: [LintLocation]] {
        let key = path.map { Array($0.utf8) }
        if let detail = uniqueFailures[key] { throw detail }
        if let value = uniqueCache[key] { return value }
        guard uniqueCache.count + uniqueFailures.count < 256 else {
            throw LintUnsupportedSyntax(.workspaceSelectorLimit)
        }
        do { return try computeUniqueValues(path) }
        catch let problem as LintUnsupportedSyntax { uniqueFailures[key] = problem; throw problem }
    }
    private func computeUniqueValues(_ path: [String]) throws -> [[UInt8]: [LintLocation]] {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("workspace-unique-values")
        defer { timer.stop() }
#endif
        let key = path.map { Array($0.utf8) }
        if let value = uniqueCache[key] { return value }
        var values: [[UInt8]: [LintLocation]] = [:], bytes = 0
        for input in documents {
            try poll()
            let view = try metadata(input.key)
            guard let index = view.lookup(path) else { continue }
            let field = view.fields[index].node, value = MetadataSemantics.fingerprint(field.value)
            bytes += value.count
            guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(.workspaceEqualityLimit) }
            try reserve(value.count)
            values[value, default: []].append(.init(document: input.key, location: .source(field.range)))
        }
        uniqueCache[key] = values; return values
    }
    func duplicateParagraphs() throws -> [[UInt8]: [LintLocation]] {
        if let detail = paragraphFailure { throw detail }
        do { return try computeDuplicateParagraphs() }
        catch let problem as LintUnsupportedSyntax { paragraphFailure = problem; throw problem }
    }
    private func computeDuplicateParagraphs() throws -> [[UInt8]: [LintLocation]] {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("workspace-duplicate-paragraphs-inclusive")
        defer { timer.stop() }
#endif
        if let duplicateCache { return duplicateCache }
        var values: [[UInt8]: [LintLocation]] = [:], count = 0, bytes = 0
        for input in documents {
            try poll()
            let view = facts(input.key)
            var paragraphs: [([UInt8], SourceRange)] = []
            for index in view.nodes(.paragraph) {
                try poll()
                count += 1
                guard count <= 100_000 else { throw LintUnsupportedSyntax(.workspaceParagraphLimit) }
                let text: String
#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
                if textProjection { text = try view.metricDuplicateText(index, isCancelled: control.isCancelled) }
                else { text = try view.metricProjection(index, isCancelled: control.isCancelled).text }
#else
                text = try view.metricProjection(index, isCancelled: control.isCancelled).text
#endif
                bytes += text.utf8.count
                guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(.workspaceParagraphProjectionLimit) }
                let value: [UInt8]
#if GMSETZER_TEXT_FACTS_PROTOTYPE
                if textFacts {
                    guard let key = MetricParagraphKey.normalized(text) else { continue }
                    value = key
                } else {
                    if text.utf8.contains(0) { continue }
                    value = Array(text.utf8.split(whereSeparator: { [UInt8(32), 9, 10, 13].contains($0) }).joined(separator: [32]))
                }
#else
                if text.utf8.contains(0) { continue } // opaque inline barriers exclude the paragraph
                value = Array(text.utf8.split(whereSeparator: { [UInt8(32), 9, 10, 13].contains($0) }).joined(separator: [32]))
#endif
                if value.isEmpty { continue }
                let range = view.document.nodeRange(at: index)
                try reserve(value.count)
                paragraphs.append((value, range))
                // Two distinct documents suffice to find an external peer in
                // constant time, even with many repeated paragraphs in one file.
                let peers = values[value] ?? []
                if peers.count < 2, !peers.contains(where: { $0.document == input.key }) {
                    values[value, default: []].append(.init(document: input.key, location: .source(range)))
                }
            }
            paragraphCache[input.key] = paragraphs
        }
        duplicateCache = values; return values
    }
    func paragraphs(_ key: LintDocumentKey) -> [([UInt8], SourceRange)] { paragraphCache[key] ?? [] }
}
