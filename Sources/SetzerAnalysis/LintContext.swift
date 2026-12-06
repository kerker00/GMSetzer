public import SetzerSyntax

/// Host-supplied logical document key: a normalised relative path using `/`.
///
/// It identifies a document inside one analysis or workspace snapshot. It is
/// not a persistent file identity; the library never opens the path.
public struct LintDocumentKey: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String

    /// Normalises `.` and empty segments away. Returns `nil` for empty or
    /// absolute paths, `..` segments, backslashes and NUL bytes.
    public init?(path: String) {
        guard !path.hasPrefix("/"), !path.utf8.contains(0), !path.utf8.contains(UInt8(ascii: "\\")) else { return nil }
        var segments: [Substring] = []
        for segment in path.split(separator: "/", omittingEmptySubsequences: true) where segment != "." {
            guard segment != ".." else { return nil }
            segments.append(segment)
        }
        guard !segments.isEmpty else { return nil }
        rawValue = segments.joined(separator: "/")
    }

    /// The last path segment.
    public var fileName: String {
        String(rawValue.split(separator: "/").last ?? Substring(rawValue))
    }

    public var description: String { rawValue }

    public static func < (lhs: LintDocumentKey, rhs: LintDocumentKey) -> Bool {
        lhs.rawValue.utf8.lexicographicallyPrecedes(rhs.rawValue.utf8)
    }
}

/// A named, caller-supplied token counter. Its name is reported with every
/// token count; the closure is trusted compiled code.
public struct LintTokenizer: Sendable {
    public let name: String
    let count: @Sendable (ArraySlice<UInt8>) -> Int

    public init(name: String, count: @escaping @Sendable (ArraySlice<UInt8>) -> Int) {
        self.name = name
        self.count = count
    }
}

/// Facts about one document that only the host can supply.
///
/// The library consults no locale, clock, filesystem or network. A rule that
/// needs a missing fact is skipped and reported, never guessed.
public struct LintContext: Sendable {
    /// Logical key, e.g. for file-name rules and workspace reports.
    public var key: LintDocumentKey?
    /// Labels the report; it does not select grammar retroactively.
    public var dialect: MarkdownDialect = .commonMark
    /// Parser extensions the document was parsed with, e.g. `footnotes`.
    /// A `Document` does not record them, so rules that need an extension
    /// are skipped unless it is listed here.
    public var extensions: Set<String> = []
    public var tokenizer: LintTokenizer?
    /// Named literal term lists, e.g. replacement lexicons.
    public var lexicons: [String: [String]] = [:]
    /// A paste fragment inside the analysed snapshot, for paste-time rules.
    public var pasteFragment: SourceRange?
    /// Further named, typed facts.
    public var facts: LintObject = .empty
    /// Expected title text; never inferred from a filename or process state.
    public var expectedTitle: String?
    /// Expected serialized timestamp text, supplied and formatted by the host.
    /// The library neither reads a clock nor converts time zones.
    public var expectedTimestamp: String?
    /// Compiled native schema for the document's metadata/headings instance.
    public var schema: LintSchema?

    public init() {}
}
