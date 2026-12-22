# Native parser phases and unchanged-snapshot experiment

This is the P4 continuation of [parallel lint analysis](parallel-lint-analysis.md).
The branch remains `perf/parallel-lint-prototype`; public parsing/analysis defaults,
the frozen corpus, all 168 native rules and numeric release budgets are unchanged.
The parser-throughput branch is not merged or used as an implementation source.

## Diagnostic method

`GMSETZER_PARSER_PROBE` enables a development-only parser entry and trace. The
ordinary parse entry remains the oracle. The diagnostic inline/transform loops
copy this repository's serial loops with clocks and direct counters; reconcile
them whenever the original loops change. No external parser implementation is
used. `ParserDocumentSnapshot` explicitly encodes every public document field:
source, node payload/range/segments/topology, token roles/ranges/owners/order,
diagnostics, fallback literals and rendering policy. Strings use exact UTF-8;
only unordered dictionary keys are sorted. Comparison/export is untimed.

The `ParserPhaseProbe` verifies the complete native composed scope against the
existing release workload. For measurement, it prepares corpus/parser/context/
configuration outside iterations, keeps the seed document alive, performs one
warmup and five samples per fresh process, and clears a holder of returned
results explicitly to observe their destruction. Temporary cleanup inside calls
is included in their timings; output destruction excludes the retained seed and
configuration. Three processes per variant/size alternate order. Index, outline,
workspace-snapshot and analysis phases use the same services as the frozen case.
This is a fixed-iteration diagnostic, not BenchmarkTool acceptance timing.

The first packet uses native PowerG5 / Swift 6.4.3, the system allocator, no
`LD_PRELOAD` and no Benchmark malloc interposer. Linked libraries are recorded.
It runs 36 fresh profiling processes / 180 samples at nominal 100 KB and 1 MB:
ordinary/instrumented parsing with serial/four-worker analysis, ordinary
parse-only and syntax-off parse-only. The latter is a diagnostic ablation; it
never replaces the fully collected target path. Separate verification confirms
its complete semantic document equals the collected document after removing
only tokens. Four full composed reports match the retained original serial
reports; all frozen inventories match. Source, binary and pins match before and
after. Raw data and source receipt: ignored `.artifacts/parser-phases/`, candidate
tar SHA-256 `7268d9df4896fae3c3f0305bc162c5c11b321fdda0d042d439b651ea05d52135`.
An initial UTF-8 counter compile error is preserved separately and excluded.

## Initial result and architecture decision

The 1-MB input is 1,000,130 bytes, 114,312 final nodes and 75,398 tokens. It
produces 2,433 inline jobs over 480,459 projected bytes. The median job is about
2.47 microseconds; the largest observed per-parse job maximum is represented in
the raw job summaries (median maximum about 13.4 microseconds).

| Diagnostic phase, 1 MB | Median ms |
| --- | ---: |
| Ordinary parse call, serial-analysis process | 192.358 |
| Instrumented parse call | 196.674 |
| Block initialization and line scan | 0.785 |
| Block parse, inclusive | 29.366 |
| Block final build/validation, inside block parse | 3.013 |
| Pre-inline transforms | 38.212 |
| Inline phase, inclusive | 38.315 |
| Reference and custom-rule preparation, inside inline phase | 7.017 |
| Inline kernel only, inside inline phase | 6.085 |
| Inline emission, including item syntax work | 7.212 |
| Item syntax work, inside emission | 2.115 |
| Inline final build/validation | 4.117 |
| Post-inline transforms | 87.804 |
| Source index / document index / outline | 0.789 / 1.329 / 0.968 |
| Returned composed-output destruction | 5.094 |

These are medians, with explicitly nested intervals. Do not add inclusive and
nested rows. The block interval also includes nested block work; the token
ablation includes consequences for validation/transforms, not only token writes.
The instrumented parse is about 2.2% slower here; recorder/return overhead is
part of that difference. Ordinary parse-only is 190.234 ms with tokens and
105.813 ms without them. That 84-ms difference is not an allowed target change.
At 100 KB, instrumented block/inline/pre-/post-transform medians are about
3.075 / 3.622 / 3.706 / 7.843 ms; kernel work is only 0.635 ms.

