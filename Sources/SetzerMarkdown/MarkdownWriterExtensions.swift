import SetzerSyntax
import SetzerParser
public import SetzerExtensions

/// Existing opt-in grammars for emission and semantic reparsing. No flag changes
/// the default CommonMark/GFM writer or enables third-party extension callbacks.
public struct MarkdownWriterExtensions: OptionSet, Sendable, Hashable {
    /// Portable selection bits. Unknown bits refuse writing.
    public let rawValue: UInt8
    /// Constructs a selection; writing validates unknown bits.
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    /// YAML and TOML document-start metadata.
    public static let frontMatter = Self(rawValue: 1)
    /// Named definitions and references, including transitive dependencies.
    public static let footnotes = Self(rawValue: 2)
    /// Existing inline dollar, display dollar and fenced math syntax.
    public static let math = Self(rawValue: 4)
    /// The five existing GitHub alert categories.
    public static let alerts = Self(rawValue: 8)
    /// Named/foldable callouts with parsed optional titles.
    public static let callouts = Self(rawValue: 16)
    /// All five existing extension grammars; each can also be chosen separately.
    public static let all: Self = [.frontMatter, .footnotes, .math, .alerts, .callouts]
}

extension MarkdownWriterOptions {
    var extensionParser: MarkdownParser {
        let base: Profile = flavor == .gfm ? .gfm : .commonMark
        let registry: [(MarkdownWriterExtensions, MarkdownExtension)] = [
            (.frontMatter, FrontMatter.implementation), (.footnotes, Footnotes.implementation),
            (.math, Math.implementation), (.alerts, Alert.implementation), (.callouts, Callout.implementation),
        ]
        let selected = registry.filter { extensions.contains($0.0) }.map(\.1)
        return MarkdownParser(profile: Profile(name: base.name,
            extensions: base.extensions + selected.map { ExtensionConfiguration($0.descriptor.identifier) }),
            extensions: selected)
    }
}

/// Aggregate payload accounting also bounds generated custom attributes, which
/// can contain recursive values even when the writer refuses their grammar.
internal func chargeMarkdownPayload(_ value: SyntaxValue, depth: Int, bytes: inout Int,
                                    control: inout ConversionControl) throws {
    try control.tick()
    guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
    switch value {
    case .string(let text):
        let count = text.utf8.count
        guard count <= control.limits.maximumInputBytes - bytes else { throw ConversionStop.limited }
        bytes += count
        try control.tick(count)
    case .array(let values):
        for value in values { try chargeMarkdownPayload(value, depth: depth + 1, bytes: &bytes, control: &control) }
    case .object(let values):
        for (key, value) in values {
            try chargeMarkdownPayload(.string(key), depth: depth + 1, bytes: &bytes, control: &control)
            try chargeMarkdownPayload(value, depth: depth + 1, bytes: &bytes, control: &control)
        }
    default: break
    }
}

internal func markdownFrontMatter(_ document: Document, at index: Int) throws -> (String, String) {
    guard case .custom(FrontMatter.kind, .block, let attrs) = document.nodes[index].data,
          document.nodes[index].firstChild == nil, attrs.count <= 2, Set(attrs.keys).isSubset(of: ["format", "content"]),
          case .string(let format) = attrs["format"], format == "yaml" || format == "toml" else {
        throw ConversionStop.refused
    }
    let content: String
    if let value = attrs["content"] {
        guard document.source.isEmpty, case .string(let text) = value else { throw ConversionStop.refused }
        content = text
    } else {
        guard let view = FrontMatter(document, at: index),
              let text = String(validating: view.rawBytes, as: UTF8.self) else { throw ConversionStop.refused }
        content = text
    }
    return (format, content)
}

internal func markdownFootnotes(_ document: Document, control: inout ConversionControl) throws -> [ReferenceLabel: Int] {
    var definitions: [ReferenceLabel: Int] = [:]
    for (index, node) in document.nodes.enumerated() {
        try control.tick()
        guard node.kind == Footnotes.definitionKind else { continue }
        let raw = try markdownFootnoteLabel(node)
        try control.tick(raw.utf8.count)
        let key = InlineDecoding.label(raw)
        guard definitions.updateValue(index, forKey: key) == nil else {
            try control.note("writer.ambiguous-footnote", "Duplicate normalized footnote labels cannot be serialized unambiguously.", action: .refused, node: index)
            throw ConversionStop.refused
        }
    }
    for (index, node) in document.nodes.enumerated() where node.kind == Footnotes.referenceKind {
        try control.tick()
        let raw = try markdownFootnoteLabel(node)
        try control.tick(raw.utf8.count)
        guard definitions[InlineDecoding.label(raw)] != nil else {
            try control.note("writer.missing-footnote", "A footnote reference has no definition.", action: .refused, node: index)
            throw ConversionStop.refused
        }
    }
    return definitions
}

internal func markdownFootnoteLabel(_ node: Node) throws -> String {
    guard case .custom(let kind, let role, let attrs) = node.data,
          (kind == Footnotes.definitionKind && role == .block) || (kind == Footnotes.referenceKind && role == .inline),
          attrs.count <= 3, Set(attrs.keys).isSubset(of: kind == Footnotes.referenceKind ? ["label", "number", "occurrence"] : ["label", "number"]),
          case .string(let label) = attrs["label"], !label.isEmpty, label.utf8.count <= 3996,
          label.unicodeScalars.count <= 999 else { throw ConversionStop.refused }
    for key in ["number", "occurrence"] where attrs[key] != nil {
        guard case .integer(let value) = attrs[key], value > 0 else { throw ConversionStop.refused }
    }
    let bytes = Array(label.utf8)
    var cursor = 0
    while cursor < bytes.count {
        let byte = bytes[cursor]
        if byte == 92, cursor + 1 < bytes.count, [UInt8(91), 92, 93].contains(bytes[cursor + 1]) { cursor += 2; continue }
        guard byte > 32, byte != 127, byte != 91, byte != 93 else { throw ConversionStop.refused }
        cursor += 1
    }
    return label
}

