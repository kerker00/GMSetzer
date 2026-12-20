# Parallel lint prototype: ownership and execution decisions

Implementation branch: `perf/parallel-lint-prototype`, based on `5ddf55d` after
PR #89 merged as `68b2109`. Runtime and benchmark inputs at the branch base
match the P0 serial oracle (`a805d3c`). See the
[execution plan](parallel-lint-analysis.md) for frozen cases, limits and gates.
This document records the dependency audit and implemented four-rule pilot.
Broader rule-family preparation and production integration remain unimplemented;
focused native measurements are recorded in the execution plan. The decision
is to retain the ownership proof and rework coverage before production use.

## Ownership inventory

```mermaid
flowchart TD
  A[Serial coordinator: configuration, logical rule order] --> B[Analysis-local mutable LintWalk and RecommendedFacts]
  B --> C[Demanded immutable MetricFacts snapshot]
  C --> D[Bounded workers: independent budgets, folds, outcomes]
  D --> E[Ordered commit: validate, suppress, quota, fix policy]
  E --> F[Unused-suppression barrier and final report ordering]
  A --> G[Serial rules: legacy, callbacks, workspace and remaining families]
  G --> E
```

The arrows to workers describe the intended ownership boundary. No worker may
capture `LintWalk`, `RecommendedFacts`, `WorkspaceFacts` or `LintDirectives`.
Value arrays may share immutable COW backing storage; scratch dictionaries,
fold caches, budgets and uncommitted results belong to a worker/job.

| Consumer family | Required state | Initial execution decision |
| --- | --- | --- |
| Three legacy rules | `LintWalk.nodesByKind` and shared `NativeAnalyzer` result cache | Serial; preserve one legacy analysis and enabled-rule set |
| Recommended rules, whitespace/hygiene/length | Structural/by-kind indexes, protected regions, visible/prose spans, lines; optional regex and code/HTML facts | Serial until each exact path is mapped; family dispatch alone is not a dependency declaration |
| Heading/list/quote/code/HTML/table/footnote rules | Parents, sibling relationships, list/quote/code facts, parsed HTML/table lines, references and syntax details | Serial; do not rebuild an index independently for every worker |
| Metadata/schema/generated rules | Cached metadata/read results, instance construction/validation, generated-region failures, supplied context and snapshot identities | Serial; retain original budget/error observation point |
| Paragraph structure/conciseness/readability/repetition | Immutable metric blocks/text/word provenance, setting and finding constructor; private `MetricBudget`, fold cache and repetition dictionary | First eligible kernel; no tokenizer, slug, lexicon or directive callback is needed |
| Other metric rules | Shared `MetricFacts`/`MetricSectionFacts`, options/lexicons, optional raw projections/link exclusions; token budget can invoke host tokenizer | Serial; prepare only at the existing demand point |
| Workspace/project/completion rules | Cross-document fact/link/anchor/metadata/duplicate/unique caches, failure caches, graph edges and shared derived counters; slug callbacks | Serial; edge mutation and resource accounting cannot be shared with workers |
| Unused suppression | All ordinary accepted/suppressed events and mutable directive-used state | Serial after ordinary work has been committed; defer after incomplete runs |

`RecommendedFacts` owns bounded projection and table-line caches, lazy line and
span views, reference/code/list/quote/HTML facts, metadata views, generated
results, metric sections and full metrics. A section-only consumer must not
force prose projection. Failed fact results are cached and rethrown at each
original requesting rule, rather than converted to an eager global failure.
The paragraph kernel initially consumes the existing full metrics value; do
not build a second metric graph to feed it. Keep the 4,096/1,000,000-unit
projection retention limits separate from analysis work limits.

`WorkspaceFacts` additionally owns `edgeSet`/`edgeOrder`, `linkCount`,
`derivedCount`/`derivedBytes`, budget/paragraph/anchor/metadata/unique failures,
source identities and generated positions. `facts(key)` can return the very
same `RecommendedFacts` instance that the document walk uses. Copying the walk
does not isolate those class references.

The complete sink-state search finds two rule-level positional consumers:
`CompletionRules.emitCompletion` and `ProjectRules.emitProject` read
`sink.findings.count` around `emit`, then attach workspace-related locations at
the accepted finding index. A candidate recorder cannot treat these as ordinary
append-only emissions without retaining/rebasing related locations. These
families remain serial in the pilot. Analyzer translation assertions, final
ordering and document/workspace partitioning also consume committed findings.