**Decision: do not build an inline worker pool for this corpus now.** Even an
ideal fourfold acceleration of the six-ms kernel saves only about 4.6 ms.
Transform handling occupies about 126 ms; investigate repeated whole-snapshot
work before adding fragment scheduling/remapping. The standalone service totals
use a different allocator/method from BenchmarkTool and must not be used as a
new release verdict or directly compared with earlier BenchmarkTool medians.

## Unchanged-snapshot prototype

`GMSETZER_SNAPSHOT_PROTOTYPE` adds a private, immutable, checked-Sendable marker
to each validated Document construction. Value copies preserve it. The two
post-construction mutation paths—runtime diagnostics and rendering policy—give
changed copies a fresh marker. Reconstructing an equivalent document still gets
a fresh marker. No public identity/session API or external capability declaration
is added; this is a package-internal proof about immutable value state.

Every transform callback still executes in the original order. Only when its
result carries the input's exact marker can the parser avoid the redundant
source/kind/token-preservation checks: all observable fields are the same. A
rebuilt or modified result continues through every original check and rejection
path. No identifier-based trust or assumption that `@Sendable` means pure is used.
The footnote numbering transform returns its original snapshot when its computed
index has no cited notes, instead of constructing the same validated tree again.
Its index calculation and behavior for cited notes remain unchanged.

The diagnostic transform loop also separates callback and boundary-check times,
including per-transform keys and unchanged/checked/rejected counts. The new
private identity allocation could affect unrelated analysis/small inputs; the
focused comparison therefore includes an analysis-only control, compatibility,
100-KB prose/code and the full 1-MB composed service. Measurements retain both
serial and existing four-worker analysis paths. All builds/tests/probes end
before BenchmarkTool sampling; comparator exports use separate processes.

The second source receipt is ignored `.artifacts/parser-snapshot/inputs.json`,
candidate tar SHA-256 `c11fc9c6194f29eea1681f816405570c7187bf9489272572340fd696d16e0519`.
The previous source and copied executables are retained before reusing the owned
build directory. The old profile locator alone no longer proves the live source
still contains that earlier implementation.

## Intermediate measurement and completed no-change coverage

The first snapshot packet (`c11fc9c6` archive above) passes 655 library/spec tests
in Debug/Release on macOS and Linux, 22 focused Release tests on both hosts and
17 macOS ThreadSanitizer tests. Default flag-off Debug/Release retain all 654
tests; six DocC archives and the 1,545-declaration API check pass. The unflagged
Release development tool also builds and runs without testable module imports.
All protected 652/672 IDs remain passing. The source's minimum Swift 6.2/OS and
M2 execution are not newly qualified.

Its separate 48-process BenchmarkTool comparison uses unchanged inventories,
three alternating repetitions, copied original controls and per-variant copied
malloc interposers; source/binary/pin hashes match before and after. Unlike the
standalone profiles it uses the usual benchmark allocator/counters. Comparator
exports remain in separate processes. Raw data: ignored
`.artifacts/parser-snapshot/`; old source/products are preserved.

| Frozen case, ms | Original serial | Original four-worker analysis | Snapshot serial | Snapshot + four-worker analysis |
| --- | ---: | ---: | ---: | ---: |
| Native prose composed, 1 MB | 582.484 | 525.074 | 511.181 | 453.509 |
| Native prose composed, 100 KB | 53.412 | — | 47.251 | 43.909 |
| Native code composed, 100 KB | 12.173 | — | 11.035 | 10.240 |
| Native prose analysis, 1 MB (control) | 376.439 | — | 377.225 | 321.389 |
| Compatibility analysis, 1 MB (control) | 104.137 | — | 103.743 | 104.202 |

Largest sampled process/descendant high water is 348.53 MiB. These five focused
cases do not qualify the full 35-case release matrix. Analysis controls show no
material marker-layout regression in this sample. The 1-MB composed reduction
is about 71 ms for either analysis route; it is not a twofold whole-service gain.

