public import SetzerSyntax

/// A problem in an inline directive, separate from rule findings and config-file issues.
public struct LintDirectiveIssue: Hashable, Sendable {
    public let code: LintDirectiveIssueCode
    /// Original document bytes, including the comment delimiters.
    public let range: SourceRange
    public let message: DiagnosticMessage

    init(_ code: LintDirectiveIssueCode, range: SourceRange, subject: String) {
        self.code = code
        self.range = range
        let key = "gmsetzer.lint.directive." + code.rawValue
        let template = LintMessages.directiveTemplatesByKey[key]!
        message = DiagnosticMessage(key, arguments: ["subject": .string(subject)],
            defaultText: LintMessageTemplate.render(template.english, arguments: ["subject": .string(subject)])!)
    }
}

/// Open set of inline-directive problems. Invalid comments never change suppression state.
public struct LintDirectiveIssueCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let invalidSyntax = Self(rawValue: "invalid-syntax")
    public static let unknownCommand = Self(rawValue: "unknown-command")
    public static let unknownRule = Self(rawValue: "unknown-rule")
    public static let ambiguousSelector = Self(rawValue: "ambiguous-selector")
    public static let unvalidatedAlias = Self(rawValue: "unvalidated-alias")
    public static let unsupportedConstruct = Self(rawValue: "unsupported-construct")
}

/// Snapshot-bound suppression state, shared by the sink and unused-suppression rule.
/// No document, parser or caller state is mutated.
final class LintDirectives {
    struct Scope {
        let range: SourceRange
        let directive: Int
        let wholeFile: Bool
        let includesEndPoint: Bool
        /// markdownlint scopes cover whole lines and judge a finding by its start.
        var startOnly = false
    }
    struct Entry {
        let range: SourceRange
        var used = false
    }
    struct IndexedScopes {
        var scopes: [Scope] = []
        var maximumEnds: [Int] = []
    }
    private var scopes: [LintRuleID: IndexedScopes] = [:]
    private var entries: [Entry] = []
    private let sourceCount: Int
    private(set) var issues: [LintDirectiveIssue] = []

    var unused: [SourceRange] { entries.filter { !$0.used }.map(\.range) }

