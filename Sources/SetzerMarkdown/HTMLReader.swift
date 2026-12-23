public import SetzerSyntax
public import SetzerHTML

/// Explicit HTML input context. Fragments never require html/body wrappers.
public enum HTMLInputMode: Sendable, Hashable {
    /// Document body semantics; html/head/body wrappers are supported.
    case document
    /// Inline runs or block roots without requiring document wrappers.
    case fragment
}

/// Result tree has no original Markdown bytes. Source ranges address the
/// caller's HTML input, keyed by generated document node indices.
public struct HTMLReadResult: Sendable {
    /// Complete validated source-free tree; nil for incomplete operations.
    public let document: Document?
    /// Generated node indices mapped to original HTML byte ranges.
    public let sourceRanges: [Int: SourceRange]
    /// Completion state, including explicit permitted losses.
    public let status: ConversionStatus
    /// Deterministic findings and uncapped aggregate counts.
    public let report: ConversionReport
}

/// Bounded, dependency-free import of a documented HTML subset. This is not a
/// browser DOM, CSS interpreter or resource loader. Callback work is trusted.
public struct HTMLReader: Sendable {
    /// Explicit HTML input context; no wrapper-detection heuristic is used.
    public let inputMode: HTMLInputMode
    /// Strict refusal or explicit best-effort loss handling.
    public let mode: ConversionMode
    /// Target grammar for the generated Markdown semantics.
    public let flavor: MarkdownWriterOptions.Flavor
    /// Cooperative per-stage conversion bounds.
    public let limits: ConversionLimits
    /// Caller-provided absolute safe base; nil preserves relative references.
    public let baseURL: String?
    /// Permitted explicit schemes, using the HTML renderer's scheme type.
    public let allowedURLSchemes: Set<HTMLURLScheme>
    /// Trusted pure callback invoked only for already-safe destinations.
    public let destinationMapper: (@Sendable (HTMLDestinationContext) -> HTMLDestinationDecision)?

    /// Configure portable import without acquiring any resource. Invalid base
    /// URLs and limits return refused results from read/markdown.
    public init(inputMode: HTMLInputMode = .fragment, mode: ConversionMode = .strict,
                flavor: MarkdownWriterOptions.Flavor = .gfm, limits: ConversionLimits = .init(),
                baseURL: String? = nil, allowedURLSchemes: Set<HTMLURLScheme> = [.http, .https, .mailto],
                destinationMapper: (@Sendable (HTMLDestinationContext) -> HTMLDestinationDecision)? = nil) {
        self.inputMode = inputMode; self.mode = mode; self.flavor = flavor; self.limits = limits
        self.baseURL = baseURL; self.allowedURLSchemes = allowedURLSchemes
        self.destinationMapper = destinationMapper
    }

    /// Import HTML semantics; only complete results expose a validated tree.
    public func read(_ html: String,
                     cancellation: @escaping @Sendable () -> Bool = { false }) -> HTMLReadResult {
        var scanner = HTMLTokenization(bytes: [], control: ConversionControl(mode: mode, limits: limits,
            stage: .htmlReader, cancellation: cancellation))
        do {
            guard limits.valid else {
                try scanner.control.note("html.invalid-limits", "Invalid conversion limits.", action: .refused)
                throw ConversionStop.refused
            }
            guard html.utf8.count <= limits.maximumInputBytes else { throw ConversionStop.limited }
            if let baseURL {
                guard baseURL.utf8.count <= limits.maximumInputBytes,
                      safeHTMLDestination(baseURL, allowed: allowedURLSchemes),
                      URIReference(baseURL).scheme != nil else {
                    try scanner.control.note("html.invalid-base", "Base URL must be an absolute safe URI.", action: .refused)
                    throw ConversionStop.refused
                }
            }
            scanner = HTMLTokenization(bytes: Array(html.utf8), control: scanner.control)
            let nodes = try scanner.parse()
            var importer = HTMLImport(nodes: nodes, reader: self, control: scanner.control)
            do {
                let roots = try importer.convert(0, depth: 0)
                var builder = GeneratedDocumentBuilder()
                var ranges: [Int: SourceRange] = [:]
                for root in roots {
                    try importer.append(root, to: 0, builder: &builder, ranges: &ranges)
                }
                let document = try builder.build()
                return HTMLReadResult(document: document, sourceRanges: ranges,
                    status: importer.control.status, report: importer.control.report)
            } catch {
                let status = importer.control.terminal(error)
                return HTMLReadResult(document: nil, sourceRanges: [:], status: status, report: importer.control.report)
            }
        } catch {
            let status = scanner.control.terminal(error)
            return HTMLReadResult(document: nil, sourceRanges: [:], status: status, report: scanner.control.report)
        }
    }

