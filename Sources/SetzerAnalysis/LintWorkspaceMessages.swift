public import SetzerSyntax

/// Stable code for a snapshot-wide workspace report issue. Unknown future
/// values can be retained; codes do not depend on the displayed language.
public struct LintWorkspaceIssueCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let cancelledBeforeIndexing = Self(rawValue: "cancelled-before-indexing")
    public static let cancelledDuringPreflight = Self(rawValue: "cancelled-during-preflight")
    public static let cancelledDuringGeneratedContentPreflight = Self(rawValue: "cancelled-during-generated-content-preflight")
    public static let cancelledDuringGeneratedRegionPreflight = Self(rawValue: "cancelled-during-generated-region-preflight")
    public static let cancelledDuringFactPreflight = Self(rawValue: "cancelled-during-fact-preflight")
    public static let cancelledDuringIndexing = Self(rawValue: "cancelled-during-indexing")
    public static let documentLimitReached = Self(rawValue: "document-limit-reached")
    public static let factLimitReached = Self(rawValue: "fact-limit-reached")
    public static let sourceLimitReached = Self(rawValue: "source-limit-reached")
    public static let generatedContentLimitReached = Self(rawValue: "generated-content-limit-reached")
    public static let generatedRegionInputLimitReached = Self(rawValue: "generated-region-input-limit-reached")
    public static let generatedInputKeyLimitReached = Self(rawValue: "generated-input-key-limit-reached")
    public static let factSpellingLimitReached = Self(rawValue: "fact-spelling-limit-reached")
    public static let partialInventory = Self(rawValue: "partial-inventory")
}

/// Snapshot-wide explanation, separate from document findings and rule skips.
public struct LintWorkspaceIssue: Hashable, Sendable {
    public let code: LintWorkspaceIssueCode
    /// Localise with `LintMessages`; `defaultText` preserves the legacy string.
    public let message: DiagnosticMessage

    init(_ code: LintWorkspaceIssueCode) {
        self.code = code
        message = LintMessages.workspaceMessage("gmsetzer.lint.workspace.issue." + code.rawValue)
    }
}

/// Stable code for invalid caller-supplied workspace data. Unknown future
/// values can be retained; codes do not depend on the displayed language.
public struct LintWorkspaceErrorCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let invalidIncludeInputRange = Self(rawValue: "invalid-include-input-range")
    public static let duplicateDocumentKey = Self(rawValue: "duplicate-document-key")
    public static let contextKeyMismatch = Self(rawValue: "context-key-mismatch")
    public static let conflictingResourceFacts = Self(rawValue: "conflicting-resource-facts")
    public static let resourceDocumentConflict = Self(rawValue: "resource-document-conflict")
    public static let conflictingLinkReceipts = Self(rawValue: "conflicting-link-receipts")
    public static let missingNavigationSource = Self(rawValue: "missing-navigation-source")
    public static let invalidNavigationRange = Self(rawValue: "invalid-navigation-range")
    public static let invalidGeneratedRegionRange = Self(rawValue: "invalid-generated-region-range")
    public static let overlappingGeneratedRegions = Self(rawValue: "overlapping-generated-regions")
}

