/// Rule numbers, names and tags of markdownlint 0.42.2 (revision `92992da`),
/// as its published configuration schema lists them. Used only to understand
/// markdownlint configuration and comments; which rules may run is decided by
/// the verified references in the catalogue. `AliasAcceptanceTests` keeps
/// this table equal to the recorded schema.
enum MarkdownlintNames {
    static let rules: [(identifier: String, names: [String], tags: [String])] = [
        ("MD001", ["heading-increment"], ["headings"]),
        ("MD003", ["heading-style"], ["headings"]),
        ("MD004", ["ul-style"], ["bullet", "ul"]),
        ("MD005", ["list-indent"], ["bullet", "ul", "indentation"]),
        ("MD007", ["ul-indent"], ["bullet", "ul", "indentation"]),
        ("MD009", ["no-trailing-spaces"], ["whitespace"]),
        ("MD010", ["no-hard-tabs"], ["whitespace", "hard_tab"]),
        ("MD011", ["no-reversed-links"], ["links"]),
        ("MD012", ["no-multiple-blanks"], ["whitespace", "blank_lines"]),
        ("MD013", ["line-length"], ["line_length"]),
        ("MD014", ["commands-show-output"], ["code"]),
        ("MD018", ["no-missing-space-atx"], ["headings", "atx", "spaces"]),
        ("MD019", ["no-multiple-space-atx"], ["headings", "atx", "spaces"]),
        ("MD020", ["no-missing-space-closed-atx"], ["headings", "spaces", "atx_closed"]),
        ("MD021", ["no-multiple-space-closed-atx"], ["headings", "spaces", "atx_closed"]),
        ("MD022", ["blanks-around-headings"], ["headings", "blank_lines"]),
        ("MD023", ["heading-start-left"], ["headings", "spaces"]),
        ("MD024", ["no-duplicate-heading"], ["headings"]),
        ("MD025", ["single-title", "single-h1"], ["headings"]),
        ("MD026", ["no-trailing-punctuation"], ["headings"]),
        ("MD027", ["no-multiple-space-blockquote"], ["indentation", "whitespace", "blockquote"]),
        ("MD028", ["no-blanks-blockquote"], ["whitespace", "blockquote"]),
        ("MD029", ["ol-prefix"], ["ol"]),
        ("MD030", ["list-marker-space"], ["ul", "whitespace", "ol"]),
        ("MD031", ["blanks-around-fences"], ["blank_lines", "code"]),
        ("MD032", ["blanks-around-lists"], ["bullet", "ul", "blank_lines", "ol"]),
        ("MD033", ["no-inline-html"], ["html"]),
        ("MD034", ["no-bare-urls"], ["links", "url"]),
        ("MD035", ["hr-style"], ["hr"]),
        ("MD036", ["no-emphasis-as-heading"], ["headings", "emphasis"]),
        ("MD037", ["no-space-in-emphasis"], ["whitespace", "emphasis"]),
        ("MD038", ["no-space-in-code"], ["whitespace", "code"]),
        ("MD039", ["no-space-in-links"], ["whitespace", "links"]),
        ("MD040", ["fenced-code-language"], ["code", "language"]),
        ("MD041", ["first-line-heading", "first-line-h1"], ["headings"]),
        ("MD042", ["no-empty-links"], ["links"]),
        ("MD043", ["required-headings"], ["headings"]),
        ("MD044", ["proper-names"], ["spelling"]),
        ("MD045", ["no-alt-text"], ["accessibility", "images"]),
        ("MD046", ["code-block-style"], ["code"]),
        ("MD047", ["single-trailing-newline"], ["blank_lines"]),
        ("MD048", ["code-fence-style"], ["code"]),
        ("MD049", ["emphasis-style"], ["emphasis"]),
        ("MD050", ["strong-style"], ["emphasis"]),
        ("MD051", ["link-fragments"], ["links"]),
        ("MD052", ["reference-links-images"], ["links", "images"]),
        ("MD053", ["link-image-reference-definitions"], ["links", "images"]),
        ("MD054", ["link-image-style"], ["links", "images"]),
        ("MD055", ["table-pipe-style"], ["table"]),
        ("MD056", ["table-column-count"], ["table"]),
        ("MD058", ["blanks-around-tables"], ["table"]),
        ("MD059", ["descriptive-link-text"], ["links", "accessibility"]),
        ("MD060", ["table-column-style"], ["table"]),
    ]

    /// Lowercased rule numbers and names to their rule number.
    static let byName: [String: String] = {
        var result: [String: String] = [:]
        for rule in rules {
            result[lowercased(rule.identifier)] = rule.identifier
            for name in rule.names { result[lowercased(name)] = rule.identifier }
        }
        return result
    }()

    /// Lowercased tags to their member rule numbers.
    static let byTag: [String: [String]] = {
        var result: [String: [String]] = [:]
        for rule in rules { for tag in rule.tags { result[lowercased(tag), default: []].append(rule.identifier) } }
        return result
    }()

    /// markdownlint compares rule names and tags ignoring ASCII case.
    static func lowercased(_ text: String) -> String {
        String(decoding: text.utf8.map { (65...90).contains($0) ? $0 + 32 : $0 }, as: UTF8.self)
    }
}