    /// Compose read and write, retaining stage diagnostics and all loss counts.
    /// The writer's profile must represent the imported nodes; GFM-only content
    /// refuses a CommonMark writer profile.
    public func markdown(_ html: String, options: MarkdownWriterOptions? = nil,
                         cancellation: @escaping @Sendable () -> Bool = { false }) -> MarkdownWriteResult {
        let input = read(html, cancellation: cancellation)
        guard let document = input.document else {
            return MarkdownWriteResult(markdown: nil, status: input.status, report: input.report)
        }
        let selected = options ?? MarkdownWriterOptions(flavor: flavor)
        let output = MarkdownWriter(options: selected, mode: mode, limits: limits).write(document, cancellation: cancellation)
        var report = input.report
        report.diagnosticCount += output.report.diagnosticCount
        report.lossCount += output.report.lossCount
        let remaining = max(0, limits.maximumDiagnostics - report.diagnostics.count)
        report.diagnostics.append(contentsOf: output.report.diagnostics.prefix(remaining))
        let status: ConversionStatus = output.status == .complete && report.lossCount > 0 ? .completeWithLoss : output.status
        return MarkdownWriteResult(markdown: output.markdown, status: status, report: report)
    }
}

internal struct ImportedSemanticNode {
    var data: NodeData
    var children: [ImportedSemanticNode] = []
    var range: SourceRange
}

internal struct HTMLImport {
    let nodes: [ImportedHTMLNode]
    let reader: HTMLReader
    var control: ConversionControl
    var generatedCount = 1
    var generatedBytes = 0
    var taskCheckboxes: Set<Int> = []

    mutating func append(_ node: ImportedSemanticNode, to parent: Int,
                         builder: inout GeneratedDocumentBuilder, ranges: inout [Int: SourceRange]) throws {
        try control.tick()
        guard generatedCount < control.limits.maximumNodes else { throw ConversionStop.limited }
        generatedCount += 1
        let payloads: [String]
        switch node.data {
        case .text(let s), .code(let s): payloads = [s]
        case .codeBlock(let info, let literal): payloads = [info ?? "", literal]
        case .link(let destination, let title), .image(let destination, let title): payloads = [destination, title ?? ""]
        default: payloads = []
        }
        for value in payloads {
            let count = value.utf8.count
            guard count <= control.limits.maximumOutputBytes - generatedBytes else { throw ConversionStop.limited }
            generatedBytes += count
            try control.tick(count)
        }
        let index = try builder.append(node.data, to: parent)
        ranges[index] = node.range
        for child in node.children { try append(child, to: index, builder: &builder, ranges: &ranges) }
    }

    mutating func note(_ code: String, _ message: String, at index: Int,
                       action: ConversionDiagnostic.Action = .simplified) throws {
        try control.note(code, message, action: action, range: nodes[index].range)
    }

    mutating func descendants(_ index: Int, depth: Int) throws -> [ImportedSemanticNode] {
        var result: [ImportedSemanticNode] = []
        for child in nodes[index].children { result += try convert(child, depth: depth + 1) }
        return result
    }

