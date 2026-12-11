import SetzerSyntax

/// Compiles ordered configuration layers into one validated configuration.
public enum LintConfigurationCompiler {
    /// Planned preset memberships by canonical rule ID. Members that are not
    /// in the catalogue yet are ignored until their rule packet lands.
    static let recommendedMembers = [
        "heading-increment", "trailing-spaces", "duplicate-heading", "empty-link", "image-alt-text",
        "link-fragments", "undefined-reference", "unused-definition", "table-column-count",
        "descriptive-link-text", "footnote-undefined", "frontmatter-duplicate-key",
    ].map { LintRuleID("gmsetzer.lint." + $0)! }

    static let consistentAdditions = [
        "heading-style", "unordered-list-marker", "ordered-list-prefix", "code-block-style",
        "final-newline", "code-fence-marker", "emphasis-marker", "strong-marker",
    ].map { LintRuleID("gmsetzer.lint." + $0)! }

    /// Applies `layers` from outermost to nearest. Every problem becomes an
    /// issue; the invalid part is dropped and the rest still applies.
    ///
    /// - Parameters:
    ///   - layers: Layers in application order, outermost first.
    ///   - graph: Each layer origin's resolved `extends` origins, as supplied
    ///     by the host, for missing-origin, order and cycle checks.
    ///   - catalog: Rules that selectors and presets resolve against.
    ///   - limits: Bounds; only `maximumLayers` applies here.
    public static func compile(_ layers: [LintConfigurationLayer], graph: [String: [String]] = [:],
                               catalog: LintRuleCatalog = .builtIn,
                               limits: LintConfigurationLimits = .init()) -> LintConfigurationResult {
        var issues: [LintConfigurationIssue] = []
        var accepted = layers
        if layers.count > limits.maximumLayers {
            issues.append(.init(.limitExceeded, origin: layers[limits.maximumLayers].origin, range: nil,
                                subject: "\(layers.count) layers, at most \(limits.maximumLayers)"))
            accepted = Array(layers.prefix(limits.maximumLayers))
        }
        issues += checkGraph(graph, layers: accepted)

        var steps: [LintConfiguration.Step] = []
        var directives = LintDirectivePolicy.native
        var fixes = LintFixOffer.all
        for layer in accepted {
            if let preset = layer.preset {
                if let members = members(of: preset, catalog: catalog) {
                    let profile: LintImportProfile = preset == .markdownlint ? .markdownlint : .native
                    steps.append(.preset(preset, members: members.map { defaults(for: $0, profile: profile) },
                                         origin: LintSettingOrigin(layer: layer.origin, selector: "preset:" + preset.rawValue, range: nil)))
                } else {
                    issues.append(.init(.unknownPreset, origin: layer.origin, range: nil, subject: preset.rawValue))
                }
            }
            for assignment in layer.assignments {
                steps += compile(assignment, patterns: nil, layer: layer, catalog: catalog, issues: &issues)
            }
            for override in layer.pathOverrides {
                let patterns = override.patterns.filter { pattern in
                    guard LintConfiguration.isValidPattern(pattern) else {
                        issues.append(.init(.invalidValue, origin: layer.origin, range: override.range,
                                            subject: "path pattern \(pattern)"))
                        return false
                    }
                    return true
                }
                guard !patterns.isEmpty else { continue }
                for assignment in override.assignments {
                    steps += compile(assignment, patterns: patterns, layer: layer, catalog: catalog, issues: &issues)
                }
            }
            if let policy = layer.directives {
                if [.native, .markdownlint, .disabled].contains(policy) {
                    directives = policy
                } else {
                    issues.append(.init(.invalidValue, origin: layer.origin, range: nil, subject: "directives \(policy.rawValue)"))
                }
            }
            if let offer = layer.fixes {
                if [.all, .safe, .none].contains(offer) {
                    fixes = offer
                } else {
                    issues.append(.init(.invalidValue, origin: layer.origin, range: nil, subject: "fixes \(offer.rawValue)"))
                }
            }
        }
        return LintConfigurationResult(configuration: LintConfiguration(steps: steps, directives: directives, fixes: fixes),
                                       issues: issues)
    }

    /// Rule descriptors of a preset, or `nil` for an unknown preset.
    static func members(of preset: LintPreset, catalog: LintRuleCatalog) -> [LintRuleDescriptor]? {
        let ids: [LintRuleID]
        switch preset {
        case .none: ids = []
        case .recommended: ids = recommendedMembers
        case .consistent: ids = recommendedMembers + consistentAdditions
        case .markdownlint:
            ids = catalog.descriptors.filter {
                $0.references.contains { $0.catalogue == "markdownlint" && $0.equivalence.isExecutableAlias }
            }.map(\.id)
        default: return nil
        }
        return ids.compactMap { catalog.descriptor(for: $0, profile: preset == .markdownlint ? .markdownlint : .native) }
            .sorted { $0.id < $1.id }
    }

