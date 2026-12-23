import SetzerSyntax

/// Independently implemented from HTML's character-reference states:
/// https://html.spec.whatwg.org/multipage/parsing.html#character-reference-state
/// Named values reuse the package's existing generated standard data.
internal func decodeHTMLCharacters(_ bytes: ArraySlice<UInt8>, attribute: Bool = false) -> String {
    let input = Array(bytes)
    var output: [UInt8] = [], cursor = 0
    while cursor < input.count {
        if input[cursor] == 13 {
            output.append(10); cursor += 1
            if cursor < input.count && input[cursor] == 10 { cursor += 1 }
        } else if input[cursor] == 0 {
            output.append(contentsOf: "�".utf8); cursor += 1
        } else if input[cursor] == 38, cursor + 1 < input.count {
            if input[cursor + 1] == 35 {
                var end = cursor + 2
                let hex = end < input.count && (input[end] == 120 || input[end] == 88)
                if hex { end += 1 }
                let first = end
                var value: UInt32 = 0
                while end < input.count {
                    let byte = input[end]
                    let digit: UInt32
                    if (48...57).contains(byte) { digit = UInt32(byte - 48) }
                    else if hex && (65...70).contains(byte) { digit = UInt32(byte - 55) }
                    else if hex && (97...102).contains(byte) { digit = UInt32(byte - 87) }
                    else { break }
                    value = min(0x110000, value * (hex ? 16 : 10) + digit)
                    end += 1
                }
                if end > first {
                    if end < input.count && input[end] == 59 { end += 1 }
                    let corrected = htmlNumericReplacement[value] ?? value
                    let scalar = corrected == 0 ? Unicode.Scalar(0xFFFD)! : Unicode.Scalar(corrected) ?? Unicode.Scalar(0xFFFD)!
                    output.append(contentsOf: String(scalar).utf8); cursor = end
                    continue
                }
            } else if let match = InlineDecoding.entity(input, at: cursor) {
                output.append(contentsOf: match.text.utf8); cursor = match.end
                continue
            } else {
                var end = cursor + 1
                var best: (Int, String)?
                while end < input.count && end - cursor <= 32 && asciiAlphanumeric(input[end]) {
                    end += 1
                    let name = String(decoding: input[(cursor + 1)..<end], as: UTF8.self)
                    if HTMLLegacyEntities.names.contains(name) {
                        if let value = InlineDecoding.entity(Array(("&" + name + ";").utf8), at: 0)?.text { best = (end, value) }
                    }
                }
                if let (end, value) = best,
                   !(attribute && end < input.count && (asciiAlphanumeric(input[end]) || input[end] == 61)) {
                    output.append(contentsOf: value.utf8); cursor = end
                    continue
                }
            }
            output.append(38); cursor += 1
        } else { output.append(input[cursor]); cursor += 1 }
    }
    return String(decoding: output, as: UTF8.self)
}

private func asciiAlphanumeric(_ byte: UInt8) -> Bool {
    (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
}

// HTML numeric-character-reference-end-state correction table (standard data).
private let htmlNumericReplacement: [UInt32: UInt32] = [
    0x80: 0x20AC, 0x82: 0x201A, 0x83: 0x0192, 0x84: 0x201E, 0x85: 0x2026,
    0x86: 0x2020, 0x87: 0x2021, 0x88: 0x02C6, 0x89: 0x2030, 0x8A: 0x0160,
    0x8B: 0x2039, 0x8C: 0x0152, 0x8E: 0x017D, 0x91: 0x2018, 0x92: 0x2019,
    0x93: 0x201C, 0x94: 0x201D, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014,
    0x98: 0x02DC, 0x99: 0x2122, 0x9A: 0x0161, 0x9B: 0x203A, 0x9C: 0x0153,
    0x9E: 0x017E, 0x9F: 0x0178,
]
