import SetzerSyntax
import SetzerParser

extension ListSourceEditing {
    static func indent(_ bytes: [UInt8], offset: Int, action: MarkdownListIndentAction,
                       parser: MarkdownParser, control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        guard action == .indent || action == .outdent else { throw issue("unknownAction", "Unknown list indentation action.") }
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        var context = try Context(bytes, offset: offset, parser: parser, budget: &budget)
        let item = try context.target(itemsOnly: true, budget: &budget)
        let scope = try context.scope(item, budget: &budget)
        var model = try ListEditModel(context.facts, scope: scope, budget: &budget)
        guard let entry = model.original[item], let list = context.parents[item], context.document.nodes[list].kind == .list else {
            throw issue("missingParent", "The item requires its parsed parent list.")
        }
        var edits: [SuggestedEdit] = []
        let own = try context.header(item, budget: &budget)
        if action == .indent {
            var sibling = context.document.nodes[list].firstChild, previous: Int?
            while let i = sibling, i != item { try budget.visit(); previous = i; sibling = context.document.nodes[i].nextSibling }
            guard let previous, let destination = model.original[previous] else {
                throw issue("noPreviousItem", "Indent requires a previous sibling item.")
            }
            let preceding = try context.header(previous, budget: &budget)
            let delta = preceding.padding - own.indent
            guard delta > 0 else { throw issue("ambiguousIndentation", "A positive indentation shift is required.") }
            let prefixes = try context.prefixes(before: item, budget: &budget)
            try shift(context.document.nodes[item].range, delta: delta, prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            try normalizeGap(own, context: context, edits: &edits, budget: &budget)
            let cannotInterrupt: Bool
            if case .ordered(let start, _) = own.style { cannotInterrupt = start != 1 }
            else { cannotInterrupt = false }
            let empty = try model.isEmpty(entry, budget: &budget)
            if cannotInterrupt || empty,
               let last = model.entries[destination].children.last, model.entries[last].data == .paragraph {
                try separate(try context.line(at: own.range.lowerBound), prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            }
            model.detach(entry)
            model.entries[destination].children.append(entry); model.parents[entry] = destination
        } else {
            guard let parentItem = context.parents[list], isItem(context.document.nodes[parentItem]),
                  let parentEntry = model.original[parentItem], let outer = model.parents[parentEntry] else {
                return try finish(context, model: model, scope: scope, edits: [], budget: &budget)
            }
            let parent = try context.header(parentItem, budget: &budget)
            guard try context.line(at: parent.range.lowerBound) != context.line(at: own.range.lowerBound) else {
                throw issue("sharedMarkerLine", "Outdent does not rewrite a parent marker sharing the same physical line.")
            }
            let prefixes = try context.prefixes(before: parentItem, budget: &budget)
            let delta = parent.indent - parent.padding - own.indent
            try shift(context.document.nodes[item].range, delta: delta, prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            try normalizeGap(own, context: context, edits: &edits, budget: &budget)
            if case .ordered(let start, _) = own.style, start != 1, !compatible(own.style, parent.style) {
                try separate(try context.line(at: own.range.lowerBound), prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            }
            let newPadding = parent.indent + own.padding - own.indent
            let tailRange = SourceRange(context.document.nodes[item].range.upperBound, context.document.nodes[parentItem].range.upperBound)
            try shift(tailRange, delta: newPadding - parent.padding, prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            guard let position = model.entries[parentEntry].children.firstIndex(of: entry),
                  let outerPosition = model.entries[outer].children.firstIndex(of: parentEntry) else {
                throw issue("missingParent", "The complete item hierarchy is required.")
            }
            let original = model.entries[parentEntry].children
            try budget.emit(original.count - position - 1)
            let tail = Array(original.dropFirst(position + 1))
            // A formerly sibling ordered item may now start a nested list.
            // Non-1 markers cannot interrupt a paragraph: retain its intended
            // ownership with a blank separator rather than activating text.
            if let first = tail.first, let raw = model.entries[first].marker,
               case .ordered(let start, _) = MarkdownContainerSource.style(of: raw), start != 1,
               let last = model.entries[entry].children.last, model.entries[last].data == .paragraph {
                try separate(try context.line(at: tailRange.lowerBound), prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            }
            model.replaceChildren(parentEntry, Array(original.prefix(position)))
            model.replaceChildren(entry, model.entries[entry].children + tail)
            model.entries[outer].children.insert(entry, at: outerPosition + 1); model.parents[entry] = outer
        }
        return try finish(context, model: model, scope: scope, edits: edits, budget: &budget)
    }

    static func renumber(_ bytes: [UInt8], offset: Int, start: Int,
                         parser: MarkdownParser, control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        guard (0...maximumNumber).contains(start) else { throw issue("invalidNumber", "Ordered markers require 0...999999999.") }
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        var context = try Context(bytes, offset: offset, parser: parser, budget: &budget)
        let item = try context.target(itemsOnly: true, budget: &budget)
        guard let list = context.parents[item], case .list(let attributes) = context.document.nodes[list].data,
              case .ordered = attributes.style else { throw issue("notOrdered", "Renumber requires a parsed ordered list.") }
        let scope = try context.scope(list, budget: &budget)
        var model = try ListEditModel(context.facts, scope: scope, budget: &budget)
        var child = context.document.nodes[list].firstChild, items: [Int] = []
        while let i = child { try budget.visit(); try budget.emit(); items.append(i); child = context.document.nodes[i].nextSibling }
        guard items.count - 1 <= maximumNumber - start else { throw issue("invalidNumber", "The numbering sequence exceeds nine digits.") }
        var edits: [SuggestedEdit] = []
        var separator: (Int, [MarkdownContainerPrefix])?
        if start != 1, let parent = context.parents[list] {
            var sibling = context.document.nodes[parent].firstChild, previous: Int?
            while let i = sibling, i != list { try budget.visit(); previous = i; sibling = context.document.nodes[i].nextSibling }
            if let previous, context.document.nodes[previous].kind == .paragraph,
               let first = items.first {
                let header = try context.header(first, budget: &budget)
                let prefixes = try context.prefixes(before: first, budget: &budget)
                separator = (try context.line(at: header.range.lowerBound), prefixes)
            }
        }
        for (n, item) in items.enumerated() {
            let header = try context.header(item, budget: &budget)
            guard case .ordered = header.style, let entry = model.original[item] else { throw issue("inconsistentList", "Every immediate item requires an ordered source marker.") }
            let old = rawMarker(header, source: bytes), new = numbered(start + n, old: old)
            model.entries[entry].marker = new
            if old != new {
                try budget.write(new.count); try budget.emit()
                edits.append(.init(range: header.range, expected: old, replacement: new))
                try normalizeGap(header, context: context, edits: &edits, budget: &budget)
                let first = try context.line(at: header.range.lowerBound)
                if first + 1 < context.lines.count {
                    let lower = context.lines[first + 1].range.lowerBound, upper = context.document.nodes[item].range.upperBound
                    if lower < upper {
                        let prefixes = try context.prefixes(before: item, budget: &budget)
                        try shift(.init(lower, upper), delta: new.count - old.count, prefixes: prefixes, context: context, edits: &edits, budget: &budget)
                    }
                }
            }
        }
        var caret: Int?
        if let (line, prefixes) = separator {
            // A separator can be folded into a marker replacement to keep
            // edits non-overlapping. Map marker-interior carets before folding
            // so the added blank line does not become their destination.
            try budget.step(edits.count); try budget.emit(edits.count)
            let before = mapped(offset, edits: edits.sorted { $0.range.lowerBound < $1.range.lowerBound }, right: true)
            let added = try separate(line, prefixes: prefixes, context: context, edits: &edits, budget: &budget)
            caret = before + added
        }
        return try finish(context, model: model, scope: scope, edits: edits, caret: caret, budget: &budget)
    }

    static func split(_ paragraph: Int, context: Context, model: inout ListEditModel,
                      budget: inout DocumentServiceBudget) throws -> ([Int], [Int]) {
        var child = context.document.nodes[paragraph].firstChild, left: [Int] = [], right: [Int] = []
        while let i = child {
            try budget.visit()
            let node = context.document.nodes[i]; child = node.nextSibling
            guard let original = model.original[i] else { throw issue("missingInline", "Inline source ownership is required.") }
            if node.range.upperBound <= context.offset { left.append(original) }
            else if node.range.lowerBound >= context.offset { right.append(original) }
            else if case .text(let literal) = node.data {
                let before = try InlineSourceEditing.decoded(.init(node.range.lowerBound, context.offset), source: context.document.source, budget: &budget)
                let after = try InlineSourceEditing.decoded(.init(context.offset, node.range.upperBound), source: context.document.source, budget: &budget)
                try budget.step(literal.utf8.count)
                var iterator = literal.utf8.makeIterator(), equal = true
                for part in [before, after] { for byte in part.utf8 { if iterator.next() != byte { equal = false } } }
                guard equal, iterator.next() == nil else { throw issue("protectedBoundary", "Do not split an escape, entity or projected text boundary.") }
                if !before.isEmpty { left.append(try model.append(.init(data: .text(before)), budget: &budget)) }
                if !after.isEmpty { right.append(try model.append(.init(data: .text(after)), budget: &budget)) }
            } else { throw issue("protectedBoundary", "Continuation cannot split an existing inline construct or break token.") }
        }
        return (left, right)
    }

    static func trim(_ input: [Int], leading: Bool, model: inout ListEditModel,
                     budget: inout DocumentServiceBudget) throws -> [Int] {
        var result = input
        while let i = leading ? result.first : result.last {
            try budget.step()
            if model.entries[i].data == .softBreak {
                if leading { result.removeFirst() } else { result.removeLast() }; continue
            }
            guard case .text(let literal) = model.entries[i].data else { break }
            try budget.write(literal.utf8.count)
            let bytes = Array(literal.utf8)
            var lower = 0, upper = bytes.count
            if leading { while lower < upper, bytes[lower] == 32 || bytes[lower] == 9 { try budget.step(); lower += 1 } }
            else { while upper > lower, bytes[upper - 1] == 32 || bytes[upper - 1] == 9 { try budget.step(); upper -= 1 } }
            if lower == 0 && upper == bytes.count { break }
            if lower == upper { if leading { result.removeFirst() } else { result.removeLast() }; continue }
            let new = try model.append(.init(data: .text(String(decoding: bytes[lower..<upper], as: UTF8.self))), budget: &budget)
            if leading { result[0] = new } else { result[result.count - 1] = new }; break
        }
        return result
    }

    static func continueAt(_ bytes: [UInt8], offset: Int, parser: MarkdownParser,
                           control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        var context = try Context(bytes, offset: offset, parser: parser, budget: &budget)
        let target = try context.target(itemsOnly: false, budget: &budget)
        let scope = try context.scope(target, budget: &budget), line = try context.line(at: offset)
        var model = try ListEditModel(context.facts, scope: scope, budget: &budget)
        guard let entry = model.original[target] else { throw issue("missingContainer", "A complete parsed container is required.") }
        var prefixes = try context.prefixes(before: target, budget: &budget)
        let quote = context.document.nodes[target].kind == .blockQuote
        let header: MarkdownContainerSource.Marker?
        if quote { prefixes.append(.quote); header = nil }
        else {
            let value = try context.header(target, budget: &budget)
            header = value; prefixes.append(.item(marker: value.range, padding: value.padding))
        }
        let projection = try context.projection(line, prefixes: prefixes, lazy: true, budget: &budget)
        var paragraph: Int?
        for (i, node) in context.document.nodes.enumerated() {
            try budget.visit()
            guard node.kind == .paragraph, context.containsCaret(node) else { continue }
            var ancestor = context.parents[i]
            while let p = ancestor {
                try budget.visit()
                if p == target { paragraph = i; break }
                if isItem(context.document.nodes[p]) || context.document.nodes[p].kind == .blockQuote { break }
                ancestor = context.parents[p]
            }
            if paragraph != nil { break }
        }
        let tail = bytes[projection.offset..<context.lines[line].contentEnd]
        let task = !quote && context.document.nodes[target].kind == .taskListItem
        let emptyNode = try model.isEmpty(entry, budget: &budget)
        var emptyLine = tail.allSatisfy { $0 == 32 || $0 == 9 }
        var ownedEnd = projection.offset
        if task {
            let tokens = (context.facts.tokens[target] ?? []).filter { $0.role == "gfm.tasklist.marker" }
            guard tokens.count == 1, let checkbox = tokens.first?.range, checkbox.count == 3 else {
                throw issue("missingTaskMarker", "A task item requires its native checkbox.")
            }
            let raw = Array(bytes[checkbox.lowerBound..<checkbox.upperBound])
            guard raw[0] == 91, raw[2] == 93, [UInt8(32), 88, 120].contains(raw[1]),
                  context.document.nodes[target].data == .taskListItem(checked: raw[1] != 32) else {
                throw issue("inconsistentTask", "Task state and native checkbox spelling must agree.")
            }
            ownedEnd = max(ownedEnd, checkbox.upperBound)
            if checkbox.upperBound <= context.lines[line].contentEnd, checkbox.lowerBound >= projection.offset {
                emptyLine = bytes[projection.offset..<checkbox.lowerBound].allSatisfy { $0 == 32 || $0 == 9 } &&
                    bytes[checkbox.upperBound..<context.lines[line].contentEnd].allSatisfy { $0 == 32 || $0 == 9 }
            }
        }
        if emptyLine, quote || emptyNode {
            guard offset >= ownedEnd, !projection.isLazy else { throw issue("protectedBoundary", "Caret must be after the explicit owned prefix.") }
            if emptyNode { model.detach(entry) }
            let before = try context.prefixes(before: target, budget: &budget)
            let outer = try context.projection(line, prefixes: before, lazy: false, budget: &budget)
            let removal = SourceRange(outer.offset, context.lines[line].contentEnd)
            return try finish(context, model: model, scope: scope,
                edits: [.init(range: removal, expected: Array(bytes[removal.lowerBound..<removal.upperBound]), replacement: [])],
                caret: removal.lowerBound, budget: &budget)
        }
        guard let paragraph, let paragraphEntry = model.original[paragraph], offset >= ownedEnd else {
            throw issue("protectedBoundary", "Continuation requires a parsed paragraph boundary, not a protected block.")
        }
        var (left, right) = try split(paragraph, context: context, model: &model, budget: &budget)
        let lineEnding = lineEnding(line, context: context)
        var edits: [SuggestedEdit] = [], prefix: [UInt8], boundaryEnd = offset
        if quote {
            prefix = try continuationPrefix(prefixes, budget: &budget)
            let existingBreak = left.last.map { model.entries[$0].data == .softBreak } == true ||
                right.first.map { model.entries[$0].data == .softBreak } == true
            if existingBreak {
                left = try trim(left, leading: false, model: &model, budget: &budget)
                right = try trim(right, leading: true, model: &model, budget: &budget)
                var blocks = model.entries[entry].children
                guard let position = blocks.firstIndex(of: paragraphEntry) else {
                    throw issue("missingParent", "The quote requires its direct paragraph.")
                }
                var replacements: [Int] = []
                if !left.isEmpty { model.replaceChildren(paragraphEntry, left); replacements.append(paragraphEntry) }
                if !right.isEmpty {
                    replacements.append(try model.append(.init(data: .paragraph, children: right), budget: &budget))
                }
                blocks.replaceSubrange(position...position, with: replacements)
                model.replaceChildren(entry, blocks)
            } else if !left.isEmpty && !right.isEmpty {
                let lower = context.document.nodes[paragraph].range.lowerBound
                var slashes = 0, cursor = offset
                while cursor > lower, bytes[cursor - 1] == 92 { try budget.step(); slashes += 1; cursor -= 1 }
                guard slashes % 2 == 0, offset < 2 || bytes[offset - 1] != 32 || bytes[offset - 2] != 32 else {
                    throw issue("hardBreakBoundary", "Quote continuation does not guess newly activated hard-break spelling.")
                }
                left.append(try model.append(.init(data: .softBreak), budget: &budget))
            }
            if !existingBreak {
                var children = left + right
                children = try trim(children, leading: true, model: &model, budget: &budget)
                children = try trim(children, leading: false, model: &model, budget: &budget)
                model.replaceChildren(paragraphEntry, children)
            }
        } else {
            guard let header, let parent = model.parents[entry],
                  let position = model.entries[parent].children.firstIndex(of: entry),
                  let paragraphPosition = model.entries[entry].children.firstIndex(of: paragraphEntry) else {
                throw issue("missingParent", "A direct item paragraph and sibling context are required.")
            }
            let before = try context.prefixes(before: target, budget: &budget)
            prefix = try continuationPrefix(before, budget: &budget)
            prefix += Array(repeating: 32, count: header.indent)
            let oldMarker = rawMarker(header, source: bytes), newMarker: [UInt8]
            if case .ordered(let number, _) = header.style {
                guard number < maximumNumber else { throw issue("invalidNumber", "The next ordered marker exceeds nine digits.") }
                newMarker = numbered(number + 1, old: oldMarker)
            } else { newMarker = oldMarker }
            var whitespaceEnd = offset
            while whitespaceEnd < context.lines[line].contentEnd, bytes[whitespaceEnd] == 32 || bytes[whitespaceEnd] == 9 {
                try budget.step(); whitespaceEnd += 1
            }
            let hasContent = task || whitespaceEnd < context.lines[line].contentEnd
            var gap = hasContent ? max(1, header.padding - header.indent - oldMarker.count) : 1
            try budget.write(whitespaceEnd - offset + gap + newMarker.count + 1)
            let followingWhitespace = task ? [] : Array(bytes[offset..<whitespaceEnd])
            guard var spacing = MarkdownContainerSource.spacing(marker: newMarker,
                whitespace: Array(repeating: 32, count: gap) + followingWhitespace,
                hasContent: hasContent, column: prefix.count) else {
                throw issue("missingMarker", "A continued marker requires native spacing facts.")
            }
            if hasContent && !spacing.consumesWhitespace {
                // A paragraph split must not turn its leading whitespace into
                // an indented code block. These bytes are at the split boundary.
                boundaryEnd = whitespaceEnd; gap = 1
                guard let normalized = MarkdownContainerSource.spacing(marker: newMarker,
                    whitespace: [32], hasContent: true, column: prefix.count) else {
                    throw issue("missingMarker", "Normalized marker spacing is unavailable.")
                }
                spacing = normalized
            }
            prefix += newMarker + Array(repeating: 32, count: gap)
            if task { prefix += [91, 32, 93, 32] }
            left = try trim(left, leading: false, model: &model, budget: &budget)
            right = try trim(right, leading: true, model: &model, budget: &budget)
            let oldChildren = model.entries[entry].children
            let trailing = Array(oldChildren.dropFirst(paragraphPosition + 1))
            var retained = Array(oldChildren.prefix(paragraphPosition))
            if !left.isEmpty { model.replaceChildren(paragraphEntry, left); retained.append(paragraphEntry) }
            model.replaceChildren(entry, retained)
            let new = try model.append(.init(data: task ? .taskListItem(checked: false) : .listItem, marker: newMarker), budget: &budget)
            var children: [Int] = []
            if !right.isEmpty { children.append(try model.append(.init(data: .paragraph, children: right), budget: &budget)) }
            children += trailing; model.replaceChildren(new, children)
            model.entries[parent].children.insert(new, at: position + 1); model.parents[new] = parent
            if line + 1 < context.lines.count {
                let lower = context.lines[line + 1].range.lowerBound, upper = context.document.nodes[target].range.upperBound
                if lower < upper {
                    try shift(.init(lower, upper), delta: header.indent + spacing.padding - header.padding,
                        prefixes: before, context: context, edits: &edits, budget: &budget)
                }
            }
        }
        let headerLine = try header.map { try context.line(at: $0.range.lowerBound) } ?? line
        let reuseLine = !quote && offset == projection.offset && line > headerLine
        let start = reuseLine ? context.lines[line].range.lowerBound : offset
        let insertion = reuseLine ? prefix : lineEnding + prefix
        try budget.write(insertion.count); try budget.emit()
        let expected = Array(bytes[start..<boundaryEnd])
        try budget.write(expected.count)
        edits.append(.init(range: .init(start, boundaryEnd), expected: expected, replacement: insertion))
        return try finish(context, model: model, scope: scope, edits: edits, caret: start + insertion.count, budget: &budget)
    }
    static func lineEnding(_ line: Int, context: Context) -> [UInt8] {
        let current = context.lines[line], source = context.document.source
        if current.range.upperBound > current.contentEnd { return Array(source[current.contentEnd..<current.range.upperBound]) }
        if line > 0 {
            let previous = context.lines[line - 1]
            return Array(source[previous.contentEnd..<previous.range.upperBound])
        }
        return [10]
    }

    static func compatible(_ lhs: ListStyle, _ rhs: ListStyle) -> Bool {
        switch (lhs, rhs) {
        case (.bullet(let a), .bullet(let b)): a == b
        case (.ordered(_, let a), .ordered(_, let b)): a == b
        default: false
        }
    }
    @discardableResult
    static func separate(_ line: Int, prefixes: [MarkdownContainerPrefix], context: Context,
                         edits: inout [SuggestedEdit], budget: inout DocumentServiceBudget) throws -> Int {
        guard line > 0 else { return 0 }
        let previous = line - 1
        let projection = try context.projection(previous, prefixes: prefixes, lazy: true, budget: &budget)
        if context.document.source[projection.offset..<context.lines[previous].contentEnd].allSatisfy({ $0 == 32 || $0 == 9 }) { return 0 }
        let beginning = context.lines[line].range.lowerBound
        let lastQuote = prefixes.lastIndex { if case .quote = $0 { true } else { false } }
        let blankPrefixes = lastQuote.map { Array(prefixes[...$0]) } ?? []
        let separator = try continuationPrefix(blankPrefixes, budget: &budget) + lineEnding(line, context: context)
        try budget.write(separator.count); try budget.emit()
        if let i = edits.firstIndex(where: { $0.range.lowerBound == beginning }) {
            let edit = edits[i]
            try budget.write(edit.replacement.count)
            edits[i] = .init(range: edit.range, expected: edit.expected, replacement: separator + edit.replacement)
        } else { edits.append(.init(range: .init(beginning, beginning), expected: [], replacement: separator)) }
        return separator.count
    }
}
