import Foundation
import SetzerToolsCore

let usage = """
    usage: setzer-tools <command> [options]

    Commands:
      release-version <tag>          require a SemVer tag, matching runtime identity and final notes
      lint-ledger [--summary]        check the GMSetzer Lint reference ledger
      reference-catalogues <dir> [--fetch] [--write-receipt <date>]
                                     compare the ledger with the pinned upstream catalogues
      build-docs [--output-dir <dir>] [--jobs <n>]
                                     build all six DocC archives with warnings as errors
      check-api --graph-dir <dir> [--baseline <file>] [--write-baseline]
                                     check the frozen 1.0 source API
      parse-budget <results.md> [--baseline <results.md> --max-regression-percent <p>]
                                     check M1 parse budgets in package-benchmark output
      m2-budget <results.md> --baseline <m2-baseline.md> --allowance <inline-budget.json>
                [--variant core|selected-registry|selected-inline]
                                     check M2 total-parse growth against the frozen M1 baseline
      progressive-html-budget <evidence-dir> [--source-root <dir> [--include-measurement-tools]]
                                     verify archived M6 progressive HTML evidence and budgets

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

func execute(_ arguments: [String]) async throws -> Int32 {
    guard let command = arguments.dropFirst().first else { throw ToolError(usage) }
    let rest = arguments.dropFirst(2)
    switch command {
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
            try Files.write(receipt.formatted(), to: Paths.join(root, ReferenceCatalogues.receiptPath))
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
