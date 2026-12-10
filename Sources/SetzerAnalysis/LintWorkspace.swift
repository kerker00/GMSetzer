public import SetzerSyntax

/// One immutable parse and its caller-supplied logical identity.
public struct LintWorkspaceDocument: Sendable {
    public let key: LintDocumentKey
    public let document: Document
    public var context: LintContext
    public init(key: LintDocumentKey, document: Document, context: LintContext = .init()) {
        self.key = key; self.document = document; self.context = context
    }
}

/// Host knowledge about a logical resource. Unknown states never mean missing.
public struct LintResourceStatus: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let present = Self(rawValue: "present")
    public static let missing = Self(rawValue: "missing")
    public static let inaccessible = Self(rawValue: "inaccessible")
    public static let excluded = Self(rawValue: "excluded")
    public static let unknown = Self(rawValue: "unknown")
}
public struct LintResourceFact: Hashable, Sendable {
    public let key: LintDocumentKey
    public let isDirectory: Bool
    public let status: LintResourceStatus
    public init(key: LintDocumentKey, isDirectory: Bool = false, status: LintResourceStatus) {
        self.key = key; self.isDirectory = isDirectory; self.status = status
    }
}

/// A supplied HTTP result, with no network activity or implicit freshness claim.
public struct LintLinkOutcome: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let reachable = Self(rawValue: "reachable")
    public static let clientError = Self(rawValue: "client-error")
    public static let serverError = Self(rawValue: "server-error")
    public static let transportError = Self(rawValue: "transport-error")
    public static let notChecked = Self(rawValue: "not-checked")
}
public struct LintLinkReceipt: Hashable, Sendable {
    public let destination: String
    public let outcome: LintLinkOutcome
    public let statusCode: Int?
    public init(destination: String, outcome: LintLinkOutcome, statusCode: Int? = nil) {
        self.destination = destination; self.outcome = outcome; self.statusCode = statusCode
    }
}

/// A named, deterministic host heading-to-base-slug policy. Duplicate bases get
/// `-1`, `-2`, ... in source order. Returning nil declines that heading grammar.
/// Callbacks are trusted compiled code and cannot be interrupted by the library.
public struct LintSlugPolicy: Sendable {
    public let name: String
    let slug: @Sendable (String) -> String?
    public init(name: String, slug: @escaping @Sendable (String) -> String?) {
        self.name = name; self.slug = slug
    }
    /// GMSetzer's existing locale-free heading profile, without a parity claim.
    public static let native = Self(name: "gmsetzer") { RecommendedRule.slug($0) }
}

public struct LintLocation: Hashable, Sendable {
    public let document: LintDocumentKey
    public let location: DiagnosticLocation
    public init(document: LintDocumentKey, location: DiagnosticLocation) {
        self.document = document; self.location = location
    }
}
/// A supplied navigation destination, relative to the document owning its source.
public struct LintNavigationEntry: Hashable, Sendable {
    public let source: LintLocation
    public let destination: String
    public init(source: LintLocation, destination: String) {
        self.source = source; self.destination = destination
    }
}

/// Caller-owned input only: no path discovery, filesystem reads or network I/O.
/// `isComplete` declares a closed resource inventory. In partial snapshots an
/// absent key is unknown. Explicit unknown/excluded/inaccessible facts override
/// closed-inventory absence, including descendants of such directory facts.
/// Keys, resource facts and decoded link paths must use consistent case and
/// Unicode spelling; lookup is exact UTF-8 even on case-insensitive or
/// normalisation-insensitive volumes. Normalising inventory keys alone does
/// not change destinations in source. If the host cannot align those spellings,
/// supply unknown facts at the exact queried targets or a partial inventory
/// rather than claiming that closed-inventory absence proves a missing file.
public struct LintWorkspaceSnapshot: Sendable {
    public let documents: [LintWorkspaceDocument]
    public let resources: [LintResourceFact]
    public let linkReceipts: [LintLinkReceipt]
    public let generatedContent: [LintDocumentKey: [UInt8]]
    public let isComplete: Bool
    public let slugPolicy: LintSlugPolicy
    /// nil means not supplied; an empty array means no navigation entries.
    public let navigation: [LintNavigationEntry]?
    public init(documents: [LintWorkspaceDocument], resources: [LintResourceFact] = [],
                linkReceipts: [LintLinkReceipt] = [], generatedContent: [LintDocumentKey: [UInt8]] = [:],
                isComplete: Bool, slugPolicy: LintSlugPolicy = .native,
                navigation: [LintNavigationEntry]? = nil) {
        self.documents = documents; self.resources = resources; self.linkReceipts = linkReceipts
        self.generatedContent = generatedContent; self.isComplete = isComplete
        self.slugPolicy = slugPolicy; self.navigation = navigation
    }
}
public struct LintDocumentReport: Sendable {
    public let key: LintDocumentKey
    public let report: LintReport
}
public struct LintWorkspaceFinding: Hashable, Sendable {
    public let finding: LintFinding
    public let location: LintLocation
    public let related: [LintLocation]
}
public struct LintDependencyKind: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let link = Self(rawValue: "link")
    public static let include = Self(rawValue: "include")
    public static let catalog = Self(rawValue: "catalog")
    public static let toc = Self(rawValue: "toc")
    public static let navigation = Self(rawValue: "navigation")
    public static let build = Self(rawValue: "build")
}
public struct LintDependencyEdge: Hashable, Sendable {
    public let source: LintDocumentKey
    public let target: LintDocumentKey
    public let kind: LintDependencyKind
    public let sourceRange: SourceRange?
}
public struct WorkspaceLintReport: Sendable {
    public let documents: [LintDocumentReport]
    public let crossDocumentFindings: [LintWorkspaceFinding]
    public let dependencies: [LintDependencyEdge]
    public let completeness: LintCompleteness
    /// Snapshot-wide explanations with stable codes and localisable messages.
    /// Rule-specific missing inputs remain in document skips.
    public let codedIssues: [LintWorkspaceIssue]
    /// Legacy English strings, equal to `codedIssues.map(\.message.defaultText)`.
    public var issues: [String] { codedIssues.map(\.message.defaultText) }
}

/// Invalid host input. Snapshot indexing rejects ambiguous facts; generated
/// content rules also reject invalid host-supplied source ranges during analysis.
public struct LintWorkspaceError: Error, Hashable, Sendable {
    public let code: LintWorkspaceErrorCode
    /// Localise with `LintMessages`; document arguments retain host spelling.
    public let message: DiagnosticMessage
    /// Legacy English string, equal to `message.defaultText`.
    public var detail: String { message.defaultText }

    init(_ code: LintWorkspaceErrorCode, document: String? = nil) {
        self.code = code
        message = LintMessages.workspaceMessage("gmsetzer.lint.workspace.error." + code.rawValue,
            arguments: document.map { ["document": .string($0)] } ?? [:])
    }
}
