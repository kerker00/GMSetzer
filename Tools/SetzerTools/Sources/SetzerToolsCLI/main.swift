import Foundation
import SetzerToolsCore

let usage = """
    usage: setzer-tools <command> [options]

    Commands:
      release-version <tag>          require a SemVer tag, matching runtime identity and final notes
      release-qualification --commit <sha> [--run-id <id>] [--output <file>]
                                     verify complete exact-commit main CI through GitHub
      release-consumer --revision <sha> [--version <version>] --output <new-dir>
                                     run isolated anonymous-HTTPS Debug/Release consumers
      lint-ledger [--summary]        check the GMSetzer Lint reference ledger
      reference-catalogues <dir> [--fetch] [--write-receipt <date>]
                                     compare the ledger with the pinned upstream catalogues
      build-docs [--output-dir <dir>] [--jobs <n>]
                                     build all seven DocC archives with warnings as errors
      check-api --graph-dir <dir> [--baseline <file>] [--write-baseline]
                                     check the frozen 1.0 source API
      parse-budget <results.md> [--baseline <results.md> --max-regression-percent <p>]
                                     check M1 parse budgets in package-benchmark output
      m2-budget <results.md> --baseline <m2-baseline.md> --allowance <inline-budget.json>
                [--variant core|selected-registry|selected-inline]
                                     check M2 total-parse growth against the frozen M1 baseline
      progressive-html-budget <evidence-dir> [--source-root <dir> [--include-measurement-tools]]
                                     verify archived M6 progressive HTML evidence and budgets

    Generators (offline except update-specs):
      inline-tables [--check]        regenerate Sources/SetzerSyntax/InlineTables.swift from Scripts/Data
                                     (--check: fail if the checked-in file differs)
      update-specs                   download the pinned CommonMark/GFM specifications and replace
                                     the test fixtures after verifying their digests

    Measurement runners (build the measured binaries first; full runs need
    owner confirmation):
      hardening-benchmarks --tool <exe> --binary <exe> --output <dir> [--swift <exe>]
                [--timeout-seconds <s>] --list|--smoke|--run-all
                                     run the 69-case hardening series
      lint-release-acceptance --tool <BenchmarkTool> --binary <ReleaseLintBenchmarks> --output <new-.artifacts-dir> [--run --approval <json>]
      lint-benchmarks --tool <exe> --binary <exe> --output <dir> [--native-code-heavy] [--run]
                                     list or measure the nine Lint benchmark cases
      fuzz-linux --output <dir> [--seconds <n>]
                                     run the libFuzzer campaign (Linux)
      scan-probe --output <dir> [--asan]
                                     build and run the scanner probe
      parser-comparison --swift-probe <exe> --md4c-probe <exe> --pulldown-probe <exe>
                --external-receipt <json> --output <dir> [--run-all]
                                     compare canonical HTML and timings across parsers
      progressive-html-matrix --binary <exe> --allocator <lib> --output <dir>
                [--swift <exe>] [--smoke]
                                     run the M6 progressive HTML matrix (Linux)

    Budget commands print a JSON report and exit with 0 (pass), 1 (budget
    failure) or 2 (invalid or incomplete data).

    Run inside a GMSetzer checkout, for example:
      swift run --package-path Tools/SetzerTools setzer-tools lint-ledger
    """

/// Command-line arguments: positional values and `--name [value]` options.
struct Arguments {
    var positional: [String] = []
    var options: [String: String] = [:]
    var flags: Set<String> = []

    init(_ arguments: ArraySlice<String>, valued: Set<String>, flags known: Set<String>) throws {
        var iterator = arguments.makeIterator()
        while let argument = iterator.next() {
            if valued.contains(argument) {
                guard let value = iterator.next() else { throw ToolError("\(argument) needs a value") }
                options[argument] = value
            } else if known.contains(argument) {
                flags.insert(argument)
            } else if argument.hasPrefix("--") {
                throw ToolError("unknown option \(argument)")
            } else {
                positional.append(argument)
            }
        }
    }
}

