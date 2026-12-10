import SetzerSyntax

/// Whether a rule can run for a given context, so a settings screen can show
/// an unavailable rule with its reason instead of hiding it.
public struct LintRuleAvailability: Hashable, Sendable {
    public let rule: LintRuleID
    /// Why the rule would be skipped; `nil` when it can run.
    public let reason: LintSkipReason?
    /// The missing extension, requirement or scope; empty when available.
    public let detail: String

    public var isAvailable: Bool { reason == nil }
}

extension LintRuleCatalog {
    /// Whether `rule` would run for a document analysed with `context`. The
    /// answer matches the skip reason `LintAnalyzer` reports for an enabled rule.
    public func availability(of rule: LintRuleID, in context: LintContext) -> LintRuleAvailability {
        availability(of: rule, in: context, options: .empty)
    }

    /// Availability for validated effective options. In particular, an explicit
    /// token-budget estimate can run without a host tokenizer. The original
    /// overload uses rule defaults and retains its source signature.
    public func availability(of rule: LintRuleID, in context: LintContext, options: LintObject) -> LintRuleAvailability {
        guard let descriptor = descriptor(for: rule) else {
            return LintRuleAvailability(rule: rule, reason: .unknownRule, detail: "")
        }
        let skip = LintAnalyzer.skipReason(descriptor, context: context, options: options)
        return LintRuleAvailability(rule: rule, reason: skip?.reason, detail: skip?.detail ?? "")
    }
}

/// How one rule's effective setting differs between two configurations.
public struct LintRuleDifference: Hashable, Sendable {
    public let id: LintRuleID
    /// The rule in the baseline; `nil` when it is disabled there.
    public let baseline: LintEffectiveRule?
    /// The rule in the compared configuration; `nil` when it is disabled there.
    public let current: LintEffectiveRule?

    /// The rule is enabled in one configuration only.
    public var enabledChanged: Bool { (baseline == nil) != (current == nil) }

    /// Both enable the rule with different behavior profiles.
    public var profileChanged: Bool {
        guard let baseline, let current else { return false }
        return baseline.profile != current.profile
    }

    /// Both enable the rule with different severities.
    public var severityChanged: Bool {
        guard let baseline, let current else { return false }
        return baseline.severity != current.severity
    }

    /// Options with different values while both enable the rule, in
    /// documented order.
    public var changedOptions: [String] {
        guard let baseline, let current else { return [] }
        let names = current.options.keys + baseline.options.keys.filter { current.options[$0] == nil }
        return names.filter { baseline.options[$0] != current.options[$0] }
    }
}

extension LintConfiguration {
    /// Every rule whose enabled state, severity or options differ from
    /// `baseline` for the document with `key`, sorted by rule ID. Origins are
    /// not compared. Compile a preset alone as the baseline to list the
    /// settings that differ from that preset.
    public func differences(from baseline: LintConfiguration, for key: LintDocumentKey?) -> [LintRuleDifference] {
        var before: [LintRuleID: LintEffectiveRule] = [:]
        for rule in baseline.effectiveRules(for: key) { before[rule.id] = rule }
        var after: [LintRuleID: LintEffectiveRule] = [:]
        for rule in effectiveRules(for: key) { after[rule.id] = rule }
        return Set(before.keys).union(after.keys).sorted().compactMap { id in
            let old = before[id], new = after[id]
            if let old, let new, old.severity == new.severity, old.options == new.options, old.profile == new.profile { return nil }
            return LintRuleDifference(id: id, baseline: old, current: new)
        }
    }
}

/// What a reset returns rules to. Open set.
public struct LintResetTarget: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// The value the layer's preset or the layers below give the rule: the
    /// layer no longer changes it.
    public static let inherited = LintResetTarget(rawValue: "inherited")
    /// The rule's documented default severity and options; whether it is
    /// enabled is left as it is.
    public static let ruleDefaults = LintResetTarget(rawValue: "rule-defaults")
}

