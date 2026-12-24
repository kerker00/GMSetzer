# Parser techniques: integration and qualification

## Scope and evidence

Owner authorization, 21 December 2026: review the supplied
`GMSetzer-cmark-Techniken.md` and implement useful recommendations step by step.
That note reports older M2 observations, not current Linux measurements or
additive savings. At the start of integration, the preserved
`feature/parser-throughput` branch had eight commits beyond its merge base and
was 230 commits behind the then-recorded `origin/main`. Its execution artifacts
must not be merged into the current tree. This repository's own source changes
were ported selectively in the qualified stages below. Do not copy implementation
from cmark or another parser. The owner retains merge/publication decisions.

**Branch retirement, 24 December 2026:** the owner authorized deleting the old
local branch at `52dee26` without creating a new archive. The retained ports
`00c55a3`, `d48c174` and `0aa3109` are on `main` and included in 1.1.0; the
original eight-commit history was not merged wholesale. No remote branch or
additional worktree existed. This retirement adds no new performance evidence.

Keep the public 1.x API, invalid-UTF-8/NUL repair, source ranges/segments, tokens,
diagnostics, callback behavior and protected 652 CommonMark / 672 GFM IDs.
Publicly supplied trees and snapshots exposed to callbacks remain validated;
every returned parser tree must have passed complete validation. No external
runtime dependency or Foundation enters the core. PowerG5 is the validation
host; no Mac builds/tests are authorized at this checkpoint.

## Ordered decisions

| Recommendation | Current assessment | Action |
| --- | --- | --- |
| Integrate the existing throughput work | Useful own implementation; old branch needs adaptation | Port source/test changes in qualified stages, excluding execution archives |
| Fixed emphasis working storage | Fifteen slots with a bounded marker/flanking/residue key | Retained in stage 1 from own `dbb9803` / `11d0273`; explicit bounds precondition retained |
| Compact links and builder child indices | Preserve every optional link value and public read-only access | Retained in stage 1; optional-value/equality/rejection fixtures and 128 → 112-byte stride verified |
| Smaller initial inline reservation | Keep amortized growth for large leaves | Retained in stage 1 from own `3c2171c`; both ordinary and instrumented loops updated |
| Internal block draft and canonical reuse | Can avoid an intermediate public snapshot without weakening the final check | Retained stage 2 from own `4861a6d` / `11d0273`, retaining validated callback fallbacks |
| Remove duplicate tree validation | Only safe through that private handoff | Retained for the pure-core handoff; public `Document` validation and callback boundaries stay intact |
| Eliminate a redundant trigger scan | Block recognition does not necessarily inspect every text byte | Reprofiled: retain the plain-text prescan; stage 3 avoids extra canonical/code-info scans before trigger rejection |
| Validate UTF-8 once then decode unchecked | Whole-source validity alone does not establish a safe portable unchecked Swift string constructor or all derived-buffer invariants | Preserve replacement decoding; reconsider only with a supported implementation and independent evidence |
| 256-entry classification | Current byte sets already cover 256 values; a larger lookup table is not automatically faster | Avoid duplicating existing classification without a demonstrated hotspot |
| Unchecked hot-loop indexing | Not needed for the initial integration | Keep checks; require separate focused evidence and fuzzing before reconsideration |
| Input-slice public text payloads | Changes `NodeData.text(String)` semantics/API | Defer to an explicit 2.0 API decision |
| Generated scanners, copied line buffers, per-node classes | No demonstrated need; clash with current representation/tooling advantages | Do not adopt |

## Stage 1: bounded storage

The prepared cohort ports fixed delimiter scratch, packed link presence and
indices, compact private builder last-child slots, and a twofold rather than
threefold initial inline-tree reservation. Geometric reserve growth remains.
No parsing rule, tree-validation entry point or frozen benchmark input changes.
Both inline loops use the same capacity choice. New regression fixtures cover
nil/negative/extreme link values and complete core/fallback snapshots, including
malformed UTF-8, NUL, CRLF and syntax collection.

Linux correctness, full snapshots, normal parser timings and the existing
focused lint-service receipts must qualify the cohort before retention. Record
whole-cohort results; do not attribute a combined gain to an individual change.
Current status: normal Linux Release and Debug each pass 661 library/spec tests,
including the two added throughput regressions. All 32 complete document
snapshots and 32 HTML outputs match the current baseline across both grammars,
syntax on/off, mixed inputs, malformed UTF-8/NUL and structural fixtures.
Node stride falls from 128 to 112 bytes (size 121 to 112, alignment eight).

Twenty-four unprofiled normal parser processes (three per arm/case) observe
CommonMark 100-kB medians 3.119 → 3.019 ms and 1-MB 36.340 → 34.963 ms;
GFM 100-kB 3.758 → 3.656 ms and 1-MB 45.056 → 44.859 ms. These are current
Linux cohort measurements, not a C comparison or attribution to one substep.
Flagged qualification also passes: 662 Release / 661 normal Debug library/spec
tests, 29 focused Release / 18 Debug tool tests, five parser-probe and five
analysis-recorder tests, and 50 independently frozen full-report hashes. The
ordinary 661-test Release/Debug runs above are separate normal builds. Protected
652 CommonMark and 672 GFM IDs remain unchanged.

