public import SetzerSyntax
public import SetzerHTML

/// Original semantic scope. Selection controls edits, not extraction.
public enum DocumentTransformScope: Sendable, Hashable {
    /// All eligible content in the snapshot.
    case document
    /// One owned node and its descendants.
    case subtree(DocumentNodeHandle)
    /// A heading and following siblings within its original container.
    case section(startingAt: DocumentNodeHandle, includeSubsections: Bool = true)

    internal init(_ scope: HeadingTransformScope) {
        switch scope {
        case .document: self = .document
        case .subtree(let node): self = .subtree(node)
        case .section(let node, let children): self = .section(startingAt: node, includeSubsections: children)
        }
    }
}

/// URI admission before and after mapping. Relative references include fragments
/// and network-path references. No base resolution, resource access or sanitization.
public struct DestinationURIPolicy: Sendable, Hashable {
    /// Explicit absolute schemes for links; custom schemes require caller consent.
    public var allowedLinkSchemes: Set<HTMLURLScheme>
    /// Explicit absolute schemes for images.
    public var allowedImageSchemes: Set<HTMLURLScheme>
    /// Whether destinations without an absolute scheme may be retained or returned.
    public var allowsRelativeDestinations: Bool
    /// Each scheme set admits at most 256 names of at most 128 UTF-8 bytes.
    /// ASCII controls and backslashes always refuse, independently of these sets.
    public init(allowedLinkSchemes: Set<HTMLURLScheme> = [.http, .https, .mailto, .tel],
                allowedImageSchemes: Set<HTMLURLScheme> = [.http, .https],
                allowsRelativeDestinations: Bool = true) {
        self.allowedLinkSchemes = allowedLinkSchemes; self.allowedImageSchemes = allowedImageSchemes
        self.allowsRelativeDestinations = allowsRelativeDestinations
    }
}

/// Existing single-pass decoded destination presented to trusted synchronous code.
public struct DocumentDestinationContext: Sendable, Hashable {
    /// The semantic resource role; opaque HTML/custom strings are not visited.
    public enum Kind: Sendable, Hashable {
        /// A link destination, including resolved reference links.
        case link
        /// An image destination.
        case image
    }
    /// Handle in the exact original view.
    public let node: DocumentNodeHandle
    /// Link/image role.
    public let kind: Kind
    /// Existing decoded destination, without further entity or percent decoding.
    public let destination: String
    /// Unchanged semantic title, if present.
    public let title: String?
}

/// Explicit outcome of a pure caller mapper. No partial output follows refusal.
public enum DocumentDestinationDecision: Sendable, Hashable {
    /// Retain the existing admitted destination.
    case keep
    /// Replace the destination after size and URI revalidation.
    case replace(String)
    /// Refuse the complete plan.
    case refuse
}

/// One actual byte-spelling destination edit, independent of diagnostic truncation.
public struct DocumentDestinationEdit: Sendable, Hashable {
    /// Link/image handle owned by the original view.
    public let node: DocumentNodeHandle
    /// Resource role.
    public let kind: DocumentDestinationContext.Kind
    /// Original decoded destination.
    public let original: String
    /// Admitted replacement. Titles/children are unchanged.
    public let replacement: String
}

internal struct DestinationRequest {
    let scope: DocumentTransformScope
    let policy: DestinationURIPolicy
    let mapper: @Sendable (DocumentDestinationContext) -> DocumentDestinationDecision
}

internal func prepareDestinationEdits(_ services: DocumentServices, request: DestinationRequest,
                                      control: inout TransformControl) throws -> ([Int: String], [DocumentDestinationEdit]) {
    for schemes in [request.policy.allowedLinkSchemes, request.policy.allowedImageSchemes] {
        try control.tick()
        guard schemes.count <= 256 else { throw TransformStop(.refused, "transform.invalid-uri-policy") }
        for scheme in schemes {
            try control.tick()
            guard scheme.rawValue.utf8.count <= 128 else { throw TransformStop(.refused, "transform.invalid-uri-policy") }
        }
    }
    let roots = try transformScopeRoots(services, scope: request.scope, category: "destination", control: &control)
    var replacements: [Int: String] = [:], edits: [DocumentDestinationEdit] = []
    for root in roots {
        try transformScan(services.snapshot, from: root, excludingOpaque: true, control: &control) { index, _, control in
            let kind: DocumentDestinationContext.Kind, destination: String, title: String?
            switch services.snapshot.nodes[index].data {
            case .link(let value, let t): kind = .link; destination = value; title = t
            case .image(let value, let t): kind = .image; destination = value; title = t
            default: return
            }
            let handle = services.handle(index)
            try control.tick(destination.utf8.count)
            guard admittedDestination(destination, kind: kind, policy: request.policy) else {
                throw TransformStop(.refused, "transform.unsafe-destination", origin: handle)
            }
            try control.tick()
            let decision = request.mapper(.init(node: handle, kind: kind, destination: destination, title: title))
            try control.tick() // Observe cancellation after trusted caller code returns.
            switch decision {
            case .keep: break
            case .refuse: throw TransformStop(.refused, "transform.destination-refused", origin: handle)
            case .replace(let value):
                try control.text(value)
                guard admittedDestination(value, kind: kind, policy: request.policy) else {
                    throw TransformStop(.refused, "transform.unsafe-replacement", origin: handle)
                }
                if !value.utf8.elementsEqual(destination.utf8) {
                    replacements[index] = value
                    edits.append(.init(node: handle, kind: kind, original: destination, replacement: value))
                }
            }
        }
    }
    return (replacements, edits)
}

private func admittedDestination(_ value: String, kind: DocumentDestinationContext.Kind, policy: DestinationURIPolicy) -> Bool {
    let schemes = kind == .link ? policy.allowedLinkSchemes : policy.allowedImageSchemes
    guard safeHTMLDestination(value, allowed: schemes) else { return false }
    let absolute = value.utf8.prefix { $0 != 47 && $0 != 63 && $0 != 35 }.contains(58)
    return absolute || policy.allowsRelativeDestinations
}
