import Foundation

/// A failure reported to the user as one message.
public struct ToolError: Error, CustomStringConvertible, Equatable {
    public let description: String
    public init(_ description: String) { self.description = description }
}

// MARK: - Files

public enum Files {
    public static func bytes(_ path: String) throws -> [UInt8] {
        guard let data = FileManager.default.contents(atPath: path) else {
            throw ToolError("cannot read \(path)")
        }
        return [UInt8](data)
    }

    public static func text(_ path: String) throws -> String {
        guard let text = String(validating: try bytes(path), as: UTF8.self) else {
            throw ToolError("\(path) is not valid UTF-8")
        }
        return text
    }

    public static func json(_ path: String) throws -> JSON {
        do { return try JSON.parse(try bytes(path)) } catch let error as JSONSyntaxError {
            throw ToolError("\(path): \(error)")
        }
    }

    public static func write(_ text: String, to path: String) throws {
        do { try Data(text.utf8).write(to: URL(fileURLWithPath: path)) } catch {
            throw ToolError("cannot write \(path): \(error.localizedDescription)")
        }
    }

    /// Writes a new file and refuses to replace an existing one.
    public static func create(_ text: String, at path: String) throws {
        guard !exists(path) else { throw ToolError("\(path) already exists") }
        do { try Data(text.utf8).write(to: URL(fileURLWithPath: path), options: .withoutOverwriting) } catch {
            throw ToolError("cannot create \(path): \(error.localizedDescription)")
        }
    }

    public static func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }

    public static func isDirectory(_ path: String) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && directory.boolValue
    }

    public static func createDirectory(_ path: String) throws {
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
    }

    public static func remove(_ path: String) throws {
        if exists(path) { try FileManager.default.removeItem(atPath: path) }
    }

    public static func copyDirectory(_ source: String, to destination: String) throws {
        try FileManager.default.copyItem(atPath: source, toPath: destination)
    }

    public static func copyFile(_ source: String, to destination: String) throws {
        try FileManager.default.copyItem(atPath: source, toPath: destination)
    }

    /// Entries of a directory, sorted by name.
    public static func list(_ path: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: path).sorted(by: Paths.precedes)
    }

    /// Files below `path` whose name ends with `suffix`, as relative paths
    /// sorted component by component.
    public static func find(below path: String, suffix: String) -> [String] {
        guard let enumerator = FileManager.default.enumerator(atPath: path) else { return [] }
        var result: [String] = []
        while let relative = enumerator.nextObject() as? String {
            let full = Paths.join(path, relative)
            if relative.hasSuffix(suffix), !isDirectory(full) { result.append(relative) }
        }
        return result.sorted { lhs, rhs in
            lhs.split(separator: "/").map(String.init)
                .lexicographicallyPrecedes(rhs.split(separator: "/").map(String.init), by: Paths.precedes)
        }
    }

    /// A new, empty directory inside `parent`; the caller removes it.
    public static func temporaryDirectory(in parent: String, prefix: String) throws -> String {
        for _ in 0..<100 {
            let path = Paths.join(parent, prefix + UUID().uuidString.prefix(8).lowercased())
            if !exists(path) {
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
                return path
            }
        }
        throw ToolError("cannot create a temporary directory in \(parent)")
    }
}

// MARK: - Paths

public enum Paths {
    public static func join(_ base: String, _ components: String...) -> String {
        components.reduce(base) { path, component in
            path.hasSuffix("/") ? path + component : path + "/" + component
        }
    }

    public static func absolute(_ path: String) -> String {
        let url = URL(fileURLWithPath: path, relativeTo: URL(fileURLWithPath: FileManager.default.currentDirectoryPath))
        return url.standardizedFileURL.path
    }

    public static func resolved(_ path: String) -> String {
        URL(fileURLWithPath: absolute(path)).resolvingSymlinksInPath().path
    }

    /// The decoded path of a `file:` URI, or an empty string.
    public static func fromFileURI(_ uri: String) -> String {
        guard !uri.isEmpty, let url = URL(string: uri), url.isFileURL else { return "" }
        return url.path
    }

    /// Whether `path` equals `base` or lies below it, compared by components.
    public static func isWithin(_ path: String, _ base: String) -> Bool {
        let parts = path.split(separator: "/"), baseParts = base.split(separator: "/")
        return path.hasPrefix("/") == base.hasPrefix("/") && parts.starts(with: baseParts)
    }

    public static func name(_ path: String) -> String { String(path.split(separator: "/").last ?? "") }