The initial matched service matrix has six A/A plus 48 comparison processes.
Four-worker native 1-MB analysis medians change 218.497 → 215.089 ms;
composition 313.262 → 308.019 ms. Compatibility changes
105.382 → 103.219 ms; this does not establish repair of its older cross-binary
cost or satisfy the full acceptance campaign. At 0/1/2 workers native analysis
changes 371.982 → 368.837, 347.865 → 343.409 and 243.139 → 239.862 ms.

Because initial 100-kB service cells look slower, twelve native A/A controls and
twelve additional paired processes recheck those cells after all tests finish.
The prose repeat medians are 31.490 → 31.326 ms; its six-pair pooled medians
are both 31.441 ms, with mixed signs. The code repeat is
8.192 → 8.323 ms; all six code pairs are slower, with a median paired cost
of 0.150 ms (1.82%). Keep this explicit tradeoff: the small code service remains
under its existing 10-ms ceiling, while measured normal parsers and large
native services benefit. Do not claim a universal speedup or no regressions.
No inputs, quotas, validation rules or ceilings change.

**Retain stage 1 as a complete storage cohort.** The 102-process packet contains
24 normal parser processes, 54 initial flagged service processes and 24 small-case
checks. It is not a full release campaign. An execution-script directory collision
after the 50 reports is corrected before any service timing begins; prior tests
and reports remain retained. Matching interposers and source/pin/driver/private
product hashes verify before/after. All observed focused service RSS ceilings pass.

The qualified source archive is
`72cfe4b589c0fee7a18e633d0aeda74b1b090486e53767b3cbe42e857e5539ef`
(325 inputs). Result archive SHA-256:
`7fdd7bfb5b4fccb4e33db0b20100bf205de13192e88b783dcbb36a91b8ab07f0`;
all 882 archived file hashes verify locally, including 64 exact parser/HTML
comparisons and 50 original reports. Raw evidence stays under ignored
`.artifacts/parser-techniques/`. No Mac builds/tests run; API/DocC/minimum-Swift/
race and full release acceptance retain their separate open scope.

## Stage 2: private draft and validated boundaries

Retained on the task branch after stage 1 commit `00c55a3` and fresh
Linux qualification on PowerG5 / Swift 6.4.3 / x86_64. The 325-input source archive is
`b2d7aaac1973c8bc7fe804071b46317a7d429473fe94e4a19feec3048ce5a87b`.
The own draft implementation is adapted to the current token arena and both
parser/probe loops. Only the built-in CommonMark path without custom block rules, pre-inline transforms or
inline-rule callbacks may defer block-text decoding and avoid publishing an
intermediate `Document`. A complete check still precedes every returned snapshot
and any post-inline callback. Other selected callbacks keep the validated route.

The draft is immutable. Replacing nodes drops any previously validated snapshot;
`build()` always performs complete validation. Reuse an existing validated tree
only when its node order, rendering policy and code-info/text contents make the
ordinary inline rebuild a true no-op. Preserve token owners and canonicalization
after legal reordered transforms. New tests must reject invalid final drafts and
check decoded, validated documents on both callback boundaries. Do not remove
UTF-8 repair or general array checks as part of this stage.

Five targeted throughput regressions and full normal Linux Release/Debug each
pass (651 library + 13 specification/corpus tests per configuration). All 32
complete document snapshots and 32 HTML outputs match stage 1 byte for byte;
Node stride remains 112 bytes. Flagged Release passes 665 library/spec tests,
normal Debug repeats 664; focused tools pass 29 Release / 18 Debug tests,
five parser-recorder and five analysis-recorder tests. The parser recorder
preserves complete ordinary/instrumented snapshots for all 1,324 specification
inputs. Protected example IDs remain 652 CommonMark and 672 GFM. Fifty original
full-report hashes match; matching interposers and source/pin/driver/private
product hashes verify before/after.

The first 24 normal parser processes observe CommonMark 100-kB medians
3.021 → 2.728 ms and 1-MB 34.931 → 30.441 ms (9.7% / 12.9% lower);
GFM 100-kB 3.654 → 3.713 ms and 1-MB 44.794 → 44.073 ms. Six small GFM
A/A controls plus six additional paired processes confirm a small cost:
repeat medians 3.666 → 3.693 ms, pooled six-pair medians 3.658 → 3.703 ms,
all six pairs slower. Keep this explicit 0.045-ms / 1.23% tradeoff. Rounded
CommonMark 1-MB allocation counts fall about 38K → 31K; these are allocation
counts, not peak resident memory or an attribution to one substep.

The 54-process flagged matrix observes native four-worker 1-MB analysis
216.793 → 214.303 ms and composition 308.806 → 305.922 ms. Analysis at
0/1/2 workers is 369.361 → 369.623, 342.622 → 342.884 and
240.255 → 239.337 ms. Small prose/code composition is
31.425 → 31.277 / 8.274 → 8.159 ms. Compatibility analysis is slightly
slower, 103.219 → 103.940 ms; its six A/A controls range
102.236–103.678 ms. Do not claim a universal gain, causal improvement to
analysis-only code, repair of the old compatibility attribution, or closed
200-ms targets. All focused service RSS ceilings pass (largest observed cell
398.1 MiB, under its 512-MiB ceiling). Normal parser registration has a different
RSS scope and does not establish those service ceilings.

