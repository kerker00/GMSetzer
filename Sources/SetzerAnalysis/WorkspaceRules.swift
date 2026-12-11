import SetzerSyntax

extension WorkspaceFacts {
    func check(_ rule: ProjectRule, key: LintDocumentKey, setting: LintEffectiveRule, sink: inout LintSink) throws {
        switch rule.id {
        case .crossFileLinks, .siteNavigationTargets:
            let entries: [(String, DiagnosticLocation)]
            if rule.id == .siteNavigationTargets {
                guard snapshot.navigation != nil else { throw LintUnsupportedSyntax(.missingNavigationEntries) }
                entries = (navigation[key] ?? []).map { ($0.destination, $0.source.location) }
            } else { entries = try links(key).map { ($0.0, .source($0.1)) } }
            var incomplete: LintUnsupportedSyntax?
            for (destination, location) in entries {
                try poll()
                if destination.isEmpty { continue }
                do {
                    let resolved = try WorkspaceDestination(destination, from: key)
                    guard let target = resolved.target else { continue }
                    try edge(from: key, to: target, kind: rule.id == .siteNavigationTargets ? .navigation : .link, location: location)
                    let status = resourceStatus(target)
                    if status == .missing {
                        try rule.emit(location, destination, setting: setting, sink: &sink)
                    } else if status != .present {
                        incomplete = LintUnsupportedSyntax(.unknownWorkspaceTarget, arguments: ["document": .string(target.rawValue)])
                    } else if let fragment = resolved.fragment, !fragment.isEmpty {
                        guard byKey[target] != nil else { incomplete = LintUnsupportedSyntax(.missingTargetAnchors, arguments: ["document": .string(target.rawValue)]); continue }
                        let anchors = try anchors(target)
                        if anchors.values.contains(Array(fragment.utf8)) { continue }
                        if !anchors.complete { incomplete = LintUnsupportedSyntax(.declinedTargetSlug, arguments: ["policy": .string(snapshot.slugPolicy.name)]); continue }
                        try rule.emit(location, destination, setting: setting,
                            related: [.init(document: target, location: .document)], sink: &sink)
                    }
                } catch let problem as LintUnsupportedSyntax { incomplete = problem }
            }
            if let incomplete { throw incomplete }
        case .externalLinkStatus:
            var incomplete: LintUnsupportedSyntax?
            for (destination, range) in try links(key) {
                try poll()
                guard WorkspaceDestination.isHTTP(destination) else { continue }
                guard let receipt = receipts[Array(destination.utf8)], receipt.outcome != .notChecked else {
                    incomplete = LintUnsupportedSyntax(.uncheckedLinkReceipt, arguments: ["destination": .string(destination)]); continue
                }
                if receipt.outcome == .reachable { continue }
                guard [.clientError, .serverError, .transportError].contains(receipt.outcome) else {
                    incomplete = LintUnsupportedSyntax(.unknownLinkOutcome, arguments: ["outcome": .string(receipt.outcome.rawValue)]); continue
                }
                try rule.emit(.source(range), destination + " (" + receipt.outcome.rawValue + (receipt.statusCode.map { ", " + String($0) } ?? "") + ")", setting: setting, sink: &sink)
            }
            if let incomplete { throw incomplete }
        case .crossFileDuplicateContent:
            let values = try duplicateParagraphs()
            for (value, range) in paragraphs(key) where value.count >= setting.options.integer("minimum_bytes") {
                try poll()
                // The first location in another document is deterministic; a
                // same-document repetition alone is outside this rule's scope.
                guard let other = values[value]?.first(where: { $0.document != key }) else { continue }
                try rule.emit(.source(range), other.document.rawValue, setting: setting, related: [other], sink: &sink)
            }
        case .crossFileUniqueFrontmatter:
            let fields = setting.options.strings("fields")
            try ProjectRule.validateList(fields)
            if fields.isEmpty { return }
            let paths = try fields.map { try NativeMetadataView.path($0) }
            guard Set(paths.map { $0.map { Array($0.utf8) } }).count == paths.count else {
                throw LintUnsupportedSyntax(.nonDistinctWorkspaceSelectors)
            }
            let view = try metadata(key)
            for field in fields {
                try poll()
                let path = try NativeMetadataView.path(field)
                guard !path.isEmpty else { throw LintUnsupportedSyntax(.workspaceSelectorRoot) }
                let values = try uniqueValues(path)
                guard let index = view.lookup(path) else { continue }
                let node = view.fields[index].node, value = MetadataSemantics.fingerprint(node.value)
                guard let other = values[value]?.first(where: { $0.document != key }) else { continue }
                try rule.emit(.source(node.range), field + " / " + other.document.rawValue, setting: setting, related: [other], sink: &sink)
            }
        default: break
        }
    }
}
