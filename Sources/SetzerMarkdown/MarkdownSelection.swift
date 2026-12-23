public import SetzerSyntax
import SetzerExtensions

extension MarkdownWriter {
    /// Writes a standalone block subtree owned by this exact services view.
    /// Root selects the complete document. Inline/list-item/table-part selections
    /// refuse because they need structural context. Required footnotes are included.
    public func write(_ services: DocumentServices, subtree: DocumentNodeHandle,
                      cancellation: @escaping @Sendable () -> Bool = { false }) -> MarkdownWriteResult {
        selected(services, cancellation: cancellation) { document, control in
            try control.tick()
            let index = try services.validatedIndex(of: subtree)
            if index == 0 { return nil }
            guard standaloneMarkdownBlock(document.nodes[index].data) else {
                try control.note("writer.selection-context", "Selected node needs its enclosing inline, list or table context.", action: .refused, node: index)
                throw ConversionStop.refused
            }
            return [index]
        }
    }

    /// Writes the heading and selected sibling blocks of a document-owned section.
    /// Subsections stop at the next heading of equal/lower level; excluding them
    /// stops at the next heading. Dependencies are appended once in discovery order.
    /// Metadata outside the selection is omitted; selected metadata must lead
    /// the emitted document, as verified by reparsing.
    public func write(_ services: DocumentServices, section: DocumentSection,
                      includeHeading: Bool = true, includeSubsections: Bool = true,
                      cancellation: @escaping @Sendable () -> Bool = { false }) -> MarkdownWriteResult {
        selected(services, cancellation: cancellation) { document, control in
            let index = try services.validatedIndex(of: section.heading)
            let container = try services.validatedIndex(of: section.container)
            guard case .heading(let level) = document.nodes[index].data else { throw ConversionStop.refused }
            return try markdownSectionRoots(document, heading: index, container: container,
                level: level, includeHeading: includeHeading, includeSubsections: includeSubsections, control: &control)
        }
    }

    /// Writes a section beginning at an owned heading handle. Unlike original-
    /// byte section extraction, this also supports source-free generated trees.
    /// Container context is found from the validated tree; output is standalone.
    public func write(_ services: DocumentServices, sectionStartingAt heading: DocumentNodeHandle,
                      includeHeading: Bool = true, includeSubsections: Bool = true,
                      cancellation: @escaping @Sendable () -> Bool = { false }) -> MarkdownWriteResult {
        selected(services, cancellation: cancellation) { document, control in
            let index = try services.validatedIndex(of: heading)
            guard case .heading(let level) = document.nodes[index].data else { throw ConversionStop.refused }
            for parent in document.nodes.indices {
                try control.tick()
                for child in document.children(of: parent) {
                    try control.tick()
                    if child == index {
                        return try markdownSectionRoots(document, heading: index, container: parent,
                            level: level, includeHeading: includeHeading, includeSubsections: includeSubsections, control: &control)
                    }
                }
            }
            throw ConversionStop.refused
        }
    }

    private func selected(_ services: DocumentServices, cancellation: @escaping @Sendable () -> Bool,
                          roots: (Document, inout ConversionControl) throws -> [Int]?) -> MarkdownWriteResult {
        var control = ConversionControl(mode: mode, limits: limits, stage: .markdownWriter, cancellation: cancellation)
        do {
            guard limits.valid, options.valid else { throw ConversionStop.refused }
            try control.tick()
            let source = services.snapshot
            guard source.source.count <= limits.maximumInputBytes, source.nodes.count <= limits.maximumNodes else { throw ConversionStop.limited }
            let selected: [Int]?
            do { selected = try roots(source, &control) }
            catch is DocumentServiceIssue {
                try control.note("writer.invalid-selection", "Selection belongs to another document services view.", action: .refused)
                throw ConversionStop.refused
            }
            guard let selected else { return writeDocument(source, control: control) }
            if !source.diagnostics.isEmpty {
                try control.note("writer.input-diagnostics", "Input parse has diagnostics.", action: .simplified)
            }
            var scope = MarkdownSelection(source: source, options: options, control: control)
            let prepared: (Document, [Int: Int])
            do { prepared = try scope.build(selected) }
            catch { control = scope.control; throw error }
            let (document, mapping) = prepared
            control = scope.control
            let preparationCount = control.report.diagnostics.count
            let result = writeDocument(document, control: control)
            var report = result.report
            report.diagnostics = report.diagnostics.enumerated().map { offset, diagnostic in
                guard offset >= preparationCount, let node = diagnostic.node, let original = mapping[node] else { return diagnostic }
                return ConversionDiagnostic(code: diagnostic.code, stage: diagnostic.stage, action: diagnostic.action,
                    severity: diagnostic.severity, message: diagnostic.message, node: original,
                    range: source.source.isEmpty ? nil : source.nodes[original].range)
            }
            return MarkdownWriteResult(markdown: result.markdown, status: result.status, report: report)
        } catch {
            let status = control.terminal(error)
            return MarkdownWriteResult(markdown: nil, status: status, report: control.report)
        }
    }
}

