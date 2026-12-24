public import SetzerSyntax
import SetzerExtensions

/// Extensible completion of a document transformation; only complete results carry values.
public struct DocumentTransformStatus: RawRepresentable, Hashable, Sendable {
    /// Stable extensible identifier.
    public let rawValue: String
    /// Construct an identifier without extending a frozen public enum.
    public init(rawValue: String) { self.rawValue = rawValue }
    /// The phase completed and its value is available.
    public static let complete = Self(rawValue: "complete")
    /// Configuration, ownership or content policy refused the operation.
    public static let refused = Self(rawValue: "refused")
    /// A declared resource bound stopped the phase.
    public static let limited = Self(rawValue: "limited")
    /// The caller stopped the phase.
    public static let cancelled = Self(rawValue: "cancelled")
}

/// Explicit handling of opaque content. Retention does not sanitize or interpret it.
public enum DocumentTransformRetention: Sendable, Hashable {
    /// Refuse the entire operation on this content.
    case refuse
    /// Preserve the payload verbatim without interpreting hidden semantics.
    case retain
}

/// Copy policy; transformations never inspect hidden links or headings in opaque payloads.
public struct DocumentTransformOptions: Sendable, Hashable {
    /// Whether existing raw HTML may be preserved verbatim.
    public var rawHTML: DocumentTransformRetention
    /// Whether custom kinds outside the native extension registry may be preserved.
    public var unknownCustomNodes: DocumentTransformRetention
    /// Default to refusing raw HTML and unknown custom nodes.
    public init(rawHTML: DocumentTransformRetention = .refuse,
                unknownCustomNodes: DocumentTransformRetention = .refuse) {
        self.rawHTML = rawHTML; self.unknownCustomNodes = unknownCustomNodes
    }
}

/// Per-phase logical bounds, independently applied to planning and execution.
/// Payload bytes include strings, attribute keys, scalar values and table alignments;
/// they are not an allocator/RSS measurement. Callback time is a caller trust boundary.
public struct DocumentTransformLimits: Sendable, Hashable {
    /// Admitted original source bytes.
    public var maximumSourceBytes: Int
    /// Aggregate logical semantic payload bytes, including fallbacks.
    public var maximumPayloadBytes: Int
    /// Total nodes and provenance entries, including root.
    public var maximumNodes: Int
    /// Tree depth (root zero) and recursive attribute depth, each at most 256.
    public var maximumDepth: Int
    /// Cooperative logical work; not elapsed time or callback instructions.
    public var maximumWork: Int
    /// Retained diagnostic entries; totals remain available after truncation.
    public var maximumDiagnostics: Int
    /// Invalid values refuse planning rather than trapping.
    public init(maximumSourceBytes: Int = 8_000_000, maximumPayloadBytes: Int = 16_000_000,
                maximumNodes: Int = 200_000, maximumDepth: Int = 128,
                maximumWork: Int = 64_000_000, maximumDiagnostics: Int = 256) {
        self.maximumSourceBytes = maximumSourceBytes; self.maximumPayloadBytes = maximumPayloadBytes
        self.maximumNodes = maximumNodes; self.maximumDepth = maximumDepth
        self.maximumWork = maximumWork; self.maximumDiagnostics = maximumDiagnostics
    }
    internal var valid: Bool {
        maximumSourceBytes >= 0 && maximumPayloadBytes >= 0 && maximumNodes > 0 &&
        (0...256).contains(maximumDepth) && maximumWork >= 0 && maximumDiagnostics >= 0
    }
}

