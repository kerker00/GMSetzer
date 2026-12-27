/// A checked logical destination using the same policy as native workspace
/// linting. Keys are root-relative, case-sensitive exact UTF-8 identities.
/// A nil target denotes a scheme or network destination, not a missing file.
public struct LintWorkspaceDestination: Sendable {
    public let target: LintDocumentKey?
    /// Percent-decoded fragment, without '#'; nil and empty remain distinct.
    public let fragment: String?

    public init(_ destination: String, from source: LintDocumentKey) throws {
        do {
            let resolved = try WorkspaceDestination(destination, from: source)
            target = resolved.target; fragment = resolved.fragment
        } catch { throw LintWorkspaceDestinationError.unsupported }
    }
}
public enum LintWorkspaceDestinationError: Error, Sendable {
    /// Malformed, root-escaping or unsupported local destination spelling.
    case unsupported
}