    /// At most `maximumDirectives` directive comments are interpreted. A limit
    /// or cancellation aborts the run before rules see a partial suppression map.
    init(walk: LintWalk, policy: LintDirectivePolicy, catalog: LintRuleCatalog,
         control: LintRunControl) throws {
        sourceCount = walk.document.source.count
        guard policy != .disabled else { return }
        let source = walk.document.source
        var positions: SourceIndex?
        var active: [LintRuleID: (start: Int, directive: Int)] = [:]
        var count = 0
        var foreignComments: [(range: SourceRange, command: String, selectors: [String])] = []
        let nodes = (walk.nodes(of: .htmlBlock) + walk.nodes(of: .htmlInline)).sorted {
            walk.document.nodeRange(at: $0).lowerBound < walk.document.nodeRange(at: $1).lowerBound
        }
        for index in nodes {
            guard !control.isCancelled() else { throw LintStop.cancelled }
            let node = walk.document.nodes[index]
            if case .htmlBlock(let block) = node.data,
               [.processingInstruction, .declaration, .cdata].contains(block.kind) { continue }
            let segments = node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments
            let bytes = segments.flatMap { source[$0.lowerBound..<$0.upperBound] }
            var logicalStarts: [Int] = []
            var length = 0
            for segment in segments { logicalStarts.append(length); length += segment.count }
            func original(_ offset: Int, end: Bool = false) -> Int {
                var low = 0, high = segments.count
                while low < high {
                    let mid = (low + high) / 2
                    let upper = logicalStarts[mid] + segments[mid].count
                    if end ? upper < offset : upper <= offset { low = mid + 1 } else { high = mid }
                }
                guard low < segments.count else { return segments.last!.upperBound }
                return segments[low].lowerBound + offset - logicalStarts[low]
            }
            try LintCommentScanner.scan(bytes, isCancelled: control.isCancelled) { comment, closed in
                let bodyEnd = closed ? comment.upperBound - 3 : comment.upperBound
                let body = bytes[(comment.lowerBound + 4)..<bodyEnd]
                func whitespace(_ byte: UInt8) -> Bool { byte == 32 || byte == 9 || byte == 13 || byte == 10 }
                // Split bytes: CRLF is one Swift Character, but two whitespace bytes.
                let words = body.split(whereSeparator: whitespace)
                guard let first = words.first else { return }
                var command = String(decoding: first, as: UTF8.self)
                // markdownlint compares its commands ignoring ASCII case.
                let foreign = MarkdownlintNames.lowercased(command).hasPrefix("markdownlint-")
                guard command.hasPrefix("gmsetzer-") || (policy == .markdownlint && foreign) else { return }
                guard count < control.directiveLimit else { throw LintStop.directiveLimit }
                count += 1
                let range = SourceRange(original(comment.lowerBound), original(comment.upperBound, end: true))
                guard closed else {
                    issues.append(.init(.invalidSyntax, range: range, subject: "unclosed comment")); return
                }
                if foreign {
                    command = MarkdownlintNames.lowercased(command)
                    // markdownlint ignores comments that span lines; say so instead.
                    if body.contains(where: { $0 == 10 || $0 == 13 }) {
                        issues.append(.init(.invalidSyntax, range: range, subject: "\(command) spanning lines")); return
                    }
                    foreignComments.append((range, command, words.dropFirst().map { String(decoding: $0, as: UTF8.self) }))
                    return
                }
                guard ["gmsetzer-disable", "gmsetzer-enable", "gmsetzer-disable-line",
                       "gmsetzer-disable-next-line", "gmsetzer-disable-file"].contains(command) else {
                    issues.append(.init(.unknownCommand, range: range, subject: command)); return
                }
                let arguments = words.dropFirst().map { String(decoding: $0, as: UTF8.self) }.joined(separator: " ")
                var selectors: [String] = []
                if !arguments.isEmpty {
                    for part in arguments.split(separator: ",", omittingEmptySubsequences: false) {
                        let names = part.utf8.split(whereSeparator: whitespace)
                        guard !names.isEmpty else {
                            issues.append(.init(.invalidSyntax, range: range, subject: "empty selector")); return
                        }
                        selectors += names.map { String(decoding: $0, as: UTF8.self) }
                    }
                }
                var selected = Set<LintRuleID>()
                if selectors.isEmpty { selected = Set(catalog.descriptors.map(\.id)) }
                for selector in selectors {
                    let result = catalog.resolve(selector)
                    let problem: LintDirectiveIssueCode?
                    switch result.status {
                    case .canonical, .alias, .tag: problem = nil
                    case .ambiguous: problem = .ambiguousSelector
                    case .unvalidatedAlias: problem = .unvalidatedAlias
                    default: problem = .unknownRule
                    }
                    if let problem {
                        issues.append(.init(problem, range: range, subject: selector)); return
                    }
                    selected.formUnion(result.rules)
                }
                // Enabling only removes suppressions; it cannot enable a rule
                // that the effective configuration left disabled.
                if command == "gmsetzer-enable" {
                    for rule in selected {
                        if let previous = active.removeValue(forKey: rule) {
                            add(rule, SourceRange(previous.start, range.lowerBound), previous.directive)
                        }
                    }
                    return
                }
                let entry = entries.count
                entries.append(Entry(range: range))
                switch command {
                case "gmsetzer-disable":
                    for rule in selected {
                        if let previous = active.updateValue((range.upperBound, entry), forKey: rule) {
                            add(rule, SourceRange(previous.start, range.lowerBound), previous.directive)
                        }
                    }
                case "gmsetzer-disable-file":
                    for rule in selected { add(rule, SourceRange(0, source.count), entry, wholeFile: true) }
                default:
                    // A multi-line comment targets its closing delimiter's physical line.
                    if positions == nil { positions = SourceIndex(source) }
                    guard let line = positions?.position(atUTF8Offset: range.upperBound)?.line else { return }
                    let target = line + (command == "gmsetzer-disable-next-line" ? 1 : 0)
                    if let start = positions?.utf8Offset(ofLine: target) {
                        let end = positions?.utf8Offset(ofLine: target + 1) ?? source.count
                        for rule in selected { add(rule, SourceRange(start, end), entry) }
                    }
                }
            }
        }
        for (rule, pending) in active {
            add(rule, SourceRange(pending.start, source.count), pending.directive)
        }
        if !foreignComments.isEmpty {
            if positions == nil { positions = SourceIndex(source) }
            applyMarkdownlint(foreignComments, positions: positions!, enabled: walk.enabled, catalog: catalog)
            // Keep issues in document order; a comment's own issues stay in order.
            issues = issues.enumerated().sorted {
                ($0.element.range.lowerBound, $0.offset) < ($1.element.range.lowerBound, $1.offset)
            }.map(\.element)
        }
        for rule in Array(scopes.keys) {
            var indexed = scopes[rule]!
            indexed.scopes.sort {
                $0.range.lowerBound == $1.range.lowerBound ? $0.range.upperBound < $1.range.upperBound
                    : $0.range.lowerBound < $1.range.lowerBound
            }
            var maximum = -1
            indexed.maximumEnds = indexed.scopes.map { maximum = max(maximum, $0.range.upperBound); return maximum }
            scopes[rule] = indexed
        }
    }

