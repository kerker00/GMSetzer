public import SetzerSyntax
import SetzerExtensions

/// One ordered input slot. Repeating a view intentionally copies its content again
/// with a separate footnote namespace; original handles still identify that view.
public struct DocumentCombinationInput: Sendable {
    /// Immutable original view, retained by a prepared plan.
    public let services: DocumentServices
    /// Original block/section scope; whole-document selection includes metadata.
    public let scope: DocumentTransformScope
    /// Select content without extracting original byte ranges.
    public init(_ services: DocumentServices, scope: DocumentTransformScope = .document) {
        self.services = services; self.scope = scope
    }
}

/// Document-level metadata handling; there is no YAML/TOML object merge.
public enum CombinationMetadataPolicy: Sendable, Hashable {
    /// Keep a single selected metadata block; refuse multiple selected blocks.
    case refuseMultiple
    /// Explicitly omit every selected metadata block.
    case omit
    /// Choose the sole root metadata block of this zero-based input, even when
    /// outside its content scope. Explicitly omit other selected metadata.
    case select(input: Int)
}

/// Fragment-only destinations need a caller decision; no slug/ID is inferred.
public enum CombinationFragmentPolicy: Sendable, Hashable {
    /// Keep decoded destinations verbatim and report that no target repair occurs.
    case preserve
    /// Refuse typed link/image destinations beginning with #. Opaque HTML/custom
    /// strings remain outside inspection and keep their separate retention policy.
    case refuseInternal
}

/// Whole-document combination choices, frozen in the plan.
public struct DocumentCombinationOptions: Sendable, Hashable {
    /// Selected document-level metadata policy.
    public var metadata: CombinationMetadataPolicy
    /// Explicit handling of fragment-only destinations.
    public var fragments: CombinationFragmentPolicy
    /// Nil requires identical input rendering policies. An explicit value selects
    /// the combined document's HTML flags without rewriting semantic content.
    public var renderingPolicy: RenderingPolicy?
    /// Metadata is hoisted to the new document start; body input order is preserved.
    public init(metadata: CombinationMetadataPolicy = .refuseMultiple,
                fragments: CombinationFragmentPolicy = .preserve, renderingPolicy: RenderingPolicy? = nil) {
        self.metadata = metadata; self.fragments = fragments; self.renderingPolicy = renderingPolicy
    }
}

/// One deterministic footnote-label collision repair.
public struct DocumentFootnoteRename: Sendable, Hashable {
    /// Zero-based input slot, including intentional repeated views.
    public let inputIndex: Int
    /// Original definition handle.
    public let definition: DocumentNodeHandle
    /// Original raw definition label.
    public let original: String
    /// Fresh ASCII gms-input-attempt label; all corresponding typed calls change.
    public let replacement: String
}

/// Immutable admitted combination; no caller callback or partial tree is retained.
public struct DocumentCombinationPlan: Sendable {
    internal let inputs: [DocumentCombinationInput]
    internal let records: [CombinationRecord]
    internal let limits: DocumentTransformLimits
    internal let report: DocumentTransformReport
    internal let payloadBytes: Int
    internal let renderingPolicy: RenderingPolicy
    internal let bindings: [Int: Int]
    /// Complete original roots in explicit input order, including repeated views.
    public let inputRoots: [DocumentNodeHandle]
    /// Complete collision repairs, independent of bounded diagnostic storage.
    public let footnoteRenames: [DocumentFootnoteRename]
}

/// Explicit provenance for a copied non-root node.
public struct DocumentCombinationOrigin: Sendable, Hashable {
    /// Node owned by the new combination view.
    public let generated: DocumentNodeHandle
    /// Original node handle in the specified input slot.
    public let original: DocumentNodeHandle
    /// Zero-based input slot, disambiguating intentional repeated views.
    public let inputIndex: Int
}