func standardError(_ text: String) { FileHandle.standardError.write(Data((text + "\n").utf8)) }

/// Prints a budget report; failures exit with 1, invalid data with 2.
func budget(_ report: () throws -> JSON) -> Int32 {
    do {
        let report = try report()
        print(report.formatted(), terminator: "")
        return report["failures"]?.array?.isEmpty == false ? 1 : 0
    } catch {
        standardError("\(error)")
        return 2
    }
}

extension Arguments {
    /// The value of a required option.
    func required(_ name: String) throws -> String {
        guard let value = options[name] else { throw ToolError("\(name) is required") }
        return value
    }

    func number<T: LosslessStringConvertible>(_ name: String, default fallback: T) throws -> T {
        guard let text = options[name] else { return fallback }
        guard let value = T(text) else { throw ToolError("\(name) must be a number") }
        return value
    }
}

func execute(_ arguments: [String]) async throws -> Int32 {
    guard let command = arguments.dropFirst().first else { throw ToolError(usage) }
    let rest = arguments.dropFirst(2)
    switch command {
    case "release-qualification":
        let parsed = try Arguments(rest, valued: ["--commit", "--run-id", "--output"], flags: [])
        guard parsed.positional.isEmpty else { throw ToolError("unexpected qualification argument") }
        let runID: Int?
        if let value = parsed.options["--run-id"] {
            guard let number = Int(value), number > 0 else { throw ToolError("run ID must be positive") }
            runID = number
        } else { runID = nil }
        let receipt = try ReleaseQualification.verify(commit: parsed.required("--commit"), runID: runID)
        if let output = parsed.options["--output"] { try Files.create(receipt.formatted(), at: output) }
        print(receipt.formatted(), terminator: "")
    case "release-consumer":
        let parsed = try Arguments(rest, valued: ["--revision", "--version", "--output"], flags: [])
        guard parsed.positional.isEmpty else { throw ToolError("unexpected consumer argument") }
        try ReleaseConsumer.run(root: Repository.root(), revision: parsed.required("--revision"),
                                version: parsed.options["--version"], output: Paths.absolute(parsed.required("--output")))
    case "release-version":
        let parsed = try Arguments(rest, valued: [], flags: [])
        guard parsed.positional.count == 1 else { throw ToolError("release-version needs exactly one tag") }
        try ReleaseVersion.validate(root: try Repository.root(), tag: parsed.positional[0])
        print("Release identity and final notes match \(parsed.positional[0]).")
    case "lint-ledger":
        let parsed = try Arguments(rest, valued: [], flags: ["--summary"])
        let data = try LintLedger.check(root: try Repository.root())
        print(parsed.flags.contains("--summary") ? LintLedger.summary(data) : "Lint reference ledger is complete and consistent.")
    case "reference-catalogues":
        let parsed = try Arguments(rest, valued: ["--write-receipt"], flags: ["--fetch"])
        guard parsed.positional.count == 1 else { throw ToolError("reference-catalogues needs one directory") }
        let root = try Repository.root(), directory = Paths.absolute(parsed.positional[0])
        let ledger = try Files.json(Paths.join(root, LintLedger.path))
        if parsed.flags.contains("--fetch") { try await ReferenceCatalogues.fetch(ledger: ledger, directory: directory) }
        let (results, problems) = try ReferenceCatalogues.compare(ledger: ledger, directory: directory)
        for result in results {
            print("\(result["reference"]!.string!): \(result["entries"]!.int!) entries, \(result["matches"]!.bool! ? "match" : "MISMATCH")")
        }
        guard problems.isEmpty else { throw ToolError(problems.joined(separator: "\n")) }
        if let date = parsed.options["--write-receipt"] {
            let receipt = try ReferenceCatalogues.receipt(root: root, date: date, results: results)
            let output = Paths.join(root, ReferenceCatalogues.receiptPath)
            try Files.createDirectory((output as NSString).deletingLastPathComponent)
            try Files.write(receipt.formatted(), to: output)
            print("Wrote \(ReferenceCatalogues.receiptPath)")
        }
        standardError("All pinned catalogues match the ledger.")
    case "build-docs":
        let parsed = try Arguments(rest, valued: ["--output-dir", "--jobs"], flags: [])
        guard let jobs = Int(parsed.options["--jobs"] ?? "2") else { throw ToolError("--jobs must be a number") }
        let root = try Repository.root()
        let output = parsed.options["--output-dir"] ?? Paths.join(root, ".build/documentation")
        for line in try Documentation.build(root: root, output: output, jobs: jobs) { print(line) }
    case "check-api":
        let parsed = try Arguments(rest, valued: ["--graph-dir", "--baseline"], flags: ["--write-baseline"])
        guard let graphs = parsed.options["--graph-dir"] else { throw ToolError("check-api needs --graph-dir") }
        let root = try Repository.root()
        print(try PublicAPI.check(root: root, graphDirectory: graphs,
                                  baseline: parsed.options["--baseline"] ?? Paths.join(root, PublicAPI.baselinePath),
                                  writeBaseline: parsed.flags.contains("--write-baseline")))
    case "parse-budget":
        let parsed = try Arguments(rest, valued: ["--baseline", "--max-regression-percent"], flags: [])
        guard parsed.positional.count == 1 else { throw ToolError("parse-budget needs one results file") }
        if parsed.options["--baseline"] == nil, parsed.options["--max-regression-percent"] != nil {
            throw ToolError("--max-regression-percent requires --baseline")
        }
        let percent = try parsed.options["--max-regression-percent"].map { text in
            guard let value = Double(text) else { throw ToolError("--max-regression-percent must be a number") }
            return value
        }
        return budget {
            try ParseBudget.evaluate(ParseBudget.parseResults(Files.text(parsed.positional[0])),
                                     baseline: parsed.options["--baseline"].map { try ParseBudget.parseResults(Files.text($0)) },
                                     regressionPercent: percent)
        }
    case "m2-budget":
        let parsed = try Arguments(rest, valued: ["--baseline", "--allowance", "--variant"], flags: [])
        guard parsed.positional.count == 1, let baseline = parsed.options["--baseline"], let allowance = parsed.options["--allowance"] else {
            throw ToolError("m2-budget needs one results file, --baseline and --allowance")
        }
        let variant = parsed.options["--variant"] ?? "core"
        guard ParseBudget.variants[variant] != nil else { throw ToolError("--variant must be core, selected-registry or selected-inline") }
        return budget {
            try ParseBudget.checkM2(results: parsed.positional[0], baseline: baseline, allowance: allowance, variant: variant)
        }
    case "progressive-html-budget":
        let parsed = try Arguments(rest, valued: ["--source-root"], flags: ["--include-measurement-tools"])
        guard parsed.positional.count == 1 else { throw ToolError("progressive-html-budget needs one evidence directory") }
        let include = parsed.flags.contains("--include-measurement-tools")
        guard !include || parsed.options["--source-root"] != nil else {
            throw ToolError("--include-measurement-tools requires --source-root")
        }
        return budget {
            try ProgressiveHTMLBudget.check(directory: parsed.positional[0], sourceRoot: parsed.options["--source-root"],
                                            includeMeasurementTools: include)
        }
    case "inline-tables":
        let parsed = try Arguments(rest, valued: [], flags: ["--check"])
        let root = try Repository.root()
        let generated = try InlineTables.generate(root: root)
        let path = Paths.join(root, InlineTables.output)
        if parsed.flags.contains("--check") {
            guard try Files.text(path) == generated else { throw ToolError("\(InlineTables.output) differs from its generated form") }
            print("\(InlineTables.output) matches its pinned inputs.")
        } else {
            try Files.write(generated, to: path)
            print("Wrote \(InlineTables.output)")
        }
    case "update-specs":
        _ = try Arguments(rest, valued: [], flags: [])
        try await SpecFixtures.update(root: try Repository.root())
        print("Updated specification examples.")
    case "hardening-benchmarks":
        let parsed = try Arguments(rest, valued: ["--tool", "--binary", "--output", "--swift", "--timeout-seconds"],
                                   flags: ["--list", "--smoke", "--run-all"])
        let modes: [(String, BenchmarkRunners.Hardening.Mode)] = [("--list", .list), ("--smoke", .smoke), ("--run-all", .full)]
        let chosen = modes.filter { parsed.flags.contains($0.0) }
        guard chosen.count == 1 else { throw ToolError("choose exactly one of --list, --smoke or --run-all") }
        let passed = try BenchmarkRunners.Hardening.run(tool: try parsed.required("--tool"), binary: try parsed.required("--binary"),
                                                        output: try parsed.required("--output"),
                                                        swift: parsed.options["--swift"] ?? "swift",
                                                        timeout: try parsed.number("--timeout-seconds", default: 30.0),
                                                        mode: chosen[0].1)
        return passed ? 0 : 1
    case "lint-release-acceptance":
        let parsed = try Arguments(rest, valued: ["--tool", "--binary", "--output", "--approval"], flags: ["--run"])
        try ReleaseLintAcceptance.run(tool: try parsed.required("--tool"), binary: try parsed.required("--binary"),
                                      output: try parsed.required("--output"), measure: parsed.flags.contains("--run"),
                                      approvalPath: parsed.options["--approval"])
    case "lint-benchmarks":
        let parsed = try Arguments(rest, valued: ["--tool", "--binary", "--output"], flags: ["--run", "--native-code-heavy"])
        try BenchmarkRunners.Lint.run(tool: try parsed.required("--tool"), binary: try parsed.required("--binary"),
                                      output: try parsed.required("--output"), measure: parsed.flags.contains("--run"),
                                      nativeCodeHeavy: parsed.flags.contains("--native-code-heavy"))
    case "fuzz-linux":
        let parsed = try Arguments(rest, valued: ["--output", "--seconds"], flags: [])
        try FuzzCampaign.run(output: try parsed.required("--output"), seconds: try parsed.number("--seconds", default: 180))
    case "scan-probe":
        let parsed = try Arguments(rest, valued: ["--output"], flags: ["--asan"])
        try ScanProbe.run(output: try parsed.required("--output"), asan: parsed.flags.contains("--asan"))
    case "parser-comparison":
        let parsed = try Arguments(rest, valued: ["--swift-probe", "--md4c-probe", "--pulldown-probe", "--external-receipt", "--output"],
                                   flags: ["--run-all"])
        try ParserComparison.run(swiftProbe: try parsed.required("--swift-probe"), md4cProbe: try parsed.required("--md4c-probe"),
                                 pulldownProbe: try parsed.required("--pulldown-probe"),
                                 externalReceipt: try parsed.required("--external-receipt"),
                                 output: try parsed.required("--output"), runAll: parsed.flags.contains("--run-all"))
    case "progressive-html-matrix":
        let parsed = try Arguments(rest, valued: ["--binary", "--allocator", "--output", "--swift"], flags: ["--smoke"])
        try ProgressiveMatrix.run(binary: try parsed.required("--binary"), allocator: try parsed.required("--allocator"),
                                  output: try parsed.required("--output"), swift: parsed.options["--swift"] ?? "swift",
                                  smoke: parsed.flags.contains("--smoke"))
    case "help", "--help", "-h":
        print(usage)
    default:
        throw ToolError("unknown command \(command)\n\n\(usage)")
    }
    return 0
}

do {
    exit(try await execute(CommandLine.arguments))
} catch {
    standardError("\(error)")
    exit(1)
}