extension LintMessages {
    static let workspaceTemplates: [LintMessageTemplate] = [
        ("issue.cancelled-before-indexing", "Cancelled before workspace indexing.", "Vor der Workspace-Indizierung abgebrochen."),
        ("issue.cancelled-during-preflight", "Cancelled during workspace preflight.", "Während der Workspace-Vorprüfung abgebrochen."),
        ("issue.cancelled-during-generated-content-preflight", "Cancelled during generated-content preflight.", "Während der Vorprüfung erzeugter Inhalte abgebrochen."),
        ("issue.cancelled-during-generated-region-preflight", "Cancelled during generated-region preflight.", "Während der Vorprüfung erzeugter Bereiche abgebrochen."),
        ("issue.cancelled-during-fact-preflight", "Cancelled during workspace fact preflight.", "Während der Vorprüfung der Workspace-Fakten abgebrochen."),
        ("issue.cancelled-during-indexing", "Cancelled during workspace indexing.", "Während der Workspace-Indizierung abgebrochen."),
        ("issue.document-limit-reached", "Workspace document limit reached.", "Dokumentgrenze des Workspace erreicht."),
        ("issue.fact-limit-reached", "Workspace fact limit reached.", "Faktengrenze des Workspace erreicht."),
        ("issue.source-limit-reached", "Workspace source, node or key limit reached.", "Quelltext-, Knoten- oder Schlüsselgrenze des Workspace erreicht."),
        ("issue.generated-content-limit-reached", "Workspace generated-content byte/key limit reached.", "Byte- oder Schlüsselgrenze für erzeugte Workspace-Inhalte erreicht."),
        ("issue.generated-region-input-limit-reached", "Workspace generated-region input limit reached.", "Eingabegrenze für erzeugte Workspace-Bereiche erreicht."),
        ("issue.generated-input-key-limit-reached", "Workspace generated-input key limit reached.", "Schlüsselgrenze für Eingaben erzeugter Workspace-Inhalte erreicht."),
        ("issue.fact-spelling-limit-reached", "Workspace fact spelling limit reached.", "Textlängengrenze für Workspace-Fakten erreicht."),
        ("issue.partial-inventory", "The supplied workspace inventory is partial.", "Das übergebene Workspace-Inventar ist unvollständig."),
        ("error.invalid-include-input-range", "Include input range is outside its snapshot or splits source boundaries.", "Der Include-Eingabebereich liegt außerhalb seines Snapshots oder trennt Quelltextgrenzen."),
        ("error.duplicate-document-key", "Duplicate document key: {document}", "Doppelter Dokumentschlüssel: {document}"),
        ("error.context-key-mismatch", "Document context key disagrees with snapshot key: {document}", "Der Dokumentschlüssel im Kontext stimmt nicht mit dem Snapshot-Schlüssel überein: {document}"),
        ("error.conflicting-resource-facts", "Conflicting resource facts: {document}", "Widersprüchliche Ressourcenfakten: {document}"),
        ("error.resource-document-conflict", "Resource fact contradicts a supplied document: {document}", "Eine Ressourcenangabe widerspricht einem übergebenen Dokument: {document}"),
        ("error.conflicting-link-receipts", "Conflicting link receipts.", "Widersprüchliche Link-Prüfergebnisse."),
        ("error.missing-navigation-source", "Navigation source is not a supplied document.", "Die Navigationsquelle ist kein übergebenes Dokument."),
        ("error.invalid-navigation-range", "Navigation range splits a scalar, malformed subpart or CRLF.", "Der Navigationsbereich trennt einen Unicode-Skalar, einen ungültigen UTF-8-Teil oder CRLF."),
        ("error.invalid-generated-region-range", "Generated region splits source boundaries or is outside its snapshot.", "Ein erzeugter Bereich trennt Quelltextgrenzen oder liegt außerhalb seines Snapshots."),
        ("error.overlapping-generated-regions", "Generated regions overlap or repeat an insertion point.", "Erzeugte Bereiche überlappen sich oder wiederholen eine Einfügestelle."),
    ].map { LintMessageTemplate("gmsetzer.lint.workspace." + $0.0, english: $0.1, german: $0.2) }

    static let workspaceTemplatesByKey = Dictionary(uniqueKeysWithValues: workspaceTemplates.map { ($0.key, $0) })

    static func workspaceMessage(_ key: String, arguments: [String: SyntaxValue] = [:]) -> DiagnosticMessage {
        let text = workspaceTemplatesByKey[key].flatMap { LintMessageTemplate.render($0.english, arguments: arguments) } ?? key
        return DiagnosticMessage(key, arguments: arguments, defaultText: text)
    }
}