    private func add(_ rule: LintRuleID, _ range: SourceRange, _ directive: Int, wholeFile: Bool = false,
                     startOnly: Bool = false) {
        scopes[rule, default: IndexedScopes()].scopes.append(Scope(range: range, directive: directive,
            wholeFile: wholeFile, includesEndPoint: range.upperBound == sourceCount, startOnly: startOnly))
    }

    /// markdownlint's line model, in its comment profile. `disable-file` and
    /// `enable-file` set every line's initial state, in written order. Then
    /// each comment changes the state of its own line and the following lines:
    /// `disable`/`enable` toggle the named rules (all when none is named),
    /// `capture` saves the state and `restore` returns to the saved or the
    /// initial state; `disable-line` and `disable-next-line` affect one line.
    /// A finding is suppressed when its first byte lies on a disabled line.
    /// Enabling cannot start a rule that the configuration leaves disabled.
    private func applyMarkdownlint(_ comments: [(range: SourceRange, command: String, selectors: [String])],
                                   positions: SourceIndex, enabled: Set<LintRuleID>, catalog: LintRuleCatalog) {
        let commands = ["markdownlint-disable", "markdownlint-enable", "markdownlint-disable-line",
                        "markdownlint-disable-next-line", "markdownlint-disable-file", "markdownlint-enable-file",
                        "markdownlint-capture", "markdownlint-restore"]
        let lastLine = positions.lineCount
        func lineStart(_ line: Int) -> Int { positions.utf8Offset(ofLine: line) ?? sourceCount }
        func addLines(_ rule: LintRuleID, _ first: Int, _ end: Int, _ directive: Int) {
            guard first < end, first <= lastLine else { return }
            add(rule, SourceRange(lineStart(first), end > lastLine ? sourceCount : lineStart(end)), directive,
                wholeFile: first == 1 && end > lastLine, startOnly: true)
        }
        struct Parsed { let range: SourceRange; let command: String; let rules: Set<LintRuleID>?; let line: Int; let entry: Int? }
        var parsed: [Parsed] = []
        for comment in comments {
            guard commands.contains(comment.command) else {
                if comment.command == "markdownlint-configure-file" {
                    issues.append(.init(.unsupportedConstruct, range: comment.range, subject: comment.command))
                } else {
                    issues.append(.init(.unknownCommand, range: comment.range, subject: comment.command))
                }
                continue
            }
            // Unknown names are reported, but the comment still applies to the
            // known ones, as in markdownlint; rules without a native
            // equivalent have nothing to suppress.
            var rules: Set<LintRuleID>?
            if !comment.selectors.isEmpty && !["markdownlint-capture", "markdownlint-restore"].contains(comment.command) {
                var selected = Set<LintRuleID>()
                for selector in comment.selectors {
                    let result = catalog.resolve(selector, profile: .markdownlint)
                    switch result.status {
                    case .canonical, .alias, .tag: selected.formUnion(result.rules)
                    case .unavailable: break
                    case .unvalidatedAlias: issues.append(.init(.unvalidatedAlias, range: comment.range, subject: selector))
                    default: issues.append(.init(.unknownRule, range: comment.range, subject: selector))
                    }
                }
                if comment.command.hasPrefix("markdownlint-enable") {
                    for rule in selected.subtracting(enabled).sorted() {
                        issues.append(.init(.unsupportedConstruct, range: comment.range,
                                            subject: "enabling \(rule.rawValue), which the configuration leaves disabled"))
                    }
                }
                rules = selected
            }
            let line = positions.position(atUTF8Offset: comment.range.lowerBound)?.line ?? 1
            var entry: Int?
            if comment.command.hasPrefix("markdownlint-disable") {
                entry = entries.count
                entries.append(Entry(range: comment.range))
            }
            parsed.append(Parsed(range: comment.range, command: comment.command, rules: rules, line: line, entry: entry))
        }
        let all = Set(catalog.descriptors.map(\.id))
        // Initial state: rule → the file comment that disabled it.
        var initial: [LintRuleID: Int] = [:]
        for item in parsed where item.command.hasSuffix("-file") {
            for rule in item.rules ?? all {
                if item.command == "markdownlint-disable-file" { initial[rule] = item.entry } else { initial[rule] = nil }
            }
        }
        var state = initial
        var opened: [LintRuleID: (line: Int, directive: Int)] = [:]
        for (rule, directive) in initial { opened[rule] = (1, directive) }
        var captured: [LintRuleID: Int]?
        func transition(to target: [LintRuleID: Int], at line: Int) {
            for rule in Set(state.keys).union(target.keys) where state[rule] != target[rule] {
                if let open = opened.removeValue(forKey: rule) { addLines(rule, open.line, line, open.directive) }
                if let directive = target[rule] { opened[rule] = (line, directive) }
            }
            state = target
        }
        for item in parsed {
            switch item.command {
            case "markdownlint-disable":
                var target = state
                for rule in item.rules ?? all { target[rule] = item.entry! }
                transition(to: target, at: item.line)
            case "markdownlint-enable":
                var target = state
                for rule in item.rules ?? all { target[rule] = nil }
                transition(to: target, at: item.line)
            case "markdownlint-capture":
                captured = state
            case "markdownlint-restore":
                transition(to: captured ?? initial, at: item.line)
            case "markdownlint-disable-line", "markdownlint-disable-next-line":
                let target = item.line + (item.command == "markdownlint-disable-next-line" ? 1 : 0)
                for rule in item.rules ?? all { addLines(rule, target, target + 1, item.entry!) }
            default:
                break
            }
        }
        for (rule, open) in opened { addLines(rule, open.line, lastLine + 1, open.directive) }
    }