The finer callback/guard counters identify four transforms, including the math
fence conversion. In this packet three return their exact input, but math still
rebuilds it despite converting no block. Instrumented four-worker parsing is
about 130.7 ms: pre-inline work 5.7 ms, post-inline 54.3 ms, with about 35.0 ms
still spent in the math boundary checks. Footnote callback work is about 13.7 ms;
math callback work about 5.5 ms. This evidence extends the same mechanism to math,
instead of introducing a parser worker pool.

The final prototype returns the input when math's already computed `converted`
set is empty. No node/fallback/token value has changed in that case, and the
alias loop could append nothing. Actual math conversions still construct and
validate a new result and use every original boundary check. A regression checks
all four unchanged transforms and a real math conversion requiring full checks.
Final source archive SHA-256:
`c59aa19994c518e333e81289b78d07f33a651037f1b91fc994a16bd3c3b28395`;
raw source/test/measurement receipts are in ignored `.artifacts/parser-snapshot-final/`.
The original and intermediate controls are copied before reusing the owned build
directory; elapsed measurement/source scopes remain separate.

## Final qualification and recovery checkpoint — 19 December 2026

This records the pre-reboot observation; the persistent-rebuild section below
supersedes the recovery status with a completed, independently recorded rerun.

The complete four-transform source passes all 655 library/spec tests in Debug
and Release on macOS, including protected 652/672 IDs; all 23 focused Release
tests and 18 ThreadSanitizer tests pass without a reported race. Six final
flag-off DocC archives and the unchanged 1,545-declaration API check pass. The
normal unflagged development tool builds and completes a public-path smoke run.
No runtime dependency or public library API was added.

The Linux job advanced through both full library suites, 23 focused tests,
full-document/report verification and all 36 profiler processes into the paired
BenchmarkTool measurements. Its final profiler row was read directly: at 1 MB
with four-worker analysis, instrumented parse-call is 90.782 ms, pre-/post-inline
work 5.695 / 15.260 ms, callback work 21.023 ms and boundary-check work zero.
Four transforms return their unchanged snapshot; zero are rejected. The callback
work still executes. These live-read values are diagnostic observations, not a
recovered final benchmark summary or a new exact-source release verdict.

## Persistent rebuild and final decision — 19 December 2026

PowerG5 became reachable after reboot, but all four owned `/tmp` workspaces had
been cleared. The unfinished retrieval cannot establish whether the old final
51-process run completed. It is not counted as evidence. The locally retained
three exact source archives, native pins and independently saved document/report
hashes were used for a fresh paired comparison in an owned persistent home
subdirectory. No new host, environment, tool installation or system setting was
introduced. Raw source/build/sample/verification receipts and the locator live
under ignored `.artifacts/parser-snapshot-reboot/`; these new samples are not
pooled with the pre-reboot measurements.

The baseline is the archived P4 source without snapshot recognition; the middle
control has identity/footnote handling without the final math no-change return.
Each stand is rebuilt with the same native dependency pins, Swift 6.4.3, kernel
7.3.6-3-cachyos and jemalloc 5.4.0. Saved executables and per-variant malloc
interposers retain their own hashes/library search paths. The original source
and current final source remain reproducible from local archives; the final
305-file input set matches local commit `8e79553`.

All 655 Debug/Release library/spec tests and 23 focused Release tests pass on the
fresh Linux build. Four complete parser/document/report comparisons and ten
frozen report comparisons match the previously saved expected SHA-256 values;
syntax-off semantic controls and all inventories pass. All 304 non-resolved
inputs, dependency pins, candidate/control products and benchmark driver remain
unchanged before/after. The successful run has 36 profiling processes / 180
samples and **51 separate BenchmarkTool processes**, three alternating fresh
processes per selected variant/case, one warmup, five-second/10,000-iteration
limits and the original 180-second timeout. Hash receipts, complete raw process
values and verification are recovered locally.

| Frozen case, ms | Baseline serial | Baseline four-worker analysis | Middle four-worker | Final serial | Final four-worker analysis |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native prose composed, 1 MB | 582.484 | 525.861 | 452.198 | 473.694 | 416.285 |
| Native prose composed, 100 KB | 53.805 | — | — | 44.007 | 40.305 |
| Native code composed, 100 KB | 12.182 | — | — | 10.494 | 9.757 |
| Native prose analysis, 1 MB (control) | 379.585 | — | — | 377.225 | 321.913 |
| Compatibility analysis, 1 MB (control) | 102.892 | — | — | 104.792 | 105.710 |

