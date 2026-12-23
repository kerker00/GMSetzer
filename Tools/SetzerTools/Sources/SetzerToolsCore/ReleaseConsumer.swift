import Foundation

/// Runs the independent client with fresh resolution and no credential helpers.
public enum ReleaseConsumer {
    static let remote = "https://github.com/kerker00/GMSetzer.git"
    static let environment = ["env", "GIT_CONFIG_NOSYSTEM=1", "GIT_CONFIG_GLOBAL=/dev/null",
        "GIT_TERMINAL_PROMPT=0", "GIT_ASKPASS=/usr/bin/false", "GIT_CONFIG_COUNT=1",
        "GIT_CONFIG_KEY_0=credential.helper", "GIT_CONFIG_VALUE_0="]

    public static func run(root: String, revision: String, version: String? = nil, output: String) throws {
        guard revision.wholeMatch(of: Text.regex("[0-9a-f]{40}")) != nil else {
            throw ToolError("consumer requires a full lowercase commit SHA")
        }
        let source = try Files.text(Paths.join(root, "Sources/SetzerSyntax/LibraryIdentity.swift"))
        let identities = Text.captures(Text.regex(#"^[ \t]*public static let current = "([^"\n]+)"[ \t]*$"#, multiline: true), in: source)
        guard identities.count == 1 else { throw ToolError("missing unique runtime identity") }
        let expected = identities[0]
        if let version {
            guard version.wholeMatch(of: Text.regex(#"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)"#)) != nil,
                  version == expected else { throw ToolError("exact consumer version must match runtime identity") }
        }
        guard !Files.exists(output) else { throw ToolError("consumer requires a new output directory") }
        let requirement = version.map { "exact: \"\($0)\"" } ?? "revision: \"\(revision)\""
        let template = try Files.text(Paths.join(root, "Tools/ReleaseConsumer/Package.swift.in"))
        guard template.components(separatedBy: "__REQUIREMENT__").count == 2 else {
            throw ToolError("consumer template needs exactly one requirement placeholder")
        }
        try Files.createDirectory(Paths.join(output, "Sources/Consumer"))
        try Files.create(template.replacingOccurrences(of: "__REQUIREMENT__", with: requirement), at: Paths.join(output, "Package.swift"))
        try Files.copyFile(Paths.join(root, "Tools/ReleaseConsumer/main.swift"), to: Paths.join(output, "Sources/Consumer/main.swift"))
        for mode in ["debug", "release"] {
            try Processes.run(environment + ["swift", "run", "--package-path", output,
                "--disable-netrc", "--disable-keychain", "--disable-dependency-cache", "--skip-update",
                "--scratch-path", Paths.join(output, "build"), "--cache-path", Paths.join(output, "cache"),
                "--config-path", Paths.join(output, "config"), "--security-path", Paths.join(output, "security"),
                "--configuration", mode, "--jobs", "4", "Consumer", expected])
        }
        let resolved = try Files.json(Paths.join(output, "Package.resolved"))
        try validatePin(resolved, revision: revision, version: version)
        print(resolved.formatted(), terminator: "")
        let checkouts = try Files.list(Paths.join(output, "build/checkouts"))
        let repositories = try Files.list(Paths.join(output, "build/repositories"))
        guard checkouts.count == 1, repositories.count == 1 else {
            throw ToolError("consumer must resolve exactly one checkout and repository")
        }
        let checkout = Paths.join(output, "build/checkouts", checkouts[0])
        func git(_ path: String, _ arguments: [String]) throws -> String {
            try Processes.output(environment + ["git", "-C", path] + arguments).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard try git(checkout, ["rev-parse", "HEAD"]) == revision,
              try git(checkout, ["status", "--porcelain"]).isEmpty,
              try git(Paths.join(output, "build/repositories", repositories[0]), ["remote", "get-url", "origin"]) == remote
        else { throw ToolError("consumer checkout does not match the clean canonical revision") }
        print("Independent consumer passed Debug and Release at \(revision) (\(expected)).")
    }

    static func validatePin(_ resolved: JSON, revision: String, version: String?) throws {
        guard let pins = resolved["pins"]?.array, pins.count == 1,
              pins[0]["identity"]?.string == "gmsetzer", pins[0]["kind"]?.string == "remoteSourceControl",
              pins[0]["location"]?.string == remote, pins[0]["state"]?["revision"]?.string == revision,
              version == nil || pins[0]["state"]?["version"]?.string == version else {
            throw ToolError("consumer pin must match the canonical repository, exact commit and requested version")
        }
    }
}