/// Stable code and originating handle, independent of presentation language.
public struct DocumentTransformDiagnostic: Sendable, Hashable {
    /// Extensible distinction between representation normalization, requested semantic
    /// change, explicit opaque retention and refusal. These are not conversion losses.
    public struct Action: RawRepresentable, Sendable, Hashable {
        /// Stable extensible identifier.
        public let rawValue: String
        /// Construct an identifier without extending a frozen public enum.
        public init(rawValue: String) { self.rawValue = rawValue }
        /// Representation changed while semantic content was retained.
        public static let normalized = Self(rawValue: "normalized")
        /// An explicitly requested semantic change.
        public static let changed = Self(rawValue: "changed")
        /// Opaque content was preserved under an explicit policy.
        public static let retained = Self(rawValue: "retained")
        /// The phase was refused.
        public static let refused = Self(rawValue: "refused")
    }
    /// Stable machine-readable decision code.
    public let code: String
    /// Effect on the input semantic model.
    public let action: Action
    /// Explanatory English text, not a stable identifier.
    public let message: String
    /// A handle in the input view, never an offset in generated Markdown.
    public let origin: DocumentNodeHandle?
}

/// Deterministically ordered findings; truncation never changes operation status.
public struct DocumentTransformReport: Sendable, Hashable {
    /// Retained findings in operation order, followed by any terminal failure.
    /// Single-input edits use input preorder; combination records dependency
    /// discovery first, then copied nodes in output preorder.
    public internal(set) var diagnostics: [DocumentTransformDiagnostic] = []
    /// All decisions, including entries beyond the storage cap.
    public internal(set) var diagnosticCount: Int = 0
    /// Whether every recorded decision is retained.
    public var diagnosticsComplete: Bool { diagnosticCount == diagnostics.count }
    internal init() {}
}

/// No plan or snapshot escapes an incomplete phase.
public struct DocumentTransformResult<Value: Sendable>: Sendable {
    /// The completed value, or nil after refusal, limit or cancellation.
    public let value: Value?
    /// Completion is independent of diagnostic storage completeness.
    public let status: DocumentTransformStatus
    /// Planning decisions, plus any execution failure.
    public let report: DocumentTransformReport
}

/// A read-only, preflighted document operation. It retains its immutable input
/// view, requested heading/destination edits and policy, not mutable tree access.
public struct DocumentTransformPlan: Sendable {
    fileprivate let input: DocumentServices
    fileprivate let options: DocumentTransformOptions
    fileprivate let limits: DocumentTransformLimits
    fileprivate let report: DocumentTransformReport
    fileprivate let headingLevels: [Int: Int]
    fileprivate let destinations: [Int: String]
    /// Complete link/image edits in original tree order; empty for a copy/heading plan.
    public let destinationEdits: [DocumentDestinationEdit]
    /// Complete requested edits in original tree order; empty for a copy or no-op.
    /// This list is bounded by the node limit, independently of diagnostics.
    public let headingEdits: [DocumentHeadingEdit]
    /// Identifies the exact input view. Copies of that view retain ownership.
    public var inputRoot: DocumentNodeHandle { input.root }
}

/// One generated node's explicit old origin, including the document root.
public struct DocumentTransformOrigin: Sendable, Hashable {
    /// Node owned by the new result view.
    public let generated: DocumentNodeHandle
    /// Corresponding node owned by the admitted input view.
    public let original: DocumentNodeHandle
}

/// A new validated source-free snapshot with its own view and complete provenance.
/// Original source/tokens/segments are never attributed to generated content.
public struct TransformedDocument: Sendable {
    /// New immutable, structurally validated source-free document.
    public let document: Document
    /// Owning read view for generated handles.
    public let services: DocumentServices
    /// Linked-tree preorder, including root. Storage indices are not public identities.
    public let origins: [DocumentTransformOrigin]
}

/// Portable synchronous copy, scoped edits and combination. Results are source-free
/// validated documents. No I/O, source splicing or mutable-tree API is provided.
public struct DocumentTransformer: Sendable {
    /// Policy frozen into each prepared plan.
    public let options: DocumentTransformOptions
    /// Resource bounds frozen into each prepared plan.
    public let limits: DocumentTransformLimits
    /// Configure planning; execution always uses the supplied plan settings.
    public init(options: DocumentTransformOptions = .init(), limits: DocumentTransformLimits = .init()) {
        self.options = options; self.limits = limits
    }

