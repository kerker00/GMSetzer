public import SetzerParser
public import SetzerSyntax

extension Profile {
    /// GitHub Flavored Markdown as pinned by the GFM 0.29 corpus: tables, task
    /// lists, strikethrough, extended autolinks, the tag filter and GitHub's
    /// nested-strong rendering. Each feature can be selected on its own.
    public static let gfm = Profile(name: "gfm", extensions: BuiltinExtension.allCases.map {
        ExtensionConfiguration($0.rawValue)
    })
}

/// Native opt-in extension registry. Ownership derives from the declared extension
/// descriptors, including internal parser nodes; it is not rendering permission.
public enum NativeExtensions {
    /// Existing optional grammars, in deterministic registration order.
    public static let implementations: [MarkdownExtension] = [
        FrontMatter.implementation, Footnotes.implementation, Math.implementation,
        Alert.implementation, Callout.implementation,
    ]
    /// Shared native kinds; initialized once rather than per visited custom node.
    public static let nodeKinds: Set<NodeKind> = implementations.reduce(into: []) {
        $0.formUnion($1.descriptor.nodeKinds)
    }
    /// Native custom containers whose bodies contain editable Markdown structure.
    public static let markdownBodyKinds: Set<NodeKind> = [
        Alert.kind, Callout.kind, Footnotes.definitionKind,
    ]
}