    mutating func convert(_ index: Int, depth: Int) throws -> [ImportedSemanticNode] {
        try control.tick()
        guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
        let node = nodes[index]
        func wrap(_ data: NodeData, _ children: [ImportedSemanticNode] = []) -> [ImportedSemanticNode] {
            [ImportedSemanticNode(data: data, children: children, range: node.range)]
        }
        if node.name == "#text" {
            try control.tick(node.text.utf8.count)
            let text = collapseHTMLSpace(node.text)
            return text.isEmpty ? [] : wrap(.text(text))
        }
        if HTMLTokenization.active.contains(node.name) { return [] }
        switch node.name {
        case "#root", "html", "body": return groupBlocks(try descendants(index, depth: depth), range: node.range)
        case "head":
            // Metadata is not body semantics. Still report active descendants.
            for child in node.children {
                if ["script", "style", "base"].contains(nodes[child].name) { _ = try convert(child, depth: depth + 1) }
            }
            return []
        case "title", "meta", "link":
            try note("html.metadata-omitted", "Document metadata is not Markdown body content.", at: index, action: .omitted)
            return []
        case "base":
            try note("html.base-ignored", "HTML base never overrides the caller's base URL.", at: index, action: .omitted)
            return []
        case "div", "section", "article", "main", "header", "footer", "nav", "aside", "figure", "figcaption":
            return groupBlocks(try descendants(index, depth: depth), range: node.range)
        case "p":
            let content = trimInline(try descendants(index, depth: depth))
            guard content.allSatisfy({ $0.data.role == .inline }) else {
                try note("html.block-in-paragraph", "Block content inside a paragraph was regrouped.", at: index)
                return groupBlocks(content, range: node.range)
            }
            return content.isEmpty ? [] : wrap(.paragraph, content)
        case "h1", "h2", "h3", "h4", "h5", "h6":
            return wrap(.heading(level: Int(node.name.dropFirst())!), try inlines(index, depth: depth))
        case "br": return wrap(.hardBreak)
        case "hr": return wrap(.thematicBreak)
        case "em", "i": return wrap(.emphasis, try inlines(index, depth: depth, trim: false))
        case "strong", "b": return wrap(.strong, try inlines(index, depth: depth, trim: false))
        case "del", "s", "strike":
            if reader.flavor != .gfm {
                try note("html.profile-mismatch", "Strikethrough needs GFM; retaining text only.", at: index)
                return try inlines(index, depth: depth, trim: false)
            }
            return wrap(.strikethrough, try inlines(index, depth: depth, trim: false))
        case "code": return wrap(.code(collapseHTMLSpace(try textContent(index))))
        case "pre":
            var text = try textContent(index)
            if text.hasPrefix("\n") { text.removeFirst() }
            if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
            let code = node.children.first(where: { nodes[$0].name == "code" })
            let language = code.flatMap { nodes[$0].attributes["class"] }?.split(separator: " ")
                .first(where: { $0.hasPrefix("language-") }).map { String($0.dropFirst(9)) }
            return wrap(.codeBlock(info: language, literal: text))
        case "blockquote": return wrap(.blockQuote, groupBlocks(try descendants(index, depth: depth), range: node.range))
        case "ul", "ol": return try list(index, depth: depth)
        case "li":
            try note("html.orphan-list-item", "A list item outside a list was flattened.", at: index)
            return groupBlocks(try descendants(index, depth: depth), range: node.range)
        case "a":
            let content = try inlines(index, depth: depth, trim: false)
            guard let href = node.attributes["href"] else { return content }
            guard let destination = try destination(href, index: index, kind: .link) else { return content }
            return wrap(.link(destination: destination, title: node.attributes["title"]), content)
        case "img":
            let alt = node.attributes["alt"] ?? ""
            guard let src = node.attributes["src"], let destination = try destination(src, index: index, kind: .image) else {
                if node.attributes["src"] == nil { try note("html.missing-image-source", "Image has no source; retaining alt text.", at: index) }
                return alt.isEmpty ? [] : wrap(.text(alt))
            }
            return wrap(.image(destination: destination, title: node.attributes["title"]),
                        alt.isEmpty ? [] : [ImportedSemanticNode(data: .text(alt), range: node.range)])
        case "table": return try table(index, depth: depth)
        case "thead", "tbody", "tfoot", "tr", "td", "th", "col", "colgroup", "caption":
            try note("html.orphan-table-part", "Table fragment lacks its required table context.", at: index)
            return groupBlocks(try descendants(index, depth: depth), range: node.range)
        case "input":
            if taskCheckboxes.contains(index) { return [] }
            try note("html.input-omitted", "Input is only supported as a task-list checkbox.", at: index, action: .omitted)
            return []
        case "span": return try descendants(index, depth: depth)
        default:
            try note("html.unsupported-element", "Unsupported HTML element was flattened to its child content.", at: index)
            return try descendants(index, depth: depth)
        }
    }