    /// Preflight configuration, input completeness, topology depth, payloads and
    /// retention policy. No partial plan is returned. Native extension payloads
    /// are preserved; source-backed front matter is materialized without decoding YAML/TOML.
    public func prepare(_ services: DocumentServices,
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<DocumentTransformPlan> {
        prepareDocument(services, headings: nil, scope: .document, destination: nil, cancellation: cancellation)
    }

    /// Preflight an explicit level change in the original semantic scope. Refuse
    /// foreign scopes, selections inside opaque content and out-of-range targets without publishing a
    /// partial plan. Unselected content is retained in the complete result.
    public func prepare(_ services: DocumentServices, headings change: HeadingLevelChange,
                        scope: HeadingTransformScope = .document,
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<DocumentTransformPlan> {
        prepareDocument(services, headings: change, scope: scope, destination: nil, cancellation: cancellation)
    }

    /// Admit the complete input before invoking a pure mapper once per eligible
    /// node, in original preorder. Execution never invokes the mapper again.
    public func prepare(_ services: DocumentServices, destinations mapper: @escaping @Sendable (DocumentDestinationContext) -> DocumentDestinationDecision,
                        scope: DocumentTransformScope = .document, policy: DestinationURIPolicy = .init(),
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<DocumentTransformPlan> {
        prepareDocument(services, headings: nil, scope: .document,
                        destination: .init(scope: scope, policy: policy, mapper: mapper), cancellation: cancellation)
    }

    private func prepareDocument(_ services: DocumentServices, headings change: HeadingLevelChange?,
                                 scope: HeadingTransformScope, destination: DestinationRequest?,
                                 cancellation: @escaping @Sendable () -> Bool) -> DocumentTransformResult<DocumentTransformPlan> {
        var control = TransformControl(limits: limits, cancellation: cancellation)
        do {
            try control.admit(services.snapshot)
            // Validate all input/policy/semantic materialization before caller code.
            try transformScan(services.snapshot, control: &control) { index, _, control in
                _ = try transformData(services, index: index, options: options, control: &control, reporting: false)
            }
            let (levels, edits) = try change.map {
                try prepareHeadingEdits(services, change: $0, scope: scope, control: &control)
            } ?? ([:], [])
            let (destinations, destinationEdits) = try destination.map {
                try prepareDestinationEdits(services, request: $0, control: &control)
            } ?? ([:], [])
            try transformScan(services.snapshot, control: &control) { index, _, control in
                try transformNotes(services, index: index, control: &control)
                if let level = levels[index], case .heading(let original) = services.snapshot.nodes[index].data {
                    control.note("transform.heading-level-changed", action: .changed, origin: services.handle(index),
                                 message: "Heading level changed from \(original) to \(level).")
                }
                if destinations[index] != nil {
                    control.note("transform.destination-changed", action: .changed, origin: services.handle(index))
                }
            }
            try control.tick()
            let plan = DocumentTransformPlan(input: services, options: options, limits: limits, report: control.report,
                                             headingLevels: levels, destinations: destinations, destinationEdits: destinationEdits, headingEdits: edits)
            return .init(value: plan, status: .complete, report: control.report)
        } catch { return control.failure(error) }
    }

    /// Execute against the exact admitted view. A newly created view over equal
    /// bytes is foreign; a value copy of the original view is accepted. Plan policy
    /// and limits govern execution, independently of this transformer's settings.
    public func execute(_ plan: DocumentTransformPlan, on services: DocumentServices,
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<TransformedDocument> {
        var control = TransformControl(limits: plan.limits, cancellation: cancellation, report: plan.report)
        do {
            guard services.root == plan.inputRoot else { throw TransformStop(.refused, "transform.foreign-view") }
            let source = services.snapshot
            try control.admit(source)
            var nodes: [Node] = [], order: [Int] = []
            // Flat topology is preserved, including valid non-preorder storage.
            // Fill by index after a bounded preorder scan prepares semantic payloads.
            var data: [Int: NodeData] = [:]
            try transformScan(source, control: &control) { index, _, control in
                var original = try transformData(services, index: index, options: plan.options, control: &control, reporting: false)
                if let value = plan.destinations[index] {
                    try control.text(value)
                    switch original {
                    case .link(_, let title): original = .link(destination: value, title: title)
                    case .image(_, let title): original = .image(destination: value, title: title)
                    default: throw TransformStop(.refused, "transform.invalid-tree")
                    }
                }
                if let level = plan.headingLevels[index] {
                    try control.tick()
                    data[index] = .heading(level: level)
                } else { data[index] = original }
                order.append(index)
            }
            for index in source.nodes.indices {
                try control.tick()
                guard let payload = data[index] else { throw TransformStop(.refused, "transform.invalid-tree") }
                let old = source.nodes[index]
                nodes.append(Node(data: payload, range: SourceRange(0, 0),
                                  firstChild: old.firstChild, nextSibling: old.nextSibling))
            }
            // Document validation is synchronous and non-interruptible. Reserve
            // linear node/table work first; poll immediately before and afterwards.
            try control.tick(source.nodes.count)
            let document = try Document(source: [], nodes: nodes, customLeafFallbacks: source.customLeafFallbacks,
                                        renderingPolicy: source.renderingPolicy)
            try control.tick()
            let view = DocumentServices(document)
            var origins: [DocumentTransformOrigin] = []
            for index in order {
                try control.tick()
                origins.append(.init(generated: view.handle(index), original: services.handle(index)))
            }
            try control.tick()
            return .init(value: .init(document: document, services: view, origins: origins), status: .complete, report: control.report)
        } catch { return control.failure(error) }
    }

    /// Plan and execute a semantic copy; each phase has an independent budget.
    public func copy(_ services: DocumentServices,
                     cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<TransformedDocument> {
        let prepared = prepare(services, cancellation: cancellation)
        guard let plan = prepared.value else { return .init(value: nil, status: prepared.status, report: prepared.report) }
        return execute(plan, on: services, cancellation: cancellation)
    }

    /// Plan and execute a scoped heading adjustment under the same validation,
    /// ownership, provenance, retention and independent per-phase budget contract.
    public func adjustHeadings(_ services: DocumentServices, using change: HeadingLevelChange,
                               scope: HeadingTransformScope = .document,
                               cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<TransformedDocument> {
        let prepared = prepare(services, headings: change, scope: scope, cancellation: cancellation)
        guard let plan = prepared.value else { return .init(value: nil, status: prepared.status, report: prepared.report) }
        return execute(plan, on: services, cancellation: cancellation)
    }

    /// Plan and execute decoded link/image mapping with explicit URI admission.
    public func mapDestinations(_ services: DocumentServices,
                                scope: DocumentTransformScope = .document, policy: DestinationURIPolicy = .init(),
                                cancellation: @escaping @Sendable () -> Bool = { false },
                                mapper: @escaping @Sendable (DocumentDestinationContext) -> DocumentDestinationDecision) -> DocumentTransformResult<TransformedDocument> {
        let prepared = prepare(services, destinations: mapper, scope: scope, policy: policy, cancellation: cancellation)
        guard let plan = prepared.value else { return .init(value: nil, status: prepared.status, report: prepared.report) }
        return execute(plan, on: services, cancellation: cancellation)
    }

}

internal struct TransformStop: Error {
    let status: DocumentTransformStatus
    let code: String
    let origin: DocumentNodeHandle?
    init(_ status: DocumentTransformStatus, _ code: String, origin: DocumentNodeHandle? = nil) {
        self.status = status; self.code = code; self.origin = origin
    }
}

internal struct TransformControl {
    let limits: DocumentTransformLimits
    let cancellation: @Sendable () -> Bool
    var report = DocumentTransformReport()
    var work = 0, payload = 0
    mutating func admit(_ document: Document) throws {
        guard limits.valid else { throw TransformStop(.refused, "transform.invalid-limits") }
        try tick()
        guard document.source.count <= limits.maximumSourceBytes else { throw TransformStop(.limited, "transform.limit.source") }
        guard document.nodes.count <= limits.maximumNodes else { throw TransformStop(.limited, "transform.limit.nodes") }
        guard document.diagnostics.isEmpty else { throw TransformStop(.refused, "transform.incomplete-input") }
    }
    mutating func tick(_ cost: Int = 1) throws {
        if cancellation() { throw TransformStop(.cancelled, "transform.cancelled") }
        guard cost >= 0, cost <= limits.maximumWork - work else { throw TransformStop(.limited, "transform.limit.work") }
        work += cost
    }
    mutating func bytes(_ count: Int) throws {
        try tick(count)
        guard count <= limits.maximumPayloadBytes - payload else { throw TransformStop(.limited, "transform.limit.payload") }
        payload += count
    }
    mutating func text(_ text: String) throws { try bytes(text.utf8.count) }
    mutating func note(_ code: String, action: DocumentTransformDiagnostic.Action, origin: DocumentNodeHandle?, message: String? = nil) {
        report.diagnosticCount += 1
        if report.diagnostics.count < limits.maximumDiagnostics {
            report.diagnostics.append(.init(code: code, action: action, message: message ?? transformMessage(code), origin: origin))
        }
    }
    mutating func failure<T>(_ error: any Error) -> DocumentTransformResult<T> {
        let stop = error as? TransformStop ?? TransformStop(.refused, "transform.invalid-payload")
        note(stop.code, action: .refused, origin: stop.origin)
        return .init(value: nil, status: stop.status, report: report)
    }
    mutating func value(_ value: SyntaxValue, depth: Int = 0) throws {
        try tick()
        guard depth <= limits.maximumDepth else { throw TransformStop(.limited, "transform.limit.depth") }
        switch value {
        case .string(let text): try self.text(text)
        case .integer: try bytes(8)
        case .boolean: try bytes(1)
        case .array(let array):
            try bytes(array.count)
            for item in array { try self.value(item, depth: depth + 1) }
        case .object(let object): try attributes(object, depth: depth + 1)
        }
    }
    mutating func attributes(_ attributes: [String: SyntaxValue], depth: Int = 0) throws {
        try tick()
        guard depth <= limits.maximumDepth else { throw TransformStop(.limited, "transform.limit.depth") }
        try bytes(attributes.count)
        // Bound key sorting before allocation/comparison, including long common
        // prefixes: each key's bytes are charged once for every merge-sort level.
        var levels = 1, remaining = attributes.count
        while remaining > 1 { levels += 1; remaining /= 2 }
        for key in attributes.keys {
            for _ in 0..<levels { try tick(key.utf8.count) }
        }
        for key in attributes.keys.sorted() {
            try text(key)
            if let value = attributes[key] { try self.value(value, depth: depth) }
        }
    }
}

/// Iterative tree walk with a depth-sized sibling stack, not a width-sized child array.
internal func transformScan(_ document: Document, from root: Int = 0, excludingOpaque: Bool = false,
                           control: inout TransformControl,
                           _ body: (Int, Int?, inout TransformControl) throws -> Void) throws {
    var next: (Int, Int?, Int)? = (root, nil, 0), siblings: [(Int, Int?, Int)] = []
    while let (index, parent, depth) = next {
        try control.tick()
        guard depth <= control.limits.maximumDepth else { throw TransformStop(.limited, "transform.limit.depth") }
        try body(index, parent, &control)
        let node = document.nodes[index]
        var descend = true
        if excludingOpaque, case .custom(let kind, _, _) = node.data {
            try control.tick(kind.name.utf8.count)
            // Native body containers have declared Markdown structure. Other
            // custom payloads, including math/metadata/titles, remain opaque.
            descend = NativeExtensions.markdownBodyKinds.contains(kind)
        }
        let sibling = index == root ? nil : node.nextSibling
        if descend, let child = node.firstChild {
            if let sibling { siblings.append((sibling, parent, depth)) }
            next = (child, index, depth + 1)
        } else if let sibling { next = (sibling, parent, depth) }
        else { next = siblings.popLast() }
    }
}

private func prepareHeadingEdits(_ services: DocumentServices, change: HeadingLevelChange,
                                 scope: HeadingTransformScope, control: inout TransformControl) throws -> ([Int: Int], [DocumentHeadingEdit]) {
    try control.tick()
    switch change {
    case .shift(let delta):
        guard (-5...5).contains(delta) else { throw TransformStop(.refused, "transform.invalid-heading-change") }
    case .mapping(let mapping):
        guard mapping.count <= 6 else { throw TransformStop(.refused, "transform.invalid-heading-change") }
        for key in mapping.keys.sorted() {
            try control.tick()
            guard (1...6).contains(key), let value = mapping[key], (1...6).contains(value) else {
                throw TransformStop(.refused, "transform.invalid-heading-change")
            }
        }
    }
    let document = services.snapshot
    let roots = try transformScopeRoots(services, scope: .init(scope), category: "heading", control: &control)
    var levels: [Int: Int] = [:], edits: [DocumentHeadingEdit] = []
    for root in roots {
        try transformScan(document, from: root, excludingOpaque: true, control: &control) { index, _, control in
            guard case .heading(let original) = document.nodes[index].data else { return }
            try control.tick()
            let level: Int
            switch change {
            case .shift(let delta): level = original + delta // Delta already bounded to -5...5.
            case .mapping(let mapping): level = mapping[original] ?? original
            }
            guard (1...6).contains(level) else {
                throw TransformStop(.refused, "transform.heading-level-range", origin: services.handle(index))
            }
            if level != original {
                try control.tick()
                levels[index] = level
                edits.append(.init(heading: services.handle(index), originalLevel: original, level: level))
            }
        }
    }
    return (levels, edits)
}

internal func transformScopeRoots(_ services: DocumentServices, scope: DocumentTransformScope,
                                  category: String, control: inout TransformControl) throws -> [Int] {
    switch scope {
    case .document: return [0]
    case .subtree(let handle): return [try transformScopeNode(services, handle: handle, category: category, control: &control).0]
    case .section(let handle, let includeSubsections):
        let (heading, parent) = try transformScopeNode(services, handle: handle, category: category, control: &control)
        let document = services.snapshot
        guard case .heading(let level) = document.nodes[heading].data, let parent else {
            throw TransformStop(.refused, "transform.invalid-\(category)-scope", origin: handle)
        }
        var roots: [Int] = [], sibling = document.nodes[parent].firstChild, found = false
        while let index = sibling {
            try control.tick()
            if index == heading { found = true }
            else if found, case .heading(let next) = document.nodes[index].data,
                    !includeSubsections || next <= level { break }
            if found { roots.append(index) }
            sibling = document.nodes[index].nextSibling
        }
        return roots
    }
}

private func transformScopeNode(_ services: DocumentServices, handle: DocumentNodeHandle, category: String,
                                control: inout TransformControl) throws -> (Int, Int?) {
    try control.tick()
    let index: Int
    do { index = try services.validatedIndex(of: handle) }
    catch { throw TransformStop(.refused, "transform.invalid-\(category)-scope") }
    var found = false, parent: Int?
    try transformScan(services.snapshot, excludingOpaque: true, control: &control) { candidate, ancestor, _ in
        if candidate == index { found = true; parent = ancestor }
    }
    guard found else { throw TransformStop(.refused, "transform.opaque-\(category)-scope", origin: handle) }
    return (index, parent)
}

/// Record only after preflight, preserving preorder even when changes were planned later.
internal func transformNotes(_ services: DocumentServices, index: Int, control: inout TransformControl) throws {
    let node = services.snapshot.nodes[index], origin = services.handle(index)
    switch node.data {
    case .htmlInline, .htmlBlock: control.note("transform.raw-html-retained", action: .retained, origin: origin)
    case .custom(let kind, _, let attributes):
        try control.tick(kind.name.utf8.count)
        if kind == FrontMatter.kind, attributes["content"] == nil {
            control.note("transform.front-matter-materialized", action: .normalized, origin: origin)
        } else if !NativeExtensions.nodeKinds.contains(kind) {
            control.note("transform.custom-node-retained", action: .retained, origin: origin)
        }
    default: break
    }
}

internal func transformData(_ services: DocumentServices, index: Int, options: DocumentTransformOptions,
                           control: inout TransformControl, reporting: Bool) throws -> NodeData {
    let document = services.snapshot, node = document.nodes[index], origin = services.handle(index)
    var data = node.data
    switch data {
    case .htmlInline, .htmlBlock:
        guard options.rawHTML == .retain else { throw TransformStop(.refused, "transform.raw-html", origin: origin) }
        if reporting { control.note("transform.raw-html-retained", action: .retained, origin: origin) }
    case .custom(let kind, let role, let attributes):
        // Admit names before hashing/comparing them during extension dispatch.
        try control.text(kind.name)
        if kind == FrontMatter.kind {
            // The shared metadata reader hashes its small fixed key set. Refuse
            // oversized/unknown layouts before dispatching to that reader.
            guard attributes.count <= 2, attributes.keys.allSatisfy({ $0.utf8.count <= 7 }) else {
                throw TransformStop(.refused, "transform.invalid-payload", origin: origin)
            }
            // Admit either representation before materializing a new metadata
            // dictionary or decoding original bytes. String retention itself is COW.
            let contentBytes: Int
            if let value = attributes["content"] {
                guard case .string(let text) = value else {
                    throw TransformStop(.refused, "transform.invalid-payload", origin: origin)
                }
                contentBytes = text.utf8.count
            } else if case .one(let range) = node.segments { contentBytes = range.count }
            else { throw TransformStop(.refused, "transform.invalid-payload", origin: origin) }
            guard contentBytes <= control.limits.maximumPayloadBytes - control.payload else {
                throw TransformStop(.limited, "transform.limit.payload", origin: origin)
            }
            try control.tick(contentBytes)
            let format: String, content: String
            do { (format, content) = try markdownFrontMatter(document, at: index) }
            catch { throw TransformStop(.refused, "transform.invalid-payload", origin: origin) }
            data = .custom(kind: kind, role: role, attributes: ["format": .string(format), "content": .string(content)])
            if reporting, attributes["content"] == nil {
                control.note("transform.front-matter-materialized", action: .normalized, origin: origin)
            }
        } else if !NativeExtensions.nodeKinds.contains(kind) {
            guard options.unknownCustomNodes == .retain else { throw TransformStop(.refused, "transform.custom-node", origin: origin) }
            if reporting { control.note("transform.custom-node-retained", action: .retained, origin: origin) }
        }
    default: break
    }
    try chargeTransformData(data, fallback: document.customLeafFallbacks[index], includeKind: false, control: &control)
    return data
}

internal func chargeTransformData(_ data: NodeData, fallback: String?, includeKind: Bool = true,
                                  control: inout TransformControl) throws {
    switch data {
    case .text(let s), .code(let s), .htmlInline(let s): try control.text(s)
    case .codeBlock(let info, let literal): try control.text(info ?? ""); try control.text(literal)
    case .htmlBlock(let block): try control.text(block.literal)
    case .link(let destination, let title), .image(let destination, let title):
        try control.text(destination); try control.text(title ?? "")
    case .referenceDefinition(let definition):
        try control.text(definition.rawLabel); try control.text(definition.rawDestination); try control.text(definition.rawTitle ?? "")
    case .table(let table): try control.bytes(table.alignments.count)
    case .custom(let kind, _, let attributes):
        if includeKind { try control.text(kind.name) }
        try control.attributes(attributes)
    default: break
    }
    if let fallback { try control.text(fallback) }
}

private func transformMessage(_ code: String) -> String {
    switch code {
    case "combine.foreign-view": "The ordered input views differ from the prepared combination."
    case "combine.invalid-metadata-selection": "The selected metadata input index is outside the input list."
    case "combine.metadata-selection": "The selected input must have exactly one root metadata block."
    case "combine.multiple-metadata": "Multiple selected metadata blocks require an explicit selection or omission."
    case "combine.metadata-position", "combine.invalid-metadata": "Metadata must be a document-level leaf."
    case "combine.rendering-policy": "Different input rendering policies require an explicit output policy."
    case "combine.selection-context": "The selected node cannot stand alone as a document block."
    case "combine.invalid-footnote": "A typed footnote has an invalid label or attribute layout."
    case "combine.ambiguous-footnote": "An input has duplicate definitions under parser label equivalence."
    case "combine.missing-footnote": "A selected typed reference has no originating definition."
    case "combine.opaque-footnote": "A typed footnote under an opaque custom ancestor cannot be reconciled."
    case "combine.overlapping-dependency": "A required definition encloses selected content; combination would widen or duplicate the scope."
    case "combine.internal-fragment": "The selected fragment policy refuses fragment-only destinations."
    case "combine.binding-mismatch": "Combined references do not bind to their originating definitions."
    case "transform.foreign-view": "The plan belongs to another document services view."
    case "transform.invalid-heading-change": "Heading shifts must be in -5...5 and mapping keys/targets in 1...6."
    case "transform.invalid-heading-scope": "The scope must belong to this view; a section must start at a heading."
    case "transform.opaque-heading-scope": "The selected node is inside an opaque custom subtree."
    case "transform.heading-level-range": "A selected heading would leave the supported level range 1...6."
    case "transform.heading-level-changed": "The caller requested a heading-level change."
    case "transform.destination-changed": "The caller requested a decoded destination replacement."
    case "transform.invalid-uri-policy": "URI scheme policy exceeds the admitted configuration bounds."
    case "transform.unsafe-destination": "An existing destination is not admitted by the selected URI policy."
    case "transform.unsafe-replacement": "A replacement destination is not admitted by the selected URI policy."
    case "transform.destination-refused": "The caller refused a destination mapping."
    case "transform.invalid-destination-scope", "transform.invalid-combination-scope": "The scope is foreign or does not start at an eligible section."
    case "transform.opaque-destination-scope", "transform.opaque-combination-scope": "The scope is below an opaque custom barrier."
    case "transform.invalid-limits": "Transformation limits contain invalid values."
    case "transform.incomplete-input": "Input has parser diagnostics; a complete snapshot is required."
    case "transform.raw-html": "Raw HTML requires explicit retention."
    case "transform.custom-node": "Unknown custom nodes require explicit retention."
    case "transform.raw-html-retained": "Raw HTML was retained verbatim without sanitization."
    case "transform.custom-node-retained": "Opaque custom content was retained without interpretation."
    case "transform.front-matter-materialized": "Original front matter was materialized as source-free verbatim content."
    case "transform.invalid-tree": "The prepared tree could not be reconstructed."
    case "transform.invalid-payload": "The input payload cannot be represented in a source-free snapshot."
    case "transform.cancelled": "The caller cancelled the transformation."
    default: "Transformation stopped at a declared resource bound."
    }
}
