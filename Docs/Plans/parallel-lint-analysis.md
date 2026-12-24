# Parallel lint analysis: implementation plan and session handoff

**Owner release decision, 21 December:** further optimization and production
integration of this prototype are deferred. Prepare 1.1 with the existing
synchronous public path and explicit performance limitations, following the
[release decision](release-1.1-readiness.md). Experiments and measurements below
remain historical evidence. The supported 1.1 execution path stays synchronous;
its release does not depend on another optimization packet.

**Merge, 22 December:** the work is in main through [PR #92](https://github.com/kerker00/GMSetzer/pull/92)
(`314f2eb`); the former task branch is removed. All experimental worker controls
remain unsupported/private and public execution stays synchronous. Follow the
[1.1 release record](../Validation/Release/1.1.0.md) for completed qualification
and remaining main/tag/publication gates. Dated packets below retain their scope.

Status: P0 baseline recorded; PR #89 merged as `68b2109`. An internal
build-flagged P1–P3 pilot is implemented on `perf/parallel-lint-prototype`.
The initial four-rule measurements require broader coverage before production
integration. The broad window/streaming experiment now has separate native qualification
and 1/2/4-worker measurements: about 14.5% / 10.2% observed time reduction for
1-MB analysis/composed, with higher memory and remaining one-worker overhead.
Keep the mechanism experimental; rework before public integration.
The follow-up common-fact preparation stage has a separate final-source native
comparison: four-worker 1-MB analysis/composed service improves by about 7.1% /
5.8%, with exact outputs preserved. The 200-ms targets remain open; see the
[analysis packet](analysis-phases.md) for source, controls and memory limits.
As of 20 December, a text-only duplicate projector is implemented and locally
qualified behind a separate flag (31 focused Release / 21 TSan tests). Its native
comparison is complete: 31 Linux tests, 20 original full-report matches and 42
measurement processes. Allocation traffic falls about 11.6% / 8.5% for 1-MB
analysis/composition, but wall time changes only about 1.0% / 0.5% and RAM peaks
are mixed. Retain it as an experimental allocation candidate; the latency targets
remain open. The analysis packet records exact sources and controls.
The follow-up metric-derivation stage is now implemented and measured behind
`GMSETZER_METRIC_FACTS_PROTOTYPE`: ordered parent projection/cache/budget work
overlaps at most three pure lexical workers with batches capped at 256 roots.
Its 37 focused Release tests pass on macOS/Linux, 27 macOS TSan tests pass, and
42 native measurement processes preserve 20 full original reports. Compared
with remeasured `0e43d44`, four-worker 1-MB analysis/composition is 286.261 /
381.420 ms versus 295.698 / 394.527 ms (about 3.2% / 3.3% less observed time).
Controls vary too; composed RSS and allocation traffic rise slightly. Keep this
modest stage experimental and next attribute broad-rule/window critical-path
costs. The 200-ms targets and existing acceptance gates remain open; see the
[metric packet](analysis-phases.md#bounded-metric-derivation--20-december-2026).
A separately flagged shared ascending rule queue now improves four-worker 1-MB
analysis/composition to **271.057 / 368.050 ms**, versus remeasured `95304e8`
at 286.786 / 383.779 ms (about 5.5% / 4.1% less observed time). The same sixteen-job
window and four-worker global bound remain. Qualification includes 39 focused
macOS/Linux Release tests, 29 macOS TSan tests, 20 original reports and 42 native
measurement processes. Composed peak RSS rises from 353.39 to 380.21 MiB; measured
ceilings still pass. Retain the queue experimentally, with strided scheduling
selectable, and next target work inside expensive rules. The 200-ms targets and
remaining release gates stay open; see the
[scheduling packet](analysis-phases.md#shared-rule-scheduling-experiment--20-december-2026).
The next prepared-message experiment reaches **257.425 / 353.894 ms** for
four-worker 1-MB analysis/composition, against remeasured `dfeb7db` at 271.581 /
368.050 ms (about 5.2% / 3.8% less observed time). It shares only job-local
invariant stream messages; original edits, validation and logical quotas remain.
Qualification includes 43 focused macOS/Linux Release tests, 33 macOS TSan tests,
20 original reports and 42 native measurement processes. Inactive controls also
change allocations, so a same-binary enabled/disabled measurement is the next
attribution step before integration; word repetition is still unchanged.
Retain the candidate behind its separate flag. The 200-ms targets and remaining
gates stay open; see the
[message packet](analysis-phases.md#prepared-stream-messages-experiment--20-december-2026).
The same-binary message ablation is now complete: 47 native Release tests,
45 original full-report matches and 48 measured processes with verified controls
and identical products. Off/on four-worker 1-MB analysis is **271.057 / 258.081
ms**, composition **367.002 / 354.157 ms** (about 4.8% / 3.5% less time).
Serial/compatibility allocation controls agree; active operations save about
4 MB and 44–45 thousand requests, explaining only part of the preceding
cross-binary allocation change. Two-worker timing is covered in this focused
packet. Retain message preparation experimentally and next address word
repetition; see the
[ablation packet](analysis-phases.md#same-binary-message-ablation--20-december-2026).
A separately flagged bounded word-ID counter now reaches **242.745 / 337.904
ms** for four-worker 1-MB analysis/composition, against its same-binary original
kernel at 257.294 / 353.894 ms (about 5.7% / 4.5% less time). Message preparation
is fixed on. Qualification includes 52 focused macOS/Linux Release tests,
38 macOS TSan tests, 45 original reports and 48 measured processes. Original
fold/cache/work limits and first-occurrence ranges remain; composed peak RSS
rises from 357.83 to 374.36 MiB, within the measured ceiling. Retain the kernel
experimentally, with its oracle selectable. The next checkpoint refreshes phase
attribution on that source; earlier intervals alone do not locate its critical
path. See the [word packet](analysis-phases.md#bounded-word-repetition-counters--20-december-2026).
The current-source phase refresh is complete: 56 focused macOS/Linux Release
tests, 42 macOS TSan tests, 96 diagnostic processes/480 samples and 17 original
report/eight document matches. Current four-worker 1-MB inclusive intervals are
about 23 ms metrics, 18 ms duplicates and 116 ms broad windows; final report
validation is 0.24 ms. Composition still includes about 86 ms parsing. These are
overlapping system-allocator diagnostics, not new service measurements; recorder
overhead is about 4.6% / 5.2% for analysis/composition. That checkpoint selects an
explicit allowlist for the six pure `CompletionRule` heading checks in the same
bounded pool, preserving callbacks, generated/project barriers and logical commit.
Their roughly 17-ms serial envelope is an opportunity to test, not predicted
savings. See the [refresh packet](analysis-phases.md#current-source-phase-refresh--20-december-2026).
The six-heading allowlist is now implemented behind its own prototype flag.
Qualification passes 59 focused macOS/Linux Release tests, four further macOS
recorder tests and 49 macOS TSan tests, plus macOS library/spec/docs/API checks.
Forty-five full reports retain original hashes. In 72 native measured processes,
four-worker 1-MB analysis/composition reaches **235.536 / 330.564 ms**, against
the preserved previous binary at **243.401 / 339.476 ms** (net 3.2% / 2.6% less
time). The same-binary switch effect is larger, 6.5% / 4.8%, because the new
disabled route itself costs about 8.4 / 7.6 ms more. Gross allocation traffic
rises about 9 MB / 120 thousand requests, and one worker regresses about 2.8%;
measured peak-memory ceilings still pass. Retain the heading experiment and next
isolate its representation/parent-page bookkeeping cost using the same three-way
controls. Do not credit the full switch difference as net gain or declare either
200-ms target passed. See the [heading packet](analysis-phases.md#bounded-completion-heading-workers--20-december-2026).
The PowerG5-only follow-up isolates the per-item three-ID array in stream
eligibility, after rejecting a typed parent-page trial for unchanged allocation
traffic. Direct ID checks retain behavior and remove roughly 9 MB / 119–120
thousand requests per 1-MB operation. In 96 native measured processes, old/new
heading binaries each have headings off/on. Four-worker 1-MB analysis/composition
with headings on is **230.031 / 326.894 ms**, against fresh preserved controls at
**235.405 / 331.350 ms** (about 2.3% / 1.3% less time). All measured RSS ceilings
pass; peak memory is mixed. Linux qualification passes 63 focused Release,
24 focused Debug, 655 flagged Release / 654 normal Debug library/spec tests,
three normal tool controls and 45 full-report matches. Fresh macOS/TSan/DocC/API
runs are deferred under the owner's request; details are recorded in the
[stream packet](analysis-phases.md#stream-eligibility-allocation-experiment--20-december-2026).
Retain the direct checks and next refresh focused four-worker phase attribution
before selecting another kernel/window change. The 200-ms targets remain open.
The focused PowerG5 refresh on `d4abb301` is complete: four probe tests,
12 diagnostic processes/60 samples, two report and one document hash matches.
Broad windows remain about 123 ms (136 jobs, 15 windows, 249 paired pages),
metrics 23–26 ms, duplicates 17 ms and parsing 86.6 ms. These are overlapping
system-allocator until-return diagnostics, with about 7.4% / 4.9% recorder
overhead, and do not replace service timings. Next isolate stream emission and
parent commit costs. A fully local assistant with 7B/8B models is installed;
its completed Swift ownership reviews are incorrect and rejected. Technical
operation is verified, but independent Swift optimization is not qualified;
no model-proposed runtime edit is accepted. See the
[focused packet](analysis-phases.md#focused-current-source-profile-and-local-assistant--20-december-2026).
The owner has since stopped the local AI experiment. Its expanded-budget queue
and model processes are stopped; no proposal is applied. Retain the tools/raw
evidence and resume local-model work only on a new owner request. Continue
assistant-led stream/commit investigation with builds/tests on PowerG5.
The next focused page-cost diagnostic is complete: 24 Linux Release tests,
654 normal Debug library/spec tests and 12 processes/60 samples preserve two
original reports and one composed document. The previously unmeasured per-page
translation check totals about **2.4 ms** per sample; finding validation and
suppression each remain below 1 ms. These overlapping recorder intervals do not
replace service timings. Preserve the checks and test resolving the audited
concrete stream kernel once per producer, outside the node loop. See the
[parent-page packet](analysis-phases.md#parent-page-cost-attribution--20-december-2026).
The concrete per-stream candidate is implemented and its 48-process native
comparison observes four-worker 1-MB analysis/composition at **225.968 / 321.913
ms**, against fresh preserved `d4abb301` controls at **230.949 / 325.583 ms**
(about 2.2% / 1.1% less time). The untouched serial control improves 0.8%, so
do not attribute the entire cross-binary difference to dispatch. Gross 1-MB
allocations are effectively unchanged, RSS is mixed and all measured ceilings
pass. Both 200-ms targets remain open. See the
[concrete-stream packet](analysis-phases.md#concrete-per-stream-kernels--20-december-2026).
Qualification passes 63 focused Linux Release / 17 Debug tests, 655 flagged
Release / 654 normal Debug library/spec tests and 45 original full-report
matches; three normal tool controls and final source/product/archive checks also
pass. Retain the representation experimentally. Next isolate stream traversal
and diagnostic/fix construction with lower-overhead attribution; the existing
per-finding recorder sums do not establish that split. Fresh macOS/TSan/DocC/API
checks remain deferred under the PowerG5-only preference.
The next batched stream diagnostic is complete on PowerG5: 29 focused Release /
five Debug tests, 654 normal Debug library/spec tests, 18 processes/90 samples,
four original report and two document matches. Recorder overhead drops to about
1.5% / 1.0%; service timings remain 225.968 / 321.913 ms. Emission excluding sink
admission accounts for roughly 7.1 ms line continuation and 6.0 ms flavor, versus
about 2.6 / 2.8 ms active remainder. Next test bounded job-local flavor feature/
target message preparation, retaining original rendering, arguments, overrides,
fallbacks and logical charges. Do not equate that 6-ms remainder with predicted
savings. See the [batched stream packet](analysis-phases.md#batched-stream-cost-attribution--20-december-2026).
Bounded flavor-message preparation is implemented under the existing message
flag (at most nine variants per effective target). In 48 paired native processes,
four-worker 1-MB analysis/composition is **219.677 / 315.884 ms**, against fresh
preserved controls at **225.837 / 321.651 ms** (2.7% / 1.8% less observed time).
The serial-control median agrees; the initial compatibility case regresses
1.6%; a six-process recheck gives 104.071 / 106.299 ms (about 2.1% slower), with
varying individual pairs. Six further diagnostic processes/30 samples
reduce flavor emission excluding sink admission from about 6.0 to 1.3 ms without
changing attempt/page counts. Full arguments, overrides, localization, original
fallbacks and logical charges remain. See the
[flavor-message packet](analysis-phases.md#bounded-flavor-message-preparation--20-december-2026).
Qualification passes 65 focused Linux Release / 18 Debug, 655 flagged Release /
654 normal Debug library/spec tests, three normal tool controls and 45 service /
two diagnostic original full-report hashes plus one composed document. Final
source/pin/driver/product identities and all 549 archived file hashes verify.
Retain the cache experimentally, with its inactive compatibility cost open before
integration. Next isolate that cost, testing a compact immutable message payload
as a representation hypothesis. Both 200-ms targets and the full exact-source
release campaign remain open; fresh macOS/TSan/DocC/API stays deferred.
On 21 December the owner requests source preparation only, without PowerG5 or
builds/tests. A compact flavor-payload draft replaces the bundle's inline
target/dictionary fields with one optional immutable `Sendable` reference.
Only one runtime file changes against `f37627f`; layout, correctness and timing
remain unverified, and the previous compatibility issue stays open. Next perform
the documented functional checks and a matched three-source timing comparison
when execution is permitted. See the [compact draft](analysis-phases.md#compact-flavor-payload-draft--21-december-2026).
The subsequent offline audit confirms compatibility rules do not enter native
stream workers; archived on-markers only select options. Source assertions for
the inactive worker route are prepared in the existing control test, unexecuted.
The future comparison must include diagnostic bridge `662c61b` and an A/A control
to separate cache representation from other code-generation/run effects. No
builds, tests, new measurements or PowerG5 access are performed in this step.
PowerG5 execution is subsequently reauthorized. The compact draft is functionally
checked but **rejected**: bundle/sink sizes fall by 16 bytes, while matched native
analysis rises from 219.939 to 222.036 ms and composition from 315.884 to 316.408
ms. Compatibility changes only 106.365 to 106.037 ms, below the A/A label-median
difference. Runtime is restored to `f37627f`; retain the added control assertions.
The 42-process packet and 54 original report matches do not establish the cause
of the compatibility cost or close either 200-ms target. See the
[native qualification](analysis-phases.md#compact-flavor-payload-native-qualification--21-december-2026).
Trial checks pass 34 focused Linux Release / 18 Debug, 655 flagged Release /
654 normal Debug library/spec tests and three normal tool controls. Eight final
Release tests pass on the restored `f37627f` runtime, retaining only the control
assertions and documentation. All 533 archived file hashes verify. No Mac builds/
tests run. Next target actual native finding-construction cost, preserving every
validation/invariant; the compact-layout hypothesis is rejected as a latency fix.
Finding-construction attribution now passes 23 focused Linux Release / five
Debug tests, 654 normal Debug library/spec tests and two original report/one
document hashes. Twelve processes/60 samples locate about 1.4 ms in the unchanged
line-continuation finding initializer and 0.4 ms in message selection, leaving
3.3–3.4 ms unassigned within emission. The whole old 7-ms envelope is not
constructor cost. The subsequent whole-bundle immutable reference experiment
is **rejected**: native analysis 219.939 → 221.512 ms, composition
315.359 → 315.884 ms; none of eight service medians improves. Its 54 processes
include six A/A controls; 50 reports match original hashes. Qualification passes
34 focused Release / 18 Debug, 655 flagged Release / 654 normal Debug library/spec
tests and three normal tool controls. All 565 archive hashes verify. Source is
restored locally and on PowerG5 to qualified `c6d6e9e`; finer analysis-only
counters remain. Both 200-ms targets and compatibility cost attribution remain
open. Seek actual service CPU attribution before another ownership/layout trial.
See the [finding-construction packet](analysis-phases.md#finding-construction-attribution--21-december-2026)
and [rejected whole-bundle experiment](analysis-phases.md#whole-prepared-message-reference-experiment--21-december-2026).
Native service CPU sampling subsequently completes on unchanged `c6d6e9e`:
nine user-only captures of three frozen 1-MB services / four requested workers,
using owner-installed `perf`/`libpfm`. All 14,642 selected benchmark samples have
multi-frame stacks; zero losses are reported, with 5.2–6.6% unresolved leaf
cycles and finite/async unwind limits. Native analysis/composed show about 17%
self cycles in retain/release and 4.75% / 4.22% inclusive line lookup. These are
overlapping process CPU shares, including startup/warmup/cleanup, not predicted
latency savings. Three original report hashes and all 157 archive hashes verify;
source/pins/driver/products remain unchanged. No builds or test-suite reruns;
no Mac builds/tests.
Next investigate bounded line-table ownership/access, then exact outputs and
unprofiled service benefit. See the [CPU-sampling packet](analysis-phases.md#native-service-cpu-sampling--21-december-2026).
The bounded borrowed line-table lookup is now retained behind the existing
lint prototype flag (`2fe52295`, 324 inputs); default lookup source is unchanged.
Warm generated code skips the owned getter/release. Six pairs per native 1-MB
service / four workers give median paired changes of −1.38 / −1.97 ms
(about 0.6%), with five improving pairs each. The 78-process packet includes
18 A/A controls; mixed pairs and noise limit attribution. Qualification passes
37 focused Release / 21 Debug, 658 flagged Release / 657 normal Debug
library/spec tests, three normal tool controls and 50 original report hashes.
All 686 archive hashes and final identities verify; RSS ceilings are preserved.
No Mac builds/tests run. Both 200-ms targets and compatibility cost attribution
remain open. Next inspect CPU-supported node-child access/callers; preserve all
output, worker and acceptance constraints. See the [borrowed lookup packet](analysis-phases.md#borrowed-line-table-lookup-trial--21-december-2026).
The shared child-link traversal borrowing pilot is subsequently **rejected**:
both traversal functions already compile to identical machine bytes. A rebuilt
baseline restores matching interposer identity before any timing; six processes
provide no gain, six original reports match and all 101 archive hashes verify.
Runtime sources match `74f4494` again on both hosts. Retain two topology/scratch
tests only (`3537a057`, 324 inputs); three final Linux Debug document tests pass.
No broad qualification or Mac builds/tests run for this rejected change. Previous
full-suite evidence retains its original source/test-set scope. Next inspect
temporary child-index arrays at the CPU-supported callers, rather than rewriting
already optimized link reads. See the [child-link pilot](analysis-phases.md#borrowed-child-link-traversal-pilot--21-december-2026).

Current remaining P0/release work: close the native 200-ms service targets;
resolve compatibility cost attribution; qualify any final production adoption
and the exact-source full acceptance campaign (separate approval); and complete
fresh Mac/TSan/Swift-6.2/DocC/API, device and concurrent-request acceptance when
resources permit. The approved native 5-MB limitation is not a passed full-input
gate or a reason to alter frozen inputs/ceilings. Prototype commits remain branch
work, not a published 1.1 release.
The owner's subsequent parser-techniques request explicitly broadens the next
source work beyond lint-only optimization. Follow the [parser integration plan](parser-techniques.md):
selectively port the existing own throughput work, preserve public/final and
callback validation, qualify new source on PowerG5, and keep old M2 estimates
separate from current composed-service results. The first bounded-storage cohort
is retained: 128 → 112-byte Node stride, 661 normal Release/Debug and 662 flagged
Release tests, 64 exact parser/HTML comparisons and 50 original reports. A
102-process packet measures normal CommonMark 1 MB at 36.340 → 34.963 ms;
native four-worker analysis/composition at 218.497 → 215.089 /
313.262 → 308.019 ms. Repeated small-code cost is +0.150 ms (1.82%), below its
10-ms ceiling; no universal gain or completed acceptance is claimed. All 882
archive hashes verify. The private-draft stage is retained after fresh Linux qualification: 664 normal
Release/Debug / 665 flagged Release tests, 64 exact parser/HTML comparisons,
50 original reports and both recorder suites pass. CommonMark 1 MB improves
34.931 → 30.441 ms; native four-worker composition observes
308.806 → 305.922 ms. Small GFM parsing costs 0.045 ms (1.23%) more and
compatibility analysis observes 103.219 → 103.940 ms. All 789 result hashes
verify across 90 focused processes. The following pure guard-order/comment
correction passes 664 normal Release/Debug tests, 64 complete output comparisons
and nine flagged parser-recorder/control tests. Twenty-four fresh normal parser
processes observe CommonMark 1 MB 30.556 → 30.130 ms, GFM 100 kB
3.705 → 3.633 ms and GFM 1 MB 44.040 → 43.221 ms; all twelve pairs improve.
All 220 archive hashes verify after the pre-timing interposer refusal and fresh
matching baseline. Earlier service/50-report evidence keeps its stage 2 source
scope. Retain the per-leaf prescan; any new block classification needs separate
measured justification. Existing native 200-ms, resource, publication and
full-campaign approval constraints remain.
The subsequent [lint caller-allocation cohort](analysis-phases.md#child-index-allocation-at-lint-callers--21-december-2026)
is retained: normal Linux Release/Debug each pass 666 tests, 31 focused
prototype Debug tests, 29 Release / 18 Debug tool tests, five recorder tests and
three default controls pass. All 56 original reports match. Sixty unprofiled
processes observe four-worker native analysis/composition at
214.434 → 211.550 / 308.543 → 303.563 ms and compatibility at
103.285 → 101.057 ms. All eight medians fall; 23/24 pairs improve, with one
opposite small-prose pair. Native-analysis allocations fall about 8%; no
universal gain or completed acceptance is claimed. All frozen RSS ceilings and
623 archive hashes verify. Source is `abb80ad3` (326 inputs); preserve the
pre-timing test-selector correction. Both 200-ms targets and the deferred
platform/adoption/release gates remain open.
The next [current-source profile/read trial](analysis-phases.md#current-source-node-metadata-profile-and-read-trial--21-december-2026)
profiles `48fe3a2`: 14,552 selected benchmark samples, no reported loss, three
original matching reports and 155 verified archive hashes. Owned Node-array
getters remain a 6–7% self-cost family in that pre-change source. The checked
metadata-read cohort is retained after transformation/codegen/bounds checks,
666 normal Release/Debug tests per configuration, 34 focused prototype Debug
tests, 29 Release / 18 Debug tool tests, five recorder tests and three default
controls. All 56 original reports match. Sixty unprofiled processes observe
four-worker native analysis/composition 210.895 → 208.404 /
304.087 → 301.203 ms and compatibility 101.122 → 99.418 ms. All eight
medians fall; 22/24 pairs improve, with two opposite tiny code-heavy pairs.
All frozen RSS ceilings and 627 archive hashes verify. Source is `ff96a9b5`
(326 inputs). No universal gain, fresh post-change CPU attribution or closed
200-ms/platform/adoption/release gate is claimed.
The final bounded [shared-index trial](analysis-phases.md#shared-structural-index-trial--21-december-2026)
is retained: source `6d1887c4` (326 inputs), 668 normal Release/Debug tests per
configuration, 64 focused prototype Debug tests, 29 Release / 18 Debug tool
tests, five recorder tests and three default controls. All 56 original reports
match. Sixty unprofiled processes observe four-worker native analysis/composition
208.273 → 203.031 / 301.990 → 294.650 ms and compatibility
99.549 → 92.537 ms. All eight cell medians and 24/24 pairs improve; all RSS
ceilings and 617 archive hashes verify. Custom/footnote opacity, private fact
ownership and bounds remain unchanged. Both 200-ms targets and adoption/platform/
full-release gates remain open. The later owner decision defers further production execution changes and
performance acceptance; prioritize [1.1 release preparation](release-1.1-readiness.md).
Historical checkpoints below retain their original observation dates.
Prepared on 18 December 2026 for a new session. Project documentation is English;
communicate with the owner in German. This file is the restart entry point.

## 1. Owner objective and agreed next action

Finish GMSetzer 1.1 against its existing correctness and performance requirements.
The owner is dissatisfied with a sequence of small optimization PRs that do not
close the release blockers. Prioritize a material measured improvement, not a
large collection of individually plausible cleanup tasks.

The owner agreed to investigate a larger architecture change:

1. Prepare shared immutable analysis facts.
2. Give bounded workers their own mutable rule/scratch/result state.
3. Prototype execution with **1, 2 and 4 workers**.
4. Commit results in the existing logical order and compare complete outputs
   against the serial implementation.
5. Measure preparation, execution, merging, latency and peak memory together.
6. Separately profile block versus inline parsing before designing parser
   concurrency. Analysis concurrency alone cannot be assumed to close the
   composed-service target.

The latest request is to write this plan and resume implementation in a **new
session**. Do not start the runtime refactoring as part of saving the handoff.
A factor near two is an experimental ambition, not a measured prediction. Four
cores do not imply a fourfold gain. For illustration only, 25% serial work and
75% perfectly parallel work cap four equal workers near 2.3x before overhead.
The actual parallel fraction has not been measured.

Suggested opening instruction for the next session:

> Bitte lies AGENTS.md, CLAUDE.md und Docs/Plans/parallel-lint-analysis.md.
> Prüfe zuerst PR #89 und den Arbeitsstand. Setze dann den Plan für den
> begrenzten Parallelisierungsprototyp mit 1/2/4 Workern fort. Behalte alle
> bestehenden Ergebnisse, Grenzen und Release-Ziele bei. Keine weitere Runde
> kleiner Optimierungs-PRs ohne belegten Nutzen für die offenen Ziele.

## 2. Repository and branch checkpoint

The Git repository is `Setzling/GMSetzer`, **not** its parent `Setzling` directory.
On the owner's current machine it is:
`/Users/markus/Documents_off/GrafixMafia/Setzling/GMSetzer`.

Last checked state before writing this plan:

| Item | Verified state |
| --- | --- |
| Active branch in the normal owner checkout | `perf/native-prose-costs` |
| Pushed head | `3fd7bbcd8f2034427eae36bdacfe60c2773f4542` |
| Runtime implementation at that head | `a805d3c` plus documentation-only changes |
| PR | [#89](https://github.com/kerker00/GMSetzer/pull/89), **OPEN**, owner has not merged it at this checkpoint |
| Exact-head CI | [50335116125](https://github.com/kerker00/GMSetzer/actions/runs/50335116125), **all five jobs successful** at `3fd7bbc` |
| Working tree before this plan | Clean; this plan may create a later documentation-only commit |
| Last merged optimization | PR #88, merge `5026ceb`, reviewed source `ca0644d` |
| Published version | Still 1.0.0; 1.1 release preparation/publication not completed |

PR #89 contains these commits before the plan:

- `52646f2`: render diagnostic literal spans, restrict extension namespace checks
  to custom nodes, and reuse bounded scalar word folds.
- `b454992`: document the rejected completed-projection reuse experiment.
- `a805d3c`: separate `MetricText.Projection` from full derived metrics using
  value types; workspace duplicate checking consumes projections directly.
- `3fd7bbc`: record native Linux tests and paired measurements.

The new plan commit is not new runtime qualification. CI proves the exact source
above; later documentation-only commits can reuse that runtime evidence after
verifying their source/manifest/test diff is empty.

**Recheck live state.** The owner often merges between turns. Never infer merge
from a green CI run or a prior message. If #89 remains open, keep its branch
active and prepare the design/isolated diagnostic work without silently stacking
new runtime changes onto it. If it is merged, follow branch-cleanup, then create
`perf/parallel-lint-prototype` (or a similarly explicit task branch) from updated
main and activate it in the normal checkout. Honor an explicit owner instruction
for a different or stacked branch.

If the owner merges #89 before a later local plan-only commit is pushed, that
local commit is still unmerged work. Preserve/carry the plan forward explicitly;
do not delete/reset the branch merely because the remote PR is merged. Verify
both tips and retain anything not proven represented on main.

At this checkpoint, `feature/parser-throughput` at `52dee26` was preserved with
eight independent unmerged original commits. Its older receipts are not
current-source/native-syntax-on qualification; do not reintroduce those raw
archives into the current tree. On 24 December 2026 the owner explicitly
authorized deleting this local branch without a new archive, after verifying the
useful ports were already on `main` and included in 1.1.0. That retirement is
recorded in [parser techniques](parser-techniques.md#scope-and-evidence).

## 3. Rules, scope and authorization

Read [CLAUDE.md](../../CLAUDE.md), [CONTRIBUTING.md](../../CONTRIBUTING.md),
[Development](../Development.md), and the applicable skills before implementation:

- [feature-docs](../../.claude/skills/feature-docs/SKILL.md): affected documentation
  accompanies implementation; full execution records stay outside Git.
- [project-review](../../.claude/skills/project-review/SKILL.md): reviews are
  read-only unless fixes are commissioned. The parallel prototype itself is the
  next agreed implementation direction; do not broaden it into unrelated work.
- [branch-cleanup](../../.claude/skills/branch-cleanup/SKILL.md) after confirmed
  merges; verify containment/equivalence, dependencies, tips and clean worktrees.
- `linux-host-validation`, currently at
  `~/.codex/skills/linux-host-validation/SKILL.md`, for PowerG5 execution.

Owner preferences and constraints:

- Keep the task branch checked out in the owner's normal directory so Xcode
  builds it. Do not leave changes solely in another worktree while main is active.
- Never discard, reset, overwrite or silently stash owner changes.
- Every assisted commit and PR description ends with a blank line followed by
  `Assisted-by: Codex (OpenAI)` when Codex contributed. Credit other tools only
  when they actually contributed.
- No Foundation in the core and no new external runtime/package dependencies.
  Preserve current Swift 6.2 support and declared deployment floors in
  [Package.swift](../../Package.swift). Review any proposed system-module/runtime
  requirement explicitly; Dispatch is not an automatically approved dependency.
- Preserve all **652 CommonMark and 672 GFM protected example IDs** and the frozen
  1.0 source API. Current additive API check: **1,545 declarations**, six modules.
- No copied/adapted implementation from reference parsers, even with permissive
  licences. Keep notices and fixture provenance.
- No subagent delegation was requested. Product multithreading is not a request
  for multiple AI agents.
- Source pushes, PR creation and publication require the repository's approval
  step after a concrete reviewable result. Approval to push/open #89 and run its
  CI was executed; do not treat it as approval for every later runtime push.
- The owner merges. Tags, releases, visibility changes and publication remain
  separately authorized actions; preserve the owner's `v1.1.0-beta.1` tag.
- Existing consent covers source-only tests on PowerG5. On 18 December the owner
  explicitly offered that host for exclusive testing; needed benchmark-tool
  sources were transferred and targeted comparisons ran there. Continue needed
  Debug/Release and focused diagnostics without repeatedly asking the same
  permission. Exclude credentials, Git data and unrelated files. No installs,
  upgrades, service changes, new hosts, VMs or containers were authorized.
- A full acceptance campaign needs a new exact-source approval record. Do not
  confuse focused experiments with that campaign or run the entire suite of
  benchmarks just to fill a documentation table.
- Automatic approval review previously rejected a direct main documentation
  push despite the cleanup skill's standing rule. The owner then approved that
  concrete update. If this happens again, do not bypass the rejection: explain
  the action and stated reason and seek the concrete approval when needed.

Raw logs, binaries, profiles, source/hash inventories, prototype patches and
measurement scripts belong under ignored `.artifacts/` or an explicit external
archive. The owner specifically requested removal of raw measurement archives
from Git. This plan and compact qualification summaries are appropriate in Git.

## 4. Release baseline and immutable measurement contract

The active contract is
[Tools/ReleaseAcceptance/contract.json](../../Tools/ReleaseAcceptance/contract.json).
SHA-256 at this checkpoint:
`9aca8d6e8bf51f29cbe04e69e9dfc6d1167cf4f5a38e9a79b4ccbe5b5ea3fa77`.

It contains 35 cases, three fresh processes per case, one warmup, a maximum of
10,000 iterations / five seconds, and a 180-second process timeout. The owner
approved the numeric matrix and native-prose 5 MB limitation before the first
campaign. Its static `budgetStatus` label still says
`proposed-owner-approval-required`; do not edit the contract or ask to reapprove
its already agreed numbers merely because of that label. A new full campaign
still requires an approval file bound to its exact source, host and contract.

| Scope | Time limits at nominal 100 KB / 1 MB / 5 MB |
| --- | --- |
| Off analysis | 0.05 / 0.05 / 0.05 ms; nanosecond export required |
| Recommended and compatibility analysis | 5 / 50 / 250 ms |
| Recommended and compatibility composed services | 10 / 200 / 1,000 ms |
| Native prose analysis and composed services | 10 / 200 ms at 100 KB / 1 MB |
| Native code analysis and composed services | 10 / 200 / 1,000 ms |

Document RSS ceilings are 256 / 512 / 1,024 MiB. Workspace cases are 1,000
and 10,000 documents with 200 / 2,000 ms and 512 / 2,048 MiB. Fix plan,
whitespace and chain cases use 50 / 500 ms at 100 / 1,000 operations; fix apply
uses 10 / 100 ms. Read the actual contract for authoritative exact inventories.

Native prose 5 MB is an explicitly accepted **known incomplete control**, not
a passed full-input gate. Do not reopen that boundary, raise limits, disable
rules or shrink inputs to produce a pass. Workspace timing covers its declared
six-rule scope, not the full native rule set. Preserve those distinctions.

The first approved campaign at `5a13620` ran all 105 repetitions: 20/35 cases
passed, 12 missed time ceilings and three off controls had rounded-zero export.
Off precision was subsequently corrected. Later selected diagnostics do **not**
constitute a new 35-case verdict. Compatibility and native performance acceptance
remain open; only then proceed to WP26 version/release work. Do not tag 1.1 early.

Native analysis here means the explicitly enabled **168 native rules** with
frozen defaults/context; compatibility is the separate **53-rule** profile.
For native composed cases, the timed work includes parsing with syntax details,
source positions, tree/outline services and workspace analysis. Analysis-only
uses a prepared parse. Run the same scopes before/after, including preparation
required by the new concurrency implementation, dispatch, merge and teardown.

## 5. What is actually proven

### Correctness and tools

At runtime `a805d3c`:

- macOS ARM / Swift 6.4.2 and native Linux x86_64 / Swift 6.4.3 each pass **654
  library/spec tests in Debug and Release**, including all protected corpus IDs.
- Six DocC archives build with warnings treated as errors; the frozen API check
  passes at 1,545 declarations.
- Exact-head CI at `3fd7bbc` passes all five jobs: library Debug/Release on macOS
  ARM and Linux, development/maintenance tools on Intel macOS and Linux, DocC/API.
  The CI toolchains are the configured minimum Swift 6.2 lanes. Do not infer this
  from the native host's newer Swift version; use the actual successful run.

Earlier macOS CI capacity/allocator preparation failures for PRs #86–87 are
historical. #88 and now #89 have successful complete five-job runs; do not spend
another session retrying the superseded failed runs.

### Stable dedicated-host comparison

PowerG5: existing CachyOS Linux x86_64 host, Core i5-6600K, four cores, 32 GB RAM,
Swift 6.4.3, jemalloc 5.4.0. No new environment or installation was created.
Compare `b454992` (runtime `52646f2`) with `a805d3c`. Three fresh-process pairs
per case; second repetition reversed order; builds finished before measurement.
All 36 frozen inventories match and effective dependency pins agree.

| Case | Baseline median process p50 | Refactoring median process p50 |
| --- | ---: | ---: |
| Native prose analysis, 100 KB | 35.750 ms | 35.521 ms |
| Native prose analysis, 1 MB | 383.517 ms | 378.274 ms |
| Native prose composed, 100 KB | 53.936 ms | 53.740 ms |
| Native prose composed, 1 MB | 590.873 ms | 582.484 ms |
| Native code composed, 100 KB | 12.173 ms | 12.190 ms |
| Compatibility analysis control, 1 MB | 105.447 ms | 106.168 ms |

Both 1 MB prose scopes improved in all three pairs, but only about 1–2%.
Rounded gross malloc requests fell from 1,703 K to 1,678 K for analysis and
1,998 K to 1,972 K for composed prose. Largest observed process/descendant RSS
was 183.41 MiB. Linux comparisons are relative diagnostics; **they do not replace
M2 release acceptance or make the M2 numeric ceilings pass**.

Mac measurements were noisy: one comparison gave 289.145 -> 279.183 ms for
analysis but 431.227 -> 464.519 ms composed, while the control varied from
142.344 -> 88.998 ms. Another pair remained mixed. The composed regression was
not reproduced on dedicated Linux. Do not cherry-pick a Mac pair or combine
unrelated runs into a precise overall speedup.

### Rule and phase investigation

Temporary probes ran only in the owned PowerG5 scratch copy. Normal-checkout
runtime sources remained unchanged; all remote transferred sources were verified
restored afterwards and the normal benchmark was rebuilt.

Per-rule diagnostic of 1 MB native prose: about 350 ms inside document analysis,
330 ms charged to rules and 21 ms outside rules. Costs include shared preparation:

| Observation | Approximate cost / finding count |
| --- | --- |
| Structural index construction | 12 ms |
| First full metric construction | 29–32 ms, charged to the first requesting rule |
| Word repetition | 27 ms, zero findings in this corpus |
| Cross-file duplicate preparation | 24 ms |
| Line-continuation-break | 19 ms, 7,296 findings |
| Flavor compatibility | 7 ms, 2,434 findings |

No single rule dominates enough to close the target. In particular, do not
mistake the 29 ms charged to empty `forbidden-paragraph-starts` for intrinsic
matching cost: it triggers shared `MetricFacts` creation first.

A separate diagnostic counted **4,012,901 default cancellation polls** per
document analysis. Its mutex-counted timings are invalid for speed comparisons.
A non-production ceiling experiment forced the standard polling sites to false
for the already noncancelled frozen workloads: 18 inventories still matched.
Median process p50s were 377.487 -> 367.788 ms analysis and 581.435 -> 571.474 ms
composed, with control 105.972 -> 103.875 ms. Even eliminating the polls saves
only about 10 ms / 2–3%. **Do not ship that variant or weaken cancellation.**
A default-callback fast path alone is not the answer to the release target.

Separate composed-path diagnostics (not the exact benchmark instrumentation or
allocator setup; do not substitute these numbers into the acceptance table):

| Phase, 1 MB native prose | Median |
| --- | ---: |
| Parsing | 190.805 ms |
| Source positions | 0.698 ms |
| Document/tree index | 1.355 ms |
| Outline | 0.972 ms |
| Workspace/document analysis | 348.891 ms |
| Whole operation including output destruction | 546.700 ms |

Analysis-only operation in that probe was 347.857 ms including destruction.
Parsing is the substantial added phase; positions/tree/outline together cost
only about 3 ms. Measure block/inline/token/validation costs next; no such parser
subphase attribution has yet been obtained for this native corpus.

## 6. Previous experiments and traps not to repeat

- Reusing *completed* `MetricFacts.blocks` beyond the 4,096-entry cache passed
  correctness tests but showed no allocation reduction or material speedup.
  The premise was wrong: cross-file duplicate checking runs **before** metric
  construction in ID-sorted rule order. That prototype was removed, not shipped.
- A reference-object variant of lazy metric statistics added allocations and
  showed no useful speedup. It was replaced by the value-type projection split
  now in `a805d3c`. Do not resurrect the object variant from ignored patches.
- Two existing tests in `MetricProjectionReuseTests.swift` were accidentally
  replaced during that experiment, then restored. Preserve them; adding a file
  with an existing name can overwrite it. Check existing files before writing.
- One reference measurement overlapped a test build. It is explicitly excluded.
  Never measure while another own build/test/profiler is using the host.
- An earlier large reference-scanner prototype was ablated away for no additional
  benefit. PR #87 shipped only lazy URL-reference exclusion indexing. Do not
  revive the discarded scanner as if it were an outstanding fix.
- Counts alone are insufficient for concurrency equivalence. Equal finding
  counts can hide different arguments, ranges, fixes or accepted prefixes.
- Several older handbook paragraphs retain historical "local/pending" wording.
  Use the exact source/PR/CI checkpoint above; reconcile current claims when the
  branch completes instead of rerunning stale qualifications.

## 7. Code map for implementation

| File | Role / why read it |
| --- | --- |
| `Sources/SetzerAnalysis/LintAnalyzer.swift` | Public synchronous entry, rule order, skip/error handling, limit/completeness logic, final sorting, `LintSink`, `LintWalk`, legacy rule cache |
| `Sources/SetzerAnalysis/RecommendedFacts.swift` | Mutable lazy indexes/caches, parents/by-kind data, protected/visible/prose spans, projection cache |
| `Sources/SetzerAnalysis/WorkspaceFacts.swift` | Mutable cross-document caches, graph/fact limits, metadata, duplicate content |
| `Sources/SetzerAnalysis/LintWorkspaceAnalyzer.swift` | Workspace preflight, document loop, aggregate status ordering |
| `Sources/SetzerAnalysis/LintDirectives.swift` | Suppression ranges and **mutable directive-used state**; final unused audit |
| `Sources/SetzerAnalysis/LintRuleCatalog.swift` | Internal rule protocol and catalogue; trusted compiled custom-rule form |
| `Sources/SetzerAnalysis/RecommendedRules.swift` | Family dispatch and diagnostic/fix emission |
| `Sources/SetzerAnalysis/MetricText.swift`, `MetricFacts.swift`, `MetricMatcher.swift` | Scalar provenance, projected text, derived statistics, word folding/matching and work limits |
| `Sources/SetzerSyntax/Document.swift` | Immutable public `Document`, `Node`, inline-packed package `SourceSegments`, validation and child traversal |
| `Sources/SetzerSyntax/DocumentDiagnostic.swift` | Diagnostic/fix validation and public report ordering |
| `Sources/SetzerParser/MarkdownParser.swift`, `InlinePhase.swift` | Parse pipeline, shared inline controller, builder, token ownership and remapping |
| `Tools/Sources/BenchmarkCorpus/ReleaseLintWorkload.swift` | Exact timed operation and input inventory, native analysis/composed scopes |
| `Tools/Benchmarks/ReleaseLintBenchmarks/ReleaseLintBenchmarks.swift` | Selected-case environment variables, benchmark metrics/warmup/duration |
| `Tools/Sources/BenchmarkCorpus/NativeLintWorkload.swift` | Native corpus/context and all 168 enabled defaults |
| `Tools/SetzerTools/Sources` | Acceptance driver, approvals and DocC/API commands; find specific implementations with `rg` |

### Concrete structural candidates, still unmeasured

These are opportunities to support the new immutable model, not promised gains
or a license to begin another series of small unrelated PRs:

- `SourceSegments` stores `.one(range)` inline, but public `Node.sourceSegments`
  converts it into a new one-element array. Analysis has 28 uses, including
  repeated `.isEmpty ? fallback : .sourceSegments` accesses. An allocation-free
  package-level segment view could retain the public API and avoid internal
  materialization. Check zero/one/many segments, empty ranges and fallback
  semantics; using the node's whole range in the wrong budget check changes
  unsupported-input behavior.
- Previous-sibling metadata is built in quote facts while heading-after-thematic-
  break separately walks all nodes and rebuilds per-parent state. A shared dense
  structural index may avoid that repeated hashing. Do not assume all custom
  blocks contain only block children, or ignore special footnote traversal.
- Multiple rules scan the same visible spans independently. Requested lexical
  candidate features could be indexed once, respecting each rule's different
  visibility/exclusion/option semantics.
- Compact word spans, interned scalar-fold identities and generation-stamped
  counters could replace repeated word dictionary work. Preserve case expansion,
  grapheme minimum lengths, apostrophes, barriers and canonical-distinct spelling.

## 8. Proposed architecture and mandatory semantics

### Prepared immutable data and isolated worker state

Introduce an internal, genuinely `Sendable` prepared document/workspace model
(names such as `PreparedLintDocument` / `PreparedLintWorkspace` are suggestions,
not an approved public API). It owns immutable snapshots and only the indexes
required by the actual runnable rules. Model fact dependencies explicitly.

`RecommendedFacts`, `WorkspaceFacts`, `LintWalk` and `LintDirectives` currently
have mutable lazy state and cannot simply be shared across tasks. Do not add
`@unchecked Sendable` or a global lock around them to make warnings disappear.
A lock around every fact query may serialize the hot path and add contention.

Each worker owns mutable scratch, budgets and uncommitted results. Shared
scalars/bytes/indexes should be immutable COW values or another proven immutable
representation. Precompute shared facts once, not once per worker. Preserve
lazy applicability: preparing every possible fact can increase cost or throw an
unsupported error for a rule that would never request it. A prepared result may
need a stored success/failure per requested fact, observed at the original rule
position rather than thrown globally at preparation time.

### Rule order, results and exceptions

The serial implementation is the oracle:

1. Effective rules are sorted by ID, subject to existing skip logic.
2. `unused-suppression` runs after ordinary rules and only when allowed by
   completeness; early stops can defer it with an explicit skip reason.
3. A rule can emit findings and then fail with unsupported syntax; its accepted
   partial findings are retained and later rules may still run.
4. A finding is validated **before** suppression. Suppression may mark one or
   more directives used. Only accepted findings consume the finding quota.
5. Final report ordering is separate from execution/acceptance order.

Workers may compute out of order, but an ordered coordinator must commit the
same logical prefix in original rule/emission order. **Do not collect everything,
sort and take the first 10,000**: this changes the accepted subset. Preserve
per-rule emission ordinals, stable ties, related locations, discriminators,
workspace-related index rebasing, fixes and error precedence. A later speculative
error must not escape if an earlier stop would have prevented that rule running.
Audit all uses of `sink.findings`, not just `emit`.

Separate read-only suppression matching from directive-use recording. Commit
usage evidence only for the logically consumed prefix, including suppressed
findings; do not union usage from discarded speculative work. Run the unused
suppression audit after the ordinary-result barrier.

### Memory, backpressure and fallbacks

Current defaults include 10,000 kept findings per document, 10,000 documents,
256 MiB supplied workspace bytes and 10,000 directives. Metric matching has a
2,000,000-step / 100,000-match budget per relevant rule call. The projection
cache retains at most 4,096 entries / 1,000,000 scalar units; word-fold caching
retains at most 256 entries / 16,384 scalar values with 4,096-byte keys. Cache
limits govern retention only: overflow still computes normally. Do not turn a
full cache into a skipped rule or change a work limit into a per-worker multiple.
Read the actual constructors for other independent projection/schema/fix bounds.

Do not start 168 independent tasks or keep unbounded per-rule reports. Start with
at most 2–4 workers and explicitly bounded outstanding groups/result storage.
Suppressed candidates can be numerous even with a 10,000-kept-finding limit, so
that limit alone is not a bound on a candidate-event buffer.

Design either bounded streaming/backpressure or a prototype batch cap with a
correct serial fallback for an uncommitted overflowing group. Do not convert an
internal scheduling overflow into a new user-visible unsupported state or drop
findings. Do not rerun side-effecting host callbacks as part of fallback.

Prevent head-of-line deadlocks: the next commit-frontier group must have a worker
and cannot wait on fact preparation queued behind workers blocked on later
results. Complete required dependencies before launching those consumers.
Account for all preparation, queues, workers, temporary data and merging in RSS.
Nested callers or parallel documents must not multiply worker pools unboundedly.

### Cancellation and callbacks

Keep cancellation supported and responsive, with cancelled/incomplete states
never reported as clean. Preserve work, match, projection, directive, finding,
workspace and fix limits. The no-poll diagnostic variant is not a shortcut.

Do not promise identical partial output at the same wall-clock instant across
worker counts: scheduling changes where cancellation is observed. Define the
supported ordered-prefix contract before integration. Test exact no-cancel
report equivalence, deterministic cancellation injected at logical commit
boundaries, and bounded-latency wall-clock cancellation separately. Do not make
existing tests pass by deleting cancellation expectations.

`@Sendable` does not mean a host tokenizer/callback is pure or order-independent.
Audit callback execution and fence callbacks/unknown rule capabilities where
necessary. Cancellation observer ordering, speculative invocation and callback
repetition need an explicit design, not an accidental behavior change.

### Execution API decision

The existing public analyzer is **synchronous**. A new async-only entry does not
speed that API or qualify its frozen benchmark path. Consider the prototype's
standard Swift concurrency harness separately from production integration.
Keep the serial API intact while measuring. Decide whether to integrate bounded
parallel execution under it or add an explicit additive API/control after the
prototype is reviewable. Do not silently switch the benchmark to a different API
and declare the existing target passed. Avoid `Task` plus semaphore blocking on
a cooperative executor; review portability/deployment and nested-call behavior.
Small documents and unsuitable rule sets should retain a cheap serial path.

## 9. Work packages and decision gates

Update this checklist with exact commits/results as work proceeds. Do not mark
an implementation experiment as release acceptance.

### P0 — Re-establish the baseline

- [x] Read rules, this plan and Development's remaining release path.
- [x] Verify working tree, branch, PR #89 and exact-head CI live (18 December;
      PR open, all five jobs successful at `3fd7bbc`).
- [x] Confirm PR #89 merged as `68b2109`; preserve both local documentation
      commits on updated main before activating `perf/parallel-lint-prototype`.
- [x] Locate local evidence and check PowerG5 read-only; verify OS/compiler/tools
      again rather than assuming this session's host state still holds.
- [x] Capture a clean serial baseline at the prospective prototype base
      (`68b0683`, runtime `a805d3c`); verify 290 files and rebuild both products.
      Reconcile the actual merged base before implementation; repeat if its
      runtime/build inputs differ.
- [x] Write the exact diagnostic cases, output comparator and memory scope before
      implementing scheduling. Cases, comparator specification and memory scope
      are recorded below; the explicit full-output comparator is implemented in
      the development package with five independent tests. The serial
      oracle and hash-verified executables are retained.

Exit: exact base and test/measurement protocol recorded; no unrelated changes.

#### P0 diagnostic protocol — 18 December 2026

Live recheck: PR #89 remains **OPEN** at `3fd7bbc`; run `50335116125`
completed successfully in all five jobs at that exact head. The clean owner
checkout is on `perf/native-prose-costs`, local head `68b0683`, one plan-only
commit ahead of the remote. Its source, manifests, tests and benchmark inputs
match runtime `a805d3c`; only Development and this plan differ. Keep that branch
active and defer runtime implementation and prototype-branch activation until
the prerequisite merges. Preserve the local handoff commit explicitly then.

The prospective serial oracle is the unchanged synchronous analyzer at this
runtime base. Verify every transferred source/build-input file against local
HEAD and the working tree, reject extra source files, record effective Linux
dependency pins separately from committed pins, and rebuild both
`ReleaseLintBenchmarks` and `BenchmarkTool` before sampling. Source restoration
alone does not qualify an old executable. Keep the oracle executable and its
source/hash identity available for later paired comparisons.

Focused baseline cases, in this order:

1. `native-prose.analysis.1000000`
2. `native-prose.composed.1000000`
3. `native-prose.analysis.100000`
4. `native-prose.composed.100000`
5. `markdownlint.analysis.1000000`
6. `native-code.composed.100000`

Run three fresh processes per case with the existing selected-case BenchmarkTool
arguments, one warmup, five-second maximum, 10,000-iteration maximum and
180-second process timeout. Reverse case order in repetition two. Verify each
complete inventory against the unchanged contract before accepting its sample.
Report each process p50 and the median of those three p50s; retain allocation
counts/bytes and raw distributions. This is a serial checkpoint, not a speedup
comparison. Later comparisons alternate oracle/candidate order in paired fresh
processes, including old serial, prepared one-worker, two-worker and four-worker
paths. Build/test/profile activity must finish before measurements start.

Memory scope: a fresh Python wrapper records Linux `RUSAGE_CHILDREN.ru_maxrss`
after BenchmarkTool and its waited descendants exit (KiB). This is the largest
process/descendant high water, including setup and teardown; it is not summed
RSS across processes. Future worker threads share the benchmark address space,
so their facts, queues, stacks, scratch and buffered results are included in
that process high water. Report this gross scope alongside timed operation
latency; never subtract setup RSS or infer aggregate concurrent-process memory.
Phase instrumentation runs separately from qualification binaries. Record
preparation, worker wall interval, ordered merge and total, identifying overlaps.

Full-output comparator specification (implementation required before P1's exit):
use an explicit versioned field encoder with tagged types, length-prefixed UTF-8
bytes, integer bounds, nil/present tags and array counts. Preserve ordered arrays;
sort only semantically unordered maps/sets by encoded key bytes. Include every
field enumerated in section 10, including both finding order and diagnostic-report
order, all workspace dependency/cross-finding/issue data, exact source and
configuration bytes, and complete fix metadata. Compare encoded bytes directly
and report the first field/index difference; a digest is only an archive identity.
Never use `String`/`Hashable` equality, reflection, finding counts or the existing
benchmark inventory as the full-output oracle. Add independent comparator checks
for Unicode canonical distinctions, changed message arguments, edits, related
locations, array order and completeness before trusting equivalence results.
Thrown outcomes compare typed cases and payloads; cancellation at logical commit
boundaries compares ordered prefixes separately from wall-clock response tests.
The existing benchmark checks completeness and counts only: its matching
inventories cannot establish full report equivalence.

Before enabling scheduling, extend correctness coverage with the section 10
fixtures and startup diagnostics with empty/small/off, recommended and one-rule
inputs. These are additional checks, not replacements for the six frozen cases.
P0 does not change callbacks, public API, cancellation, limits or release gates.

#### P0 serial checkpoint results — 18 December 2026

PowerG5 was rechecked: CachyOS x86_64, kernel `7.3.6-3-cachyos`, four-core
Core i5-6600K, Swift 6.4.3, Python 3.14.10 and jemalloc 5.4.0. The expected
290 files match local `68b0683` and the remote source before and after the
measurements, with no extra source/test/benchmark files in the checked trees.
Effective dependency pins match the prior restored Linux graph and remain
unchanged through both Release builds. The RSS wrapper also matches the
previously recorded script. The unchanged contract SHA-256 remains
`9aca8d6e8bf51f29cbe04e69e9dfc6d1167cf4f5a38e9a79b4ccbe5b5ea3fa77`.

All 18 fresh-process samples exit successfully and their full frozen inventories
match the contract. Results are medians of three process p50s; RSS is the largest
observed wrapper high water for that case, using the gross scope above.

| Case | Serial median process p50 | Maximum observed RSS |
| --- | ---: | ---: |
| Native prose analysis, 1 MB | 377.225 ms | 133.61 MiB |
| Native prose composed, 1 MB | 582.484 ms | 181.48 MiB |
| Native prose analysis, 100 KB | 35.455 ms | 43.45 MiB |
| Native prose composed, 100 KB | 53.740 ms | 49.36 MiB |
| Compatibility analysis, 1 MB | 106.168 ms | 72.71 MiB |
| Native code composed, 100 KB | 12.206 ms | 36.19 MiB |

Raw logs, allocation distributions, inventories, source/binary identities,
effective pins, environment, runner and SHA-256 manifest are under ignored
`.artifacts/parallel-lint/p0/`. Its `remote-job.json` locates the remote evidence
and retained `oracle-bin` executables. The six cases reproduce the prior serial
scale; no parallel speedup, full-output equivalence, fresh M2 acceptance or
new full-campaign verdict is established. No runtime source, public API, test or
contract changes were made, and no new test suite was run for these descriptive
updates. PR #89 subsequently merged as `68b2109`; the local handoff and P0
commits were cherry-picked onto updated main without changing their content.
The merge runtime/build inputs match the recorded baseline. Continue on
`perf/parallel-lint-prototype` in the normal owner checkout.

### Pilot implementation checkpoint — 18 December 2026

The [ownership audit and execution decisions](parallel-lint-design.md) cover
mutable fact/sink state, callback fences and the async API boundary. The first
four-rule pilot is compiled only with `GMSETZER_LINT_PROTOTYPE`. It leaves the
public synchronous analyzer on its serial path. `MetricFacts`, `MetricText`
and section values satisfy checked `Sendable`; the paragraph kernel accepts
these immutable values and private scratch, without a shared walk or cache.

The prototype coordinator preserves the serial skip/directive/rule/report flow.
It demands metrics at the first eligible rule, reuses the existing fact result,
and computes only the four audited paragraph consumers. Recorded candidates
commit at their original rule positions through the original validating sink.
There are at most four worker reservations across concurrent callers, at most
four outstanding rule outcomes, and per-outcome caps of 256 candidates / 64 KiB
logical payload. Overflow retries the pure rule before any of its output commits.
Fix-bearing future kernels fall back until their payload accounting is audited.
Documents below 32 KiB keep the serial path; the small-fixture tests explicitly
lower that development threshold. Arbitrary cancellation observers select the
serial oracle; task cancellation is the prototype's supported parallel observer.

Thirteen focused Release tests pass on macOS ARM / Swift 6.4.2 with the prototype
flag: five comparator tests and eight pilot tests. They cover 324 exact report
comparisons across workers/limits/scheduling seeds, suppression/overflow,
validation/error precedence, custom observer ordering, concurrent workspace
calls, malformed UTF-8, fix policy, logical commit cancellation and task
cancellation while workers start. This is pilot coverage, not the complete
section 10/P5 campaign. The final selector-qualified fixture revision and atomic task-cancellation
control pass the same 13 tests; the 100 KB native-prose four-worker probe also
passes exact in-process comparison.

`ParallelLintBenchmarks` uses the benchmark package's native async closure
support; no semaphore bridge is used. It is a separate diagnostic target, never
a substitute for the synchronous `ReleaseLintBenchmarks` acceptance path.
`ParallelLintProbe` runs full-output comparison and phase tracing in separate
processes so their export allocations do not inflate measured-operation RSS.
The broader P1/P2 checklists below remain gates for expansion beyond this pilot.
No performance benefit or production-integration recommendation is established
by compilation or these focused tests.


### Pilot measurements and decision — 18 December 2026

**Decision: rework before production integration.** Keep the checked immutable
facts, isolated outcomes, ordered commit and comparator as the ownership proof.
The four-rule pilot covers only a small portion of total work and does not
establish the material improvement needed for 1.1. Do not open a small-win
production PR for it or tune worker counts as a substitute for broader coverage.

Source: `a464319` implements the pilot; `152ef14` corrects only the development
benchmark's inventory export. Library sources, root tests and manifest are
identical between those commits. The old serial source is `5ddf55d` (runtime
`a805d3c`), with only the new development harness overlaid. Both measured builds
use `-enable-testing` so the development module can call the internal prototype;
the candidate additionally uses `-DGMSETZER_LINT_PROTOTYPE`. These are diagnostic
builds, not replacements for the frozen synchronous release executable.

PowerG5 was rechecked: CachyOS x86_64, four-core i5-6600K, Swift 6.4.3 and
jemalloc 5.4.0. Effective dependency pins match across builds. All builds, tests
and full-output probes finished before sampling. The first launch failed during
repeated inventory registration, before a usable sample; `152ef14` switches that
export to the existing release target's atomic-write behavior. The failed start
is retained separately and excluded. All 108 subsequent fresh-process runs
succeed and match the complete unchanged frozen inventories. Thirty separate
probes produce byte-identical complete reports across old serial, candidate
serial and candidate 1/2/4-worker paths, including all 168 enabled native rules
or the separate 53-rule compatibility scope as applicable.

Phase A compares old serial, candidate serial and prepared one-worker in three
fresh-process repetitions per case, alternating variant order and reversing
case order in repetition two. Values below are medians of process p50s in ms.

| Case | Old serial | Candidate serial | Prepared 1 worker |
| --- | ---: | ---: | ---: |
| Native prose analysis, 1 MB | 376.701 | 374.342 | 377.750 |
| Native prose composed, 1 MB | 579.863 | 578.814 | 580.387 |
| Native prose analysis, 100 KB | 35.488 | 35.389 | 35.717 |
| Native prose composed, 100 KB | 53.608 | 53.477 | 53.838 |
| Compatibility analysis, 1 MB | 103.612 | 103.481 | 103.154 |
| Native code composed, 100 KB | 12.173 | 12.042 | 12.222 |

The 1 MB native prose one-worker overhead is about 0.3% analysis / 0.1%
composed relative to old serial; it does not duplicate large facts or introduce
a significant gate-blocking cost. Phase B then repeats the prepared one-worker
reference alongside 2/4 workers, again with three fresh processes and alternating
order. Compare within each phase; do not splice A/B values into a precise causal
old-serial-to-four-worker speedup.

| Case | 1 worker | 2 workers | 4 workers |
| --- | ---: | ---: | ---: |
| Native prose analysis, 1 MB | 378.536 | 367.526 | 365.691 |
| Native prose composed, 1 MB | 582.484 | 573.571 | 570.425 |
| Native prose analysis, 100 KB | 35.750 | 34.865 | 34.734 |
| Native prose composed, 100 KB | 53.903 | 53.969 | 53.641 |
| Compatibility analysis, 1 MB | 105.972 | 103.612 | 103.416 |
| Native code composed, 100 KB | 12.214 | 12.108 | 11.862 |

The observed B medians improve by 3.4% analysis / 2.1% composed for 1 MB native
prose with four workers, and all three paired repetitions move in that direction.
However, the compatibility control has no eligible parallel kernel and also
moves by about 2.4%; native code moves by about 2.9%. Host/measurement variation
therefore matters at the size of this small effect. Do not describe the entire
observed delta as a precisely isolated concurrency gain. The 100 KB composed
case barely changes. There is no evidence for a factor near two.

Separate, single untimed phase probes for 1 MB native prose analysis observe
metric preparation of 47.937 / 45.634 / 45.188 ms and worker wall intervals of
38.040 / 28.536 / 26.759 ms for 1/2/4 workers; ordered merge is about 0.001 ms
with these mostly finding-free pilot rules. The four-rule work is only about
10% of the one-worker probe total. The composed probe's worker interval similarly
falls from 37.706 to 26.885 ms. These probes use a different allocation/counter
environment and retain the serial comparison oracle; their `total` ends at
operation return, before returned-output teardown. Do not compare those totals
with BenchmarkTool timings or add independent/overlapping phase values. The
sampled benchmark totals include required preparation, scheduling, committing
and output destruction.

Rounded gross allocation requests stay near 1,677 K / 312 M bytes for 1 MB native
analysis and 1,972 K / 480 M bytes composed across B's worker counts. Parallelism
does not materially reduce that traffic. Largest observed sampled process/
descendant RSS across A/B is **184.27 MiB**, using the same fresh Python wrapper
scope as P0; serialization/probe processes are excluded. There is no large
per-worker copy of the full facts graph in these cases. The p50-derived
single-stream analysis rate is about 2.642 / 2.721 / 2.735 documents/s, a latency
proxy rather than a separately measured concurrent-document throughput result.

Validation at runtime source `a464319`: macOS ARM / Swift 6.4.2 and native Linux
x86_64 / Swift 6.4.3 each pass 654 library/spec tests in Debug and Release,
protecting all 652 CommonMark and 672 GFM IDs. Thirteen focused Release
prototype/comparator tests pass on each host. macOS additionally passes 34 normal
development-tool Release tests, eight ThreadSanitizer concurrency tests without
reported races, six DocC archives with warnings treated as errors and the frozen
API check at 1,545 source declarations. Source and binary verification after the
measurements matches all 293 old / 299 candidate non-resolved input files;
effective pins and benchmark/probe/driver/allocator identities are unchanged.
A follow-up prerequisite audit found that the direct paragraph kernel bypassed
`metricRules`' rejection of declared foreign grammars (including MDX/Quarto).
The correction returns to the serial oracle before fact preparation whenever
that original grammar guard would reject the context. A new regression checks
72 combinations of grammar/case spelling, finding limit and worker count,
including the absence of preparation/worker trace events. All 14 focused
Release tests pass on macOS with the correction; the completed Linux and
renewed selected measurements are recorded in the follow-up below; the tables above retain their exact `a464319` /
`152ef14` source scope. Minimum Swift 6.2, wider adversarial/throughput coverage,
minimum-OS runtime behavior, production API integration and fresh M2 acceptance
remain unqualified. No CI, push of runtime changes, PR or release is claimed.

Raw logs, full report hashes, allocation distributions, phase probes, source/
binary identities, runner, failed-start archive and SHA-256 manifest stay under
ignored `.artifacts/parallel-lint/pilot/`; `remote-job.json` locates the retained
remote full report binaries and source workspaces. Local correctness, TSan,
DocC/API logs and the review ledger stay under `.artifacts/parallel-lint/`.

Next architecture work: map and prepare demanded immutable line/protected/prose
views for the remaining expensive families. Extend P2 with bounded emission
pages or resumable chunks before scheduling high-volume rules: a 256-event
batch necessarily falls back for thousands of line-break findings. Preserve
per-rule work budgets, validation/suppression order and workspace-related
attachment; do not merely enable more IDs against the same overflowing recorder.
Expand eligible coverage and measure it before choosing production integration.
Profile P4 parser subphases separately with native syntax collection enabled;
analysis concurrency alone cannot establish the composed-service target. The
broader P1-P5 gates below remain open, and WP25/WP26 acceptance is unchanged.


### Grammar guard follow-up — 18 December 2026

`35d84b7` repairs the prerequisite bypass found after the initial review. The
internal prototype now selects the serial oracle for the original declared
foreign-grammar set before metric preparation. The new regression exercises
72 combinations: eight grammar/case spellings, three finding limits and 1/2/4
workers. It requires exact serial report equality and no preparation/worker
trace events. All **14 focused Release tests** pass on macOS ARM / Swift 6.4.2
and Linux x86_64 / Swift 6.4.3; all **nine macOS ThreadSanitizer tests** pass
without reported races. The earlier review's no-finding conclusion at `152ef14`
was withdrawn for that counterexample; the follow-up review verifies the repair.

A fresh source-only PowerG5 workspace retains the initial campaign unchanged.
Twenty-four fresh full report probes (all six diagnostic cases, candidate
0/1/2/4 modes) match the stored original serial reports byte-for-byte. The
corrected-source measurement then runs the two primary 1 MB prose cases and
compatibility control against old serial and corrected 1/2/4-worker paths, with
three fresh-process repetitions, alternating order and unchanged warmup/duration.
All **36** processes succeed and match the frozen inventories. These results are
separate from A/B: never relabel the earlier six-case data as the corrected source.

| Case | Old serial | 1 worker | 2 workers | 4 workers |
| --- | ---: | ---: | ---: | ---: |
| Native prose analysis, 1 MB | 376.701 ms | 379.585 ms | 368.574 ms | 365.953 ms |
| Native prose composed, 1 MB | 583.533 ms | 583.008 ms | 571.998 ms | 569.901 ms |
| Compatibility analysis, 1 MB | 105.251 ms | 103.875 ms | 103.678 ms | 103.481 ms |

The observed four-worker medians are about 2.9% analysis / 2.3% composed below
old serial, or 3.6% / 2.2% below the prepared one-worker reference. All three
native prose repetitions move in that direction. Compatibility has no eligible
kernel; its one-to-four-worker median changes only about 0.4%, but individual
processes still vary. Treat the small observed differences as diagnostics, not
a precise general speedup or a factor near two. Largest sampled process/
descendant RSS is **184.78 MiB**. Rounded allocation traffic remains near
1,677–1,678 K requests / 312 M bytes analysis and 1,972 K / 480 M bytes composed.

The corrected products are the exact Release products built by the successful
Swift test command (testing enabled by SwiftPM, plus the prototype flag); no
second build changes their flags before sampling. The original verified driver
and serial executable are reused unchanged. Post-run verification matches all
299 non-resolved candidate input files, product hashes and effective pins, plus
the retained original control products. Full output/phase probes again run in
separate processes from sampling and RSS collection. Raw evidence and checksums
are under ignored `.artifacts/parallel-lint/guard/`; its `remote-job.json` locates
the retained workspace. Local regression/TSan logs and the updated review ledger
are under `.artifacts/parallel-lint/`. Normal-library/API/DocC evidence above
keeps its original source scope; the follow-up modifies only code/test bodies
inside the explicit prototype flag, not the public synchronous path.

**Decision unchanged: retain the ownership proof and rework coverage.** Scheduling
eligibility must include every original prerequisite, not merely a kernel's
parameter purity. Centralize guard/dependency decisions before expanding the
prepared model. The next packet still needs demanded line/protected/prose facts,
bounded/resumable high-volume emissions and an independent P4 parser subphase
profile. Do not propose a production PR for this narrow effect. Minimum Swift
6.2, broader P1-P5 gates, public API integration and M2 release acceptance remain
open; no source push, PR, tag or publication has occurred for the prototype.

### Broad window/streaming checkpoint — 18 December 2026

The next source packet expands the internal native RecommendedRule execution
boundary, with immutable common fact snapshots and private worker cache owners.
Up to four consecutive eligible rules share each bounded window. Token-budget
callbacks, metadata, legacy, custom, project and completion rules remain serial;
the native 168-rule configuration and frozen workload are unchanged. The public
synchronous API stays serial. See the [ownership design](parallel-lint-design.md#broad-window-and-streaming-experiment).

Line-continuation breaks, hard-break spaces and flavor compatibility now emit
bounded resumable pages, sharing the serial per-node kernels and preflights.
Oversized single items resume serially at their exact cursor; accepted prefixes
are never replayed. Other overflowing rules still retry entirely uncommitted.
Fix proposals, edits, reasons and consent payloads are charged conservatively.
One queued and one producer-owned page per job, four jobs per window and a
process-wide worker reservation bound speculation; early errors close channels
before task-group teardown. Common syntax views are eager at the first broad
rule; per-field demand preparation remains a possible overhead correction.

Current local checks on macOS ARM / Swift 6.4.2: 17 focused Release tests pass,
including 81 new complete native-profile comparisons across fixes, limits and
worker counts, bounded pages, cursor fallback and early consumer failure.
Twelve focused ThreadSanitizer tests pass with no reported race. The tests that
require actual page production run serially against the shared reservation;
the concurrent document/workspace test still launches concurrent callers.
The regular flag-off Debug and Release suites each pass 641 library plus 13 specification tests,
including all protected 652 CommonMark and 672 GFM IDs. An untimed full native
1-MB four-worker probe also matches its in-process serial report exactly.

Source receipt: parent `2f84965` plus the archived broad working-tree inputs,
candidate tar SHA-256 `344af5b11bc8015f097c714badff79855dafb026f7e60d60f554df589eb1e475`.
The 301-file manifest records exact bytes and dirty state; final source is
checked against it. Raw tests, review, source receipts and focused Linux job
scripts live under ignored `.artifacts/parallel-lint/broad/`. A relocated cached
Linux build failed before tests/sampling because its compiled module cache
retained the old absolute path; the retry cleans the new task's build output
while preserving the old control and failed log. Only the successful fresh
build may qualify the experiment. All 17 focused Release tests also pass on Linux / Swift 6.4.3; 24 full reports
for six cases and 0/1/2/4 workers match the retained original serial outputs.
Six DocC archives build with warnings as errors and the API check retains
1,545 declarations. The measured decision is recorded below when complete; no new minimum-Swift, release acceptance,
parser P4, production integration, source push or publication is implied.

#### Four-job-window result (`46faef7`)

All 301 archived inputs match commit `46faef7`. The focused comparison uses
PowerG5 / Swift 6.4.3, the same native allocator/pins and original old-source
control as the earlier runs. Forty-five successful measurement processes cover
three cases, old serial, current serial and prepared 1/2/4 workers, each repeated
three times. All frozen inventories match. Expanding the driver from four to
five variants exposed a fixed four-entry third-round ordering list; the three
omitted four-worker samples were added afterward in fresh processes, with no
source/product changes. Both the failed summary and corrected schedule receipts
are retained. No failed build or missing sample is counted as a measurement.

| 1-MB case, ms | Old serial | Current serial | Prepared 1 | 2 workers | 4 workers |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native prose analysis | 378.012 | 377.487 | 395.051 | 350.224 | 330.826 |
| Native prose composed | 580.387 | 580.387 | 597.164 | 553.124 | 532.677 |
| Compatibility analysis | 103.481 | 102.957 | 103.809 | 104.137 | 104.006 |

Four workers reduce observed native wall time by about 12.5% analysis / 8.2%
composed, larger than the control movement. This remains far short of the frozen
200-ms native 1-MB targets. One-worker overhead is about 4.5% / 2.9%; that
preparation/scheduling cost still needs work. Analysis allocation requests rise
from about 1.678 million / 312 MB to 1.841 million / 334 MB with four workers;
composed rises from about 1.972 million / 480 MB to 2.135 million / 502 MB.
Largest measured process/descendant high water is 360.59 MiB, versus 178.46 MiB
for the old composed control; logical buffer caps do not prevent allocator/
thread/cache retention. It remains below this case's 512-MiB ceiling, without
qualifying the full memory matrix. The raw per-process values are in `summary-C.json`.

The follow-up tests a hard-clamped maximum 16-job window with the same four-worker
limit and logical queue order, to check whether four-job boundaries leave work
idle. It changes only internal prototype code and its tests; the flag-off
library/API/DocC evidence above retains its scope. The 17 macOS Release tests now
include 243 native comparisons across 1/4/16 job windows; all 12 ThreadSanitizer
tests pass again. Its source receipt and separate measurements live under ignored
`.artifacts/parallel-lint/window/`. After verification of the first comparison,
the follow-up reuses its owned build directory; the original tar, full reports,
source receipt and copied control products remain preserved. A locator alone
must not be treated as proof that the live source still represents `46faef7`.

#### Sixteen-job-window result and decision

The follow-up source is `46faef7` plus the three-file window/test delta, archived
as candidate tar SHA-256
`768d280e058090b0da2013ffb5a72a74fe0abad2440664332776d371b4f99858`.
All 17 focused Release tests pass on native Linux / Swift 6.4.3 as on macOS;
all 24 reports (six cases, 0/1/2/4 workers) match the original serial reports.
The successful 36-process comparison uses the unchanged old-source control,
three cases, 0/1/2/4 variants and three alternating repetitions. All inventories
match. Before/after checks preserve 300 non-resolved input files, effective pins
and executable hashes, including the old control. The local 301-file input
manifest also matches the final source; resolved files are recorded separately.

| 1-MB case, ms | Old serial | Prepared 1 | 2 workers | 4 workers |
| --- | ---: | ---: | ---: | ---: |
| Native prose analysis | 376.963 | 392.430 | 339.214 | 322.437 |
| Native prose composed | 580.387 | 596.640 | 542.114 | 521.142 |
| Compatibility analysis | 103.154 | 105.513 | 103.350 | 103.547 |

Observed four-worker reductions are about 14.5% analysis / 10.2% composed;
one-worker overhead remains about 4.1% / 2.8%. Old native controls are stable
between the four- and sixteen-job packets. The extra 8–12 ms versus four-job
windows is modest; these separate packets do not establish a precise causal
window-size percentage. Compatibility does no broad worker work; its variation
still cautions against assigning meaning to small deltas.

Analysis allocation requests are about 1.733 million / 323 MB for one worker
and 1.813 million / 331 MB for four, versus 1.678 million / 312 MB old serial.
Composed is about 2.108 million / 499 MB with four workers, versus 1.972 million /
480 MB old serial. Largest process/descendant high water is 346.30 MiB, versus
180.84 MiB old composed. Per-variant RSS is not monotonic with worker count;
its cause is unqualified, not established as a leak or charged solely to the
small logical pages. This focused scope remains below the 512-MiB case ceiling,
without qualifying the full memory matrix. The same fresh Python child-high-water
method applies; this is not summed process-tree RSS.

Separate, untimed full-report probes show common preparation near 51 ms and
whole analysis windows falling from about 208.5 to 144.3 ms for one/four workers.
Those windows include ordered consumption, and metric seeding is outside that
trace; they do not isolate merge or all preparation. Probe totals exclude output
teardown and must not be substituted for BenchmarkTool timings or allocations.

**Decision: keep the broader ownership/streaming mechanism as an experiment;
rework before public integration.** Sixteen jobs remain the hard-bounded
experimental default, with at most four workers. Broad coverage now provides a
clearer whole-service effect than the initial four-rule pilot, but neither a
near-twofold gain nor the 200-ms native targets has been established. The
prepared one-worker path is still slower and measured RSS is materially higher.
Do not ship the async prototype or propose a narrow production PR as if it
closed those gates.

Next architecture work is an independent P4 block/inline/syntax-services profile
on the unchanged native composed input, alongside attribution of the remaining
analysis preparation, ordered-commit and one-worker costs. Measure memory
retention separately before choosing a public execution API. Avoid another
window/worker-count tuning round without evidence of a substantial remaining
fraction. Minimum Swift 6.2/OS checks, parser work, synchronous integration,
the full 35-case release campaign and WP25/WP26 acceptance remain open. No
source push, PR, tag or publication has been performed. Both packets together
retain 81 successful focused samples and 48 exact full-report comparisons;
these are distinct source scopes, not a new release-campaign verdict.

#### Terminal-message admission follow-up

A final resource review found an additional case outside the frozen complete
workloads: a missing named metric lexicon can interpolate a large configured
name into an unsupported terminal message. Whole-outcome recording now charges
that message against the remaining byte budget. Unknown error payloads also
select an entirely uncommitted serial retry; fixed cancellation/DiagnosticError
payloads keep their existing behavior. A real-rule 100,000-byte missing-lexicon
regression checks both admission fallback and byte-exact public report equality.
This closes a result-buffer gap without truncating errors or changing public skips.

This correction is entirely inside the prototype flag. Its source receipt and
focused checks are in ignored `.artifacts/parallel-lint/terminal/` and the local
terminal test logs in `window/`. The measured sixteen-job products are preserved
before rebuilding. The 36-process timing/RSS values above qualify the archived
pre-correction source, not a new exact-head performance run; no sampling was
repeated for the correction. The frozen complete workloads do not take this
error path, and the flaw does not explain their measured RSS increase. The
regular flag-off library/API/DocC evidence remains applicable. All 18 focused
Release tests pass on macOS and native Linux; 13 macOS ThreadSanitizer tests
pass without a reported race. The current 300 non-resolved Linux source inputs
and effective pins match after testing; the pre-correction measured products
remain hash-identical in their preserved directory. Patch SHA-256:
`28f62ac40ba5447c2517d35f985706a9fb99b02b5bad8648fd069788215d8204`.

### P1 — Dependency inventory and immutable preparation, still serial

- [ ] Map runnable rules to required facts and to callback/directive/legacy needs.
- [ ] Audit mutable caches, sibling/line indexes and all sink/global-state uses.
- [ ] Prepare only demanded immutable views; store fact failures with their
      original logical observation point.
- [ ] Provide serial consumers/adapters without changing public API, inputs or
      accepted results. Keep mutable caches analysis-local until replaced.
- [ ] Include allocation-free internal segment views/dense indexes only when
      needed by this model and measure their effect separately.
- [ ] Compare the prepared **one-worker** path against the old serial path.

Exit: byte-exact full report equivalence; preparation and one-worker overhead
measured. If this is significantly slower or duplicates large facts, fix it
before adding workers. Do not hide its preparation outside the timed scope.

### P2 — Isolated rule outcome and deterministic serial coordinator

- [ ] Represent rule emissions, suppression evidence and terminal outcome without
      shared `LintSink` mutation. Preserve partial emissions before an error.
- [ ] Implement commit order, validation-before-suppression, accepted-finding
      limit and workspace-related rebasing with one worker first.
- [ ] Implement the ordinary-rules barrier and unused-suppression audit.
- [ ] Define callback/cancellation observation and error-precedence contracts.
- [ ] Define result memory caps and correct overflow/fallback behavior.

Exit: existing edge cases and new focused coordinator tests pass in serial mode.

### P3 — Bounded 2/4-worker prototype

- [ ] Launch only groups with resolved immutable dependencies and safe callbacks.
      Prefer a bounded pool consuming jobs over one task per rule. Balance real
      work using measured/general costs, not case-specific benchmark shortcuts;
      physical scheduling order must remain separate from logical commit order.
- [ ] Give workers private scratch/budgets; retain stable logical ordinals.
- [ ] Implement ordered commit, cancellation/stop propagation, bounded buffering
      and a cheap serial fallback/threshold. Avoid oversubscription.
- [ ] Exercise **1, 2 and 4 workers**, including randomized completion order.
- [ ] Record preparation, worker wall time, merge and total time; allocation
      traffic, RSS and throughput; do not add overlapping phase timings together.
- [ ] Compare both old serial vs prepared-one-worker and prepared-one-worker vs
      2/4 workers. This distinguishes data-model gains from parallel speedup.

Exit: meaningful repeatable end-to-end benefit with exact correctness and memory
bounds. Reject/rework if overhead, contention or memory erases the benefit.
Do not set a fabricated measured speedup threshold after seeing the results.

### Suggested first pilot inside P3

Start with a narrow, auditable consumer of already prepared metrics: paragraph
structure, paragraph conciseness, paragraph readability and word repetition.
Their first branch in `MetricProseRules.swift` largely needs immutable
`MetricFacts`, settings and a result recorder. It avoids starting with the
cross-document graph or the parser's shared builders. Audit actual dependencies
before extracting it; these names are a starting choice, not a hardcoded special
case in the shipped engine.

Keep every other enabled rule executing through the serial oracle, at its
original logical position. Do not remove rules from the frozen configuration
to inflate the apparent gain. An initial internal harness can fall back to the
serial path for directive/callback situations it does not yet support; do not
silently skip those situations or guess whether an arbitrary closure is the
default callback by pointer identity. Complete P2 semantics before recommending
production use.

This pilot validates ownership, scheduling, reporting and memory behavior. Its
profiled rules cover only a minority of total runtime, so it cannot demonstrate
a twofold whole-analysis gain on its own. If it works, expand to other genuinely
independent, prepared rule families and measure eligible coverage. Do not open a
production PR for a tiny pilot win while presenting it as the architecture goal.

### P4 — Parser subphase experiment, separate from analyzer implementation

- [ ] Profile block parse, reference preparation, inline parse, syntax-token
      construction, transforms, validation/assembly and destruction on the exact
      native prose corpus with syntax collection enabled.
- [ ] Identify independent paragraphs/headings/cells after reference prerequisites.
- [ ] Audit bundled and external extension callbacks and global transforms.
- [ ] If inline work is substantial, prototype private fragment builders and
      deterministic merge/remapping for nodes, ranges, tokens and diagnostics.
- [ ] Preserve forward references, nested containers, footnotes, table behavior,
      custom opacity, extension ordering and depth limits; use serial fallback
      for unknown parallel capabilities.

Exit: a separate evidence-based decision for parser concurrency. Do not blindly
parallelize the shared `InlineParser`/`DocumentBuilder`, or merge the independent
old throughput branch as a substitute for this experiment.

### P4 execution checkpoint — 18 December 2026

The [parser-phase packet](parser-phases.md) now measures the unchanged native
composed input. Initial 1-MB ordinary parsing is about 192 ms; the actual inline
kernel is only six ms while pre-/post-inline transform handling is about 126 ms.
The kernel-only concurrency opportunity cannot close the service budget.
P4 therefore prototypes unchanged-snapshot recognition and avoids rebuilding an
unchanged footnote/math results, while preserving all callbacks and full checks
for changed results. Explicit full-document/report comparison and the focused
measurements are documented in that packet; parser workers are not introduced.
The public defaults and release gates remain unchanged. The completed
intermediate 48-process comparison reduces 1-MB composed serial/four-worker
latency from 582.484 / 525.074 to 511.181 / 453.509 ms. The full four-transform
source has 655 Debug/Release tests on macOS/Linux, 23 focused tests and 18 macOS
TSan tests. A reboot cleared the old final run's temporary data; the archived
sources were rebuilt in a persistent directory and its separate 51-process
comparison is now fully recovered and verified. Baseline/final serial service
is 582.484 / 473.694 ms; with the same analysis workers, 525.861 / 416.285 ms.
The combined effect relative to baseline serial is about 28.5%, with final
parallel peak high water 355.05 MiB. Analysis-only remains about 322 ms.
See [the parser packet](parser-phases.md#persistent-rebuild-and-final-decision--19-december-2026)
for all five cases, controls, source scopes, allocations, memory and open gates.
The subsequent [analysis-phase packet](analysis-phases.md) completes that
attribution with 36 native diagnostic processes, 180 samples and six full
original-report matches. With four workers, 1-MB inclusive intervals are about
34 ms broad fact preparation, 40 ms metrics, 24 ms workspace duplicates, 157 ms
broad-window wall time and 10 ms final assembly. The intervals overlap. Final
report validation is only about 0.3 ms; the tracer adds about 6.5% to total wall
time in this configuration. These diagnostics are not another measured runtime
optimization and do not replace the earlier BenchmarkTool comparison.

The subsequent text-facts stage is now implemented and measured behind
`GMSETZER_TEXT_FACTS_PROTOTYPE`. It prepares three independent common-fact
families with private cache owners and the existing global cap, plus direct
duplicate-key byte construction. Completed-metric lookup was removed because
duplicate checking runs earlier in the actual logical order. The projection
cache and all rule/budget contracts remain unchanged.

Its final 42-process native comparison covers five frozen cases, 14 full original
report matches and source/product/pin/inventory checks. Four-worker 1-MB analysis
is **299.106 versus 321.913 ms**; composed service **394.002 versus 418.120 ms**.
The packet records 100-KB prose/code and compatibility controls, a small composed
RSS increase, 25 focused Linux tests, 655 macOS Release tests and 15 TSan tests.
This is a further measured prototype gain, not acceptance of the open targets or
the public synchronous path. A shared decoded-text projection pipeline is still
unimplemented; its design must preserve byte provenance, opaque barriers, demand
timing and logical-order failures. Parallel metrics alone cannot close the gap.
Keep parser workers deferred; the measured inline kernel is six ms.

### P5 — Qualification and integration

- [ ] Complete focused equivalence, budget, cancellation and race tests below.
- [ ] Run Debug/Release, minimum Swift/macOS/Linux, DocC/API and affected Tools
      checks appropriate to the final change. Use TSan where supported; record
      actual support/toolchain and results. ASan is relevant if new unsafe buffer
      code is introduced. Passing one sanitizer is not proof of all concurrency.
- [ ] Repeat affected frozen cases on quiet M2 and dedicated Linux with identities,
      controls and no competing own work. Linux does not replace the M2 verdict.
- [ ] Prepare a bounded reviewable PR with final behavior, tests, memory and
      speedup/limitations. Seek the required publication approval once concrete.
- [ ] Only after required performance work passes, obtain the exact-source full
      campaign approval, rerun the matrix, then continue WP26 release preparation.

## 10. Correctness test and comparison matrix

Use small independent fixtures for normal tests. Generated measurement archives
are not unit-test fixtures. Keep existing tests; add tests only for meaningful
concurrency, ownership or contract behavior.

The full comparator must include source bytes, configuration identity,
completeness, ordered findings and diagnostic report, provider/version/dialect,
rule/code/severity/category, location kind and exact ranges, discriminator,
message keys/default text/argument values, related locations/messages, every
fix/edit/expected/replacement byte, safety/reasons/consents, skipped reasons and
messages, directive issues, workspace cross findings/dependencies/coded issues.
Compare strings by UTF-8 bytes where appropriate: canonical `String` equality
can hide composed/decomposed spelling changes. Use stable serialization or
explicit field comparisons; do not rely on process-random `Hasher` output.

Required cases:

- Empty/small documents, one rule, recommended/native/compatibility, no runnable
  rules and missing context; worker count must not introduce unsupported facts.
- Equal-offset/tied findings and different rule completion orders.
- Finding caps 0/1/small/default, many suppressed candidates, a limit reached in
  the middle of a rule, partial emission followed by unsupported syntax, competing
  earlier/later errors and deterministic accepted-prefix behavior.
- Native/markdownlint disable/enable scopes, capture/restore, line/next-line/file
  suppression, malformed directives and unused-suppression deferral/usage.
- Fix policies all/safe/none, multi-edit proposals, stale expectations, overlap
  handling and workspace-related index rebasing.
- Cancellation before preparation, during shared facts, during workers, while
  merge/backpressure waits, after early failure and during fallback; no deadlocks.
- Unicode expansions (`İ`, sigma, Kelvin), composed/decomposed accents, astral
  characters, invalid UTF-8, BOM/CRLF, entity/escape changes and provenance barriers.
- Custom/opaque nodes, footnote traversal, reordered but valid flat node storage,
  equal source offsets and extensions with callbacks that must remain serial.
- Concurrent calls on separate documents with independent contexts/configurations;
  no state leakage. Stress outstanding work/memory caps and nested caller use.

Core code must satisfy Swift's real `Sendable` checks. A declaration using
`@unchecked Sendable` is not a solution to a mutable facts/data race.

## 11. Measurement and commands

Run commands from the Git root. These are recipes, not instructions to rerun
all expensive checks immediately. Select checks appropriate to the current step.

```sh
git status --short --branch
gh pr view 89 --json state,headRefName,headRefOid,mergeCommit
gh run view 50335116125 --json status,conclusion,headSha,jobs
swift --version
swift test -j 4
swift test -c release -j 4
swift build --package-path Tools -c release --product ReleaseLintBenchmarks -j 4
swift build --package-path Tools -c release --product BenchmarkTool -j 4
```

Prioritize frozen `native-prose.analysis.1000000` and
`native-prose.composed.1000000`, then their 100 KB counterparts. Controls:
`markdownlint.analysis.1000000`, `native-code.composed.100000`, recommended and
small/empty/off cases as affected. A concurrency threshold needs representative
small-document checks; startup overhead must not spoil already passing paths.

Use the existing selected-case protocol:
`GMSETZER_RELEASE_CASE=<case>` and
`GMSETZER_RELEASE_INVENTORY=<new ignored output path>` with BenchmarkTool
`--command run --format markdown --grouping benchmark --no-progress`,
`--targets ReleaseLintBenchmarks`, the matching
`--benchmark-executable-paths`, `--time-units microseconds` (nanoseconds for off
controls), and an escaped case filter. Read the existing helper scripts rather
than inventing a different workload. Use fresh processes, unchanged warmup and
limits, paired/alternating order and three repetitions at least for the final
comparison. Preserve raw output and verify the full frozen inventory every time.
Record source/dirty state, executable/contract hashes, flags, toolchain, hardware,
effective dependency pins, worker count and memory collection method.

Builds, test runs, CPU sampling and counter instrumentation must end before timed
comparisons. Counted/profiling variants are not acceptance binaries. Keep a
control to detect host drift and do not claim a precise causal percentage from
one pair. Do not compare standalone probes using different allocator/counter
instrumentation as if they were BenchmarkTool acceptance timings.

Guarded list-only driver (no sampling):

```sh
swift run --package-path Tools/SetzerTools -c release setzer-tools lint-release-acceptance \
  --tool Tools/.build/release/BenchmarkTool \
  --binary Tools/.build/release/ReleaseLintBenchmarks \
  --output .artifacts/parallel-lint/list
```

Do not add `--run` without the required fresh exact-source approval. After source
changes, use `build-docs --output-dir ...` and `check-api --graph-dir .../symbolgraph`
through `setzer-tools`; see the CI workflow for authoritative commands. CI is
manual/reusable, **not automatically triggered by PRs or main pushes**:

```sh
gh workflow run ci.yml --ref <approved-pushed-task-branch> -f development_tools=true
```

## 12. PowerG5 and evidence recovery

Use SSH alias `PowerG5`; resolve/inspect it normally, retain host-key verification,
and wrap commands in `bash -lc` because its login shell is fish. Do not hard-code
connection addresses or identity/key paths into project files. If unreachable,
report it; do not create an alternate VM/container. Recheck availability in the
new session even though it was dedicated during these runs.

GNU `/usr/bin/time` and `perf` were unavailable. Do not assume either exists or
install them without authorization. The existing Python 3.14 and `resource`
module were used instead: a **fresh wrapper process per measurement** collects
`resource.getrusage(RUSAGE_CHILDREN).ru_maxrss` in Linux KiB after the driver
and waited descendants exit. This is process/descendant high water, not summed
concurrent RSS. Consider whether aggregate worker memory needs an additional
collection method, particularly with child processes; in-process threads share
one address space. Benchmark wall time comes from BenchmarkTool, not the wrapper.

Four-core runs compiled with `-j 4`; no kernel/performance settings were changed.
Avoid touching CPU governor, services or installed tools as an optimization.

Local evidence locations (ignored, may not exist in a fresh clone):

| Path | Contents / restart value |
| --- | --- |
| `.artifacts/powerg5-metric-statistics/` | Main dedicated-host job, source archives, `archives.json`, `summary.json`, downloaded `remote/` logs, manifests, `job.py`, fresh RSS wrapper `measure.py`, `summarize.py` |
| `.artifacts/powerg5-metric-statistics/remote-root.txt` | Locator of the owned remote scratch directory; inspect this file rather than copying a connection path into the plan |
| `.artifacts/powerg5-metric-statistics/remote/verification.json` | Verified source archives and equal effective dependency pins |
| `.artifacts/prose-architecture-review/` | `review.md`, `rule-times.log`, `poll-counts.log`, phase logs, no-poll ceiling results/patches and current CI JSON |
| `.artifacts/prose-architecture-review/restored-source-verification.json` | Proof the remote source files matched the transferred originals after investigation |
| `.artifacts/lazy-metric-statistics/` | Value-type projection experiment, Mac host drift, rejected reference-object variant and identities |
| `.artifacts/lint-message-rendering/` | Earlier three-change diagnostics, source/binary identity, Mac profiling and PR preparation |
| `.artifacts/reuse-metric-projections/` | Rejected completed-metrics reuse prototype and paired results |

The remote scratch workspace and build caches were intentionally retained for
follow-up. They are temporary, not authoritative, and may disappear. The
research subdirectory contains deliberately invalid/non-production diagnostic
variants (especially no-poll). **Do not use a binary because its filename looks
right.** Verify source restoration and executable identities before reuse.
The investigation restored all transferred sources to `a805d3c` and rebuilt the
normal release benchmark; the ordinary local checkout stayed clean. The probe
executable itself can still be an old diagnostic artifact after restoring source;
rebuild the requested product before treating any such executable as baseline.

If local artifacts are absent, this plan and Development retain compact
conclusions; they are not replacements for missing raw evidence. Recover from
the owned remote workspace when possible or rebuild at the exact recorded
revision. Do not fabricate receipts, silently claim reproduction, transfer
credentials, or reconstruct old measurement numbers as synthetic tests.

## 13. First deliverable and completion definition

The first new-session deliverable is **P0–P2 plus a bounded P3 prototype**, with:

- one concise dependency/ownership diagram and explicit callback/API decisions;
- an unchanged serial oracle and exact full-output comparator;
- measured old-serial / prepared-one-worker / two-worker / four-worker results;
- preparation/merge/total timing, allocation and peak-memory evidence;
- documented correctness, race, cancellation and limit behavior;
- a keep/rework/reject decision based on measured end-to-end benefit, not a
  theoretical core count or a collection of local microbenchmark wins.

Then decide parser P4 from its own subphase evidence. Prefer one bounded
architecture packet over several speculative optimization PRs. A successful
prototype is not a 1.1 release: preserve the remaining WP25/WP26 gates and
publication approvals. Update this plan and the handbook as actual results and
source identities replace proposed work.
