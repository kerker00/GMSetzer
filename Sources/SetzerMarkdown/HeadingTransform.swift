public import SetzerSyntax

/// Explicit heading-level policy. Unmentioned mapping keys retain their level.
/// Invalid configuration or a resulting level outside 1...6 refuses the plan.
public enum HeadingLevelChange: Sendable, Hashable {
    /// Apply one delta to every selected heading. Valid deltas are -5...5.
    case shift(by: Int)
    /// Map original levels to targets, independently and simultaneously.
    /// Keys and values must be in 1...6; an empty map is a no-op.
    case mapping([Int: Int])
}

/// Semantic scope in the original view. The result always contains the entire
/// document; scope controls heading changes, not extraction or source editing.
public enum HeadingTransformScope: Sendable, Hashable {
    /// All eligible headings, including native alert/callout/footnote bodies.
    case document
    /// One owned node and its descendants. Inline/heading-free scopes are no-ops.
    case subtree(DocumentNodeHandle)
    /// Heading plus following siblings in its immediate container. With subsections,
    /// stop before the next equal/lower-level sibling heading; otherwise stop at
    /// any sibling heading. Descendant containers do not terminate the section.
    case section(startingAt: DocumentNodeHandle, includeSubsections: Bool = true)
}

/// One preflighted semantic edit, independent of bounded diagnostic storage.
public struct DocumentHeadingEdit: Sendable, Hashable {
    /// Heading handle owned by the original view.
    public let heading: DocumentNodeHandle
    /// Original level before any mapping is applied.
    public let originalLevel: Int
    /// Validated requested target level in 1...6.
    public let level: Int
}
