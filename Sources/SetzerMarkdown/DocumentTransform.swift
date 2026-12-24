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
    fileprivate var valid: Bool {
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
    /// Retained findings in input preorder followed by any terminal failure.
    public fileprivate(set) var diagnostics: [DocumentTransformDiagnostic] = []
    /// All decisions, including entries beyond the storage cap.
    public fileprivate(set) var diagnosticCount: Int = 0
    /// Whether every recorded decision is retained.
    public var diagnosticsComplete: Bool { diagnosticCount == diagnostics.count }
    fileprivate init() {}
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

/// A read-only, preflighted whole-document copy. It retains its immutable input
/// view and policy, not mutable tree access. Future operations build on this boundary.
public struct DocumentTransformPlan: Sendable {
    fileprivate let input: DocumentServices
    fileprivate let options: DocumentTransformOptions
    fileprivate let limits: DocumentTransformLimits
    fileprivate let report: DocumentTransformReport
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

/// Portable synchronous transformation foundation. Planning currently supports
/// a whole-document semantic copy; heading, destination and combination operations
/// are separate work packages. There is no I/O, source splice or mutable-tree API.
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
        var control = TransformControl(limits: limits, cancellation: cancellation)
        do {
            try control.admit(services.snapshot)
            try transformScan(services.snapshot, control: &control) { index, control in
                _ = try transformData(services, index: index, options: options, control: &control, reporting: true)
            }
            try control.tick()
            let plan = DocumentTransformPlan(input: services, options: options, limits: limits, report: control.report)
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
            try transformScan(source, control: &control) { index, control in
                data[index] = try transformData(services, index: index, options: plan.options, control: &control, reporting: false)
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
}

private struct TransformStop: Error {
    let status: DocumentTransformStatus
    let code: String
    let origin: DocumentNodeHandle?
    init(_ status: DocumentTransformStatus, _ code: String, origin: DocumentNodeHandle? = nil) {
        self.status = status; self.code = code; self.origin = origin
    }
}

private struct TransformControl {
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
    mutating func note(_ code: String, action: DocumentTransformDiagnostic.Action, origin: DocumentNodeHandle?) {
        report.diagnosticCount += 1
        if report.diagnostics.count < limits.maximumDiagnostics {
            report.diagnostics.append(.init(code: code, action: action, message: transformMessage(code), origin: origin))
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
private func transformScan(_ document: Document, control: inout TransformControl,
                           _ body: (Int, inout TransformControl) throws -> Void) throws {
    var next: (Int, Int)? = (0, 0), siblings: [(Int, Int)] = []
    while let (index, depth) = next {
        try control.tick()
        guard depth <= control.limits.maximumDepth else { throw TransformStop(.limited, "transform.limit.depth") }
        try body(index, &control)
        let node = document.nodes[index]
        if let child = node.firstChild {
            if let sibling = node.nextSibling { siblings.append((sibling, depth)) }
            next = (child, depth + 1)
        } else if let sibling = node.nextSibling { next = (sibling, depth) }
        else { next = siblings.popLast() }
    }
}

private func transformData(_ services: DocumentServices, index: Int, options: DocumentTransformOptions,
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
        let native: Set<NodeKind> = [FrontMatter.kind, Footnotes.definitionKind, Footnotes.referenceKind,
                                    Math.blockKind, Math.inlineKind, Alert.kind, Callout.kind, Callout.titleKind]
        if kind == FrontMatter.kind {
            // The shared metadata reader hashes its small fixed key set. Refuse
            // oversized/unknown layouts before dispatching to that reader.
            guard attributes.count <= 2, attributes.keys.allSatisfy({ $0.utf8.count <= 7 }) else {
                throw TransformStop(.refused, "transform.invalid-payload", origin: origin)
            }
            // Check the raw content bound before FrontMatter allocates its copy.
            if attributes["content"] == nil, case .one(let range) = node.segments {
                guard range.count <= control.limits.maximumPayloadBytes - control.payload else {
                    throw TransformStop(.limited, "transform.limit.payload", origin: origin)
                }
                try control.tick(range.count)
            }
            let (format, content) = try markdownFrontMatter(document, at: index)
            data = .custom(kind: kind, role: role, attributes: ["format": .string(format), "content": .string(content)])
            if reporting, attributes["content"] == nil {
                control.note("transform.front-matter-materialized", action: .normalized, origin: origin)
            }
        } else if !native.contains(kind) {
            guard options.unknownCustomNodes == .retain else { throw TransformStop(.refused, "transform.custom-node", origin: origin) }
            if reporting { control.note("transform.custom-node-retained", action: .retained, origin: origin) }
        }
    default: break
    }
    switch data {
    case .text(let s), .code(let s), .htmlInline(let s): try control.text(s)
    case .codeBlock(let info, let literal): try control.text(info ?? ""); try control.text(literal)
    case .htmlBlock(let block): try control.text(block.literal)
    case .link(let destination, let title), .image(let destination, let title):
        try control.text(destination); try control.text(title ?? "")
    case .referenceDefinition(let definition):
        try control.text(definition.rawLabel); try control.text(definition.rawDestination); try control.text(definition.rawTitle ?? "")
    case .table(let table): try control.bytes(table.alignments.count)
    case .custom(_, _, let attributes):
        try control.attributes(attributes)
    default: break
    }
    if let fallback = document.customLeafFallbacks[index] { try control.text(fallback) }
    return data
}

private func transformMessage(_ code: String) -> String {
    switch code {
    case "transform.foreign-view": "The plan belongs to another document services view."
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
