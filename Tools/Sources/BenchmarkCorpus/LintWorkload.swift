/// A separate frozen input for complete recommended GFM analysis. It does not
/// replace mixed-v1: unique headings/descriptive links avoid its repeated-error
/// finding cap, while one trailing-space finding every 128 sections exercises
/// report and advisory-fix construction. Conditional extension rules are absent.
public enum LintWorkload {
    public static let name = "lint-full-gfm-v1"

    /// At least the requested UTF-8 bytes, retaining complete Markdown blocks.
    public static func document(minimumBytes: Int) -> String {
        precondition((0...5_000_000).contains(minimumBytes))
        var text = "# Lint qualification\n\n"
        text.reserveCapacity(minimumBytes + 1024)
        var count = text.utf8.count
        var number = 1
        while count < minimumBytes {
            let trailing = number.isMultiple(of: 128) ? " " : ""
            let block = """
            ## Entry \(number)

            A field record with *emphasis*, **strong text** and `inline code`.
            Read [record \(number)](https://example.com/records/\(number)) for details.
            Unicode äöü, emoji 😀, 日本語 and עברית remain original source bytes.\(trailing)

            - first item
            - second item
              - nested item

            > A quoted observation
            > continues on another line.

            ```swift
            let record = \(number)
            print(record)
            ```

            | Field | Value |
            | ----- | ----: |
            | entry | \(number) |


            """
            text += block
            count += block.utf8.count
            number += 1
        }
        return text
    }
}
