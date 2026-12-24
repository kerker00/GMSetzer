# Architecture feedback — 24 December 2026

The owner requested implementation of an architecture review on top of WP15.2
(`a98f916`). The review itself did not build/test and sampled native lint rules.
This record distinguishes verified corrections from longer-term proposals; it
is not an independent full-library audit or release qualification.

PR #103 merged WP15.1–2 into `main` as `521cba5`. PR #104 subsequently merged
these corrections into `feature/1.5-document-transforms` as `50a6c70`, rather
than into `main`. PR #105 subsequently integrated that work into `main` as
`606f3e4`. Runtime, tests, manifests and executable workflow/tool inputs match
reviewed `d94da53`; only descriptive merge reconciliation differs. Both transform
branches were retired after verified main containment and open-PR checks.

## Implemented scope

- Front-matter materialization translates helper refusal into a transform issue
  owned by the original metadata node, including invalid UTF-8. Both original-byte
  and generated `content` forms are admitted before decoding/materializing data.
  Swift strings use COW; the former code did not necessarily deep-copy content.
- `NativeExtensions` derives shared native kinds from the registered descriptors.
  A separate declared body-kind set preserves opaque metadata/math/title boundaries.
  Recognizing a native node grants neither HTML trust nor Markdown serializability.
- `SetzerExtensionsHTML` owns the native footnote/admonition implementations and
  depends only on syntax, parsing/extensions and HTML. The original GMSetzer
  declarations remain delegating wrappers, preserving module-qualified source
  names, defaults, properties and prepared-output contracts.
- One read-only Linux/Swift 6.2 PR job builds normal library code and the opt-in
  instrumented combination. Full release qualification remains manual/tag-driven;
  the PR job is not release acceptance and installs no new runtime dependency.
- The developer handbook holds current policy/architecture/workflows. Earlier
  checkpoints, measurement narratives and release proposals have single homes
  under `Validation/` and `Releases/`, with moved references updated. The unchanged
  frozen reference table remains checked at its relocated roadmap path.

## Retained experiments and one probe flag

The surviving snapshot/parallel-lint/fact/scheduling/message/heading/word candidates
were explicitly retained in their recorded comparisons. Rejected compact-payload,
child-link and other runtime drafts were already restored or removed. Deleting
retained candidates as though their evaluation were finished would discard the
remaining adoption work. They remain development-only, off by default.

Nine independent prototype switches become `GMSETZER_EXPERIMENTS`; parser and
analysis recording become one `GMSETZER_PROBE`. The ordinary configuration is
equivalent to all former switches off. The complete instrumented configuration
is equivalent to all nine former experiment switches and both probes on. Runtime
prototype controls still select audited family/scheduling alternatives. Historical
subset-build comparisons must use their pinned old source and recorded flags;
old receipts are not relabeled as qualification of this consolidated recipe.

```sh
swift build --target GMSetzer --scratch-path .artifacts/instrumented \
  -Xswiftc -DGMSETZER_EXPERIMENTS -Xswiftc -DGMSETZER_PROBE
```

The automatic PR job compiles these retained paths to expose source rot. Focused
probe/prototype tests remain in the separate Tools package. A future candidate
retirement must identify its decision/source, preserve measurement records,
remove dependent tool controls/tests together, and prove that the ordinary path
is unchanged. There are no new performance or production-parallelism claims.

## Deliberately separate follow-ups

Independent SetzerAnalysis versioning is a later architecture change, as proposed
in the feedback. Before splitting, define ownership of syntax diagnostics/fixes,
old product/module/source compatibility, dependency/version coordination, consumer
migration and the runtime-dependency policy for the umbrella. Preserve independent
parser-only adoption; do not silently add an external dependency or remove the
existing SetzerAnalysis product during 1.x maintenance.

The parser's force-tries remain explicit internal-invariant checks. Extension
results are validated before admission; existing hostile-byte, extension rejection
and protected-spec tests exercise those boundaries. No new reachable malformed-
input crash was demonstrated by the review. Replacing checks with silent fallback
would alter error semantics; any later recovery design needs a complete-result/
diagnostic contract and independent regressions first.

## Validation

Local macOS arm64 / Swift 6.4.2 passes 755 library/spec tests in Debug and
Release, all protected CommonMark/GFM IDs, 132 repository-tool tests, 10 flagged
probe tests, eight DocC catalogs and the frozen API guard at 1,926 declarations.
The independent extension-HTML consumer and instrumented library build pass.
Forty-four files retain identical bodies after flag-name normalization; 244 local
links/fragments resolve. The new workflow parses with one read-only PR job.
See exact scope/commands and retained logs in the
[developer handbook](../Development.md). [PR CI51593892091](https://github.com/kerker00/GMSetzer/actions/runs/51593892091)
passes ordinary and instrumented Linux/Swift 6.2 builds at `d94da53`. This is build
proof, not Linux test execution or full release qualification. No fresh
performance sampling or publication is inferred.
