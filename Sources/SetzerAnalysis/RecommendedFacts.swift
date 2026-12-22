import SetzerSyntax

/// A rule can decline an input grammar without declaring the document clean.
struct LintUnsupportedSyntax: Error {
    let message: DiagnosticMessage
    var detail: String { message.defaultText }

    init(_ code: LintUnsupportedCode, arguments: [String: SyntaxValue] = [:]) {
        let template = code.template
        message = DiagnosticMessage(template.key, arguments: arguments,
            defaultText: LintMessageTemplate.render(template.english, arguments: arguments) ?? template.english)
    }

    init(message: DiagnosticMessage) { self.message = message }
}

/// One projected AST content view with exact original-byte mapping.
struct LintProjection: Sendable {
    let bytes: [UInt8]
    let segments: [SourceRange]
    let starts: [Int]

    init(_ document: Document, node: Int) {
        let value = document.nodes[node]
        segments = value.sourceSegments.isEmpty ? [value.range] : value.sourceSegments
        if segments.count == 1 {
            let segment = segments[0]
            starts = [0]; bytes = Array(document.source[segment.lowerBound..<segment.upperBound]); return
        }
        var offsets: [Int] = [], count = 0, content: [UInt8] = []
        offsets.reserveCapacity(segments.count)
        content.reserveCapacity(segments.reduce(0) { $0 + $1.count })
        for segment in segments {
            offsets.append(count); count += segment.count
            content.append(contentsOf: document.source[segment.lowerBound..<segment.upperBound])
        }
        starts = offsets; bytes = content
    }

    func original(_ offset: Int, end: Bool = false) -> Int {
        var low = 0, high = segments.count
        while low < high {
            let mid = (low + high) / 2, upper = starts[mid] + segments[mid].count
            if end ? upper < offset : upper <= offset { low = mid + 1 } else { high = mid }
        }
        guard low < segments.count else { return segments.last!.upperBound }
        return segments[low].lowerBound + offset - starts[low]
    }

    func range(_ lower: Int, _ upper: Int) -> SourceRange {
        SourceRange(original(lower), original(upper, end: true))
    }

    func logical(_ original: Int) -> Int? {
        var low = 0, high = segments.count
        while low < high {
            let mid = (low + high) / 2
            if segments[mid].lowerBound <= original { low = mid + 1 } else { high = mid }
        }
        guard low > 0, original <= segments[low - 1].upperBound else { return nil }
        return starts[low - 1] + original - segments[low - 1].lowerBound
    }
}

struct LintLine: Sendable {
    let start: Int
    let end: Int
    let next: Int
    var range: SourceRange { SourceRange(start, end) }
}

/// Prefix maxima give logarithmic containment/overlap queries, including
/// nested ranges. The ranges are not merged or widened.
struct LintRanges: Sendable {
    let values: [SourceRange]
    let ends: [Int]
    init(_ ranges: [SourceRange]) {
        values = ranges.sorted { $0.lowerBound < $1.lowerBound }
        var maximum = -1
        ends = values.map { maximum = max(maximum, $0.upperBound); return maximum }
    }
    func contains(_ range: SourceRange) -> Bool {
        let last = before(range.lowerBound, inclusive: true)
        return last > 0 && ends[last - 1] >= range.upperBound
    }
    func intersects(_ range: SourceRange) -> Bool {
        let last = before(range.upperBound, inclusive: false)
        return last > 0 && ends[last - 1] > range.lowerBound
    }
    private func before(_ offset: Int, inclusive: Bool) -> Int {
        var low = 0, high = values.count
        while low < high {
            let mid = (low + high) / 2
            if inclusive ? values[mid].lowerBound <= offset : values[mid].lowerBound < offset { low = mid + 1 }
            else { high = mid }
        }
        return low
    }
}

/// Shared facts for the recommended slice. Unknown extension subtrees stay opaque.
final class RecommendedFacts {
    let document: Document
    let context: LintContext
    let indices: [Int]
    let parents: [Int]
    private let byKind: [NodeKind: [Int]]

