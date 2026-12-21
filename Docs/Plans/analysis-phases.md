# Native analysis phase attribution

**Owner decision, 21 December:** the optimization campaign is finished for 1.1.
Defer further experiments and parallel production integration. Follow the
[release decision](release-1.1-readiness.md); the packets below retain their
historical scope and do not establish shipped synchronous-path timings.

Status: phase attribution and a follow-up bounded fact-preparation experiment
completed on 19 December 2026 on `perf/parallel-lint-prototype`. Both remain
behind development flags; public defaults and performance acceptance are unchanged.
The first sections record the diagnostic packet; the follow-up below records
its separate source and measured runtime change. The [parser experiment](parser-phases.md)
retains its own BenchmarkTool comparison and source identity.
The [current-source refresh](#current-source-phase-refresh--20-december-2026)
below supersedes the initial phase attribution for choosing the next experiment;
its diagnostic timings do not replace the pinned service measurements.

## Scope and implementation

`GMSETZER_ANALYSIS_PROBE` enables an internal trace, with an explicit execution
scope in `LintAnalysisProbe`. Worker tasks inherit a checked-Sendable recorder
whose dictionary is protected by `Mutex`. Only durations and counts enter that
dictionary; facts, findings, callbacks and directive state retain their existing
owners. Concurrent explicit scopes use different recorders. No timers or trace
storage enter normal builds with this flag absent.

The trace separates structural indexing, demanded fact construction, broad fact
preparation, individual rule execution, streamed rule computation, ordered page
commit, finding validation, suppression, candidate admission, fix filtering,
final lint ordering and `DiagnosticReport` validation/ordering. The streamed
rule timer stops before every channel suspension and resumes after sending.
The broad-window wall timer includes computation, waiting and parent commit.
Ordered commit includes any serial overflow continuation or retry.

These are **inclusive, overlapping measurements**. A fact constructor can run
inside a rule interval; a sink interval contains validation and fix filtering;
the final assembly interval includes both report construction and lint ordering.
Worker totals can overlap one another and parent work. Do not add these columns
or subtract them from total wall time to invent an exclusive breakdown.
Recommended fact getters record cache misses; workspace lookup timers can also
include cache hits. Success-only boundaries such as report validation and
workspace indexing do not record a completed interval when they throw or return
early. Failure/cancellation profiling needs a separate interpretation.

`AnalysisPhaseProbe` prepares the original parser result, workspace and full
168-rule native configuration before measurement. `verify` compares complete
reports against the public serial implementation and original frozen workload;
full output export happens only in these untimed processes. `baseline` executes
without an active recorder, and `phases` enables it. Both use the same compiled
diagnostic executable. They are **not** flag-off release-acceptance binaries.
Returned-report destruction is measured separately. Parsing and setup are
outside the analysis interval; process RSS still includes them.

## Native evidence

Source receipt and raw evidence: ignored `.artifacts/analysis-phases/`, archive
SHA-256 `b6c8f99396a8560f0af1893584001322f404aa7faab383c964ab6b807b3c1425`,
309 input files based on `3a055b7` plus the diagnostic changes. The existing
PowerG5 host uses Swift 6.4.3 on CachyOS x86_64, an Intel i5-6600K with four
cores. The executable uses the system allocator, no malloc interposer and
`-enable-testing`. All four parser/lint/snapshot/analysis development flags are
enabled. Dependency pins, inputs and executable identity were checked before
and after execution. Previous sources and products were preserved.

Six separate verification processes cover nominal 100 KB / 1 MB and serial /
one / four workers. Every complete report matches both the current serial
oracle and the saved independent original report hash. The input, rule set,
10,000-finding ceiling, syntax details and complete status remain unchanged.

Thirty-six fresh measurement processes cover the same sizes and worker counts,
recorder off/on and three alternating process repetitions. Each process runs
one warm-up and five samples: 180 measured samples. Values below are medians of
the three per-process medians, in milliseconds.

| Nominal size | Execution | Recorder off | Recorder on | Observed trace overhead |
| --- | --- | ---: | ---: | ---: |
| 100 KB | Serial | 33.571 | 35.083 | 4.5% |
| 100 KB | One worker | 36.510 | 37.941 | 3.9% |
| 100 KB | Four workers | 30.300 | 31.944 | 5.4% |
| 1 MB | Serial | 353.968 | 366.385 | 3.5% |
| 1 MB | One worker | 367.090 | 385.429 | 5.0% |
| 1 MB | Four workers | 304.820 | 324.554 | 6.5% |

These totals locate costs. They do not replace the earlier pinned BenchmarkTool
result of about 377 / 322 ms for serial / four-worker 1-MB analysis. Different
allocator, instrumentation and measurement boundaries prohibit claiming a new
runtime speedup from the lower diagnostic total. One worker remains slower
than serial in this diagnostic too. Maximum observed process/descendant high
water at 1 MB is 197.63 / 241.33 / 242.48 MiB with the recorder off, and
197.67 / 246.54 / 275.69 MiB with it on, respectively. This is diagnostic RSS,
not allocation traffic or final release memory acceptance.

Selected 1-MB intervals with the recorder on:

| Inclusive interval | Serial | Four workers | Four-worker count |
| --- | ---: | ---: | ---: |
| Structural index | 12.239 | 12.267 | 1 |
| Broad shared fact preparation | — | 34.050 | 1 |
| Text metrics and sections | 29.742 | 40.404 | 1 |
| Workspace paragraph duplicates | 24.329 | 24.146 | 1 |
| Directives | 7.829 | 7.925 | 1 |
| Broad windows, including waiting and parent commit | — | 157.152 | 18 |
| Word repetition rule, including its sink work | 26.812 | 27.013 | 1 |
| Streamed continuation-break computation, excluding channel waits | — | 30.145 | 100 chunks |
| Ordered page commit, summed across rule IDs | — | 19.908 | 243 pages |
| Final lint/report assembly | 11.202 | 9.835 | 1 |
| Final report validation | 0.314 | 0.333 | 1 |
| Final report ordering | 2.412 | 1.977 | 1 |

Across all four-worker parent sink calls, validation, suppression and fix
filtering total approximately 0.448 / 0.409 / 1.259 ms respectively; candidate
admission totals 1.907 ms across 9,848 attempts. These costs are nested in the
intervals above and affected by timer/lock overhead. The 1-MB report contains
9,739 findings. Small timer totals are not precise counterfactual savings.

## Decision after phase attribution

Keep the original validation, suppression, fix filtering and report contracts.
Removing a second validation or changing a sort cannot account for the roughly
120-ms gap between the previous 322-ms measured analysis service and its 200-ms
target. Additional parser workers remain deferred for the separate six-ms
inline kernel. The bounded rule pool alone also leaves substantial serial work
and a one-worker penalty.

The next architecture experiment should address **demanded shared text facts**:
projection, derived word/sentence data and paragraph duplicate normalization.
First establish which scans and derived values can actually be shared; the
existing bounded projection cache already provides some reuse. A worker pool
around the current metric constructor alone cannot close the target: even
perfectly removing its observed 40-ms interval is insufficient.

Prototype a bounded per-block preparation pipeline only after defining original
byte provenance, opaque barriers, logical-order error/quota precedence, demand
timing and retained-memory bounds. Workers must own their mutable scratch;
parent-side commits must keep original callbacks and cancellation behavior.
Require complete original report comparisons, one/four-worker controls and a
focused paired BenchmarkTool comparison **without the analysis probe flag**.
Reject a candidate with no material whole-service gain. The phase-attribution
packet alone established no speedup for that proposed pipeline. The narrower
follow-up below measures parallel common-fact preparation and duplicate-key
construction; a shared decoded-projection pipeline remains unimplemented.

## Qualification and reproduction

The post-measurement correction moves the prototype total timer after its serial
fallback guards, avoiding a double count on small inputs or foreign grammars.
It also tests fallback/concurrent scope isolation and gates prototype-specific
tests on both required flags. Its separate source receipt is ignored
`.artifacts/analysis-phases-qualified/`, archive SHA-256
`104dc0211d7dacb935f2f664520e6cf84139d6b22350c3cf4bbfc5380a5abd50`.
The timing table above belongs to the first source; the correction is not a new
performance measurement. The native rebuild refreshes changed-input timestamps:
a same-size source move in a deterministic archive must invalidate SwiftPM's
cached compilation. The strengthened fallback assertion detects a stale module.
The final native source/product and effective JSON pin checks pass; formatting
differences in `Package.resolved` are not dependency-graph differences.

The first source passes 25 focused macOS/Linux Release tests. The corrected
source passes 25 native Linux Release tests and six new full original-report
comparisons, plus 15 focused macOS TSan tests. Checks cover complete-report
equivalence, concurrent recorder isolation, serial fallback and unchanged
cancellation-observer call counts. macOS Release also passes all 655 library/spec
tests with the four development flags, and 116 `SetzerTools` tests. The normal
flag-off Release probe builds and completes a serial 100-KB smoke run; six flag-off
DocC archives and the frozen 1,545-declaration API check pass. Protected
CommonMark/GFM expectations remain unchanged. No new Debug matrix, minimum Swift
6.2, minimum OS runtime, M2 timing or full 35-case release verdict is established.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_ANALYSIS_PROBE \
  --filter 'AnalysisPhaseProbeTests|ParserPhaseProbeTests|ParallelLintPrototypeTests|LintReportSnapshotTests'
Tools/.build/release/AnalysisPhaseProbe 1000000 verify 4 1 /tmp/new-analysis-verification
Tools/.build/release/AnalysisPhaseProbe 1000000 baseline 4 5 /tmp/new-analysis-control
Tools/.build/release/AnalysisPhaseProbe 1000000 phases 4 5 /tmp/new-analysis-profile
```


## Shared text facts experiment — 19 December 2026

The follow-up implementation is gated by `GMSETZER_TEXT_FACTS_PROTOTYPE` and
an internal `LintPrototypeOptions.textFacts` switch. Public synchronous execution
and explicit arbitrary cancellation observers continue to use the original
serial path. The default library build does not enable this experiment.

Two measured costs motivated this packet:

- Broad fact preparation previously computed all families serially. The new
  preparation reserves at most three workers from the existing global four-worker
  budget. Each task receives immutable structural/cache values and creates a
  private `RecommendedFacts` owner. One family covers lines/code/lists/quotes,
  another protected/text/prose/visible spans, and the third links/references/HTML.
  The parent installs transferred values and constructs the immutable rule seed.
  With two workers the parent computes the third family; one worker or denied
  admission uses the original synchronous preparation. The families call no host
  callbacks and throw no analysis errors. Original rule demand, metric preparation,
  ordered commits, cancellation flags and channel bounds remain in force.
- Workspace duplicate-key construction used split/join intermediates. It now
  builds the same byte key directly, preserving the original policy and quotas.

An initially implemented search in completed metric projections was removed.
The frozen profile executes `cross-file-duplicate-content` before
`forbidden-paragraph-starts`, the first consumer of full text metrics. The
ordinary bounded projection cache is therefore populated in the opposite
order: duplicate checking first, metric construction later. A lookup in completed
metrics cannot avoid this profile's repeated projection work. Keeping a helper
exercised only by an artificial reordered unit test would not advance the target.
No projection-cache capacity or new node map is added. A future text-only
workspace projection must preserve the original rejection/provenance checks,
work limits and error precedence; it is not implemented here.

Duplicate normalization also constructs its byte key in one UTF-8 pass rather
than using split/join intermediates. It collapses only ASCII space, tab, LF and
CR, trims these bytes at both ends, and excludes any paragraph with a NUL opaque
barrier. It preserves every other byte, including Unicode spelling. Projection,
paragraph, total-byte and workspace-retention quotas still apply at their
original logical positions. Projection construction and its cancellation polls
are unchanged; arbitrary observer callbacks select the unchanged serial path.

The original cancellation test could wait forever for `workers-start` when
another test suite occupied the global budget and the run completed serially.
Concurrent text-facts tests exposed that existing assumption. The test now
observes completion as well as worker start and retries admission at most five
bounded attempts; it still requires an actual worker cancellation and the
original two-second completion bound. The interrupted first test run is not
counted as a pass.

Source and measurement records stay in ignored `.artifacts/text-facts/`. The
baseline archive is `104dc0211d7dacb935f2f664520e6cf84139d6b22350c3cf4bbfc5380a5abd50`
(the source represented by `d3c47f0`, with analysis tracing compiled out). The
first 311-file candidate archive is
`fdbdc0f65eee125d8f2f9c11fa75c443d2fca48e964942fcf8860862345903d3`.
Its complete 42-process comparison and 24 original full-report matches are
retained as an intermediate experiment. After removing the ineffective lookup,
the final 311-file source is archived separately under ignored
`.artifacts/text-facts-final/`, SHA-256
`e8467c1dd7930f5f8997e3fefb208d7aa09216f804b60c4edb004d92ff601f6b`.
The final source receives its own qualification and paired timing processes;
intermediate timings are not final-source evidence.
Both native builds enable lint/snapshot/parser development flags and testing;
only the candidate enables the text-facts flag. Neither enables the analysis
probe. Source timestamps are refreshed before rebuilding, with original products
preserved separately. Full reports and frozen inventories are verified in
separate untimed processes; actual BenchmarkTool samples use one warm-up,
five-second maximum duration, 10,000-iteration maximum and 180-second process
limit. Exact source/product/pin/driver hashes accompany the raw evidence.

The final source passes 25 focused Linux Release tests and 15 macOS TSan tests,
plus two isolated text-facts TSan tests without cross-suite admission contention,
including exact reports with the option off/on at one/two/four workers and equal
arbitrary cancellation-observer call counts. Its 655 macOS Release library/spec
tests pass. The first source also passes normal flag-off macOS Debug tests
(654), 116 `SetzerTools` tests, six DocC archives and the 1,545-declaration API
check; removing the guarded lookup does not change those flag-off code paths.
Protected CommonMark/GFM expectations remain unchanged.

The final 36-process comparison uses three alternating repetitions, with one- and
four-worker analysis plus serial controls. Twelve final-source complete reports
match the original independent hashes. A separate six-process code control adds
two complete original-report matches, for 42 final comparison processes and 14
matches overall. All frozen inventories, source, products, pins and the preserved
driver remain unchanged. This is a focused
affected-case comparison, not the full 35-case release campaign. No input, rule,
syntax detail, completeness expectation, finding limit or numeric acceptance
ceiling is changed.

Final-source medians of the three process P50s, in milliseconds:

| Frozen case | Workers | Baseline | Final | Observed change |
| --- | ---: | ---: | ---: | --- |
| `native-prose.analysis.1000000` | 0 | 377.750 | 377.225 | Control variation |
| `native-prose.analysis.1000000` | 1 | 391.643 | 388.497 | 0.8% less |
| `native-prose.analysis.1000000` | 4 | 321.913 | 299.106 | 7.1% less |
| `native-prose.composed.1000000` | 4 | 418.120 | 394.002 | 5.8% less |
| `native-prose.composed.100000` | 4 | 40.731 | 38.535 | 5.4% less |
| `native-code.composed.100000` | 4 | 9.716 | 9.331 | 4.0% less |
| `markdownlint.analysis.1000000` | 4 | 103.940 | 103.416 | Control variation |

Four-worker 1-MB analysis improves by about **7.1%**, composed service by **5.8%**;
100-KB composition improves by **5.4%**. The serial and compatibility differences
are controls, not credited gains. The extra code control checks possible task
overhead near the 10-ms boundary:
9.716 / 9.331 ms with baseline/final peak high water 46.74 / 45.46 MiB. It stays
below that number only in this experimental host scope, not as a public/M2 gate
verdict. One worker remains slower than the public serial operation. No
near-twofold result or 200-ms native target is established.

Observed maximum process/descendant high water at 1 MB is 293.29 / 280.70 MiB
for baseline/final four-worker analysis, and 339.77 / 342.86 MiB for composition.
At 100 KB composition it is 83.08 / 84.13 MiB. These measured cases remain below
their memory ceilings; the small composed RSS increase is not a claim of lower
retention. Allocation traffic is recorded separately in the raw BenchmarkTool
results and must not be confused with RSS. Concurrent-request latency, minimum
Swift/OS, quiet M2 timing and the full release matrix remain unqualified here.

**Decision:** retain the bounded preparation stage as an internal integration
candidate. Do not retain the completed-metric lookup, raise cache limits or
reorder rules to create a hit. Further text projection work must address the
actual duplicate-before-metrics order. Production integration still needs the
serial/parallel selection contract and affected final-source acceptance checks.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_FACTS_PROTOTYPE \
  --filter 'TextFactsPrototypeTests|ParallelLintPrototypeTests|LintReportSnapshotTests|ParserPhaseProbeTests'
```


## Text-only duplicate projection — 20 December 2026

Status: implemented behind `GMSETZER_TEXT_PROJECTION_PROTOTYPE`; local correctness
qualification is complete on macOS ARM / Swift 6.4.2 (Darwin 27.2.0). The existing
PowerG5 host is online again and the native comparison is complete.
It establishes substantially lower allocation traffic, but no material latency
improvement; details and controls are below. The preceding 299.106 / 394.002-ms
results still belong to `2c81d2d`'s
separate source and run, not to this new projector.

`WorkspaceFacts` enables the new path only through the internal prototype option
`textProjection`. Public synchronous execution and explicit serial-control
callbacks retain the original path. `RecommendedFacts.metricDuplicateText`
continues using the original full-unit projection while its cache has fewer than
4,096 entries. Once the entry cap closes admission, it preserves cache hits and
uses a text-only projector on misses. It deliberately does not treat an exhausted
unit budget as closed admission: an empty projection could still be admitted by
the original policy. Cache warming, entry/unit limits and later metric consumers
therefore remain unchanged.

The original `MetricText.project` stays untouched as the independent oracle.
The prototype preserves its traversal, opaque/image/autolink barriers, break
spelling, append budgets and cancellation calls. Exact contiguous UTF-8 leaves
copy bytes directly. Their first scalar's bounds are checked against the previous
unit; their last scalar's bounds become the next comparison boundary. Byte
equality with valid `String` UTF-8 proves interior scalar ranges increase.
Changed spellings and non-contiguous segments retain the original scalar mapping
walk without retaining a full unit array. Invalid provenance is accumulated and
rejected only after traversal, so later cancellation or an append limit retains
its original precedence. No barrier short-circuit skips these checks.

The complete original implementation is intentionally retained rather than
silently refactored into the new path. A production integration needs a measured
benefit and a decision about sharing mapping primitives without weakening the
oracle, callbacks or error precedence. This packet does not reorder rules,
precompute future metrics, raise budgets or enlarge the cache.

The 313-file final source is archived in ignored `.artifacts/text-projection/`,
SHA-256 `09ae2e8ccff77f5a53841209dac423bec7fb4ed58a4ba89e340cb3e73bf88c8e`.
The initial five-test packet (`904c6a56`) is preserved separately; the final packet
adds a positive two-document duplicate/finding-limit fixture without changing
runtime code. Failed/interrupted checks remain in raw evidence and are not
counted as passes.

The focused tests compare exact UTF-8 output and rejection/cancellation results,
including all 1,324 specification roots and their paragraphs, Unicode spellings,
entities, invalid UTF-8, discontiguous/mid-scalar segments, opaque barriers,
cache warming/misses beyond 4,096 entries and full native 1-MB reports. The
positive workspace fixture checks related peers and finding limits after cache
closure. Final local checks pass: six projection and 25 existing focused Release
tests, six projection and 15 existing TSan tests, 655 flagged Release library/spec
tests, 654 normal flag-off Debug tests, 116 `SetzerTools` tests, six DocC archives
and the frozen 1,545-declaration API check. The projection suite runs separately
from worker-admission regression
tests, so its larger report comparisons cannot occupy the shared worker budget
while another suite waits to exercise cancellation.

A native driver is prepared in ignored `.artifacts/text-projection/job.py` and
`launch.py`. It checks the preserved `2c81d2d` products, exact toolchain, source
and effective dependency pins before changing the existing task-owned source
scratch. The completed run has six projection and 25 regression Release tests,
20 complete
original-report matches and 42 alternating measurement processes over the same
five frozen cases, with serial/one/four-worker analysis controls. Neither measured
binary enables `GMSETZER_ANALYSIS_PROBE`. The native job started only after the
existing host was brought online and all preflight checks passed. The exact
source, effective pins, original products, new products and preserved
driver pass their final identity checks. Existing release/minimum Swift/OS/M2
gates remain open.

### Native result and decision

This compares `0e43d44` (archive `09ae2e8c`) with the preserved `2c81d2d`
products (archive `e8467c1d`), on the existing four-core x86_64 PowerG5 / Swift
6.4.3. Both retain parser/lint/snapshot/text-facts flags and testing; only the
candidate enables text projection. One warm-up, five-second maximum duration,
10,000-iteration maximum and 180-second process timeout remain unchanged.
Full-output export is separate from measurement. Values are medians of the
three process P50s; RSS is the maximum observed process/descendant high water.

| Frozen case | Workers | Baseline ms | Projection ms | Baseline RSS MiB | Projection RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 376.963 | 378.798 | 135.62 | 135.71 |
| `native-prose.analysis.1000000` | 1 | 387.187 | 385.090 | 277.18 | 324.62 |
| `native-prose.analysis.1000000` | 4 | 298.844 | 295.961 | 291.33 | 292.60 |
| `native-prose.composed.1000000` | 4 | 393.740 | 391.643 | 378.12 | 337.16 |
| `native-prose.composed.100000` | 4 | 38.273 | 38.470 | 85.29 | 84.84 |
| `native-code.composed.100000` | 4 | 9.347 | 9.429 | 45.02 | 45.38 |
| `markdownlint.analysis.1000000` | 4 | 106.299 | 105.972 | 74.64 | 74.48 |

Observed time differences are small: about **1.0%** less for four-worker 1-MB
analysis and **0.5%** less for composition. Small increases occur in unchanged
100-KB/code/serial controls too. Do not present this as a material latency win,
an improved 200-ms verdict or a solution to the one-worker penalty.

Allocation traffic changes much more consistently. Across all three process
repetitions, the BenchmarkTool P50 allocation-byte values (M units) are:

| 1-MB operation | Baseline | Projection | Reduction |
| --- | ---: | ---: | ---: |
| One-worker analysis | 320 | 282 | 11.9% |
| Four-worker analysis | 328 | 290 | 11.6% |
| Four-worker composition | 445 | 407 | 8.5% |

Four-worker analysis allocation requests fall from about 1.779 million to
1.744 million. These are gross allocations, not retained storage or peak RAM.
RSS is mixed: four-worker composition falls from 378.12 to 337.16 MiB, but
one-worker analysis rises from 277.18 to 324.62 MiB and four-worker analysis is
slightly higher. All measured memory ceilings remain satisfied; no general
retention improvement is established. Raw source, environment, samples,
inventories, complete outputs and identity checks are preserved under ignored
`.artifacts/text-projection/` with a SHA-256 manifest.

**Decision:** retain the path behind its experimental flag as a measured
allocation-traffic candidate. Do not integrate it on a latency claim or make a
standalone time-optimization PR from these sub-percent service differences.
The next substantial latency work must target computation/critical-path costs
in metric derivation and rule execution, rather than assuming fewer allocation
bytes will close the service gap. Public defaults, the 200-ms targets and the
remaining qualification gates are unchanged.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_PROJECTION_PROTOTYPE \
  --filter TextProjectionPrototypeTests
```

## Bounded metric derivation — 20 December 2026

`GMSETZER_METRIC_FACTS_PROTOTYPE` adds a separate experimental stage to broad
rule-window preparation. The original synchronous `MetricFacts` constructor is
unchanged and remains the oracle. The parent still traverses roots in source
order, owns the mutable projection cache, performs the original cancellation
polls and enforces the original 100,000-root / 1,000,000-byte limits. Only pure
`MetricText` derivation (words, characters and sentences) crosses task boundaries.
It consumes immutable projections; workers neither mutate facts nor call an
observer. Sections and prefix word counts are assembled in original order.

At least 1,024 paragraph/heading/table-cell roots and more than one requested
worker are required. The stage reserves at most three workers from the existing
global budget. Denied admission, smaller inputs, one worker or a disabled option
use the original constructor. Each submitted batch contains at most 256 roots;
at most the reserved number of submitted batches plus one producer batch are
open. Completed blocks form the final output, with original projection limits
bounding accepted text. This bounds intermediate jobs, not total process RSS.
On error, the parent signals private worker cancellation and joins the group
before releasing admission. Partial worker results never become cached success;
the parent's original failure is cached. Workers do not independently truncate
successful output when task cancellation arrives after the last original poll.

This changes only metric seeding for the prototype's broad windows. Narrow
rule-only execution, public synchronous calls and explicit serial controls
retain the original path. It neither reorders rules nor shares mutable caches,
raises budgets or changes public API/defaults.

The 315-file source archive in ignored `.artifacts/metric-facts/` has SHA-256
`68da82940fc008e46598a123be2c06559a547a105d6d9c60738b11b7ae083849`.
Its six new tests compare exact UTF-8/scalar provenance, lexical values, sections
and word-prefix queries across one/two/four workers and batch boundaries. They
also compare cancellation poll order, cached failures, decoded/root limits,
producer cancellation, small-input fallback and full 1-MB native reports with
the stage enabled/disabled. They run separately from other suites that require
exclusive access to the shared worker budget.

On macOS ARM / Swift 6.4.2 (Darwin 27.2.0), all 37 focused Release tests pass
(six metric, six projection and 25 existing regressions), as do 27 TSan tests
(six metric, six projection and 15 existing concurrency tests). Flagged Release
library/spec tests pass 655, normal flag-off Debug tests 654, `SetzerTools` 116,
all six DocC archives and the frozen 1,545-declaration API check. The protected
652 CommonMark and 672 GFM IDs remain unchanged. An initial compile error
(throwing group body with a nonthrowing group) was corrected before the archived
source; a sandbox-only compiler-cache access failure is preserved separately
from the passing TSan rerun. Raw logs are not committed.

The paired native job compares the preserved `0e43d44` projection products
(archive `09ae2e8c`) with this stage added. It retains the same native host,
Swift 6.4.3, effective pins, original driver, five frozen cases and benchmark
limits from the preceding comparison. Both measured variants have testing and
the parser/lint/snapshot/text-facts/text-projection flags; only the candidate
adds the metric flag. Neither enables the analysis recorder. Original report
export runs outside timing. No full-matrix, M2 or minimum-Swift qualification is
implied by these focused checks.

### Native result and decision

The completed run has 37 focused Linux Release tests, 20 independent original
full-report matches and 42 alternating measurement processes (three repetitions
over five frozen cases). Final source, original/new products, effective pins,
frozen inventories and preserved driver identities all pass. Values below are
medians of three process P50s; RSS is the maximum observed process/descendant
high water. The preserved baseline is measured again in this run, rather than
substituting preceding-session results.

| Frozen case | Workers | Baseline ms | Metric stage ms | Baseline RSS MiB | Metric stage RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 378.012 | 377.225 | 135.41 | 135.46 |
| `native-prose.analysis.1000000` | 1 | 387.449 | 384.565 | 319.66 | 302.60 |
| `native-prose.analysis.1000000` | 4 | 295.698 | 286.261 | 288.39 | 287.32 |
| `native-prose.composed.1000000` | 4 | 394.527 | 381.420 | 343.63 | 351.42 |
| `native-prose.composed.100000` | 4 | 38.339 | 37.323 | 86.54 | 83.71 |
| `native-code.composed.100000` | 4 | 9.429 | 9.462 | 45.48 | 45.21 |
| `markdownlint.analysis.1000000` | 4 | 105.906 | 103.547 | 74.54 | 74.50 |

Observed four-worker 1-MB analysis/composition times decrease about **3.2% /
3.3%**; 100-KB prose composition decreases 2.7%. All three native 1-MB candidate
P50s are below their baseline ranges (analysis 284.951–287.048 versus
294.650–296.485 ms; composition 380.633–382.468 versus 392.167–394.527 ms).
These are modest service changes. Unchanged controls also vary: serial analysis
by −0.2%, one-worker by −0.7%, compatibility by −2.2%, and code by +0.4%.
Consequently, do not attribute every observed millisecond exclusively to worker
derivation or call this an isolated constructor speedup.

Gross allocation bytes rise from about **290 to 295 MB** for four-worker 1-MB
analysis and **407 to 412 MB** for composition. Corresponding request P50s rise
from about 1.744 to 1.745 million and 2.038 to 2.039 million. The extra batches
and ordered assembly trade allocation traffic for some overlap. Peak composed
RSS rises about 7.79 MiB; other measured peaks are lower or effectively stable.
All measured 512-MiB / 256-MiB ceilings remain satisfied. This is neither a
retention reduction nor an absolute memory guarantee for arbitrary workloads.

**Decision:** retain the bounded stage behind its experimental flag as a modest
integration candidate, with the original constructor and disable option intact.
Do not open another standalone latency PR on this result. Analysis still needs
about 86 ms and composition about 181 ms removed to reach 200 ms on this host;
public synchronous execution and release acceptance remain unqualified. The
next investigation should attribute the remaining broad-rule/window critical
path, especially word repetition, continuation streaming and ordered emission,
before adding more worker stages. Parser workers and removal of final safety
checks remain unsupported by the existing measurements.

Full raw results and reports are preserved under ignored `.artifacts/metric-facts/`
and the persistent native task directory, with a SHA-256 manifest. The ordinary
Debug, focused Release and TSan checks above do not establish the minimum
Swift 6.2/OS matrix, quiet M2 verdict, concurrent-request latency, native two-worker
timings or the full 35-case release verdict. Those gates remain open.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_PROJECTION_PROTOTYPE \
  -Xswiftc -DGMSETZER_METRIC_FACTS_PROTOTYPE \
  --filter MetricFactsPrototypeTests
```

## Shared rule scheduling experiment — 20 December 2026

The next candidate addresses possible idle time inside the existing broad-rule
windows. Strided ownership makes a worker keep its assigned subsequence even
when other workers have finished their own subsequences. A shared ascending
queue could let those workers claim remaining jobs earlier. This is a scheduling
hypothesis, not a measured explanation of the entire remaining latency gap.

The archived candidate adds `GMSETZER_RULE_SCHEDULING_PROTOTYPE` and an internal
`dynamicScheduling` switch. A private standard-library `Mutex` protects only
the next job index. The same bounded worker tasks still own private `LintWalk`
caches and execute the original rule/stream kernels. Every job is claimed once
in ascending index order; the parent consumes channels in original logical
order. The earliest unfinished job is therefore either already assigned or next
to be assigned. Backpressure from a later job cannot prevent an earlier,
unassigned job from reaching a worker. Cancellation closes all channels before
joining the group, as before.

The existing four-worker global reservation, sixteen-job window cap, one queued
and one producer-owned page per job, 256-candidate / 64-KiB logical page limits,
serial overflow/oversized-item continuation and parent-owned finding/directive
quotas are unchanged. There is no task per rule, larger window or new rule order.
The disable switch retains the strided assignment for direct comparisons.
Public synchronous execution and explicit serial controls are unchanged.

The 316-file candidate archive in ignored `.artifacts/rule-scheduling/` has
SHA-256 `5986f35817830ff62787f918c495ce94447c04d0224b4b8ec734095014b6fd26`.
Two focused tests compare full 1-MB native reports with both schedulers at
one/two/four workers and exercise sixteen mixed paged/nonpaged jobs with tiny
page budgets. They check that each logical job terminates exactly once, pages
remain ordered and the global reservation is restored. The existing suites
also cover early commit failure, backpressured cancellation, suppression,
oversized items/messages, finding limits and serial fallback. Large suites run
in separate processes to avoid competing for the admission needed by those
tests.

The candidate passes 39 focused Release tests on macOS ARM / Swift 6.4.2 and
Linux x86_64 / Swift 6.4.3, plus 29 macOS TSan tests (two scheduling, six metric,
six projection and fifteen existing concurrency tests). Local flagged Release
library/spec tests pass 655, normal flag-off Debug tests 654, repository-tool
tests 116, all six DocC archives and the frozen 1,545-declaration API check.
The protected 652 CommonMark and 672 GFM IDs are unchanged. These checks cover
correctness in the tested scopes, not a performance or minimum-Swift verdict.

The native job preserves and remeasures the `95304e8` metric-stage products
(archive `68da8294`) as its baseline. Both variants keep testing and the preceding
six experiment flags; only the candidate adds rule scheduling. Neither enables
the analysis recorder. It uses the same original driver, effective dependency
pins, five frozen cases, serial/one/four-worker analysis controls and limits as
the preceding job. Output export is separate from measurement.

### Native result and decision

The completed run has 20 full original-report matches and 42 alternating
measurement processes, with passing final source, product, driver, dependency
pin and frozen-inventory checks. The baseline is remeasured in this run. Values
are medians of three process P50s; RSS is the maximum observed process/descendant
high water.

| Frozen case | Workers | Strided ms | Shared queue ms | Strided RSS MiB | Shared queue RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 377.225 | 379.322 | 135.66 | 135.51 |
| `native-prose.analysis.1000000` | 1 | 384.303 | 386.400 | 332.26 | 324.27 |
| `native-prose.analysis.1000000` | 4 | 286.786 | 271.057 | 278.65 | 283.47 |
| `native-prose.composed.1000000` | 4 | 383.779 | 368.050 | 353.39 | 380.21 |
| `native-prose.composed.100000` | 4 | 37.487 | 36.241 | 84.56 | 84.64 |
| `native-code.composed.100000` | 4 | 9.437 | 9.118 | 45.83 | 45.29 |
| `markdownlint.analysis.1000000` | 4 | 106.299 | 107.020 | 75.14 | 74.62 |

Observed four-worker 1-MB analysis/composition times decrease **5.5% / 4.1%**;
100-KB prose/code composition decreases about 3.3% / 3.4%. All three 1-MB
candidate P50s are below the respective baseline ranges: analysis
270.795–272.630 versus 285.999–287.310 ms, composition 368.050 versus
382.468–384.303 ms. Equal reported composed P50s do not imply identical
individual samples. Unchanged serial/compatibility
controls rise about 0.6% / 0.7%; one worker rises about 0.5%. These are service
measurements, not isolated queue/CPU timings or a proof that every saved
millisecond was waiting on strided ownership.

Gross allocation traffic is effectively unchanged at the reported precision:
about 295 MB / 1.745 million requests for four-worker 1-MB analysis and 412 MB /
2.040 million requests for composition. Peak RSS nevertheless rises by about
4.82 MiB for analysis and **26.82 MiB** for composition. Changed overlap and
lifetime are a memory tradeoff; fewer retained bytes are not established. All
measured 512-MiB / 256-MiB ceilings remain satisfied, without a general memory
guarantee.

**Decision:** retain the shared queue behind its separate experimental flag and
keep strided scheduling selectable. This is a repeatable, bounded improvement
within the ongoing integration branch, not another standalone optimization PR
or production/default change. Analysis/composition still need about **71 / 168
ms** removed to reach 200 ms on this host. Further queue/window tuning has no
measured promise of closing that gap. Next target the actual work in expensive
rules, especially word repetition and continuation-break generation, preserving
their budgets and ordered emission rather than enlarging speculative windows.

Raw source, complete reports, samples and identity checks are preserved under
ignored `.artifacts/rule-scheduling/` and the persistent native task directory,
with a SHA-256 manifest. Quiet M2, minimum Swift 6.2/OS, concurrent-request
latency, native two-worker timing and the full 35-case release verdict remain
open. The frozen inputs, numeric targets, public APIs and specification baselines
are unchanged.

## Prepared stream messages experiment — 20 December 2026

The next candidate addresses repeated message construction inside the existing
continuation/hard-break/flavor streams. It does not change word repetition yet.
`GMSETZER_PREPARED_MESSAGES_PROTOTYPE` and an internal `preparedMessages` switch
enable one immutable message bundle per streamed rule job. It contains the
default finding message only when the original renderer accepts empty arguments,
plus the fixed correction title and review reason. Every fresh page sink reuses
this same job-local bundle; there is no global cache or mutable shared state.

The original `RecommendedRule.emit` remains intact as the oracle. Its prototype
branch requires the bundle's rule ID to match. Parameterized or extra arguments
use the original renderer and preserve the complete argument dictionary;
explicit finding-message overrides still win. Every source range, expected and
replacement byte, additional edit, related location, fix safety/consent,
`SuggestedFix`, `DocumentDiagnostic` and sink admission remains per finding.
The candidate does not remove any validation or cancellation poll. Logical page
budgets charge complete message payloads on every candidate even when String
storage is shared. Serial overflow retry and oversized-item continuation use
the original parent sink without a prepared bundle.

Only the three existing streams enable the bundle. Other worker rules, narrow
paragraph execution, public synchronous calls and explicit serial controls
retain the original emission path. Existing worker/window/page bounds and all
finding/directive/work budgets remain unchanged. The separate prototype emitter
intentionally preserves an independent oracle; any later integration must assess
how to share construction primitives without weakening that comparison.

The 318-file candidate archive in ignored `.artifacts/prepared-messages/` has
SHA-256 `59d6eb0455db533e01223b5bfd7f392b5041f2ac98e83b20450cd429b26e0edd`.
Four focused tests compare exact UTF-8 message/fix bytes for invariant,
parameterized, overridden and mismatched bundles; validate unchanged logical
page charges and rejection of invalid locations; exercise suppression, finding
limits, zero/tiny pages and all fix-offer policies; and compare complete 1-MB
native reports with preparation enabled/disabled at one/two/four workers.

The candidate passes 43 focused Release tests on macOS ARM / Swift 6.4.2 and
Linux x86_64 / Swift 6.4.3, plus 33 macOS TSan tests (four prepared-message, two
scheduling, six metric, six projection and fifteen existing concurrency tests).
Local flagged Release library/spec tests pass 655, normal flag-off Debug tests
654, repository-tool tests 116, all six DocC archives and the frozen
1,545-declaration API check. The protected 652 CommonMark and 672 GFM IDs remain
unchanged. Large concurrency suites execute separately to avoid contention for
the worker admission that their cancellation tests need.

The native job preserves and remeasures the `dfeb7db` shared-queue products
(archive `5986f358`) as baseline. Both variants retain testing and the preceding
seven experiment flags; only the candidate adds prepared messages. Neither
enables the analysis recorder. The original driver, effective pins, five frozen
cases, serial/one/four-worker analysis controls and benchmark limits match the
preceding job. Original output export remains outside measurement.

### Native result and decision

The completed run has 20 original full-report matches and 42 alternating
measurement processes. Final source, original/new products, driver, dependency
pins and frozen inventories pass their identity checks. The baseline is
remeasured in this run. Values are medians of three process P50s; RSS is the
maximum observed process/descendant high water.

| Frozen case | Workers | Baseline ms | Prepared ms | Baseline RSS MiB | Prepared RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 376.701 | 375.128 | 135.36 | 135.28 |
| `native-prose.analysis.1000000` | 1 | 384.827 | 367.264 | 339.42 | 322.88 |
| `native-prose.analysis.1000000` | 4 | 271.581 | 257.425 | 290.40 | 288.80 |
| `native-prose.composed.1000000` | 4 | 368.050 | 353.894 | 351.48 | 348.35 |
| `native-prose.composed.100000` | 4 | 36.307 | 35.193 | 85.67 | 84.16 |
| `native-code.composed.100000` | 4 | 9.077 | 8.970 | 45.78 | 44.98 |
| `markdownlint.analysis.1000000` | 4 | 104.399 | 106.430 | 74.04 | 74.79 |

Observed four-worker 1-MB analysis/composition times decrease **5.2% / 3.8%**;
100-KB prose/code composition decreases about 3.1% / 1.2%. Native 1-MB candidate
P50 ranges remain below baseline across all three repetitions: analysis
256.246–258.736 versus 270.008–272.368 ms, composition 351.535–353.894 versus
366.739–368.574 ms. One-worker analysis decreases about 4.6%, but still has much
higher peak RSS than serial; this is not a general worker-selection verdict.
Serial median time decreases about 0.4%, with a wide candidate range of
373.555–382.992 ms. Compatibility increases about 1.9%.

The reported P50 gross allocation bytes/requests for four-worker 1-MB analysis
fall from about **295 to 288 MB / 1.745 to 1.659 million**; composition from
**412 to 405 MB / 2.040 to 1.954 million**. All three repetitions agree at that
reporting precision. Allocation traffic is not retained storage. Measured native
1-MB peaks are slightly lower, while compatibility is slightly higher; all
measured 512-MiB / 256-MiB ceilings remain satisfied without a general memory
guarantee.

**Attribution limit:** even serial execution, where the prepared bundle is
inactive and the original emitter runs, changes allocation traffic from about
312 to 308 MB / 1.675 to 1.634 million requests. Compatibility requests change
from 419,000 to 414,000 too. The added conditional path and sink layout can
change generated code; this comparison does not isolate those effects from
message sharing. Do not assign all observed savings to the cache. An enabled/
disabled performance comparison within the same binary is still needed before
making that causal claim or integrating this mechanism. Current enabled/
disabled tests establish output equivalence, not isolated performance benefit.

**Decision:** retain the bounded candidate behind its experimental flag, with
the original emitter and disable option intact. The paired whole-service gain
is repeatable, but source-level attribution remains open. Do not make a public
default change or standalone optimization PR from this packet. Next isolate
the message switch in one binary, then investigate the still-unchanged word
repetition work. Analysis/composition still need about **57 / 154 ms** removed
to reach 200 ms on this host. Quiet M2, minimum Swift 6.2/OS, concurrent-request
latency, native two-worker timing and the full 35-case release verdict remain
open. No frozen inputs, targets, APIs or specification baselines changed.

Raw source, complete reports, samples and identity checks remain under ignored
`.artifacts/prepared-messages/` and the persistent native task directory, with a
SHA-256 manifest. Original parser/rule/safety work has not been removed to meet
the numeric goals.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_PROJECTION_PROTOTYPE \
  -Xswiftc -DGMSETZER_METRIC_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_RULE_SCHEDULING_PROTOTYPE \
  -Xswiftc -DGMSETZER_PREPARED_MESSAGES_PROTOTYPE \
  --filter PreparedMessagesPrototypeTests
```

## Same-binary message ablation — 20 December 2026

The follow-up closes the message-switch attribution question for the measured
scope. Library sources, root manifest and library/spec fixtures are byte-identical
to `168dd8b`. Only development tools change. `ReleaseLintWorkload.make` accepts
an optional prepared-message override; `ParallelLintBenchmarks` and
`ParallelLintProbe` read `GMSETZER_PROTOTYPE_PREPARED_MESSAGES=0|1` before running
operations. Absence preserves the existing default. Invalid values, missing
build support and unsupported case families fail rather than silently ignoring
the request. The frozen inventory is unchanged; requested controls have separate
receipts. Probe traces verify the resolved option. Timed runs pass no trace.

One copied executable and interposer serve both settings without rebuilding.
Each measurement receipt records the selected control, workers and exact product/
driver hashes. Final source/product/pin/driver checks pass. The original driver,
five frozen cases, warm-up, sample limits and timeout remain unchanged, with all
eight prototype flags and no analysis recorder. Serial execution and compatibility
are negative controls. Original reports are exported outside timing.

The 319-file archive in ignored `.artifacts/message-ablation/` has SHA-256
`4e35aff5b53d2afbb17884b14f2d0db6cf2463ef90d437bf561abad92eeb1e33`.
Local tool tests pass four each in flagged Release/Debug and three in normal
Debug; repository-tool tests pass 116, six DocC archives and the frozen
1,545-declaration API check pass. The unchanged library retains `168dd8b`'s
qualification; no new library/TSan run is claimed. Native Linux Release passes
47 focused tests. Forty-five original full-report hashes match (five cases,
off/on at zero/one/two/four workers plus default at four). All 48 alternating
measurement processes have verified control receipts and identical measured
products. Values below are medians of three process P50s; RSS is the maximum
observed process/descendant high water.

| Frozen case | Workers | Off ms | On ms | Off RSS MiB | On RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 375.652 | 376.701 | 135.06 | 133.83 |
| `native-prose.analysis.1000000` | 1 | 382.206 | 370.409 | 323.21 | 323.98 |
| `native-prose.analysis.1000000` | 2 | 287.572 | 277.610 | 273.26 | 265.11 |
| `native-prose.analysis.1000000` | 4 | 271.057 | 258.081 | 284.73 | 286.68 |
| `native-prose.composed.1000000` | 4 | 367.002 | 354.157 | 362.59 | 363.75 |
| `native-prose.composed.100000` | 4 | 36.471 | 35.127 | 83.64 | 83.62 |
| `native-code.composed.100000` | 4 | 9.232 | 9.060 | 44.49 | 45.22 |
| `markdownlint.analysis.1000000` | 4 | 106.299 | 106.103 | 74.07 | 74.95 |

The isolated switch reduces four-worker 1-MB analysis/composition time about
**4.8% / 3.5%**, with separated off/on P50 ranges in all three repetitions.
Two-worker analysis improves about 3.5%, one worker 3.1%, and 100-KB prose/code
composition about 3.7% / 1.9%. Serial/compatibility median variation is about
+0.3% / −0.2%. The first off/one-worker P50 is 397.148 ms; it remains in the raw
data and summary rather than being discarded.

P50 gross allocation traffic falls about **292 to 288 MB / 1.704 to 1.659 million
requests** for four-worker analysis and **409 to 405 MB / 1.998 to 1.954 million**
for composition. Serial controls agree at 308 MB / 1.634 million requests;
compatibility at 74 MB / 414,000. Message sharing therefore explains a repeatable
service benefit and some allocation savings, but not all of the earlier
cross-binary allocation change. Do not equate that earlier whole-candidate gain
with this isolated switch result. Peak memory is mixed, with slightly higher
four-worker native peaks; all measured 512-MiB / 256-MiB ceilings remain satisfied.
Neither allocation traffic nor these peaks establish general retention behavior.

**Decision:** retain the experimental message preparation. Its measured benefit
survives the same-binary comparison. Next address the unchanged word-repetition
kernel; no public selection/default or release verdict changes. Two-worker
timing is now covered for these selected cases, not the full matrix. Quiet M2,
minimum Swift 6.2/OS, concurrent-request latency and the full 35-case release
verdict remain open. Raw logs, reports, receipts and the SHA-256 manifest stay
outside Git. An early local extraction before transfer completion was replaced
by extraction of the complete archive and verification of all 45 original hashes.

For builds containing both lint/prepared-message flags, pass
`GMSETZER_PROTOTYPE_PREPARED_MESSAGES=0` or `1` to the benchmark or probe.
`GMSETZER_PROTOTYPE_RECEIPT` optionally names the benchmark control-receipt file;
the probe always writes `prototype-controls.json` separately from its frozen
inventory. With the full preceding flag set built, a correctness-only comparison
can be reproduced in two new output directories:

```sh
GMSETZER_PROTOTYPE_PREPARED_MESSAGES=0 Tools/.build/release/ParallelLintProbe native-prose.analysis.1000000 4 .artifacts/probe-messages-off
GMSETZER_PROTOTYPE_PREPARED_MESSAGES=1 Tools/.build/release/ParallelLintProbe native-prose.analysis.1000000 4 .artifacts/probe-messages-on
```

## Bounded word-repetition counters — 20 December 2026

`GMSETZER_WORD_REPETITION_PROTOTYPE` adds a separately selectable kernel for
native word repetition in broad windows. The original `paragraphMetrics` kernel
remains the oracle; public synchronous execution, explicit serial controls,
narrow paragraph execution and uncommitted serial overflow retry retain it.
The new entry preserves the original foreign-grammar prerequisite and demands
metrics before validating ignore patterns, in the same order as the dispatcher.

The private per-rule cache retains raw UTF-8 spelling equality and the existing
256-entry / 16,384-folded-scalar / 4,096-byte-per-spelling admission bounds. It
memoizes eligible word classification and interns admitted, nonignored scalar
folds into at most 256 numeric IDs. Scalar buffers are shared through immutable
COW values. Per-ID counters use paragraph generations rather than allocating a
fresh dictionary for common words in every paragraph. Unknown/unadmitted folds
use the original scalar-key counting model. If an uncached spelling occurs
before a later admitted spelling with the same fold, its count and first range
move into the ID counter; long Kelvin-sign / ASCII-k spellings exercise this case.
IDs and counters are additional bounded metadata, not a raised projection quota.

Every paragraph/word budget step and cancellation poll stays in its original
position. Ignore matching, grapheme minimum length, scalar lowercasing,
paragraph-local counts, original word spelling in messages and related first
occurrences remain unchanged. No tasks, larger windows or shared mutable caches
are introduced. Cache hits may skip pure repeated classification, never a poll.

The development tools add strict `GMSETZER_PROTOTYPE_WORD_REPETITION=0|1`
selection and a separate receipt field. The native job uses one measured
executable/interposer for off/on, with message preparation explicitly on in
both variants. Serial and compatibility remain negative controls; default
selection is checked separately. Neither timed mode enables the analysis recorder.

The 321-file candidate archive in ignored `.artifacts/word-repetition/` has
SHA-256 `c1089f337256f3705c6bcf1dfd021bf4e03f4b91873e6f23884cc40c44f3e4bb`.
Five focused tests compare Unicode/ignore behavior, cache closure, paragraph
generations and late interning with original first ranges; verify cancellation
poll order, finding prefixes, the 257-pattern rejection and the actual original
two-million-step failure; check tool routing; and compare complete 1-MB native
reports at one/two/four workers with the kernel enabled/disabled.

Final local checks pass 52 focused Release tests, 38 TSan tests, 655 flagged
Release and 654 normal Debug library/spec tests, three normal development-tool
control tests, 116 repository-tool tests, six DocC archives and the frozen
1,545-declaration API check on macOS ARM / Swift 6.4.2. The protected 652
CommonMark and 672 GFM IDs remain unchanged. The final explicit limit assertions
also pass after their initial oracle-only comparison was strengthened.

### Native result and decision

Native Linux x86_64 / Swift 6.4.3 passes all 52 focused Release tests. The
same-binary off/on comparison has 45 original full-report matches, 48 alternating
measurement processes and verified requested/resolved controls. The message
switch is fixed on. Source, both measured products, preserved earlier products,
driver, effective pins and frozen inventories pass final checks. Nine prototype
flags are enabled; the analysis recorder is absent. Limits and the five cases
match the message ablation. Values below are medians of three process P50s; RSS
is maximum observed process/descendant high water.

| Frozen case | Workers | Original kernel ms | ID kernel ms | Original RSS MiB | ID RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| `native-prose.analysis.1000000` | 0 | 374.866 | 375.652 | 135.05 | 135.51 |
| `native-prose.analysis.1000000` | 1 | 370.409 | 356.254 | 330.18 | 327.34 |
| `native-prose.analysis.1000000` | 2 | 277.873 | 261.489 | 269.84 | 270.34 |
| `native-prose.analysis.1000000` | 4 | 257.294 | 242.745 | 286.31 | 282.56 |
| `native-prose.composed.1000000` | 4 | 353.894 | 337.904 | 357.83 | 374.36 |
| `native-prose.composed.100000` | 4 | 35.193 | 33.686 | 84.03 | 85.32 |
| `native-code.composed.100000` | 4 | 8.954 | 8.700 | 45.55 | 44.98 |
| `markdownlint.analysis.1000000` | 4 | 104.661 | 105.972 | 74.50 | 74.77 |

The isolated kernel switch reduces four-worker 1-MB analysis/composition times
about **5.7% / 4.5%**. All three native candidate P50s are below the original
ranges: analysis 242.221–243.794 versus 256.639–257.556 ms; composition
337.379–340.525 versus 353.370–354.681 ms. Two-worker analysis improves about
5.9%, one worker 3.8%, and 100-KB prose/code composition about 4.3% / 2.8%.
Serial/compatibility median variation is about +0.2% / +1.3%; neither activates
this kernel. This is a whole-service switch comparison, not an isolated timing
of the old 27-ms word-repetition diagnostic interval.

Reported four-worker P50 gross allocation traffic falls about **288 to 279 MB /
1.659 to 1.627 million requests** for 1-MB analysis and **405 to 396 MB / 1.954 to
1.922 million** for composition. The serial/compatibility allocation controls
agree at reported precision. Peak RAM is mixed: composed high water rises about
16.53 MiB, analysis falls about 3.75 MiB. All measured 512-MiB / 256-MiB ceilings
remain satisfied. Gross allocations and RSS do not establish lower retention.

**Decision:** retain the bounded ID kernel behind its experimental flag, with
the original implementation and disable switch intact. In this same binary,
the complete experimental four-worker analysis pipeline is about **35.4% less
wall time** than its public serial control (242.745 versus 375.652 ms); that
combined comparison is not the isolated word-kernel gain and does not apply to
composition. No percentages from separate packets are added. Analysis/composition
still need about **43 / 138 ms** removed to reach 200 ms on this host. Next
refresh phase attribution on the current source before choosing another
architecture change. Public integration/defaults, quiet M2, minimum Swift 6.2/OS,
concurrent-request latency and the full 35-case release verdict remain open.

Raw source, complete reports, samples and control/product receipts are preserved
under ignored `.artifacts/word-repetition/` and the persistent native task
directory with a SHA-256 manifest. `GMSETZER_PROTOTYPE_WORD_REPETITION=0|1`
selects the tool override, requiring the word/lint build flags. An absent value
keeps the existing prototype default; unavailable/unsupported controls fail.
The frozen inventories, budgets, rule IDs and public API are unchanged.

```sh
swift test --package-path Tools -c release \
  -Xswiftc -DGMSETZER_PARSER_PROBE \
  -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_TEXT_PROJECTION_PROTOTYPE \
  -Xswiftc -DGMSETZER_METRIC_FACTS_PROTOTYPE \
  -Xswiftc -DGMSETZER_RULE_SCHEDULING_PROTOTYPE \
  -Xswiftc -DGMSETZER_PREPARED_MESSAGES_PROTOTYPE \
  -Xswiftc -DGMSETZER_WORD_REPETITION_PROTOTYPE \
  --filter WordRepetitionPrototypeTests
```

## Current-source phase refresh — 20 December 2026

This refresh profiles the complete `542fd7f` experimental pipeline, including
shared scheduling, prepared messages and word-ID counters. It is attribution,
not another runtime optimization. The source archive has 321 inputs, SHA-256
`5f9e1fbefa1394078973f7874f05f7e8ee3430bb1230d8d57e108cdb0cc1f060`,
under ignored `.artifacts/current-phases/`. Normal service behavior and all
frozen inputs/targets remain unchanged.

`GMSETZER_ANALYSIS_PROBE` now records the metric constructor used by the parallel
preparation stage. Cached success/failure returns do not start a timer; synchronous
fallback uses its existing timer, preventing double counts. Named windows and
zero-duration membership counters identify each bounded rule group. Producer
wall envelopes and channel send/receive spans separate computation from
backpressure. Channel spans start inside the actor and exclude initial actor-
ingress scheduling. They can overlap other work and are not additive savings.
The recorder still holds only identifiers, counts and durations.

`AnalysisPhaseProbe` adds optional `analysis|composed` scope and two-worker
selection while retaining old five-argument calls. Composition times parsing,
source index, document index, outline and analysis, retaining the complete
returned payload until explicit destruction. Both modes use coarse envelope
timers; only `phases` enables nested recording. Full report/document encoders run
only in separate verification processes. Analysis samples retain the old
`returnedReportDestructionMs` alias; the general field is now
`returnedOutputDestructionMs`.

Local checks pass 56 focused Release tests, 42 TSan tests, 655 flagged Release
and 654 normal Debug library/spec tests, three normal tool control tests, 116
repository-tool tests, six DocC archives and the frozen 1,545-declaration API
check on macOS ARM / Swift 6.4.2. CLI smoke tests cover old arguments, both
scopes, flag-off serial operation and independent original hashes. Native Linux
x86_64 / Swift 6.4.3 passes all 56 focused Release tests, 17 original full-report
matches and eight full document matches. Source/product/pin/driver identities
pass final checks; prior BenchmarkTool products remain unchanged.

The native job runs 96 separate diagnostic processes: two sizes, two scopes,
zero/one/two/four workers, recorder absent/present, three alternating repetitions,
one warm-up and five retained samples each (480 samples). All ten build flags
include the analysis recorder; there is no malloc interposer or `LD_PRELOAD`.
These are system-allocator, testing-enabled **until-return** timings; returned
payload destruction is separate. They do not replace the recorder-free,
interposer-based 242.745 / 337.904-ms service comparison from the word packet.

### Envelope and observer cost

Values are medians of 15 samples per row, in milliseconds.

| Scope, nominal bytes | Workers | Recorder absent | Recorder present | Absent/present destruction |
| --- | ---: | ---: | ---: | ---: |
| Analysis, 1 MB | 0 | 349.977 | 360.043 | 3.177 / 3.194 |
| Analysis, 1 MB | 1 | 335.016 | 348.245 | 2.230 / 2.241 |
| Analysis, 1 MB | 2 | 245.080 | 256.972 | 2.277 / 2.304 |
| Analysis, 1 MB | 4 | 232.123 | 242.758 | 2.328 / 2.329 |
| Composed, 1 MB | 0 | 438.351 | 446.235 | 5.179 / 5.179 |
| Composed, 1 MB | 1 | 424.151 | 439.445 | 4.564 / 4.565 |
| Composed, 1 MB | 2 | 334.489 | 349.539 | 4.514 / 4.519 |
| Composed, 1 MB | 4 | 314.944 | 331.330 | 4.584 / 4.559 |
| Analysis, 100 KB | 4 | 24.277 | 26.710 | — |
| Composed, 100 KB | 4 | 33.055 | 34.910 | — |

At 1 MB, four-worker recorder overhead is about 4.6% for analysis and 5.2% for
composition. It varies by scope/worker count; do not subtract a universal
percentage from individual intervals. Recorder-off four-worker composition has
about 85.99 ms parsing, 0.79 ms source indexing, 1.32 ms document indexing,
0.93 ms outline and 226.06 ms analysis. Independently summarized medians need
not sum exactly to the until-return median. Index/outline work cannot account
for the remaining composed target gap. This refresh does not establish a new
parser-kernel concurrency opportunity.

### Current analysis critical path

Selected recorder-on, four-worker 1-MB intervals are inclusive elapsed time:

| Interval | Analysis ms | Composed analysis ms |
| --- | ---: | ---: |
| Structural index | 12.367 | 12.200 |
| Parallel common-fact preparation | 15.866 | 15.905 |
| Metrics, including projection/derivation/sections | 23.412 | 23.952 |
| Workspace paragraph duplicates | 17.855 | 17.605 |
| Directives | 7.998 | 7.898 |
| All broad windows | 116.498 | 116.459 |
| Word repetition computation | 12.030 | 11.944 |
| Active continuation-break computation | 19.053 | 19.227 |
| Final assembly | 9.224 | 8.813 |
| Final report validation | 0.239 | 0.243 |

Intervals overlap/nest and must not be added. In the analysis trace, 130 producer
jobs occupy 18 bounded windows; 243 sends match 243 receives. Parent receive
spans sum to about 91 ms per sample and ordered commits about 20 ms; producer
send spans sum to about 3 ms, with overlap across producers. Large receive spans
include waiting for actual rule computation, not just queue overhead. Increasing
page capacity or removing validation is not supported by this evidence.

The longest window, starting at `indentation-character`, has 16 jobs and about
22.616 ms wall time. Its continuation producer spans 22.310 ms, with 19.053 ms
active computation, 15.691 ms overlapping parent commit and 2.986 ms send span.
These cannot be summed into a larger serial cost. Other long windows start at
`space-in-code-span` (13.686 ms), `top-level-list-indent` (13.403 ms),
`first-line-heading` (12.072 ms), `blank-line-in-blockquote` (10.539 ms) and
`list-marker-space` (9.993 ms). Window membership also identifies one contiguous
43-rule eligible run split into 16/16/11 jobs; that split is a future scheduling
question, not a measured benefit from increasing the window bound.

### Next bounded experiment

At this profiling checkpoint, six `CompletionRule` heading checks remain serial
because the broad pilot accepts `RecommendedRule` only. Their serial envelopes sum to about 17 ms:
`heading-after-thematic-break` 9.115 ms, `heading-like-paragraph` 4.371 ms,
`heading-capitalization` 3.543 ms, `heading-formatting` 0.325 ms and negligible
filename/first-level checks. Source inspection of `RemainingHeadingRules.swift`
shows private fact reads, immutable context values and sink cancellation;
these six checks call no host callbacks and do not currently use the workspace-
related side channel. This is eligibility evidence, not a parallel speedup.

**Decision:** next prototype an explicit allowlist for those six document-scope
heading checks in the existing bounded pool. Keep generated/project/custom/
callback rules serial, retain four globally reserved workers, sixteen jobs,
existing pages and logical commit order. Unexpected workspace-related state
must force an entirely uncommitted serial retry, preventing silent loss of
related peers if implementations evolve. Require positive heading findings,
Unicode/options, projection/pattern limits, directives, finding caps, cancellation,
whole-report equivalence and same-binary off/on timing before retention.
Do not treat the 17-ms envelope as predicted savings or start by enlarging
windows/removing safeguards. Metrics/projection and duplicate preparation remain
subsequent attribution targets. No public defaults, minimum Swift/OS/M2,
concurrent-request or full 35-case release gate closes here. Raw results,
independent hashes and the SHA-256 manifest remain outside Git.

For a focused reproduction, build with the word packet's nine flags plus
`-Xswiftc -DGMSETZER_ANALYSIS_PROBE` and run `AnalysisPhaseProbeTests`. Then use
new output directories; omit the last argument for the original analysis-only
calling convention:

```sh
Tools/.build/release/AnalysisPhaseProbe 1000000 verify 4 1 .artifacts/phase-verify composed
Tools/.build/release/AnalysisPhaseProbe 1000000 baseline 4 5 .artifacts/phase-baseline composed
Tools/.build/release/AnalysisPhaseProbe 1000000 phases 4 5 .artifacts/phase-recorded composed
```


## Bounded completion heading workers — 20 December 2026

The next source adds `GMSETZER_COMPLETION_HEADINGS_PROTOTYPE` to the word
packet's nine service flags. `LintBroadJob` now has typed RecommendedRule and
CompletionRule variants; only actual native document-scope completion rules
with these six IDs are newly eligible: `file-name-heading`, `first-heading-level`,
`heading-after-thematic-break`, `heading-capitalization`, `heading-formatting`
and `heading-like-paragraph`. Original rule bodies, source text, options and
polls remain unchanged. Generated/project/custom/callback checks remain serial.
The shared reservation still caps workers at four, each window at sixteen jobs,
and speculative pages at 256 findings/64 KiB logical payload. Findings, limits,
directives and errors commit in original logical order. Any unexpected related
workspace state forces a wholly uncommitted serial retry; the transport cannot
silently lose that state, including on an error path.

The development tools capture strict `GMSETZER_PROTOTYPE_COMPLETION_HEADINGS=0|1`
at startup. Absence preserves the internal flagged default; explicit controls
fail when the feature is unavailable or the workload family cannot use it.
`completionHeadingsOverride` joins the other controls in separate receipts and
benchmark tags, without changing frozen case inventories. Separate probes record
the resolved switch and actual `completion-heading-worker:<id>` execution;
measured operations pass no trace. The public synchronous operation and worker
zero retain the original serial path. `completionHeadings = false` retains
previous rule eligibility in the same binary; a separately preserved word-packet
binary controls for overhead introduced by the typed job representation.

The 323-input archive is `d8707770fa5ee476c56b43b96fbff388b64ca86b55426213cb9d68660ffc346d`.
Raw inputs, source/product identities, control receipts, full reports and logs
remain in ignored `.artifacts/completion-headings/`. Seven deliberate tests
cover positive findings for every allowed rule, Unicode/options, windows and
page/finding caps, directives, terminal unsupported syntax, both million-byte
projection limits, the workspace-side-channel retry, arbitrary cancellation
observer poll order and the full frozen 1-MB native report across workers
1/2/4 with the switch default/off/on. Qualification passes **59 focused Release
tests on macOS and Linux**. Four existing analysis-recorder tests also pass on
macOS with all eleven flags, including concurrent callers and named-window/page
pairing. **49 macOS TSan tests** pass (45 service-flag checks plus those four
recorder checks). macOS library/spec runs pass **655 flagged Release / 654 normal
Debug** tests, with all protected 652 CommonMark and 672 GFM IDs unchanged.
Three normal tool control tests, 116 repository-tool tests, six DocC archives
and the frozen **1545-declaration/six-module** API check pass. Linux runs here
are the 59 focused development-tool tests and full-output controls, not another
complete library/spec matrix or minimum-Swift qualification.

### Native service comparison

The existing native x86_64 PowerG5 host runs Swift 6.4.3 on CachyOS/Linux
7.3.6-3 with the unchanged four-core i5-6600K and dependency pins. No analysis
recorder is compiled into measured binaries. The retained BenchmarkTool driver
is `07dde4d1`; the candidate benchmark/probe products are `b4a26b8d` /
`b17f1b80`, with matching malloc interposer `63ef370f`. The preserved word-packet
benchmark `c43d733c` controls for the job representation change; its source is
`542fd7f`. The service candidate is the 323-input archive above, based on the
phase-refresh source `5f60ad9`, with five changed library inputs. Source, pins,
products, driver, all frozen inventories and control receipts pass final identity
checks. Forty-five complete reports match independent original hashes, and the
probe verifies that only eligible native cases actually execute the six workers.

The campaign uses **72 separate measurement processes**: five frozen cases,
analysis workers 0/1/2/4 and the other four cases at four workers, three controls
(old binary / new disabled / new enabled), and three repetitions in varied
order. Prepared messages and word counters are fixed on. Worker zero always
uses the untouched synchronous operation. Warmup one, five-second maximum,
10,000-iteration maximum and 180-second process timeout remain fixed; the
35-case contract stays `9aca8d6e`. Each number below is the median of three
process wall-clock P50s in milliseconds, not a phase-timer result.

| Frozen case | Workers | Previous binary | New disabled | New enabled |
| --- | ---: | ---: | ---: | ---: |
| native prose analysis 1 MB | 0 | 374.866 | 376.177 | 376.439 |
| native prose analysis 1 MB | 1 | 354.157 | 365.429 | 364.118 |
| native prose analysis 1 MB | 2 | 261.751 | 271.057 | 259.785 |
| native prose analysis 1 MB | 4 | 243.401 | 251.789 | **235.536** |
| native prose composed 1 MB | 4 | 339.476 | 347.079 | **330.564** |
| native prose composed 100 kB | 4 | 33.587 | 34.374 | 33.047 |
| native code composed 100 kB | 4 | 8.733 | 8.897 | 8.503 |
| compatibility analysis 1 MB | 4 | 105.644 | 106.168 | 104.006 |

For four-worker 1-MB native prose, the same-binary switch saves about **6.5% /
4.8%** analysis/composed time. The honest net gain against the preserved previous
binary is smaller: **3.2% / 2.6%**. The new disabled binary itself costs about
8.4 / 7.6 ms more than the previous one. The one-worker native route regresses
about 2.8%; two workers gain only 0.8%. Worker-zero movement is a timing/codegen
control, not an algorithmic gain. Compatibility has no eligible completion jobs;
its observed spread is a negative control and cannot be credited to heading
parallelism. Three repetitions are engineering observations, not a general
hardware/concurrent-load confidence claim.

Gross allocation traffic exposes remaining overhead: four-worker 1-MB analysis
rises from about **279 MB / 1.627 million requests** to **288 MB / 1.747 million**;
composition rises from **396 MB / 1.922 million** to **405 MB / 2.042 million**.
The disabled and enabled new routes have the same rounded allocation totals.
Peak RSS is mixed: analysis previous/off/on is **302.00 / 282.19 / 293.84 MiB**;
composition **393.25 / 356.32 / 352.37 MiB**. All measured process peaks remain
below the corresponding unchanged 512/256-MiB ceilings. These are peak-memory
observations, not an allocation or universal memory improvement.

**Decision:** retain the six-rule allowlist experimentally for the measured
net four-worker benefit, while keeping its off control and the original serial
API. Next isolate and remove the representation/parent-page bookkeeping cost
revealed by the disabled control before claiming the full switch gain. Audit
typed dispatch, existential `job.rule` access at page commit/translation checks,
and repeated stream getters; the current evidence does not establish which is
responsible. Reuse the same bounded execution and three-way controls. Do not
start by increasing worker/window/page limits. Metrics, duplicate preparation
and parser attribution remain subsequent options. The **200-ms targets are still
open**, by about 35.5 ms analysis and 130.6 ms composition in this selected run.
No public integration, minimum Swift/OS/device, concurrent-request acceptance or
full 35-case release gate closes here. The SHA-256 manifest and full raw data
remain outside Git.


## Stream eligibility allocation experiment — 20 December 2026

The completion-heading control exposed roughly 9 MB / 120 thousand extra gross
allocations and about 8 ms overhead. A first, discarded trial forwarded concrete
kernels to the original parent-page translation checker instead of obtaining an
existential `job.rule`. Its 323-input archive is `48834d28`, with full raw source
in ignored `.artifacts/typed-page-checks/`. The 59 focused native Release tests
and 45 independent full-report comparisons pass. After 21 completed measurement
processes, initial four-worker analysis still rounds to 288 MB / 1.747 million
requests with headings either disabled or enabled. The trial is stopped rather
than treated as a completed campaign or retained speed claim. The typed forwarding
change is removed; the original parent checker is restored.

The next source changes **only stream eligibility** against `b78a3a7`.
`LintBroadJob.streams` still requires a RecommendedRule kernel and checks the same
three IDs in the same order, but uses direct equality instead of constructing a
three-element array on each getter call. The getter is reached by the per-item
`streamRule` guard, including the flavor scan. Message checking, kernel bodies,
logical commit, original serial retries, related workspace handling, pages,
worker/window limits, cancellation and repeated getter calls remain unchanged.
This isolates the allocation hypothesis without bundling another optimization.

The 323-input source archive is
`79aea35c1d4307ae01e1eff9883b27ef92289101cd328a442bfa4eb631af55d4`,
based on `b78a3a7`. Raw source/product identities, reports, controls and logs live
in ignored `.artifacts/stream-eligibility/`. The preserved heading binary controls
for this one-file change; both binaries are measured with completion headings
disabled/enabled. No new benchmark harness or feature flag is added.

The owner requested **PowerG5-only builds, tests and measurements** for this
packet, reserving the Mac for other work. Fresh macOS and TSan runs are deferred.
The existing Linux Swift 6.4.3 host has no `docc` on its path; no installation or
replacement execution environment is introduced. Fresh DocC/API checks are
not established here; the preceding packet's macOS results remain historical.

### Native comparison

The existing PowerG5 host remains x86_64 CachyOS/Linux 7.3.6-3, Swift 6.4.3,
four-core i5-6600K, with the same dependency pins. No analysis recorder is
compiled into the measured products. Candidate benchmark/probe identities are
`2512f81a` / `7bb9e54d`; preserved `b78a3a7` benchmark/probe identities are
`b4a26b8d` / `b17f1b80`. The matching interposer remains `63ef370f` and retained
direct BenchmarkTool driver `07dde4d1`. Source/product/pin/driver/inventory and
control receipt checks pass after sampling. The 35-case contract stays
`9aca8d6e`; no inputs or ceilings change.

The campaign has **96 measurement processes**: five frozen cases, analysis
workers 0/1/2/4 and the other four cases at four workers, old/new binaries each
with headings off/on, and three repetitions in varied order. Messages and word
counters are fixed on. Warmup one, maximum five seconds/10,000 iterations and
180-second timeout remain unchanged. The table gives medians of three process
wall-clock P50s in milliseconds. It compares current binaries in the same
campaign; older packet medians are historical observations, not additive gains.

| Frozen case | Workers | Previous off | Previous on | New off | New on |
| --- | ---: | ---: | ---: | ---: | ---: |
| native prose analysis 1 MB | 0 | 375.390 | 375.390 | 377.225 | 377.487 |
| native prose analysis 1 MB | 1 | 363.856 | 364.642 | 358.613 | 357.827 |
| native prose analysis 1 MB | 2 | 271.319 | 261.358 | 265.814 | 257.950 |
| native prose analysis 1 MB | 4 | 251.789 | 235.405 | 246.809 | **230.031** |
| native prose composed 1 MB | 4 | 347.865 | 331.350 | 341.574 | **326.894** |
| native prose composed 100 kB | 4 | 34.406 | 32.784 | 33.980 | 32.227 |
| native code composed 100 kB | 4 | 8.913 | 8.462 | 8.823 | 8.380 |
| compatibility analysis 1 MB | 4 | 104.333 | 106.037 | 104.399 | 104.071 |

With headings on, four-worker 1-MB native prose uses **2.3% less analysis time /
1.3% less composed time** than `b78a3a7` in this campaign. The one-worker route
improves 1.9%, two workers 1.3%; this does not establish full restoration against
the earlier word-only binary. The original synchronous worker-zero path does
not execute the changed getter; its roughly 0.6% movement is a timing/codegen
control. Compatibility also has no eligible native stream jobs, so its observed
difference cannot be attributed to this change. Three repetitions do not
establish general hardware or concurrent-load acceptance.

The allocation comparison isolates the intended effect with headings off as
well as on. Four-worker 1-MB analysis falls from approximately **288 MB /
1.747 million requests** to **279 MB / 1.628 million**; composition from
**405 MB / 2.042 million** to **396 MB / 1.922 million**. The repeated three-ID
array accounts for nearly all the allocation increase observed in the heading
packet. This does not imply every remaining dispatch cost is resolved. Peak RSS
is mixed: analysis previous off/on is **276.87 / 291.48 MiB**, new off/on
**297.55 / 270.63 MiB**; composition **366.28 / 346.90** versus
**348.86 / 345.76 MiB**. Every measured peak remains under its unchanged
512/256-MiB ceiling; do not generalize a universal peak-memory improvement.

Qualification passes **63 focused Linux Release tests** (59 service checks plus
four analysis-recorder/parallel-caller checks), **24 focused Linux Debug tests**
(seven heading, four prepared-message and thirteen parallel tests), and the full
Linux library/spec runs: **655 flagged Release / 654 normal Debug tests**.
All protected 652 CommonMark and 672 GFM IDs remain unchanged. Three normal
flag-off development-tool tests pass. All **45 complete reports** match
independent original hashes, including actual worker/control checks. Final
source/pin/driver/product identities also pass after the additional builds.
No Mac builds or tests run for this packet; fresh TSan, DocC/API, minimum Swift
and target-platform qualification remain deferred or open as stated above.

**Decision:** retain the direct ID comparisons for the controlled allocation
reduction and observed native latency benefit. The discarded typed parent-page
change is absent from the final source. Next refresh focused four-worker
analysis/composed phase attribution on this source before choosing another
metrics, duplicate-preparation or broad-window optimization. Keep worker/window/
page limits and the original serial API. Both **200-ms targets remain open**:
this selected run is about 30.0 ms above the analysis target and 126.9 ms above
the composed target. Full release, minimum Swift/OS/device and concurrent-request
acceptance remain open. Raw reports are preserved in a compressed archive on
PowerG5 and locally with SHA-256 manifests; only small metadata/logs are extracted
on the Mac.


## Focused current-source profile and local assistant — 20 December 2026

The retained `d4abb301` runtime (323-input archive `79aea35c`) is profiled on
PowerG5 only, without library/tool source changes. The focused matrix covers
native-prose 1 MB, four workers, analysis/composed scopes, recorder off/on and
three repetitions: **12 processes / 60 retained samples**, each after one
warmup. Four recorder/parallel-caller tests pass. Both complete reports and the
composed document match independent original hashes. Source, pins, preserved
service products, diagnostic product and driver identities pass. Raw data and
SHA-256 receipts are in ignored `.artifacts/focused-phases/`. A copied completion
metadata field incorrectly says 480 retained samples; the sample files establish
60 and `qualification.json` records that correction. Original metadata remains
in the raw archive. No recorded timings or samples are rewritten.

This is the existing system-allocator until-return diagnostic, with the eleven
prototype/recorder flags. It excludes returned-output destruction from the
operation timer and uses no malloc interposer. It **does not replace 230.031 /
326.894 ms service measurements** or establish another runtime gain.

| Diagnostic scope | Recorder off | Recorder on | Observer overhead |
| --- | ---: | ---: | ---: |
| analysis 1 MB, four workers | 215.924 ms | 231.861 ms | 7.4% |
| composed 1 MB, four workers | 303.608 ms | 318.558 ms | 4.9% |

Median returned-output destruction is about 2.33 ms analysis and 4.55 ms
composed with the recorder off, measured separately. Unrecorded composition
includes about 86.58 ms parsing and 3.04 ms combined indices/outline.

Recorded inclusive intervals remain overlapping: structural indexing about
12 ms, common parallel facts 16 ms, metrics **23–26 ms**, duplicate preparation
17 ms, directives 7.8 ms, broad windows **123 ms**, final assembly 8.7–8.8 ms
and report validation 0.23 ms. They must not be added as independent stages.
The current pool has **136 jobs / 15 windows / 249 paired pages**. Median sums
computed per recorded sample are about 98–99 ms parent receive, 19–20 ms ordered
commit and 3.2 ms producer send, also overlapping computation. Receive duration
is not established scheduling overhead.

In composition the longest window begins at `indentation-character` (22.47 ms),
followed by `final-definition` (14.96 ms), `top-level-list-indent` (13.52 ms) and
`space-in-code-span` (13.43 ms). The final-definition window includes the flavor
stream and first-heading-level among twelve jobs. Largest active/computation
intervals include line continuation 19.06 ms, flavor compatibility 14.58 ms,
word repetition 12.09 ms, heading-after-thematic-break 9.22 ms and paragraph
blank lines 8.29 ms. This favors investigating stream work and parent commit,
with metrics/preparation as another bounded target. Before changing scheduling
or validation, isolate the relevant subcost and preserve all current invariants.
No larger worker/window/page limits are justified here.

### Fully local assistant trial

The owner explicitly requested a fully local open-model experiment on PowerG5.
Read-only inventory identifies a four-core i5-6600K, 32 GB RAM and a Radeon RX 480
with **8 GiB VRAM**, working RADV Vulkan/Mesa. The user-local installation uses
**Aider 0.86.0**, **Ollama 0.40.25** (official archive SHA-256 verified) and the
open Apache-2.0 **Qwen3-8B** model, with an 8192-token context. No system service,
container, driver, shell profile or project runtime dependency is introduced.
The local server binds to `127.0.0.1:11435`; no cloud model/account is configured.
The launcher `gmsetzer-local-aider` defaults to ask/dry-run, disables Git commits,
automatic lint/tests, shell suggestions, URL detection and analytics, and stops
its own model server on exit. Inference must not run during performance tests.
Installation/model activity starts only after the focused profile completes.

Short native GPU smoke tests measure about **15.5–16.4 output tokens/s** and
**6.41 GB GPU allocation**. These numbers exclude much of model/prompt loading
and do not establish large-project coding quality. A native-adapter attempt
consumes its 768-token cap and leaves an incomplete answer. The installed
adapter places `think` inside options, so the final configuration uses Ollama's
local OpenAI-compatible endpoint with explicit `reasoning_effort: none` and a
1024-token output cap. The protocol name does not select a cloud service.

The local analysis task supplies only two metric source copies and a small
profile extract. It asks for two bounded hypotheses, preserves cancellation,
parent cache/quota/error ordering, reserved workers, 256-item batches and ordered
complete results, and forbids edits/commands. The completed brainstorming
response is too generic to adopt. A focused ownership counter-review completes
through the installed launcher in about 32 seconds, but incorrectly asserts
that clearing a shared Swift Array necessarily reuses its buffer. A repeated
review with local thinking enabled completes in about 66 seconds and wrongly
calls `pending` uniquely owned despite the retained `input` alias. Both are
rejected. A second open Apache-2.0 model, **Qwen2.5-Coder-7B**, completes the same
question in about 18 seconds but also makes incorrect aliasing/allocation claims.
No model-proposed runtime change is accepted.

An independent small Swift probe on PowerG5 verifies that `removeAll` with
capacity retention keeps storage for the unique case but changes storage for
the shared case while the captured input remains unchanged. This is a functional
ownership check, not an allocation-count/performance benchmark. It supports the
rejection of the model claims, not a new metric optimization.

Both models remain installed; `GMSETZER_LOCAL_MODEL=qwen2.5-coder:7b` selects
the coding model in the same bounded launcher. The local source copies and
original archived source inputs remain unchanged, and the task-owned model
servers are stopped after the trials. Raw installation, model, speed, task and
source-integrity receipts remain in ignored `.artifacts/local-agent/` and the
user-local installation, not in Git. Small local models are technically usable
on this host, but these trials do **not** qualify either for independent Swift
performance changes. Any future advisory output requires explicit review and
measurement.


### Expanded budget pilot stopped by the owner

The owner first authorized more local compute time: the launcher gained a
16,384-token context, up to 8192 output tokens, enabled Qwen3 thinking and an
1800-second API timeout, retaining the earlier fast mode. A private local queue
started prediction, trusted Swift-probe feedback and proposed-patch rounds for
the two installed models. Three final response files completed; the owner then
stopped the experiment during the coding model's first round. This is an
interrupted advisory trial, not a completed quality or performance campaign.
No model proposal is applied. Raw partial data and the stop receipt remain in
ignored `.artifacts/local-agent-long/` and its native task directory.

The task-owned worker and model server were stopped and the loopback model port
was confirmed closed. Installed software and evidence are retained. The owner
has paused further local-model work; do not restart it without a new request.
Continue assistant-led runtime optimization, preserving the PowerG5-only build/
test preference and all frozen performance/correctness contracts.

## Parent-page cost attribution — 20 December 2026

The next PowerG5-only diagnostic adds a recorder interval around the existing
per-page translation check, which executes after the ordered-commit interval.
The check itself is unchanged; the timer is absent without
`GMSETZER_ANALYSIS_PROBE`. The recorder test now verifies one translation-check
interval for each ordered page commit. The 323-input source archive is
`9850f5bd0b89f3b81108769aa69432121b02d645153b5c29cd92333f569b9a51`;
raw receipts and hashes are retained in ignored `.artifacts/page-costs/`.

Four recorder, thirteen parallel-prototype and seven heading tests pass in
Linux Release, as do all 654 normal Debug library/spec tests. Twelve diagnostic
processes retain 60 samples, with two original full-report hashes and one
composed-document hash matching. Source, pins, driver and preserved service
product identities pass. The local model server remains stopped.

| Median per-sample summed inclusive intervals | Analysis 1 MB | Composed 1 MB |
| --- | ---: | ---: |
| ordered page commit | 19.87 ms | 19.39 ms |
| page translation check | 2.40 ms | 2.41 ms |
| finding validation | 0.39 ms | 0.41 ms |
| fix offering | 1.22 ms | 1.17 ms |

These intervals overlap other work. Existing per-finding timers also incur
recorder synchronization overhead, so subtracting their sums does not isolate
the remaining emission cost. System-allocator until-return medians with the
recorder off/on are 215.707 / 229.030 ms analysis and 302.076 / 321.359 ms
composed. They are diagnostic observations, not replacement service timings.
The translation check is a modest part of the parent path; validation and
suppression are smaller still. Preserve those safeguards and next test resolving
the concrete audited stream kernel once per producer, outside its node loop.

## Concrete per-stream kernels — 20 December 2026

The next candidate resolves `RecommendedRule` and its effective setting once
into a private per-stream value. The three audited IDs remain line continuation,
hard-break spaces and flavor compatibility. Their node loops now call the
concrete rule directly, avoiding repeated enum/optional extraction and
eligibility checks. The prerequisite, rule bodies, prepared messages, cursors,
logical budgets, cancellation, page channels, ordered commit and original serial
retries remain unchanged. No public API, dependency, worker/window/page limit or
new feature flag is introduced. This remains inside the existing lint prototype.

The 323-input archive is
`dd20fcb55fa18df570b56f7bee9103d92220924a650229787b0fec18786e8f79`,
based on `622adba` plus the preceding diagnostic changes. Only
`LintBroadPrototype.swift` changes against that diagnostic source. Ignored
`.artifacts/concrete-stream/` preserves source/product identities, raw reports,
measurements and SHA-256 receipts. An initial job fails its baseline-product
preflight because it selects an older product directory; it stops before
source extraction or measurements. The corrected job verifies the preserved
`d4abb301` products before proceeding. No failed preflight is counted as a run.

### Paired native service comparison

PowerG5 remains the same four-core x86_64 CachyOS/Swift 6.4.3 host with unchanged
pins and the stable direct benchmark driver (`07dde4d1`). Both binaries enable
prepared messages, bounded word counters and completion headings. The baseline
is the preserved `d4abb301` service binary, not a rebuilt or reinterpreted
control. No analysis recorder is compiled into either measured product.
The unchanged frozen five-case matrix uses three repetitions and varied order,
one warmup, the existing five-second/10,000-iteration limits and 180-second
per-process timeout. Forty-eight processes have verified inventories and
five-field control receipts. Full 35-case release sampling is not run.

| Scope | Workers | Preserved baseline | Concrete streams | Observed time reduction |
| --- | ---: | ---: | ---: | ---: |
| native prose analysis 1 MB, serial control | 0 | 378.274 ms | 375.128 ms | 0.8% |
| native prose analysis 1 MB | 1 | 358.875 ms | 354.419 ms | 1.2% |
| native prose analysis 1 MB | 2 | 254.018 ms | 250.216 ms | 1.5% |
| native prose analysis 1 MB | 4 | 230.949 ms | **225.968 ms** | **2.2%** |
| native prose composed 1 MB | 4 | 325.583 ms | **321.913 ms** | **1.1%** |
| native prose composed 100 KB | 4 | 32.408 ms | 31.867 ms | 1.7% |
| native code composed 100 KB | 4 | 8.397 ms | 8.344 ms | 0.6% |
| compatibility analysis 1 MB | 4 | 104.202 ms | 104.595 ms | −0.4% |

Values are medians of three independent process p50s. All three candidate
four-worker 1-MB runs are faster than their paired baseline runs, but this is
a cross-binary comparison. The untouched serial control also improves about
0.8%, so the entire difference is not established dispatch-only savings.
Compatibility changes slightly in the opposite direction. Do not combine this
packet's percentages with historical medians as if they were one experiment.

Gross 1-MB four-worker allocation traffic remains about 279 MB / 1.628 million
requests analysis and 396 MB / 1.922 million composed at displayed precision;
this is not another allocation reduction. Native-prose composition at 100 KB
rounds from 40 to 41 MB; native-code composition rises from 8.577 to 8.610 MB.
Maximum observed four-worker 1-MB RSS falls from 276.69 to 270.76 MiB analysis
and 353.40 to 342.16 MiB composed, while two-worker analysis rises from 265.25
to 280.20 MiB. All measured 512-MiB/256-MiB ceilings pass; do not claim a
general peak-memory reduction.

### Qualification and decision

Linux qualification passes **63 focused Release tests** (59 runtime/control
tests plus four recorder tests) and **17 focused Debug tests**. Forty-five
complete reports match independent original hashes across default and explicit
heading controls with 0/1/2/4 workers. Actual eligible heading-worker IDs,
prepared-message/word controls and frozen inventories are verified, preserving
fallback, error, cancellation, suppression and fix behavior. No local-model
process runs during the campaign, and no model-proposed change is used.
Regular library/spec tests also pass: **655 flagged Release / 654 normal
Debug**, with protected CommonMark/GFM example IDs unchanged. All three normal
tool controls pass. Final source/pin/driver and both preserved product identities
pass after the additional builds. Candidate benchmark/probe/interposer SHA-256
prefixes are `aeb2e5aa` / `61eef66e` / `32c71857`; their matching products are
preserved before changing build flags. The result archive SHA-256 is
`9c72bb9018c9ce8ee3edacc7f7623296469526df47900ad8869b786ef6bb6f97`;
all 495 archived file hashes verify locally, including the 45 original reports.
Only small metadata/logs are extracted on the Mac; no Mac build or test runs.

**Decision:** retain the concrete per-stream representation as a small
experimental latency improvement, with unchanged safety and scheduling bounds.
It closes neither 200-ms target: this packet remains about 26.0 ms above the
analysis target and 121.9 ms above the composed target. Next distinguish stream
traversal from diagnostic/fix construction with lower-overhead attribution
before choosing another kernel change. Per-finding recorder sums alone are
insufficient. Keep the public serial API and all release contracts unchanged.
Fresh macOS/TSan/DocC/API, minimum Swift/OS/device and concurrent-request checks
remain deferred or open; this PowerG5-only packet does not establish full
release acceptance. A full 35-case campaign still needs exact-source approval.

## Batched stream cost attribution — 20 December 2026

The next diagnostic adds `AnalysisPhaseProbe` modes `streams` and
`verify-streams`, retaining existing arguments/modes. A task-local option
disables the old per-finding recorder intervals throughout that explicit scope.
Only audited stream producers receive local scalar duration/count accumulators
for emission, sink admission, prepared-fix construction and prepared-diagnostic
construction. Pages accumulate locally; each producer flushes four totals once,
including failed attempts and uncommitted remainder exits. No per-node clock,
shared mutable facts, finding payload or extra worker is introduced. Ordinary
phase mode retains its old counters. All new library instrumentation is guarded
by `GMSETZER_ANALYSIS_PROBE`; public APIs, rule semantics, original emission,
validation, cancellation, limits and service controls remain unchanged.

The 323-input source archive, based on `d54c57e`, is
`c7d7eef0aaef7e0e9575ff8e2570b67bc433c81dcc35b885e8b99f1929e01b5b`.
Ignored `.artifacts/stream-costs/` retains source/product identities and raw
receipts. An initial hash check stops before timing because the orchestration
selects the service rather than diagnostic golden-reference schema. The reference
is corrected; source, tested product and all 29 focused Release test results are
reverified before resuming. No runtime source or measurement is rewritten.

### Native observations

The same PowerG5 x86_64 CachyOS/Swift 6.4.3 host runs three repetitions of
analysis/composed 1 MB, four workers, recorder off/ordinary phases/batched streams:
**18 processes / 90 retained samples**, each after one warmup. These are
system-allocator until-return diagnostics, excluding returned-output destruction,
with eleven existing prototype/recorder flags and no malloc interposer.
They **do not replace 225.968 / 321.913 ms service timings** or establish a new
runtime speed gain.

| Scope | Recorder off | Ordinary phases | Batched streams | Ordinary / batched overhead |
| --- | ---: | ---: | ---: | ---: |
| analysis 1 MB | 215.522 ms | 230.479 ms | 218.775 ms | 6.9% / 1.5% |
| composed 1 MB | 301.830 ms | 318.329 ms | 304.705 ms | 5.5% / 1.0% |

The following are medians of aggregate intervals per sample in batched mode,
shown as analysis / composed. Intervals nest and must not be added as stages.

| Interval | Line continuation | Flavor compatibility |
| --- | ---: | ---: |
| active stream | 11.48 / 11.53 ms | 9.33 / 9.32 ms |
| emission inclusive | 8.86 / 8.84 ms | 6.59 / 6.58 ms |
| sink admission inclusive | 1.75 / 1.77 ms | 0.53 / 0.54 ms |
| prepared fix construction | 2.00 / 2.01 ms | 0 / 0 ms |
| prepared diagnostic construction | 0.88 / 0.91 ms | 0.16 / 0.16 ms |

Median **per-sample differences** leave about 2.56 / 2.66 ms line-continuation
and 2.77 / 2.74 ms flavor active work outside emission. That remainder includes
argument preparation, page handling and probe overhead; it is not pure traversal.
Emission minus sink is about **7.14 / 7.13 ms** and **6.02 / 6.03 ms**, respectively.
It includes message construction, finding initialization/invariants and other
unseparated work, not just template rendering. The samples count 7395 and 2448
emission/admission/diagnostic attempts, including boundary retries, over 100 and
15 active page intervals. Hard-break spaces emits nothing in this fixture;
its near-zero interval does not establish general performance for that rule.

### Qualification and next action

All **29 focused Linux Release / five Debug tests** pass, including the new
small-page/zero-byte-remainder test and mixed concurrent recorder modes. Normal
Debug library/spec tests pass **654**, preserving protected specification IDs.
Both recorder variants match four complete original reports and two composed
documents; inventories, pins, driver, source and preserved service products pass.
The result archive SHA-256 is
`4746fd3209cd848861c8255220bd07c50588432d351486c82d15b73b890a5b5e`;
all 91 archived file hashes verify locally. No Mac build/test or local-model work
runs. Fresh flagged library Release, macOS/TSan/DocC/API, minimum Swift/OS/device
and concurrent-request acceptance are not established by this diagnostic packet.

Retain the batched diagnostic and target emission before changing node traversal
or scheduling. A concrete next experiment is bounded, job-local preparation of
the flavor rule's repeated feature/target messages under the existing prepared-
message flag. The current path rerenders its parameterized template per attempt.
Preserve complete arguments, explicit overrides, unknown/extra-argument fallback,
original rendering/localization, logical byte charges and full report checks.
The observed 6-ms emission remainder is an opportunity, not predicted savings.
Both 200-ms targets and the full exact-source release campaign remain open.

## Bounded flavor-message preparation — 20 December 2026

The next candidate extends the existing job-local prepared-message bundle with
at most nine flavor feature/target messages. The target is fixed by the native
effective setting (`commonmark` or `gfm`); the fixed features are table, tasklist,
strikethrough, autolink, frontmatter, footnotes, math, alerts and callouts. Each
variant uses the original template renderer once during job setup. No arbitrary
argument or finding cache is introduced. Stream producers request the bundle
with their setting under the existing prepared-message switch; the original
emitter remains selectable and unchanged.

A lookup requires exactly two string arguments, the configured target and a
known feature. Extra arguments, other values/types, unknown features and target
mismatches use the existing renderer. Explicit finding-message overrides remain
authoritative, and localization still uses the original full arguments. Source
locations, edits, fix metadata, validation, cancellation, serial retries and all
logical page charges remain unchanged; shared storage does not discount payloads.
Worker/window/page bounds and public APIs/defaults are unchanged. The cache exists
only inside `GMSETZER_PREPARED_MESSAGES_PROTOTYPE` with the lint prototype.

The 323-input archive, based on `662c61b`, is
`92dc4c2737a0698d741e5bca38bc2ce93fa67871ac1017c89bf1932d5abb9d80`.
Runtime changes are limited to `LintPreparedRuleMessages.swift` and the stream's
bundle-construction call; one new test covers both targets, all nine features,
unknown/extra/typed/mismatched arguments, Unicode, overrides, English/German
localization and equivalent logical budget charges. Raw source, products,
reports, controls and measurements live in ignored `.artifacts/flavor-messages/`.
PowerG5-only qualification and paired service measurement determine retention.

### Paired native observations

The five frozen cases use the same x86_64 CachyOS/Swift 6.4.3 PowerG5 host,
dependency pins and direct driver (`07dde4d1`). The retained `d54c57e` service
products (`aeb2e5aa` benchmark) are preserved controls; the intervening `662c61b`
diagnostic packet has no separate service measurement. Both measured binaries
enable prepared messages, word counters and completion headings, with no analysis
recorder. Forty-eight processes use three repetitions in varied order, one
warmup, existing five-second/10,000-iteration limits and 180-second process caps.
All inventories and five-field control receipts match. No input, timing/RSS
ceiling or full 35-case release gate changes.

| Scope | Workers | Preserved baseline | Prepared flavor variants | Observed time reduction |
| --- | ---: | ---: | ---: | ---: |
| native prose analysis 1 MB, serial control | 0 | 374.866 ms | 374.866 ms | 0.0% |
| native prose analysis 1 MB | 1 | 354.419 ms | 347.341 ms | 2.0% |
| native prose analysis 1 MB | 2 | 249.823 ms | 243.794 ms | 2.4% |
| native prose analysis 1 MB | 4 | 225.837 ms | **219.677 ms** | **2.7%** |
| native prose composed 1 MB | 4 | 321.651 ms | **315.884 ms** | **1.8%** |
| native prose composed 100 KB | 4 | 32.047 ms | 31.408 ms | 2.0% |
| native code composed 100 KB | 4 | 8.327 ms | 8.163 ms | 2.0% |
| compatibility analysis 1 MB | 4 | 104.333 ms | 106.037 ms | −1.6% |

Values are medians of three independent process p50s. All three four-worker
candidate runs are faster than their paired baselines for both native 1-MB
scopes. This remains a cross-binary comparison, not a same-binary ablation of
only the new cache. The serial-control median agrees. Compatibility, where the
cache is inactive, is slower in this packet and is rechecked separately below;
do not describe the change as universally
faster or attribute all cross-binary allocation differences to the cache.

Gross four-worker 1-MB allocation traffic falls about 1 MB / 10 thousand requests:
279 to 278 MB / 1.628 to 1.618 million requests analysis, 396 to 395 MB / 1.922 to
1.912 million composed. Compatibility traffic rounds to 74 MB in both products,
but requests change from 0.414 to 0.412 million without cache execution. Native
code composition at 100 KB rises from 8.610 to 8.634 MB at displayed precision.
Peak RSS is mixed: four-worker 1-MB analysis falls from 274.87 to 269.49 MiB,
composition rises from 340.83 to 345.13 MiB. All measured 512-MiB/256-MiB ceilings
pass; this is not a general memory-peak reduction.

### Separate emission attribution

Six further system-allocator batched diagnostic processes retain 30 samples,
with two original full-report hashes and one composed-document hash matching.
Against the preceding `c7d7eef0` profile, flavor emission minus sink admission
falls from about **6.02 / 6.03 ms to 1.32 / 1.33 ms** analysis/composed. Active
flavor intervals fall from 9.33 / 9.32 ms to 4.58 / 4.54 ms. Line-continuation
emission minus sink remains about 7.15 / 7.24 ms. All samples preserve 7395
line-continuation and 2448 flavor attempts over 100 / 15 active page intervals,
supporting unchanged logical charges and boundary retries in this fixture.

These are nested, instrumented intervals from separate binaries, not additive
service stages or a same-binary cache ablation. The fixed nine-message setup
precedes the active-stream interval but counts in producer/service time. The
profile supports the intended emission hypothesis; do not credit its entire
interval change as an independently isolated end-to-end gain.

### Compatibility confirmation and qualification

After all builds/tests stop, six further direct-driver processes recheck only
the frozen compatibility case, with three alternating-order pairs and the same
preserved products, pins, driver, limits, inventories and controls. Baseline /
candidate median process p50 is **104.071 / 106.299 ms**, about **2.1% slower**.
Individual pairs vary, including one reversal; the median regression repeats.
Keep this result separate from the initial 48-process matrix instead of pooling
it to rewrite that table. The cause on the inactive path is not isolated; a
representation/code-generation effect is a hypothesis, not a measured cause.
This remains a performance issue to resolve before integration.

Linux qualification passes **65 focused Release / 18 focused Debug tests**,
**655 flagged Release / 654 normal Debug library/spec tests** and three normal
tool controls. Protected specification IDs are unchanged. Forty-five service
and two diagnostic full reports match independent original hashes, as does one
composed document. Source/pin/driver and both service product identities verify
after builds/tests and after the compatibility recheck. Candidate benchmark /
probe / interposer SHA-256 prefixes are `c8fd3b8c` / `e0ccf71c` / `f76e3b46`;
the matching products are preserved before build-flag changes. The raw result
archive SHA-256 is
`14269fe8b2b02494bf019b41b08fe91e6c9769779c5d27eca0cdfced8d4f7c5d`;
all **549 archived file hashes** verify locally. Only small metadata/logs are
extracted on the Mac. No Mac build/test, local-model work, installation or new
execution environment is used. Fresh macOS/TSan/DocC/API, minimum Swift/OS/device
and concurrent-request acceptance remain deferred or open.

**Decision:** retain the bounded cache experimentally for the reproducible native
gain and measured emission reduction, with the compatibility cost explicitly
open. Do not integrate it as a generally accepted speed improvement. Next isolate
the inactive-path cost; a more compact immutable payload representation is a
bounded candidate to measure. Line-continuation finding construction remains a
separate measured opportunity, with all invariants/validation retained. Both
**200-ms targets remain open**: this packet is about 19.7 ms above analysis and
115.9 ms above composition. The full 35-case exact-source campaign still needs
owner approval and does not run as part of this focused packet.

## Compact flavor payload draft — 21 December 2026

This describes the earlier source-only checkpoint. Subsequent native qualification
below rejects its runtime representation; the retained runtime returns to
`f37627f`, with the added compatibility-control assertions kept.

At the owner's request, this next step prepares source only: **no PowerG5
access, builds, tests or measurements**. The draft is based on `f37627f` and
changes only `LintPreparedRuleMessages.swift` in the runtime sources. It is not
qualified and does not replace the preceding measured baseline or resolve its
compatibility regression.
The frozen 323-input archive is
`898b57427ce77159a6f4c618ec38bc6b7d6376532a8bfc77e6ad9bb4925fca1c`;
source and static-review receipts remain in ignored `.artifacts/compact-flavor/`.

The bundle now holds one optional reference to a private, final, compiler-checked
`Sendable` payload, replacing its inline optional target and message dictionary.
The payload has only immutable `let` fields and is constructed only for the
same eligible native flavor setting as before. The nine-entry renderer loop,
target selection, argument/type/target checks, fallback behavior and emitter
remain the same. No shared mutable cache, new worker, unchecked conformance,
public API or change to logical charges is introduced.

The hypothesis is that reducing the inline bundle state could reduce costs when
the bundle is carried in `LintSink`, including paths that never use the flavor
cache. Actual type layout and generated code have **not** been measured. Active
flavor jobs introduce a reference object, with possible allocation and ownership
costs that could offset any benefit. Source inspection alone does not establish
a smaller stack frame, functional equivalence or faster execution. Text checks
confirm that the renderer loop, target selection and emitter are byte-identical
to the baseline; no Swift compilation or execution validates the draft yet.

When builds/tests are permitted again, run the existing prepared-message tests
(all targets/features, arguments, overrides, localization, charges and full
reports), parallel fallback/cancellation tests and recorder checks. Measure type
layout separately from functional assertions. For timing, use one approved
environment and the same frozen inputs/flags/driver to compare diagnostic bridge
`662c61b`, inline cache `f37627f` and this compact draft. Keep measured `d54c57e`
as the earlier reference, rather than conflating the bridge with the cache change.
The preserved PowerG5 executables apply
only when that host is explicitly allowed again; another platform needs its own
matched builds and baseline. Recheck compatibility alongside native prose before
broader qualification. Existing 200-ms targets and release gates remain open.

### Offline audit of the inactive compatibility path

Source tracing and the existing archived receipts narrow the hypothesis without
executing Swift. `ReleaseLintWorkload` builds the compatibility case from the
markdownlint preset; its 53 effective rules retain the `.markdownlint` profile.
`LintBroadJob.select` rejects that profile, and the paragraph-worker route also
requires `.native`. The only library assignment to `preparedRuleMessages` is in
the native stream producer. The compatibility sink therefore keeps that field
`nil`; its calls to `RecommendedRule.emit` take the original emitter branch.

All nine archived candidate compatibility-control receipts agree with this route:
their phase files have option markers and total time, with no worker-start,
broad-preparation or broad-worker-wall markers. `prepared-messages:on` records
the selected option, not cache execution. The inventory records one final
finding, which is not itself an emission counter. The existing control test now
has source assertions for the absence of native worker markers on compatibility
inputs; the added assertions have **not** been built or run.

The historical service comparison spans `d54c57e` to `f37627f`, crossing the
diagnostic-only `662c61b` checkpoint. A textual projection of its six changed
library files under the ten measured service flags (analysis recorder off)
leaves one source difference: the additional diagnostic-construction `do` scope
in `emitPrepared`. That helper is inactive here, but source inspection cannot
exclude compiler/inlining/code-placement effects. The projection is not compiler
output and does not prove a runtime effect. Preserve the bridge as a control in
the eventual comparison, rather than assigning the slowdown solely to bundle
size or repeated cache lookups.

The six existing paired compatibility measurements have four slower candidate
pairs, one equal pair and one faster pair. Their main and confirmation medians
remain separate; no new timings or statistical significance are claimed. The
stored logs contain wall time and malloc metrics, not instruction counts or a
call trace. The compact reference representation remains one candidate, with
its active allocation/ownership tradeoff still unmeasured.

Before a future timing comparison, use an A/A control with the same executable
for both labels to characterize process/order variation. Then compare `662c61b`,
`f37627f` and the compact candidate in matched builds, first on compatibility and
native-prose analysis, before broader qualification. Both the unchanged source
inputs and archived metadata checks are recorded in ignored
`.artifacts/compact-flavor/inactive-path-audit.json`. This offline work adds no
builds, test execution, benchmark runs or PowerG5 access.

## Compact flavor payload: native qualification — 21 December 2026

The owner subsequently reauthorizes PowerG5 execution. The prepared compact
source remains the 323-input `898b5742` archive; no further runtime change is
bundled with qualification. The existing x86_64 host still reports Linux
7.3.6-3-cachyos and Swift 6.4.3. Mac builds/tests remain excluded, and the local
model experiment stays stopped.

This focused comparison rebuilds diagnostic bridge `662c61b` (`c7d7eef0`), inline
cache `f37627f` (`92dc4c27`) and the compact candidate with identical ten service
flags, testing enabled and matching dependency pins. Preserved `d54c57e` service
products are the fourth reference. A separate small executable reads the actual
bundle/optional-bundle/sink type layouts from each matched build; it does not
instrument the timed services or establish stack-frame/code-generation costs.
The first attempt stops before timing because the helper expects object files
in a different SwiftPM backend layout. The corrected helper supports the host's
existing flat object/module product layout; source inputs are unchanged and
the initial failure/control-test log is preserved.

The planned timing packet first uses six A/A processes with the same inline
executable for both labels. Then 36 processes cover four versions, three
repetitions and three frozen four-worker cases: native-prose analysis/composed
1 MB and compatibility analysis 1 MB. Existing warmup/iteration/duration limits,
inventories, control receipts, driver and RSS ceilings stay fixed. Smaller and
1/2-worker cases have report checks, not fresh timing qualification in this
packet. This is not the full 35-case release campaign. Raw evidence is retained
in ignored `.artifacts/compact-qualification/`.

### Observed type layout

| Matched source | Bundle size / stride | Optional bundle | Sink size / stride |
| --- | ---: | ---: | ---: |
| diagnostic bridge `662c61b` | 136 / 136 B | 136 B | 232 / 232 B |
| inline cache `f37627f` | 160 / 160 B | 160 B | 256 / 256 B |
| compact reference payload | 144 / 144 B | 144 B | 240 / 240 B |

All three types have 8-byte alignment on this x86_64 Release build, with the ten
service flags and no analysis recorder. The compact draft recovers 16 bytes of
the added inline storage, but remains 8 bytes larger than the pre-cache bridge.
This establishes type layout only, not a 16-byte stack-frame reduction or a
latency cause. The active reference payload still has allocation/ownership costs.

### A/A and binary controls

Six compatibility processes execute the same freshly rebuilt inline benchmark
and matching interposer for both A/B labels. Process p50 ranges from 104.268 to
106.955 ms; label medians are **106.627 / 106.234 ms**, a difference of about
0.4%, with paired A-minus-B differences of 1.769 / 0.721 / 0.262 ms. This
demonstrates within-binary variation at a relevant scale, not that the earlier
regression is necessarily noise or that any representation is equivalent.

The three fresh builds share byte-identical interposer `a819e077`. The rebuilt
inline probe matches the preserved inline probe, but its benchmark/interposer
hashes differ from the preserved pair; full receipts retain both identities.
The older `d54c57e` executable uses its original matching interposer. Treat that
preserved pair as a historical reference, rather than attributing its entire
difference from fresh builds solely to the cache. Primary representation
comparisons use the matched fresh bridge/inline/compact products.

### Native timing result and decision

| Frozen 1-MB scope, four requested workers | Preserved `d54c57e` | Fresh bridge | Fresh inline cache | Compact draft |
| --- | ---: | ---: | ---: | ---: |
| native prose analysis | 226.361 ms | 227.148 ms | **219.939 ms** | 222.036 ms |
| native prose composed | 321.389 ms | 323.486 ms | **315.884 ms** | 316.408 ms |
| compatibility analysis | 105.710 ms | 104.595 ms | 106.365 ms | 106.037 ms |

Values are medians of three independent process p50s; A/A values stay separate.
Against the matched inline cache, the compact draft is about **1.0% slower** in
native analysis (all three paired runs are slower) and 0.2% slower composed.
Compatibility improves only about 0.3%, below the A/A label-median difference.
The smaller type layout therefore does not demonstrate a useful latency fix.
Neither the remaining bridge/inline difference nor the earlier regression is
causally resolved by this packet. Do not equate A/A variation with proof that
all compatibility cost is noise.

**Decision:** discard the compact runtime representation and restore
`LintPreparedRuleMessages.swift` byte-for-byte from `f37627f`. Keep the added
compatibility assertions in `PrototypeControlTests`; their purpose is to prevent
option markers being mistaken for native worker execution. The rejected source,
type-layout probe and full raw results remain archived. No speed improvement
or repaired compatibility acceptance is claimed for the retained source. Both
200-ms targets and the broader performance gates remain open.

### Qualification and retained source

The rejected trial passes **34 focused Linux Release / 18 focused Debug tests**,
**655 flagged Release / 654 normal Debug library/spec tests** and three normal
tool controls. Inline and bridge reference builds each pass three further
control tests. The initial control log duplicated during the helper correction
is retained as evidence, not counted as additional coverage. All **54 complete
reports** retain independent original hashes, including 45 compact-candidate
default/explicit-control comparisons across the five frozen cases and 0/1/2/4
requested workers. Source/pins, driver and all preserved timed products verify.

After sampling and trial checks, the runtime file is restored on both owner
checkout and PowerG5. The retained 323-input archive is
`d620e6d4dbdaed67ba0b0c125bbbde52baae9ef3e6189b945d0e031623655986`;
all runtime source hashes equal `f37627f`. Eight final Release tests run against
this restored source (prepared messages plus prototype controls) and pass,
including the new no-native-worker assertions. This restoration does not claim
a fresh timing improvement. Its rebuilt probe matches the inline probe, but
benchmark/interposer hashes differ again; receipts explicitly distinguish source
equality from binary identity. Timed private products remain unchanged.

The complete raw result archive SHA-256 is
`dd5e68f867313050e28644dbb23a84d945f164f304a07dcbfd481732d7d0c07a`;
all **533 archived file hashes** verify locally. Only small metadata/logs are
extracted on the Mac; no Mac build or test runs. No model work, installation or
new execution environment is used. Fresh macOS/TSan/DocC/API, minimum Swift/OS/
device checks and concurrent-request acceptance remain deferred or open.
The full 35-case exact-source release campaign is not run.

## Finding-construction attribution — 21 December 2026

The retained inline cache remains unchanged. This next diagnostic adds batched
scalar intervals for prepared-message selection and `LintFinding` construction,
including its existing rule-ID/fix-alignment preconditions. Sink admission stays
separate. No invariant, validation, cancellation check, budget or emitter path is
removed. The counters flush once per stream alongside the existing intervals.

The 323-input archive, based on `4ee55bc`, is
`6bde499930eb8d8f4cdc9b6eb08dbd13b69363c0c3968e817aaa79e5c3035630`.
Only two analysis-probe library files and the recorder test change. A textual
projection under the ten service flags with the analysis recorder disabled is
identical to the retained source; it is a source check, not compiler/binary
identity. The original constructor and preconditions are untouched. Linux
`perf` is not on the host's command path; no installation or system setting change
is made. PowerG5 runs the focused qualification and system-allocator diagnostic,
with raw evidence retained in ignored `.artifacts/finding-costs/`.

Twelve system-allocator processes retain 60 samples (three repetitions,
analysis/composed 1 MB, four workers, recorder off/batched streams). Until-return
medians are 212.623 / 215.833 ms analysis and 297.765 / 302.427 ms composed,
about 1.5% / 1.6% recorder overhead. They exclude returned-output destruction
and do not replace service timings. Nested per-sample intervals give:

| Line-continuation interval | Analysis | Composed |
| --- | ---: | ---: |
| emission inclusive | 10.02 ms | 10.02 ms |
| sink admission | 1.76 ms | 1.73 ms |
| fix construction | 2.15 ms | 2.16 ms |
| diagnostic construction | 0.90 ms | 0.93 ms |
| prepared-message selection | 0.39 ms | 0.39 ms |
| finding constructor, including invariants | 1.43 ms | 1.40 ms |

Differences are computed per sample before taking the median. Emission minus
these measured inner intervals leaves **3.32 / 3.38 ms** unassigned. This
includes entry/exit, value ownership, bundle extraction, cleanup and probe
bookkeeping; it is not established copy or constructor cost. All 7395
line-continuation and 2448 flavor attempts retain paired counters. Flavor's
finding-construction interval is only about 0.18 ms. The constructor therefore
does not explain the old entire 7-ms emission-minus-sink envelope.

Qualification passes 23 focused Linux Release / five Debug recorder tests and
654 normal Debug library/spec tests, two original full-report hashes and one
composed-document hash. Source/pin/driver and preserved service-product identities
pass. The result archive SHA-256 is
`024916d06fd1ef2246a68fdf1ee0b4e9037ff5d82f21d98f7664d36d7bcb0a52`;
all 63 archived file hashes verify locally. No Mac build/test or new service
benchmark runs. Fresh flagged library Release, TSan/DocC/API/minimum-platform
and full release acceptance remain open or deferred.

Retain the diagnostic counters. A next bounded ownership hypothesis is to make
the entire immutable prepared-message bundle a job-local reference, reducing
field-wise value ownership at the emitter boundary. That is a different scope
from the rejected flavor-only payload: it includes common finding/fix/review
messages. The residual is not predicted savings. Test and measure the tradeoff
of fixed per-stream allocation/reference ownership before retaining the change;
preserve every finding invariant and original renderer/fallback.

## Whole prepared-message reference experiment — 21 December 2026

The next candidate changes the entire `LintPreparedRuleMessages` bundle from a
value struct to a final, compiler-checked `Sendable` reference type. All stored
fields remain immutable `let` values; the constructor, nine-feature bound,
lookup/rendering, explicit overrides and emitters are unchanged. This tests
ownership at the emitter boundary, not the measured finding constructor.
It introduces fixed per-stream reference-object/ownership costs while potentially
avoiding field-wise ownership of common finding/fix/review messages on each call.
Neither the unassigned interval nor type size is predicted latency savings.

The source archive based on `c6d6e9e` is
`818c85ea66dfad9eca12f8a4247d306b2bee7a51374ab905c52f3d9818591800`
(323 inputs). Only the bundle type declaration changes against the measured
diagnostic source `6bde4999`. The existing prototype flags still guard the type;
no public API, validation, invariant, quota, cancellation or worker bound changes.
Matched native builds, fixed controls and unchanged full reports determine
retention. Raw evidence is retained in ignored `.artifacts/bundle-reference/`.

Matched x86_64 Release layout probes observe the value bundle and its optional
at 160 bytes, versus **8-byte references** for the candidate. The `LintSink`
value shrinks from 256 to 104 bytes, all at 8-byte alignment. The 8-byte value
does **not** include the referenced heap instance or allocator overhead. These
are type-layout observations, not total-memory or stack-frame savings; timed
service operations include candidate construction and ownership costs.

Both service products are built on the same PowerG5 host/Swift 6.4.3 toolchain,
with identical ten prototype flags, testing enabled, effective pins and matching
interposer identity. Fifty full reports match independent original hashes
(45 candidate default/explicit controls across all five frozen cases and 0/1/2/4
requested workers, plus five baseline reports). Compatibility still has no
native-worker markers. A/A uses six same-baseline-binary processes; label medians
are 104.399 / 104.268 ms, with a 103.547–106.562 ms process-p50 range. This
characterizes variability, not statistical significance or proof of equivalence.
The paired five-case matrix retains existing caps, inventories and controls.


The candidate is **rejected**. Across three paired processes per cell, no
service median improves (milliseconds; median of process p50s):

| Frozen case | Workers | Value baseline | Reference candidate |
| --- | ---: | ---: | ---: |
| native prose analysis 1 MB | 0 | 375.128 | 375.914 |
| native prose analysis 1 MB | 1 | 348.389 | 348.652 |
| native prose analysis 1 MB | 2 | 244.842 | 245.236 |
| native prose analysis 1 MB | 4 | 219.939 | 221.512 |
| native prose composed 1 MB | 4 | 315.359 | 315.884 |
| native prose composed 100 kB | 4 | 31.261 | 31.506 |
| native code composed 100 kB | 4 | 8.139 | 8.221 |
| markdownlint analysis 1 MB | 4 | 105.382 | 106.430 |

Four-worker native analysis is slower in all three pairs. Six A/A plus 48
comparison processes retain the same five frozen inputs, caps, inventories,
controls and direct driver. There is no accepted latency gain, nor an established
cause of the compatibility difference. Neither 200-ms target is closed.

Six additional analysis-probe processes (30 samples, system allocator, not
acceptance timing) observe line-continuation emission at 9.40 / 9.29 ms for
analysis / composition, finding construction at 1.51 / 1.48 ms and unassigned
intervals at 2.50 / 2.53 ms. The latter is below the earlier instrumented struct
observation, but the service experiment does not benefit. These separately run
instrumented intervals do not establish ownership-only savings. All message,
diagnostic, finding and sink counts remain paired: 7395 line-continuation and
2448 flavor attempts; flavor has no fixes, hard-break has no attempts.

The rejected source passes 34 focused Linux Release / 18 Debug tests,
655 flagged Release / 654 normal Debug library/spec tests and three normal tool
controls. CommonMark 652 and GFM 672 protected IDs remain passing. The 50 original
report hashes verify locally as well as on the host. The final result archive
SHA-256 is `778d868cdba187cd8629493cfeac19d2d7cbfb2b44e67c8b5af61f60b8945287`;
all 565 archived file hashes verify locally, including the final restoration
record. No Mac builds/tests run; fresh Mac/TSan/DocC/API/minimum-platform and the
full release campaign remain deferred or open.

The single runtime type change is restored locally and on PowerG5. All 323 local
source inputs match committed `c6d6e9e` / archive `6bde4999` exactly; the native
copy matches all 322 non-resolved inputs plus its separately verified unchanged
native pins. Driver and preserved baseline/reference products remain unchanged.
No extra rebuild is needed to establish identity with the already qualified
retained inputs. Keep the finer analysis-only counters, not the reference type.
Before another ownership/layout experiment, seek evidence locating actual
service CPU cost; the unassigned probe interval alone is insufficient.


## Native service CPU sampling — 21 December 2026

The owner authorizes installing `perf` and `libpfm` on PowerG5. The first
repository install fails with stale mirror 404s; the exact `perf 7.3.6-1` package
is fetched from the official Arch archive, matches the existing repository
SHA-256 and is installed by the owner alongside cached `libpfm 4.14.1-1.1`.
No database refresh, system upgrade, VM/container, service or kernel-setting
change is performed. Swift remains 6.4.3 / x86_64 / Linux 7.3.6-3-cachyos.

Nine captures use the retained `c6d6e9e` source archive `6bde4999` (323 inputs):
three repeats each of native prose analysis, native prose composed and
markdownlint analysis, all 1 MB / four requested workers. The preserved baseline
products from the whole-bundle trial retain their recorded identities, ten
prototype flags and matching interposer. `GMSETZER_ANALYSIS_PROBE` is off.
The pinned direct driver, fixed inventories, prototype receipts, one warmup,
five-second/10,000-iteration cap and 180-second process timeout remain unchanged.
Profiles are diagnostics, not acceptance timings or a new latency comparison.

`perf stat cycles:u` succeeds, but initial recording without explicit user-only
callchains is denied. A fresh smoke test and all nine retained captures succeed
with `--user-callchains -e cycles:u -F 199 --call-graph dwarf,16384`; no elevated
profiling privileges or sysctl workaround is used. Initial failed evidence is
kept separately. All sampling finishes before postprocessing.

Each recording includes the driver and two launches of the benchmark executable.
Mapping records identify the benchmark PIDs. The dominant benchmark PID accounts
for 94.8–97.1% of the two benchmark launches' period-weighted cycles; the smaller
launch and driver are excluded from the following calculation. The selected PID
still includes startup, corpus/document preparation, warmup and output cleanup,
not solely the benchmark's timed region. The analysis case therefore contains
some parser samples. Do not equate these shares to pure analysis latency.

All 14,642 selected samples have nonempty multi-frame callchains, with median
15–16 frames and maxima 39–80. All nine recordings report zero lost samples.
Unresolved leaf addresses account for 5.2–6.6% of selected cycles, overwhelmingly
in libc. Async stack boundaries, optimized/inlined frames and the finite 16-KiB
unwind budget limit attribution; nonempty stacks do not prove complete unwinding.
No additional debuginfo packages are installed.

Local calculation uses each sample's recorded period and the selected PID's
cycle total, rather than the whole-recording denominator shown by `perf report`.
For an inclusive function family, count each sample once even if both an
inlined helper and its wrapper occur. Inclusive and self shares overlap and
must not be added as potential savings. Medians across three captures:

| Selected benchmark CPU-cycle share | Native analysis | Native composed | markdownlint analysis |
| --- | ---: | ---: | ---: |
| `swift_retain` + `swift_release`, self | 17.01% | 16.76% | 11.95% |
| `RecommendedFacts.line(containing:)`, inclusive | 4.75% | 4.22% | 4.02% |
| `Document.children` family, inclusive union | 3.51% | 6.17% | 3.53% |
| unresolved leaf addresses | 5.43% | 5.56% | 5.97% |

A specialized `Array<Node>` element getter is another prominent self-cost site.
These observations support a bounded investigation of repeated line-table and
node-child access/ownership. They do not establish that any particular retain
or release is redundant, or that removing an allocation yields these percentages
as wall-time savings. Compatibility has a different rule mix, with link and
quote-fact work prominent; these profiles do not establish the cause of the old
cross-binary compatibility delta. Both 200-ms targets remain open.

All three original full-report hashes match locally and on the host. Source,
native pins, driver and preserved product identities verify before/after; all
323 local and committed source inputs remain exactly `c6d6e9e`. No runtime or
test changes, builds, new test-suite runs or Mac builds/tests are made. Prior
functional qualification retains its original scope; fresh Mac/TSan/DocC/API/
minimum-platform and the full release campaign remain open or deferred.

Ignored `.artifacts/cpu-profile/` retains raw `perf.data`, symbol/stack reports,
PID mapping/period records, reproducible scripts and the local weighted
calculation with its derived SHA-256 manifest. The complete native profile
archive SHA-256 is
`4404d88f4251f6e111e3e244e65049ad725c3a42781b7bdfdc9ac5d187bdfd97`;
all 157 archived file hashes verify locally. Next test a bounded way to reduce
repeated line-table ownership/access, preserving offsets, line endings, lazy
preparation, cancellation and all report semantics; retain it only after exact
output comparison and unprofiled service measurements.


## Borrowed line-table lookup trial — 21 December 2026

The CPU samples place `RecommendedFacts.line(containing:)` at roughly 4–5% of
native process cycles, spread across table, paragraph-indent, list and boundary
rules. The candidate adds a private borrowing `_read` accessor for the existing
optional line table, used only by the binary-search lookup and only with
`GMSETZER_LINT_PROTOTYPE`. Cold lookup still materializes through the unchanged
`lines` getter; byte ranges, CR/LF/CRLF handling, final empty-line behavior and
lookup comparison/clamping stay unchanged. No new cache, pointer access,
reference representation, dependency, public API or callback is introduced.
Worker-local ownership and prepared COW facts remain unchanged. The nonprototype
source path is verified identical after removing the guarded candidate blocks.
A borrowed accessor permits ownership optimization; it does not prove that the
compiler removes a retain/release or establish useful latency savings.

Three independent expected-offset tests cover mixed endings and UTF-8 bytes,
empty/unterminated documents, boundary/out-of-range queries and isolation from
owned array views and other documents. The trial archive is
`2fe52295f06109c7c07392cba13aad8d41ec0479f1b5e694105ef64ef459ac62`
(324 inputs), compared with the qualified `c6d6e9e` / `6bde4999` baseline.
Raw inputs and work remain in ignored `.artifacts/line-lookup/`. Linux
qualification passes 37 focused Release / 21 Debug tests, 658 flagged Release /
657 normal Debug library/spec tests and three normal tool controls. Fifty full
reports match independent original hashes, including 45 candidate worker/control
combinations. The first six A/A plus 48 paired-case processes are complete.
Three-process median native four-worker analysis changes 219.283 → 218.104 ms;
composition 314.573 → 313.262 ms. Each has a pair in the opposite direction.
This small initial result needs focused repeatability checks before retention.

The matched Release disassembly confirms that a warm candidate lookup branches
past the `lines` getter and its `swift_release`; the baseline calls the getter
unconditionally and releases its owned array after the search. Cold candidate
lookup still uses that getter. This establishes the intended generated-code
change for these Swift 6.4.3 products, not a universal optimizer guarantee or
causal attribution of every cross-binary timing difference.

Twelve additional native A/A controls and twelve paired processes for the two
1-MB services complete after all functional qualification has finished. Inputs,
binaries, matching interposer, controls and caps remain unchanged. The entire
packet has **78 unprofiled processes: 18 A/A controls and 60 comparisons**.
The additional A/A analysis label medians are both 219.677 ms; composed labels
are 315.097 / 316.408 ms. Their process-p50 ranges overlap the measured effect;
A/A is variability evidence, not a significance test. Initial compatibility A/A
label medians differ by 2.097 ms, so the small compatibility candidate difference
cannot establish repair of its earlier cross-binary cost.

| Native 1-MB service, four workers | Initial baseline / candidate medians | Repeat baseline / candidate medians | Median paired delta over six pairs |
| --- | ---: | ---: | ---: |
| analysis | 219.283 / 218.104 ms | 220.201 / 218.235 ms | −1.38 ms (−0.63%) |
| composed | 314.573 / 313.262 ms | 315.884 / 313.786 ms | −1.97 ms (−0.62%) |

Five of six pairs improve for each native service, including all three additional
pairs. The initial remaining medians are 31.392 → 31.130 ms for native prose
composition at 100 kB, 8.155 → 8.163 ms for native code composition at 100 kB,
and 104.399 → 103.547 ms for compatibility at 1 MB. Native analysis at zero/one/
two workers changes 376.439 → 373.555, 347.603 → 347.079 and
243.270 → 243.663 ms. This is a small directional benefit in the measured
native four-worker services, with mixed individual pairs and meaningful noise;
no universal speedup, formal statistical significance or precise ownership-only
wall-time attribution is claimed. All observed RSS ceilings pass (512 MiB at
1 MB, 256 MiB at 100 kB).

**Retain the private borrowing lookup behind the existing lint prototype flag**,
with the three offset regressions. Its warm generated path changes as intended
and the small native service benefit repeats; the 200-ms goals and compatibility
cost attribution remain open. No new cache or representation experiment is
retained. Before another broad ownership change, follow the CPU evidence for
node-child access and its actual callers, with the same exact-output and
unprofiled service gates.

Source/pin/driver/private-product checks pass after both cohorts. All 324 local
inputs still match the frozen candidate. Fifty original report hashes and all
686 archived file hashes verify locally. Archive SHA-256:
`53c58274e087b1e285cba849e0572f5a66d14c8fe8192b1a80320fb60525456b`.
Raw measurements, source archives, scripts and disassembly stay under ignored
`.artifacts/line-lookup/`; local derived summaries and their SHA-256 manifest
record the paired calculations. Normal builds retain the original lookup path.
No Mac builds/tests run; fresh Mac/TSan/DocC/API/minimum-platform and the full
release campaign remain deferred or open.


## Borrowed child-link traversal pilot — 21 December 2026

The next bounded hypothesis targets `Document.children(of:into:)`, whose family
appears in about 3.5% / 6.2% of the earlier native analysis/composed CPU cycles.
Those inclusive shares are not predicted wall-time savings. A private borrowing
node subscript, gated by the existing lint prototype flag, is used only for the
first-child/next-sibling reads in that shared helper. Bounds checks, scratch
clearing/reuse, sibling order, public signatures, node payloads and stored
representation remain unchanged; normal source projection is verified identical.
No new cache, pointers, dependency or relaxed validation is introduced.

Two added document regressions use a validated tree whose sibling order differs
from flat storage order, and check caller scratch reuse, leaves and owned result
isolation. The trial source is
`247bf36872b0eb2f18ddbe58cfd3edab5271229ae16df7aaf2c8c820eec0b1cc`
(324 inputs), against qualified `74f4494` / source `2fe52295`. Its preserved
baseline service products remain pinned. Three document tests, four tool
controls, six original-report comparisons and six unprofiled pilot processes
on PowerG5 gate further qualification. No result or retention is claimed yet;
no Mac builds/tests run. Raw work stays in ignored `.artifacts/child-links/`.
The three document tests and four tool controls pass. Before any report or
latency run, the interposer identity guard rejects reuse of the older baseline
products against the new build. No pilot timing is collected from that attempt.
Preserve its identities and rebuild the exact baseline source with the same
current settings; proceed only with identical interposer binaries in both arms.


The matched baseline rebuild passes four auxiliary controls, after which both
arms use the same interposer identity. Six original reports match locally and
on the host. The unprofiled pilot (one process per arm/case, all 1 MB / four
requested workers) observes 218.759 → 219.939 ms native analysis,
313.262 → 315.097 ms native composed and 103.350 → 105.513 ms compatibility.
This six-process pilot is not a robust estimate of a regression or its cause;
it provides no gain to justify broader qualification.

More decisively, both child-traversal functions have byte-identical generated
machine code between matched products: 305 bytes for the scratch helper and
314 bytes for its convenience wrapper. The baseline already reads the link
fields without the hypothesized node-payload ownership copies here. The private
borrowing subscript therefore does not produce the intended code improvement.
**Reject the runtime trial** and do not run the prepared full matrix/suites for
this ineffective change. Look instead at temporary child-index arrays in the
actual callers, preserving traversal order and caller-owned scratch semantics.

All runtime sources match qualified `74f4494` again locally and on PowerG5.
Keep only the two topology/scratch regressions. Three final normal Linux Debug
document tests pass on that retained runtime. Prior 658 flagged Release / 657
normal Debug library/spec qualification remains attached to the original
`74f4494` test set/runtime; no fresh full suite, minimum-Swift, TSan, Mac, DocC,
API or full release acceptance is claimed for the expanded test set. Bounds,
public API, dependencies, worker/page/cancellation and logical payload limits
remain unchanged. Both 200-ms targets and compatibility cost attribution stay
open; the native 5-MB boundary remains its separately approved known limitation.

The retained source archive is
`3537a0578ababce867f37c366ceab7babe3f471ceb40689ccc6bc87f1857660e`
(324 inputs; only `DocumentTests.swift` changes against `74f4494`). Native checks
match all 323 non-resolved inputs plus unchanged platform pins, driver and
preserved product identities. All observed pilot RSS peaks stay below 512 MiB.
The result archive SHA-256 is
`febdef9ffab4ff59d97b53c704add28cbf8a7ffe1927af35bd119731364e823e`;
all 101 archived file hashes verify locally, including the source restoration,
function-byte comparison and final tests. Raw candidate/retained source archives,
logs, scripts, reports and disassembly remain ignored. No Mac builds/tests run.


## Child-index allocation at lint callers — 21 December 2026

Retained after qualification against `0aa3109` (325 inputs, source archive
`599ad44e`). Earlier CPU samples identify list checkbox/indentation facts,
paragraph boundaries, reference protection and table-line construction among
child-array callers. Those older overlapping shares form the hypothesis, not a
predicted saving. The rejected borrowed-link helper is not repeated.

Five private analysis implementations now follow validated first-child/sibling
links where callers only need the first child, a second-child check, or a single
forward pass. Paragraph boundaries keep sorted unique parents but no longer
store per-parent child arrays or allocate a two-index array for every seen pair:
each pair belongs to exactly one visited parent in a validated tree. Ancestor
budget steps, pair cancellation checks, source geometry and finding/fix order
remain. Reference protection retains last-child-first stack order, skips
code/HTML/custom descendants, and reuses a local stack across eligible groups;
no cache survives construction. Public validation, signatures, dependencies,
worker/page/payload limits and frozen inputs stay unchanged. These private
changes apply in normal and prototype builds; both have correctness evidence.

Two deliberate regression tests use reversed flat storage with remapped valid
links/token owners, compare findings/fixes/completeness and inspect ordered table
lines. Independent counts cover checkbox casing, single versus multi-block
empty items, duplicate markers and paragraph adjacency. Cross-group reference
fixtures preserve nested reference images and code protection without leaking
scratch into later groups. The first new fixture mistakenly selected paragraph
word-count instead of blank-line spacing and failed its independent count.
Correct only that selector before any service timing; preserve initial source,
archive and logs. No runtime change or benchmark sample is hidden by the fix.

Qualified candidate archive SHA-256:
`abb80ad3a4045e94dd3003a6de8e31ddd4c20143676e44e731c1e4fbaa6e4d05`
(326 inputs). Both service products are freshly built on PowerG5 / Linux x86_64 /
Swift 6.4.3 with the same ten flags; matching interposers and source/pin/driver/
private-product identities verify before/after. The corrected 31 focused
prototype Debug rule tests pass. Focused tools pass 29 Release / 18 Debug tests,
five analysis-recorder tests and three normal default controls. Full normal
Release and Debug each pass 666 library/spec tests (653 + 13), protecting all
652 CommonMark and 672 GFM IDs. Six pilot and fifty main full reports match their
independently frozen original hashes, including worker/headings variants.

Six pilot processes support extending to the 54-process focused matrix. Its
three independent comparison processes per arm/cell observe:

| 1-MB service, four requested workers | Baseline (ms) | Candidate (ms) | Median change |
| --- | ---: | ---: | ---: |
| Native analysis | 214.434 | 211.550 | −1.35% |
| Native composed | 308.543 | 303.563 | −1.61% |
| Compatibility analysis | 103.285 | 101.057 | −2.16% |

All three pairs improve in each of these cells. Native analysis at 0/1/2 workers
changes 370.672 → 360.448, 342.360 → 332.661 and 238.813 → 236.716 ms.
Small native prose/code composition changes 31.228 → 31.113 /
8.348 → 8.290 ms. All eight cell medians fall; 23 of 24 main pairs improve,
with one opposite small-prose pair. Small differences may include run variation;
do not claim a universal speedup. Six identical-executable compatibility A/A
controls have group medians 101.057 / 101.450 ms. The cohort does not establish
repair of the older compatibility cost attribution or a default parallel API.

Rounded allocation counts are stable across the three main processes:
native analysis 1,618K → 1,489K (about 8% fewer), composition
1,907K → 1,778K, compatibility 412K → 372K. These are allocation counts,
not peak resident memory or an attribution to one edit. All frozen focused RSS
ceilings pass; the largest observed cell is 396.7 MiB under its 512-MiB ceiling.
Neither native 200-ms target is closed, and no budget/input/known 5-MB boundary
changes.

**Retain the complete caller-allocation cohort.** The 60 unprofiled processes
include six pilot processes and 54 qualification processes (six A/A plus 48
comparisons). Result archive SHA-256:
`2a2569a9fc626af6a26417696776117934e89aba93f9f2d24beaf076a8b7687b`;
all 623 archived file hashes verify locally, including all 56 original reports.
Raw work stays under ignored `.artifacts/lint-sibling-arrays/`. No Mac builds/
tests, minimum-Swift, TSan, DocC/API, device/concurrent-request or full release
acceptance is inferred. Production adoption, merge and publication remain open.


## Current-source node metadata profile and read trial — 21 December 2026

A fresh CPU packet qualifies profiling source `48fe3a2` / archive `abb80ad3`
(326 inputs), using its preserved qualified service products and matching
interposer. No source transfer/build, tests, installation, kernel change or Mac
execution is needed for sampling. Nine user-only `cycles:u` captures (199 Hz,
16-KiB DWARF stacks) cover the same three 1-MB services, three repeats, four
requested workers. Three original reports and source/pin/driver/private-product
identities verify. All 155 result-archive file hashes verify locally; archive
SHA-256:
`75f1369214154e9529f01f83bb423b400d8af3c52edd1e4955e901baa61392e0`.
Raw captures and the local analysis recipe stay under ignored
`.artifacts/cpu-profile-current/`.

The selected benchmark PIDs contain 14,552 samples with zero reported losses.
Median stack depths are 15–16; one single-frame sample, 3.8–6.7% unresolved
leaf cycles and async/unwind/root boundaries limit attribution. Inspect the
benchmark PIDs rather than folding driver/startup processes into rule cost.
Median CPU shares across three repeats are:

| Service | retain/release self | owned Node-array getter self | children family inclusive |
| --- | ---: | ---: | ---: |
| Native analysis | 15.12% | 6.29% | 0.86% |
| Native composed | 14.88% | 5.95% | 3.32% |
| Compatibility analysis | 11.97% | 6.97% | 1.99% |

These are CPU shares, not predicted wall-time savings. Historical child-family
profiles span intervening changes; they are not a paired attribution to the last
caller cohort. The remaining composed child work includes footnote scans.
Node-array element copying is spread across many scalar-read callers, while
full payload reads and finding/projection ownership also remain. Do not retry
the unchanged earlier child-link borrowing helper or rejected message layouts.

The retained metadata-read cohort adds four package-private Document readers for
kind, source range, first child and next sibling. Their ordinary checked array
indexing stays inside SetzerSyntax; no unsafe pointer, unchecked index, storage
change, public API or relaxed validation is introduced. Mechanically replace
142 matching scalar-only expressions across 40 analysis files, preserving each
receiver/index expression and all control flow. Leave full Node/payload reads
and nested index expressions untouched. A script verifies each resulting
analysis file equals exactly that transformation of the baseline; every other
source input remains unchanged apart from the four Syntax readers.

Candidate archive SHA-256:
`ff96a9b58e9cf68042013ddcbb97cccf190e098cd2e6e68a6780d86227b64373`
(326 inputs, 41 runtime files changed). Fresh matching service products, the
existing focused controls, code-generation inspection, six pilot reports/processes and the complete focused qualification
now pass. Range/link helper code contains direct field loads, explicit negative
and upper-bound checks and traps; no owned Node-array getter or
`swift_retain`/`swift_release` entry calls appear in these scalar helpers.
Returning a custom kind still owns its name as required. No test mirroring a
trivial getter is added: existing noncanonical sibling, reference, list, metric,
arbitrary-byte and full-suite fixtures qualify behavior.

The 34 focused prototype Debug tests pass, along with 29 Release / 18 Debug tool
tests, five analysis-recorder tests and three normal default controls. Normal
Release and Debug each pass 666 library/spec tests (653 + 13), keeping all
652 CommonMark and 672 GFM IDs protected. Fifty-six full reports match the
independently frozen original hashes, including worker/headings variants.
Source/pin/driver/private-product checks and equal interposer hashes verify
before/after. The unchanged helper outputs and every bound are retained; no
validation, cancellation, quota, dependency or public 1.x API changes.

Three independent unprofiled comparison processes per arm/cell observe:

| 1-MB service, four requested workers | Baseline (ms) | Candidate (ms) | Median change |
| --- | ---: | ---: | ---: |
| Native analysis | 210.895 | 208.404 | −1.18% |
| Native composed | 304.087 | 301.203 | −0.95% |
| Compatibility analysis | 101.122 | 99.418 | −1.69% |

All three pairs improve in these cells. Native analysis at 0/1/2 workers is
360.448 → 357.040, 332.136 → 330.039 and 236.978 → 233.701 ms.
Small native prose composition is 31.212 → 30.769 ms; code composition is
8.229 → 8.225 ms, effectively unchanged within run variation, with two opposite
pairs. All eight cell medians fall, but only 22/24 pairs improve; do not claim a
universal gain. Six compatibility A/A controls have group medians
100.991 / 100.925 ms (range 99.090–101.384 ms). The current-source CPU packet
above precedes this candidate; no fresh post-change CPU attribution or repaired
historical compatibility/default-adoption gate is claimed.

**Retain the complete checked metadata-read cohort.** Sixty unprofiled processes
include six pilot processes and the 54-process matrix (six A/A plus 48
comparisons). All focused RSS ceilings pass; largest observed cell is 377.5 MiB,
below its 512-MiB ceiling. Reduced copying does not establish a general peak-RSS
or allocation-count saving. Neither native 200-ms target is closed.
Result archive SHA-256:
`af34fd642898a1e3069e5eacbd3a26d6783885c3c031a40c1b575650e72da924`;
all 627 archived file hashes verify locally under ignored
`.artifacts/node-scalar-reads/`, including the transformation/codegen/bounds
proofs and all 56 original reports. No Mac builds/tests, minimum-Swift, TSan,
DocC/API, device/concurrent-request or full release acceptance is inferred.
Merge, production adoption and publication remain open.

## Shared structural index trial — 21 December 2026

The final bounded optimization before the
[1.1 delivery checkpoint](release-1.1-readiness.md) reuses the already demanded
RecommendedFacts structural index for LintWalk queries. Previously directive
discovery built a second by-kind traversal before recommended-rule facts built
their own parent/index tables. Select reuse only when a runnable recommended
rule is present or the walk already owns recommended/prepared facts. Keep the
minimal lazy traversal for legacy/custom-only runs.

The views have different custom-subtree contracts: recommended facts enter
footnote definitions, while directive/legacy queries keep every custom body
opaque. Filter footnote descendants through the existing parent table, memoize
ancestor results within a kind query, and cache the resulting opaque view.
Unknown custom bodies already remain opaque in both views. No new global
cache, prepared-snapshot layout, public API, quota, cancellation observer,
dependency or input/budget change is introduced. Existing workspace/worker fact
owners remain private.

Baseline: `ef7783f`, source archive
`ff96a9b58e9cf68042013ddcbb97cccf190e098cd2e6e68a6780d86227b64373`.
Candidate archive:
`6d1887c4785bb5de763ad60dc73977f494b692960c9cbf95d6f1514f9f7c0d9c`
(326 inputs; two runtime files and two tests in one existing test file changed).
Independent small tests cover nested footnotes/unknown custom bodies, repeated
kind queries and a footnote-body comment that must not suppress a later root
finding. The 64 focused prototype Debug tests and six original pilot reports
pass on PowerG5 / Swift 6.4.3. Complete focused qualification also passes:
29 Release / 18 Debug tool tests, five analysis-recorder tests, three normal
default controls and normal Release/Debug each **668 tests** (655 + 13).
All 652 CommonMark and 672 GFM IDs remain protected. Fifty-six full reports
match independently frozen original hashes across worker/headings variants.
Source/pins/driver/private-product checks and matching interposer hashes verify
before/after. Raw evidence stays under ignored `.artifacts/shared-structure-index/`.

The focused measurement matrix is complete: six pilot processes plus 54
qualification processes (six A/A controls, 48 comparisons). Three independent
comparison processes per arm/cell observe:

| 1-MB service, four requested workers | Baseline (ms) | Candidate (ms) | Median change |
| --- | ---: | ---: | ---: |
| Native analysis | 208.273 | 203.031 | −2.52% |
| Native composed | 301.990 | 294.650 | −2.43% |
| Compatibility analysis | 99.549 | 92.537 | −7.04% |

Native analysis at 0/1/2 workers is 356.778 → 351.797,
330.301 → 323.748 and 234.750 → 227.803 ms. Small native prose/code
composition is 30.802 → 30.179 / 8.262 → 8.102 ms. All eight cell medians
and all 24 corresponding pairs improve in this packet. Compatibility A/A group
medians are 99.484 / 99.353 ms (range 99.156–99.615 ms). All measured RSS ceilings
pass; maximum observed high water is 400.8 MiB, below the applicable 512-MiB
ceiling. This does not establish a general memory saving or close either
native 200-ms target.

**Retain the bounded index-reuse candidate.** Result archive SHA-256:
`e74287db08defcdac0f9e3afa67ffd0c91848ead3d3df3da6955db1e6a0aa056`;
all 617 archived file hashes verify locally, including both source capsules and
all 56 original reports. This closes the last speculative optimization packet
before production-integration/acceptance work. No current Mac/minimum-Swift,
TSan, DocC/API, Apple-target, independent-client, concurrent-request or full
35-case release acceptance is inferred. Public synchronous execution remains
serial; prototype adoption, merge and publication remain open.