    mutating func inlines(_ index: Int, depth: Int, trim: Bool = true) throws -> [ImportedSemanticNode] {
        let children = try descendants(index, depth: depth)
        if children.contains(where: { $0.data.role != .inline }) {
            try note("html.block-in-inline", "Block content in an inline element was reduced to text.", at: index)
            let text = collapseHTMLSpace(try textContent(index))
            return [ImportedSemanticNode(data: .text(text), range: nodes[index].range)]
        }
        return trim ? trimInline(children) : children
    }

    mutating func textContent(_ index: Int) throws -> String {
        var result = "", pending = [index]
        while let current = pending.popLast() {
            try control.tick()
            let node = nodes[current]
            if node.name == "#text" { result += node.text }
            else if HTMLTokenization.active.contains(node.name) { continue }
            else {
                if !["pre", "code", "#root"].contains(node.name) {
                    try note("html.literal-markup", "Markup inside code was reduced to literal text.", at: current)
                }
                pending.append(contentsOf: node.children.reversed())
            }
            guard result.utf8.count <= control.limits.maximumOutputBytes else { throw ConversionStop.limited }
        }
        return result
    }

    mutating func destination(_ original: String, index: Int, kind: HTMLDestinationContext.Kind) throws -> String? {
        let trimmed = String(original.drop(while: { $0 == " " }).reversed().drop(while: { $0 == " " }).reversed())
        guard safeHTMLDestination(trimmed, allowed: reader.allowedURLSchemes) else {
            try note("html.unsafe-url", "Unsafe destination was removed before mapping.", at: index, action: .omitted)
            return nil
        }
        if trimmed != original { try note("html.url-whitespace-normalized", "Destination edge spaces were removed using HTML URL semantics.", at: index, action: .normalized) }
        let resolved = reader.baseURL.map { URIReference(trimmed).resolving(against: URIReference($0)).string } ?? trimmed
        guard safeHTMLDestination(resolved, allowed: reader.allowedURLSchemes) else {
            try note("html.unsafe-url", "Resolved destination is unsafe.", at: index, action: .omitted)
            return nil
        }
        if resolved != trimmed { try note("html.url-resolved", "Destination resolved against caller base URL.", at: index, action: .normalized) }
        guard let mapper = reader.destinationMapper else { return resolved }
        try control.tick()
        let node = nodes[index]
        let context = HTMLDestinationContext(kind: kind, original: original, resolved: resolved,
            title: node.attributes["title"], alt: node.attributes["alt"], range: node.range)
        switch mapper(context) {
        case .keep: return resolved
        case .refuse:
            try note("html.mapper-refused", "Caller refused this destination.", at: index, action: .omitted)
            return nil
        case .replace(let value):
            guard value.utf8.count <= control.limits.maximumOutputBytes else { throw ConversionStop.limited }
            guard safeHTMLDestination(value, allowed: reader.allowedURLSchemes) else {
                try note("html.unsafe-mapped-url", "Unsafe mapper destination was removed.", at: index, action: .omitted)
                return nil
            }
            if value != resolved { try note("html.url-mapped", "Caller intentionally replaced the destination.", at: index, action: .normalized) }
            return value
        }
    }

