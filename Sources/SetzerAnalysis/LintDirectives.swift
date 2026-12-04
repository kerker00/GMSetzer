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
        let nodes = (walk.nodes(of: .htmlBlock) + walk.nodes(of: .htmlInline)).sorted {
            walk.document.nodes[$0].range.lowerBound < walk.document.nodes[$1].range.lowerBound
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
                let command = String(decoding: first, as: UTF8.self)
                let foreign = command.hasPrefix("markdownlint-")
                guard command.hasPrefix("gmsetzer-") || (policy == .markdownlint && foreign) else { return }
                guard count < control.directiveLimit else { throw LintStop.directiveLimit }
                count += 1
                let range = SourceRange(original(comment.lowerBound), original(comment.upperBound, end: true))
                guard closed else {
                    issues.append(.init(.invalidSyntax, range: range, subject: "unclosed comment")); return
                }
                if foreign {
                    issues.append(.init(.unsupportedConstruct, range: range, subject: command)); return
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

    private func add(_ rule: LintRuleID, _ range: SourceRange, _ directive: Int, wholeFile: Bool = false) {
        scopes[rule, default: IndexedScopes()].scopes.append(Scope(range: range, directive: directive,
            wholeFile: wholeFile, includesEndPoint: range.upperBound == sourceCount))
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
            if indexed.maximumEnds[position] < range.upperBound { break }
            let scope = indexed.scopes[position]
            let contains = scope.range.contains(range)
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