    private static func defaults(for descriptor: LintRuleDescriptor, profile: LintImportProfile) -> LintConfiguration.RuleDefaults {
        .init(id: descriptor.id, severity: descriptor.defaultSeverity,
              options: descriptor.options.map { ($0.name, $0.defaultValue) },
              needsExtensions: !descriptor.requiredExtensions.isEmpty, profile: profile)
    }

    private static func compile(_ assignment: LintRuleAssignment, patterns: [String]?, layer: LintConfigurationLayer,
                                catalog: LintRuleCatalog,
                                issues: inout [LintConfigurationIssue]) -> [LintConfiguration.Step] {
        let resolution = catalog.resolve(assignment.selector, profile: layer.profile)
        func issue(_ code: LintConfigurationIssueCode, _ subject: String, rule: LintRuleID? = nil, option: String? = nil) {
            issues.append(.init(code, origin: layer.origin, range: assignment.range, subject: subject,
                                selector: assignment.selector, rule: rule, option: option))
        }
        switch resolution.status {
        case .canonical, .alias, .tag: break
        case .unvalidatedAlias: issue(.unvalidatedAlias, assignment.selector); return []
        case .unavailable:
            // Disabling a rule that does not run changes nothing.
            if assignment.setting.enabled != false { issue(.unavailableRule, assignment.selector) }
            return []
        case .ambiguous: issue(.ambiguousSelector, assignment.selector); return []
        default: issue(.unknownRule, assignment.selector); return []
        }
        let origin = LintSettingOrigin(layer: layer.origin, selector: assignment.selector, range: assignment.range)
        let profile = MarkdownlintProfile.behaviour(for: assignment.selector, importedAs: layer.profile)
        return resolution.rules.compactMap { id in
            guard let descriptor = catalog.descriptor(for: id, profile: profile) else { return nil }
            var accepted: [(key: String, value: LintValue)] = []
            for (name, value) in assignment.setting.options {
                guard let option = descriptor.options.first(where: { $0.name == name }) else {
                    issue(.unknownOption, "\(id.rawValue): \(name)", rule: id, option: name)
                    continue
                }
                guard option.kind.accepts(value) else {
                    issue(.invalidValue, "\(id.rawValue): \(name)", rule: id, option: name)
                    continue
                }
                accepted.append((name, value))
            }
            // In markdownlint's model an enabling value replaces the rule's whole
            // setting: unnamed options return to their defaults, and without an
            // explicit severity markdownlint reports an error.
            var severity = assignment.setting.severity
            if profile == .markdownlint && assignment.setting.enabled == true {
                severity = severity ?? .error
            }
            guard assignment.setting.enabled != nil || severity != nil || !accepted.isEmpty else { return nil }
            return .set(defaults(for: descriptor, profile: profile), enabled: assignment.setting.enabled,
                        severity: severity, options: LintObject(accepted) ?? .empty,
                        origin: origin, patterns: patterns?.map(LintConfiguration.PathPattern.init))
        }
    }

    /// Missing origins, extends targets that are not applied first, and cycles.
    private static func checkGraph(_ graph: [String: [String]],
                                   layers: [LintConfigurationLayer]) -> [LintConfigurationIssue] {
        var issues: [LintConfigurationIssue] = []
        var position: [String: Int] = [:]
        for (index, layer) in layers.enumerated() where position[layer.origin] == nil { position[layer.origin] = index }
        for origin in graph.keys.sorted() {
            for target in graph[origin] ?? [] {
                guard let targetIndex = position[target] else {
                    issues.append(.init(.missingOrigin, origin: origin, range: nil, subject: target))
                    continue
                }
                if let index = position[origin], targetIndex >= index {
                    issues.append(.init(.layerOrder, origin: origin, range: nil, subject: target))
                }
            }
        }
        // Iterative depth-first search over origins in sorted order.
        var state: [String: Int] = [:]   // 1 = on stack, 2 = done
        for root in graph.keys.sorted() where state[root] == nil {
            var stack: [(node: String, next: Int)] = [(root, 0)]
            state[root] = 1
            while let top = stack.last {
                let targets = graph[top.node] ?? []
                if top.next < targets.count {
                    stack[stack.count - 1].next += 1
                    let target = targets[top.next]
                    switch state[target] {
                    case 1?: issues.append(.init(.cycle, origin: top.node, range: nil, subject: target))
                    case 2?: break
                    default:
                        state[target] = 1
                        stack.append((target, 0))
                    }
                } else {
                    state[top.node] = 2
                    stack.removeLast()
                }
            }
        }
        return issues
    }
}

/// Bounds for configuration reading and compilation.
public struct LintConfigurationLimits: Hashable, Sendable {
    public var maximumBytes = 1 << 20
    public var maximumDepth = 64
    public var maximumLayers = 64
    public init() {}
}