internal func markdownSemanticData(_ document: Document, at index: Int, options: MarkdownWriterOptions,
                                   control: inout ConversionControl) throws -> NodeData {
    let data = document.nodes[index].data
    guard case .custom(let kind, let role, var attrs) = data else { return data }
    if kind == FrontMatter.kind, options.extensions.contains(.frontMatter) {
        let (format, content) = try markdownFrontMatter(document, at: index)
        try control.tick(content.utf8.count)
        return .custom(kind: kind, role: role, attributes: ["format": .string(format), "content": .string(content)])
    }
    if (kind == Footnotes.definitionKind || kind == Footnotes.referenceKind), options.extensions.contains(.footnotes) {
        // Number and occurrence are derived from the chosen document scope.
        _ = try markdownFootnoteLabel(document.nodes[index])
        attrs["number"] = nil; attrs["occurrence"] = nil
        return .custom(kind: kind, role: role, attributes: attrs)
    }
    return data
}

extension MarkdownEmission {
    mutating func extensionBlock(_ index: Int, depth: Int) throws -> String? {
        guard case .custom(let kind, let role, let attrs) = document.nodes[index].data else { return nil }
        if kind == FrontMatter.kind, options.extensions.contains(.frontMatter) {
            let (format, content) = try markdownFrontMatter(document, at: index)
            try control.tick(content.utf8.count)
            let marker = format == "yaml" ? "---" : "+++"
            guard content.isEmpty || content.utf8.last == 10 || content.utf8.last == 13 else { throw ConversionStop.refused }
            return marker + "\n" + content + marker
        }
        if kind == Footnotes.definitionKind, options.extensions.contains(.footnotes) {
            let label = try markdownFootnoteLabel(document.nodes[index])
            let body = try children(index, depth: depth)
            return "[^" + label + "]:" + (body.isEmpty ? "" : "\n" + indentMarkdown(body, prefix: "    "))
        }
        if kind == Math.blockKind, options.extensions.contains(.math) {
            guard role == .block, document.nodes[index].firstChild == nil, Set(attrs.keys) == ["format", "tex"],
                  case .string(let format) = attrs["format"], case .string(let tex) = attrs["tex"] else { throw ConversionStop.refused }
            if format == "display" {
                if tex.isEmpty { return "$$\n$$" }
                if tex.hasSuffix("\n") { return "$$\n" + tex + "$$" }
                guard !tex.contains("\n"), !tex.contains("\r") else { throw ConversionStop.refused }
                return "$$" + tex + "$$"
            }
            guard format == "fenced" else { throw ConversionStop.refused }
            let marker = options.fence.rawValue
            let fence = String(repeating: marker, count: max(options.minimumFenceLength, longestRun(tex, marker: marker) + 1))
            return fence + " math\n" + tex + fence
        }
        if kind == Alert.kind, options.extensions.contains(.alerts) {
            guard let alert = Alert(document, at: index), Set(attrs.keys) == ["type"] else { throw ConversionStop.refused }
            let body = try children(index, depth: depth)
            return "> [!" + alert.category.rawValue + "]" + (body.isEmpty ? "" : "\n" + quoteMarkdown(body))
        }
        if kind == Callout.kind, options.extensions.contains(.callouts) {
            guard let callout = Callout(document, at: index), Set(attrs.keys).isSubset(of: ["type", "fold", "title"]) else { throw ConversionStop.refused }
            let marker = callout.fold == .none ? "" : callout.fold == .expanded ? "+" : "-"
            let title = callout.hasCustomTitle ? " " + callout.title : ""
            guard !title.contains("\n"), !title.contains("\r") else { throw ConversionStop.refused }
            let body = try children(index, depth: depth, excluding: callout.titleNode)
            return "> [!" + callout.type + "]" + marker + title + (body.isEmpty ? "" : "\n" + quoteMarkdown(body))
        }
        return nil
    }

    mutating func extensionInline(_ index: Int) throws -> String? {
        guard case .custom(let kind, let role, let attrs) = document.nodes[index].data else { return nil }
        if kind == Footnotes.referenceKind, options.extensions.contains(.footnotes) {
            guard document.nodes[index].firstChild == nil else { throw ConversionStop.refused }
            return "[^" + (try markdownFootnoteLabel(document.nodes[index])) + "]"
        }
        if kind == Math.inlineKind, options.extensions.contains(.math) {
            guard role == .inline, document.nodes[index].firstChild == nil,
                  Set(attrs.keys) == ["format", "tex"], attrs["format"] == .string("inline"),
                  case .string(let tex) = attrs["tex"] else { throw ConversionStop.refused }
            return "$" + tex + "$"
        }
        return nil
    }
}

internal func indentMarkdown(_ text: String, prefix: String) -> String {
    text.split(separator: "\n", omittingEmptySubsequences: false).map { prefix + $0 }.joined(separator: "\n")
}
internal func quoteMarkdown(_ text: String) -> String { indentMarkdown(text, prefix: "> ") }

extension GeneratedDocumentBuilder {
    /// Append raw YAML/TOML content without inventing original-source ranges.
    /// Content is verbatim and must be empty or end with a line terminator.
    /// Place this node first at the document root; writing verifies delimiters.
    @discardableResult
    public mutating func appendFrontMatter(format: FrontMatter.Format, content: String) throws -> Int {
        try append(.custom(kind: FrontMatter.kind, role: .block,
            attributes: ["format": .string(format.rawValue), "content": .string(content)]))
    }
}
