import Testing
@testable import SetzerToolsCore

struct DocumentationGraphTests {
    let output: TemporaryDirectory

    init() throws { output = try TemporaryDirectory() }

    /// Models the Swift 6.2 behaviour: library compilation emits the graphs of
    /// `modules` into the directory passed after `-emit-symbol-graph-dir`.
    func compiler(_ modules: [String]) -> Documentation.Runner {
        { command in
            #expect(!command.contains("dump-symbol-graph") && !command.contains("-symbol-graph-skip-synthesized-members"))
            #expect(command[command.firstIndex(of: "--target")! + 1] == "GMSetzer")
            let fresh = command[command.firstIndex(of: "-emit-symbol-graph-dir")! + 2]
            for module in modules {
                try Files.write(#"{"module": {"name": "\#(module)"}, "symbols": []}"#, to: Paths.join(fresh, "\(module).symbols.json"))
            }
        }
    }

    @Test func libraryDocsDoNotRequireATestRunnerModule() throws {
        let graphs = try Documentation.emitLibraryGraphs(root: output.path, output: output.path, jobs: 2,
                                                         run: compiler(Documentation.modules))
        #expect(Set(try Files.list(graphs)) == Set(Documentation.modules.map { "\($0).symbols.json" }))
        #expect(try Files.list(output.path) == ["symbolgraph"])
    }

    @Test func oldGraphsCannotConcealAnIncompleteCurrentExport() throws {
        _ = try Documentation.emitLibraryGraphs(root: output.path, output: output.path, jobs: 2, run: compiler(Documentation.modules))
        #expect(throws: ToolError.self) {
            try Documentation.emitLibraryGraphs(root: output.path, output: output.path, jobs: 2,
                                                run: compiler(Array(Documentation.modules.dropLast())))
        }
    }

    @Test func aCompilationFailureIsNotIgnored() throws {
        _ = try Documentation.emitLibraryGraphs(root: output.path, output: output.path, jobs: 2, run: compiler(Documentation.modules))
        #expect(throws: ToolError.self) {
            try Documentation.emitLibraryGraphs(root: output.path, output: output.path, jobs: 2) { _ in throw ToolError("failed") }
        }
        #expect(try Files.list(output.path) == ["symbolgraph"])
    }
}

struct PublicAPICompatibilityTests {
    typealias Entry = PublicAPI.Entry
    let entry = Entry(path: ["Renderer", "render(_:)"], kind: "swift.method", declaration: "func render(_ source: String) -> String")

    func api(_ modules: (String, [(String, Entry)])...) -> PublicAPI.API {
        modules.map { ($0.0, PublicAPI.Symbols($0.1)) }
    }

    func check(_ before: PublicAPI.API, _ after: PublicAPI.API) -> [String] {
        PublicAPI.incompatibilities(baseline: before, current: after)
    }

    var before: PublicAPI.API { api(("Example", [("render", entry)])) }

    func with(_ entry: Entry, path: [String]? = nil, kind: String? = nil, declaration: String? = nil,
              conformances: [String]? = nil) -> Entry {
        Entry(path: path ?? entry.path, kind: kind ?? entry.kind, declaration: declaration ?? entry.declaration,
              conformances: conformances ?? entry.conformances, sourceDeclaration: entry.sourceDeclaration)
    }

    @Test func anAdditiveMethodDoesNotInvalidateExistingClients() {
        let after = api(("Example", [("render", entry), ("prepare", with(entry, path: ["Renderer", "prepare(_:)"]))]))
        #expect(check(before, after) == [])
    }

    @Test func aRemovedMethodIsReported() {
        #expect(check(before, api(("Example", []))) == ["Removed: Example/Renderer.render(_:)"])
    }

    @Test func aNewThrowingRequirementIsReported() {
        let after = api(("Example", [("render", with(entry, declaration: "func render(_ source: String) throws -> String"))]))
        #expect(check(before, after) == ["Changed: Example/Renderer.render(_:)"])
    }