/// The combined source-free snapshot. Its synthesized root has multiple input
/// origins, represented separately rather than inventing one source range/node.
public struct CombinedDocument: Sendable {
    /// New immutable, structurally validated tree with empty source/tokens/ranges.
    public let document: Document
    /// Owning view for generated handles.
    public let services: DocumentServices
    /// One mapping per generated non-root node, in output preorder.
    public let origins: [DocumentCombinationOrigin]
    /// Input document roots, in slot order; the generated root has no single origin.
    public let sourceRoots: [DocumentNodeHandle]
}

extension DocumentTransformer {
    /// Preflight ordered blocks/sections/documents, close typed footnote dependencies
    /// and freeze deterministic collision repairs. Only complete plans are returned.
    public func prepareCombination(_ inputs: [DocumentCombinationInput],
                                   options combination: DocumentCombinationOptions = .init(),
                                   cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<DocumentCombinationPlan> {
        var control = TransformControl(limits: limits, cancellation: cancellation)
        do {
            guard limits.valid else { throw TransformStop(.refused, "transform.invalid-limits") }
            try control.tick()
            guard inputs.count <= limits.maximumNodes else { throw TransformStop(.limited, "transform.limit.nodes") }
            try admitCombination(inputs.map(\.services), control: &control)
            if case .select(let index) = combination.metadata, !inputs.indices.contains(index) {
                throw TransformStop(.refused, "combine.invalid-metadata-selection")
            }
            var sources: [CombinationSource] = []
            var reserved = Set<ReferenceLabel>()
            for input in inputs {
                var source = try CombinationSource(input: input, control: &control)
                try source.select(control: &control)
                for key in source.definitions.keys { try control.tick(); reserved.insert(key) }
                sources.append(source)
            }
            let rendering = combination.renderingPolicy ?? inputs.first?.services.snapshot.renderingPolicy ?? []
            if combination.renderingPolicy == nil {
                for input in inputs {
                    try control.tick()
                    guard input.services.snapshot.renderingPolicy == rendering else { throw TransformStop(.refused, "combine.rendering-policy") }
                }
            }
            let metadata = try selectedMetadata(sources, policy: combination.metadata, control: &control)
            var records: [CombinationRecord] = [], renames: [DocumentFootnoteRename] = [], used = Set<ReferenceLabel>()
            var names: [[ReferenceLabel: String]] = []
            for slot in sources.indices {
                var changed: [ReferenceLabel: String] = [:], attempt = 1
                let source = sources[slot]
                for root in source.roots {
                    try transformScan(source.document, from: root, control: &control) { index, _, control in
                        guard source.document.nodes[index].kind == Footnotes.definitionKind,
                              let old = source.labels[index] else { return }
                        try control.tick(old.utf8.count)
                        let key = InlineDecoding.label(old)
                        guard !used.insert(key).inserted else { return }
                        var candidate: String, fresh: ReferenceLabel
                        repeat {
                            try control.tick()
                            candidate = "gms-\(slot + 1)-\(attempt)"
                            fresh = InlineDecoding.label(candidate)
                            guard attempt < Int.max else { throw TransformStop(.limited, "transform.limit.work") }
                            attempt += 1
                        } while reserved.contains(fresh)
                        reserved.insert(fresh); used.insert(fresh); changed[key] = candidate
                        try control.text(candidate)
                        renames.append(.init(inputIndex: slot, definition: source.input.services.handle(index), original: old, replacement: candidate))
                    }
                }
                names.append(changed)
            }
            if let metadata {
                try appendCombinationNode(metadata.node, parent: 0, depth: 1, slot: metadata.slot,
                    source: sources[metadata.slot], names: names[metadata.slot], metadata: metadata,
                    combination: combination, transform: options, records: &records, control: &control, hoistedMetadata: true)
            }
            for slot in sources.indices {
                for root in sources[slot].roots {
                    try appendCombinationNode(root, parent: 0, depth: 1, slot: slot, source: sources[slot], names: names[slot],
                        metadata: metadata, combination: combination, transform: options, records: &records, control: &control)
                }
            }
            let bindings = try combinationBindings(records, sources: sources, control: &control)
            let inputRoots = inputs.map { $0.services.root }
            try control.tick()
            let plan = DocumentCombinationPlan(inputs: inputs, records: records, limits: limits, report: control.report,
                payloadBytes: control.payload, renderingPolicy: rendering, bindings: bindings, inputRoots: inputRoots, footnoteRenames: renames)
            return .init(value: plan, status: .complete, report: control.report)
        } catch { return control.failure(error) }
    }

    /// Execute against exact original views in slot order. Limits are independently
    /// applied; the immutable plan never re-discovers content or invents provenance.
    public func execute(_ plan: DocumentCombinationPlan, on services: [DocumentServices],
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<CombinedDocument> {
        var control = TransformControl(limits: plan.limits, cancellation: cancellation, report: plan.report)
        do {
            guard services.count == plan.inputs.count else { throw TransformStop(.refused, "combine.foreign-view") }
            for slot in services.indices {
                try control.tick()
                guard services[slot].root == plan.inputs[slot].services.root else { throw TransformStop(.refused, "combine.foreign-view") }
            }
            try admitCombination(services, control: &control)
            // Frozen immutable payload was admitted during planning; reserve that
            // complete logical charge before constructing output. No callbacks recur.
            try control.bytes(plan.payloadBytes)
            var builder = DocumentBuilder(source: [])
            builder.renderingPolicy = plan.renderingPolicy
            for record in plan.records {
                try control.tick()
                try builder.append(record.data, range: SourceRange(0, 0), fallbackLiteral: record.fallback, to: record.parent)
            }
            try control.tick(plan.records.count + 1)
            let document = try builder.build()
            try control.tick()
            try verifyCombinationBindings(document, expected: plan.bindings, control: &control)
            let view = DocumentServices(document)
            var origins: [DocumentCombinationOrigin] = []
            for (offset, record) in plan.records.enumerated() {
                try control.tick()
                origins.append(.init(generated: view.handle(offset + 1), original: services[record.slot].handle(record.original), inputIndex: record.slot))
            }
            let sourceRoots = services.map(\.root)
            try control.tick()
            return .init(value: .init(document: document, services: view, origins: origins, sourceRoots: sourceRoots), status: .complete, report: control.report)
        } catch { return control.failure(error) }
    }

    /// Prepare and execute a complete ordered combination. No I/O or metadata merge.
    public func combine(_ inputs: [DocumentCombinationInput], options: DocumentCombinationOptions = .init(),
                        cancellation: @escaping @Sendable () -> Bool = { false }) -> DocumentTransformResult<CombinedDocument> {
        let prepared = prepareCombination(inputs, options: options, cancellation: cancellation)
        guard let plan = prepared.value else { return .init(value: nil, status: prepared.status, report: prepared.report) }
        return execute(plan, on: inputs.map(\.services), cancellation: cancellation)
    }
}

internal struct CombinationRecord: Sendable {
    let data: NodeData
    let parent: Int
    let slot: Int
    let original: Int
    let fallback: String?
}

private func admitCombination(_ inputs: [DocumentServices], control: inout TransformControl) throws {
    guard control.limits.valid else { throw TransformStop(.refused, "transform.invalid-limits") }
    try control.tick()
    guard inputs.count <= control.limits.maximumNodes else { throw TransformStop(.limited, "transform.limit.nodes") }
    var bytes = 0, nodes = 0
    for input in inputs {
        try control.admit(input.snapshot)
        guard input.snapshot.source.count <= control.limits.maximumSourceBytes - bytes else { throw TransformStop(.limited, "transform.limit.source") }
        bytes += input.snapshot.source.count
        guard input.snapshot.nodes.count <= control.limits.maximumNodes - nodes else { throw TransformStop(.limited, "transform.limit.nodes") }
        nodes += input.snapshot.nodes.count
    }
}

private struct CombinationSource {
    let input: DocumentCombinationInput
    var document: Document { input.services.snapshot }
    var parents: [Int?]
    var opaque: [Bool]
    var definitions: [ReferenceLabel: Int] = [:]
    var labels: [Int: String] = [:]
    var metadata: [Int] = []
    var roots: [Int] = []
    var included = Set<Int>()

    init(input: DocumentCombinationInput, control: inout TransformControl) throws {
        self.input = input
        let document = input.services.snapshot
        parents = .init(repeating: nil, count: document.nodes.count)
        opaque = .init(repeating: false, count: document.nodes.count)
        try control.tick(document.source.count)
        try transformScan(document, control: &control) { index, _, control in
            try chargeTransformData(document.nodes[index].data, fallback: document.customLeafFallbacks[index], control: &control)
        }
        try transformScan(document, control: &control) { index, parent, control in
            parents[index] = parent
            if let parent {
                opaque[index] = opaque[parent]
                if case .custom(let kind, _, _) = document.nodes[parent].data {
                    try control.tick(kind.name.utf8.count)
                    // Native Markdown bodies and structured callout titles expose typed
                    // footnotes. Math/metadata and other custom payloads do not.
                    opaque[index] = opaque[index] ||
                        (!NativeExtensions.markdownBodyKinds.contains(kind) && kind != Callout.titleKind)
                }
            }
            let node = document.nodes[index]
            if node.kind == FrontMatter.kind, parent == 0 { metadata.append(index) }
            if node.kind == Footnotes.definitionKind || node.kind == Footnotes.referenceKind {
                let label: String
                do { label = try markdownFootnoteLabel(node) }
                catch { throw TransformStop(.refused, "combine.invalid-footnote", origin: input.services.handle(index)) }
                try control.tick(label.utf8.count)
                labels[index] = label
                if node.kind == Footnotes.definitionKind {
                    let key = InlineDecoding.label(label)
                    guard definitions.updateValue(index, forKey: key) == nil else {
                        throw TransformStop(.refused, "combine.ambiguous-footnote", origin: input.services.handle(index))
                    }
                }
            }
        }
    }

    mutating func select(control: inout TransformControl) throws {
        let chosen = try transformScopeRoots(input.services, scope: input.scope, category: "combination", control: &control)
        for root in chosen {
            try control.tick()
            if root == 0 {
                var child = document.nodes[0].firstChild
                while let index = child { try control.tick(); roots.append(index); child = document.nodes[index].nextSibling }
            } else {
                let data = document.nodes[root].data
                guard data.role == .block else { throw TransformStop(.refused, "combine.selection-context", origin: input.services.handle(root)) }
                switch data {
                case .listItem, .taskListItem, .tableRow, .tableCell: throw TransformStop(.refused, "combine.selection-context", origin: input.services.handle(root))
                default: roots.append(root)
                }
            }
        }
        var required: [Int] = [], discovered = Set<Int>()
        func scan(_ root: Int, control: inout TransformControl) throws {
            try transformScan(document, from: root, control: &control) { index, _, control in
                included.insert(index)
                let node = document.nodes[index]
                if node.kind == FrontMatter.kind, node.firstChild != nil {
                    throw TransformStop(.refused, "combine.invalid-metadata", origin: input.services.handle(index))
                }
                if node.kind == Footnotes.referenceKind || node.kind == Footnotes.definitionKind {
                    guard !opaque[index] else { throw TransformStop(.refused, "combine.opaque-footnote", origin: input.services.handle(index)) }
                }
                if node.kind == Footnotes.referenceKind, let label = labels[index] {
                    try control.tick(label.utf8.count)
                    guard let target = definitions[InlineDecoding.label(label)] else { throw TransformStop(.refused, "combine.missing-footnote", origin: input.services.handle(index)) }
                    if discovered.insert(target).inserted { required.append(target) }
                }
            }
        }
        for root in roots { try scan(root, control: &control) }
        let selected = roots
        var cursor = 0
        while cursor < required.count {
            try control.tick()
            let target = required[cursor]; cursor += 1
            guard !included.contains(target) else { continue }
            roots.append(target)
            try scan(target, control: &control)
            control.note("combine.footnote-dependency", action: .normalized, origin: input.services.handle(target), message: "Included a required footnote definition outside the content scope.")
        }
        // A selected child inside a required ancestor would duplicate content or
        // silently widen the requested content scope; refuse that ambiguity.
        let rootSet = Set(roots), selectedSet = Set(selected)
        var forest: [Int] = []
        for root in roots {
            var parent = parents[root], enclosed = false
            while let index = parent {
                try control.tick()
                if rootSet.contains(index) { enclosed = true; break }
                parent = parents[index]
            }
            if enclosed && selectedSet.contains(root) { throw TransformStop(.refused, "combine.overlapping-dependency", origin: input.services.handle(root)) }
            if !enclosed { forest.append(root) }
        }
        roots = forest
    }
}

private struct CombinationMetadata {
    let slot: Int
    let node: Int
}

private func selectedMetadata(_ sources: [CombinationSource], policy: CombinationMetadataPolicy,
                              control: inout TransformControl) throws -> CombinationMetadata? {
    switch policy {
    case .omit: return nil
    case .select(let slot):
        guard sources[slot].metadata.count == 1, let node = sources[slot].metadata.first else {
            throw TransformStop(.refused, "combine.metadata-selection", origin: sources[slot].input.services.root)
        }
        return .init(slot: slot, node: node)
    case .refuseMultiple:
        var candidate: CombinationMetadata?
        for slot in sources.indices {
            for node in sources[slot].metadata {
                try control.tick()
                guard sources[slot].included.contains(node) else { continue }
                guard candidate == nil else { throw TransformStop(.refused, "combine.multiple-metadata", origin: sources[slot].input.services.handle(node)) }
                candidate = .init(slot: slot, node: node)
            }
        }
        return candidate
    }
}

private func appendCombinationNode(_ index: Int, parent: Int, depth: Int, slot: Int,
                                   source: CombinationSource, names: [ReferenceLabel: String], metadata: CombinationMetadata?,
                                   combination: DocumentCombinationOptions, transform: DocumentTransformOptions,
                                   records: inout [CombinationRecord], control: inout TransformControl,
                                   hoistedMetadata: Bool = false) throws {
    try control.tick()
    guard depth <= control.limits.maximumDepth else { throw TransformStop(.limited, "transform.limit.depth") }
    let node = source.document.nodes[index], origin = source.input.services.handle(index)
    if node.kind == FrontMatter.kind, !hoistedMetadata {
        let chosen = metadata?.slot == slot && metadata?.node == index
        if !chosen {
            if case .refuseMultiple = combination.metadata { throw TransformStop(.refused, "combine.metadata-position", origin: origin) }
            control.note("combine.metadata-omitted", action: .changed, origin: origin, message: "Omitted metadata under the explicit document-level policy.")
        }
        return
    }
    guard records.count < control.limits.maximumNodes - 1 else { throw TransformStop(.limited, "transform.limit.nodes") }
    var data = try transformData(source.input.services, index: index, options: transform, control: &control, reporting: true)
    if case .custom(let kind, let role, var attributes) = data,
       kind == Footnotes.definitionKind || kind == Footnotes.referenceKind,
       let old = source.labels[index] {
        try control.tick(old.utf8.count)
        if let replacement = names[InlineDecoding.label(old)] {
            try control.text(replacement)
            attributes["label"] = .string(replacement)
            control.note("combine.footnote-renamed", action: .changed, origin: origin, message: "Renamed a colliding footnote label and its typed calls.")
        }
        if attributes["number"] != nil || attributes["occurrence"] != nil {
            control.note("combine.footnote-numbering", action: .normalized, origin: origin, message: "Removed original-snapshot numbering; combined references determine numbering.")
        }
        attributes["number"] = nil; attributes["occurrence"] = nil
        data = .custom(kind: kind, role: role, attributes: attributes)
    }
    if case .link(let destination, _) = data { try combinationFragment(destination, policy: combination.fragments, origin: origin, control: &control) }
    if case .image(let destination, _) = data { try combinationFragment(destination, policy: combination.fragments, origin: origin, control: &control) }
    if hoistedMetadata {
        guard source.parents[index] == 0 else { throw TransformStop(.refused, "combine.metadata-position", origin: origin) }
        control.note("combine.metadata-selected", action: .normalized, origin: origin, message: "Placed the chosen verbatim metadata first in the new document.")
    }
    let generated = records.count + 1
    records.append(.init(data: data, parent: parent, slot: slot, original: index, fallback: source.document.customLeafFallbacks[index]))
    var child = node.firstChild
    while let next = child {
        try appendCombinationNode(next, parent: generated, depth: depth + 1, slot: slot, source: source, names: names, metadata: metadata,
            combination: combination, transform: transform, records: &records, control: &control)
        child = source.document.nodes[next].nextSibling
    }
}

private func combinationFragment(_ destination: String, policy: CombinationFragmentPolicy,
                                 origin: DocumentNodeHandle, control: inout TransformControl) throws {
    try control.tick()
    guard destination.hasPrefix("#") else { return }
    guard policy == .preserve else { throw TransformStop(.refused, "combine.internal-fragment", origin: origin) }
    control.note("combine.fragment-preserved", action: .retained, origin: origin, message: "Preserved the decoded fragment-only destination without inferring heading IDs or repairing targets.")
}

private struct CombinationNodeKey: Hashable {
    let slot: Int
    let node: Int
}

private func combinationBindings(_ records: [CombinationRecord], sources: [CombinationSource],
                                 control: inout TransformControl) throws -> [Int: Int] {
    var definitions: [CombinationNodeKey: Int] = [:]
    for (offset, record) in records.enumerated() {
        try control.tick()
        if record.data.kind == Footnotes.definitionKind { definitions[.init(slot: record.slot, node: record.original)] = offset + 1 }
    }
    var bindings: [Int: Int] = [:]
    for (offset, record) in records.enumerated() {
        try control.tick()
        guard record.data.kind == Footnotes.referenceKind else { continue }
        let source = sources[record.slot]
        guard let label = source.labels[record.original] else { throw TransformStop(.refused, "combine.invalid-footnote") }
        try control.tick(label.utf8.count)
        guard let original = source.definitions[InlineDecoding.label(label)],
              let generated = definitions[.init(slot: record.slot, node: original)] else {
            throw TransformStop(.refused, "combine.missing-footnote", origin: source.input.services.handle(record.original))
        }
        bindings[offset + 1] = generated
    }
    return bindings
}

private func verifyCombinationBindings(_ document: Document, expected: [Int: Int], control: inout TransformControl) throws {
    var definitions: [ReferenceLabel: Int] = [:]
    for index in document.nodes.indices {
        try control.tick()
        guard document.nodes[index].kind == Footnotes.definitionKind else { continue }
        let label = try markdownFootnoteLabel(document.nodes[index])
        try control.tick(label.utf8.count)
        guard definitions.updateValue(index, forKey: InlineDecoding.label(label)) == nil else { throw TransformStop(.refused, "combine.binding-mismatch") }
    }
    for index in document.nodes.indices {
        try control.tick()
        guard document.nodes[index].kind == Footnotes.referenceKind else { continue }
        let label = try markdownFootnoteLabel(document.nodes[index])
        try control.tick(label.utf8.count)
        guard let definition = definitions[InlineDecoding.label(label)], expected[index] == definition else {
            throw TransformStop(.refused, "combine.binding-mismatch")
        }
    }
}
