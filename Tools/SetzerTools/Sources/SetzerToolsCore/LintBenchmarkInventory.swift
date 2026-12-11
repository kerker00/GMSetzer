import Foundation

extension BenchmarkRunners.Lint {
    public static let inputContractPath = "Docs/Validation/L11/performance/wp25d2-input-contract.json"

    /// Rejects stale binaries, missing controls and partial full-input cases
    /// before sampling. The frozen contract is included in source digests.
    public static func validateInventory(_ inventory: JSON, listedNames: [String], contract: JSON) throws {
        guard contract["schemaVersion"]?.int == 1, let expected = contract["cases"]?.array,
              expected.count == 12, let rows = inventory.array, rows.count == 12 else {
            throw ToolError("Expected the twelve-case lint inventory and input contract")
        }
        let sizes = ["100 KB", "1 MB", "5 MB"]
        let prefixes = ["GMSetzer Lint off ", "GMSetzer native-legacy analysis ",
                        "GMSetzer Lint recommended ", "GMSetzer Lint recommended full GFM "]
        let names = Set(prefixes.flatMap { prefix in sizes.map { prefix + $0 } })
        let contractNames = expected.compactMap { $0["name"]?.string }
        let rowNames = rows.compactMap { $0["name"]?.string }
        let listedBases = listedNames.map { $0.components(separatedBy: " (")[0] }
        guard contractNames.count == 12, Set(contractNames) == names,
              rowNames.count == 12, Set(rowNames) == names,
              listedBases.count == 12, Set(listedBases) == names else {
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
