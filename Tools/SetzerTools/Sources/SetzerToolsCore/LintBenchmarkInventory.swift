import Foundation

extension BenchmarkRunners.Lint {
    public static let inputContractPath = "Docs/Validation/L11/performance/wp25d2-input-contract.json"

    public static let nativeInputContractPath = "Docs/Validation/L11/performance/wp25d3b-input-contract.json"

    /// Rejects stale binaries, missing controls and partial full-input cases
    /// before sampling. The frozen contract is included in source digests.
    public static func validateInventory(_ inventory: JSON, listedNames: [String], contract: JSON,
                                         nativeCodeHeavy: Bool = false) throws {
        let sizes = ["100 KB", "1 MB", "5 MB"]
        let prefixes = nativeCodeHeavy ? ["GMSetzer Lint native-all code-heavy "] : [
            "GMSetzer Lint off ", "GMSetzer native-legacy analysis ",
            "GMSetzer Lint recommended ", "GMSetzer Lint recommended full GFM "]
        let caseCount = prefixes.count * sizes.count
        guard contract["schemaVersion"]?.int == 1, let expected = contract["cases"]?.array,
              expected.count == caseCount, let rows = inventory.array, rows.count == caseCount else {
            throw ToolError("Expected the \(caseCount)-case lint inventory and input contract")
        }
        let names = Set(prefixes.flatMap { prefix in sizes.map { prefix + $0 } })
        let contractNames = expected.compactMap { $0["name"]?.string }
        let rowNames = rows.compactMap { $0["name"]?.string }
        let listedBases = listedNames.map { $0.components(separatedBy: " (")[0] }
        guard contractNames.count == caseCount, Set(contractNames) == names,
              rowNames.count == caseCount, Set(rowNames) == names,
              listedBases.count == caseCount, Set(listedBases) == names else {
            throw ToolError("Missing, duplicate or unexpected lint cases")
        }
        for spec in expected {
            let name = spec["name"]!.string!
            let row = rows.first { $0["name"]?.string == name }!
            guard let fields = spec.object, fields["bytes"]?.string != nil,
                  fields["inputSHA512"]?.string?.count == 128,
                  fields["corpus"]?.string != nil, fields["completeness"]?.string != nil,
                  let configuration = row["configuration"]?.string, !configuration.isEmpty,
                  let countText = row["findings"]?.string, let count = Int(countText), count >= 0,
                  (spec["mode"]?.string == "native-legacy" || count <= 10_000)
            else { throw ToolError("Invalid lint inventory or contract: \(name)") }
            for (key, value) in fields.members where key != "inputSHA256" {
                guard row[key] == value else { throw ToolError("Lint input/preflight mismatch: \(name), \(key)") }
            }
        }
    }
}
