import Foundation

/// Builds all library DocC archives with the installed Swift and DocC tools.
///
/// No DocC plugin or third-party package dependency is added to the library;
/// Swift Package Index injects its own documentation plugin when hosting these
/// catalogs. All generated files stay under the selected output directory.
public enum Documentation {
    public static let modules = ["SetzerSyntax", "SetzerParser", "SetzerExtensions", "SetzerHTML", "SetzerAnalysis", "SetzerMarkdown", "SetzerExtensionsHTML", "GMSetzer"]

    public typealias Runner = ([String]) throws -> Void

    /// Emits fresh library graphs during compilation, without test discovery,
    /// and returns the directory that holds them.
    public static func emitLibraryGraphs(root: String, output: String, jobs: Int,
                                         run: Runner = Processes.run) throws -> String {
        let graphDirectory = Paths.join(output, "symbolgraph")
        let fresh = try Files.temporaryDirectory(in: output, prefix: ".symbolgraph-")
        defer { try? Files.remove(fresh) }
        try run([
            "swift", "build", "--package-path", root, "--disable-sandbox",
            "--target", "GMSetzer", "--scratch-path", Paths.join(output, "build"),
            "--cache-path", Paths.join(output, "cache"),
            "--config-path", Paths.join(output, "config"),
            "--security-path", Paths.join(output, "security"), "--jobs", String(jobs),
            "-Xswiftc", "-emit-symbol-graph", "-Xswiftc", "-emit-symbol-graph-dir",
            "-Xswiftc", fresh,
        ])
        for module in modules {
            let graph = try Files.json(Paths.join(fresh, "\(module).symbols.json"))
            guard graph["module"]?["name"]?.string == module, graph["symbols"]?.array != nil else {
                throw ToolError("invalid fresh library graph for \(module)")
            }
        }
        try Files.remove(graphDirectory)
        try Files.copyDirectory(fresh, to: graphDirectory)
        return graphDirectory
    }

    static func docc() throws -> String {
        if let path = Processes.which("docc") { return path }
        #if os(macOS)
        let found = try Processes.output(["xcrun", "--find", "docc"]).trimmingCharacters(in: .whitespacesAndNewlines)
        if !found.isEmpty { return found }
        #endif
        throw ToolError("DocC must be installed with the selected Swift toolchain")
    }

    /// Builds the archives and writes `coverage.json`; returns the report lines.
    public static func build(root: String, output requested: String, jobs: Int) throws -> [String] {
        guard jobs >= 1 else { throw ToolError("--jobs must be positive") }
        let output = Paths.absolute(requested)
        try Files.createDirectory(output)
        let docc = try docc()
        let graphDirectory = try emitLibraryGraphs(root: root, output: output, jobs: jobs)
        var summary = JSONObject()
        for module in modules {
            // A fresh directory prevents a removed symbol graph surviving a rerun.
            let graphs = Paths.join(output, "graphs", module)
            try Files.remove(graphs)
            try Files.createDirectory(graphs)
            var symbols: [JSON] = []
            for name in try Files.list(graphDirectory) where name.hasSuffix(".symbols.json") {
                guard name == "\(module).symbols.json" || name.hasPrefix(module + "@") else { continue }
                try Files.copyFile(Paths.join(graphDirectory, name), to: Paths.join(graphs, name))
                symbols += try Files.json(Paths.join(graphDirectory, name))["symbols"]?.array ?? []
            }
            guard Files.exists(Paths.join(graphs, "\(module).symbols.json")) else {
                throw ToolError("missing symbol graph for \(module)")
            }
            try Processes.run([
                docc, "convert", Paths.join(root, "Sources", module, "\(module).docc"),
                "--additional-symbol-graph-dir", graphs,
                "--output-path", Paths.join(output, "\(module).doccarchive"), "--warnings-as-errors",
                "--fallback-bundle-identifier", "net.grafixmafia.\(module)",
                "--fallback-default-module-kind", "Library",
            ])
            // Report comment coverage without mistaking a generated reference page
            // for a completed per-symbol documentation review.
            let sourceDirectory = Paths.join(root, "Sources", module)
            let declared = symbols.filter { symbol in
                ["public", "open"].contains(symbol["accessLevel"]?.string ?? "")
                    && Paths.isWithin(Paths.fromFileURI(symbol["location"]?["uri"]?.string ?? ""), sourceDirectory)
            }
            let missing = declared.filter { ($0["docComment"]?["lines"]?.array ?? []).isEmpty }
            summary[module] = [
                "public_symbols": JSON(declared.count),
                "without_source_comment": JSON(missing.count),
                "undocumented": .array(missing.map { $0["pathComponents"] ?? .null }),
            ]
        }
        try Files.write(JSON.object(summary).formatted(), to: Paths.join(output, "coverage.json"))
        return ["Built \(modules.count) DocC archives with warnings treated as errors."] + summary.members.map { module, counts in
            "\(module): \(counts["public_symbols"]!.int!) public symbols, \(counts["without_source_comment"]!.int!) without source comments"
        }
    }
}
