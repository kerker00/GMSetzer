public import SetzerSyntax
import SetzerHTML

/// Input to a trusted, pure link/image mapping callback. Ranges address HTML.
public struct HTMLDestinationContext: Sendable, Hashable {
    /// Resource role, independent of the destination's scheme.
    public enum Kind: Sendable, Hashable {
        /// An anchor's href destination.
        case link
        /// An image's src destination.
        case image
    }
    /// Whether this destination belongs to a link or image.
    public let kind: Kind
    /// Single-pass entity-decoded input attribute.
    public let original: String
    /// Safe input resolved against the optional caller base URL.
    public let resolved: String
    /// Decoded optional title attribute.
    public let title: String?
    /// Image alt text, or nil for links.
    public let alt: String?
    /// Byte range of the originating HTML element.
    public let range: SourceRange
}

/// Explicit mapping outcomes; replacements are checked again for unsafe schemes.
public enum HTMLDestinationDecision: Sendable, Hashable {
    /// Retain the resolved destination.
    case keep
    /// Use a caller-supplied destination after revalidation.
    case replace(String)
    /// Remove/refuse the destination under the selected loss policy.
    case refuse
}

internal func safeHTMLDestination(_ value: String, allowed: Set<HTMLURLScheme>) -> Bool {
    let prefix = value.utf8.prefix { $0 != 47 && $0 != 63 && $0 != 35 }
    if let colon = prefix.firstIndex(of: 58) {
        let scheme = prefix[..<colon].filter { $0 > 32 && $0 != 127 }
        guard let parsed = HTMLURLScheme(rawValue: String(decoding: scheme, as: UTF8.self)),
              allowed.contains(parsed) else { return false }
    }
    // Browsers discard ASCII tab/newline characters in URLs. Reject those
    // spellings rather than resolving a different path/scheme from Markdown.
    return !value.utf8.contains { $0 < 32 || $0 == 127 || $0 == 92 }
}

/// RFC 3986 component parsing/resolution, without resource access or Foundation.
internal struct URIReference {
    var scheme: String?
    var authority: String?
    var path: String
    var query: String?
    var fragment: String?

    init(_ input: String) {
        var rest = input[...]
        if let hash = rest.firstIndex(of: "#") { fragment = String(rest[rest.index(after: hash)...]); rest = rest[..<hash] }
        if let question = rest.firstIndex(of: "?") { query = String(rest[rest.index(after: question)...]); rest = rest[..<question] }
        if let colon = rest.firstIndex(of: ":"), !rest[..<colon].contains("/"),
           HTMLURLScheme(rawValue: String(rest[..<colon])) != nil {
            scheme = String(rest[..<colon]); rest = rest[rest.index(after: colon)...]
        }
        if rest.hasPrefix("//") {
            rest = rest.dropFirst(2)
            if let slash = rest.firstIndex(of: "/") { authority = String(rest[..<slash]); rest = rest[slash...] }
            else { authority = String(rest); rest = "" }
        }
        path = String(rest)
    }

    var string: String {
        (scheme.map { $0 + ":" } ?? "") + (authority.map { "//" + $0 } ?? "") + path +
        (query.map { "?" + $0 } ?? "") + (fragment.map { "#" + $0 } ?? "")
    }

    func resolving(against base: URIReference) -> URIReference {
        var target = self
        if scheme != nil { target.path = Self.removeDots(path); return target }
        target.scheme = base.scheme
        if authority != nil { target.path = Self.removeDots(path); return target }
        target.authority = base.authority
        if path.isEmpty {
            target.path = base.path
            if query == nil { target.query = base.query }
        } else if path.hasPrefix("/") { target.path = Self.removeDots(path) }
        else {
            let prefix: String
            if base.authority != nil && base.path.isEmpty { prefix = "/" }
            else if let last = base.path.lastIndex(of: "/") { prefix = String(base.path[...last]) }
            else { prefix = "" }
            target.path = Self.removeDots(prefix + path)
        }
        return target
    }

    private static func removeDots(_ path: String) -> String {
        var input = path[...], output = ""
        while !input.isEmpty {
            if input.hasPrefix("../") { input = input.dropFirst(3) }
            else if input.hasPrefix("./") { input = input.dropFirst(2) }
            else if input.hasPrefix("/./") { input = input.dropFirst(2) }
            else if input == "/." { input = "/" }
            else if input.hasPrefix("/../") || input == "/.." {
                input = input == "/.." ? "/" : input.dropFirst(3)
                if let slash = output.lastIndex(of: "/") { output.removeSubrange(slash...) } else { output = "" }
            } else if input == "." || input == ".." { input = "" }
            else {
                let start = input.hasPrefix("/") ? input.index(after: input.startIndex) : input.startIndex
                if let slash = input[start...].firstIndex(of: "/") { output += input[..<slash]; input = input[slash...] }
                else { output += input; input = "" }
            }
        }
        return output
    }
}