extension LintConfigurationLayer {
    /// This layer with `rules` reset, typically a host layer behind a settings
    /// screen. Pass one rule, the rules of a tag
    /// (`catalog.resolve(tag).rules`) or every rule of the catalogue.
    ///
    /// The result is exact for every document key, in top-level assignments
    /// and in path overrides: other rules keep their effective settings. An
    /// assignment that also selects other rules, such as a tag, is replaced by
    /// one canonical assignment per remaining rule. When that would repeat a
    /// selector, the assignment list is rewritten as one canonical assignment
    /// per rule with the same effect. Selectors that select no rule stay.
    ///
    /// - Parameters:
    ///   - rules: The rules to reset; IDs outside `catalog` are ignored.
    ///   - target: `.inherited` removes the layer's influence on the rules;
    ///     `.ruleDefaults` keeps their enabled state and sets the descriptor's
    ///     default severity and options. Any other target leaves the layer
    ///     unchanged.
    ///   - catalog: The catalogue the layer is compiled against.
    public func resetting(_ rules: Set<LintRuleID>, to target: LintResetTarget = .inherited,
                          catalog: LintRuleCatalog = .builtIn) -> LintConfigurationLayer {
        let reset = rules.filter { catalog.descriptor(for: $0) != nil }
        guard !reset.isEmpty, target == .inherited || target == .ruleDefaults else { return self }
        var layer = self
        // The defaults follow every inherited value at the top level, and every
        // value a path override of this layer still sets.
        layer.assignments = rewrite(assignments, reset: reset, target: target, defaults: reset, catalog: catalog)
        layer.pathOverrides = pathOverrides.map { override in
            var copy = override
            copy.assignments = rewrite(override.assignments, reset: reset, target: target, defaults: nil, catalog: catalog)
            return copy
        }
        return layer
    }

    /// Removes (`.inherited`) or narrows to the enabled state (`.ruleDefaults`)
    /// what `list` sets for `reset`, splitting assignments that also select
    /// other rules.
    ///
    /// With `.ruleDefaults`, the default severity and options of `defaults`,
    /// or of every reset rule the list touches when `defaults` is `nil`, are
    /// appended.
    private func rewrite(_ list: [LintRuleAssignment], reset: Set<LintRuleID>, target: LintResetTarget,
                         defaults: Set<LintRuleID>?, catalog: LintRuleCatalog) -> [LintRuleAssignment] {
        var result: [LintRuleAssignment] = []
        var touched = Set<LintRuleID>()
        var profiles: [LintRuleID: LintImportProfile] = [:]
        for assignment in list {
            for id in selected(assignment, catalog: catalog) {
                let behaviour = MarkdownlintProfile.behaviour(for: assignment.selector, importedAs: profile)
                let descriptor = catalog.descriptor(for: id, profile: behaviour)
                if assignment.setting.enabled != nil || assignment.setting.severity != nil
                    || assignment.setting.options.contains(where: { member in
                        descriptor?.options.first { $0.name == member.key }?.kind.accepts(member.value) == true
                    }) { profiles[id] = behaviour }
            }
        }
        for assignment in list {
            let rules = selected(assignment, catalog: catalog)
            guard !rules.isEmpty, rules.contains(where: reset.contains) else {
                result.append(assignment)
                continue
            }
            touched.formUnion(rules.filter(reset.contains))
            let kept = rules.filter { !reset.contains($0) }
            var narrowed = assignment.setting
            narrowed.severity = nil
            narrowed.options = .empty
            let keepsEnabled = target == .ruleDefaults && narrowed.enabled != nil
            if kept.isEmpty {
                // Every selected rule is reset.
                if keepsEnabled {
                    var copy = assignment
                    copy.setting = narrowed
                    result.append(copy)
                }
                continue
            }
            for id in rules {
                if reset.contains(id) {
                    guard keepsEnabled else { continue }
                    result.append(LintRuleAssignment(selector: MarkdownlintProfile.selector(for: id, profile: profiles[id] ?? .native, catalog: catalog), setting: narrowed, range: assignment.range))
                } else {
                    result.append(LintRuleAssignment(selector: MarkdownlintProfile.selector(for: id, profile: MarkdownlintProfile.behaviour(for: assignment.selector, importedAs: profile), catalog: catalog), setting: assignment.setting,
                                                     range: assignment.range))
                }
            }
        }
        if target == .ruleDefaults {
            for id in (defaults ?? touched).sorted() {
                let behaviour = profiles[id] ?? (preset == .markdownlint || profile == .markdownlint ? .markdownlint : .native)
                guard let descriptor = catalog.descriptor(for: id, profile: behaviour) else { continue }
                let options = LintObject(descriptor.options.map { (key: $0.name, value: $0.defaultValue) }) ?? .empty
                result.append(LintRuleAssignment(selector: MarkdownlintProfile.selector(for: id, profile: behaviour, catalog: catalog), setting:
                    LintRuleSetting(severity: descriptor.defaultSeverity, options: options)))
            }
        }
        return deduplicated(result, catalog: catalog)
    }

