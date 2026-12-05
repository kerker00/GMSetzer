import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Downloads a URL into memory; anything but HTTP 200 is an error.
enum Download {
    static func bytes(_ address: String, userAgent: String = "gmsetzer-tools") async throws -> [UInt8] {
        guard let url = URL(string: address) else { throw ToolError("invalid URL \(address)") }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode, status == 200 else {
            throw ToolError("\(address): HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        }
        return [UInt8](data)
    }
}

// MARK: - Specification fixtures

/// The pinned CommonMark and GFM specification examples in
/// `Tests/SetzerSpecTests/Resources` (CC-BY-SA 4.0).
public enum SpecFixtures {
    public static let commonMarkVersion = "0.31.2"
    /// This Swift fork revision reproduces the existing upstream GFM corpus,
    /// including its two task list examples marked "disabled".
    public static let gfmRevision = "08ddb528923cc1a6527e02b7a1aee9e516ca749a"
    public static let commonMarkURL = "https://spec.commonmark.org/\(commonMarkVersion)/spec.json"
    public static let gfmURL = "https://raw.githubusercontent.com/swiftlang/swift-cmark/\(gfmRevision)/test/spec.txt"
    public static let pinned = (commonMark: "d431b29d97b6f73e69d547109cf5081578fac931e72afe95639ebe766c1b2a20",
                                gfm: "7d8e5814befec287ac116786d81ff14e0adc9b13295b4494649e995408fd871c")
    static let resources = "Tests/SetzerSpecTests/Resources"
    public static var commonMarkPath: String { "\(resources)/commonmark-\(commonMarkVersion).json" }
    public static let gfmPath = "\(resources)/gfm-0.29.json"

    /// Downloads both pinned sources and replaces the fixtures.
    public static func update(root: String) async throws {
        let commonMark = try await Download.bytes(commonMarkURL)
        let gfm = try await Download.bytes(gfmURL)
        try install(root: root, commonMark: commonMark, gfm: gfm)
    }

    /// Verifies both downloads before either fixture is replaced.
    public static func install(root: String, commonMark: [UInt8], gfm: [UInt8],
                               digests: (commonMark: String, gfm: String) = pinned) throws {
        for (name, bytes, digest) in [("commonmark.json", commonMark, digests.commonMark), ("gfm.txt", gfm, digests.gfm)]
        where SHA256.hex(bytes) != digest {
            throw ToolError("Unexpected contents for \(name); fixtures were not updated")
        }
        guard let text = String(validating: gfm, as: UTF8.self) else { throw ToolError("gfm.txt is not valid UTF-8") }
        let converted = try convertGFM(text).formatted(indentWidth: 1, asciiOnly: false)
        try Data(commonMark).write(to: URL(fileURLWithPath: Paths.join(root, commonMarkPath)))
        try Files.write(converted, to: Paths.join(root, gfmPath))
    }

    /// The GFM specification (`spec.txt`) in the CommonMark JSON layout:
    /// markdown, html, example number, start/end lines, section and the
    /// extension named in the example fence (`example table` → `table`).
    public static func convertGFM(_ text: String) throws -> JSON {
        let fence = String(repeating: "`", count: 32)
        let opener = fence + " example"
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        var examples: [JSON] = []
        var section: String?
        var index = 0
        var number = 0
        func block(until terminator: String) throws -> [String] {
            var collected: [String] = []
            while true {
                guard index < lines.count else { throw ToolError("unterminated example \(number + 1)") }
                if lines[index] == terminator { return collected }
                collected.append(lines[index])
                index += 1
            }
        }
        func joined(_ part: [String]) -> JSON {
            .string(part.isEmpty ? "" : (part.joined(separator: "\n") + "\n").replacingOccurrences(of: "\u{2192}", with: "\t"))
        }
        while index < lines.count {
            let line = lines[index]
            if let heading = line.wholeMatch(of: /#{1,6} (.*)/) {
                section = String(heading.output.1).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if line.hasPrefix(opener) {
                let suffix = String(line.dropFirst(opener.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                let start = index + 1
                index += 1
                let markdown = try block(until: ".")
                index += 1
                let html = try block(until: fence)
                number += 1
                examples.append(["markdown": joined(markdown), "html": joined(html), "example": JSON(number),
                                 "start_line": JSON(start), "end_line": JSON(index + 1),
                                 "section": section.map(JSON.string) ?? .null,
                                 "extension": suffix.isEmpty ? .null : .string(suffix)])
            }
            index += 1
        }
        return .array(examples)
    }
}

// MARK: - Inline tables

/// The dependency-free entity and case-folding tables in
/// `Sources/SetzerSyntax/InlineTables.swift`, generated offline from the
/// pinned inputs in `Scripts/Data`.
public enum InlineTables {
    public static let output = "Sources/SetzerSyntax/InlineTables.swift"
    public static let entityInput = "Scripts/Data/cmark-entities.inc"
    public static let caseFoldInput = "Scripts/Data/CaseFolding-17.0.0.txt"
    public static let pinned = [entityInput: "3932dfa630067813f47be6ae0072e1645c1183bde41140b51443f50857c88909",
                                caseFoldInput: "ff8d8fefbf123574205085d6714c36149eb946d717a0c585c27f0f4ef58c4183"]

    static func literal(_ text: String) -> String {
        "\"" + text.unicodeScalars.map { "\\u{\(String($0.value, radix: 16, uppercase: true))}" }.joined() + "\""
    }

    /// The generated Swift source.
    public static func generate(root: String) throws -> String {
        let entities = try Files.bytes(Paths.join(root, entityInput))
        let folds = try Files.bytes(Paths.join(root, caseFoldInput))
        for (path, digest) in pinned where SHA256.hex(try Files.bytes(Paths.join(root, path))) != digest {
            throw ToolError("\(path) differs from its pinned digest")
        }
        var lines = [
            "// Generated by `setzer-tools inline-tables` (Tools/SetzerTools); do not edit.\n",
            "// Entities: swift-cmark 08ddb528923cc1a6527e02b7a1aee9e516ca749a, BSD-2.\n",
            "// Full case folding: Unicode 17.0.0, Unicode License V3; see NOTICE.\n",
            "// Copyright (c) 2014 John MacFarlane; see NOTICE and Scripts/Data/cmark-COPYING.\n",
            "// Entity input SHA-256: \(SHA256.hex(entities))\n",
            "// Case-fold input SHA-256: \(SHA256.hex(folds))\n\n",
            "internal enum InlineTables {\n", "    static let entities: [String: String] = [\n",
        ]
        let rows = String(decoding: entities, as: UTF8.self)
            .matches(of: /\{\(unsigned char\*\)"([^"]+)", \{([\d, ]+)\}\}/)
        guard rows.count == 2125 else { throw ToolError("expected 2125 entities, found \(rows.count)") }
        for row in rows {
            let values = try row.output.2.split(separator: ",").map { part -> UInt8 in
                guard let value = UInt8(part.trimmingCharacters(in: .whitespaces)) else { throw ToolError("invalid entity byte") }
                return value
            }.filter { $0 != 0 }
            guard let text = String(validating: values, as: UTF8.self) else { throw ToolError("entity \(row.output.1) is not UTF-8") }
            lines.append("        \"\(row.output.1)\": \(literal(text)),\n")
        }
        lines.append("    ]\n\n    static let caseFold: [UInt32: String] = [\n")
        var mappings: [UInt32: String] = [:]
        for row in Text.lines(String(decoding: folds, as: UTF8.self)) {
            let data = row.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0]
                .trimmingCharacters(in: .whitespaces)
            guard !data.isEmpty else { continue }
            let parts = data.split(separator: ";", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 4, let key = UInt32(parts[0], radix: 16) else { throw ToolError("invalid case-fold row: \(row)") }
            guard parts[1] == "C" || parts[1] == "F" else { continue }
            var value = ""
            for code in parts[2].split(separator: " ") {
                guard let number = UInt32(code, radix: 16), let scalar = Unicode.Scalar(number) else {
                    throw ToolError("invalid case-fold mapping: \(row)")
                }
                value.unicodeScalars.append(scalar)
            }
            mappings[key] = value
        }
        guard mappings.count == 1585 else { throw ToolError("expected 1585 case-fold mappings, found \(mappings.count)") }
        for key in mappings.keys.sorted() {
            let hex = String(key, radix: 16, uppercase: true)
            lines.append("        0x\(String(repeating: "0", count: max(0, 4 - hex.count)) + hex): \(literal(mappings[key]!)),\n")
        }
        lines.append("    ]\n}\n")
        return lines.joined()
    }
}
