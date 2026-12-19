#if GMSETZER_TEXT_FACTS_PROTOTYPE
/// The workspace duplicate policy collapses only these four ASCII bytes.
/// A NUL is a projection barrier and excludes the entire paragraph.
enum MetricParagraphKey {
    static func normalized(_ text: String) -> [UInt8]? {
        var result: [UInt8] = [], pendingSpace = false
        result.reserveCapacity(text.utf8.count)
        for byte in text.utf8 {
            switch byte {
            case 0: return nil
            case 32, 9, 10, 13: pendingSpace = !result.isEmpty
            default:
                if pendingSpace { result.append(32); pendingSpace = false }
                result.append(byte)
            }
        }
        return result
    }
}
#endif