    /// The rules an assignment changes when compiled in this layer's profile.
    private func selected(_ assignment: LintRuleAssignment, catalog: LintRuleCatalog) -> [LintRuleID] {
        let resolution = catalog.resolve(assignment.selector, profile: profile)
        switch resolution.status {
        case .canonical, .alias, .tag: return resolution.rules
        default: return []
        }
    }

    /// `list` unchanged when its selectors are unique, otherwise one canonical
    /// assignment per rule, at the rule's first position, folding the rule's
    /// settings in order. Settings of different rules are independent, so
    /// only the order per rule matters.
    private func deduplicated(_ list: [LintRuleAssignment], catalog: LintRuleCatalog) -> [LintRuleAssignment] {
        var seen = Set<String>()
        guard list.contains(where: { !seen.insert($0.selector).inserted }) else { return list }
        enum Slot { case kept(LintRuleAssignment), rule(LintRuleID) }
        var slots: [Slot] = []
        var folded: [LintRuleID: LintRuleAssignment] = [:]
        for assignment in list {
            let rules = selected(assignment, catalog: catalog)
            if rules.isEmpty {
                slots.append(.kept(assignment))
                continue
            }
            for id in rules {
                let behaviour = MarkdownlintProfile.behaviour(for: assignment.selector, importedAs: profile)
                let descriptor = catalog.descriptor(for: id, profile: behaviour)
                // The compiler drops a wholly invalid option-only assignment.
                // It must not choose a behavior profile during folding either.
                if assignment.setting.enabled == nil && assignment.setting.severity == nil
                    && !assignment.setting.options.contains(where: { member in
                        descriptor?.options.first { $0.name == member.key }?.kind.accepts(member.value) == true
                    }) { continue }
                if let previous = folded[id] {
                    let before = MarkdownlintProfile.behaviour(for: previous.selector, importedAs: profile)
                    folded[id] = LintRuleAssignment(selector: MarkdownlintProfile.selector(for: id, profile: behaviour, catalog: catalog),
                        setting: fold(previous.setting, assignment.setting, descriptor: descriptor,
                                      behaviour: behaviour, changedProfile: before != behaviour),
                        range: assignment.range ?? previous.range)
                } else {
                    slots.append(.rule(id))
                    folded[id] = LintRuleAssignment(selector: MarkdownlintProfile.selector(for: id, profile: MarkdownlintProfile.behaviour(for: assignment.selector, importedAs: profile), catalog: catalog), setting: assignment.setting,
                                                    range: assignment.range)
                }
            }
        }
        return slots.compactMap { slot in
            switch slot {
            case .kept(let assignment): assignment
            case .rule(let id): folded[id]
            }
        }
    }

    /// One setting with the effect of applying `first`, then `second`.
    /// Unknown or invalid options of `second` are dropped by the compiler,
    /// so they do not replace a valid earlier value.
    private func fold(_ first: LintRuleSetting, _ second: LintRuleSetting,
                      descriptor: LintRuleDescriptor?, behaviour: LintImportProfile, changedProfile: Bool) -> LintRuleSetting {
        // In markdownlint's model an enabling value replaces the whole setting.
        if behaviour == .markdownlint && second.enabled == true { return second }
        if changedProfile {
            return LintRuleSetting(enabled: second.enabled ?? first.enabled, severity: second.severity ?? descriptor?.defaultSeverity, options: second.options)
        }
        var options = Array(first.options)
        for member in second.options {
            guard descriptor?.options.first(where: { $0.name == member.key })?.kind.accepts(member.value) == true else {
                if !options.contains(where: { $0.key == member.key }) { options.append(member) }
                continue
            }
            if let index = options.firstIndex(where: { $0.key == member.key }) {
                options[index].value = member.value
            } else {
                options.append(member)
            }
        }
        return LintRuleSetting(enabled: second.enabled ?? first.enabled, severity: second.severity ?? first.severity,
                               options: LintObject(options) ?? .empty)
    }
}
