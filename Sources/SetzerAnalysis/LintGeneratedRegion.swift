public import SetzerSyntax

/// The explicitly selected generator profile. Open set; no generator is run.
public struct LintGeneratedRegionKind: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let toc = Self(rawValue: "toc")
    public static let catalog = Self(rawValue: "catalog")
    public static let include = Self(rawValue: "include")
    public static let build = Self(rawValue: "build")
}

/// One generated body in its owning document's exact source snapshot.
/// The host supplies ranges; the library never discovers or loads inputs.
public struct LintGeneratedRegion: Hashable, Sendable {
    public let kind: LintGeneratedRegionKind
    public let range: SourceRange
    /// Ordered catalog entries, one include source, or declared build inputs.
    public let inputs: [LintDocumentKey]
    /// Optional exact source slice of the single include input.
    public let inputRange: SourceRange?
    /// Key in `LintWorkspaceSnapshot.generatedContent` for a build's output.
    public let contentKey: LintDocumentKey?
    /// Build input identities captured by the host when it produced output.
    /// Every declared build input must have a matching current source identity.
    public let inputSnapshots: [LintDocumentKey: LintSnapshotIdentity]
    public init(kind: LintGeneratedRegionKind, range: SourceRange, inputs: [LintDocumentKey] = [],
                inputRange: SourceRange? = nil, contentKey: LintDocumentKey? = nil,
                inputSnapshots: [LintDocumentKey: LintSnapshotIdentity] = [:]) {
        self.kind = kind; self.range = range; self.inputs = inputs; self.inputRange = inputRange
        self.contentKey = contentKey; self.inputSnapshots = inputSnapshots
    }
}