    init(document: Document, context: LintContext) {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-structural-index")
        defer { timer.stop() }
#endif
        self.document = document; self.context = context
        var result: [Int] = [], parents = Array(repeating: -1, count: document.nodes.count)
        var table: [NodeKind: [Int]] = [:]
        result.reserveCapacity(document.nodes.count)
        var pending: [(Int, Int?)] = [(0, nil)]
        while let (index, parent) = pending.popLast() {
            let node = document.nodes[index]
            result.append(index); table[node.kind, default: []].append(index)
            parents[index] = parent ?? -1
            if case .custom = node.data, node.kind != NodeKind("footnotes.definition") { continue }
            let start = pending.count
            var child = node.firstChild
            while let next = child { pending.append((next, index)); child = document.nextSibling(of: next) }
            pending[start...].reverse()
        }
        indices = result; self.parents = parents; byKind = table
    }

#if GMSETZER_LINT_PROTOTYPE
    /// Immutable COW views only. Workers create their own lazy cache owners.
    struct Prepared: Sendable {
        let document: Document
        let context: LintContext
        let indices: [Int]
        let parents: [Int]
        let byKind: [NodeKind: [Int]]
        let lines: [LintLine]?
        let protectedRegions: LintProtectedRegions?
        let textSpans: [SourceRange]?
        let proseSpans: [SourceRange]?
        let visibleTextSpans: [SourceRange]?
        let code: LintCodeFacts?
        let lists: LintListFacts?
        let quotes: LintQuoteFacts?
        let links: LintLinkFacts?
        let references: LintReferenceFacts?
        let html: [LintHTMLElement]?
        var metrics: Result<MetricFacts, any Error>?
        var sections: Result<MetricSectionFacts, any Error>?
        var projections: [Int: MetricText.Projection] = [:]
        var projectionUnits = 0
    }

    func seedPrototype(_ prepared: inout Prepared, jobs: [LintBroadJob], isCancelled: @escaping @Sendable () -> Bool) {
        for job in jobs {
            if job.needsMetrics { _ = Result { try metrics(isCancelled: isCancelled) } }
            if job.setting.id == .emptySection { _ = Result { try metricSections(isCancelled: isCancelled) } }
        }
        prepared.metrics = metricStorage; prepared.sections = metricSectionStorage
        prepared.projections = metricTextStorage; prepared.projectionUnits = metricTextUnits
    }

#if GMSETZER_METRIC_FACTS_PROTOTYPE
    func seedMetricPrototype(_ prepared: inout Prepared, jobs: [LintBroadJob], options: LintPrototypeOptions,
                             isCancelled: @escaping @Sendable () -> Bool) async {
        for job in jobs {
            if job.needsMetrics {
                _ = try? await metricsPrototype(options: options, isCancelled: isCancelled)
            }
            if job.setting.id == .emptySection { _ = Result { try metricSections(isCancelled: isCancelled) } }
        }
        prepared.metrics = metricStorage; prepared.sections = metricSectionStorage
        prepared.projections = metricTextStorage; prepared.projectionUnits = metricTextUnits
    }
#endif

    func preparePrototype() -> Prepared {
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-broad-preparation-inclusive")
        defer { timer.stop() }
#endif
        let result = Prepared(document: document, context: context, indices: indices, parents: parents, byKind: byKind,
              lines: lines, protectedRegions: protectedRegions, textSpans: textSpans, proseSpans: proseSpans,
              visibleTextSpans: visibleTextSpans, code: code, lists: lists, quotes: quotes,
              links: linkSource, references: references, html: html)
        return result
    }

#if GMSETZER_TEXT_FACTS_PROTOTYPE
    private enum PreparationPart: Sendable {
        case geometry([LintLine], LintCodeFacts, LintListFacts, LintQuoteFacts)
        case spans(LintProtectedRegions, [SourceRange], [SourceRange], [SourceRange])
        case references(LintLinkFacts, LintReferenceFacts, [LintHTMLElement])
    }

