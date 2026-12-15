import BenchmarkCorpus
import Foundation

let arguments = Array(CommandLine.arguments.dropFirst())
enum ProbeError: Error { case arguments }
guard arguments.count == 2, arguments[0] == "--output" else { throw ProbeError.arguments }
var rows: [[String: String]] = []
for id in ReleaseLintWorkload.identifiers {
    do { rows.append(try ReleaseLintWorkload.make(id).inventory) }
    catch { rows.append(["id": id, "status": "blocked", "error": String(describing: error)]) }
}
let data = try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
try data.write(to: URL(fileURLWithPath: arguments[1]), options: .withoutOverwriting)
