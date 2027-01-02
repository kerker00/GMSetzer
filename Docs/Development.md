# GMSetzer development and releases

[Package guide and source contracts](README.md) · [Contributing](../CONTRIBUTING.md)

- [Current state](#current-state)
- [Requirements](#requirements)
- [Architecture](#architecture)
- [Validation](#validation)
- [Performance measurements](#performance-measurements)
- [Release checklist](#release-checklist)
- [Roadmap](#roadmap)
- [Licences and origins](#licences-and-origins)
- [Historical records](#historical-records)

## Repository data retention

Keep active contracts, tests, specification/API baselines, notices and pinned
standards data in Git. Raw outputs, measurements, profiles and generated
inventories belong in ignored `.artifacts/` or an explicit external archive.
[The archive index](Validation/archive-index.json) locates pre-cleanup evidence;
[historical development records](Validation/DevelopmentHistory.md) preserve
checkpoint summaries. Historical evidence does not qualify changed source.

## Current state

### 1.6 — native editing APIs (published)

**Published stable source-only release:** [GMSetzer 1.6.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.6.0)
at `2026-12-31T12:38:45Z`. Immutable tag `v1.6.0` targets
`b7818a97388040030f2a728f9aad5e6bdd0c02fd`. The release gathers merged
native editing APIs, portable-name policy, footnote facts and the checked rename
correction. See [final notes](Releases/1.6.0.md) and the
[verified release record](Validation/Release/1.6.0.md).

Exact-main CI52172367643 passes all six jobs and required steps in attempt 1;
tagged Release52959136812 passes both platforms' exact-version consumers and
draft preparation. An additional fresh anonymous HTTPS consumer passes twenty
API groups in Debug and Release. Both public source archives match all 538
regular files at the tag; final public readback verifies notes, stable flags,
zero uploaded assets and latest selection. Earlier release tags are unchanged.

The release also corrects the strict comparison writer for explicitly selected
footnotes in core reference/file-link rename. Two focused native tests pass; the
old refusal is reproduced in the actual editor. The independent public consumer
now covers twenty API groups, including the new editing APIs and mixed documents.
Final release checks are complete; consumer dependency adoption remains separate.

The first complete main run, CI52168766405 at d6c94a0, rejected the newly added
disabled portable option in the frozen release configuration identity. It is not
qualification; remaining jobs were cancelled. The compatibility correction keeps
the original disabled-policy identity while retaining metadata and meaningful
ordered false overrides. [The policy contract](Plans/portable-file-names.md#legacy-behavior-identity)
records the targeted evidence. Frozen cases, validator and budgets remain
unchanged. The fresh complete six-job run at `b7818a9` qualifies the correction.

### Footnote occurrence facts — published in 1.6.0

`Footnotes.occurrences(in:control:)` exposes source-backed definitions and resolved
calls with native normalized byte keys and first-definition binding. It shares
the grammar's definition lookup rather than reparsing labels in consumers. Limits,
cancellation, incomplete parsing and absent source components refuse the whole
operation. The existing opt-in grammar, numbering and rendering remain unchanged.
See [contract and qualification scope](Plans/footnote-navigation-facts.md).

At runtime/test source `57b7337`, all 814 tests pass in Debug and Release on
macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.4. Eight DocC archives and
the 2,073-declaration frozen API check pass; the Linux Swift 6.2 PR build passes.
These are branch checks, not publication or exact-final-main release evidence.

### Portable filename option — published in 1.6.0

The optional `portable` setting on `file-name-characters` checks complete logical
path components, including suffixes and parents, for documented reserved device
names, forbidden characters and trailing periods/spaces. Existing default/stem
behavior remains unchanged. This host-independent policy performs no filesystem
access or renames and does not qualify a Windows build. See
[contract and qualification scope](Plans/portable-file-names.md).

### Native editing APIs — reviewed and merged, 27 December 2026

PRs #109–117 were reviewed and merged under explicit owner delegation, with
dependent corrections integrated into their parents before the complete root
PR reached main at `665119f1cd344999ea1d4d4dea0e1007836788a5`. Its entire tree matches reviewed leaf 510b3e4;
runtime/test source remains d079c44. The
[qualification and merge record](Validation/NativeEditorAPIs.md) distinguishes
implemented main code, executed evidence and published APIs.

Checked [selected fixes](Plans/checked-selected-fixes.md) support a complete
supplied [workspace](Plans/workspace-selected-fixes.md), retaining native rules
and refusing stale source/line navigation coordinates. Native
[reference/anchor facts](Plans/document-navigation-facts.md),
[reference rename](Plans/reference-rename.md),
[workspace destinations](Plans/workspace-destination-facts.md),
[file-link maintenance](Plans/file-link-rename.md) and
[destination completion](Plans/destination-completion-context.md) remain
consumer-neutral operations over supplied snapshots with explicit refusal.

The unchanged runtime/test source has 803 passing Debug/Release tests on both
macOS arm64 and Linux x86_64, eight warning-as-error DocC archives and a passing
2066-declaration frozen source API guard. Review additionally verified a fresh
anonymous-checkout build and an existing Linux Swift 6.2 PR build at 510b3e4.
Earlier package plans retain their historical source counts and open checks;
the current record supersedes them only for the checks explicitly executed.

Published v1.5.0 remains unchanged and excludes these additions. The final-main,
minimum-toolchain, Apple-target, tagged-consumer and publication gates have since
completed for 1.6.0; see its release record above. Consumer pin/default adoption
remains each consumer's separately reviewed work.

### 1.4 — self-contained Markdown output (published)

Merged through [PR #101](https://github.com/kerker00/GMSetzer/pull/101) as
`8d66c13` and published as [1.4.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.4.0). Owned block
subtree, section and heading-handle output
includes bounded transitive/cyclic footnote dependencies. Explicit independent
writer flags cover existing front matter, footnotes, math, alerts and callouts;
matching reparsing verifies payloads and references. Source-free metadata is
supported; source-backed selection/provenance contracts and CommonMark/GFM
writer defaults remain unchanged. The old writer initializer is preserved.

1.4.0 preceded the 1.5 document-transform release. The current stable release
and runtime identity are 1.6.0; the older checks below retain their original scope.
Exact-main CI51435959080 passes all six jobs at `f495f51`; the immutable tag
retains that source. The first automatic tag run fails on checkout/annotated-tag
ref collision. Corrected manual tagged CI51442338527 passes the same live main
qualification and four eleven-group exact-version consumers without repeating
library/SDK suites. Source archives match all 483 files/bytes; public notes, flags
and latest selection are verified. See the [release record](Validation/Release/1.4.0.md),
[1.4 plan](Plans/release-1.4-writer-completeness.md)
and [conversion contracts](MarkdownConversion.md) for boundaries and evidence.
The independent consumer grows from nine to eleven API groups. No new syntax,
OCR engine, external runtime dependency or Foundation import is introduced.

**Integrated acceptance:** at `67d75e0`, macOS Intel / Swift 6.2.3 and Linux
x86_64 / Swift 6.2.0 each pass 725 library/spec tests in Debug and Release and
131 repository-tool tests. All 652 CommonMark / 672 GFM IDs remain protected.
Seven DocC catalogs and all seven Apple build variants pass; the API is additive
at 1,841 declarations, also checked against the archived 1.3 interfaces locally.
[CI51424118667](https://github.com/kerker00/GMSetzer/actions/runs/51424118667)
has those passing checks but an overall failure from the macOS Bash 3.2 client
launch. The workflow-only fix is verified by
[CI51429644582](https://github.com/kerker00/GMSetzer/actions/runs/51429644582)
at `14fdce3`: four anonymous-HTTPS revision clients pass eleven groups each.
Library/test/client bytes are unchanged from `67d75e0`; the targeted consumer
run skips already qualified suites/SDK builds. Six Bash 3.2 guard/argument cases
and the four workflow-profile conditions pass locally. See the
[qualification record](Plans/release-1.4-writer-completeness.md#qualification--23-december-2026)
for exact scopes, cancelled preparation runs, artifact hashes; subsequent main/tag/publication evidence is in the release record. No new benchmark/device-runtime proof is claimed.

<a id="15--document-transformation-foundation-feature-branch"></a>

<a id="15--document-transformations-merged-unreleased"></a>

### 1.5 — document transformations (published)

**Published stable source-only release:** [GMSetzer 1.5.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.5.0) at
`2026-12-25T09:22:31Z`. Immutable annotated tag `v1.5.0` targets `37badb6`.
[Full main CI51677854616](https://github.com/kerker00/GMSetzer/actions/runs/51677854616)
passes all six jobs and required steps at that exact commit, including the
source-free footnote HTML correction. Tagged consumers, exact-version public
resolution, source archives and release metadata are verified in the
[release record](Validation/Release/1.5.0.md). The preparation/checkpoint evidence
below remains historical and does not qualify a different commit.

**Merged release preparation:** [PR #107](https://github.com/kerker00/GMSetzer/pull/107)
merged as `181e205` on 24 December 2026, after preparation based on `f06fa79`. It sets
`GMSetzerVersion.current` to 1.5.0 and adds [final-content 1.5 notes](Releases/1.5.0.md).
The native macOS CI lane gains 45 minutes for cold library/consumer builds and
post-job cache packing; Linux retains 30 minutes. Test commands, required jobs,
cache-key recipe, compatibility/spec baselines and performance budgets are
unchanged. Workflow bytes participate in the exact cache key, so this correction
invalidates earlier native build caches normally.

Preparation checks cover local Debug/Release, repository tools, eight DocC
catalogs, the frozen API guard, version/notes preflight and fresh minimum-Swift
revision consumers on macOS/Linux. Exact executed source/results are recorded
below separately from the remaining main/tag gates. After merge and documentation
reconciliation, run all six CI jobs together on the exact final `main` commit before requesting its tag;
earlier branch checks or partial reruns do not satisfy that gate. Tags, exact-
version clients, source-archive checks and publication remain separate steps.
At preparation time the latest published release was 1.4.0; 1.5.0 is now published.

**Merged post-preparation review correction:**
[PR #108](https://github.com/kerker00/GMSetzer/pull/108) merged as `7d4da9c` on
24 December 2026. Review of `874ef47` reproduced incorrect footnote HTML after
source-free transformations.
The renderer keyed calls by source range, collapsing empty generated ranges into
one entry. The fix uses snapshot-local node indices and retains ownership of
footnote hooks even for unbound calls. Regression coverage exercises copying,
heading/destination operations and combination through both public presentation
APIs, full/grouped output, callout titles, cyclic notes, empty/uncited documents
and caller-hook replacement. The independent fifteen-group release consumer now
also checks combined footnote HTML targets/backlinks and grouped equivalence.

On macOS arm64 / Swift 6.4.2, the fix passes 779 library/spec tests in each of
Debug and Release, including all protected 652 CommonMark / 672 GFM IDs;
the focused HTML/footnote selection passes 26 tests. Eight DocC catalogs build
with warnings as errors, the frozen API guard retains 1,991 declarations and
the version/notes preflight accepts v1.5.0. A separate local path-dependency
consumer passes all fifteen API groups in Debug and Release, including the new
combined-footnote HTML assertions; this is not an anonymous-HTTPS client check.
Logs are ignored under
`.artifacts/source-free-footnote-*`.
[PR Linux build 51673715490](https://github.com/kerker00/GMSetzer/actions/runs/51673715490)
passes ordinary/instrumented builds at `6de669d`.
[Consumer CI51673739359](https://github.com/kerker00/GMSetzer/actions/runs/51673739359)
passes in attempt 1 at that source: macOS Intel / Swift 6.2.3 and Linux x86_64 /
Swift 6.2.0 each pass independent anonymous-HTTPS Debug/Release clients with all
fifteen API groups, including combined-footnote HTML. This consumer-only run
deliberately skips library/SDK/DocC suites and does not qualify changed `main`.
Run all six jobs together on the final main commit after this merge/status
reconciliation before requesting its release tag. The prior exact-main qualification at
`874ef47` remains historical evidence for that source, not for this fix.

**Preparation validation at `110506f`:** macOS arm64 / Swift 6.4.2 passes
776 library/spec tests per Debug/Release configuration, including all protected
652 CommonMark / 672 GFM IDs; repository tools pass 132 Debug tests. Eight DocC
catalogs build with warnings as errors; the frozen 1.0 API guard passes at the
unchanged 1,991 declarations. `setzer-tools release-version v1.5.0` accepts the
matching identity and final-content notes without creating a tag. Workflow YAML
parses with macOS 45 / Linux 30 minute bounds; local links/whitespace checks pass.
The ordinary local cache/Release-symbol controls are the same as the WP15 record
below. Raw logs, consumer receipts and hashes remain ignored under
`.artifacts/release-1.5-preparation/`.

[Consumer CI51649354670](https://github.com/kerker00/GMSetzer/actions/runs/51649354670)
passes in attempt 1 at `110506f`: macOS Intel / Swift 6.2.3 and Linux x86_64 /
Swift 6.2.0 each pass fresh anonymous-HTTPS revision clients in Debug and Release,
fifteen public API groups per mode, runtime version 1.5.0 and verified clean
canonical pins. Library/spec/tool tests, Apple targets and DocC are skipped in
this focused profile as intended; local evidence is listed above. The ordinary/
instrumented Linux PR build also passes. The evidence follow-up changes only
this handbook; identity, notes, workflow, library/test/tool and manifest bytes
remain those of `110506f`. This was preparation evidence; a complete single-attempt
exact-main six-job run and subsequent exact-version tag consumers were still open
at that checkpoint. The final release record above supplies the later evidence.

**Merge and qualification boundary:** merge `181e205` matches reviewed head
`718e983` exactly. The contained local/remote preparation branches are retired;
`main` is active. This descriptive reconciliation precedes the final qualification
run. Its exact source must pass all six jobs and required steps together, verified
through `setzer-tools release-qualification`, before tagging. Any later commit
requires a fresh exact-commit qualification; branch/profile evidence cannot
replace it. Final-main receipts and logs stay in ignored
`.artifacts/release-1.5-final/`. Tagging and publication remain owner-controlled.

**Merged and included in 1.5.0:** PR #103 merged WP15.1–2 into `main` as `521cba5`.
PR #105 integrated the architecture corrections from PR #104 into `main` as
`606f3e4`. PR #106 merged WP15.3–4 and integrated branch acceptance as `24cd13c`
on 24 December 2026. These changes are published in 1.5.0; the checkpoint
validation below retains its original source scope.
The foundation provides read-only whole-document copy plans, complete-only results, deterministic reports,
independent per-phase budgets, new-view ownership and explicit per-node provenance.
Source-backed metadata becomes source-free verbatim content. Native extension
payloads, custom fallbacks and rendering policy are retained; raw HTML and unknown
custom nodes require explicit retention. No source ranges/tokens are attributed
to generated content. See the [public contract](DocumentTransformations.md) and
[1.5 plan](Plans/release-1.5-document-transformations.md).

**WP15.1 validation at `1bb3295`, 24 December 2026:** macOS arm64 / Apple Swift 6.4.2 passes
737 library/spec tests in Debug and Release (722 parser/library tests in 85
suites plus 15 specification/writer corpus tests in three suites, per mode).
The 12 new transformation tests cover source-free/source-backed inputs, unchanged
payloads/topology, exact-view ownership, repeat execution, explicit retention,
front-matter materialization, oversized kind/metadata keys,
fallbacks/recursive attributes/reference budgets, non-preorder storage, diagnostic truncation, every cancellation checkpoint and
work exhaustion after successful preparation. All protected 652 CommonMark and
672 GFM IDs pass in each mode. Writer/reparse checks preserve declared semantics
and normalization, including cyclic footnotes, callouts and opaque math.

Commands: `swift test --disable-sandbox --cache-path /private/tmp/gmsetzer-spm-cache`
and the same command with `-c release`, using
`CLANG_MODULE_CACHE_PATH=/private/tmp/gmsetzer-clang-cache`. The first restricted
Release attempt stopped in `dsymutil` with a filesystem-permission error; the
unchanged command passes with the required filesystem access. Seven DocC catalogs
build with warnings as errors using `setzer-tools build-docs --output-dir
.artifacts/wp15-1/documentation`; `setzer-tools check-api --graph-dir
.artifacts/wp15-1/documentation/symbolgraph` passes at 1,899 source declarations,
additive to the frozen 1.0 baseline. Existing manifests/spec baselines are unchanged.
New local documentation destinations exist and `git diff --check` passes.
Raw logs and generated documentation remain ignored under `.artifacts/wp15-1/`.

**WP15.2 implementation:** `HeadingLevelChange`, `HeadingTransformScope` and
`DocumentHeadingEdit` extend the shared plan with complete typed edits. Explicit
deltas and simultaneous level mappings apply to the original document, an owned
subtree or a container-scoped section. Invalid configuration, foreign scopes,
selections below opaque barriers and targets outside 1...6 refuse without a partial plan. All other
payloads/topology stay unchanged; native body containers permit heading changes,
while opaque custom subtrees and hidden HTML/code/math content stay untouched.
Diagnostics remain in input preorder and independent of complete edit inspection.

**WP15.2 validation at `a98f916`, 24 December 2026:** macOS arm64 / Apple Swift 6.4.2 passes
750 library/spec tests in Debug and Release (735 parser/library tests in 86
suites plus 15 specification/writer corpus tests in three suites, per mode).
The 13 new heading tests cover explicit shifts/mappings and boundary levels,
original section membership, nested containers, source-free metadata/native
bodies, unchanged tables/inlines/URLs/topology, non-preorder storage, immutable
inputs, foreign/stale scopes, opaque barriers, zero-change scopes, complete edit
inspection despite diagnostic truncation, provenance, all cancellation checkpoints
and planning/execution work exhaustion. Requested semantic changes and unchanged
content are checked independently before writer/reparse normalization checks.
All 652 CommonMark and 672 GFM IDs remain protected and pass in both modes.

The same local test/cache commands as WP15.1 pass, with the established filesystem
access for Release debug symbols. Seven DocC catalogs build with warnings as
errors using `setzer-tools build-docs --output-dir .artifacts/wp15-2/documentation`;
the frozen API guard passes at 1,913 source declarations, 14 additive declarations
since WP15.1. New public Markdown symbols have source comments. New local
Markdown destinations exist and `git diff --check` passes. Manifests/spec/API
baselines are unchanged; raw logs and generated documentation remain ignored
under `.artifacts/wp15-2/`.

At this historical WP15.2 checkpoint, destination rewriting, combination and
integrated WP15.R acceptance remained open. These local test records do not claim publication, full platform qualification,
Apple SDK execution, consumer adoption or new benchmark sampling. Merge/integration
state is recorded above; the later PR Linux build evidence is recorded below.

<a id="wp1534-and-integrated-branch-acceptance--24-december-2026"></a>

### WP15.3–4 and integrated branch acceptance — 24 December 2026

Merged into `main` through [PR #106](https://github.com/kerker00/GMSetzer/pull/106)
as `24cd13c`, after implementation on `feature/1.5-destinations-and-combination`
based on `6eb5a98`:
scoped typed destination mapping and ordered block/section/document combination.
URI scheme/spelling admission runs before the pure mapper and after replacements;
callbacks run only in planning. Complete typed edit lists survive diagnostic
truncation. Combination closes shared/cyclic footnote dependencies, reserves all
original parser-equivalent labels, renames later collisions deterministically,
rewrites matching calls and verifies exact origin bindings. Multiple selected
metadata blocks refuse by default; explicit omission or zero-based input selection
never merges decoded YAML/TOML. Fragment preservation/refusal and differing
rendering policies are explicit. Repeated input views have distinct slot provenance;
the synthesized root lists its original roots separately. Both operations preserve
source-free output, immutable inputs and complete-only failure/cancellation.

The retained independent consumer grows from eleven to fifteen public API groups,
including HTML import → heading adjustment → destination mapping → combination,
cyclic footnotes, conflicting metadata and standalone extension HTML. Its current
client uses the WP15 symbols published in 1.5.0; earlier tags retain
their own consumer template. No consumer checkout, OCR, resource acquisition or
runtime external dependency is introduced. See [contracts/examples](DocumentTransformations.md).

**Local validation at `53b67de`:** macOS arm64 / Apple Swift 6.4.2 passes
776 library/spec tests per Debug/Release configuration (760 parser/library tests
in 90 suites, 15 spec/writer tests in three suites, one independent extension-HTML
test). All protected 652 CommonMark / 672 GFM IDs pass. The 21 added tests include
all planning/execution cancellation checkpoints on deliberate fixtures, collision
binding checks, metadata/URI policy refusals, aggregate limits and non-preorder
storage. The repository tools pass 132 Debug tests in 24 suites. All eight DocC
catalogs pass with warnings as errors; the frozen 1.0 API guard passes at 1,991
source declarations (65 additive since `6eb5a98`), with source comments for every
Markdown public symbol. A separate local-package client passes all fifteen API
groups in Debug; it is supplementary to the anonymous-HTTPS CI clients.

Commands use the established `CLANG_MODULE_CACHE_PATH=/private/tmp/gmsetzer-clang-cache`,
`--disable-sandbox` and `--cache-path /private/tmp/gmsetzer-spm-cache` controls:
`swift test` in Debug and Release, `swift test --package-path Tools/SetzerTools`,
`setzer-tools build-docs --output-dir .artifacts/wp15-completion/documentation`
and `setzer-tools check-api --graph-dir .artifacts/wp15-completion/documentation/symbolgraph`.
Release symbol generation uses the established external filesystem access.
`swift package show-dependencies` reports none; runtime source checks find no
new Foundation imports, unsafe concurrency annotations or unchecked casts. Root manifest,
workflows, protected specification/API baselines and notices are unchanged.
Raw logs, scope hashes, generated documentation and SHA-256 manifest remain in
ignored `.artifacts/wp15-completion/`.

**Platform acceptance at `53b67de`:** [CI51627068036](https://github.com/kerker00/GMSetzer/actions/runs/51627068036)
executes all planned checks: macOS Intel / Swift 6.2.3 and Linux x86_64 / Swift
6.2.0 each pass 776 library/spec tests in Debug and Release. Both native hosts
pass 132 repository-tool tests and 36 development-tool tests per Debug/Release
configuration; Release benchmarks list without sampling. Four fresh anonymous-HTTPS
revision clients pass fifteen public API groups each and verify canonical clean
`53b67de` pins. All seven Apple deployment variants build every library module
at declared floors with the existing Xcode 26.2 SDKs. Eight DocC catalogs and the
frozen 1.0 API guard pass under Swift 6.2 (1,991 declarations).

Attempt 1 completes every test, consumer and SDK/documentation check successfully,
but the macOS library job reaches its 30-minute job limit while packing the exact
build cache after its successful consumer step. The other five jobs finish green.
The isolated macOS rerun succeeds in attempt 2, including both consumer modes and
the cache save; all six final job statuses are green. The other five successes
retain their original executed evidence. The following evidence update changes
documentation only; library, test, client, tool, manifest and workflow bytes remain
those of `53b67de`. This is branch acceptance, not the complete single-attempt
exact-main qualification required by the release gate. This branch
acceptance does not qualify a final main commit or publish 1.5. Runtime identity,
latest tag and stable release remain 1.4.0; final-main qualification, release-source
preparation, a tag and publication remain separate gates. No benchmark campaign or
device/simulator runtime acceptance is claimed.

**Merge and cleanup:** the `24cd13c` merge tree matches the reviewed `39f1c7c`
branch head exactly. Both feature-branch tips were contained in `origin/main`;
the local/remote feature branches are retired and `main` is active. The older
`feature/parser-throughput` branch was initially retained with eight unmerged
original commits. On 24 December the owner authorized deleting it without a new
archive after verifying its useful changes were already selectively integrated
through `00c55a3`, `d48c174` and `0aa3109` (included in 1.1.0). The local branch at
`52dee26` is now removed; no remote branch or additional worktree existed. See
[the integration record](Plans/parser-techniques.md#scope-and-evidence).
This documentation reconciliation adds no new library/platform execution or release qualification.

### Release pipeline — WP-R2 merged

[PR #102](https://github.com/kerker00/GMSetzer/pull/102), merged as `60e9599`,
adds exact native library/repository-tool build
caches and a focused `repository_tools_only` Debug/Release profile. Compiler,
OS/architecture/image, SDK/Xcode, tracked paths/modes, source/test/manifest bytes
and workflow recipe participate in keys. There are no prefix restores; all
original test commands still execute. Independent consumers remain fresh and
consumer-only runs never restore source-build caches. The six-job release
qualification policy is unchanged. Development-tool/DocC/Apple caching and
runner parallelism remain outside this bounded package.

At `365f420`, [CI51444160921](https://github.com/kerker00/GMSetzer/actions/runs/51444160921)
passes final-key cold and warm runs on macOS Intel / Swift 6.2.3 and Linux
x86_64 / Swift 6.2.0: 132 repository-tool tests in both configurations per host
and attempt. Debug+Release step time falls from 73 to 4 s on Linux and 271 to
22 s on macOS, with warm restoration adding 2/14 s respectively. These are
observed step timings, not guaranteed full-release speedups. Temporary Git
fixtures verify key invalidation and reproduce the old annotated-tag collision;
the corrected private-ref fetch passes all four 1.4 version clients. See the
[pipeline plan](Plans/release-pipeline-efficiency.md#wp-r2-measurements--23-december-2026)
for exact sources and retained raw evidence. The accepted `6bb1c34` tree matches
the merge exactly; the contained feature branch is retired and main is active.
Native cold/warm CI51441645945 at `193f273` passes 725 library/spec tests per
OS/mode, 131 tool Debug tests, four eleven-group revision clients and seven
DocC/API catalogs. Library Debug+Release step time is 497 → 34 s on Linux and
1,105 → 237 s on macOS, with warm restoration adding 2/44 s. This earlier recipe
predates the conservative path/mode-key tightening; cached paths, normalization
and library commands are unchanged. Final-key/tool-test qualification is recorded
separately above. Library/test/manifest/API/spec inputs match published 1.4.0;
no execution is claimed at a later descriptive-only head.
The [1.5 transformation plan](Plans/release-1.5-document-transformations.md)
is included as planned work in that merged package; no 1.5 runtime API was
introduced by WP-R2. WP15.1–2 work is recorded separately above.

Historical implementation and qualification narratives through 1.3 are in
[development history](Validation/DevelopmentHistory.md). Current public contracts
remain in the [package guide](README.md) and dedicated service/conversion guides.

<a id="architecture-maintenance--feature-branch"></a>

### Architecture maintenance — merged

PR #105 integrated the December feedback into `main` as `606f3e4`, following
PR #104's merge into the transform branch (`50a6c70`). Runtime, test, manifest
and executable workflow/tool inputs match reviewed `d94da53`; only descriptive
merge reconciliation differs. Both transform branches were removed locally and
remotely after verified containment and open-PR checks. The unmerged older
`feature/parser-throughput` branch was retained at that cleanup and later retired
under the owner's explicit instruction recorded above; main is active. No runtime tests
were repeated for this descriptive cleanup. Implemented corrections: located
front-matter refusal/limits, a descriptor-derived native registry, the independent
extension HTML product with compatible wrappers, unified development switches,
a Linux PR build and a shortened developer handbook. Earlier checkpoints and
proposals moved with their references; raw run archives remain ignored.
See [decisions and deferred boundaries](Plans/architecture-maintenance.md).
**Local validation, 24 December 2026:** macOS arm64 / Swift 6.4.2 passes
755 library/spec tests per Debug/Release configuration: 739 in 88 parser/library
suites, 15 in three spec/writer suites and one independent-product test. All
652 CommonMark and 672 GFM IDs pass in each mode. The 132 repository-tool tests
pass after relocating their frozen-table input; 10 instrumented parser/analysis
probe tests pass with both new flags. Forty-four source/tool files match the
old source after flag-only normalization, preserving ordinary-off and complete-
instrumented configurations. No prototype is adopted into the public default.

Eight warning-as-error DocC catalogs and the unchanged frozen API guard pass
at 1,926 declarations across eight modules. A separate local consumer builds and
renders extension HTML without the umbrella, analysis or Markdown-conversion
modules. The new workflow parses and retains a single read-only Linux PR job;
its ordinary/instrumented build commands compile locally. All 244 checked local
links/fragments resolve. Raw logs, isolated builds and equivalence/link receipts
remain ignored under `.artifacts/architecture-feedback/`.

Commands use the same local cache controls as WP15.1–2: full `swift test` in
Debug/Release; `swift test --package-path Tools/SetzerTools`; focused
`swift test --package-path Tools --filter '(AnalysisPhaseProbeTests|ParserPhaseProbeTests)'`
with `-Xswiftc -enable-testing -Xswiftc -DGMSETZER_EXPERIMENTS -Xswiftc -DGMSETZER_PROBE`;
and `setzer-tools build-docs`/`check-api` under the feedback artifact directory.
[PR CI51593892091](https://github.com/kerker00/GMSetzer/actions/runs/51593892091)
passes at `d94da53`: Linux/Swift 6.2 ordinary and experiment/probe library builds
both succeed. The run is a pull-request build; it executes no library test suite.
This adds Linux/minimum-Swift build proof only, not Linux test execution, the
Apple SDK matrix, a new performance result or release qualification/publication.

## Requirements

- Preserve CommonMark 0.31.2 and the pinned GFM corpus with explicit profiles.
  Protect all recorded 652 CommonMark and 672 GFM example IDs; one new pass
  never compensates for a regression. Fixture/pin updates need separate review.
- Preserve the seven existing products and add `SetzerExtensionsHTML`
  without removing or renaming the original umbrella declarations. Keep pure Swift, Swift 6.2, macOS 15 / iOS 18 / visionOS 2
  deployment declarations and Linux support. Library targets use only this
  package and the Swift standard library, with no Foundation or runtime dependency.
- Retain original source bytes, immutable validated trees, exact source/token
  coordinates, portable diagnostics and advisory edits. Validation stays active
  in Release. New syntax is opt-in through the existing extension boundary.
- Keep safe-default HTML, explicit raw-HTML/hook trust and original-byte fix
  preconditions. Protect legal literal fallbacks rather than treating unfinished
  Markdown as syntax errors.
- Use iterative built-in traversal, checked limits, hostile-input tests and
  measured performance. Arbitrary callbacks remain trusted compiled code.
  Depth limits do not promise bounded time/output or total peak memory.
- Keep application sessions/revisions, scheduling, themes, localization choice,
  file/network loading and UI/device tests with consumers. No sibling checkout
  may be required to build, test or release this package.
- Follow the [1.x source-compatibility policy](README.md#source-compatibility).
  Binary ABI, persistent trees/IDs, fixed timings and cross-edit identity are
  outside that contract.

## Architecture

| Product | Responsibility | Library dependencies |
| --- | --- | --- |
| `SetzerSyntax` | Validated tree, original ranges/tokens, source/index queries, portable diagnostics and fixes | Swift standard library |
| `SetzerParser` | Block/inline parser, profiles, checked custom rules and transforms | `SetzerSyntax` |
| `SetzerExtensions` | Optional front matter, footnotes, math, alerts and callouts | `SetzerParser`, `SetzerSyntax` |
| `SetzerHTML` | Full/prepared HTML, safe defaults, anchors and hooks | `SetzerSyntax` |
| `SetzerAnalysis` | Three stable 1.0 native rules; configurable document/workspace, metadata and generated-content analysis with advisory fix metadata and English/German messages | `SetzerSyntax` |
| `SetzerMarkdown` | Verified CommonMark/GFM writer, generated trees, bounded HTML input, conversion reports and destination policies (published 1.3) | `SetzerSyntax`, `SetzerParser`, `SetzerExtensions`, `SetzerHTML` |
| `SetzerExtensionsHTML` | Native footnote/admonition HTML; independent of analysis and Markdown conversion | `SetzerSyntax`, `SetzerExtensions`, `SetzerHTML` |
| `GMSetzer` | Re-exports, validated `MarkdownHTML`, compatible footnote/admonition wrappers | All seven lower-level products |

Parsing works over contiguous UTF-8 bytes and a flat value tree. The pipeline
is block parsing, pre-inline transforms, inline resolution, post-inline
transforms. Block continuation uses projected physical lines over the original
source; inline delimiter/bracket state stays internal to one parse. References
resolve over the complete block tree. GFM syntax is core built-in selection;
optional syntax exercises the custom-node boundary.

`Document`, `SourceIndex`, `DocumentIndex`, findings and fixes are snapshot-bound.
Optional indexes/analysis are built only when needed; reparsing and rebuilding
services for a new snapshot remain linear work. There is no incremental parser
or input-streaming API. Progressive HTML starts after a complete parse and
retains its document; a soft group budget is not a memory cap.

Runtime table generation is reproducible from pinned source data under
`Scripts/Data`; Unicode/HTML tables carry versions, hashes and notices.
`Tools/` alone contains development/reference/benchmark package dependencies.
DocC builds use the installed toolchain; the library gains no plugin dependency.
Keep the portable byte-buffer path: adopting `Span`/`UTF8Span` requires an
availability check against deployment targets, not merely a current host build.

## Validation

Run from the repository root:

```sh
swift test
swift test -c release
swift test --package-path Tools/SetzerTools
swift run --package-path Tools/SetzerTools setzer-tools build-docs
swift run --package-path Tools/SetzerTools setzer-tools check-api --graph-dir .build/documentation/symbolgraph
swift run --package-path Tools/SetzerTools setzer-tools release-version v1.0.0
```

The last command is a version/notes preflight; it creates no tag.

### Repository tools

`Tools/SetzerTools` supplies dependency-free maintenance commands; `Tools/` holds
optional benchmarks/reference dependencies. Build all eight DocC catalogs with
warnings as errors and preserve the frozen 1.0 API. The new extension HTML
product is independently importable; the umbrella keeps its original wrappers.
See [historical tooling records](Validation/ToolingHistory.md) for port receipts
and former commands. Full benchmarks and long campaigns need owner approval.

Full release qualification remains manual/tag-driven through `ci.yml` and
`release.yml`. `pr-build.yml` adds one automatic Linux/Swift 6.2 job per PR,
compiling ordinary library modules and the retained experiment/probe combination.
It neither runs full release suites nor satisfies the unchanged release gate.
The workflow uses read-only permissions, no persisted credentials and cancels
superseded runs. Its remote execution requires a pushed branch/PR; local builds
alone do not establish that the GitHub lane passed.

Current development switches are `GMSETZER_EXPERIMENTS` (retained prototype
candidates) and `GMSETZER_PROBE` (parser and analysis instrumentation). Both are
off by default. See [maintenance decisions](Plans/architecture-maintenance.md)
for scope, equivalent old configurations and retirement gates. Original
measurement commands retain their old switches in historical records and must
be run at their recorded source. Never combine receipts across changed recipes.

## API compatibility checks

Build DocC and check the inventory with:

```sh
swift run --package-path Tools/SetzerTools setzer-tools build-docs
swift run --package-path Tools/SetzerTools setzer-tools check-api --graph-dir .build/documentation/symbolgraph
```

The checker rejects removed/changed declarations, lost conformances and cases
added to existing enums, while allowing additive methods/types. Regression
tests exercise these boundaries. Further checks cover extraction-format
normalisation without accepting removal of the defining type or its extension
members. A new baseline is created only with
`--write-baseline`, which refuses to overwrite an existing file. Do not reset
the baseline to hide a breaking change.

Swift 6.2 omits `@Sendable` in some callback display signatures. Only this
display omission is accepted, and only when the complete actual source header
matches the baseline's lexical tokens, including each annotation's position.
A missing annotation, an annotation on another parameter or one found only
inside a function body still fails. The reviewed baseline is not rewritten
to accommodate the older compiler.

Symbol graphs do not establish behavioural compatibility, default-argument
values, raw string identifiers, binary ABI or specification correctness. Those
remain source review, protected tests and release-review responsibilities.

## Performance measurements

Use [the current timing summary](Performance/1.1.0.md) and
[historical measurement instructions](Validation/ToolingHistory.md#performance-measurements)
for scope, reference identities and retained evidence. Obtain approval for full
benchmarks or long campaigns. Public synchronous lint timing and both native
latency targets remain open; old async prototype measurements do not close them.
Keep validators, frozen workloads and budgets unchanged when comparing a change.

## Release checklist

**WP-R1 validation, 23 December 2026 (merged in PR #100 as `3767540`):** macOS arm64 / Swift 6.4.2
repository-tool tests pass in Debug and Release: 131 tests in 23 suites per mode
(15 new tests, including parameterized refusals). Real GitHub API verification
accepts complete main run 51363272767 for exact `ca7d158`, including repository,
workflow, attempt, six jobs and required steps. The changed YAML parses locally.
Library sources, root manifest, library/spec tests, public API baselines and the
nine-group consumer fixture are unchanged; their 1.3 qualification is retained
at its original source. No library-suite repetition or benchmark sampling is
claimed. [Consumer-only CI51407812961](https://github.com/kerker00/GMSetzer/actions/runs/51407812961)
passes at `cc513fea4abaf1bacf6ebc498a44abd873bfda09`: Linux x86_64 / Swift
6.2.0 and macOS Intel / Swift 6.2.3 each pass 131 repository-tool tests in both
Debug/Release and both exact-version 1.3.0 clients, with nine public API groups
per client and resolved/clean canonical `ca7d158`. Full library/spec steps and
Apple/DocC/development jobs are skipped as intended. Actual consumer steps take
1m46s on Linux and 6m15s on macOS; runner/compile variation prevents a fixed
end-to-end speed claim. The manual jobs include additional pipeline-tool tests.

The final workflow delta splits those already exercised steps and limits tool
tests to manual rehearsals/full CI; tag calls reuse main's tool-test evidence.
The Swift tools/tests/client bytes are unchanged from `cc513fe`. Local YAML
parsing and the main/manual-rehearsal/tag condition truth table pass. No new
tag/draft/publication or tag-event workflow run was part of WP-R1. Raw logs,
receipts and SHA-256 manifest are in ignored `.artifacts/release-r1/`.

The WP-R1 workflow change reuses complete exact-commit main qualification;
see the [implementation and rehearsal](Plans/release-pipeline-efficiency.md#wp-r1-implementation--23-december-2026).
This checklist applies after [PR #100](https://github.com/kerker00/GMSetzer/pull/100)
merged as `3767540`. Existing release tags retain their original workflow and
evidence. No cache qualifies a release; the complete main run remains mandatory.

The owner merges. Existing source-preparation and push/PR authorization does
not create authorization for tags, release publication or Index submission.
Follow each explicit confirmation at its corresponding step.

1. Prepare `Docs/Releases/<version>.md` and the matching
   `GMSetzerVersion.current`. Review the source-compatibility policy and baseline,
   limitations, platform evidence, examples and notices. Merge the preparation
   PR, then run CI manually on `main` (`gh workflow run ci.yml --ref main -f development_tools=true -f apple_targets=true -f release_consumer=true`) and
   require all six jobs and their required steps to pass for that exact commit
   before tagging. SetzerTools verifies canonical repository/workflow, manual main
   event, run attempt and complete scope through the GitHub API. A partial rerun
   is insufficient; rerun all jobs. Descriptive changes after qualification require
   qualifying their new exact commit, too.
2. After owner confirmation of the exact merged commit/version, fetch `main`,
   check a clean checkout and create/push an annotated immutable `vMAJOR.MINOR.PATCH`
   tag at that commit. Never move or overwrite a published tag.
3. `.github/workflows/release.yml` verifies tag shape, main ancestry, runtime
   identity and final nonempty notes, and verifies complete main qualification
   for the exact tag commit. It calls CI in `consumer_only` mode: fresh exact-
   version Debug/Release clients on macOS and Linux. It then creates a draft. Missing/incomplete evidence or an API error
   blocks preparation. It does not repeat library/spec, DocC, development-tool or
   Apple qualification or repository-tool tests. Manual consumer-only rehearsals
   additionally test repository tools in Debug/Release. Versions
   below 1.0 are prereleases. A rerun leaves an existing release untouched.
4. Verify the draft's exact notes, tag target, flags and zero uploaded assets,
   successful tagged checks, a fresh unauthenticated public-HTTPS exact-version
   SwiftPM consumer and both automatic GitHub source ZIP/tar.gz URLs. A revision
   consumer before tagging does not replace this exact-version check.
5. Publish after owner confirmation and record the URL, checks and immutable
   target under `Docs/Validation/Release/<version>.md`. Releases are source only;
   SwiftPM resolves Git tags, not release assets or a package registry. A tag
   is already publicly resolvable while a GitHub release remains a draft.
6. Prepare Swift Package Index inclusion with canonical URL
   `https://github.com/kerker00/GMSetzer.git`, checking an existing listing first.
   Review the exact externally visible request and obtain confirmation before
   submitting. After real builds exist, verify the eight documentation targets
   and add only verified package/documentation/badge URLs to the README.
7. After a confirmed merge, follow the repository's
   [branch cleanup](../.claude/skills/branch-cleanup/SKILL.md): prove tip containment,
   protect open PRs and dirty worktrees, remove only verified merged branches
   and reconcile current documentation. The owner retains merge/publication control.

The [1.0 preparation record](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md) links local and minimum-
compiler checks, the retained independent consumer probe and prepared Index data.
Published [0.4.0](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/0.4.0.md), [0.5.0](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/0.5.0.md)
and [0.6.0](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/0.6.0.md) records describe their own tags.

The Index's [inclusion requirements](https://swiftpackageindex.com/add-a-package)
are a public root Swift package, a SemVer tag, valid latest-toolchain
`swift package dump-package` JSON and a compiling package. Version 1.0 is not
required merely for inclusion. Root `.spi.yml` lists all eight documentation
products with `GMSetzer` as the landing target. SPI injects its documentation
plugin; no runtime/plugin dependency is added to this library. Local catalogs
and CI establish package readiness, not an accepted SPI listing/build.

## Roadmap

Later stages are proposed work packages, not published capabilities or dates.
Minor-version labels express sequence and can be split by acceptance needs.
Finish the existing stable release before introducing more syntax. Preserve
CommonMark/GFM and 1.x source compatibility: new syntax is independently opt-in
with exact original-byte provenance and a defined safe HTML policy. Use custom
nodes; adding cases to existing public enums is outside the minor-release policy.

The [historical release implementation plans](Releases/DevelopmentRoadmapHistory.md)
retain the 1.0–1.4 roadmap, native-lint proposal and checkpoint gates. Releases
through 1.6 are published. The next proposed focus is source-preserving editing;
its scope and release labels remain proposals until selected.

<a id="15--validated-document-transformations-merged-unreleased"></a>

### 1.5 — validated document transformations (published)

The owner agreed this next scope on 23 December 2026 after 1.4 and the bounded
WP-R2 cache work. The [delivery plan](Plans/release-1.5-document-transformations.md)
defines heading hierarchy changes, pure link/image destination mapping and
combining selected content with dependency reconciliation. Shared preflight,
budgets, reports and origin mappings come first; transforms return new validated
source-free snapshots without changing inputs or inventing source coordinates.
WP15.1–2 merged into `main` via PR #103 (`521cba5`), with copy/scoped heading
plans, source-free results and explicit provenance. They ship in 1.5.0;
PR #105 integrated the architecture corrections into `main` as `606f3e4`.
WP15.3–4 and integrated branch acceptance merged through PR #106 as `24cd13c`.
PR #108 corrected footnote HTML identity after source-free transformations.
Final-main qualification, tagged checks and publication are complete; see the
[release record](Validation/Release/1.5.0.md) and
[transformation contract](DocumentTransformations.md).
HTML and later scan adapters can use the same cleanup path; OCR/PDF decoding and resource I/O stay
in adapters. Source-splice editing requires a separate invalidation contract.

### 1.6 — native editor facts and checked edits (published)

Bounded selected safe fixes, navigation/completion facts, checked reference/file
rename, opt-in footnote facts and portable logical filename checking are
published. See the [release record](Validation/Release/1.6.0.md).
This finishes native prerequisites for consumers' first editor-server delivery;
consumers still own tagged adoption, distribution and UI acceptance.

### 1.7 — editing, lists, tables and TOC (selected; implementation started)

Owner decision, 31 December 2026: deliver source-preserving commands, list
comfort, table tools and a TOC generator together in 1.7. The
[delivery plan](Plans/release-1.7-source-editing.md) separates six reviewable
packages, not releases. R1 implements snapshot-bound plans and initial ATX
heading/task actions, merged through [PR #123](https://github.com/kerker00/GMSetzer/pull/123)
at `a8f983c831a571b2362a3ea0d12964f22ced31bd`. R2 inline commands are merged
through PR #124. R3 lists merged in PR #125; keyboard-review fixes in PR #126 are qualified
and merged; R4 tables in PR #127 are qualified, pending owner review/merge. TOC and
integrated release acceptance remain required and open.
The first PR does not constitute a complete 1.7 release. No 1.7 tag is created.

### 1.7 R1 qualification and merge — 31 December 2026

Snapshot-bound plans and initial ATX heading/task commands are merged in
[PR #123](https://github.com/kerker00/GMSetzer/pull/123). The merge tree matches
the qualified branch tip; its local/remote branch was removed after containment
and dependent-PR checks. R2 implementation/qualification follows below.
Runtime/test commit `d8e5e065b15a182399f1dcc8274351d4c2f7cb1e` passes all
828 tests in both Debug and Release on macOS arm64 / Apple Swift 6.4.2,
PowerG5 Linux x86_64 / Swift 6.4.4 and PiPi Linux aarch64 / Debian 13.7 /
Swift 6.4.2 / 16 KiB pages. Linux builds use one job and isolated directories;
PiPi's verified sources come from the Mac without Internet access.
Every configuration retains 652 CommonMark and 672 GFM examples; ten new
command tests cover the 36 heading
level combinations, stale snapshots, boundaries, grammar and resource limits.
Eight DocC archives build and the unchanged frozen API guard passes at 2,081
declarations. The minimum Swift 6.2 Linux ordinary/instrumented PR build passes
([CI 52971787977](https://github.com/kerker00/GMSetzer/actions/runs/52971787977));
that lane is build-only. Final minimum-toolchain test/release-client checks and
integrated R2–R6 acceptance remain open. See [contract and evidence](SourceEditing.md).

### 1.7 R2 inline commands — qualified and merged

Merged PR #124 adds snapshot-bound apply/remove/toggle for
emphasis, strong, strikethrough and code spans. Exact selection admission,
candidate wrapper/code validation and linked-tree semantic comparison protect
unrelated content and reference keys/forms, including equal-URL retargeting.
Code removal escapes its literal rather than activating its Markdown source.
Runtime/test commit `a93ba7dd8a0f19613856c6366fe61cfea70b41ab` in
[PR #124](https://github.com/kerker00/GMSetzer/pull/124) passes all 858 tests per
configuration in Debug and Release on Mac arm64 / Apple Swift 6.4.2, PowerG5
Linux x86_64 / Swift 6.4.4 and PiPi Linux aarch64 / Swift 6.4.2 / 16 KiB pages.
Each configuration retains all 652 CommonMark and 672 GFM IDs. Thirty focused
public-API regressions, all eight DocC builds and the unchanged frozen API guard
at 2,095 declarations pass. The minimum Swift 6.2 Linux ordinary/instrumented
[PR build](https://github.com/kerker00/GMSetzer/actions/runs/53003114596) passes;
this lane is build-only. Subsequent qualification prose does not change the
tested runtime/fixtures. No benchmark, consumer UI or final release result is claimed. The
[contract](SourceEditing.md#inline-formatting-r2) records all unsupported contexts
and cumulative budgets. Lists, tables, TOC and integrated 1.7 acceptance remain
required. The post-R1 descriptive merge reconciliation is included in that PR.

**Merge and cleanup, 1 January 2027:** PR #124 merged at
`f2483f3a5a4bd27fcc5763b601ee5c5b901c3788`, with the exact tree of qualified
head `ed7aacd930ac7c1f08f2df242ac263e04d79a928`. After containment, open/dependent
PR and worktree checks, its local/remote branch was removed. Main was
fast-forwarded before activating R3 in the owner's normal checkout. The R3 PR
carries this descriptive reconciliation; no runtime qualification is inferred
from the merge alone.

### 1.7 R3 list commands — merged; keyboard correction PR #126 qualified

Merged PR #125 adds continuation/empty-prefix exit, moving one
item subtree in/out and immediate ordered-list renumbering, with exact resulting
UTF-8 carets. Shared package-only container facts reuse the native parser's
own marker, quote and indentation grammar. An independently constructed item
hierarchy and full candidate reparse validate the declared delta, text, block
payloads and reference keys/forms. Within the admitted scope, list grouping and
tightness follow the resulting markers and blank lines; outside list payloads
remain exact. See [contract](ListEditing.md) for boundaries and refusals.

Runtime/test commit `a8987c80cf6d148ea63c2f02a1d5c3fd9cd3131d` in
[PR #125](https://github.com/kerker00/GMSetzer/pull/125) passes all 882 tests per
verified configuration: Debug and Release on Mac arm64 / Apple Swift 6.4.2 and
PowerG5 Linux x86_64 / Swift 6.4.4, plus Debug on PiPi Linux aarch64 /
Debian 13.7 / Swift 6.4.2 / 16 KiB pages. Each passes 15 spec-harness,
866 parser/library and one independent extension-HTML test, retaining all
652 CommonMark and 672 GFM IDs. All 24 focused command tests, eight DocC archives
and the unchanged frozen API guard at 2,103 declarations pass. The corrected
source includes exact-caret regressions for required paragraph separators;
earlier source results are retained as superseded evidence. Later qualification
prose does not change the tested runtime/fixtures. The minimum Swift 6.2 Linux
ordinary/instrumented [PR build](https://github.com/kerker00/GMSetzer/actions/runs/53170025280)
passes; this lane runs no tests.

**Historical platform gap closed:** the initially uncollected PiPi Release
result was later recovered after restoring the physical laboratory connection.
Exit status 0, the verified original source archive and all 882 tests establish
the old `a8987c8` Release result. That supplemental receipt does not qualify
subsequent keyboard corrections.
No network/host configuration, installs, GUI tests or new environments were made.
Linux builds use one job and isolated task directories; PiPi retains Internet
isolation. Raw logs, source/evidence archive and a verified hash manifest remain
in ignored `.artifacts/source-edit-1.7-R3/`.
See [contract and qualification](ListEditing.md). R4 tables, R5 TOC,
full minimum-toolchain tests, fresh release clients and R6 integrated acceptance
remain required before 1.7 release readiness.

**Merge and keyboard review:** PR #125 merged at
`bf467c21810a1c4bcdd3a4b88c1a86979b8e2936`, with the exact tree of reviewed head
`0f813ef54c619d239bb7189d012e133493669020`. Containment, dependent/open PR and
worktree checks passed. Its verified local/remote feature branches were removed;
`fix/1.7-list-keyboard-behavior` is active in the normal checkout. This correction
PR carries merge-status reconciliation; no direct main documentation push was made.

The owner's subsequent static review exposed keyboard interactions missing from
the original fixtures. Thirty-six focused list tests now pass, including twelve
new regression tests for marker zeros, column-zero ownership, continuation-line
Enter, native gaps, Enter→Tab, quote break/exit sequences, child padding, lazy
outdent, compact quotes, tab code and a 6,000-item capacity fixture. All code
payload bytes are checked. List defaults are now 1,000,000 aggregate visits and
records; the previous 200,000 record default refused the capacity fixture.
The 8 MiB source/candidate, 64 MiB cumulative output and 128 Mi work bounds
remain unchanged. Explicit limits/cancellation still refuse atomically.

Runtime/test commit `07382f435ae4673b5f64bff72803a1300caaa54d` in
[PR #126](https://github.com/kerker00/GMSetzer/pull/126) passes all 894 tests per
configuration in complete Debug and Release on Mac arm64 / Apple Swift 6.4.2,
PowerG5 Linux x86_64 / Swift 6.4.4 and PiPi Linux aarch64 / Debian 13.7 /
Swift 6.4.2 / 16 KiB pages. Each passes 15 spec-harness, 878 parser/library and
one independent extension-HTML test; every protected 652 CommonMark / 672 GFM
ID remains passing. All eight DocC archives and the unchanged frozen API guard
at 2,103 declarations pass. The exact-runtime
[Swift 6.2 ordinary/instrumented PR build](https://github.com/kerker00/GMSetzer/actions/runs/53196363403)
passes; it runs no tests. Verified sources come from the Mac, Linux builds use
one job and isolated task directories, and PiPi retains Internet isolation.
No benchmark, GUI, install, new environment or host/network configuration change
was made. Subsequent qualification prose does not change runtime/fixtures.
Raw logs, source/evidence archive and verified manifest remain in ignored
`.artifacts/source-edit-1.7-R3-review/`; see [contract](ListEditing.md).
The original R3 qualification is historical and was not reused as correction
evidence. R4 tables, R5 TOC, full minimum-toolchain tests, fresh release clients
and R6 integrated acceptance remain required before 1.7 release readiness.
PR #126 merged at `a2fcefba69d03b3da63a5e0dbc6dcbb6eb382268`, matching the exact
qualified head tree `b7e4eaa335d85fd0d51ffa8554b0c2bf20f7e22c`. Containment,
open/dependent-PR and worktree checks passed; its local/remote branch was removed.
Main was fast-forwarded before activating R4 in the normal checkout. The R4 PR
carries descriptive merge reconciliation; no direct main push was attempted.
No tag or publication is implied.

### 1.7 R4 table commands — qualified, pending owner review

`feature/1.7-table-source-edits` adds native source grids including implicit and
hidden cells, visible-cell navigation/materialization/explicit final-row append,
row/column insertion/deletion/movement, alignment and display-width formatting.
Source-spelled cell payloads and native reference identities survive the declared
matrix change; full candidate reparse compares the unrelated tree too. Hidden
cells remain hidden across schema changes, and promotions that cannot retain them
refuse. Changed source normalizes padding while retaining original container
prefixes and line-ending slots. See [contract](TableEditing.md) for all policies.

Package-only bridges reuse the existing native row/delimiter/escaped-pipe parser
and table-lint display-width policy. The additive collected `gfm.table.row` role
covers complete source rows, including overflow. No external implementation was
copied, no runtime dependency was added and no baseline was regenerated.
Runtime/test commit `cc008d608729c13ab3db4ba93dd48aa41c6a8cdf` in
[PR #127](https://github.com/kerker00/GMSetzer/pull/127) passes all 918 tests per
configuration in complete Debug and Release on Mac arm64 / Apple Swift 6.4.4,
PowerG5 Linux x86_64 / Swift 6.4.4 and PiPi Linux aarch64 / Debian 13.7 /
Swift 6.4.2 / 16 KiB pages. Each passes 15 spec-harness, 902 parser/library and
one independent extension-HTML test; every protected 652 CommonMark and 672 GFM
ID remains passing. All 24 focused table tests, eight DocC archives and the
unchanged frozen API guard at 2,156 declarations pass. The exact-runtime
[Swift 6.2 ordinary/instrumented PR build](https://github.com/kerker00/GMSetzer/actions/runs/53316170358)
passes; it runs no tests. Verified sources come from the Mac, Linux builds use
one job and isolated task directories, and PiPi retains Internet isolation.
No benchmark, GUI, install, new environment or host/network configuration change
was made. Subsequent qualification prose does not change runtime/fixtures.
Raw logs, source/evidence archive and verified manifest remain in ignored
`.artifacts/source-edit-1.7-R4/`; see [contract](TableEditing.md).
Hard source/candidate and grid ceilings are 8 MiB and 200,000 cells; defaults are
1,000,000 cumulative visits/records, 64 MiB output and 128 Mi work units, with
atomic refusal/cancellation. These are not timing/RSS guarantees. R5 TOC, R6
integrated acceptance, full minimum-toolchain tests and release clients remain
required before 1.7 release readiness. PR #127 is ready for owner review/merge.


### Later — reusable document extensions

Further structures need demonstrated use cases and separate acceptance.
Candidates include attributed/fenced containers, block directives with named
arguments, additional annotations and coherent optional syntax profiles.
Wikilink embeds require a separate content-resolution design. Nested/projected
source ownership, extension interactions, caller-controlled resource handling
and rendering fallbacks must be specified before implementation. Profile names
do not imply compatibility with every external dialect feature.

### Feature expansion priorities after the 1.0 release

A first static API/feature review identified these additive candidates. The
status column distinguishes merged WP12 services from future proposals; it is
not a benchmark result or publication claim. Proposed future names are not a
public contract. All implementation and tests must be independently authored.

| Priority | Candidate | Boundary |
| --- | --- | --- |
| Published (1.2) / Next | Typed traversal and link/image queries; additional summary adapters separately | WP12.2/3 supply text metrics and typed queries with subtree skipping and early stop; consumer summaries remain adapters |
| Published (1.3/1.4) | Public Markdown writer, self-contained selections and existing-extension writing | See [1.3 plan](Plans/release-1.3-markdown-writer.md) and [contracts](MarkdownConversion.md) |
| Later (1.6+) | Heading links/slugs and safe Markdown attributes | Separate content links from existing source anchors; sanitize attribute selection |
| Published (1.2) / Next | Deterministic service size/work budgets; parser checkpoints separately | All four WP12 services are bounded; parser checkpoint design remains separate and callbacks remain a trust boundary |
| Later (1.6+) | Definition lists and additional opt-in math delimiters | Preserve CommonMark/GFM defaults and exact provenance |
| Published (1.2) | Public sections, source-mapped text/metrics, typed traversal/queries and protected source partitions | All four packages merged via PR #96; see [release plan](Plans/release-1.2-document-services.md) |
| Next | Additional renderer source maps and consumer-neutral analysis beyond WP12.1–4 | 1.2 already covers text/source provenance; further analysis needs a demonstrated gap |
| Separate product: GMSetzerCLI | Agent commands, versioned structured output, terminal output, context packing, presets and MCP | CLI-owned contracts and milestones; new Markdown semantics still belong in the library first |
| Published (1.3) | HTML input reader (HTML to tree, Markdown through the writer) | Bounded subset reader, reports/modes and safe destination mapping; see [HTML input](Releases/DevelopmentRoadmapHistory.md#html-input--13-merged) |
| Future adapters | Scanned documents to validated tree to Markdown | OCR/layout recognition outside core; preserve page/region provenance and uncertainty |
| Separate products | Attributed text, math, highlighting and diagram adapters | Keep Foundation/UI/engines/resource loading outside the portable core |
| Investigation | Incremental parsing, input streaming and event output | Require invalidation/finalisation and ownership designs first |

Capability count does not substitute for tested semantics. Existing hooks,
outline, plain-text node queries, front matter and math are partial building
blocks for these proposals, not absent functionality. Public 1.x enum cases
cannot be expanded silently; use custom nodes and additive declarations.

### Separate architectural investigations

| Investigation | Required decision before implementation |
| --- | --- |
| Event-oriented parsing/output without a retained full AST | Define which source, validation, editor and reference services remain available; measure whether the alternative reduces actual workload cost |
| Incremental reparsing after edits | Define revision ownership, invalidation of references/list context/footnotes and exact result equivalence against a full parse |
| Input streaming | Specify late definitions, ownership, finalisation and explicit restrictions/fallbacks; progressive HTML alone does not provide this |
| Additional renderers | Choose a concrete need for structured tree export, LaTeX or another format and a policy for every extension/custom node |
| Further throughput, memory and fuzzing work | Use current profiles and representative workloads to choose the next change; preserve controls and separate gross allocation traffic from retained/peak memory |

No architecture rewrite or new major version is scheduled by this table.
Additive APIs can fit 1.x; a change that breaks the accepted contract requires
a separate major-version proposal. Built-in TeX/code-highlighting engines,
diagram execution, document styling and application-level linking are outside
the current runtime dependency boundary.

## Licences and origins

The package is MIT. Other libraries are study material for algorithms, design,
features and pitfalls. Never copy, adapt, translate or port their implementation
code, even under a permissive licence. Implement independently from specifications
and our own requirements; line-by-line rewriting and AI paraphrasing are not
independent implementation. Preserve existing origins and [NOTICE](../NOTICE).
Generated Unicode/HTML data keep their pinned source/version/licence metadata.
Specification texts remain separate CC-BY-SA 4.0 test data, outside the library.
The new policy does not rewrite historical provenance or remove existing notices.

## Historical records

- [Development checkpoints](Validation/DevelopmentHistory.md): implementation,
  native-lint experiments and platform/release evidence through the recorded source.
- [Tooling and measurements](Validation/ToolingHistory.md): former commands,
  tooling ports and performance receipts, with unchanged evidence boundaries.
- [Earlier release plans](Releases/DevelopmentRoadmapHistory.md): 1.0–1.4 scope,
  original native-lint API proposal and acceptance gates.

These narratives have one home; the handbook links to them instead of copying
history into current requirements. `Releases/` also holds exact-version release
notes; `Validation/` keeps active contracts and compact evidence summaries.
Raw run archives remain outside Git. Existing historical claims retain their
original source, platform and pending-status scope.