    /// Code-point order, matching the order of the recorded evidence.
    public static func precedes(_ lhs: String, _ rhs: String) -> Bool {
        lhs.unicodeScalars.lexicographicallyPrecedes(rhs.unicodeScalars)
    }
}

// MARK: - Repository

public enum Repository {
    /// The GMSetzer checkout containing the current directory, or else the
    /// checkout this tool was built from.
    public static func root(from start: String = FileManager.default.currentDirectoryPath,
                            file: String = #filePath) throws -> String {
        for candidate in [start, file] {
            var directory = Paths.resolved(candidate)
            while true {
                if Files.exists(Paths.join(directory, "Sources/SetzerSyntax/LibraryIdentity.swift")),
                   Files.exists(Paths.join(directory, "Package.swift")) {
                    return directory
                }
                let parent = (directory as NSString).deletingLastPathComponent
                if parent == directory || parent.isEmpty { break }
                directory = parent
            }
        }
        throw ToolError("run inside a GMSetzer checkout")
    }
}

// MARK: - Processes

public enum Processes {
    /// Runs `command`, found through `PATH`, with inherited output; a nonzero
    /// exit status is an error.
    public static func run(_ command: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = command
        try process.run()
        process.waitUntilExit()
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            throw ToolError("\(command.first ?? "command") failed with status \(process.terminationStatus)")
        }
    }

    /// Runs `command` and returns its standard output.
    public static func output(_ command: [String]) throws -> String {
        String(decoding: try data(command), as: UTF8.self)
    }

    /// Runs `command` and returns its standard output as bytes.
    public static func data(_ command: [String]) throws -> [UInt8] {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = command
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            throw ToolError("\(command.first ?? "command") failed with status \(process.terminationStatus)")
        }
        return [UInt8](data)
    }

    /// The executable `name` on `PATH`, if any.
    public static func which(_ name: String) -> String? {
        let path = ProcessInfo.processInfo.environment["PATH"] ?? ""
        for directory in path.split(separator: ":") {
            let candidate = Paths.join(String(directory), name)
            if FileManager.default.isExecutableFile(atPath: candidate), !Files.isDirectory(candidate) { return candidate }
        }
        return nil
    }
}

// MARK: - Text

public enum Text {
    /// Lines split at every Unicode line boundary, without terminators.
    public static func lines(_ text: String) -> [String] {
        var lines: [String] = []
        var current = String.UnicodeScalarView()
        var previousCR = false
        for scalar in text.unicodeScalars {
            if previousCR {
                previousCR = false
                if scalar == "\n" { continue }
            }
            switch scalar.value {
            case 0x0A, 0x0B, 0x0C, 0x0D, 0x1C, 0x1D, 0x1E, 0x85, 0x2028, 0x2029:
                lines.append(String(current))
                current = String.UnicodeScalarView()
                previousCR = scalar == "\r"
            default:
                current.append(scalar)
            }
        }
        if !current.isEmpty { lines.append(String(current)) }
        return lines
    }

    /// Words separated by any run of whitespace, joined by single spaces.
    public static func collapseWhitespace(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    public static func isBlank(_ text: String) -> Bool { text.allSatisfy(\.isWhitespace) }

    /// Python-style quoting, as used in problem messages.
    public static func quoted(_ value: String?) -> String {
        guard let value else { return "None" }
        if value.contains("'") && !value.contains("\"") { return "\"\(value)\"" }
        return "'" + value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'") + "'"
    }

    public static func quoted(_ value: JSON?) -> String {
        switch value {
        case nil, .null?: "None"
        case .string(let text)?: quoted(text)
        case .number(let number)?: number
        case .bool(let flag)?: flag ? "True" : "False"
        case let other?: other.compact()
        }
    }

    public static func list(_ values: [String]) -> String { "[" + values.map { quoted($0) }.joined(separator: ", ") + "]" }

    /// All captures of group 1 for every match of `regex`.
    public static func captures(_ regex: Regex<AnyRegexOutput>, in text: String, group: Int = 1) -> [String] {
        text.matches(of: regex).compactMap { match in match.output[group].substring.map(String.init) }
    }

    /// `text` with regular-expression metacharacters escaped.
    public static func escapedPattern(_ text: String) -> String {
        var escaped = ""
        for character in text {
            if "\\^$.|?*+()[]{}".contains(character) { escaped.append("\\") }
            escaped.append(character)
        }
        return escaped
    }

    public static func regex(_ pattern: String, multiline: Bool = false) -> Regex<AnyRegexOutput> {
        var regex = try! Regex(pattern)
        regex = regex.matchingSemantics(.unicodeScalar)
        return multiline ? regex.anchorsMatchLineEndings() : regex
    }
}
