# Native analysis phase attribution

Status: diagnostic implementation and first native measurement completed on
19 December 2026 on `perf/parallel-lint-prototype`. This packet selects the next
experiment; it does not introduce another runtime optimization or establish
performance acceptance. The [parser experiment](parser-phases.md) retains its
separate BenchmarkTool comparison and source identity.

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

## Decision and next experiment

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
Reject a candidate with no material whole-service gain. No speedup for this
proposed pipeline has been measured, and it is not implemented by this packet.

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