**Retain stage 2 with the documented small-case tradeoffs.** The 90-process
packet has 24 initial normal parser processes, 54 service processes and 12 GFM
checks. Raw evidence stays under ignored `.artifacts/parser-techniques-draft/`.
Result archive SHA-256:
`d5dc88c28a4ba57eda724559da5b4f2ce8005b95bcb898f8626a65b1c72950d4`;
all 789 archived file hashes verify locally. No Mac build/test runs.

A separate 20-observation instrumented diagnostic covers mixed CommonMark/GFM,
plain CommonMark and native prose (five observations each), preserving complete
ordinary/probed snapshots. Median trigger-scan intervals are 0.881 / 2.992 /
0 / 3.128 ms; mixed parse-inclusive intervals are 31.949 / 44.496 ms and native
86.815 ms. These include recorder overhead and are not acceptance timings;
inclusive intervals must not be added. The new broad canonical-tree check also
precedes trigger rejection. First move that pure, cheaper rejection ahead of
canonical-order traversal and code-info inspection, then measure fresh binaries.
Do not add another whole-source/block scan solely to eliminate the inline scan.

## Stage 3: reject inline work before canonical scans

Retained after stage 2 commit `d48c174`. Move only the pure trigger
predicate ahead of canonical-order traversal and code-info inspection in the
shared reuse helper; leave rule/policy guards first. Every predicate, decoding
operation and final validation remains. The ordinary and probed loops share
this helper. A comment-only correction reattaches the existing UTF-8 contract
to public `parse(bytes:)` rather than the intervening private property.

The 325-input source archive is
`599ad44ee974f8c297668cf82d0b688df6f436fbef22daabba9dc1760fe636f9`.
Compare fresh normal candidate products against a fresh stage 2 baseline,
with matching interposers and source/pin/driver hashes. Initial reuse of the
preserved baseline is rejected before any benchmark process starts because
the interposer hash differs. Preserve that attempt and rebuild the baseline
with the same normal configuration; retained candidate products remain pinned. Complete normal Release/Debug each pass 664 tests; all 64 baseline parser/HTML
outputs match. All three default tool tests pass in each arm. Nine flagged parser-recorder/control tests pass, including complete
ordinary/instrumented snapshots for all 1,324 specification inputs. The same
20-observation diagnostic also passes. No full service timing/report matrix is repeated
for this pure guard-order/comment correction; stage 2 retains its own scope.
Do not claim universal gains for arbitrarily reordered callback snapshots or
substitute instrumented intervals for normal acceptance timings.

Twenty-four normal benchmark processes compare the corrected source with the
fresh stage 2 baseline, with three independent processes per arm/case:

| Normal parser | Stage 2 baseline (ms) | Guard correction (ms) | Median change |
| --- | ---: | ---: | ---: |
| CommonMark 100 kB | 2.748 | 2.718 | −1.1% |
| CommonMark 1 MB | 30.556 | 30.130 | −1.4% |
| GFM 100 kB | 3.705 | 3.633 | −1.9% |
| GFM 1 MB | 44.040 | 43.221 | −1.9% |

All twelve matched pairs improve. These are fresh within-stage comparisons;
do not add stage percentages or claim a new C comparison. The small GFM
tradeoff from stage 2 prompted this correction; its current baseline comparison
now improves. Service timings and fifty-report verification still refer to the
stage 2 source, not a fresh service campaign on this correction.

Instrumented mixed CommonMark/GFM preparation medians are 0.339 / 0.423 ms;
trigger-scan medians remain 0.909 / 3.166 ms, and native prose 3.228 ms.
Retain the per-leaf prescan and plain-tree fast path. Whole-block trigger
classification needs a separate design and measured benefit; block recognition
does not already inspect every text byte. Plain instrumented parse-inclusive
median is 1.581 ms, versus the earlier separate 1.485-ms observation; no matched
normal plain-text campaign or universal performance improvement is established.
Inclusive recorder intervals include overhead and must not be added.

Source/pin/driver/private-product checks pass before/after, including a final
check after the flagged controls. Both normal products use the same interposer.
Result archive SHA-256:
`935b2521c26f1beefbb1e4ccf2e19c52be3f43a9d5ed9883d0743797c84a7dae`;
all 220 archived file hashes verify locally under ignored
`.artifacts/parser-reuse-guards/`. Preserve the initial stopped attempt and
refresh receipt; no timing was taken with mismatched interposers. No Mac build,
minimum-Swift/API/DocC/race or full release acceptance is inferred.

## Remaining gates

The note's claimed percentages and C ratios are not acceptance predictions.
Fresh platform/minimum-Swift/API/DocC/race and full exact-source release gates
retain their original scope and approval requirements. Do not raise ceilings,
change fixtures or treat parser-only timings as composed-service acceptance.
