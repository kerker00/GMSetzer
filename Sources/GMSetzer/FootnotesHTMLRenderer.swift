public import SetzerHTML
public import SetzerSyntax
import SetzerExtensionsHTML

/// HTML presentation for opt-in footnotes. Definitions remain in source order
/// in the tree; this renderer appends only cited notes in reference order.
/// Preserves the original GMSetzer source API while delegating presentation.
public struct FootnotesHTMLRenderer: Sendable {
    /// Base HTML policy; footnote references/definitions receive composed hooks.
    public let renderer: HTMLRenderer
    /// Collision-free document namespace, encoded by the extension HTML renderer.
    public let idPrefix: String
    /// Localizable plain-text accessible backlink label.
    public let backlinkLabel: String
    /// Choose base policies, document namespace and accessible backlink text.
    public init(renderer: HTMLRenderer = HTMLRenderer(), idPrefix: String = "fn-",
                backlinkLabel: String = "Back to reference") {
        self.renderer = renderer; self.idPrefix = idPrefix; self.backlinkLabel = backlinkLabel
    }
    private var implementation: SetzerExtensionsHTML.FootnotesHTMLRenderer {
        .init(renderer: renderer, idPrefix: idPrefix, backlinkLabel: backlinkLabel)
    }
    /// Render body and cited notes in reference order.
    public func render(_ document: Document) -> String { implementation.render(document) }
    /// Prepare grouped output with the same body, appendix and cancellation contract.
    public func prepare(_ document: Document, maximumSourceBytesPerGroup: Int = 32_768) throws -> HTMLRenderPlan {
        try implementation.prepare(document, maximumSourceBytesPerGroup: maximumSourceBytesPerGroup)
    }
}