    mutating func list(_ index: Int, depth: Int) throws -> [ImportedSemanticNode] {
        let node = nodes[index]
        let isOrdered = node.name == "ol"
        let start = Int(node.attributes["start"] ?? "1")
        if isOrdered && (start == nil || !(0...999_999_999).contains(start!)) {
            try note("html.invalid-list-start", "Unsupported list start normalized to one.", at: index)
        }
        var items: [ImportedSemanticNode] = []
        var tight = true
        for child in node.children {
            if nodes[child].name == "#text" && collapseHTMLSpace(nodes[child].text).allSatisfy({ $0 == " " }) { continue }
            guard nodes[child].name == "li" else {
                try note("html.non-item-list-child", "Non-item list child was omitted.", at: child, action: .omitted)
                continue
            }
            try control.tick()
            let item = nodes[child]
            if item.children.contains(where: { nodes[$0].name == "p" }) { tight = false }
            var content: [ImportedSemanticNode] = [], checkbox: Bool?
            var candidates = item.children
            while let first = candidates.first {
                if nodes[first].name == "#text", nodes[first].text.allSatisfy({ $0.isWhitespace }) {
                    candidates.removeFirst()
                } else if nodes[first].name == "p" { candidates = nodes[first].children }
                else { break }
            }
            if let first = candidates.first, nodes[first].name == "input",
               nodes[first].attributes["type"]?.lowercased() == "checkbox", reader.flavor == .gfm {
                checkbox = nodes[first].attributes["checked"] != nil
                taskCheckboxes.insert(first)
            }
            for inner in item.children {
                content += try convert(inner, depth: depth + 2)
            }
            items.append(ImportedSemanticNode(data: checkbox.map { .taskListItem(checked: $0) } ?? .listItem,
                children: groupBlocks(content, range: item.range), range: item.range))
        }
        let style: ListStyle = isOrdered ? .ordered(start: start.flatMap { (0...999_999_999).contains($0) ? $0 : nil } ?? 1, delimiter: 46) : .bullet(marker: 45)
        return [ImportedSemanticNode(data: .list(ListAttributes(style: style, isTight: tight)), children: items, range: node.range)]
    }

    mutating func table(_ index: Int, depth: Int) throws -> [ImportedSemanticNode] {
        let node = nodes[index]
        guard reader.flavor == .gfm else {
            try note("html.profile-mismatch", "Tables need GFM; retaining text only.", at: index)
            return [ImportedSemanticNode(data: .paragraph, children: [ImportedSemanticNode(data: .text(collapseHTMLSpace(try textContent(index))), range: node.range)], range: node.range)]
        }
        var rows: [Int] = []
        for child in node.children {
            if nodes[child].name == "tr" { rows.append(child) }
            else if ["thead", "tbody", "tfoot"].contains(nodes[child].name) {
                for row in nodes[child].children {
                    if nodes[row].name == "tr" { rows.append(row) }
                    else if nodes[row].name != "#text" || !nodes[row].text.allSatisfy({ $0.isWhitespace }) {
                        try note("html.table-content-omitted", "Unsupported table group content omitted.", at: row, action: .omitted)
                    }
                }
            } else if nodes[child].name != "#text" || !nodes[child].text.allSatisfy({ $0.isWhitespace }) {
                try note("html.table-content-omitted", "Unsupported table content omitted.", at: child, action: .omitted)
            }
        }
        guard let header = rows.first else {
            try note("html.empty-table", "Empty table omitted.", at: index, action: .omitted)
            return []
        }
        let headerCells = nodes[header].children.filter { ["td", "th"].contains(nodes[$0].name) }
        guard !headerCells.isEmpty else {
            try note("html.empty-table", "Table has no cells.", at: index, action: .omitted); return []
        }
        if headerCells.contains(where: { nodes[$0].name != "th" }) {
            try note("html.table-header-promoted", "First row promoted to required GFM table header.", at: header)
        }
        let alignments: [TableAlignment] = headerCells.map {
            switch nodes[$0].attributes["align"]?.lowercased() {
            case "left": .left; case "center": .center; case "right": .right; default: .none
            }
        }
        var semanticRows: [ImportedSemanticNode] = []
        for (offset, row) in rows.enumerated() {
            try control.tick()
            let cells = nodes[row].children.filter { ["td", "th"].contains(nodes[$0].name) }
            for other in nodes[row].children where !["td", "th"].contains(nodes[other].name) &&
                !(nodes[other].name == "#text" && nodes[other].text.allSatisfy({ $0.isWhitespace })) &&
                !HTMLTokenization.active.contains(nodes[other].name) {
                try note("html.table-content-omitted", "Unsupported row content omitted.", at: other, action: .omitted)
            }
            if cells.count != alignments.count { try note("html.table-width", "Table row width normalized to header width.", at: row) }
            var semanticCells: [ImportedSemanticNode] = []
            for column in alignments.indices {
                let cell = column < cells.count ? cells[column] : nil
                if let cell {
                    if offset > 0 && nodes[cell].name == "th" {
                        try note("html.table-body-header", "Body header cell normalized to a GFM body cell.", at: cell)
                    }
                    if let alignment = nodes[cell].attributes["align"]?.lowercased() {
                        let requested: TableAlignment = alignment == "left" ? .left : alignment == "right" ? .right : alignment == "center" ? .center : .none
                        if requested != alignments[column] {
                            try note("html.table-cell-alignment", "Per-cell alignment normalized to column alignment.", at: cell)
                        }
                    }
                    for attr in ["rowspan", "colspan"] where nodes[cell].attributes[attr] != nil && nodes[cell].attributes[attr] != "1" {
                        try note("html.table-span", "Merged table cells are not representable in GFM.", at: cell)
                    }
                    semanticCells.append(ImportedSemanticNode(data: .tableCell(alignment: alignments[column]), children: try inlines(cell, depth: depth + 2), range: nodes[cell].range))
                } else { semanticCells.append(ImportedSemanticNode(data: .tableCell(alignment: alignments[column]), range: nodes[row].range)) }
            }
            semanticRows.append(ImportedSemanticNode(data: .tableRow(isHeader: offset == 0), children: semanticCells, range: nodes[row].range))
        }
        return [ImportedSemanticNode(data: .table(TableAttributes(alignments: alignments)), children: semanticRows, range: node.range)]
    }
}

