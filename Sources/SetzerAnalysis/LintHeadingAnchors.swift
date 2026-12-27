import SetzerSyntax

/// Shared heading identity for workspace resolution and generated TOCs.
/// Each entry is retained for resource accounting, including duplicate HTML IDs.
struct LintHeadingAnchors {
    let entries: [String]
    let headings: [Int: String]
    let complete: Bool
    let locations: [LintDocumentAnchor]
    init(_ facts: RecommendedFacts, policy: LintSlugPolicy, excluding: LintRanges = LintRanges([]),
         isCancelled: @escaping @Sendable () -> Bool, reserve: (Int) throws -> Void = { _ in }, collectLocations: Bool = false) throws {
        var entries: [String] = [], headings: [Int: String] = [:]
        var slugs: Set<[UInt8]> = [], suffixes: [[UInt8]: Int] = [:], complete = true, bytes = 0
        var locations: [LintDocumentAnchor] = []
        func append(_ text: String, at range: SourceRange) throws {
            guard entries.count < 100_000, text.utf8.count <= 1_000_000 - bytes else { throw LintUnsupportedSyntax(.documentAnchorLimit) }
            try reserve(text.utf8.count)
            entries.append(text); bytes += text.utf8.count
            if collectLocations { locations.append(.init(identifier: text, source: range)) }
        }
        for element in facts.html where !excluding.intersects(element.range) {
            if isCancelled() { throw LintStop.cancelled }
            if let id = element.attributes["id"] { try append(id, at: element.range) }
            if element.name == "a", let name = element.attributes["name"] { try append(name, at: element.range) }
        }
        for index in facts.nodes(.heading) where !excluding.intersects(facts.document.nodeRange(at: index)) {
            if isCancelled() { throw LintStop.cancelled }
            let title = facts.text(index)
            let base = policy.slug(title)
            if isCancelled() { throw LintStop.cancelled }
            if let base, base.utf8.count <= 4096 {
                let key = Array(base.utf8)
                var number = suffixes[key] ?? 0, slug = number == 0 ? base : base + "-" + String(number)
                while slugs.contains(Array(slug.utf8)) {
                    if isCancelled() { throw LintStop.cancelled }
                    number += 1; slug = base + "-" + String(number)
                }
                suffixes[key] = number + 1; slugs.insert(Array(slug.utf8)); headings[index] = slug; try append(slug, at: facts.document.nodeRange(at: index))
            } else { complete = false }
            let text = Array(title.utf8)
            if text.last == 125, let opening = text.lastIndex(of: 123), opening + 2 < text.count, text[opening + 1] == 35 {
                let custom = text[(opening + 2)..<(text.count - 1)]
                if !custom.isEmpty, custom.allSatisfy({ (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95 }) {
                    try append(String(decoding: custom, as: UTF8.self), at: facts.document.nodeRange(at: index))
                }
            }
        }
        self.entries = entries; self.headings = headings; self.complete = complete
        self.locations = locations
    }
}