## Semantics to preserve at the execution boundary

The existing synchronous analyzer remains the serial oracle. The prototype
must expose its different execution control explicitly in internal/development
code, without replacing the frozen public benchmark API or claiming that an
async pilot qualifies its synchronous latency target. No semaphore wait on a
cooperative executor and no implicit Dispatch dependency are approved here.

Preparation occurs only for a demanded dependency, after existing skip logic.
Workers receive a success/failure value with its dependency identity; the
coordinator observes failures at the original logical rule position. Preserve
per-rule budget scope and partial emissions preceding unsupported syntax.
Physical completion order must never choose the accepted finding subset.

Candidate recording precedes suppression. Ordered commit validates a finding,
then matches/marks suppressions, then consumes accepted quota and applies the
configured fix offer. Suppressed events count against buffering bounds even
though they do not consume accepted-finding quota. A later error or directive
usage cannot escape from a discarded speculative suffix. Final report sorting
remains independent from rule execution and candidate acceptance order.

Unknown callbacks stay serial. `@Sendable` expresses memory safety, not purity.
In particular, tokenizer/slug callbacks and arbitrary cancellation observers
must not be repeated during an overflow retry or speculatively invoked by a
later rule. A prototype overflow retry is permissible only for audited pure
kernels with no committed emissions or host effects. Arbitrary custom rules
receive no implicit parallel capability.

Cancellation tests have three separate contracts: exact no-cancel reports,
ordered-prefix cancellation at logical commit boundaries, and bounded-latency
wall-clock/task cancellation. Equal wall-clock injection times across worker
counts cannot promise identical partial output. Never erase existing tests or
polls to hide that difference. Internal caps need serial fallback before any
part of an overflowing group commits; they must not create a new public skip.

## Full-output oracle

`Tools/Sources/BenchmarkCorpus/LintReportSnapshot.swift` explicitly traverses
both report types. It encodes typed, length-prefixed UTF-8/byte/integer fields,
ordered arrays, exact dictionary keys, optionals, complete diagnostic/fix
payloads, skipped rules, directives, dependencies and workspace issues. It
compares fields directly and identifies the first differing field/index.
Serialization is for untimed development checks only; it is not a replacement
for the frozen benchmark contract and must not enter measured iterations.

## Initial four-rule pilot boundary

The source under `GMSETZER_LINT_PROTOTYPE` contains a separate internal async
coordinator and workspace entry. Keeping the original serial runner intact
provides the in-process oracle; P0 also retains its original source/executables.
The copied serial orchestration must be reconciled whenever that oracle changes.
This deliberate experimental duplication is not a proposed production API.

The pilot first preserves `metricRules`' declared-grammar prerequisite:
contexts declaring MDX/JSX/directives/Quarto/Slidev/Dataview/Obsidian tags use the
serial oracle before preparing facts. The initial prototype missed this guard;
the follow-up regression checks both report equality and absence of worker work.
At `35d84b7`, 14 focused Release tests pass on both native hosts and nine macOS
ThreadSanitizer tests pass; the separate corrected-source primary/control
measurements retain the same small-effect/rework decision. Parameter purity
alone is not scheduling eligibility: share prerequisite/dependency decisions
with the serial path before expanding to another family.
The four kernels share one genuinely Sendable `MetricFacts` value from the
existing demand cache. At the first eligible paragraph rule they run through a
bounded task group (1/2/4 workers), then commit at their original rule positions.
Other enabled rules still execute through the serial oracle at those positions.
No walk/cache/directive reference crosses into a worker. `Synchronization.Mutex`
from the Swift standard library guards four global worker reservations only;
there is no lock around fact access. It introduces no external dependency.
Native Linux / Swift 6.4.3 tests and measurements pass; minimum Swift 6.2 and
minimum-OS runtime support still need exact-source execution evidence.

Each outcome holds at most 256 candidates and 64 KiB of logical payload,
including strings/arguments/related locations. This is a conservative admission
cap, not an exact allocator-byte claim; RSS includes container overhead, facts,
stacks and retained source. A fix-bearing event falls back rather than bypassing
payload accounting. Overflow discards the entire uncommitted outcome and reruns
that audited pure kernel serially. Unknown callbacks, legacy, workspace mutation
and all other rule families stay serial. Below 32 KiB the prototype uses the
cheap serial path. The default threshold was chosen before measurements; tests
force zero to exercise actual scheduling on small fixtures.