    func suppresses(_ finding: LintFinding) -> Bool {
        guard let indexed = scopes[finding.rule] else { return false }
        let range: SourceRange
        let documentLevel: Bool
        switch finding.diagnostic.location {
        case .source(let value): range = value; documentLevel = false
        case .line(let start): range = SourceRange(start, start); documentLevel = false
        case .document: range = SourceRange(0, 0); documentLevel = true
        }
        var low = 0, high = indexed.scopes.count
        while low < high {
            let mid = (low + high) / 2
            if indexed.scopes[mid].range.lowerBound <= range.lowerBound { low = mid + 1 } else { high = mid }
        }
        var found = false
        var position = low
        while position > 0 {
            position -= 1
            if indexed.maximumEnds[position] < range.lowerBound { break }
            let scope = indexed.scopes[position]
            let contains = scope.startOnly
                ? scope.range.lowerBound <= range.lowerBound
                    && (range.lowerBound < scope.range.upperBound || (scope.includesEndPoint && range.lowerBound == sourceCount))
                : scope.range.contains(range)
                    && (!range.isEmpty || range.lowerBound < scope.range.upperBound || scope.includesEndPoint)
            if contains && (!documentLevel || scope.wholeFile) {
                found = true
                // The checker never makes its own suppressions look useful.
                if finding.rule != .unusedSuppression { entries[scope.directive].used = true }
            }
        }
        return found
    }
}

extension LintRuleID {
    /// An inline suppression that did not hide any enabled rule finding.
    public static let unusedSuppression = LintRuleID("gmsetzer.lint.unused-suppression")!
}

struct UnusedSuppressionRule: LintRule {
    let descriptor = LintRuleDescriptor(id: .unusedSuppression,
        displayName: DiagnosticMessage("gmsetzer.lint.unused-suppression.name", defaultText: "Unused suppression"),
        explanation: DiagnosticMessage("gmsetzer.lint.unused-suppression.explanation",
            defaultText: "An inline suppression did not suppress a finding from an enabled rule."),
        category: .structure, tags: ["directives"])
    let messages = [
        LintMessageTemplate("gmsetzer.lint.unused-suppression.name", english: "Unused suppression", german: "Unbenutzte Ausnahme"),
        LintMessageTemplate("gmsetzer.lint.unused-suppression.explanation",
            english: "An inline suppression did not suppress a finding from an enabled rule.",
            german: "Eine Inline-Ausnahme hat keinen Befund einer eingeschalteten Regel unterdrückt."),
        LintMessageTemplate("gmsetzer.lint.unused-suppression.finding",
            english: "This suppression did not suppress a finding from an enabled rule.",
            german: "Diese Ausnahme hat keinen Befund einer eingeschalteten Regel unterdrückt."),
    ]

    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        for range in walk.directives?.unused ?? [] {
            let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: descriptor.id.rawValue,
                category: .style, severity: setting.severity,
                message: DiagnosticMessage("gmsetzer.lint.unused-suppression.finding",
                    defaultText: "This suppression did not suppress a finding from an enabled rule."),
                location: .source(range))
            try sink.emit(LintFinding(rule: descriptor.id, diagnostic: diagnostic))
        }
    }
}
