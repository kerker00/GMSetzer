import Foundation

/// Regular files of a gzip-compressed tar archive, read into memory.
///
/// `gzip` decompresses; the tar stream (ustar, with pax and GNU long names) is
/// read here, so nothing is extracted to disk and no member path can escape.
public struct TarArchive: Sendable {
    public private(set) var names: [String] = []
    private var files: [String: [UInt8]] = [:]

    public init() {}

    public static func readGzip(_ path: String) throws -> TarArchive {
        try TarArchive(tar: Processes.data(["gzip", "-dc", path]))
    }

    public subscript(name: String) -> [UInt8]? { files[name] }

    public mutating func add(_ name: String, _ bytes: [UInt8]) {
        if files.updateValue(bytes, forKey: name) == nil { names.append(name) }
    }

    public init(tar bytes: [UInt8]) throws {
        var offset = 0
        var longName: String?
        while offset + 512 <= bytes.count {
            let header = bytes[offset..<offset + 512]
            if header.allSatisfy({ $0 == 0 }) { break }
            func field(_ start: Int, _ length: Int) -> String {
                let slice = header.dropFirst(start).prefix(length)
                return String(decoding: slice.prefix { $0 != 0 }, as: UTF8.self)
            }
            let stored = header.dropFirst(148).prefix(8)
            let computed = header.enumerated().reduce(0) { sum, item in
                sum + ((148..<156).contains(item.offset) ? 32 : Int(item.element))
            }
            guard let checksum = Int(field(148, 8).trimmingCharacters(in: .whitespaces), radix: 8), checksum == computed,
                  !stored.isEmpty
            else { throw ToolError("invalid tar header at byte \(offset)") }
            guard let size = Int(field(124, 12).trimmingCharacters(in: .whitespaces), radix: 8) else {
                throw ToolError("invalid tar member size at byte \(offset)")
            }
            let start = offset + 512
            guard start + size <= bytes.count else { throw ToolError("truncated tar archive") }
            let content = Array(bytes[start..<start + size])
            offset = start + (size + 511) / 512 * 512
            let type = header[header.startIndex + 156]
            var name = field(0, 100)
            let prefix = field(345, 155)
            if field(257, 6).hasPrefix("ustar"), !prefix.isEmpty { name = prefix + "/" + name }
            if let override = longName { name = override; longName = nil }
            switch type {
            case UInt8(ascii: "x"):
                longName = TarArchive.paxPath(content)
            case UInt8(ascii: "L"):
                longName = String(decoding: content.prefix { $0 != 0 }, as: UTF8.self)
            case 0, UInt8(ascii: "0"), UInt8(ascii: "7"):
                add(name, content)
            default:
                break
            }
        }
    }

    private static func paxPath(_ content: [UInt8]) -> String? {
        var path: String?
        var index = 0
        while index < content.count {
            guard let space = content[index...].firstIndex(of: 0x20),
                  let length = Int(String(decoding: content[index..<space], as: UTF8.self)), length > 0,
                  index + length <= content.count
            else { break }
            let record = String(decoding: content[(space + 1)..<(index + length - 1)], as: UTF8.self)
            if record.hasPrefix("path=") { path = String(record.dropFirst(5)) }
            index += length
        }
        return path
    }

    /// An uncompressed ustar stream of the files in recorded order. Paths
    /// that cannot be split into a ustar prefix and name are truncated.
    public func tarBytes() -> [UInt8] {
        var output: [UInt8] = []
        for name in names {
            let content = files[name]!
            var header = [UInt8](repeating: 0, count: 512)
            func put(_ text: String, at start: Int, _ length: Int) {
                for (index, byte) in text.utf8.prefix(length).enumerated() { header[start + index] = byte }
            }
            func octal(_ value: Int, _ length: Int) -> String {
                let digits = String(value, radix: 8)
                return String(repeating: "0", count: max(0, length - 1 - digits.count)) + digits
            }
            // ustar stores long paths as a prefix (up to 155 bytes) and a name (up to 100).
            var stored = name, prefix = ""
            if name.utf8.count > 100, let split = name.indices.filter({ name[$0] == "/" }).first(where: { index in
                name[..<index].utf8.count <= 155 && name[name.index(after: index)...].utf8.count <= 100
            }) {
                prefix = String(name[..<split])
                stored = String(name[name.index(after: split)...])
            }
            put(stored, at: 0, 100)
            put(prefix, at: 345, 155)
            put(octal(0o644, 8), at: 100, 8)
            put(octal(0, 8), at: 108, 8)
            put(octal(0, 8), at: 116, 8)
            put(octal(content.count, 12), at: 124, 12)
            put(octal(0, 12), at: 136, 12)
            header[156] = UInt8(ascii: "0")
            put("ustar", at: 257, 6)
            put("00", at: 263, 2)
            for index in 148..<156 { header[index] = 0x20 }
            let checksum = header.reduce(0) { $0 + Int($1) }
            put(String(repeating: "0", count: max(0, 6 - String(checksum, radix: 8).count)) + String(checksum, radix: 8), at: 148, 6)
            header[154] = 0
            output += header + content
            output += [UInt8](repeating: 0, count: (512 - content.count % 512) % 512)
        }
        return output + [UInt8](repeating: 0, count: 1024)
    }
}