A task cancellation handler sets a shared atomic flag; every original polling
site reads that flag. This flag is control state, never a shared mutable fact
cache. Task cancellation supplies the parallel polling observer. An explicitly supplied
arbitrary observer selects the complete original serial path so invocation order
and side effects remain intact. Within the pilot, no-cancel outputs are exact;
commit-boundary cancellation retains only consumed events, while wall-clock
cancellation promises incompleteness/response rather than identical partial
outputs across schedules. Workers are awaited before continuing ordinary rules,
so there is no fact-preparation queue or commit-frontier backpressure deadlock.

The separate `ParallelLintProbe` exports exact full reports and phase diagnostics.
Metric-preparation duration includes the actual first full-metrics construction,
even when an earlier serial rule triggered it; it does not include every other
lazy fact. Worker wall and ordered merge are separately recorded. Probe `total`
ends at operation return and excludes returned-output teardown; it is not the
BenchmarkTool total. Tracing retains the serial oracle and uses a different
allocation/counter environment, in processes separate from sampled runs.
`ParallelLintBenchmarks` uses native async benchmark closures with unchanged
selected inputs, warmup and duration; the existing synchronous release target
remains the only acceptance API. A future integration decision is still required.

## Initial measured decision and reproduction

The four kernels occupy only about 10% of the analysis probe. One-worker overhead
is small; kernel wall falls from about 38 to 27 ms with four workers. Observed
end-to-end medians improve only about 3.4% analysis / 2.1% composed at 1 MB,
with control variation at a comparable scale. Keep this as an ownership proof,
not a production optimization. See the execution plan for the exact paired data.
Before expanding, add demanded immutable line/protected/prose views and bounded
emission pages/resumable chunks for high-volume rules. The current whole-rule
batch intentionally falls back beyond its caps; enabling thousands-of-findings
rules without changing that model cannot deliver useful concurrency.

Development-only commands (the flag never changes the default public API):

```sh
swift test --package-path Tools -c release -j 4 -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  --filter '(ParallelLintPrototypeTests|LintReportSnapshotTests)'
swift build --package-path Tools -c release -j 4 --product ParallelLintProbe \
  -Xswiftc -enable-testing -Xswiftc -DGMSETZER_LINT_PROTOTYPE
Tools/.build/release/ParallelLintProbe native-prose.analysis.1000000 4 /tmp/new-parallel-probe
swift build --package-path Tools -c release -j 4 --product ParallelLintBenchmarks \
  -Xswiftc -enable-testing -Xswiftc -DGMSETZER_LINT_PROTOTYPE
```

For selected sampling use the existing direct BenchmarkTool recipe with target
`ParallelLintBenchmarks` and `GMSETZER_PROTOTYPE_WORKERS=0|1|2|4`; retain the
normal selected-case/inventory variables, warmup, duration and timeout. Zero
uses the serial operation; the old-source control needs the separately retained
original source plus development-harness overlay. Never treat a prototype
benchmark as release-campaign approval or replace the synchronous acceptance
executable. Full report/phase exports belong to the separate probe, outside the
sampling/RSS processes. The normal unselected benchmark list is empty by design.


## Broad window and streaming experiment

