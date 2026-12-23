import Foundation
import Testing
@testable import SetzerToolsCore

@Suite struct ReleaseTagCheckoutTests {
    @Test(.enabled(if: Processes.which("git") != nil), arguments: [false, true])
    func consumerFetchPreservesCheckoutTag(annotated: Bool) throws {
        let directory = try TemporaryDirectory()
        let remote = Paths.join(directory.path, "remote")
        let checkout = Paths.join(directory.path, "checkout")
        @discardableResult
        func git(_ root: String, _ arguments: String...) throws -> String {
            let result = try ChildProcess.capture([
                "git", "-C", root, "-c", "commit.gpgsign=false", "-c", "tag.gpgsign=false",
                "-c", "core.hooksPath=/dev/null", "-c", "user.name=Test",
                "-c", "user.email=test@example.invalid",
            ] + arguments, timeout: 60)
            return String(decoding: result.stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        try Files.createDirectory(remote)
        try Files.createDirectory(checkout)
        try git(remote, "init", "--template=", "-q")
        try git(remote, "commit", "--allow-empty", "-qm", "Release fixture")
        let revision = try git(remote, "rev-parse", "HEAD")
        if annotated {
            try git(remote, "tag", "-a", "v1.4.0", "-m", "Annotated release fixture")
        } else {
            try git(remote, "tag", "v1.4.0")
        }
        try git(checkout, "init", "--template=", "-q")
        try git(checkout, "remote", "add", "origin", remote)
        try git(checkout, "fetch", "--no-tags", "origin", revision)
        // Reproduce checkout's local peeled tag without changing the remote tag.
        try git(checkout, "tag", "v1.4.0", revision)

        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        let workflow = try String(contentsOf: root.appendingPathComponent(".github/workflows/ci.yml"), encoding: .utf8)
        let lines = workflow.components(separatedBy: "\n")
        let fetch = try #require(lines.firstIndex { $0.contains("git fetch --no-tags origin") })
        let script = lines[fetch...fetch + 1].joined(separator: "\n")
            + "\nprintf '%s' \"$revision\"\n"
        var environment = ProcessInfo.processInfo.environment
        environment["CONSUMER_TAG"] = "v1.4.0"
        let result = try ChildProcess.capture(["/bin/bash", "-euc", script],
                                             environment: environment, directory: checkout, timeout: 60)
        #expect(String(decoding: result.stdout, as: UTF8.self) == revision)
        #expect(try git(checkout, "rev-parse", "refs/tags/v1.4.0") == revision)
        #expect(try git(checkout, "rev-parse", "refs/gmsetzer/consumer-tag")
                == git(remote, "rev-parse", "refs/tags/v1.4.0"))
    }
}
