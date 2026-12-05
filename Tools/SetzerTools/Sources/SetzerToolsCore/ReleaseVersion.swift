/// Requires a SemVer tag, a matching runtime identity and final versioned notes.
public enum ReleaseVersion {
    public static func validate(root: String, tag: String) throws {
        guard tag.wholeMatch(of: Text.regex(#"v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)"#)) != nil else {
            throw ToolError("expected vMAJOR.MINOR.PATCH without leading zeroes")
        }
        let version = String(tag.dropFirst())
        let source = try Files.text(Paths.join(root, "Sources/SetzerSyntax/LibraryIdentity.swift"))
        let identities = Text.captures(
            Text.regex(#"^[ \t]*public static let current = "([^"\n]+)"[ \t]*$"#, multiline: true), in: source)
        guard identities == [version] else {
            throw ToolError("runtime identity must be exactly \(version), found \(Text.list(identities))")
        }
        let lines = Text.lines(try Files.text(Paths.join(root, "Docs/Releases", version + ".md")))
        guard let title = lines.first, title == "# GMSetzer " + version, lines.dropFirst().contains(where: { !Text.isBlank($0) })
        else { throw ToolError("release notes must have a final matching title and nonempty body") }
    }
}