    /// Private cache owners prepare independent families from immutable COW
    /// seeds. The parent installs results after each task transfers its values.
    func preparePrototype(options: LintPrototypeOptions) async -> Prepared {
        guard options.textFacts, options.workers > 1 else { return preparePrototype() }
        let requested = min(3, options.workers)
        let reserved = LintRuleOutcome.availableWorkers.withLock { available -> Int in
            guard available >= requested else { return 0 }
            available -= requested; return requested
        }
        guard reserved > 0 else { return preparePrototype() }
        defer { LintRuleOutcome.availableWorkers.withLock { $0 += reserved } }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-broad-parallel-preparation-inclusive")
        defer { timer.stop() }
#endif
        let seed = Prepared(document: document, context: context, indices: indices, parents: parents, byKind: byKind,
            lines: lineStorage, protectedRegions: protectedRegionStorage,
            textSpans: textSpanStorage, proseSpans: proseSpanStorage, visibleTextSpans: visibleTextStorage,
            code: codeStorage, lists: listStorage, quotes: quoteStorage, links: linkStorage,
            references: referenceStorage, html: htmlStorage)
        await withTaskGroup(of: PreparationPart.self) { group in
            for worker in 0..<reserved {
                group.addTask {
                    // Each lane transfers one immutable part. At most three
                    // tasks exist, using the global worker cap.
                    let facts = RecommendedFacts(prepared: seed)
                    switch worker {
                    case 0: return .geometry(facts.lines, facts.code, facts.lists, facts.quotes)
                    case 1: return .spans(facts.protectedRegions, facts.textSpans, facts.proseSpans, facts.visibleTextSpans)
                    default: return .references(facts.linkSource, facts.references, facts.html)
                    }
                }
            }
            // With two workers the third family remains parent-owned, sharing
            // the same seed and not competing for another worker reservation.
            if reserved == 2 {
                linkStorage = linkSource; referenceStorage = references; htmlStorage = html
            }
            for await part in group {
                switch part {
                case let .geometry(lines, code, lists, quotes):
                    lineStorage = lines; codeStorage = code; listStorage = lists; quoteStorage = quotes
                case let .spans(protected, text, prose, visible):
                    protectedRegionStorage = protected; textSpanStorage = text
                    proseSpanStorage = prose; visibleTextStorage = visible
                case let .references(links, references, html):
                    linkStorage = links; referenceStorage = references; htmlStorage = html
                }
            }
        }
        return preparePrototype()
    }
#endif

    init(prepared: Prepared) {
        document = prepared.document; context = prepared.context
        indices = prepared.indices; parents = prepared.parents; byKind = prepared.byKind
        lineStorage = prepared.lines; protectedRegionStorage = prepared.protectedRegions
        textSpanStorage = prepared.textSpans; proseSpanStorage = prepared.proseSpans
        visibleTextStorage = prepared.visibleTextSpans; codeStorage = prepared.code
        listStorage = prepared.lists; quoteStorage = prepared.quotes; linkStorage = prepared.links
        referenceStorage = prepared.references; htmlStorage = prepared.html
        metricStorage = prepared.metrics; metricSectionStorage = prepared.sections
        metricTextStorage = prepared.projections; metricTextUnits = prepared.projectionUnits
    }
#endif

    func nodes(_ kind: NodeKind) -> [Int] { byKind[kind] ?? [] }