The next implementation (after `2f84965`, source receipt in ignored
`.artifacts/parallel-lint/broad/archives.json`) expands the default internal
prototype to native `RecommendedRule` implementations except front-matter
rules, duplicate metadata keys and token-budget callbacks. Legacy, arbitrary
custom rules, ProjectRule and CompletionRule remain serial in that packet.
The separately flagged 20 December heading experiment admits only six audited,
actual document-scope `CompletionRule` implementations: filename title, first
heading level, thematic-break adjacency, capitalization, inline formatting and
heading-like paragraphs. It adds a typed job variant to the existing pool;
all other completion/generated checks and arbitrary custom rules remain serial.
An unexpected nonempty workspace-related side channel discards the whole
uncommitted outcome and selects the original serial dispatcher, including when
an error follows the side effect. Existing workers, windows, channels and logical
parent commit keep their original bounds. `completionHeadings = false` retains
the previous eligibility set in the same binary; public synchronous analysis
is unchanged. See the [heading packet](analysis-phases.md#bounded-completion-heading-workers--20-december-2026)
for qualification and measured controls. All original rules
and configuration inputs stay enabled. The follow-up stream eligibility getter
compares its three original IDs directly, preserving the per-item guard without
allocating a temporary array on every call; see the
[stream packet](analysis-phases.md#stream-eligibility-allocation-experiment--20-december-2026).
`broadRules = false` retains the narrow
four-rule development route; the public synchronous analyzer stays serial.

At the first eligible broad rule the coordinator snapshots common structural,
line, protected-region, text/prose, code, list, quote, link, reference and HTML
views. These are checked Sendable values with COW collections; no lazy owner is
shared. This first version eagerly prepares those common views rather than
planning individual demanded fields. Metrics and section results are demanded
by the relevant window, seeded from the existing parent cache, and observed
through the original requesting dispatcher. Bounded metric projection retention
is copied by value. Each child creates a private LintWalk/RecommendedFacts owner.

The first broad packet (`46faef7`) uses four-job windows. The follow-up exposes
an internal window setting, hard-clamped to 1...16 jobs, with 16 as its experimental
default and the same maximum four workers. Workers consume logical
strided queues, preserving the commit frontier even when later jobs are blocked.
The 20 December `GMSETZER_RULE_SCHEDULING_PROTOTYPE` adds a separately flagged
shared ascending queue, with strided assignment still selectable. Claims remain
in logical order and each worker owns only one current job, keeping the commit
frontier reachable under the same channel backpressure and window/global bounds.
Its paired native comparison observes about 5.5% / 4.1% less 1-MB analysis/
composed time, with higher composed peak RSS; see the
[scheduling packet](analysis-phases.md#shared-rule-scheduling-experiment--20-december-2026)
for exact sources, controls and open gates. Both mechanisms remain experimental.
A process-wide reservation limits concurrent workers across callers; contention
selects the serial path. Generic jobs use the original `check` dispatcher and
one bounded whole-rule outcome. Their overflow is an entirely uncommitted serial
retry. Oversized terminal messages and unknown error payloads also fall back
before a whole-outcome prefix commits; they are not exempt from admission.
Full fix/edit/expected/replacement/reason/consent payload is now charged
conservatively instead of rejecting every fix-bearing candidate.

Line-continuation breaks, hard-break spaces and flavor compatibility use the
same single-node kernel as the serial loop. Flavor streaming shares the original
grammar/braced-fence preflight. Each item emits at most one finding. A channel
holds one queued page and its producer can own one additional page; each page
retains the existing 256-candidate / 64-KiB logical admission caps. A full page
commits in logical order while its producer continues. An indivisible oversized
item hands back its exact cursor and the coordinator drains the remaining items
serially, without replaying the committed prefix. Construction of one candidate
can allocate before admission; these logical caps are not hard allocator caps.

At most 16 jobs therefore admit up to 32 pages / 2 MiB of logical payload,
plus one transient candidate per producer, container overhead and fact/source
storage. The process RSS must still be measured; the four-job experiment already
shows substantially higher process RSS beyond logical payload; attribution to
allocator, threads, caches or other retention remains open.

The parent alone validates, marks suppression usage, consumes accepted quota,
filters fixes and attaches workspace locations. On any commit failure it closes
all channels and signals stop before leaving the task group, releasing suspended
senders. Successful final pages are consumed before closure. No semaphore,
detached task, unchecked Sendable or shared mutable cache was introduced.

The broad trace reports common preparation and whole window wall time (including
ordered consumption), not an isolated kernel or merge sum. Probe totals still
exclude returned-output teardown and cannot be equated to BenchmarkTool totals.
The execution plan records qualification, measured results and remaining gates.


The sixteen-job follow-up passes 17 focused Release tests on macOS/Linux,
12 macOS ThreadSanitizer tests and 24 comparisons to original serial reports.
Its 36 successful focused samples show 1-MB native analysis 376.963 → 322.437 ms
and composed 580.387 → 521.142 ms with four workers. Prepared-one-worker cost
is still 392.430 / 596.640 ms; peak sampled process/descendant RSS is 346.30 MiB
versus old composed 180.84 MiB. Keep the mechanism experimental and rework
before integration; profile parser P4 and attribute remaining analysis/memory
costs before selecting a public execution API. The execution plan records the
full scopes, allocations, controls, source receipts and open release gates.

The subsequent terminal-admission correction has 18 focused Release tests on
macOS/Linux and 13 macOS ThreadSanitizer tests; the timing/RSS packet retains
its pre-correction source scope. Unknown terminal payloads fail closed to an
uncommitted serial retry; a missing-lexicon error is preserved without retaining
its oversized message in the speculative outcome.
