import Foundation
import LintReferenceCore

// No discovery or background work: catalogue, or a caller-supplied JSON file.
do {
    let args = Array(CommandLine.arguments.dropFirst())
    guard args.count == 1 else { throw ProbeErrorForCLI.usage }
    let output: Data
    if args[0] == "--catalogue" { output = try LintReferenceProbe.catalogue() }
    else { output = try LintReferenceProbe.run(Data(contentsOf: URL(fileURLWithPath: args[0]))) }
    FileHandle.standardOutput.write(output)
    FileHandle.standardOutput.write(Data([10]))
} catch {
    FileHandle.standardError.write(Data("lint-reference: \(error)\n".utf8))
    exit(2)
}
enum ProbeErrorForCLI: Error { case usage }