    // Immutable structural views are shared only within this document/run.
    private var protectedRegionStorage: LintProtectedRegions?
    private var textSpanStorage: [SourceRange]?
    private var proseSpanStorage: [SourceRange]?
    var protectedRegions: LintProtectedRegions {
        if let protectedRegionStorage { return protectedRegionStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-protected-regions")
        defer { timer.stop() }
#endif
        let all = document.nodes
        let regions = LintProtectedRegions(
            code: LintRanges((nodes(.codeBlock) + nodes(.code)).map { document.nodeRange(at: $0) }),
            html: LintRanges((nodes(.htmlBlock) + nodes(.htmlInline)).map { document.nodeRange(at: $0) }),
            opaque: LintRanges(indices.compactMap { index -> SourceRange? in
                let node = all[index]
                if case .custom = node.data, node.kind != NodeKind("footnotes.definition") { return node.range }
                return nil
            }))
        protectedRegionStorage = regions
        return regions
    }

    /// Source spans of Markdown text nodes; adjacent nodes form one span so
    /// that a run split between nodes is still found.
    var textSpans: [SourceRange] {
        if let textSpanStorage { return textSpanStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-text-spans")
        defer { timer.stop() }
#endif
        let spans = LintSpans.merged(nodes(.text).flatMap { index -> [SourceRange] in
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        })
        textSpanStorage = spans
        return spans
    }

    /// Text spans that render as prose: Markdown text outside autolinks,
    /// whose visible text is a URL.
    var proseSpans: [SourceRange] {
        if let proseSpanStorage { return proseSpanStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-prose-spans")
        defer { timer.stop() }
#endif
        let source = document.source
        let spans = LintSpans.merged(nodes(.text).filter { index in
            var parent = parents[index]
            while parent > 0 {
                let node = document.nodes[parent]
                if node.kind == .link, source[node.range.lowerBound] != 91 { return false }
                parent = parents[parent]
            }
            return true
        }.flatMap { index -> [SourceRange] in
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        })
        proseSpanStorage = spans
        return spans
    }

    private var tableLineStorage: [Int: [LintTableLine]] = [:]
    private var tableLineUnits = 0
    func tableLines(_ table: Int) -> [LintTableLine] {
        if let value = tableLineStorage[table] { return value }
        let value = RecommendedRule.tableLines(self, table: table)
        // Admission limits only retained metadata; a full cache still computes.
        let units = value.reduce(0) { $0 + 1 + $1.pipes.count }
        if tableLineStorage.count < 4096, units <= 1_000_000 - tableLineUnits {
            tableLineStorage[table] = value
            tableLineUnits += units
        }
        return value
    }

    private var visibleTextStorage: [SourceRange]?
    /// Visible literal text, excluding URL-shaped autolinks. Merging adjacent
    /// source spans preserves delimiter runs split among parser text nodes.
    var visibleTextSpans: [SourceRange] {
        if let visibleTextStorage { return visibleTextStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-visible-text-spans")
        defer { timer.stop() }
#endif
        let spans = LintSpans.merged(nodes(.text).flatMap { index -> [SourceRange] in
            var at = parents[index]
            while at > 0, document.nodes[at].data.role == .inline {
                if document.nodeKind(at: at) == .link {
                    let start = document.nodeRange(at: at).lowerBound
                    if start >= document.source.count || document.source[start] != 91 { return [] }
                }
                at = parents[at]
            }
            let node = document.nodes[index]
            return node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
        })
        visibleTextStorage = spans
        return spans
    }

    private var lineStorage: [LintLine]?
#if GMSETZER_LINT_PROTOTYPE
    /// Borrow the already materialized table for a lookup, without returning
    /// an owned array from the general-purpose lines getter on every query.
    private var lookupLines: [LintLine] {
        _read {
            if lineStorage == nil { _ = lines }
            yield lineStorage!
        }
    }
#endif
    var lines: [LintLine] {
        if let lineStorage { return lineStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-lines")
        defer { timer.stop() }
#endif
        var result: [LintLine] = [], start = 0, offset = 0
        let bytes = document.source
        while offset < bytes.count {
            if bytes[offset] == 10 || bytes[offset] == 13 {
                let end = offset
                offset += bytes[offset] == 13 && offset + 1 < bytes.count && bytes[offset + 1] == 10 ? 2 : 1
                result.append(LintLine(start: start, end: end, next: offset)); start = offset
            } else { offset += 1 }
        }
        result.append(LintLine(start: start, end: bytes.count, next: bytes.count))
        lineStorage = result; return result
    }

    private var generatedStorage: Result<GeneratedRegionFacts, any Error>?
    func generatedRegions(isCancelled: @escaping @Sendable () -> Bool) throws -> GeneratedRegionFacts {
        if let generatedStorage { return try generatedStorage.get() }
        let result = Result { try GeneratedRegionFacts(self, isCancelled: isCancelled) }
        generatedStorage = result; return try result.get()
    }
    private var referenceStorage: LintReferenceFacts?
    // Per-run reuse between workspace duplicate checks and metric rules.
    // Admission bounds affect caching only; a full cache never skips analysis.
    private var metricTextStorage: [Int: MetricText.Projection] = [:]
    private var metricTextUnits = 0
#if GMSETZER_TEXT_PROJECTION_PROTOTYPE
    func metricDuplicateText(_ node: Int, isCancelled: @Sendable () -> Bool) throws -> String {
        // Keep the original cache admission/warming path. Only a cache closed
        // by its entry cap can skip allocation of a full projection on a miss.
        guard metricTextStorage.count >= 4096 else {
            return try metricProjection(node, isCancelled: isCancelled).text
        }
        if isCancelled() { throw LintStop.cancelled }
        if let value = metricTextStorage[node] { return value.text }
        return try MetricText.projectDuplicateText(self, node: node, isCancelled: isCancelled)
    }
#endif
    func metricText(_ node: Int, isCancelled: @Sendable () -> Bool) throws -> MetricText {
        MetricText(try metricProjection(node, isCancelled: isCancelled))
    }
    func metricProjection(_ node: Int, isCancelled: @Sendable () -> Bool) throws -> MetricText.Projection {
        if isCancelled() { throw LintStop.cancelled }
        if let value = metricTextStorage[node] { return value }
        let value = try MetricText.project(self, node: node, isCancelled: isCancelled)
        if metricTextStorage.count < 4096 && value.units.count <= 1_000_000 - metricTextUnits {
            metricTextStorage[node] = value
            metricTextUnits += value.units.count
        }
        return value
    }
    private var metricStorage: Result<MetricFacts, any Error>?
    private var metricSectionStorage: Result<MetricSectionFacts, any Error>?
    func metricSections(isCancelled: @escaping @Sendable () -> Bool) throws -> MetricSectionFacts {
        if let metricSectionStorage { return try metricSectionStorage.get() }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-sections")
        defer { timer.stop() }
#endif
        let result = Result { try MetricSectionFacts(self, isCancelled: isCancelled) }
        metricSectionStorage = result; return try result.get()
    }
#if GMSETZER_LINT_PROTOTYPE
    private(set) var prototypeMetricPreparation: Duration = .zero
#endif
    func metrics(isCancelled: @escaping @Sendable () -> Bool) throws -> MetricFacts {
        if let metricStorage { return try metricStorage.get() }
#if GMSETZER_LINT_PROTOTYPE
        let start = ContinuousClock.now
        defer { prototypeMetricPreparation += start.duration(to: .now) }
#endif
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-metrics")
        defer { timer.stop() }
#endif
        let result = Result { try MetricFacts(self, isCancelled: isCancelled) }
        metricStorage = result; return try result.get()
    }
#if GMSETZER_METRIC_FACTS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
    func metricsPrototype(options: LintPrototypeOptions,
                          isCancelled: @escaping @Sendable () -> Bool) async throws -> MetricFacts {
        if let metricStorage { return try metricStorage.get() }
        guard options.metricFacts, options.workers > 1 else { return try metrics(isCancelled: isCancelled) }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-metrics")
        defer { timer.stop() }
#endif
        let start = ContinuousClock.now
        defer { prototypeMetricPreparation += start.duration(to: .now) }
        let result: Result<MetricFacts, any Error>
        do { result = .success(try await MetricFacts.preparePrototype(self, options: options, isCancelled: isCancelled)) }
        catch { result = .failure(error) }
        metricStorage = result
        return try result.get()
    }
#endif
    private var metadataStorage: LintMetadataReadResult?
    private var metadataViewStorage: NativeMetadataView?
    func metadataView(_ metadata: LintMetadata?) -> NativeMetadataView {
        if let metadataViewStorage { return metadataViewStorage }
        let value = NativeMetadataView(metadata, insertion: document.source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0)
        metadataViewStorage = value; return value
    }
    func metadata(isCancelled: @escaping @Sendable () -> Bool) -> LintMetadataReadResult {
        if let metadataStorage { return metadataStorage }
        let value = LintMetadataReader.read(document, isCancelled: isCancelled)
        metadataStorage = value; return value
    }
    private var linkStorage: LintLinkFacts?
    var linkSource: LintLinkFacts {
        if let linkStorage { return linkStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-links")
        defer { timer.stop() }
#endif
        let value = LintLinkFacts(self); linkStorage = value; return value
    }
    private var codeStorage: LintCodeFacts?
    var code: LintCodeFacts {
        if let codeStorage { return codeStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-code")
        defer { timer.stop() }
#endif
        let value = LintCodeFacts(self); codeStorage = value; return value
    }

    private var quoteStorage: LintQuoteFacts?
    var quotes: LintQuoteFacts {
        if let quoteStorage { return quoteStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-quotes")
        defer { timer.stop() }
#endif
        let value = LintQuoteFacts(self); quoteStorage = value; return value
    }

    private var listStorage: LintListFacts?
    var lists: LintListFacts {
        if let listStorage { return listStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-lists")
        defer { timer.stop() }
#endif
        let value = LintListFacts(self); listStorage = value; return value
    }

    private var markdownlintReferenceStorage: LintReferenceFacts?
    var markdownlintReferences: LintReferenceFacts {
        if let markdownlintReferenceStorage { return markdownlintReferenceStorage }
        let value = LintReferenceFacts(self, markdownlint: true); markdownlintReferenceStorage = value; return value
    }

    private var markdownlintCodeStorage: LintCodeFacts?
    var markdownlintCode: LintCodeFacts {
        if let markdownlintCodeStorage { return markdownlintCodeStorage }
        let value = LintCodeFacts(self, markdownlint: true); markdownlintCodeStorage = value; return value
    }

    var references: LintReferenceFacts {
        if let referenceStorage { return referenceStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-references")
        defer { timer.stop() }
#endif
        let value = LintReferenceFacts(self); referenceStorage = value; return value
    }

    private var htmlStorage: [LintHTMLElement]?
    var html: [LintHTMLElement] {
        if let htmlStorage { return htmlStorage }
#if GMSETZER_ANALYSIS_PROBE
        let timer = AnalysisProbeTimer("facts-html")
        defer { timer.stop() }
#endif
        let value = LintHTMLFacts.elements(self); htmlStorage = value; return value
    }

    /// Whether a selected front-matter block has a line matching the `front_matter_title`
    /// Swift regex, ignoring case. An empty or invalid pattern disables the inference.
    func frontMatterHasTitle(_ pattern: String) -> Bool {
        guard !nodes(NodeKind("frontmatter.block")).isEmpty, !pattern.isEmpty,
              let regex = try? Regex<AnyRegexOutput>(pattern).ignoresCase() else { return false }
        return nodes(NodeKind("frontmatter.block")).contains { node in
            let text = String(decoding: LintProjection(document, node: node).bytes, as: UTF8.self)
            return text.split(whereSeparator: { $0 == "\n" || $0 == "\r" || $0 == "\r\n" })
                .contains { $0.firstMatch(of: regex) != nil }
        }
    }

    func text(_ index: Int) -> String { document.plainText(of: index) }
    func sourceText(_ range: SourceRange) -> String {
        String(decoding: document.source[range.lowerBound..<range.upperBound], as: UTF8.self)
    }
    func line(containing offset: Int) -> LintLine {
#if GMSETZER_LINT_PROTOTYPE
        let values = lookupLines
#else
        let values = lines
#endif
        var low = 0, high = values.count
        while low < high {
            let mid = (low + high) / 2
            if values[mid].start <= offset { low = mid + 1 } else { high = mid }
        }
        return values[max(0, low - 1)]
    }
}

extension LintObject {
    func flag(_ name: String) -> Bool { if case .boolean(let value) = self[name] { value } else { false } }
    func integer(_ name: String) -> Int { if case .integer(let value) = self[name] { value } else { 0 } }
    func text(_ name: String) -> String { if case .string(let value) = self[name] { value } else { "" } }
    func strings(_ name: String) -> [String] {
        guard case .array(let values) = self[name] else { return [] }
        return values.compactMap { if case .string(let value) = $0 { value } else { nil } }
    }
}