private func standaloneMarkdownBlock(_ data: NodeData) -> Bool {
    guard data.role == .block else { return false }
    switch data { case .document, .listItem, .taskListItem, .tableRow, .tableCell: return false; default: return true }
}

private struct MarkdownSelection {
    let source: Document
    let options: MarkdownWriterOptions
    var control: ConversionControl

    mutating func build(_ roots: [Int]) throws -> (Document, [Int: Int]) {
        let definitions = options.extensions.contains(.footnotes) ? try markdownFootnotes(source, control: &control) : [:]
        var included = Set<Int>(), required: [Int] = [], discovered = Set<Int>()
        func scan(_ root: Int, control: inout ConversionControl) throws {
            var pending: [(Int, Int)] = [(root, 0)]
            while let (index, depth) = pending.popLast() {
                try control.tick()
                guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
                included.insert(index)
                let node = source.nodes[index]
                if node.kind == Footnotes.referenceKind, options.extensions.contains(.footnotes) {
                    let label = try markdownFootnoteLabel(node)
                    try control.tick(label.utf8.count)
                    guard let target = definitions[InlineDecoding.label(label)] else { throw ConversionStop.refused }
                    if discovered.insert(target).inserted { required.append(target) }
                }
                for child in source.children(of: index).reversed() { pending.append((child, depth + 1)) }
            }
        }
        for root in roots { try scan(root, control: &control) }
        var allRoots = roots, cursor = 0
        while cursor < required.count {
            try control.tick()
            let target = required[cursor]; cursor += 1
            guard !included.contains(target) else { continue }
            allRoots.append(target)
            try scan(target, control: &control)
            try control.note("writer.footnote-dependency", "Included a required footnote definition outside the selection.",
                range: source.source.isEmpty ? nil : source.nodes[target].range)
        }
        if allRoots.count > roots.count {
            var parents = [Int](repeating: -1, count: source.nodes.count)
            for parent in source.nodes.indices {
                try control.tick()
                for child in source.children(of: parent) { try control.tick(); parents[child] = parent }
            }
            let rootSet = Set(allRoots), selectedSet = Set(roots)
            var forest: [Int] = []
            for root in allRoots {
                var ancestor = parents[root], depth = 0, enclosed = false
                while ancestor >= 0 {
                    try control.tick()
                    depth += 1
                    guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
                    if rootSet.contains(ancestor) { enclosed = true; break }
                    ancestor = parents[ancestor]
                }
                if enclosed && selectedSet.contains(root) {
                    try control.note("writer.overlapping-dependency", "A required definition encloses the requested selection.", action: .refused)
                    throw ConversionStop.refused
                }
                if !enclosed { forest.append(root) }
            }
            allRoots = forest
        }
        var builder = GeneratedDocumentBuilder(), mapping: [Int: Int] = [:]
        func copy(_ index: Int, to parent: Int, depth: Int, builder: inout GeneratedDocumentBuilder,
                  mapping: inout [Int: Int], control: inout ConversionControl) throws {
            try control.tick()
            guard depth <= control.limits.maximumDepth else { throw ConversionStop.limited }
            let data = try markdownSemanticData(source, at: index, options: options, control: &control)
            let new = try builder.append(data, to: parent, fallbackLiteral: source.customLeafFallbacks[index])
            mapping[new] = index
            for child in source.children(of: index) {
                try copy(child, to: new, depth: depth + 1, builder: &builder, mapping: &mapping, control: &control)
            }
        }
        for root in allRoots { try copy(root, to: 0, depth: 1, builder: &builder, mapping: &mapping, control: &control) }
        try control.tick()
        return (try builder.build(), mapping)
    }
}

private func markdownSectionRoots(_ document: Document, heading: Int, container: Int, level: Int,
                                  includeHeading: Bool, includeSubsections: Bool,
                                  control: inout ConversionControl) throws -> [Int] {
    var found = false, roots: [Int] = []
    for sibling in document.children(of: container) {
        try control.tick()
        if sibling == heading { found = true; if includeHeading { roots.append(sibling) }; continue }
        guard found else { continue }
        if case .heading(let next) = document.nodes[sibling].data,
           !includeSubsections || next <= level { break }
        roots.append(sibling)
    }
    guard found else { throw ConversionStop.refused }
    return roots
}