internal func collapseHTMLSpace(_ text: String) -> String {
    var result = "", priorSpace = false
    for scalar in text.unicodeScalars {
        if scalar.value < 128 && isSpace(UInt8(scalar.value)) {
            if !priorSpace { result += " " }; priorSpace = true
        } else { result.unicodeScalars.append(scalar); priorSpace = false }
    }
    return result
}
internal func trimInline(_ input: [ImportedSemanticNode]) -> [ImportedSemanticNode] {
    var previousSpace = false
    var output = normalizeInlineFlow(input, previousSpace: &previousSpace)
    while let first = output.first, case .text(let text) = first.data {
        let trimmed = String(text.drop(while: { $0 == " " }))
        if trimmed.isEmpty { output.removeFirst() }
        else { output[0].data = .text(trimmed); break }
    }
    while let last = output.last, case .text(let text) = last.data {
        let trimmed = String(text.reversed().drop(while: { $0 == " " }).reversed())
        if trimmed.isEmpty { output.removeLast() }
        else { output[output.count - 1].data = .text(trimmed); break }
    }
    return output
}
private func normalizeInlineFlow(_ input: [ImportedSemanticNode], previousSpace: inout Bool) -> [ImportedSemanticNode] {
    var output: [ImportedSemanticNode] = []
    for var node in input {
        switch node.data {
        case .text(let text):
            var value = ""
            for scalar in text.unicodeScalars {
                if scalar == " " {
                    if !previousSpace { value += " " }; previousSpace = true
                } else { value.unicodeScalars.append(scalar); previousSpace = false }
            }
            if value.isEmpty { continue }
            node.data = .text(value)
        case .emphasis, .strong, .strikethrough, .link:
            node.children = normalizeInlineFlow(node.children, previousSpace: &previousSpace)
        case .hardBreak, .softBreak: previousSpace = true
        default: previousSpace = false
        }
        output.append(node)
    }
    return output
}
internal func groupBlocks(_ content: [ImportedSemanticNode], range: SourceRange) -> [ImportedSemanticNode] {
    var output: [ImportedSemanticNode] = [], pending: [ImportedSemanticNode] = []
    func flush() {
        let trimmed = trimInline(pending)
        if !trimmed.isEmpty { output.append(ImportedSemanticNode(data: .paragraph, children: trimmed, range: range)) }
        pending.removeAll(keepingCapacity: true)
    }
    for node in content {
        if node.data.role == .inline { pending.append(node) }
        else { flush(); output.append(node) }
    }
    flush()
    return output
}