    @Test func losingAProtocolConformanceIsReported() {
        #expect(check(api(("Example", [("render", with(entry, conformances: ["Sendable"]))])), before)
                == ["Lost conformance: Example/Renderer.render(_:)"])
    }

    @Test func anAddedEnumCaseBreaksExistingExhaustiveSwitches() {
        let mode = with(entry, path: ["Mode"], kind: "swift.enum", declaration: "enum Mode")
        let after = api(("Example", [("mode", mode), ("new", with(entry, path: ["Mode", "new"], kind: "swift.enum.case"))]))
        #expect(check(api(("Example", [("mode", mode)])), after) == ["Added case to existing enum: Example/Mode.new"])
    }

    var profile: (key: String, type: Entry, block: Entry) {
        let type = with(entry, path: ["Profile"], kind: "swift.struct", declaration: "struct Profile")
        return ("s:4Core7ProfileV", type, with(type, kind: "swift.extension", declaration: "extension Profile"))
    }

    @Test func aForeignTypeContextIsNotARemovedPublicType() {
        let (key, type, block) = profile
        let before = api(("Core", [(key, type)]), ("Extras", [("extension", block), ("gfm", entry)]))
        #expect(check(before, api(("Core", [(key, type)]), ("Extras", [("gfm", entry)]))) == [])
    }

    @Test func normalisationStillRejectsRemovingAnExtensionMember() {
        let (key, type, block) = profile
        let before = api(("Core", [(key, type)]), ("Extras", [("extension", block), ("gfm", entry)]))
        #expect(check(before, api(("Core", [(key, type)]), ("Extras", []))) == ["Removed: Extras/Renderer.render(_:)"])
    }

    @Test func normalisationStillRejectsRemovingTheDefiningType() {
        let (key, type, block) = profile
        let before = api(("Core", [(key, type)]), ("Extras", [("extension", block)]))
        #expect(check(before, api(("Core", []), ("Extras", []))) == ["Removed: Core/Profile"])
    }

    @Test func legacySendableDisplayNeedsExactSourceEvidence() {
        let old = with(entry, declaration: "typealias Hook = @Sendable (Input) -> Output")
        var new = with(old, declaration: "typealias Hook = (Input) -> Output")
        #expect(!PublicAPI.sameDeclaration(old, new))
        new.sourceDeclaration = "public typealias Hook = @Sendable (Input) -> Output"
        #expect(PublicAPI.sameDeclaration(old, new))
        new.sourceDeclaration = "public typealias Hook = (Input) -> Output"
        #expect(!PublicAPI.sameDeclaration(old, new))
    }

    @Test func sendableCannotMoveToADifferentCallbackParameter() {
        let old = with(entry, declaration: "init(first: @Sendable () -> Void, second: () -> Void)")
        var new = with(old, declaration: "init(first: () -> Void, second: () -> Void)")
        new.sourceDeclaration = "public init(first: () -> Void, second: @Sendable () -> Void)"
        #expect(!PublicAPI.sameDeclaration(old, new))
    }

    @Test func aBodyAnnotationCannotStandInForTheSignature() {
        let lines = ["public init(", "    action: @escaping () -> Void", ") {", "    let work: @Sendable () -> Void", "}"]
        let header = PublicAPI.declarationSource(lines, 0)
        #expect(!header.contains("@Sendable"))
        let old = with(entry, declaration: "init(action: @escaping @Sendable () -> Void)")
        var new = with(old, declaration: "init(action: @escaping () -> Void)")
        new.sourceDeclaration = header
        #expect(!PublicAPI.sameDeclaration(old, new))
    }

    @Test func graphsAreReadFromSourcesOfTheirOwnModule() throws {
        let directory = try TemporaryDirectory()
        let root = directory.path
        try directory.write("public func render(\n    _ text: String\n) -> String {\n    text\n}\n", to: "Sources/GMSetzer/A.swift")
        for module in PublicAPI.modules {
            let uri = module == "GMSetzer" ? "file://\(root)/Sources/GMSetzer/A.swift" : "file://\(root)/Sources/\(module)/B.swift"
            let symbols = """
                [{"accessLevel": "public", "identifier": {"precise": "s:\(module)"}, "pathComponents": ["T\(module)"],
                  "kind": {"identifier": "swift.struct"}, "declarationFragments": [{"spelling": "struct  T"}],
                  "location": {"uri": "\(uri)", "position": {"line": 0}}},
                 {"accessLevel": "internal", "identifier": {"precise": "s:hidden"}, "pathComponents": ["H"],
                  "kind": {"identifier": "swift.struct"}, "declarationFragments": [], "location": {"uri": "\(uri)"}}]
                """
            let relationships = #"[{"kind": "conformsTo", "source": "s:\#(module)", "target": "s:s8SendableP"}]"#
            try directory.write(#"{"symbols": \#(symbols), "relationships": \#(relationships)}"#, to: "graphs/\(module).symbols.json")
        }
        try directory.write(#"{"symbols": [{"accessLevel": "public", "identifier": {"precise": "s:render"}, "pathComponents": ["render(_:)"], "kind": {"identifier": "swift.func"}, "declarationFragments": [{"spelling": "func render(_ text: String) -> String"}], "location": {"uri": "file://\#(root)/Sources/GMSetzer/A.swift", "position": {"line": 0}}}]}"#,
                            to: "graphs/GMSetzer@Swift.symbols.json")
        let current = try PublicAPI.publicAPI(graphDirectory: Paths.join(root, "graphs"), root: root)
        #expect(current.map(\.module) == PublicAPI.modules && current.allSatisfy { $0.symbols.count >= 1 })
        let gmsetzer = try #require(current.first?.symbols)
        #expect(gmsetzer["s:GMSetzer"]?.conformances == [#"{"target": "s:s8SendableP"}"#])
        #expect(gmsetzer["s:GMSetzer"]?.declaration == "struct T")
        #expect(gmsetzer["s:render"]?.sourceDeclaration == "public func render( _ text: String ) -> String")
        #expect(gmsetzer["s:hidden"] == nil)
        try Files.remove(Paths.join(root, "graphs/SetzerHTML.symbols.json"))
        #expect(throws: ToolError.self) { try PublicAPI.publicAPI(graphDirectory: Paths.join(root, "graphs"), root: root) }
    }

    @Test func theFrozenBaselineReadsAndWritesUnchanged() throws {
        let path = Paths.join(repositoryRoot, PublicAPI.baselinePath)
        let baseline = try PublicAPI.readBaseline(path)
        // The frozen file's status line was edited by hand; the modules are compared exactly.
        let recorded = try Files.json(path)
        #expect(PublicAPI.baselineJSON(baseline)["modules"]?.formatted(sortedKeys: true)
                == recorded["modules"]?.formatted(sortedKeys: true))
        #expect(PublicAPI.incompatibilities(baseline: baseline, current: baseline) == [])
    }
}
