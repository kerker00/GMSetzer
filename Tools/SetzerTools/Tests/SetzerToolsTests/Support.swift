import Foundation
@testable import SetzerToolsCore

/// The GMSetzer checkout these tests belong to.
let repositoryRoot: String = {
    var url = URL(fileURLWithPath: #filePath)
    for _ in 0..<5 { url.deleteLastPathComponent() }
    return url.path
}()

/// A temporary directory that is removed when the value is released.
final class TemporaryDirectory {
    let path: String

    init() throws {
        path = try Files.temporaryDirectory(in: NSTemporaryDirectory(), prefix: "setzer-tools-")
    }

    deinit { try? Files.remove(path) }

    func write(_ text: String, to relative: String) throws {
        let full = Paths.join(path, relative)
        try Files.createDirectory((full as NSString).deletingLastPathComponent)
        try Files.write(text, to: full)
    }
}