For 1-MB composition the final snapshot lifecycle reduces serial service wall
time by about **18.7%**; with the existing analysis workers the reduction against
the corresponding baseline is about **20.8%**. The combined final four-worker
path is about **28.5%** below the baseline serial service. These are observed
paired diagnostic changes, not a near-twofold whole-service gain. The small
compatibility movement (about 1.8–2.7%) still warns against interpreting tiny
changes; the approximately 109-ms composed gain is materially larger. The
analysis-only control shows no material serial marker-layout regression here.

Composed allocation traffic falls from about 480 to 429 MB/operation serially,
and 499 to 448 MB with workers, while request counts stay roughly 1.970 million
and 2.108 million respectively. Serial 1-MB composed process/descendant high water
is 178.52 MiB versus baseline 185.00 MiB; final four-worker peak is **355.05 MiB**
versus baseline four-worker 342.64 MiB. Fresh Python wrappers measure Linux
`RUSAGE_CHILDREN` high water, not summed process-tree RSS. The original 512-MiB
case ceiling is not exceeded in this scope, but the complete memory matrix is
not qualified. The parallel 100-KB native-code figure is below ten ms on this
host; serial remains 10.494 ms. This neither qualifies M2 nor the frozen
synchronous API through an async substitution.

The final standalone/system-allocator profiles put ordinary 1-MB parsing at
85.258 ms and the instrumented parse at 91.424 ms. Its fixed instrumentation now
adds about 7.2%, so do not equate profile totals with BenchmarkTool. All four
unchanged callbacks still execute (about 20.994 ms); redundant boundary-check
work is zero for this input. Pre-/post-inline stages are about 5.681 / 15.288 ms;
the actual inline kernel remains about 6.054 ms. Returned composed-output cleanup
is about 5.190 ms. Nested intervals and medians must not be added as independent
phases. Against the earlier approximately 192-ms ordinary parse, these separate
profiles support the attribution to transform lifecycle; the paired whole-service
benchmarks above establish its end-to-end effect.

**Decision: keep the unchanged-snapshot lifecycle; do not introduce parser
workers for this six-ms kernel.** It benefits the existing synchronous service
shape as well as the analysis prototype, with exact public output parity in the
checked scopes. It remains build-flagged pending integration/minimum-Swift/M2
qualification. Public defaults are unchanged. The next substantial target is
analysis (about 322 ms even with workers), especially fact preparation and
ordered validation/commit/report assembly. Profile those costs before choosing
another architecture change; avoid another parser/worker-count tuning round.
The 200-ms native targets and full 35-case release verdict remain open. No
source push, PR, tag or publication has occurred.

## Reproduction

```sh
swift test --package-path Tools -c release -j 4 \
  -Xswiftc -DGMSETZER_PARSER_PROBE -Xswiftc -DGMSETZER_LINT_PROTOTYPE \
  -Xswiftc -DGMSETZER_SNAPSHOT_PROTOTYPE \
  --filter '(ParserPhaseProbeTests|ParallelLintPrototypeTests|LintReportSnapshotTests)'
Tools/.build/release/ParserPhaseProbe 1000000 verify 4 1 /tmp/new-parser-verification
Tools/.build/release/ParserPhaseProbe 1000000 phases 4 5 /tmp/new-parser-phases
```

Modes `baseline` and `phases` execute the full composed scope; `parse-only` and
`syntax-off` execute parsing only. Worker `0` is synchronous original analysis,
`4` the existing internal async prototype. `verify` performs full comparisons
and binary exports in a separate process. Build with enable-testing when using
`swift build` directly with internal flags. The default unflagged tool supports
ordinary public paths; instrumented modes require their explicit flag.

The qualification and persistent-rebuild checkpoints above distinguish the
completed source scopes and the pre-reboot run whose final data was lost. No full 35-case release campaign, minimum-Swift/OS or
M2 device acceptance, source push, PR or publication is implied by these probes.
