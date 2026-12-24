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

On 13 December 2026 the owner authorized repository-wide artifact cleanup.
Before removal, all 1,216 files in the two evidence folders and the redundant
API candidate were backed up outside Git with a verified per-file SHA-256 manifest. The compact
[index](Validation/archive-index.json) records the source snapshot, archive
location/hash and retained active contracts. Historical links now point to the
immutable pre-cleanup commit; published tags and Git history are not rewritten.

The current tree retains the rule ledger, two lint input contracts, the frozen
M2 comparison/budget and all independent specification/regression expectations.
The final 1.0 API baseline is unchanged; the duplicate candidate inventory is
available in the historical snapshot. Full output archives have been removed
from the current tree. New run outputs go to ignored `.artifacts/` or an explicit
external archive. Small qualification summaries belong in this handbook; do not
commit per-run raw data or source/hash inventories.

Parse-budget tests now generate deliberate timing-table fixtures. Progressive
validator tests generate the complete 42-case protocol matrix, timing/RSS records
and archive in temporary directories, retaining corruption, completeness,
configuration, source-identity and budget refusal checks. These synthetic values
are not measurements or acceptance evidence. SHA-256 tests use independent
binary/UTF-8 vectors instead of a historical 68-file archive. The measurement
validators and their numeric ceilings are unchanged. Historical commands using
old data paths refer to their snapshot; materialize the archive under
`.artifacts/archive` when independently checking such evidence.

The library sources, root manifest, all library/spec test inputs and active
contract bytes are unchanged by this cleanup. The earlier macOS/Linux library
qualification therefore retains its original source scope; storage cleanup does
not close any performance, minimum-Swift or release gate. Cleanup checks on macOS / Swift 6.4.2 pass in Debug and Release: 605 library
tests plus 13 specification/corpus tests per configuration, and 111 repository-
tool tests per configuration. Six DocC archives build with warnings as errors;
the API check preserves 1,540 declarations. The original archived 42-case
progressive matrix also passes the unchanged validator after restoration outside
Git. Forty immutable documentation targets were checked against their original
Git objects. No new Linux tool execution or benchmark sampling is claimed;
raw logs stay in ignored `.artifacts/cleanup`.


## Current state

### 1.4 — self-contained Markdown output (published)

Merged through [PR #101](https://github.com/kerker00/GMSetzer/pull/101) as
`8d66c13` and published as [1.4.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.4.0). Owned block
subtree, section and heading-handle output
includes bounded transitive/cyclic footnote dependencies. Explicit independent
writer flags cover existing front matter, footnotes, math, alerts and callouts;
matching reparsing verifies payloads and references. Source-free metadata is
supported; source-backed selection/provenance contracts and CommonMark/GFM
writer defaults remain unchanged. The old writer initializer is preserved.

Runtime identity and latest stable source-only release are 1.4.0.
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

### 1.5 — document transformation foundation (feature branch)

**Unreleased, not merged:** `feature/1.5-transform-foundation` implements WP15.1–2.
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

**WP15.2 validation, 24 December 2026:** macOS arm64 / Apple Swift 6.4.2 passes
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

Destination rewriting, combination and integrated WP15.R acceptance remain open.
No merge, publication, Linux/minimum-Swift qualification, Apple SDK matrix,
consumer adoption or benchmark sampling is claimed.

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
introduced by WP-R2. WP15.1 feature-branch work is recorded separately above.

### 1.3 — Markdown writing and HTML input (published)

**Published, 23 December 2026:** [GMSetzer 1.3.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.3.0)
is the previous stable source-only release, published at `2026-12-23T15:52:34Z`.
Annotated `v1.3.0` targets `ca7d15866df606966b7610583f2e0e3c03fb2199`;
tag object `43ba99bcf784ab6dae75ca2a6189113c3f93afb0`. Full exact-main
[CI51363272767](https://github.com/kerker00/GMSetzer/actions/runs/51363272767)
and tagged [Release51369555903](https://github.com/kerker00/GMSetzer/actions/runs/51369555903)
succeed. All six main jobs pass; tagged checks validate exact version 1.3.0 on
macOS/Linux in Debug/Release. Both runs pass 705 library/spec tests per OS/mode,
seven DocC catalogs and the frozen API guard at 1,826 declarations. Main also
qualifies development tools/listings without sampling and all seven Apple
variants. Four tagged HTTPS clients pass nine public-API groups each. All 474
source-archive paths and bytes match; public release/latest readbacks verify
exact tagged notes, stable flags and zero uploaded assets. See the
[release record](Validation/Release/1.3.0.md). At the published tag, runtime Swift, manifest, tests and
workflow/tool inputs remain unchanged from `8f0c793`; publication documentation
does not move the tag. WP-R1 qualification reuse merged through
[PR #100](https://github.com/kerker00/GMSetzer/pull/100) as `3767540`; the 1.3 tag
retains its original workflow. WP-R2 merged through [PR #102](https://github.com/kerker00/GMSetzer/pull/102) as `60e9599`. See the
[pipeline plan](Plans/release-pipeline-efficiency.md).

WP13.1–3 merged via [PR #99](https://github.com/kerker00/GMSetzer/pull/99) as
`d285409`. The tree matches accepted `68515a5`; the contained feature branch
is removed and the normal checkout has returned to main. The new seventh
product `SetzerMarkdown` supplies verified
CommonMark/GFM writing, source-free construction, bounded HTML document/fragment
import, typed conversion reports and strict/best-effort policies, safe URI
resolution and pure link/image mapping. The existing six products and source
contracts are preserved. Runtime identity and the published source tag are 1.3.0. See [delivery plan](Plans/release-1.3-markdown-writer.md),
[contracts](MarkdownConversion.md) and [release notes](Releases/1.3.0.md).
WP13.4 subtree output is explicitly deferred to 1.4. OCR, CLI I/O and additional
syntax remain outside 1.3. Qualification evidence is recorded with the plan.

**Integrated acceptance:** [CI51356154846](https://github.com/kerker00/GMSetzer/actions/runs/51356154846)
passes all four executed jobs at `8f0c793`: native macOS Intel / Linux x86_64
Swift 6.2 Debug/Release each pass 705 library/spec tests; repository tools pass
116 Debug tests per host. Anonymous-HTTPS independent consumers pass nine public-API groups per
OS/configuration. Seven DocC catalogs, the frozen API guard at 1,826 declarations
and all seven declared Apple deployment builds pass. All 115 new public
declarations have source comments. Local macOS arm64 / Swift 6.4.2 evidence and
the descriptive-only final documentation delta are scoped in the
[qualification record](Plans/release-1.3-markdown-writer.md#qualification-record--23-december-2026).
No new benchmark, aarch64 Linux or minimum-OS/device runtime acceptance is claimed.

### Previous release — 1.2

**Published, 22 December 2026:** [GMSetzer 1.2.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.2.0)
is the previous stable source-only release, published at `2026-12-22T17:50:04Z`.
Annotated tag `v1.2.0` targets `9cd541449527af17720237d28c733f2f258e5f3e`; tag object
`0555f62b5788a837c0764cab81cb4d9854da48ae`. All four WP12 service families and release preparation are merged
through PRs #96/#98. At publication, the normal checkout returned to main and
the contained preparation branch was removed locally/remotely. Existing unrelated
branches were preserved; the subsequent 1.3 merge is described above.

Full merged-main [CI51115917878](https://github.com/kerker00/GMSetzer/actions/runs/51115917878)
and tagged [Release51121624309](https://github.com/kerker00/GMSetzer/actions/runs/51121624309)
succeed on the exact release commit. Minimum-Swift macOS/Linux Debug/Release
pass 687 library/spec tests each, 116 repository-tool tests per OS and eight
independent public-API groups per OS/mode. Main additionally qualifies development
tools/listing without benchmark sampling and all seven Apple deployment variants.
Six DocC catalogs and the frozen API guard pass at 1,711 declarations. Tagged
consumers resolve exact package version 1.2.0 over anonymous HTTPS; both automatic
source archives match all 458 tagged files, and no binary assets are uploaded.
See [release notes](Releases/1.2.0.md), [public contracts](DocumentServices.md)
and the [completed record](Validation/Release/1.2.0.md) for verified archives,
source identities and explicit limits. SDK builds do not prove minimum-OS/device
runtime behavior; no fresh Linux aarch64 or performance-budget acceptance is
inferred. The first tagged DocC attempt exceeded its 15-minute limit; the unchanged
selective retry passes in 4m11s. Its original cancelled status and missing-log
scope are retained in the record. Historical WP12/1.1 evidence below retains
its original source scope.

**Previous release, 22 December 2026:** [GMSetzer 1.1.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.1.0)
was the previous stable source-only release. Annotated tag `v1.1.0` points to
`1a9c3697663a9c71aaeefa0ee63ca9ded2b21004`. Exact-source main CI51007802628
and tagged Release51012738259 pass; independent anonymous-HTTPS exact-version
consumers pass on macOS/Linux in Debug/Release. Both automatic source archives
match all 442 tagged files; no binary assets are uploaded. See the completed
[release record](Validation/Release/1.1.0.md). Existing performance limitations
remain explicit; publication does not turn them into passed budgets.

<a id="wp12--portable-document-services-feature-branch"></a>

### WP12 — portable document services (merged)

[PR #96](https://github.com/kerker00/GMSetzer/pull/96) merged as `0cf761e`,
including [plan PR #95](https://github.com/kerker00/GMSetzer/pull/95). Its tree
matches reviewed `37b6e40` exactly; implementation `6627747`, the timeout fix
and acceptance documentation are all on main. The four service families are
documented in [DocumentServices](DocumentServices.md). Nineteen own
fixtures cover exact root sections/preamble, container refusal, owner-bound
selections, provenance/metrics, shuffled storage traversal, typed queries,
custom opacity, stop/cancellation, limits/coverage and protected byte partitions.
At the qualified WP12 implementation checkpoint, all 145 published 1.1 Swift
source files, dependency/manifest and protected baselines remain byte-identical,
with runtime identity 1.1.0. Release preparation now changes only the central
version string to 1.2.0; the evidence below keeps its original source scope.

| Qualification | Actual scope/result |
| --- | --- |
| Local macOS arm64, Apple Swift 6.4.2 | Debug and Release each pass 687 tests (674 + 13 corpus tests); six warnings-as-errors DocC catalogs and frozen API check pass at 1,711 declarations. |
| PowerG5 Linux x86_64, Swift 6.4.3 | Debug and Release each pass 687 tests; all 652 CommonMark and 672 GFM IDs protected. |
| Initial minimum-Swift [CI51080879698](https://github.com/kerker00/GMSetzer/actions/runs/51080879698), `6627747` | Linux library/tools and eight-group anonymous-HTTPS consumer pass in Debug/Release; six DocC/API catalogs pass. macOS library Debug/Release and tools pass, but its consumer step is cancelled at the existing 20-minute overall job limit. Overall run remains cancelled, not a pass. |
| Apple targets in CI51080879698 | All six modules build in Release for macOS15 ARM64/x86_64, iOS18 ARM64 device and ARM64/x86_64 simulator, visionOS2 ARM64 device/simulator: seven variants. Build proof only, not minimum-OS/device runtime proof. |
| Timeout correction / [CI51086187039](https://github.com/kerker00/GMSetzer/actions/runs/51086187039), `d4ebdf3` | All three executed jobs pass: macOS Intel/Linux Swift 6.2 Debug/Release each pass 687 library/spec tests and 116 tool tests; each OS/mode passes eight independent anonymous-HTTPS public-API groups. Six DocC/API catalogs pass at 1,711 declarations. Only the test-job timeout changes (20 to 30 minutes); code, commands, platforms and baselines are unchanged. Apple builds are not repeated because their qualified source/job inputs are unchanged. |

The 280-file PowerG5 source subset excludes Git data and credentials. Its final
sorted compact path-to-SHA256 manifest digest is
`a1fd0ed112d67422e988c35b46fdb55c15c83749743376d910603d0e2085ec23`.
The two DocC catalog links were synchronized after tests; every Swift/test input
is unchanged and the final remote inventory verifies. Original cancelled-run
logs/metadata/annotations are retained in a readback-verified archive, SHA-256
`176d8b97ef47fc521801c257997111b768ef9d2eeb102e2200afdae358741949`.
The successful retry archive has SHA-256
`a10c8df1f8c91b31a9188d78046876db84d6c67f0686aa4b0232c85598cd1584`;
all four original file hashes verify independently by archive readback. The
original cancelled archive remains unchanged. Final acceptance prose does not
change any qualified Swift source, test, manifest, consumer or CI input.
Raw results/manifests remain ignored under `.artifacts/wp12-document-services/`.

Static review covers all new production APIs, ownership and bounded allocation,
UTF-8/source provenance, table/query payloads, completeness/stop handling,
partition coverage and documentation. No material implementation finding remains.
Root containers are conservatively atomic partitions; nested-container section
extraction is explicitly unsupported rather than an enclosing-span approximation.
No new benchmark/performance verdict, Linux aarch64/minimum-OS runtime claim,
version bump, tag or 1.2 publication follows. Final merged-main release checks
remain the later WP12.R gate.

The following release-preparation checkpoints are historical and retain their
original source, platform and pending-at-the-time scopes. The publication
checkpoint above supersedes their delivery/publication status.

**Release CI capacity correction, 22 December:** the merged-main retry
[CI51000731695](https://github.com/kerker00/GMSetzer/actions/runs/51000731695)
at `8790651` could not acquire the macOS ARM library runner after multiple
attempts. GitHub cancelled that job before any step/test started and explicitly
reported ARM capacity constraints. This is not a library test failure or pass.
All five other jobs pass, including macOS Tools (36/116 tests per mode) and all
seven SDK builds. The earlier unresponsive Tools job therefore has a successful
fresh qualification. Original logs and infrastructure annotations are archived.
The `ci/release-macos-runner` correction selects the existing Intel/Xcode26.2
image for the native macOS library/client lane, as already used by docs, tools
and Apple cross-builds. Test commands, Swift floor, SDK matrix and production
source stay unchanged. Intel runtime checks and ARM SDK builds keep separate
scopes; earlier native ARM receipts retain their original source scope.
[PR #94](https://github.com/kerker00/GMSetzer/pull/94) is merged as `c4fbe40`,
with the same tree as reviewed `1b75597`. Both contained branch tips were
removed and the normal checkout is back on main. Final merged-source CI with
development_tools, apple_targets and release_consumer enabled is the next
qualification checkpoint; exact-commit tag approval follows only after success.

**PR #93 merged, 22 December 2026:** `91e6679` contains the current 1.1
cross-language parser comparison, README and release-note evidence. Its tree
matches reviewed `bc42923`; checkout returns to main and the contained branch
is removed. Branch CI50994957640 at `b5119c9` passes library/spec Debug/Release
and independent HTTPS clients on macOS/Linux, Linux development tools and
DocC/API. The unresponsive macOS development-tool job was cancelled at the
owner's request, including force-cancellation; it is not qualified. The owner
now requests another run to finish 1.1. The next checkpoint is full merged-main
CI with development_tools, apple_targets and release_consumer enabled, followed
by exact-version/commit tag approval and separate publication review. The tag
and release have not been created; stable publication remains 1.0.0.

**PR #92 merged, 22 December 2026:** `314f2eb` contains the prepared 1.1 source,
Linux system-math linking correction and final documentation. Its tree matches
reviewed `fb603ae`; the normal checkout is back on main. All six pre-merge CI
jobs pass at unchanged runtime code `3fdb0a6`, and the final documentation/API
run passes at `fb603ae`. The [1.1 release record](Validation/Release/1.1.0.md)
binds sources, original archives and scope: 668 Debug/Release tests per OS,
36 development / 116 maintenance tests per configuration, seven Apple builds,
independent public-HTTPS clients on macOS/Linux, six DocC catalogs and the
1,545-declaration API check. Final merged-source main CI and separate tag/
publication approval remain. Published stable release is still 1.0.0.

**Release decision, 21 December 2026:** the owner ended the optimization campaign
and chose to prepare **1.1.0 with the existing synchronous implementation**.
Further async/four-worker production integration and performance-target closure
are deferred. Unmet/unqualified performance objectives are explicit release
limitations, not a passed acceptance verdict; budgets and frozen inputs stay
unchanged. Correctness, resource bounds, protected IDs, source compatibility and
final-source platform/DocC/API checks remain required. Runtime identity and
[1.1 notes](Releases/1.1.0.md) are prepared; published version remains 1.0.0.
The [release decision and current order](Plans/release-1.1-readiness.md) supersede
earlier optimization/adoption prerequisites below. Historical receipts retain
their original source/configuration scope.

Fresh release-identity validation on PowerG5 / Linux x86_64 / Swift 6.4.3 passes
668 normal Debug/Release tests each, four release-version tool tests and the
actual `v1.1.0` identity/notes preflight. Source capsule `06a8239e` (360 inputs)
changes only the central runtime version string relative to `7a5e462`; all 14
result-archive hashes verify. The linked decision retains full identities and
remaining exact-source CI/platform/API/DocC/consumer checks. No fresh benchmarks
or Mac builds ran for this preparation.

Release CI now has an optional `apple_targets=true` job on the existing
Intel/Xcode 26.2 runner. It repeats the seven historical WP25b deployment triples
using installed SDKs, separate scratch/cache paths and the umbrella target's
six modules. It performs builds only, with no simulator/device startup or SDK
installation. Default CI triggers/inputs remain unchanged; passing execution
must be recorded before claiming fresh Apple-target qualification.
The optional `release_consumer=true` input also refreshes the independent
public-HTTPS client on the existing library macOS/Linux lanes (seven own WP25c
API groups, Debug/Release, isolated dependency paths and disabled credentials).
Branch runs pin their exact revision. Tagged release checks enable it with an
exact-version requirement, verify checkout identity/origin, and gate draft
creation. PowerG5 was unreachable when the additional client was attempted;
no alternate local host or VM was created. The subsequent corrected-source CI
and final documentation results pass as recorded above.

**Release blocker found by the independent client, 22 December:** the Linux
Swift 6.2 client at `64a059b` compiles all six modules but fails to link standard
numeric conversion/rounding calls (`round`, `rint`, `trunc`, `ceil`, `floor`) in
analysis configuration/metadata code. Root library/spec and tool tests pass;
their test frameworks mask the missing system link requirement. Declare
Linux-only `libm` linking on SetzerAnalysis so SwiftPM propagates it to real
consumers. No external package, Foundation import, API or numeric logic is added.
The original failure is retained in CI run `50920458278`; independent-client
and final-source checks must pass after this manifest correction.

Release documentation now names the implemented 1.1 API without development
labels in the two affected DocC catalogs. Installation examples require the
1.1 tag and link to actual published versions without claiming publication
before it occurs. These Markdown-only changes receive a separate documentation/
API check; the functional/SDK run remains bound to corrected code `3fdb0a6`.

[PR #77](https://github.com/kerker00/GMSetzer/pull/77) merged on
13 December 2026 as `2c47a19`. WP25d3c workspace inputs, WP25d3d fix workloads, footnote paragraph support, structural section facts,
bounded schema/section heading text and the two final review corrections are
now on main. Repository-wide artifact cleanup is also merged: that cleanup left
375 versioned files (about 5.7 MB), with raw execution data in the verified archive
and only active contracts/compact provenance retained. The merge tree has the
same bytes as reviewed `15b5f57`; no new code qualification is inferred from merge.

[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/49154582476)
completed successfully on 13 December 2026 at exact source
`99a2f07b2625387580b117decc45678db6254757`; all three jobs passed.
On macOS with Xcode 26.2 / Swift 6.2.3 and Ubuntu 24.04 with Swift 6.2.0,
`swift test` and `swift test -c release` each pass 618 tests in 64 suites,
including the protected 652 CommonMark and 672 GFM examples.
`swift test --package-path Tools/SetzerTools` passes 111 tests in 20 suites on
each OS (Debug). The documentation job builds six DocC archives with documentation
warnings treated as errors and passes the frozen 1.0 API compatibility check
(1,540 current source declarations across six modules). These checks qualify the
merged library and maintenance tools; they do not exercise the separate
benchmark/development package in `Tools/Package.swift`. Full logs and their
SHA-256 manifest remain in ignored `.artifacts/ci-swift62-99a2f07/`.

[PR #78](https://github.com/kerker00/GMSetzer/pull/78) merged on 14 December 2026
as `51e18ef`, adding opt-in development-tool checks to manual/reusable CI and
the checkout-directory fix below. The merge tree matches reviewed `aed7f5e`;
its changes after tested `8a6ce15` are documentation only.
`development_tools=true` includes the tool checks alongside
the usual jobs; `development_tools_only=true` runs just the tool matrix when
library sources already have current evidence. Defaults are unchanged. The
extra tool job uses `macos-26-intel` with Xcode 26.2; library validation retains
ARM, while the schema follow-up below moves DocC to Intel. Only the GitHub tool runners install the Swift 6.2 `jemalloc`
dependency. The development manifest explicitly names its local `GMSetzer`
dependency, fixing a reproduced failure in differently named checkouts; CI
exercises that correction with the directory `development-check`.

[Development-tool CI](https://github.com/kerker00/GMSetzer/actions/runs/49310133138)
passed on 14 December 2026 at exact source
`8a6ce1594768e7947b428faa7067e078c27f1269`. macOS Intel / Swift 6.2.3 and Linux
x86_64 / Swift 6.2.0 each pass 27 tests in 11 suites in both Debug and Release.
The Release driver builds and all six benchmark executables list the same 200
cases: Parser 72, UTF8 36, Hardening 69, Lint 12, NativeLint 3 and FixLint 8.
No sampling is performed. Committed dependency pins remain unchanged; CI logs
record the effective Swift 6.2 graph (including package-benchmark 1.39.0 and
swift-argument-parser 1.5.1).

The [initial run](https://github.com/kerker00/GMSetzer/actions/runs/49305656751)
at `ac3db6e` passed its four executed jobs: library Debug/Release and maintenance
tools on both platforms, Linux development tools, and DocC/API. GitHub cancelled
its ARM development-tool job without assigning a runner; a waiting retry was
stopped before the Intel follow-up. Only CI/documentation changed between the
two sources. Supplemental macOS arm64 / Swift 6.4.2 and native Linux x86_64
(PowerG5) / Swift 6.4.3 checks also pass 27 tool tests in both configurations and
list the same 200 cases. These are build/correctness checks, not performance
acceptance or execution of every qualification probe at every input size.
Full logs, failed attempts and SHA-256 manifests stay in ignored
`.artifacts/ci-devtools-8a6ce15/`, `.artifacts/ci-devtools-ac3db6e/` and
`.artifacts/development-tools-f5be19d/`.

Published version remains 1.0.0. The release acceptance tools merged in
[PR #80](https://github.com/kerker00/GMSetzer/pull/80) as `515b576`, adding the
missing executable scopes and a guarded 35-case contract. Swift 6.2 macOS/Linux
build/test/list qualification passes at `8430a09` (details below). The retained
5 MB native-prose finding/projection boundary was explicitly accepted as a known
release limitation before the first approved campaign at `5a13620`. That campaign
completed all 105 repetitions: 20 cases pass, 12 miss time budgets and three off
controls need finer timing export. Performance/release acceptance remains open.

The first measured-blocker corrections merged in [PR #81](https://github.com/kerker00/GMSetzer/pull/81)
as `450b734`. [Full minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/49634918033)
passes all five jobs at `3d5698d`: 635 library/spec tests on macOS/Linux in both
configurations, 116 maintenance-tool tests, 29 development-tool tests, all 35
frozen listings, six DocC archives and the API check. The corrections reduce
repeated index/regex/Unicode work and export off controls in nanoseconds. Further
latency optimization and affected-case performance acceptance remain open.

The initial schema-boundary checkpoint `ed31d28`, based on `11233c3`, distinguishes Markdown
size from derived-instance size. Two generated files of exactly 5,000,000 bytes
have one or 3,333 short headings and a large ordinary paragraph. The first
validates completely; the second exceeds the existing 10,000-node allowance,
matching independently supplied typed-instance validation. Eight targeted
`DocumentSchemaLimitsTests` passed in Debug and Release on macOS / Swift 6.4.2.
The full library suite, Linux and minimum-Swift checks were not repeated for
that boundary-only checkpoint. It changed no runtime limits, validation
semantics, frozen workloads or public APIs.
The owner selected an explicit larger-instance profile on 14 December 2026.
[PR #79](https://github.com/kerker00/GMSetzer/pull/79) merged on 14 December 2026
as `3dd3149`, adding the profile and CI follow-up below to main. Its merge tree
matches reviewed `e8e864d`; runtime/test source still matches qualified `5907b7d`.
It implements
`LintSchemaValidationProfile.largeDocument`: 100,000 data nodes, 1 MiB decoded
instance data and 1,000,000 validation checks, retaining depth 32 and 1,000 issues.
`LintContext.schemaValidationProfile` defaults to `.standard`; the explicit
`LintSchema.validate(data, profile:)` overload supports independent typed data.
The legacy limits overload, metadata reader and schema compiler retain their
existing limits. The selected profile governs both heading construction and
the unchanged complete-instance validator; enum, agreements and unselected
data are still checked. This does not resolve the original native overload
input's finding cap or workspace projection limit.

Validation of runtime/test source `5907b7d` on macOS arm64 / Swift 6.4.2 and
Linux x86_64 (PowerG5) / Swift 6.4.3
passes Debug and Release: 620 library tests plus 13 protected specification tests
per configuration. Linux uses a hash-verified 242-file source-only archive;
no development package, Git data or credentials are transferred. On macOS,
the 28 development-tool tests pass in both configurations. The retained
5,000,167-byte native prose input completes schema-only validation with the
explicit larger profile, including through the workspace API; its standard
context still retains the original overload outcome. All 200 existing default
benchmark registrations list unchanged without sampling. Six DocC archives
and the frozen API compatibility check pass (1,545 source declarations, additive).
Full logs and SHA-256 manifests stay in ignored
`.artifacts/schema-large-document-profile/`. New minimum-Swift, Apple/client
and measured/release acceptance are not established by these checks.

Minimum-Swift qualification completed on 14 December 2026. The
[runtime/tool CI](https://github.com/kerker00/GMSetzer/actions/runs/49354466423)
at exact head `7be7e7120eff8415203b0896a635307f0474a51c` passes all four executed
jobs: macOS ARM / Swift 6.2.3 and Linux / Swift 6.2.0 each pass 633 library/spec
tests in Debug and Release plus 111 maintenance-tool tests. The development
package passes 28 tests in both configurations on macOS Intel / Swift 6.2.3 and
Linux / Swift 6.2.0; all 200 benchmark registrations are retained without sampling.
Its ARM DocC job receives no runner in two attempts; neither executes a step.

The [targeted documentation follow-up](https://github.com/kerker00/GMSetzer/actions/runs/49362117887)
at `a08880f7b0faaf11a1dd7c889ab6e6106b9dfa4e` passes all six DocC archives with
warnings as errors and frozen API compatibility (1,545 source declarations)
on Intel/Xcode 26.2 / Swift 6.2.3. Only CI/documentation changes between the two
heads; runtime/test source remains identical to `5907b7d`. The workflow adds
`documentation_only=true` for targeted qualification after unchanged runtime
sources have current evidence. It takes precedence over tool inputs; defaults
still run library and documentation checks. No successful test job is repeated
for this runner change. Raw logs, allocation-failure evidence and SHA-256
manifests stay in ignored `.artifacts/schema-profile-ci-7be7e71/` and
`.artifacts/schema-profile-docc-a08880f/`. Apple/client and measured/release
acceptance remain open.

**1.1 GMSetzer Lint, in progress (unreleased).** On 4 December 2026 the owner
selected comprehensive native linting as 1.1 and paused consuming-editor
implementation until it is ready; Vale is excluded. The
[1.1 execution plan](#11--comprehensive-native-markdown-linting) defines scope,
pinned references, API boundaries, work packages and acceptance gates. Released
runtime remains 1.0.0. The parser-throughput branch is independent and preserved.
Since 4 December 2026 CI runs only for release tags and on manual dispatch
(PR #36, `8c05450`), so each package records the validation actually run:

| Package | PR / merge | Result | Validation actually run |
| --- | --- | --- | --- |
| WP01 reference ledger | #34 / `5a817d7` | [Ledger](Validation/L11/reference-ledger.json): 427 entries map to 168 planned native rules, all kept in 1.1 by owner decision | `check_lint_ledger.py`; `test_lint_ledger.py` (9 tests). Upstream comparison retained later as a [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-catalogues.json) with file hashes |
| WP02 API proposal | #35 / `1258f74` | [Proposed additive API](#proposed-additive-api-wp02-for-owner-review) with owner decisions A–D | Documentation only; ledger check |
| WP03 catalogue | #37 / `5d1e1eb` | Rule IDs, descriptors, typed options/values, foreign references, selector resolution; the three legacy rules are the only built-in descriptors | `swift build --build-tests`; `swift test --filter 'LintCatalogTests\|NativeAnalysis'` (21 tests); DocC build; API check (744 declarations, additive) |
| WP04 analysis | #38 / `8fa26e1` | `LintAnalyzer`, `LintReport`, `LintFinding`, `LintRunControl`, skipped-rule reporting, `LintContext`, `LintFixDescriptor`; `LintConfiguration` is public only as `.off` until WP07 | Same commands, filter `'Lint\|NativeAnalysis'` (29 tests); API check (836 declarations, additive) |
| WP05 messages | #39 / `c3d8647` | `LintMessages`: English/German templates supplied by every rule and validated by the catalogue; 1.0 findings keep `NativeAnalysisMessages` | Same commands (33 tests); API check (839 declarations, additive) |
| WP06 measurement harness | #40 / `6f6efc0` | `LintBenchmarks` target in `Tools/` (see [Performance measurements](#performance-measurements)); first measured run deferred to WP10 by owner decision. Also made WP01 upstream evidence reproducible and recorded the full validation above | Full validation at `eaa5e0f` (below); benchmark list only, no measured run |
| WP07 configuration | #41 / `464cb3b` | Layers, compiler, presets, path overrides, directive policy, canonical identity and the JSON/JSONC reader; issues stay separate from findings (details below the table) | Full: `swift test` and `swift test -c release` (298 tests: 285 in 33 suites plus 13 corpus tests); Python suite with `-I` and `-O -I` (76 tests); DocC build; API check (926 declarations, additive) on macOS. Linux x86_64 (PowerG5, Swift 6.4.3, clean `git archive` of `cf30873`): `swift test` and `swift test -c release` pass 298 tests, Python suite 76 tests |
| WP08 inline directives | #42 / `102018d` | Native HTML-comment directives, separate directive issues, bounded/cancellable processing and the opt-in `unused-suppression` rule | Full Debug and Release Swift runs on macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: 318 tests per run (305 in 34 suites plus 13 corpus tests); six DocC archives; API check (944 declarations, additive); ledger check |
| WP10 recommended slice | #43 / `f61c5d5` | Twelve native preset rules, shared source/reference/HTML facts, English/German messages and advisory fixes; foreign aliases remain unverified | Full Debug/Release on macOS and Linux: 334 tests per run; Python 76 on both; six DocC archives; API 958 declarations; ledger passes. First measured baseline and profiled optimization below; 5 MB full-document timing gate remains open |
| WP11a core whitespace | #44 / `1730dd0` | Six rules: `hard-tabs`, `multiple-blank-lines`, `final-newline`, `line-ending-style`, `indentation-character`, `multiple-consecutive-spaces`; `.consistent` now includes `final-newline`; 49 own fixture cases; no reference comparison (WP09a covers MD010/MD012/MD047) | macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 340 tests each (327 in 36 suites plus 13 corpus tests); Python 76 with `-I` and `-O -I`; ledger; six DocC archives; API 964 declarations, additive. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `e77f69b`): Debug and Release 340 tests, Python 76. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP11b text hygiene | #45 / `cebc545` | Nine opt-in rules: `character-spacing`, `cjk-latin-spacing`, `ellipsis-character`, `hyphenated-line-break`, `invalid-utf8`, `invisible-characters`, `mojibake`, `merge-conflict-markers`, `unclosed-html-comment`; all fixes review-required or none; 67 own fixture cases; no foreign alias | macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 346 tests each (333 in 37 suites plus 13 corpus tests); Python 76 with `-I` and `-O -I`; ledger; six DocC archives; API 973 declarations, additive. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `e8f903a`): Debug and Release 346 tests, Python 76. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP09a markdownlint alias acceptance | #46 / `d4f96a1` | All 13 mappings accepted as executable aliases (options and findings verified, fixes not compared); MD052 with one documented deviation (Unicode case folding, owner decision); `.markdownlint` now enables the thirteen. Native behaviour aligned where the reference is defensible: MD012 counts the empty last line and checks HTML blocks, MD047 accepts a whitespace-only last line, MD010 `code_blocks: false` skips code spans, MD001 title pattern ignores case, MD059 word normalisation; ranges of MD053/MD056/MD059 narrowed | `Scripts/compare_markdownlint_aliases.mjs` against markdownlint 0.42.2 (`92992da`, Node 26.13.1): 169 own cases, 168 match, one documented divergence ([receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json)). macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 349 tests each (336 in 38 suites plus 13 corpus tests); Python 77 with `-I` and `-O -I`; ledger; six DocC archives; API 973 declarations, unchanged. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `e14336d`): Debug and Release 349 tests, Python 77. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP09 markdownlint import | #47 / `1faf288` | markdownlint configuration files (JSON, JSONC, YAML subset) read with markdownlint's meaning: `default` first, rule numbers/names/tags in written order ignoring case, each value replacing the whole rule setting; files without `extends` start from `.markdownlint`. New `LintSelectorStatus.unavailable` and `unavailableRule` issue for markdownlint rules without a native equivalent. markdownlint comments in the markdownlint policy: line model with disable/enable, -line, -next-line, -file, capture/restore; `configure-file` reported as unsupported. Severity follows markdownlint (enabled without a severity is an error; owner decision); native configuration keeps warning. Deliberate differences: in `extends` chains a nearer `default` does not precede the extended file's rule keys and a repeated key does not keep the extended position; only parser-recognised comments apply | 26 configurations, 9 `extends` chains and 28 comment cases against markdownlint 0.42.2 (`compare_markdownlint_aliases.mjs`), severities included: 60 match; three documented divergences (two chain cases, comments inside code) are required to keep differing. macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 359 tests each (346 in 39 suites plus 13 corpus tests); Python 77; ledger; six DocC archives; API 975 declarations, additive. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `9ee9514`): Debug and Release 359 tests, Python 77. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP09b host settings support | #48 / `8c6b59c` | Public option shapes (`LintOptionKind.control` with open `LintOptionControl`, range/choice/element/field accessors, `accepts(_:)`); `LintRuleCatalog.availability(of:in:)` with the analyzer's skip reason; fix offer `LintFixOffer` (`all`, `safe`, `none`) as layer key `fixes`, part of `identity`; `LintConfiguration.differences(from:for:)`; `LintConfigurationLayer.resetting(_:to:catalog:)` with `LintResetTarget` (`inherited`, `ruleDefaults`), exact for every document key including path overrides; `LintConfigurationWriter` for canonical native `.gmsetzerlint.json`; configuration issues carry `selector`, `rule` and `option` | macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 368 tests each (355 in 40 suites plus 13 corpus tests); reset test checks every rule, every tag and all rules for both targets, three layer variants and four document keys, and fails under deliberate mutations of splitting and folding; Python 77 with `-I` and `-O -I`; ledger; six DocC archives; API 1030 declarations, additive; markdownlint reference `--check` current. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `cf5ab84`): Debug and Release 368 tests, Python 77. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP12 length rules | #49 / `ba9bc44` | `line-length` (MD013 option names; heading and code limits follow `line_length` by default; strict/stern; reference definitions, front matter and link-only lines exempt) and `heading-length` (`maximum: 60`); lengths count visible characters, extended grapheme clusters (owner decision, 4 December 2026; a column mode for wide CJK characters is deferred). MD013 is compared but not accepted: markdownlint counts UTF-16 code units | 70 own cases; 63 MD013 cases against markdownlint 0.42.2 (`compare_markdownlint_aliases.mjs`): 58 match, five documented divergences (three counting cases, emphasis around a link followed by text, footnote definitions). macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 374 tests each (361 in 41 suites plus 13 corpus tests); Python 77 with `-I` and `-O -I`; ledger; six DocC archives; API 1032 declarations, additive. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `37772b0`): Debug and Release 374 tests, Python 77. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP13a heading spacing | #50 / `f235c20` | Six rules for ATX separators, blank lines and heading indentation; MD019/MD021/MD022/MD023 accepted, MD018/MD020 blocked with documented differences; MD022 supports per-level counts via additive `LintOptionKind.oneOf(_:)`. Legacy rules unchanged | 102 own cases against markdownlint 0.42.2: 98 match, four documented divergences; the full reference corpus has 334 cases and 63 configurations. macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 381 tests each (368 in 42 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM protected IDs pass. Python 77 with `-I` and `-O -I`; ledger; six DocC archives; API 1041 declarations, additive; reference `--check` current. Linux source transfer authorised by the owner; not run because PowerG5 was unreachable (two SSH connection timeouts on 4 December 2026; no source transferred). Also not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP13b heading style and structure | #51 / `e535168` | Five rules: `heading-style` (MD003, joins `.consistent`), `single-top-level-heading` (MD025), `heading-trailing-punctuation` (MD026, review-required removal), `emphasis-as-heading` (MD036), `first-line-heading` (MD041); all five accepted. Front-matter title inference shared with `heading-increment`; foreign references carry every published name (`single-h1`, `first-line-h1`). Five comment configurations now start with a heading, and one new configuration retains the divergence that markdownlint's `enable-file` starts disabled rules. Legacy rules unchanged | 114 own cases against markdownlint 0.42.2: all match; the reference corpus has 448 cases (438 compared natively) and 64 configurations (four documented divergences). macOS arm64 / Swift 6.4.2: `swift test` and `swift test -c release` pass 388 tests each (375 in 43 suites plus 13 corpus tests); Python 77 with `-I` and `-O -I`; ledger; six DocC archives; API 1046 declarations, additive; reference `--check` current. Linux x86_64 / Swift 6.4.3 (PowerG5, clean `git archive` of `628f223`): Debug and Release 388 tests, Python 77. Not run: minimum Swift 6.2, Apple cross-builds, benchmarks |
| WP14 lists | #57 / `2b35bb3` | Fifteen native list rules; `.consistent` adds bullet style and ordered numbering. MD004, MD029 and MD032 accepted; MD005, MD007 and MD030 blocked because native geometry expands tabs at four-column stops. All proposed list edits require review; legacy rules unchanged | 187 own fixtures; 95 pinned markdownlint cases, 89 matching and six documented tab differences. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 397 tests each (384 in 44 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. macOS tools suite: 103 tests; ledger; six DocC archives; API 1061 declarations, additive; reference --check current. Minimum Swift 6.2, Apple cross-builds and benchmarks not run; footnote projection limitation below. |
| WP15 quotes and inline style | #58 / `987393d` | Fifteen native rules; `.consistent` adds emphasis and strong styles. MD035 accepted; MD027/MD028/MD037/MD049/MD050 blocked with explicit differences. Paired marker fixes are atomic; only trimming excess spaces from a parsed hard break is safe. | 173 own cases; 85 pinned comparisons, 78 matching and seven documented differences. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 407 tests each (394 in 45 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. macOS tools: 103 tests; ledger; six DocC archives; API 1076 declarations, additive; reference --check current. Minimum Swift 6.2, Apple cross-builds and benchmarks not run; footnote prefix limitation below. |
| WP16 code, HTML and extensions | #59 / `6399668` | Fifteen native rules; code-block and fence styles complete `.consistent`. MD014/MD031/MD038/MD046/MD048 accepted; MD033/MD040 blocked. Foreign grammars and braced chunk info explicitly skip; all proposed edits require review. | 183 own cases; 90 pinned comparisons, 88 matching and two raw-text differences. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 418 tests each (405 in 46 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. macOS tools: 103 tests; ledger; six DocC archives; API 1091 declarations, additive; reference --check current. Minimum Swift 6.2, Apple cross-builds and benchmarks not run. |
| WP17 links, references and images | #60 / `afb2239` | Seventeen native rules for literal URLs, link forms, titles and destinations, definition case/spacing/order/duplicates and heading anchors; no preset changes. MD034/MD039/MD054 accepted; MD011 blocked. Reference labels keep CommonMark matching (escapes and entities as written); all proposed edits require review. | 221 own cases; 82 pinned comparisons, 81 matching and one resolved-shortcut difference. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 418 tests each (405 in 46 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. macOS tools: 103 tests; ledger; six DocC archives; API 1108 declarations, additive; reference --check current. Minimum Swift 6.2, Apple cross-builds and benchmarks not run. |
| WP18 tables and footnotes | #62 / `204b9d9` | Thirteen native rules for table blank lines, pipe and column style, hidden cells, orphaned rows, header formatting, indentation and sorting, and unused, empty, ordered, numbered and punctuation-adjacent footnotes; no preset changes. MD055/MD058/MD060 accepted. Padding proposals are safe; other proposals require review; nothing is moved or renumbered. | 112 own cases; 84 pinned comparisons, all matching. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 429 tests each (416 in 47 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. macOS tools: 103 tests; ledger; six DocC archives; API 1121 declarations, additive; reference --check current. Minimum Swift 6.2, Apple cross-builds and benchmarks not run. |
| WP19 front matter and schemas | #63 / `3e6db7b` | Thirteen native metadata/schema rules, a reusable typed YAML/TOML subset reader, bounded compiled `gmsetzer.schema.v1` validation and explicit host title/timestamp inputs. Existing duplicate-key grammar expands without changing earlier key-only proposals. All new fixes require review; presets and accepted aliases are unchanged. | 101 own rule cases and typed API/adversarial tests. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 449 tests each (436 in 48 suites plus 13 corpus tests). Tools: 103 tests; ledger; six DocC archives; frozen API 1224 declarations, additive; pinned reference --check current (884 cases, 64 configurations). Minimum Swift 6.2, Apple cross-builds, consumer UI, benchmarks and foreign metadata/schema parity not run. |
| WP20 metrics and structure | #64 / `bcde127` | Seventeen opt-in rules for required headings/content, empty sections, source/prose limits, paragraph/table metrics, configured terms/spellings/repetition, explicit token counts and paragraph layout. Cached scalar provenance, section prefix queries and bounded multi-pattern matching; every proposal requires review. Additive content category and option-aware availability; presets unchanged; MD043/MD044 stay unverified. | 153 own rule cases and nineteen focused Swift tests, including malformed-byte probes and review regressions. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 468 tests each (455 in 49 suites plus 13 corpus tests); every protected CommonMark/GFM ID passes. Tools: 103 tests; ledger; six DocC archives; frozen API 1243 declarations, additive; pinned reference --check current at 884 cases and 64 configurations. Minimum Swift 6.2, Apple cross-builds, consumer UI, benchmarks and foreign metric parity not checked. |
| WP21 workspace analysis | #65 / `613e202` | Twelve native workspace/filename rules; supplied parses, resources, HTTP receipts and navigation; exact keys, selectable base slugs, cross-file locations and dependency edges. No I/O, fixes, preset or alias changes. | 143 independently authored rule cases and nineteen focused workspace/API tests. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 487 tests each (474 in 50 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. Tools: 103 tests; ledger; six DocC archives; frozen API 1340 declarations, additive; documentation example typechecks; pinned reference --check unchanged at 884 cases and 64 configurations. Minimum Swift 6.2, Apple cross-builds, consumer UI, new benchmarks and foreign workspace/filename parity not checked. |
| WP22 remaining rules | #66 / `58d0aae` | Four generated-content profiles (TOC, catalog, exact includes and supplied build receipts), six outstanding heading profiles, explicit generated regions and full-snapshot identity foundation brought forward from WP23. All 168 planned native IDs exist; presets/aliases unchanged; no new edits or I/O. | 125 own rule cases, 267 own byte/digest cases and sixteen typed API/control/regression tests. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 503 tests each (490 in 51 suites plus 13 corpus tests); all 652 CommonMark and 672 GFM IDs protected. Tools: 103 tests; ledger; six DocC archives; frozen API 1371 declarations, additive; documentation example typechecks; pinned reference --check unchanged at 884 cases and 64 configurations. Minimum Swift 6.2, Apple cross-builds, independent exact-revision client, fresh all-rule timings and full foreign parity not checked. |
| WP23 fix planner | #67 / `c6075a3` | Parser-independent multi-document transaction planning, explicit policy/consent skips, whole-source validation, and parse-owning bounded fix-all with semantic checks and fresh reports. No rule/preset/alias changes or I/O. | 56 own planner fixtures, 225 independent interval-pair checks and 31 focused Swift tests. macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: Debug and Release pass 534 tests each (521 in 53 suites plus 13 corpus tests), protecting all 652 CommonMark and 672 GFM IDs. Tools: 103 tests; ledger; six DocC archives; frozen API 1485 declarations, additive; guide example typechecks/executes; pinned reference --check unchanged at 884 cases and 64 configurations. Minimum Swift 6.2, Apple cross-builds, independent exact-revision client, benchmarks and full foreign parity not checked. |
| WP24 reference acceptance | #68 / `7eb9ed6` | Seven frozen catalogues audited; explicit native-profile boundaries and separate compatibility mode for all 53 markdownlint rules. Merged; validation binds source `27f1277`. | macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3: 543 tests each in Debug and Release (530 in 55 suites plus 13 corpus tests), protecting 652 CommonMark and 672 GFM IDs. Tools 103; probe 8; Node protocol 8; six DocC archives; frozen API 1492 declarations, additive. 6,700 observations / 427 entries / 683 option fields; the markdownlint profile has 1,336 matching observations, every published option field and no normalized-range/schema differences, with three explicit oracle errors. [Receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-acceptance/validation.json). WP25 and WP26 gates remain open. |

WP22 implements the [remaining heading and generated-content contract](README.md#remaining-heading-and-generated-content-rules).
Native rule-ID coverage is 168/168 plus three legacy rules. WP22 incorporates the
six earlier packet-C omissions along with packet H's four generated-region rules.
Generated comparisons consume current parses, explicit body/input ranges and
supplied output bytes, with byte-boundary checks, shared slugs and keyed dependency
edges. Build receipts match complete input snapshot identities (byte count plus
independently implemented SHA-512); this accepted WP23 foundation is brought
forward. WP22 added no auto rewrite, process execution, filesystem or network
access; WP23 now uses the identity for explicit byte-value transformations.
All-reference acceptance, platform/performance gates and 1.1 release approval
remain open.

Final WP22 validation on 7 December 2026 used the exact 215-file source-only
archive (package manifest, Sources, Tests, lint ledger, LICENSE and NOTICE),
SHA-256 `36a41ab756bdae6f187d52882f03a72e59de0be89447b06f4098cd443e7b4e88`.
Every file was compared with local bytes before transfer, and PowerG5 reported
the matching digest. The existing Linux x86_64 / Swift 6.4.3 installation ran
Debug and Release without Git data, credentials, installs or a new environment.
Review covered all API/heading/generated/index/identity/fixture/documentation
slices, with four corrected issues: target filename preservation in relative
paths, stopping include work after comparison-budget exhaustion, accounting
receipt identity-key visits, and enforcing the shared anchor budget before
further host callbacks. No unresolved finding remains. SHA-512 fixtures were
independently authored byte inputs, compared with Python 3.9.6 hashlib as a black
box; no foreign implementation or test body was copied. The full-snapshot identity
is the accepted byte-count/SHA-512 design from owner decision C, not a new hash
profile. WP23 builds on that separately validated foundation.

The current acceptance state distinguishes code, execution and publication:

| Acceptance area | Current evidence and remaining work |
| --- | --- |
| Native rule inventory | WP22 merged in #66 (`58d0aae`); `main` contains 168/168 planned IDs plus three legacy rules. This is native-profile coverage, not reference parity. |
| Fix planning (WP23) | Merged in #67 (`c6075a3`): deterministic multi-file plans, complete-source/byte/boundary checks and bounded single-document reparse/fix-all. Validation is recorded below; full 1.1 acceptance remains open. |
| References (WP24) | Merged in #68 (`7eb9ed6`), validated source `27f1277`: all seven frozen programmes executed; all 53 markdownlint rules/options have a separate tested profile. Explicit native-profile boundaries and oracle errors remain in the retained receipts. |
| Portability/performance (WP25) | Current macOS/Linux lanes are recorded with this packet. Minimum Swift 6.2, declared Apple target builds, an independent exact-revision client and measured all-rule costs are not established by these local tests. Older WP10 timings do not validate the current all-rule source; its full-document 5 MB timing gate is still open. |
| Compatibility/docs | Protected 652 CommonMark/672 GFM IDs and the frozen 1.0 API remain intact; six DocC catalogs pass. Runtime manifest, licences and notices are unchanged; library Sources have no Foundation imports or new runtime dependencies. |
| CI/release | PR #92 merged as `314f2eb`; full [run50922851319](https://github.com/kerker00/GMSetzer/actions/runs/50922851319) passes at corrected code `3fdb0a6`, final [DocC/API](https://github.com/kerker00/GMSetzer/actions/runs/50925305264) at Markdown-only `fb603ae`. Identity and notes are prepared. Main-source CI, exact-version/tag/draft verification and owner tag/publication approval remain; published stable version is 1.0.0. See the [release record](Validation/Release/1.1.0.md). |
| Package Index | The [public listing](https://swiftpackageindex.com/kerker00/GMSetzer) exists for v1.0.0/main; the page observed on 11 December says last updated 25 November. It establishes no build/doc evidence for the current unpublished 1.1 source. No submission or listing change was made. |

WP23 and WP24 are merged; #68 (`7eb9ed6`) includes the owner-selected 53-rule
compatibility profile and scoped reference acceptance. The owner selected a
separate WP23b review-correction package, merged in
[PR #69](https://github.com/kerker00/GMSetzer/pull/69) as `2404684` on 11 December.
Steps 1–10 are now on `main`: F2 suppression-audit skips, F5/F7 YAML,
F6 duplicate JSON keys, F3 exact glob spelling/scalar wildcards and F4a/F4b
coded/localizable workspace issues, errors and rule skip details, plus F9's
verified fix-all error contract, F8's separate unique-edit/work budgets and F1's
opt-in conflict deferral. Combined-package acceptance passed on 11 December at
`75fde6a` on current macOS arm64 and Linux x86_64 toolchains; the additional
input-model identity gap found during acceptance is fixed in that source.
[Execution evidence](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/review-corrections/acceptance.json) includes
redacted logs and source-integrity checks. The merged implementation matches
that tested source; its completed correction branch was removed locally and
remotely after containment checks.
WP25a passed on `ci/lint-minimum-swift-wp25a` at `305e856`: minimum-Swift CI
executes full Debug/Release tests on macOS and Linux, repository tools and
DocC/API. Two Swift 6.2 compiler timeouts required expression decomposition;
[execution evidence](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25a-execution.json) identifies
the corrected source and all three successful jobs. PR #70 merged as `dc199f5`;
its branch was verified merged and removed locally/remotely.
WP25b Apple target builds passed locally on `build/lint-apple-targets-wp25b` at
`2a1ef33`: seven Release variants with Xcode 27.2 / Swift 6.4.2, all six modules,
and exact object architecture/platform/deployment-floor checks. The
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25b-execution.json) retains logs and hashes;
PR #71 merged this evidence as `5d142ff`; its branch was verified merged and
removed locally/remotely. WP25c also passes locally on
`build/lint-independent-client-wp25c`: a standalone anonymous HTTPS SwiftPM
consumer pins public revision `5d142ff` and passes seven public API smoke groups
in Debug and Release. The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25c-execution.json)
retains the manifest, pin, probe and logs. PR #72 merged as `bec65bd`; its branch was verified merged and removed locally/remotely;
WP25d1 input preparation now passes locally on `bench/lint-inputs-wp25d1`:
a separately named GFM fixture completes recommended analysis at all three
sizes, while the historical 5 MB `mixed-v1` control still reaches the finding
limit. The [preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d1-preparation.json)
freezes hashes, actual sizes and completeness; it contains no timing samples.
PR #73 merged as `dcfbef6`; its branch was verified merged and removed locally/remotely. WP25d measurement drivers, all-rule/workspace/
fix scopes, authorized timings and WP26 release preparation remain open.
WP25d2 now builds/lists locally on `bench/lint-driver-wp25d2`: nine historical
controls plus three frozen complete recommended/GFM cases, with input hashes,
completeness and sample guards. The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d2-preparation.json)
records 109 passing tool tests and direct-driver `listed-only` validation, with
zero measured cases. PR #74 merged as `8b2683c`; its branch was verified merged
and removed locally/remotely. WP25d3a now prepares the explicit native-default
profile on `bench/lint-native-profile-wp25d3a`: all 168 individual small-input
setup cases complete, and combined 100 KB/1 MB reports complete. The combined
5 MB report is explicitly partial. Its historical footnote control recorded
unsupported paragraph projection; PR #77 subsequently makes that input complete. The
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3a-preparation.json) records three
passing tests and Release preflight, without timings. PR #75 merged as
`6bfc4ca`; its branch was verified merged and removed locally/remotely; full-size native coverage, workspace/fix scopes, measured acceptance
and WP26 remain open. WP25d3b merged a separately named code-heavy
native candidate and its three-case Release timing executable through
PR #76 as `1e40457`. Its branch was verified merged and removed locally/remotely. Reports complete through 5 MB with all 168
native defaults; the prose-heavy control remains partial. PR #77 subsequently
makes the retained footnote paragraph control complete. Both
new and existing direct-driver scopes validate in list-only mode. The
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3b-preparation.json) records four corpus
tests and 111 tool tests, without timings. Scope review remains
pending; this is not a prose-heavy or exhaustive-feature acceptance verdict.
1.1 is not release-accepted.
Full benchmarks/long differential campaigns require the owner's
confirmation under the existing workflow; source-only preparation does not
authorize a tag or publication. Linux aarch64, fresh anonymous-clone and
consumer UI checks were not run in this scoped rule-completion assessment.

WP23 implements the [batch planning and fix-all contract](README.md#batch-fix-planning-and-fix-all).
Plans apply only after all targets validate. Complete transactions collide at
replacement overlaps and insertion boundaries; no rule wins implicitly. Review
permission and individual consents are independent. `SetzerAnalysis` retains no
parser dependency. The `GMSetzer` facade validates its parser, refreshes candidate
analysis, rejects unsafe semantic changes in safe-only rounds, and records
conflict, cycle, limit, incomplete and no-applicable outcomes explicitly. Fixed
source-bound contexts require a per-snapshot refresh callback. Accepted results
never adopt a rejected candidate's source or report. Host revision checks,
workspace reanalysis, undo and filesystem commits remain consumer-owned.

Final WP23 validation on 7 December 2026: `swift test` and `swift test -c release`
passed 534 tests each on macOS arm64 / Swift 6.4.2 and the existing Linux x86_64 /
Swift 6.4.3 host. Both modes retain all 652 CommonMark and 672 GFM protected IDs.
The 31 new Swift tests cover 56 own planner fixtures, 225 independent interval
pairs, multi-target atomic validation, complete-source staleness, exact Unicode
keys/scalar and CRLF boundaries, malformed-byte subparts, independent review and
consent, idempotence/cycles, output growth, cancellation, refreshed contexts,
rejected candidate ownership, parser failures and safe-round semantic changes.
An instrumented parser confirms eleven parses for ten rounds with two fixes per
round. The source-only transfer contained exactly 222 byte-verified files, with
SHA-256 `ae2569f0550ab4d441ba617ff0cfc1520b90aa3b37cd8aca89d47248e66044f0`;
PowerG5 reported the same digest. No Git data, credentials, installation or new
execution environment was included.

The 103 tool tests, ledger (427 entries / 168 rules), six warnings-as-errors DocC
archives and frozen 1.0 API check (1485 additive source declarations) pass. The
package-guide example typechecks with warnings as errors and executes. Pinned
reference `--check` stays current at 884 cases / 64 configurations; it is not the
full WP24 campaign. Review covered all thirteen changed implementation,
fixture/test and documentation paths against `58d0aae`, with one corrected
output-limit error path and a regression test; no unresolved finding remains.
The verified source/test archive still matches the final local implementation.
Minimum Swift 6.2, declared Apple cross-builds, independent exact-revision client,
Linux aarch64, full differential acceptance and fresh all-rule timings remain
WP24–WP25 work. No benchmark or release publication was performed.

WP21 implements the [workspace and filename contract](README.md#workspace-and-filename-rules).
Shared bounded indexes resolve paths/anchors and compare prose paragraphs or
selected semantic metadata values. Unknown/excluded/inaccessible data remain
incomplete, including directory descendants; navigation locations retain exact
snapshot boundaries. The same per-path settings, directives and finding budgets
cover document and workspace rules. Seven filename checks need only a document
key. WP21 reached 158/168 planned IDs plus three legacy descriptors. The ten remaining
IDs are now covered by WP22 above; neither count establishes 1.1 acceptance or release.

Final WP21 validation on 7 December 2026 used the exact 205-file source-only
archive (package manifest, Sources, Tests, lint ledger, LICENSE and NOTICE),
SHA-256 `1415a82b0f60bd8a009a9088abdb96ef521904e643b813ba675cfd115ae989c1`.
Every archived file was compared with local bytes before transfer; the existing
PowerG5 host reported Linux x86_64 / Swift 6.4.3 and the matching archive digest.
No Git data, credentials, installs or additional execution environment were used.
The final source passes Debug/Release on both hosts. Review corrections cover
HTTP-only scope, failed-selector index accounting, excluded-paragraph budgets
and byte-distinct canonical Unicode targets sharing one navigation location.
All changed API/engine, rule/index, fixture and documentation slices were reviewed;
no unresolved finding remains. The minimum Swift, cross-build, consumer and
measurement gaps listed in the table remain open, as do the 1.1 release gates.

WP20 implements the [structure and metric contract](README.md#document-structure-and-metric-rules).
One bounded prose/outline pass retains scalar provenance and source-ordered
sections. Prefix sums and binary searches answer nested section queries without
rescanning their bodies; a multi-pattern automaton handles configured literal
terms, names and occurrences. Decoded entities/escapes, formatting gaps, malformed
UTF-8 and lowercasing expansions preserve original source locations. Protected
code/HTML/metadata/image/autolink/opaque regions do not silently become prose.
Only exact contiguous literals outside links can receive spelling replacements.

The named metrics are explicit algorithms, without language detection or semantic
claims: Unicode word/sentence segmentation, source-line and displayed-grapheme
counts, English Flesch with a declared ASCII syllable heuristic, lexical density
against an explicit stop-word list and either host-tokenizer counts or an opted-in
byte estimate. The tokenizer consumes the exact source snapshot, reports its
name and is polled for cancellation before/after its trusted closure. No model,
dictionary, locale, clock, file or network service is loaded by the library.

All seventeen rules add typed options and English/German messages. The additive
`availability(of:in:options:)` accepts validated effective options and handles
explicit token estimates without a tokenizer; the original overload and all
1.0 declarations remain intact. Missing named lexicons, unverified container
geometry, malformed policies and exhausted budgets are explicit incomplete
outcomes. New paragraph-layout proposals require `reflow`; spelling-only changes
require `caseChange`; no semantic/content rewrite is silently applied.

The 153 own fixtures exercise every rule. Nineteen focused Swift tests add
source coordinates, Unicode expansion/canonical distinctions, overlapping
patterns, section/body scopes, empty/opaque/comment bodies, explicit replacements,
tokenizer identity, option-aware settings, English metric inputs, stale edits,
BOM/LF/CRLF/CR, nested lists/quotes/tasks, work/finding limits and cancellation.
A deterministic 120-case arbitrary-byte probe checks reports and proposed edits.
The focused Swift review found incorrect list padding after blank marker lines
and settings preflight that could bypass declared caps/bounds on empty input.
The corrected code treats blank/over-four-column marker gaps as one padding
column, checks settings before empty returns and validates bounded lists before
folding or matching; regression cases cover these paths and their adjacent states.
The supplemental review reproduced a raw HTML name proposal rewriting an image
`src` with case consent alone. Raw HTML matches now receive findings without
generic spelling proposals; regression cases cover `src`, `href` and inline
attributes while retaining ordinary prose corrections. Empty required-heading
settings also bypass prose projection work, as their disabled contract requires.

Final validation on 7 December 2026: full macOS arm64 / Swift 6.4.2 Debug and
Release pass all 468 tests, including every protected CommonMark/GFM example
(652/672). PowerG5 Linux x86_64 / Swift 6.4.3 passes both configurations with
the same 468 tests on the final 196-file source-only archive, SHA-256
`0401675a4338df537a48d4eb26b5e60eeada0ddb3e5884e81a4a613cbff4d4bc`.
Every transferred file was compared with the local bytes. The archive contains
only `Package.swift`, `Sources`, `Tests`, the reference ledger, `LICENSE` and
`NOTICE`, without Git data or credentials. All confirmed review findings are
corrected; no unresolved finding remains on this snapshot.

The tools suite passes 103 tests; the ledger still maps 427 entries to 168
planned native IDs. Six DocC archives build with warnings as errors; the frozen
1.0 API check passes at 1243 source declarations across six modules, additive.
The documentation example separately passes `swiftc -typecheck`. The existing
pinned markdownlint reference remains byte-current at 884 cases and 64
configurations. MD043/MD044 now resolve as unverified mappings, rather than
unavailable native rules, and were blocked as executable aliases at WP20; WP24 later supplies a separate profile. No new
foreign parity or preset member is claimed. Minimum Swift 6.2, Apple cross-builds,
consumer UI, fresh benchmarks and foreign metric parity remain unvalidated.

The executable catalogue covers all 168 planned native IDs, plus the three legacy
rules. No native rule ID is missing in packets B–H. These counts describe
implementation coverage; the 1.1 reference, fix, performance, portability and
release acceptance gates are still open.

WP19 implements the [front-matter and schema contract](README.md#front-matter-and-schema-rules).
The Markdown extension still retains opaque raw front matter. Analysis decodes
the declared data subset once and shares a preorder view with per-container
byte-key indices. Ordered member/value/source annotations remain distinct;
duplicate keys and unsupported data never become an empty successful mapping.
The original key-only duplicate reader remains available for earlier accepted
inputs; the typed fallback adds flow mappings and nested sequences, with related
locations and no guessed line-removal fix.

`LintSchema` compiles the named native dialect from `LintValue`, rejects unknown
constructs and validates arbitrary caller-supplied typed data independently of
Markdown. Required/allowed keys, primitive types, enum/range/count, nested values,
literal/glob patterns and field agreements have bounded work and explicit
incomplete/cancelled outcomes. Numeric bounds retain integer precision beyond
Double's exact range. The document instance exposes metadata and plain heading
text/levels; titles and already formatted timestamps come only from the host.
No Foundation, runtime dependency, file, network, clock or locale access is added.

The 101 independently authored rule cases cover all thirteen IDs; twenty new
Swift tests cover typed YAML/TOML, exact Unicode identity, source locations,
invalid syntax, schema compilation/constraints, resource limits/cancellation,
host facts, stale fixes, explicit defaults, aliases, BOM and all three line
endings. A deterministic 120-case malformed-byte probe checks ranged outcomes.
A focused Swift review found a grapheme/ASCII-delimiter mismatch: combining
marks after `/` or `#` could hide pointer segments or tag prefixes. Both scans
now use bytes and retain following Unicode scalars, with regression tests.
All metadata edits require review; clock/case changes carry their named consent.
Nothing is silently reordered, deduplicated or populated with guessed values.

Validation on 6 December 2026: full macOS Debug and Release pass all 449 tests,
including every protected CommonMark/GFM ID (652/672). The tools suite passes
103 tests; the reference ledger still maps 427 entries to 168 planned rules.
Six DocC archives build with warnings as errors, and the frozen 1.0 API check
passes with 1224 declarations across six modules. The pinned markdownlint check
still has 884 cases and 64 configurations; only fixture/provenance hashes changed
after the former unsupported flow-map fixture became supported. No new foreign
alias or metadata/schema parity is claimed. The documentation example also
passes a separate `swiftc -typecheck`.

PowerG5 Linux x86_64 / Swift 6.4.3 passes Debug and Release with all 449 tests
and every protected CommonMark/GFM ID on the final 188-file source-only archive,
SHA-256 `4b6a4bcca9c159dee6eba889117187dfa74354a0e169ce12e2109cb283285fa5`.
Every transferred file was compared with the local bytes; the archive includes
only `Package.swift`, `Sources`, `Tests`, the reference ledger, `LICENSE` and
`NOTICE`, without Git data or credentials. The review was rechecked after the
Unicode correction and hash-only receipt refresh; no unresolved finding remains.
Minimum Swift 6.2, Apple cross-builds, consumer UI, fresh benchmarks and foreign
metadata/schema parity remain unvalidated. WP19 is merged in PR #63 (`3e6db7b`);
the broader 1.1 milestone remains unreleased with its other acceptance gates open.

WP16 implements the [code, HTML and extension rules](README.md#code-html-and-extension-rules).
Fifteen checks add typed options, English/German messages and original-byte
locations without changing parser grammars or dependencies. Cached code facts
distinguish fences from indented code through body source segments, including
partly consumed tabs. The code-block and fence style rules complete all eight
`.consistent` additions; `.recommended` retains twelve members.

Fence-marker proposals edit both ends atomically and extend the new markers
past closing-like body runs, up to 4096 bytes; unclosed blocks and incompatible
backtick info strings get no proposal. Code-span proposals retain necessary
backtick padding, shell-prompt removal requires a block without output, and
missing-language proposals require an explicit valid/allowed `default_language`.
All WP16 fixes require review. Neither language inference nor code execution
occurs. Nested-fence warnings respect the three-column closing-fence bound,
including indentation already removed from body segments; tab-ambiguous
candidates remain excluded. The regression test distinguishes deeply indented
literal markers from actual potential inner openers.

Known callout and math payloads require their selected extensions. HTML policy
uses parsed opening tags and protects comments, attributes and raw-text bodies;
the shared scanner now preserves raw-text state across separate inline nodes,
also correcting image/link facts there. Markdown-in-HTML only scans a small
set of standalone source patterns without a second parse; tags are grouped by
owning block once. TOC checks report literal renderer-specific source tokens;
flavour compatibility reports known parsed features for a declared target.
Declared MDX/JSX/directives/Quarto/Slidev/Dataview/Obsidian-tag grammars and braced
fence info make the WP16 family report `unsupported-syntax` / `incomplete-context`,
without guessed findings. Unknown custom trees remain opaque.

The 183-case own corpus includes 90 black-box executions against markdownlint
0.42.2: 88 match, two retain MD033's deliberate raw-text protection difference.
MD014, MD031, MD038, MD046 and MD048 join the accepted aliases (now 31).
MD033 options match but findings differ. MD040 findings under upstream options
match, while its extra native `default_language` option makes option parity
differ; both aliases were blocked at WP16. WP24 later separates their native and foreign profiles. Every upstream option is exercised; no
upstream fix parity is claimed. The full receipt contains 718 cases across
44 compared rules (693 without declared finding exceptions) and 64
configurations. Tests also cover paired edits, stale edited bytes, source-order
inference, BOM/Unicode/CR/LF/CRLF, projections, opaque content, extension
requirements, foreign grammars, 1,000 HTML blocks, suppression, cancellation,
finding limits and arbitrary bytes.

WP16 validation, 5 December 2026: full `swift test --disable-sandbox` and
`swift test --disable-sandbox -c release` runs pass 418 tests each on macOS
arm64 / Swift 6.4.2 (405 in 46 suites plus 13 corpus tests). Standard `swift
test` and `swift test -c release` runs on PowerG5, Linux x86_64 / Swift 6.4.3,
pass the same 418 tests each. All 652 CommonMark and 672 GFM protected IDs pass
in every run. The final source-only archive is based on `ef526d6` plus WP16
source/test and ledger changes; all 166 payload files match the local snapshot.
It contains only the authorised package, source, tests, ledger and licence
files, without Git data or credentials. Its SHA-256 is
`0914f37a1b28535ad5cf2a121e372649bece5eabef34293ca0039b6750451ec3`.

The macOS Swift tools suite passes 103 tests. `lint-ledger --summary` passes;
`build-docs` builds all six archives with warnings as errors; `check-api` finds
1091 public source declarations, additive to the frozen 1.0 API (15 new rule
constants). The reference checkout is clean at the pinned full revision and
`compare_markdownlint_aliases.mjs --check` confirms all 718 cases and 64
configurations. Minimum Swift 6.2, Apple cross-builds, consumer/device UI and
benchmarks have not run. No parser performance or full foreign/fix parity is
claimed.

WP17 implements the [link, reference and image rules](README.md#link-reference-and-image-rules).
Seventeen checks add typed options, English/German messages and original-byte
locations without changing parser grammars, presets or dependencies. Cached
link facts only locate the source spelling of parsed links, images and
definitions: label, reference, destination and title, with code, inline HTML
and custom payloads protecting their brackets. They never recognise a new link
or resolve a destination, and no network access occurs. Literal-URL and
reversed-link scanning uses visible text spans and skips escaped candidates.

Reference labels follow CommonMark matching: Unicode case folding and
whitespace collapsing, with escapes and entities compared as written
(specification example 545). `unneeded-full-reference`, `duplicate-definition`
and the definition-label proposals therefore never change which definition
resolves. Destination checks report reference links once, at their
definition. `bare-url` ignores schemes outside HTTP(S), `www.` and email even
when the GFM autolink extension links them. All WP17 fixes require review;
definitions are never moved and no reference conversion is proposed. Declared
foreign grammars make the family report `unsupported-syntax` /
`incomplete-context`, as for WP16.

The 221-case own corpus includes 82 black-box executions against markdownlint
0.42.2: 81 match, one retains MD011's resolved-shortcut difference. MD034,
MD039 and MD054 join the accepted aliases (now 34); MD011 remains blocked as
`differs`. Every upstream option is exercised; no upstream fix parity is
claimed. The full receipt contains 800 cases across 48 compared rules (774
without declared finding exceptions) and 64 configurations.

WP17 validation, 5 December 2026: `swift test` and `swift test -c release`
pass 418 tests each on macOS arm64 / Swift 6.4.2 (405 in 46 suites plus 13
corpus tests) and on PowerG5, Linux x86_64 / Swift 6.4.3, with a source-only
transfer of the authorised package, source, tests, ledger and licence files,
without Git data or credentials. All 652 CommonMark and 672 GFM protected IDs
pass in every run. The macOS Swift tools suite passes 103 tests;
`lint-ledger --summary` passes; `build-docs` builds all six archives with
warnings as errors; `check-api` finds 1108 public source declarations,
additive to the frozen 1.0 API (17 new rule constants). A fresh reference
checkout at the pinned full revision reproduced the committed findings before
the alias changes, and `compare_markdownlint_aliases.mjs --check` confirms all
800 cases and 64 configurations afterwards. Minimum Swift 6.2, Apple
cross-builds, consumer/device UI and benchmarks have not run.

WP18 implements the [table and footnote rules](README.md#table-and-footnote-rules).
Thirteen checks add typed options, English/German messages and original-byte
locations without changing parser grammars, presets or dependencies. Table
rules read each row's physical line: the delimiter row, which is not a tree
node, is the line after the header row, and lazy rows count as rows. Unescaped
pipes divide cells, as for `table-column-count`. Alignment uses a native
display-width profile instead of font metrics: East Asian Wide/Fullwidth
characters and emoji presentation sequences take two columns. Valid UTF-8 is
segmented by extended grapheme cluster, keeping joined emoji, keycaps and
skin-tone sequences together; malformed bytes retain their original coordinates
and count one column each. Controls such as tabs, nonspacing/enclosing marks
and selected invisible format controls take none. Spacing vowel signs retain
their columns. Aligned pipes match the header's pipe columns up to the table's right edge, beyond which GFM drops surplus
cells.

Compact and tight padding proposals are safe because cell edges are trimmed
when rendering; removing a space after a backslash would escape the pipe and
gets no proposal. Blank-line proposals repeat quote markers and the line
ending; they, header-formatting, indentation and footnote-punctuation
proposals require review. Rows, definitions and labels are never moved or
renumbered. The footnote rules require the `footnotes` extension. Declared
foreign grammars make the family report `unsupported-syntax` /
`incomplete-context`, as for WP17.

The 112-case own corpus includes 84 black-box executions against markdownlint
0.42.2, all matching with their ranges. MD055, MD058 and MD060 join the
accepted aliases (now 37). Every upstream option is exercised; no upstream fix
parity is claimed. The full receipt contains 884 cases across 51 compared
rules (858 without declared finding exceptions) and 64 configurations.

Initial WP18 validation, 5 December 2026: `swift test` and `swift test -c release`
pass 425 tests each on macOS arm64 / Swift 6.4.2 (412 in 47 suites plus 13
corpus tests) and on PowerG5, Linux x86_64 / Swift 6.4.3, with a source-only
transfer of the authorised package, source, tests, ledger and licence files,
without Git data or credentials. All 652 CommonMark and 672 GFM protected IDs
pass in every run. The macOS Swift tools suite passes 103 tests;
`lint-ledger --summary` passes; `build-docs` builds all six archives with
warnings as errors; `check-api` finds 1121 public source declarations,
additive to the frozen 1.0 API (13 new rule constants).
`compare_markdownlint_aliases.mjs --check` confirms all 875 cases and 64
configurations. Minimum Swift 6.2 (CI only), Apple cross-builds,
consumer/device UI and benchmarks have not run.

WP18 review corrections, 6 December 2026: table alignment now recognises
nonspacing/enclosing Unicode marks beyond the original interval list and
counts joined emoji, keycaps and skin-tone sequences as two display columns.
Spacing vowel signs keep their columns; malformed UTF-8 keeps byte-based
source coordinates. Independently authored regressions failed before the
corrections and match pinned MD060 afterwards. A programmatically supplied
footnote reference with an empty source range previously trapped punctuation
analysis in a non-decreasing adjacency walk; an isolated reproduction was
terminated after two seconds. It now explicitly reports unsupported syntax
and incomplete context. Regression tests also check 32 deterministic arbitrary
table-row byte samples and verify that every proposed safe edit preserves HTML.

Final WP18 validation, 6 December 2026: full `swift test --disable-sandbox`
and `swift test --disable-sandbox -c release` runs pass 429 tests each on
macOS arm64 / Swift 6.4.2 (416 in 47 suites plus 13 corpus tests). Standard
`swift test` and `swift test -c release` runs on PowerG5, Linux x86_64 /
Swift 6.4.3, pass the same 429 tests each. All 652 CommonMark and 672 GFM
protected IDs pass in every run. The source-only archive is based on `0e084bf`
plus the review corrections; all 176 authorised payload files match the local
snapshot. It contains no Git data or credentials. Its SHA-256 is
`c1695dfdfff70daf4dd4df148861d63dec474ccb45e88ed34905f1288eadf6fb`.

The final macOS tools suite passes 103 tests. `lint-ledger --summary` passes;
`build-docs` builds six archives with warnings as errors; the frozen 1.0 API
check passes with 1121 public source declarations across six modules. The
pinned reference `--check` confirms all 884 cases and 64 configurations.
Minimum Swift 6.2, Apple cross-builds, consumer/device UI, benchmarks and
upstream fix parity were not checked on this final snapshot.

WP15 implements the [quote and inline style rules](README.md#quote-and-inline-style-rules).
It adds fifteen independently implemented checks, typed settings, English/German
messages and source-position tests. The `.consistent` preset now adds emphasis
and strong styles natively; `.recommended` remains unchanged. Each delimiter
finding carries a complete paired edit rather than a half-correction. Quote
depth facts use interval endpoints and linear storage even for many lazy lines
inside deep quotes; explicit prefix scans are bounded by the parsed depth.

The 173-case own corpus runs 85 cases against markdownlint 0.42.2: 78 match,
seven deliberately differ. MD035 joins the executable aliases (now 26).
MD027's empty-quote padding, MD028's nested separators, MD037's whitespace-only,
multiline and code-crossing guesses, and MD049/MD050's ASCII word boundaries
were blocked at WP15 because the native rules protect those cases or handle
Unicode words. WP24 later implements the foreign policies in a separate profile. Option names/defaults/types/ranges match; every option is exercised.
The full receipt contains 628 cases (605 without declared exceptions) and
64 configurations. Upstream fix parity and other foreign mappings remain
unverified. The native quote-tab case is not executed by the corpus runner:
pinned markdownlint rejects its own MD027 source range for that input.

The only safe new fix trims excess spaces at a parsed hard break; all typography,
marker, suspected-emphasis and hard-break-insertion proposals require review.
Tests cover source-order inference, atomic paired edits and stale edited bytes,
BOM/Unicode/CR/LF/CRLF, nested quotes with 1,000 lazy lines, protected code/HTML,
conservative typography, metric boundaries, suppression, limits, cancellation,
empty programmatic links and arbitrary-byte inputs. Quote-prefix checks in
selected footnote definitions explicitly skip with incomplete context because
those projections lack per-line prefix origins, extending WP14's documented
column boundary rather than inventing positions. No grammar change, Foundation
or runtime dependency is introduced. The owner's standing PowerG5 source-transfer
and Debug/Release validation authorisation for following lint packages is recorded
in `CLAUDE.md` (5 December 2026).

WP15 validation, 5 December 2026: full `swift test --disable-sandbox` and
`swift test --disable-sandbox -c release` runs on macOS arm64 / Swift 6.4.2
pass 407 tests each (394 in 45 suites plus 13 corpus tests). PowerG5, Linux
x86_64 / Swift 6.4.3, passes the same 407 tests in standard Debug and Release
runs. All 652 CommonMark and 672 GFM protected IDs pass on both platforms.
The final source-only archive is based on `9ab5cca` plus the WP15 source/test
and ledger changes; it contains the authorised package, source, tests, ledger
and licence files, without Git data. Its SHA-256 is
`d4135febdddae09a7d4c12bb01a4a97be134559d55250c6d02c7f31c70029d76`.

The macOS Swift tools suite passes 103 tests. `lint-ledger --summary` passes;
`build-docs` builds all six archives with warnings as errors; `check-api` finds
1076 public source declarations, additive to the frozen 1.0 API (15 new rule
constants). The reference checkout is clean at the pinned full revision and
`compare_markdownlint_aliases.mjs --check` confirms all 628 cases and 64
configurations. Minimum Swift 6.2, Apple cross-builds, consumer/device UI and
benchmarks have not run. No parser performance or full foreign/fix parity is
claimed.

WP14 implements the [list rules](README.md#list-rules) with one cached list-fact
view shared by enabled list rules. All 15 rules ship typed option metadata,
English/German messages and source-position tests. The `.consistent` preset now
includes unordered marker style and ordered numbering; `.recommended` keeps its
twelve rules. No parser change or new runtime dependency is involved.

The independently authored 187-case corpus includes 95 black-box executions
against markdownlint 0.42.2. Eighty-nine match normalised findings; six record
native four-column tab stops versus the reference's character counts, including
one equal-location case whose measured indentation differs. MD004, MD029 and
MD032 joined the accepted aliases at WP14. MD005/MD007/MD030 were then
recorded as `differs`; WP24 later adds their separate foreign profile; option profiles match the schema and all
options are exercised. Other reference catalogues remain unverified. The full
receipt now holds 543 single-rule cases (527 compared without exceptions) and
64 configurations. Fix parity remains unverified for every list rule.

Structural edits (marker/number/delimiter, checkbox case or gap, repeated marker,
non-Markdown bullet) are review-required. Rules that only report indentation,
item blank lines, list boundaries or empty items offer no edit. Proposed gap
replacements are limited to 4096 spaces; extreme indent arithmetic saturates
rather than trapping. Tests cover exact edited-byte preconditions, CR/LF/CRLF,
BOM/Unicode/quote projections, suppressed findings and limits, cancellation,
opaque extension containers and 64 deterministic arbitrary-byte samples. The
first checked checkbox is selected in physical source order, including nested
items. Indentation before quotes is structural, while residual columns of a
quote-separator tab remain indentation. Five column/boundary checks explicitly
report unsupported syntax when a document has lists in footnote definitions:
those projections lack per-line column origins. The report is incomplete, not
a clean pass; source-only list checks remain available there.

WP14 validation, 5 December 2026: `swift test --disable-sandbox` and
`swift test --disable-sandbox -c release` each pass 397 tests on macOS arm64 /
Swift 6.4.2 (384 in 44 suites plus 13 corpus tests). The full standard `swift
test` and `swift test -c release` runs on PowerG5, Linux x86_64 / Swift 6.4.3,
pass the same 397 tests each. Both platforms protect all 652 CommonMark and
672 GFM IDs. The source-only Linux archive contains `Package.swift`, `Sources`,
`Tests`, the ledger and licence files, based on `3a1f29e` plus the final WP14
source changes; its SHA-256 is
`d6eadbf7114e4f44a177234192c8b4efa466f0a3480adb88f30ef9ace5698557`.

`swift test --disable-sandbox --package-path Tools/SetzerTools` passes 103 tests
on macOS. The Swift tools' `lint-ledger --summary`, `build-docs` and `check-api`
commands pass: six archives with warnings as errors, 1061 public source
declarations across six modules, additive to the frozen 1.0 API (15 new rule
constants). The reference checkout is clean at the pinned full revision;
`compare_markdownlint_aliases.mjs --check` confirms all 543 cases and 64
configurations are current. No minimum-Swift-6.2 run, Apple cross-build,
consumer UI/device check or benchmark is claimed.

WP07 notes. Layers apply from outermost to nearest; a preset first disables every
rule and enables its members with default severity and options; assignments
follow in written order; path overrides apply only when the document key
matches one of their patterns (`*` and `?` within a segment, a whole `**`
segment for any number of segments, otherwise literal and case-sensitive).
Invalid parts are dropped and reported, the rest still applies, so the result
is always usable. Preset members that need a parser extension apply only when
the context lists it and are otherwise left out silently; enabled explicitly
they are reported as skipped. Preset members whose rule does not exist yet are
ignored; WP10 now supplies the twelve `.recommended` members; of the
additional `.consistent` style members, `final-newline` (WP11a) and
`heading-style` (WP13b), `unordered-list-marker` and `ordered-list-prefix` (WP14),
`emphasis-marker` and `strong-marker` (WP15), and `code-block-style` and
`code-fence-marker` (WP16) complete all eight additions. The reader parses JSON and JSONC itself (BOM, comments,
trailing commas, byte ranges, depth and byte limits, duplicate keys, finite
numbers) and maps `$schema`, `extends`, `preset`, `directives`, `rules` and
`overrides`; a rule value is `true`, `false`, `"off"`, a severity or an object
with `enabled`, `severity` and `options`. YAML and markdownlint files were
reported as `unsupportedConstruct` until WP09 added them. Deviations from the proposal:
`directives` is optional per layer (nil inherits), the compiler takes the same
`LintConfigurationLimits` for its layer count, `LintPathOverride` carries a
range, and the issue codes add `invalidSyntax`, `unknownKey`, `unknownPreset`,
`unvalidatedAlias` and `layerOrder`. Configuration issues have English and
German texts in `LintMessages`.

WP08 implements native comments only. `gmsetzer-disable` starts a source scope
at the comment end; `gmsetzer-enable` closes selected scopes before its comment
and cannot enable a configuration-disabled rule. `gmsetzer-disable-line` and
`gmsetzer-disable-next-line` use the closing delimiter's physical line and the
next line respectively, including CRLF and nested container projections.
`gmsetzer-disable-file` covers the whole snapshot, including document findings.
A selector list is atomic: one invalid selector rejects the entire comment.
No list means every catalogued rule; canonical IDs, tags and qualified verified
aliases resolve in the native profile. Unknown, ambiguous and unvalidated names
are reported in `LintReport.directiveIssues`, with document-byte ranges and
English/German text, separately from configuration issues and rule findings.

Only actual comments in AST-recognised HTML are eligible; code, escaped/entity
literals, opaque custom trees, attributes, PI, CDATA and raw-text element content
are excluded. Comments can span container prefixes without losing original-byte
positions. Native line/region suppression requires full finding containment;
adjacent scopes are not unioned. A repeated region disable replaces that rule's
previous scope. Empty locations at a scope's end are excluded except at EOF.
Whole-file suppressions persist independently of region enable comments.

`LintRunControl.maximumDirectives` is capped at 10,000. Exceeding it reports
`directive-limit-reached` and runs no rule with a partial suppression map;
cancellation likewise never produces a clean report. Suppressed candidates do
not consume the finding budget. The new opt-in
`gmsetzer.lint.unused-suppression` rule runs after ordinary rules and only on a
complete run; it never counts its own findings as useful suppression and offers
no removal fix. Since the WP23b F2 correction, deferral because an ordinary-rule
run or directive preparation is incomplete is recorded as `incomplete-run`, with
`LintCompleteness.rawValue` in `detail`. Early finding/directive limits and
cancellation are covered as well as missing/unsupported context; disabled rules
and rules already skipped for a prerequisite get no extra entry. Overlapping
effective suppressions can each be used by the same finding. No rumdl alias/parity is claimed before reference acceptance. Policy
`.disabled` and off mode do not interpret comments. Policy `.markdownlint`
currently accepts native comments and reports foreign commands as unsupported;
foreign disable/capture/restore/configure semantics remain WP09.

WP08 validation, 4 December 2026: 20 new `LintDirectiveTests`, including
CRLF/Unicode/projected source, code/escaped/HTML exclusions, malformed lists,
alias validation, file/document/empty locations, limits and unused scopes. A
suppression cannot conceal an invalid rule location or edit: candidate
validation precedes filtering. `swift test` and `swift test -c release` each
pass 318 tests on macOS 27.0.1 arm64 / Swift 6.4.2 and Linux x86_64 / Swift
6.4.3. The Linux source-only snapshot is based on `464cb3b`, with the WP08
working changes; its SHA-256 is
`61f874b9b414e01dab78b5e73eef4b9a7f3c28663cd44f0853dcb9cae7e30caf`.
`python3 -I Scripts/build_documentation.py` builds all six DocC catalogs with
warnings as errors; `check_public_api.py` reports 944 declarations without
changing the frozen 1.0 baseline; `check_lint_ledger.py` passes. No benchmark,
minimum-Swift-6.2 run, Apple cross-build or foreign parity run is claimed.

WP10 implements the [recommended native rules](README.md#recommended-native-rules).
Analysis still depends only on `SetzerSyntax`; the package's existing entity and
full Unicode case-folding decoder/generated tables now live in that shared
module, with provenance preserved. Unknown custom subtrees remain opaque;
footnote definitions are traversed because their contents are Markdown.
Unsupported metadata syntax is an explicit skipped rule with
`incomplete-context`, never a clean pass. Native regex options use Swift regex
syntax. `.markdownlint` selects verified executable mappings: 37 native aliases
by WP18, replaced by the separate 53-rule WP24 profile. Selecting an unverified
foreign alias remains a configuration issue.

The independently authored JSON corpus contains 76 cases. The retained
[reference-line comparison](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/recommended-reference.json) executes
66 against markdownlint 0.42.2 at the frozen revision: 60 match and six
reference-link/definition cases differ (native findings, no reference finding).
This is only a comparison of finding lines, not full option/range/message/fix
parity. The reference runner consumes the reference's public API; no
implementation or foreign test body is copied. The receipt includes input,
package and dependency-lock hashes. WP09a later traced the six differences to
the runner's configuration: with every other rule disabled, markdownlint 0.42.2
skips its reference-definition analysis, so MD052/MD053 report nothing. The
WP09a runner always enables one unrelated companion rule; the six cases match.

WP09a notes. `Scripts/compare_markdownlint_aliases.mjs` executes every fixture
case with a `reference` field (recommended, whitespace and the new 79-case
`alias-cases.json`) against the pinned release and writes
`Tests/SetzerParserTests/LintFixtures/markdownlint-reference.json` (findings as
line, UTF-16 column and length, plus the option schema) and the
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json); `--check` verifies the
committed file. `AliasAcceptanceTests` compares native findings with that file,
checks option names/defaults/types/ranges against the schema, requires every
option to be exercised and checks the historical 37 native aliases without Node. WP24 adds a separate
53-rule compatibility-profile fixture and receipt; the earlier native evidence
remains unchanged. A fixture may declare a `divergence` with its
reason; only MD052's Unicode case-folding case does. MD047 and MD053 use a
different range convention, which the test normalises (see Docs/README.md).
The ledger accepts `verified` and `differs` (with a note) for mapped entries.
Owner decision, 4 December 2026: MD052 is accepted as an alias with this one
documented deviation; GMSetzer keeps CommonMark's label matching.

The first executed baseline exceeded the 5/50 ms ceilings at 100 KB / 1 MB.
A scoped 1 MB sampling profile identified temporary child/projection arrays
and reference scanning as the main costs. The follow-up implementation uses
a flat parent table, walks sibling links without per-node child arrays, avoids
projection work where no bracket exists and constructs anchors only for actual
fragment links. The original measurements remain evidence, not replaced results;
the control run must identify its own source/binary hashes.

WP10 validation, 4 December 2026, code `55f20c5`: the retained
[receipt and raw logs](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/recommended-validation.json) record 334
tests per Debug/Release run (321 native functions in 35 suites plus 13 corpus
functions in two suites) on macOS 27.0.1 arm64 / Swift 6.4.2 and Linux x86_64 /
Swift 6.4.3. All 652 CommonMark and 672 GFM protected IDs pass. The Python suite
passes 76 tests on both hosts. Six DocC catalogs build with warnings as errors;
the frozen 1.0 API check passes with 958 declarations, without baseline edits;
the lint ledger passes. Coverage includes 76 own rule cases and regressions
for LF/CRLF/CR, BOM, Unicode scalar distinctions, malformed source bytes,
projected quotes, long/nested references, opaque containers, raw HTML and safe
versus review-required fixes. In particular, definition removal cannot silently
promote an adjacent indented paragraph to code, discard a BOM or drop a nested
image's definition, and inline HTML attribute whitespace needs review.

The Linux source-only archive SHA-256 is
`a3d26cd691b67be132db63d5ea90e9338cd5392353c51fc0d36c680070176886`.
Not established: minimum Swift 6.2, Apple cross-builds/minimum-OS/UI behaviour,
fresh parser timings after relocating shared decoding, or foreign rule parity.
WP10 merged through PR #43 at `f61c5d5`; it is not a 1.1 release.

For WP03–WP05 the complete `swift test`, `swift test -c release` and the full
Python suite did not run before merge. They were run afterwards on 4 December
2026 at `eaa5e0f` (library sources identical to merged `main` `c3d8647`) on macOS
27.0.1 arm64 with Swift 6.4.2: `swift test` and `swift test -c release` each
pass 284 tests (271 in 32 suites plus 13 specification-corpus tests in 2 suites,
protected CommonMark/GFM IDs included); `python3 -I` and `python3 -O -I -m
unittest discover -s Scripts` pass 76 tests; DocC builds; the API check passes
with 839 declarations. Not covered: minimum Swift 6.2, Linux and the Apple
cross-builds, which only CI runs.

23 November 2026: M8 merged through PR #30 at `5f81308`. Release preparation
PR #31 merged at `418882f`, setting identity `1.0.0`, finalising the notes and
freezing the reviewed source API. The first stable source release is now 1.0.0.
Annotated `v1.0.0` now points to owner-confirmed `9d87e68`; the GitHub release
is published as the latest stable source release. Index submission remains open.
The 1.0 syntax scope is implemented; later syntax is roadmap work.

The prepared implementation at `4c21547` passes 263 Swift tests / 31 suites on
minimum Swift 6.2 macOS/Linux CI, optimized builds, 61 Python checks, six DocC
archives and the 610-declaration source API check. A fresh public-HTTPS consumer
resolves that revision without credentials and passes the retained probe.
The evidence-only follow-up at `8c42dae` also passes all three CI jobs in
[run 45134446590](https://github.com/kerker00/GMSetzer/actions/runs/45134446590).
The [1.0 preparation record](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md) retains exact receipts,
commands, hashes and limits. Documentation consolidation changes no runtime
source, API baseline, package manifest, fixture, dependency or workflow.

Documentation cleanup PR #32 merged at `a8ca98b`; merged-main
[CI run 45138594331](https://github.com/kerker00/GMSetzer/actions/runs/45138594331)
passes all three jobs. The two handbooks replace the old standalone documents;
there is no archive folder. Tagged [release CI](https://github.com/kerker00/GMSetzer/actions/runs/45157785373),
an independent exact-version public-HTTPS consumer and both source archives pass.
Next: follow the Index inclusion checks and submission steps. Owner confirmation
for an external inclusion request remains explicit. Warning-free DocC does not claim every member has a source summary;
minimum Apple OS runtime and consumer UI/device acceptance are not established
by CI.

### WP23b review corrections (merged)

The owner accepted the following compact sequence on 10 December 2026. Each
step includes focused regression coverage and its affected contracts; the
correction package follows merged WP24. All ten steps and their combined
current-toolchain acceptance are complete, including the F3 input-model
follow-up. [PR #69](https://github.com/kerker00/GMSetzer/pull/69) merged as
`2404684`; release publication remains open. Per-step evidence
below describes its original checkpoint; the combined result supersedes those
checkpoints' pending full-suite/Linux notes.

#### WP25 restart checkpoint

Checkpoint updated on 14 December 2026 after PR #79 merged the qualified explicit schema profile:

- Repository: `GMSetzer`. PR #69 merged as `2404684`; its branch was cleaned up.
  The WP23b receipt at `75fde6a` remains immutable historical evidence.
- **WP25a passed and merged.** PR #70 merged as `dc199f5`; its branch was
  removed locally/remotely after containment checks. CI `48781174188` tests
  `305e856`; [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25a-execution.json): macOS
  Swift 6.2.3 / Linux Swift 6.2.0, 592 tests per Debug/Release run, tools 103,
  six DocC archives and API 1540.
- **WP25b passed and merged.** PR #71 merged as `5d142ff`; its branch was
  removed locally/remotely after containment checks. The
  [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25b-execution.json) records seven Release
  variants and 42 module-object architecture/platform/deployment-floor checks.
- **WP25c passed and merged.** PR #72 merged as `bec65bd`; its branch was
  removed locally/remotely after containment checks. The independent-client
  [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25c-execution.json) remains exact-source
  evidence, not a 1.1 release publication.
- **WP25d1 passed and merged.** PR #73 merged as `dcfbef6`; its branch was
  removed locally/remotely after containment checks. The frozen generator,
  original controls, 10000 finding cap and 5/50/250 ms goals are unchanged.
- **WP25d2 passed and merged.** PR #74 merged as `8b2683c`; its branch was
  removed locally/remotely after containment checks. The twelve-case recommended/
  control driver and its input contract remain unchanged.
- **WP25d3a preparation merged.** PR #75 merged as `6bfc4ca`; its branch was
  removed locally/remotely after containment checks. The old native-default
  prose-heavy 5 MB/footnote controls and their byte hashes remain unchanged.
- **WP25d3b merged.** [PR #76](https://github.com/kerker00/GMSetzer/pull/76)
  merged as `1e40457`; implementation commit: `da56074`. The normal checkout is
  back on `main`. After renewed owner approval, the fully merged branch was
  removed locally/remotely following repeated containment and open-PR checks. Separate `native-code-heavy-v1`: a fixed 16711-byte mixed
  prefix plus mostly opaque code, with all 168 native defaults and the same
  host facts. Complete at 100048/1000036/5000032 bytes, 174 findings each.
  This is low-node-density code coverage, not a repair/replacement of the
  prose-heavy/footnote limits or a universal full-native 5 MB verdict.
- The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3b-preparation.json) records four
  corpus tests in two suites (including old partial controls), 111 maintenance
  tests in 20 suites, real Release builds/listings and direct-driver validation:
  three new cases with `--native-code-heavy`, original twelve cases without it.
  Status is `listed-only`, zero measured cases/samples. Hash contracts, source/
  binary identities and original-control hashes are retained. The candidate
  needs reviewed scope adoption before timing acceptance.
- **Next:** follow [Remaining path to 1.1.0](#remaining-path-to-110). The
  workspace/fix preparations and derived-fact corrections are merged in PR #77.
  Explicit large-instance schema validation is merged in PR #79 and passes the
  retained 5 MB prose input in schema-only mode. Preserve the owner-approved
  native-prose limitation and isolate the measured time/precision failures.
  The approved WP25d4 campaign at
  `5a13620` now identifies the concrete remaining blockers: compatibility/native
  latency in 12 cases and off-control export precision in three. The missing
  executable scopes and guarded runner are merged in PR #80, with all 35 eligible
  cases and minimum-Swift macOS/Linux tool checks passing. Minimum-Swift library/tool/DocC/API
  qualification covers the PR #79 runtime. Measured acceptance and
  WP26 remain open. Raw run data stays outside Git.
- Use Codex assistance trailers. Local restricted checks use a writable module
  cache under `/private/tmp` and `swift test --disable-sandbox`. Do not repeat
  unchanged-source runs for documentation-only updates. The existing PowerG5
  transfer/test consent remains scoped by `CLAUDE.md`.

#### Steps and validation

| Step | Review item | Scope | State |
| --- | --- | --- | --- |
| 1 | F2 | Explain deferred unused-suppression checks with `incomplete-run`. | Implemented locally; focused validation below |
| 2 | F5 | Accept tabs as YAML separator whitespace, retaining space-only indentation. | Implemented locally; focused validation below |
| 3 | F7 | Reject unsupported more-indented folded configuration scalars. | Implemented locally; focused validation below |
| 4 | F6 | Preserve native first-wins duplicate handling; use last-wins for markdownlint import, retaining the issue. | Implemented locally; focused validation below |
| 5 | F3 | Byte-exact glob identity with scalar wildcards and explicit host spelling guidance; near-match hints deferred. | Implemented locally; focused validation below |
| 6 | F4a | Add coded/localizable workspace issues and errors, preserving string access. | Implemented locally; focused validation below |
| 7 | F4b | Add localizable rule skip details. | Implemented locally; focused validation below |
| 8 | F9 | Verify and document reachable fix-all errors. | Implemented locally; focused validation below |
| 9 | F8 | Separate duplicate edit accounting from bounded planning work. | Implemented locally; focused validation below |
| 10 | F1 | Opt-in conflict deferral in fix-all; preserve the default stop policy and atomic plans. | Implemented locally; focused validation below |

F2 records `.incompleteRun` for an enabled, runnable `unused-suppression` rule
when ordinary analysis or directive preparation prevents it from starting.
`detail` retains `LintCompleteness.rawValue`. Complete runs, disabled rules and
existing prerequisite skips keep their behavior; the new metadata does not
change findings or the run's completeness. Tests cover unsupported syntax,
missing inputs, finding/directive limits, cancellation, complete/disabled paths
and duplicate-skip prevention. The assertions fail against the previous code.
On macOS arm64 / Swift 6.4.2, 31 focused tests in two suites pass; six DocC
archives build with warnings as errors, and the frozen 1.0 API check passes at
1493 source declarations (one additive skip-reason constant). The correction's
full-suite, Linux and remaining acceptance checks are reserved for the combined
WP23b package; the older WP24 receipts remain evidence for their recorded source.

F5 accepts space/tab separation after mapping colons and before scalar/flow
sequence values, preserving scalar types, quoted tabs and original byte ranges.
Tabs do not become leading or compact block-collection indentation. Scalar
indentation follows the enclosing sequence rather than separator width, so
multiple separator tabs do not invalidate a following block scalar. The shared
configuration/metadata parser is covered in both member-retention modes. On
macOS arm64 / Swift 6.4.2, 34 focused import/metadata tests pass, including the
published markdownlint configuration corpus and existing metadata fuzz coverage;
the new assertions fail on the preceding code. The public API is unchanged.

F7 rejects more-indented folded YAML content in configuration as well as
metadata, including lines containing only excess spaces. These constructs
require folding semantics outside the supported subset; rejecting them prevents
silently changing imported values such as regular expressions. Ordinary folded
scalars with default, strip and keep chomping, and literal scalars with deeper
content remain supported. On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(MarkdownlintImportTests|MetadataSchemaTests)'`
passes 38 tests in two suites. Coverage includes both reader modes, mappings and
sequences, LF/CRLF/CR, BOM byte offsets and the public import issue range; the
rejection assertions fail on the preceding code. The public API is unchanged;
combined-package full-suite and Linux checks remain pending.

F6 selects the last duplicate JSON/JSONC value for markdownlint imports, at
every object depth, while retaining the key's original member position. The
replacement carries its own source range and replaces an object wholesale;
duplicate-key issues still identify each later key. Native JSON/JSONC retains
first-value precedence, and YAML behavior is unchanged. On macOS arm64 /
Swift 6.4.2, `swift test --disable-sandbox --filter
'(MarkdownlintImportTests|LintConfigurationTests|MetadataSchemaTests)'` passes
55 tests in three suites. Regression coverage checks rule/default/extends
replacement, nested options, member ordering, assignment and issue ranges,
whole-object replacement and native first-wins behavior for both formats.
The import replacement assertions fail on the preceding code. The public API
is unchanged; combined-package full-suite and Linux checks remain pending.

F3 aligns path-override literals with exact document-key UTF-8 identity and
makes `?` consume one Unicode scalar, with `*` spanning scalars inside one
segment. ASCII separators and wildcard syntax remain recognizable beside
combining marks. Compiled pattern equality/hashing preserves different Unicode
spellings so configurations with different matching behavior remain distinct;
serialized identity comparisons must use UTF-8 bytes. Host guidance in the
handbook and public source comments explains consistent key/resource/link
spelling, and explicit unknown facts or partial inventories when a host cannot
establish that consistency. Near-match hints remain deferred.

On macOS arm64 / Swift 6.4.2, 52 focused tests in four suites pass with
`swift test --disable-sandbox --filter
'(LintConfigurationTests|WorkspaceLintTests|LintSettingsTests|MarkdownlintProfileTests)'`.
Tests cover NFC/NFD and case distinctions, combining marks, emoji, scalar
wildcards, ASCII path boundaries, compiled configuration identity and the
closed-inventory/unknown-fact host contract. New matcher and configuration-set
assertions fail before their corresponding fixes. The broader settings run also
exposed an older assertion equating prerequisite availability with every runtime
skip; it now explicitly checks F2's deferred suppression-audit behavior.
Six DocC archives build with warnings as errors; the frozen 1.0 API check passes
at 1493 source declarations. Full-suite and Linux checks remain reserved for
the combined correction package.

F4a adds `LintWorkspaceIssueCode`, `LintWorkspaceIssue` and
`WorkspaceLintReport.codedIssues`, plus `LintWorkspaceErrorCode` and the error's
`code`/`message`. All 14 existing workspace report explanations and ten host-input
errors now carry stable keys and English/German templates through `LintMessages`.
The legacy report `issues` and error `detail` accesses project the exact English
default text. Document-key arguments retain supplied Unicode spelling. This
includes include-input and generated-region validation errors reached during
analysis; existing diagnostic validation errors keep their own error type.
Rule skip details remain scheduled for F4b.

On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(WorkspaceMessageTests|WorkspaceLintTests|LintMessagesTests|CompletionRuleTests)'`
passes 45 tests in four suites. Five new tests trigger all 24 message cases,
including staged cancellation, limits, partial inventory, ambiguous host facts,
navigation boundaries, includes and generated regions. They check stable codes,
legacy English text, German rendering, placeholder consistency and fallback for
unknown languages/keys or missing arguments. Those tests require the newly added
APIs; they do not compile on the preceding source. A focused rerun of the five
message tests also passes after strengthening the cancellation-text assertions.
Six warning-as-error DocC archives build; the frozen 1.0 API check passes at
1529 source declarations (36 additions since F3). No analysis outcome, limit or
host-validation policy changed. Full-suite and Linux checks remain reserved for
the combined correction package.

F4b adds a nonoptional `LintSkippedRule.message`, preserving `detail` verbatim
as the message's default text. Six reason templates cover prerequisites,
unknown rules and deferred suppression auditing; 126 explicitly keyed
unsupported-input templates cover native and compatibility rule checks.
Dynamic values remain structured arguments. Existing typed metadata issues keep
their message rather than losing its key at the skip boundary. Workspace
failure caches and deferred errors retain the complete message. No rule
selection, finding, skip reason, work limit or completeness policy changes.

On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(LintSkipMessageTests|LintAnalyzerTests|WorkspaceLintTests|CompletionRuleTests|MetadataSchemaTests|LintMessagesTests|MetricStructureTests|MarkdownlintProfileTests)'`
passes 104 tests in eight suites. Seven new tests cover all unsupported-message
templates and reason paths, built-in prerequisite skips, German rendering,
argument preservation, missing-argument/language fallback, representative local
path errors, generated includes, cached workspace failures and typed metadata
propagation. A source comparison against F4a verifies that 112 literal throw
sites and the cached derived-limit text preserve their English spelling, and
that all 126 message codes have source call sites. An argument audit checks all
130 constructor sites against their template placeholders. A focused rerun of
22 analyzer/skip/workspace-message tests passes after adding custom-key fallback
assertions. Six DocC archives build with warnings as errors, and the frozen 1.0
API check passes at 1530 source declarations (one additive message property).
Full-suite and Linux checks remain reserved for the combined correction package.

F9 documents the existing thrown-error contract on all three public fix-all
overloads, the module overview and the handbook. Parser configuration errors,
diagnostic invariants, host-range errors and plan validation errors propagate;
output growth still maps to an incomplete `sourceLimit` result. No new catch or
result policy is introduced. In particular, stale expected bytes fail in
`LintSink.emit`/`SuggestedFix.validate` as `DiagnosticError.staleEdit`, before
the planner. The review's example of a plan-level stale-edit error is not
reachable through that normal path. Source-boundary validation remains later,
so a deliberately faulty rule can reach `LintFixPlanError.invalidBoundary`.
The common runner accepts an internal test catalogue; public overloads continue
to use the built-in catalogue, and candidate reanalysis uses the same catalogue.

On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(LintFixAllTests|LintFixPlannerTests)'`
passes 34 tests in two suites. Three new parameterized/host-validation tests
cover six cases: invalid edit shape, stale bytes, outside-source edits, split
Unicode/CRLF boundaries and invalid generated regions. Context-call counts
confirm faulty edits fail before candidate processing. Existing tests retain
invalid-parser rejection, output-growth results and atomic plan application.
These injected faults do not establish a defect in a built-in rule. Six DocC
archives build with warnings as errors; the frozen 1.0 API check passes at
1530 source declarations, with no public API addition or removal. Full-suite
and Linux checks remain reserved for the combined correction package.

F8 moves duplicate classification ahead of unique edit/byte accounting, after
the existing policy, range and no-op checks. The 100,000-edit/32 MiB allowances
now count unique eligible transactions once per document, including transactions
later excluded by conflicts. A separate preflight bounds all selected edit
inputs at twice those allowances (200,000 edits/64 MiB), including duplicates,
no-ops and policy exclusions with valid fix indices. This preflight precedes
sorting because the comparator can inspect payloads. It polls cancellation and
stops with no processed selections or targets when exhausted; limits still
produce an inapplicable plan. Selection, source, document and collision limits
are unchanged.

On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(LintFixPlannerTests|LintFixAllTests)'`
passes 40 tests in two suites. Six new tests cover duplicate transactions just
above the former count/byte threshold, unchanged unique limits, separate work
caps, policy/duplicate reason precedence, cooperative preflight cancellation
and application of the deduplicated plan. The duplicate/work/cancellation
assertions fail against the previous source (11 issues); the existing planner
fixture and fix-all suites pass. Six DocC archives build with warnings as
errors; the frozen 1.0 API check passes at 1530 source declarations with no
public API changes. Full-suite and Linux checks remain reserved for the combined
correction package after F1.

F1 adds `LintFixAllConflictPolicy` and two overloads requiring an explicit
`conflictPolicy`, preserving all three existing public signatures and their
default conflict stop. Unknown policy values also stop. With
`.deferConflicting`, only a complete initial plan with a nonempty nonconflicting
remainder is re-planned. Every conflicting transaction is excluded wholesale;
the new plan still passes normal completeness, conflict and atomic application
checks. Accepted rounds record the number of deferred transactions in
`LintFixRound.deferredFixes`; terminal conflicts retain the fresh conflicting
plan. Candidate attempts retain the actual replanned remainder in `lastPlan`.
The next accepted snapshot is reanalyzed normally. No planner policy or
direct-plan application semantics change.

On macOS arm64 / Swift 6.4.2,
`swift test --disable-sandbox --filter '(LintFixDeferralTests|LintFixAllTests|LintFixPlannerTests)'`
passes 51 tests in three suites. Eleven new tests cover both public context
variants, default/explicit/unknown stop behavior, conflict-only stops, later
convergence after deferral, conflict chains with indivisible multi-edit fixes,
review/consent requirements, safe-only semantics of the remainder, round and
repeated-state bounds, cancellation, plan/output limits and source-bound context
refresh. With the new API but before the deferral branch, the new suite fails
with 32 assertion issues. Six DocC archives build with warnings as errors; the
frozen 1.0 API check passes at 1538 source declarations (eight additions). A
signature audit also confirms preservation of all three pre-existing fix-all
signatures. Full-suite and Linux checks remain open for combined WP23b
acceptance; implementing all ten corrections does not close that gate.

During combined WP23b acceptance, a further F3 identity gap was reproduced:
`LintPathOverride` still synthesised equality/hash through Swift `String`, so
NFC/NFD overrides and containing layers collapsed in a `Set` despite differing
compiled behavior. Explicit override equality/hash now retain pattern UTF-8
bytes, pattern order, assignments and ranges. The expanded existing F3 test fails
on `d1d3ca8` and covers both input-model sets and compiled configurations.
The first full macOS Debug/Release and Linux Debug passes on `d1d3ca8` predate
this correction; combined acceptance is rerun against the corrected source.
The focused configuration/settings/workspace run passes 45 tests in three
suites, six DocC archives build with warnings as errors, and the frozen 1.0
API check passes at 1540 source declarations.

#### Combined WP23b acceptance — 11 December 2026

**Passed for source `75fde6a` on the following toolchains.** The
[machine-readable receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/review-corrections/acceptance.json)
retains commands, hashes, source identity and redacted compressed logs.

| Platform / check | Executed result |
| --- | --- |
| macOS 27.2.1 arm64, Apple Swift 6.4.2 / Xcode 27.2 | Full Debug and Release: 592 tests each (579 in 58 suites plus 13 spec tests in two suites) |
| CachyOS x86_64, Swift 6.4.3, existing PowerG5 host | Full Debug and Release: the same 592 tests each; all 234 transferred files match the authorized source archive before and after Release |
| Repository tools / probe / Node protocol | 103 SetzerTools tests, eight LintReference probe tests and eight Node tests pass; Node 26.13.1 |
| Reference ledger | 427 entries / 168 native planned IDs remain consistent |
| Documentation / source API | Six warning-as-error DocC archives; frozen 1.0 API guard passes at 1540 source declarations |
| Protected contracts | 652 CommonMark and 672 GFM protected IDs pass; baseline, root manifest, licence/notice and frozen API files are unchanged from `a6b7275`; no external root dependencies or library Foundation imports |

The final four full runs were repeated after the F3 input-model correction;
earlier passes at `d1d3ca8` are not substituted for this source. Linux received
only the approved manifest, Sources, Tests, ledger and licence files, without
Git directories/history or credentials, in a fresh task directory. Existing remote work and
the owner's normal checked-out correction branch were preserved.

This closes WP23b's current macOS/Linux correction acceptance, not the full 1.1
release gate. Minimum Swift 6.2, Linux aarch64, Apple cross-builds/minimum-OS
runtime coverage, an independent exact-version HTTPS client, new seven-program
reference execution and full benchmarks/5 MB timing were not run here. WP24's
older reference receipts keep their original source scope. CI was inspected,
not dispatched; its latest successful run still covers `6d26a13`. WP25 and WP26
remain open. PR #69 subsequently merged as `2404684`; its branch was cleaned up.
The receipt's publication metadata records the earlier acceptance snapshot.
Release publication retains its separate approval boundary.

### WP24 reference execution and compatibility profile (merged)

Owner decisions on 8–10 December 2026 authorize the seven pinned black-box runs
and temporary Node/Rust/Go tooling under `/private/tmp`, with no system install,
VM or container. On 10 December the owner selected an additional compatibility
mode for all 53 markdownlint rules while preserving all 168 native IDs/defaults.

`Tools/LintReference` is a development-only Swift package. The library remains
Foundation-free and has no runtime dependencies. The probe reads our own bounded
JSON fixtures and executes the supplied parser snapshot, context, analysis and
workspace APIs. Original JS adapters execute the seven external programs in
temporary checkouts. Source pins, clean tracked trees, source/harness hashes,
dependency manifests and executable identities are recorded before acceptance.
Timeouts, malformed input, missing host facts and reference exceptions remain
explicit outcomes. HTTP checks use paired loopback receipt witnesses, not the
network destinations of the original documents; original native inputs are
checked separately.

The final seven-reference audit recorded 6,700 observations for all 427 entries
and inventoried 683 published option fields. Native coverage is distinct from
foreign parity. The six non-markdownlint catalogues use explicit native option
profiles; their foreign configuration grammars/defaults are not imported.
Host-input, unsupported-syntax, host-product and excluded entries retain their
recorded boundaries. A name match between option fields proves no equivalence.

The named `markdownlint-0.42.2` profile carries behavior through effective rules,
layer replay, per-path overrides, stable identities, differences and resets.
Canonical native selectors keep native behavior; foreign selectors and the
`.markdownlint` preset select the separate profile. Profile descriptors expose
foreign defaults and typed nullable/constrained headings. Native descriptors,
recommended/consistent presets and the frozen 1.0 API stay unchanged.

`Scripts/compare_markdownlint_profile.mjs` compares every frozen rule and every
published option field: 1,336 observations match findings and normalized
source ranges. Three explicit oracle exceptions are retained (MD027's invalid
range; MD007/MD030 extreme-integer string allocation failures). Input schema
boundaries and native-only options are recorded separately. BOM offsets are
restored and split UTF-16 surrogates expand to whole source scalars. No fixes are
claimed equivalent. Swift regression fixtures require no foreign runtime.

PR #68 merged this implementation and its retained evidence as `7eb9ed6`.
The final [validation record](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-acceptance/validation.json)
binds the executed source to owner commit `27f1277`; the merge does not replace
that historical source identity. macOS arm64 / Swift 6.4.2
and Linux x86_64 / Swift 6.4.3 each pass 543 tests in Debug and Release: 530 Swift
tests in 55 suites plus 13 corpus tests, with all protected IDs preserved. The
source-only Linux archive contained only `Package.swift`, `Sources`, `Tests`,
the ledger and licence files, without Git data or credentials. Its verified
SHA-256 is `c7f61cffe219befc72f0da7499fa983968c00dd36febe6053d289422666ca49c`.
The repository tools pass 103 tests; the dev probe and Node protocol tests pass
8 each. Six DocC archives build with warnings as errors; the frozen 1.0 API check
passes at 1492 declarations across six modules. Review corrections preserve
supplied files, fail explicitly on missing expectations/context, validate
workspace dialect/keys and reference identities, preserve profiles during reset
folding, and keep native code-fact collection linear. No runtime dependency,
foreign implementation or foreign test body was added.

The seven-tool audit retains 19 exceptions: one markdownlint range error, one
remark timeout, nine missing Obsidian paste contexts, four invalid-YAML errors,
and four missing/not-checked HTTP receipts. Those cases are not clean passes.
The six other tools' foreign option/default imports remain explicit native-profile
boundaries. Full seven-tool behavior/formatter/fix parity is not claimed.

The owner also created `v1.1.0-beta.1` at `27f1277` for consumer integration.
[Release run 48570045703](https://github.com/kerker00/GMSetzer/actions/runs/48570045703)
stopped at the stable `vX.Y.Z` tag-format guard before builds/tests; it provides
no validation evidence and published no release. The workflow also requires
main ancestry and matching package version. These release guards and the tag
were left unchanged. Published latest remains 1.0.0. The newer WP25a
minimum-Swift run below validates the corrected implementation
at `305e856`; the older WP24 reference receipts retain their original scope.
WP25b–d Apple/independent-client/performance gates and WP26 publication remain open.

### WP25 staged qualification (in progress)

Keep the remaining work compact and source-scoped:

| Step | Scope | State |
| --- | --- | --- |
| WP25a | Minimum Swift: full Debug/Release library/spec tests and tool tests on the existing macOS/Linux CI matrix; DocC/API with its actual toolchain recorded. | Passed at `305e856`, CI `48781174188`; PR #70 merged as `dc199f5` |
| WP25b | Build the declared Apple targets with available SDKs and deployment floors. Keep build proof separate from minimum-OS runtime/UI proof. | Seven Release variants passed at `2a1ef33`; PR #71 merged as `5d142ff` |
| WP25c | Build an independent consumer from anonymous HTTPS at an exact public revision, outside this workspace and without sibling-checkout dependencies. | Passed locally at public revision `5d142ff`, seven API groups in Debug/Release; PR #72 merged as `bec65bd` |
| WP25d | Freeze full-document inputs and runtime identity; measure recommended/all-rule, workspace and fix costs in their declared scopes. Close the full 5 MB gate without treating a finding-limited pass as complete or widening the ceilings. | WP25d1/d2/d3a/d3b merged; d3c/d3d and d3e1–e5 corrections merged in PR #77 (`2c47a19`). The 35-case release matrix and guarded document/workspace/fix driver merged in PR #80 (`515b576`), with minimum-Swift macOS/Linux qualification passing. The owner approved the unchanged matrix and documented native-prose 5 MB boundary. The first 105-repeat campaign at `5a13620` completed: 20 cases pass, 12 exceed time budgets and three off controls remain unqualified due to rounded-zero export. Overall acceptance fails. |

#### Remaining path to 1.1.0

The owner's final 21 December [release decision](Plans/release-1.1-readiness.md)
ends further optimization and parallel integration for 1.1. Prepare the existing
synchronous implementation with explicit performance exceptions, then final-source
correctness/platform checks and the publication checklist. The original sequence
below remains historical context; its performance/adoption prerequisite is
superseded, not recorded as passed.

Plan prepared on 11 December 2026 after PR #76 merged as `1e40457`.
The 168 native rules and separate 53-rule markdownlint compatibility profile
are implemented. This plan closes remaining qualification and publication work;
it does not reopen completed rule packets or infer release acceptance from merges.
The original plan did not establish execution evidence; the statuses below
reflect the latest verified merge and qualification state.

Work in this order, with one bounded change per preparation packet. Keep its
branch active in the normal checkout until the owner merges it. Each packet
records its source identity, actual checks, remaining limits and next action in
this handbook. Keep active contracts in Git and full raw execution evidence in
ignored `.artifacts/` or the explicit external archive.

| Order / packet | Concrete work | Completion criterion |
| --- | --- | --- |
| 1 — WP25d3c workspace inputs | Independently generate and freeze deterministic 1,000/10,000-document workspaces with declared sizes, links/fragments, metadata, generated-region facts and complete supplied context. Separate caller loading from graph/fact construction and analysis. Add preflight/list-only driver validation and define peak-RSS collection. | Merged in PR #77 (`2c47a19`): both sizes complete; frozen hashes, configuration, graph, findings and phase/RSS boundaries. Both declared workspace scopes pass time/RSS budgets in the approved 15 December campaign below. |
| 2 — WP25d3d fix inputs | Freeze advisory fix-plan and fix-all workloads separately. Include multi-file plans, conflicts/stale inputs and bounded convergence. Define setup, parsing/reparsing, planning, application and repeated-analysis costs explicitly. | Merged in PR #77 (`2c47a19`): 16 workload/control cases and eight separate benchmark registrations, frozen plan/output/history hashes and phase boundaries. All eight positive measured scopes pass in the approved 15 December campaign below. |
| 3 — WP25d3e coverage decision | Review the entire proposed matrix: recommended, native defaults, markdownlint compatibility, workspace, fixes and composed services. Review the narrow code-heavy candidate separately. Resolve the prose-heavy finding-limit and footnote-projection gaps: implement required corrections in separate small PRs, or obtain an explicit owner decision on precisely documented release boundaries compatible with the mandatory gates. | Scoped review and separate corrections are merged through PR #77; executable missing scopes merged in PR #80. On 15 December the owner approved the documented native-prose 5 MB bound for this matrix; it remains a known incomplete control, not a passed full-input gate. No input replacement or higher allowance was adopted. |
| 4 — WP25d4a measurement readiness | Assemble the exact case list and budgets, repeat counts, host/toolchain, time/memory metrics and failure criteria. Build/list the final committed drivers; validate new Tools code with minimum Swift 6.2 and Linux using existing authorized CI/hosts. Obtain additional transfer consent if Tools must be sent to PowerG5. | Completed for `5a13620`: clean committed source, frozen contracts, passing preflights and minimum-Swift macOS/Linux tool checks; owner explicitly approved the unchanged 35-case matrix and campaign. Prior source-transfer consent still does not cover Tools. |
| 5 — WP25d4b measured acceptance | Run the approved matrix without competing own workloads. Preserve source/binary/input hashes, environment, raw samples, completeness, memory and failures. Check recommended additional-analysis goals of 5/50/250 ms and the separate composed-service goals of 10/200/1000 ms at nominal 100 KB/1 MB/5 MB. Record native/workspace/fix budgets explicitly before measurement. | Evidence-backed pass/fail per applicable gate. A partial result, list-only receipt or rounded zero is not a pass. If a target fails, isolate an optimization PR and rerun affected frozen cases; never rewrite inputs or ceilings to manufacture a pass. |
| 6 — WP26a release preparation | Once WP25 is accepted, prepare final `1.1.0` runtime identity, `Docs/Releases/1.1.0.md`, consumer examples, limitations, notices and documentation/API checks. Reconcile all L11-G01–G08 gates with exact evidence. | Owner-reviewed preparation PR is merged; no unexplained mandatory gate remains open. Published version is still 1.0.0 until publication. |
| 7 — WP26b final-source qualification | Manually run CI against the exact merged release source: Debug/Release, minimum Swift/macOS/Linux, protected specification IDs, tool tests, six DocC archives and additive API checks. Reconcile earlier Apple-build and independent-client evidence against any subsequent runtime changes; repeat affected checks. | All required jobs pass for the release source. Older receipts retain their original scope; a changed runtime requires renewed relevant evidence. Owner approves the exact commit/version before tagging. |
| 8 — WP26c tag and draft verification | Create the separately authorized immutable annotated `v1.1.0` tag. Check the release workflow and draft, an anonymous public-HTTPS exact-version SwiftPM client, both automatic source archives, notes, flags and absence of uploaded binaries. | Tagged checks and exact-version consumer pass; draft and source archives correspond to the approved commit. Preserve existing tags, including the owner's beta tag. A public tag already makes the version resolvable. |
| 9 — WP26d publication | Obtain explicit publication approval, publish the verified draft and record its immutable identity and evidence. Check existing Swift Package Index state; request separate approval only if an external submission is needed. | Public 1.1.0 release and accurate README/handbook links. Record Index results as verified or pending; do not infer them from local builds. |

The next agreed architecture experiment (owner, 18 December 2026) is the
[parallel lint analysis plan and session handoff](Plans/parallel-lint-analysis.md):
immutable shared facts, isolated workers, deterministic results and measured
1/2/4-worker execution. It records PR #89's successful exact-head CI, dedicated
Linux evidence, rejected approaches and the remaining release constraints.
An internal parallel pilot has focused qualification and measurements on
`perf/parallel-lint-prototype`; it is compiled only with the explicit
`GMSETZER_LINT_PROTOTYPE` development flag. The public synchronous path remains
serial. The [ownership audit](Plans/parallel-lint-design.md) records dependency,
callback, cancellation, buffering and API decisions. The pilot decision is to
retain the ownership proof and rework coverage before production integration: it
does not establish a material whole-service gain. PR #89 merged on 18 December
as `68b2109`; the merge retains the runtime/build inputs of the verified serial
checkpoint below and all five successful CI jobs at `3fd7bbc`. The local handoff
and P0 documentation commits have been carried forward explicitly.

P0 baseline recheck on 18 December at local `68b0683` (runtime `a805d3c`):
290 transferred source/build-input files match before and after fresh Release
builds on PowerG5 (CachyOS x86_64, Swift 6.4.3, four-core i5-6600K). All 18
focused samples match their frozen inventories. Three-process median p50s are
377.225 ms for native prose analysis and 582.484 ms composed at 1 MB; the
100 KB counterparts are 35.455 / 53.740 ms. Compatibility analysis at 1 MB is
106.168 ms and native code composed at 100 KB is 12.206 ms. Largest observed
process/descendant high water is 181.48 MiB, collected by a fresh Python RSS
wrapper. This establishes a serial diagnostic checkpoint, not a parallel gain
or M2 release acceptance. The plan records the full protocol, per-case RSS and
pending merge/comparator gates; raw evidence stays in ignored
`.artifacts/parallel-lint/p0/`. No runtime changes or new test-suite execution
are part of this checkpoint.

The pilot at `a464319` (development inventory-export fix `152ef14`) passes 654
library/spec tests in Debug and Release on macOS ARM / Swift 6.4.2 and native
Linux x86_64 / Swift 6.4.3, plus 13 focused Release tests on each host. macOS
also passes 34 normal development-tool Release tests, eight ThreadSanitizer
concurrency tests without reported races, six DocC archives and the unchanged
1,545-declaration API check. Thirty complete report comparisons against the
original serial source match byte-for-byte; all 108 paired measurement processes
match their frozen inventories. One failed initial export is archived separately.

On dedicated PowerG5, Phase A's 1 MB native prose old-serial / prepared-one-worker
medians are 376.701 / 377.750 ms analysis and 579.863 / 580.387 ms composed.
Phase B's 1/2/4-worker medians are 378.536 / 367.526 / 365.691 ms analysis and
582.484 / 573.571 / 570.425 ms composed. The observed four-worker deltas are
about 3.4% / 2.1%, while a compatibility control without eligible kernels also
moves about 2.4%; do not assign a precise causal speedup to the whole delta.
The separate worker-phase probe falls from about 38 to 27 ms, but gross
allocation traffic stays essentially unchanged. Largest sampled process/
descendant RSS is 184.27 MiB; comparator exports run in separate processes.
The [detailed pilot decision](Plans/parallel-lint-analysis.md#pilot-measurements-and-decision--18-december-2026)
records all cases, phases, flags, memory scope and limitations. Raw evidence
stays under ignored `.artifacts/parallel-lint/`. These are internal async
experiments, not synchronous-API or M2 release acceptance. Minimum Swift 6.2 and
production integration remain open; no production PR is proposed for this small
effect.

The follow-up `35d84b7` repairs a prerequisite bypass for declared foreign
metric grammars in the internal direct-kernel path. It selects the serial oracle
before preparation. All 14 focused Release tests pass on macOS/Linux, including
72 grammar/limit/worker combinations; nine macOS ThreadSanitizer tests pass with
no reported race. Twenty-four corrected-source reports match the original serial
reports for all six diagnostic cases. A separate 36-process primary/control
comparison succeeds with unchanged inventories and verified source/products/pins.
Corrected old-serial / four-worker medians are 376.701 / 365.953 ms analysis and
583.533 / 569.901 ms composed at 1 MB (about 2.9% / 2.3% observed changes).
Largest sampled process/descendant RSS is 184.78 MiB. The
[guard follow-up](Plans/parallel-lint-analysis.md#grammar-guard-follow-up--18-december-2026)
keeps its flags, evidence scope and limitations separate from the initial data;
raw evidence is in ignored `.artifacts/parallel-lint/guard/`. The decision remains
to keep the ownership proof and rework coverage, not propose a production PR.
Scheduling eligibility must preserve all original guards before fact preparation.
Minimum Swift 6.2, broad qualification, public integration and M2 acceptance
remain open.

The [broad window/streaming experiment](Plans/parallel-lint-analysis.md#broad-windowstreaming-checkpoint--18-december-2026)
now expands native RecommendedRule coverage with immutable common fact snapshots,
private caches and bounded resumable pages for high-volume break/flavor rules.
Its callback, metadata and workspace exclusions remain explicit; the public
synchronous API and frozen configuration are unchanged. On macOS ARM / Swift
6.4.2, 17 focused Release tests and 12 ThreadSanitizer tests pass; the flag-off
Debug/Release suites each retain all 654 library/spec tests and protected example
IDs. Linux passes the 17 focused Release tests and 24 full-output comparisons
against the old serial reports. Six DocC archives and the 1,545-declaration API
check pass. The first broad packet, `46faef7`, has 45 successful focused samples: 1-MB native
analysis falls from 378.012 to 330.826 ms and composed from 580.387 to 532.677 ms
with four workers. One-worker overhead is about 4.5% / 2.9%; largest observed
process/descendant RSS rises to 360.59 MiB (old composed control 178.46 MiB).
That is about 12.5% / 8.2% less observed wall time, still above both 200-ms native
targets. The follow-up's hard-clamped 16-job windows retain four workers and pass the
same 17 tests on both hosts, 12 macOS ThreadSanitizer tests and 24 original-output
comparisons. Its separate 36-process comparison gives old/four-worker medians
376.963 / 322.437 ms analysis and 580.387 / 521.142 ms composed: about 14.5% /
10.2% less observed wall time. One-worker overhead remains 4.1% / 2.8%; peak
sampled process/descendant RSS is 346.30 MiB versus old composed 180.84 MiB.
All source/product/pin/inventory checks pass. The checkpoint retains exact
source/archive identities, raw locations, controls and memory/phase limitations.
A subsequent prototype-only correction adds admission for oversized terminal
messages, with a large missing-lexicon regression: all 18 focused tests pass on
macOS/Linux and 13 macOS ThreadSanitizer tests pass without a reported race.
Separate source/test receipts preserve the measured products; the timing values
above retain their pre-correction source scope.
Keep the mechanism experimental and rework before public integration; the
200-ms native targets, near-twofold ambition and release acceptance remain open.

The [P4 parser-phase packet](Plans/parser-phases.md) now identifies a different
bottleneck: at 1 MB, ordinary parsing is about 192 ms, the inline kernel only six
ms, and pre-/post-inline transforms about 126 ms. Twenty-two focused Release
tests pass on macOS, including complete snapshots for all 652/672 specification
inputs and callback-order checks. The first 36-process diagnostic separates
profiling from full-output export and records allocator/overhead limitations.
A build-flagged unchanged-snapshot experiment targets repeated transform checks
and an unchanged footnote rebuild; callbacks still run and changed results retain
all original guards. The packet records its separate source and qualification.

The completed intermediate snapshot packet has 48 focused BenchmarkTool
processes: 1-MB composed serial/four-worker medians fall from 582.484 / 525.074
to 511.181 / 453.509 ms. The full four-transform source passes 655 Debug/Release
tests on macOS/Linux, 23 focused tests and 18 macOS TSan tests; final default
DocC/API checks pass. Its old final `/tmp` output was lost at the host reboot.
The exact archived sources were rebuilt in a persistent directory on the same
PowerG5 host; the new 51-process comparison and all source/product/pin/inventory/
full-output checks are now recovered and pass. It is a distinct source/run scope.

The final 1-MB composed serial service is **473.694 ms versus 582.484 ms**
baseline (about 18.7% less observed wall time); with the existing analysis workers,
**416.285 versus 525.861 ms** (about 20.8%). Combined relative to baseline serial,
the observed reduction is about 28.5%. Analysis-only control stays about 377 ms
serial / 322 ms with workers; the snapshot layout shows no material serial
analysis regression here. The five-case table, compatibility variation and
allocator/phase limitations are in the parser packet. Serial composed allocation
traffic falls from about 480 to 429 MB; final four-worker peak process/descendant
high water is 355.05 MiB, versus baseline four-worker 342.64 MiB. All 168 rules,
syntax details, exact outputs and numeric targets remain unchanged.

**Decision:** retain the unchanged-snapshot lifecycle as the integration candidate;
do not build parser workers for the measured six-ms kernel. It remains behind an
internal flag with public defaults unchanged. The subsequent
[analysis-phase packet](Plans/analysis-phases.md) completes the attribution of
fact preparation, rule execution and ordered validation/commit/report assembly.
Its 36 native processes (180 samples) have six complete original-report matches.
At 1 MB with four workers, inclusive intervals are about 34 ms for broad fact
preparation, 40 ms for metrics, 24 ms for workspace duplicates, 157 ms for the
18 broad windows and 10 ms for final assembly. These nested intervals must not
be added. Final report validation is about 0.3 ms; removing safety checks or
changing a sort cannot close the remaining target gap.

Recorder-off/on diagnostic totals are 305 / 325 ms with four workers (about
6.5% observer overhead), versus 354 / 366 ms serial. These system-allocator,
testing-enabled diagnostic processes do not supersede the earlier 377 / 322-ms
BenchmarkTool analysis results or establish another runtime improvement.
`GMSETZER_ANALYSIS_PROBE` is absent from normal builds. The follow-up
`GMSETZER_TEXT_FACTS_PROTOTYPE` now prepares three independent fact families
with private cache owners under the existing global worker cap and constructs
duplicate keys without split/join intermediates. An ineffective completed-metric
lookup was removed: duplicate checking runs before full metrics in this profile.
Projection-cache capacity, rule order, budgets and public serial behavior remain
unchanged. A shared decoded-projection pipeline is still unimplemented.

Its separately archived final source (`e8467c1d`, based on `d3c47f0`) has 42
native BenchmarkTool processes over five frozen cases and 14 original full-report
matches. With four workers, 1-MB analysis falls from **321.913 to 299.106 ms**
(about 7.1% less wall time), composed service from **418.120 to 394.002 ms**
(5.8%), and 100-KB prose composition from **40.731 to 38.535 ms** (5.4%). The
additional code control is **9.716 to 9.331 ms**, with unchanged exact reports;
its experimental host scope does not establish a public/M2 10-ms gate pass.
Serial analysis and compatibility controls show only small variation; one
worker remains slower than serial. No analysis-probe flag is in these binaries.
Four-worker 1-MB composed peak high water is 342.86 MiB versus baseline
339.77 MiB; the measured memory ceilings remain satisfied, without a general
retention or release verdict. Keep this stage experimental. The 200-ms targets,
minimum Swift/OS, M2, concurrent-request latency and full 35-case verdict remain
open; parallelizing the measured metric constructor alone is insufficient.
The diagnostic source passes 655 macOS Release library/spec tests; its corrected
trace passes 25 focused native Linux Release tests, six repeated full original
report comparisons and 15 macOS TSan tests. The flag-off probe build/smoke, 116
`SetzerTools` tests, six DocC archives and 1,545-declaration frozen API check pass.
The packet records exact archives, observer overhead and qualification limits.
The final text-facts source separately passes 25 focused Linux Release tests,
655 macOS Release library/spec tests and 15 macOS TSan tests. Two additional
isolated TSan tests exercise one/two/four-worker admission without other suites
occupying the global cap. Normal flag-off Debug tests (654), 116 repository-tool
tests, six DocC archives and the API check pass for the initial packet; removal
of the guarded lookup does not affect those flag-off paths. Full source, product,
pin, frozen inventory and preserved-driver checks pass for the final native run.
The next text-only duplicate-projector experiment is implemented behind
`GMSETZER_TEXT_PROJECTION_PROTOTYPE`. It keeps the original cache-warming path
and skips full scalar-unit storage only on misses after the 4,096-entry cap.
It preserves the original mapping checks, deferred provenance rejection, budgets
and cancellation calls; the old projector remains the independent oracle.
The [analysis packet](Plans/analysis-phases.md) records the exact source, local
qualification and prepared comparison. Local checks pass: six new and 25 existing
focused Release tests, six new and 15 existing TSan tests, 655 flagged Release and
654 normal Debug library/spec tests, 116 repository-tool tests, six DocC archives
and the unchanged 1,545-declaration API. Its completed PowerG5 comparison now has
31 Linux Release tests, 20 original full-report matches, 42 measurement processes
and passing final source/product/pin/driver checks at exact `0e43d44`.
Four-worker 1-MB analysis is **295.961 versus 298.844 ms**, composition **391.643
versus 393.740 ms**: only about 1.0% / 0.5% less observed wall time, with small
variation in unchanged controls. This does not materially close the time gap.
Allocation traffic falls from about **328 to 290 MB** for analysis (11.6%) and
**445 to 407 MB** for composition (8.5%), consistently across the three process
repetitions. Peak RAM is mixed: composed high water falls from 378.12 to 337.16
MiB, while one-worker analysis rises from 277.18 to 324.62 MiB. Keep the path
experimental as an allocation candidate; do not claim a general retention gain,
material latency improvement or release acceptance. Further time work must
target metric derivation and rule execution rather than allocation traffic alone.
The subsequent `GMSETZER_METRIC_FACTS_PROTOTYPE` pipelines parent-owned ordered
projection/cache/quota work with pure lexical derivation in at most three
workers. It requires at least 1,024 roots, caps batches at 256, preserves original
poll/failure order and joins workers before publishing facts or releasing the
global budget. Small inputs, one worker and denied admission use the original
constructor; public synchronous behavior remains unchanged.
Its 315-file source archive (`68da8294`) passes 37 focused Release tests on both
macOS ARM / Swift 6.4.2 and native Linux x86_64 / Swift 6.4.3, 27 macOS TSan tests,
655 flagged Release and 654 normal Debug library/spec tests, 116 repository-tool
tests, six DocC archives and the frozen API check. The separate 42-process native
comparison has 20 full original-report matches and passing source/product/pin/
driver/inventory checks. Relative to remeasured `0e43d44` products, four-worker
1-MB analysis is **286.261 versus 295.698 ms**, composed service **381.420 versus
394.527 ms** (about 3.2% / 3.3% less observed time). Control variation includes
a 2.2% compatibility improvement, so these service differences are not an
isolated constructor speedup. Composed peak RSS rises from 343.63 to 351.42 MiB,
and gross allocation traffic rises about 5 MB per 1-MB operation; measured memory
ceilings remain satisfied. Retain the stage as a modest experimental candidate,
with no standalone latency PR or target-acceptance claim. The
[analysis packet](Plans/analysis-phases.md#bounded-metric-derivation--20-december-2026)
records bounds, controls and remaining gaps. Next attribute the broad-rule/window
critical path; the 200-ms targets, minimum Swift/OS, quiet M2, concurrent requests
and full 35-case verdict remain open.
The next `GMSETZER_RULE_SCHEDULING_PROTOTYPE` replaces fixed strided job
assignment with a shared ascending queue inside the same sixteen-job windows.
It keeps four globally bounded workers, private caches, ordered page consumption
and existing admission/overflow/cancellation behavior; strided scheduling remains
selectable. The 316-file source archive (`5986f358`) passes 39 focused Release
tests on macOS/Linux, 29 macOS TSan tests, 655 flagged Release and 654 normal
Debug library/spec tests, 116 repository-tool tests, six DocC archives and the
frozen API check. Its 42-process native comparison against remeasured `95304e8`
has 20 full original-report matches and passing source/product/pin/driver/
inventory checks. Four-worker 1-MB analysis is **271.057 versus 286.786 ms**,
composition **368.050 versus 383.779 ms** (about 5.5% / 4.1% less observed time),
with separated baseline/candidate P50 ranges across all three repetitions.
Serial and compatibility controls vary upward by about 0.6% / 0.7%.
Gross allocations remain effectively unchanged, while composed peak RSS rises
from **353.39 to 380.21 MiB**. Measured memory ceilings still pass. Keep the
queue experimental on the ongoing integration branch; no public default or
release verdict changes. The
[scheduling packet](Plans/analysis-phases.md#shared-rule-scheduling-experiment--20-december-2026)
records exact scopes, memory tradeoffs and qualification gaps. Next target the
work within expensive rules rather than further increasing scheduling breadth.
The subsequent `GMSETZER_PREPARED_MESSAGES_PROTOTYPE` prepares invariant
finding/correction/review messages once per streamed rule job. Parameterized
arguments and overrides remain exact; source edits, diagnostics, validation,
cancellation and full logical payload charging still occur per finding. The
original emitter, public synchronous path and prototype disable option remain.
Its 318-file archive (`59d6eb04`) passes 43 focused macOS/Linux Release tests,
33 macOS TSan tests, 655 flagged Release and 654 normal Debug library/spec tests,
116 repository-tool tests, six DocC archives and the frozen API check. The
42-process native comparison against remeasured `dfeb7db` has 20 original full
report matches and passing source/product/pin/driver/inventory checks.
Four-worker 1-MB analysis is **257.425 versus 271.581 ms**, composition **353.894
versus 368.050 ms** (about 5.2% / 3.8% less observed time). Gross allocation traffic
falls about 7 MB per operation and native peak RSS is slightly lower, with all
measured memory ceilings satisfied. However, inactive serial/compatibility
controls also change allocation counts, and compatibility median time rises
about 1.9%. This is a whole-candidate gain; a same-binary enabled/disabled
measurement must isolate the contribution of message sharing before integration.
Retain it experimentally. The
[message packet](Plans/analysis-phases.md#prepared-stream-messages-experiment--20-december-2026)
records exact scopes and remaining gates. Next complete that attribution check,
then target word repetition; the 200-ms targets and release verdict remain open.
The subsequent tools-only same-binary comparison now confirms the message-switch
benefit: four-worker 1-MB analysis is **258.081 versus 271.057 ms**, composition
**354.157 versus 367.002 ms** (about 4.8% / 3.5% less observed time). One executable
and interposer serve both settings, with verified per-process control receipts.
The strict `GMSETZER_PROTOTYPE_PREPARED_MESSAGES=0|1` input is read before timed
operations; no runtime library source, manifest, frozen input or budget changes.
The 319-file archive (`4e35aff5`) passes 47 native Release tests, 45 original
full-report matches and 48 alternating measurement processes, now including two
workers. Local tool tests pass four each in flagged Release/Debug and three in
normal Debug, plus 116 repository-tool tests, six DocC archives and the API check.
The unchanged library reuses `168dd8b`'s qualification. Serial/compatibility
allocation controls agree exactly at reported precision; active four-worker
operations save about 4 MB and 44–45 thousand requests. This confirms part of
the earlier allocation change, not all cross-binary differences. Peak RAM remains
mixed and within measured ceilings. Retain the mechanism experimentally and
next target word repetition. The
[ablation packet](Plans/analysis-phases.md#same-binary-message-ablation--20-december-2026)
records exact controls, results and remaining M2/minimum-Swift/release gates.
The next `GMSETZER_WORD_REPETITION_PROTOTYPE` reuses paragraph-generation
counters for at most 256 interned scalar word IDs, retaining the original raw
spelling/scalar cache bounds and a scalar-key fallback. Late interning transfers
prior counts/first ranges; minimum length, ignore semantics, budget polls,
finding prefixes and original messages remain exact. The original kernel stays
selectable. The 321-file source archive (`c1089f33`) passes 52 focused Release
tests on macOS/Linux, 38 macOS TSan tests, 655 flagged Release and 654 normal
Debug library/spec tests, three flag-off tool control tests, 116 repository-tool
tests, six DocC archives and the frozen API check. The same-binary comparison
has 45 full original-report matches and 48 measured processes with verified
controls and source/product/pin/driver/inventory identities. With messages fixed
on, four-worker 1-MB analysis is **242.745 versus 257.294 ms**, composition
**337.904 versus 353.894 ms** (about 5.7% / 4.5% less observed time). Gross
allocations fall about 9 MB and 32 thousand requests per operation. Composed
peak RSS rises **357.83 to 374.36 MiB**; all measured memory ceilings still pass.
Keep the kernel experimental. The
[word packet](Plans/analysis-phases.md#bounded-word-repetition-counters--20-december-2026)
records bounds, controls and open gates. Refresh current-source phase attribution
next; the 200-ms targets and release acceptance remain open.
The current-source phase refresh is now complete. It fixes missing parallel
metric timing, identifies individual windows/membership and measures producer/
channel spans; `AnalysisPhaseProbe` now covers the full composed scope while
retaining old calls. The 321-input archive (`5f9e1fbe`) passes 56 focused
macOS/Linux Release tests, 42 macOS TSan tests, 655 flagged Release and 654 normal
Debug library/spec tests, three normal tool control tests, CLI smoke checks,
116 repository-tool tests, six DocC archives and the API check. The native job
has 96 diagnostic processes/480 samples, 17 original report and eight document
hash matches, with source/product/pin/driver identities preserved. These
system-allocator until-return diagnostics do not replace the pinned service
measurements. Four-worker 1-MB recorder overhead is about 4.6% for analysis and
5.2% for composition. Current inclusive intervals are about 23 ms metrics,
18 ms duplicates, 116 ms broad windows and 0.24 ms final report validation;
they overlap and must not be added. Parsing remains about 86 ms in composition,
with indices/outline about 3 ms combined. The
[refresh packet](Plans/analysis-phases.md#current-source-phase-refresh--20-december-2026)
records scope, observer cost, window membership and channel waits. That checkpoint
selects an explicit allowlist of six pure `CompletionRule` heading checks in the
existing bounded pool; their serial envelopes sum to about 17 ms, which is not
predicted savings. Generated/project/custom/callback checks remain serial and
all worker/window/page/error/cancellation limits stay fixed. No runtime gain,
public integration/default change or release verdict is established by profiling.
The following completion-heading packet now admits exactly those six audited
native document-scope checks to the same pool, with unexpected related workspace
state forcing an uncommitted serial retry. Its 323-input source archive
(`d8707770`) passes 59 focused macOS/Linux Release tests, four additional macOS
recorder/parallel-caller tests and 49 macOS TSan tests; macOS library/spec runs
pass 655 flagged Release / 654 normal Debug, normal tool controls three,
repository tools 116, six DocC catalogs and the frozen API check. Forty-five
full reports retain original hashes. A three-way, 72-process native comparison
uses unchanged frozen cases and the same new binary with the switch off/on,
plus the preserved word-packet binary. Four-worker 1-MB analysis is **235.536 ms**
and composition **330.564 ms**, against previous-binary **243.401 / 339.476 ms**:
about **3.2% / 2.6% less net time**. The larger same-binary switch effect
(6.5% / 4.8%) includes overhead introduced by the representation change: the
disabled control is about 8.4 / 7.6 ms slower than the previous binary. Gross
allocation traffic rises about 9 MB / 120 thousand requests per operation, and
the one-worker native route regresses about 2.8%; peak RSS is mixed but all
measured ceilings pass. Retain the allowlist experimentally and next isolate
typed dispatch/parent-page bookkeeping before attributing the full switch gain.
The [heading packet](Plans/analysis-phases.md#bounded-completion-heading-workers--20-december-2026)
records all controls, sources, memory and qualification limits. Public defaults,
the 200-ms targets and release acceptance remain open.
A PowerG5-only follow-up isolates the repeated three-ID array in the per-item
stream eligibility getter. A discarded typed parent-page trial did not remove
the allocation increase. The retained one-file source (`79aea35c`, 323 inputs)
uses the same three equality checks in the same order without constructing the
array; all other paths and bounds stay unchanged. A 96-process native comparison
uses old/new heading binaries each with headings off/on. With headings on,
four-worker 1-MB analysis is **230.031 versus 235.405 ms**, composition **326.894
versus 331.350 ms** (about 2.3% / 1.3% less time). Gross allocation traffic falls
about 9 MB / 119–120 thousand requests per operation, with all measured RSS
ceilings passing; peak memory is mixed. The
[stream eligibility packet](Plans/analysis-phases.md#stream-eligibility-allocation-experiment--20-december-2026)
records raw evidence and the initial rejection. Linux qualification passes
63 focused Release and 24 focused Debug tests, 655 flagged Release / 654 normal
Debug library/spec tests, three normal tool controls and 45 full-report hash
matches, with source/product/pin/driver identities preserved. Fresh macOS,
TSan, DocC/API runs are deferred under the owner's PowerG5-only request; DocC is
not on that host's path. Next refresh focused four-worker phase attribution on
the retained source. Public defaults, both 200-ms targets and release acceptance
remain open.
The focused attribution refresh on retained `d4abb301` completes on PowerG5:
four recorder tests, 12 diagnostic processes/60 samples, two original reports
and one full document hash match. It uses the system allocator and until-return
scope, with observer overhead about 7.4% analysis / 4.9% composed; it does not
replace service timings or prove another runtime gain. Current broad windows
remain about 123 ms across 136 jobs/15 windows/249 paired pages; metrics are
23–26 ms, duplicate preparation 17 ms and composed parsing about 86.6 ms.
Receive/commit spans overlap computation and are not established scheduling
cost. Next isolate stream emission and parent commit, retaining all bounds.
A user-authorized, fully local Aider/Ollama/Qwen3-8B experiment is installed on
PowerG5, with a loopback-only model API, bounded read-only tasks and model teardown
before performance tests. Short GPU smoke tests yield about 16 output tokens/s;
generic and ownership-review suggestions from Qwen3-8B and Qwen2.5-Coder-7B
are rejected, including a Qwen3 thinking-mode repeat. A separate native Swift
probe confirms the ownership issue. No suggested runtime edit is accepted;
the tested small models are not qualified for independent Swift optimization.
The [focused profile/local assistant packet](Plans/analysis-phases.md#focused-current-source-profile-and-local-assistant--20-december-2026)
records diagnostic scope, model configuration, evidence and qualification limits.
The owner subsequently discontinued the local AI experiment on 20 December.
The expanded local-budget queue was stopped, its model server/processes were
terminated and no model-proposed runtime change was applied. Installed tools
and trial evidence are retained, but further local-model work is paused until
the owner requests it again. Continue assistant-led optimization and use
PowerG5 for builds/tests under the existing Mac-resource reservation.
The next PowerG5 diagnostic (`9850f5bd`, 323 source inputs) separately records
the existing per-page translation check: median per-sample summed inclusive
time is about **2.4 ms**, outside the roughly 19–20 ms ordered-commit interval.
Finding validation and suppression each account for less than 1 ms; these
overlapping, instrumented intervals do not justify weakening safeguards.
Twenty-four focused Release tests, 654 normal Debug library/spec tests and
12 diagnostic processes/60 samples pass, preserving two full reports and one
composed document against original hashes. The timer disappears without the
recorder flag. See the [parent-page attribution packet](Plans/analysis-phases.md#parent-page-cost-attribution--20-december-2026).
The next runtime trial (`dd20fcb5`, 323 inputs) resolves each audited concrete
stream kernel once per producer, outside the node loop. Its 48-process native
comparison against preserved `d4abb301` products observes four-worker 1-MB
analysis **225.968 versus 230.949 ms**, composition **321.913 versus 325.583 ms**
(about 2.2% / 1.1% less time). The unchanged serial control improves 0.8%, so
the whole cross-binary difference is not established dispatch-only savings.
Gross 1-MB allocation traffic is effectively unchanged; RSS is mixed and all
measured ceilings pass. The [concrete-stream packet](Plans/analysis-phases.md#concrete-per-stream-kernels--20-december-2026)
records controls and memory details. Linux qualification passes 63 focused
Release / 17 focused Debug tests, 655 flagged Release / 654 normal Debug
library/spec tests, three normal tool controls and 45 full original report hashes.
Source/pin/driver/product identities and all 495 archived file hashes verify.
Retain the representation
experimentally; next separate stream traversal from diagnostic/fix construction
using lower-overhead attribution. Both 200-ms targets and full release
acceptance remain open; fresh macOS/TSan/DocC/API checks remain deferred.
The follow-up batched stream diagnostic (`c7d7eef0`, 323 inputs) reduces observed
recorder overhead from 6.9% to 1.5% analysis and 5.5% to 1.0% composed, using
18 native processes/90 samples. These system-allocator until-return diagnostics
do not replace service timings. Local scalar counters flush once per stream;
no per-node clock or shared per-finding recorder lock is added. Line-continuation
and flavor emission, excluding sink admission, account for about **7.1 / 6.0 ms**;
active work outside emission is about 2.6 / 2.8 ms and includes argument/page/probe
work. This favors investigating message/finding construction. Next test bounded
job-local preparation of repeated flavor feature/target messages, preserving the
original renderer, arguments, overrides and quotas; savings are not established.
Qualification passes 29 focused Linux Release / five Debug tests, 654 normal
Debug library/spec tests, four original reports and two composed documents.
Source/pin/driver/product identities and 91 archived file hashes verify. See the
[batched stream packet](Plans/analysis-phases.md#batched-stream-cost-attribution--20-december-2026)
for nested intervals, the corrected pre-timing reference-schema error and remaining
platform/release gates. Both 200-ms targets remain open.
The bounded flavor-message candidate (`92dc4c27`, 323 inputs) now prepares at
most nine feature/target variants per native stream, using the original renderer
and existing prepared-message switch. Unknown/extra/typed/mismatched arguments
fall back; overrides, localization and logical charges remain intact. In 48
paired native processes against preserved `d54c57e` service products, four-worker
1-MB analysis is **219.677 versus 225.837 ms**, composed **315.884 versus 321.651
ms** (2.7% / 1.8% less observed time). The serial-control medians agree; the
initial compatibility median regresses 1.6%; six separate confirming processes
give 104.071 / 106.299 ms (about 2.1% slower), with varying individual pairs.
Gross native 1-MB traffic falls about 1 MB / 10 thousand requests, RSS is mixed
and measured ceilings pass. Six separate diagnostic processes/30 samples reduce
flavor emission excluding sink admission from about 6.0 to 1.3 ms, with identical
attempt/page counts; that interval is not an additive service gain. See the
[flavor-message packet](Plans/analysis-phases.md#bounded-flavor-message-preparation--20-december-2026)
for the controls, follow-up, qualification and remaining acceptance gates.
Linux checks pass 65 focused Release / 18 focused Debug, 655 flagged Release /
654 normal Debug library/spec tests and three normal tool controls. Forty-five
service plus two diagnostic reports and one composed document retain original
hashes; all 549 archived file hashes and final identities verify. Retain the
cache experimentally for the native gain; the inactive compatibility cost blocks
general performance acceptance and needs isolation before integration. A compact
immutable payload is the next bounded representation hypothesis. Both 200-ms
targets remain open (about 19.7 / 115.9 ms over); fresh macOS/TSan/DocC/API and
the full exact-source release campaign remain deferred or open.
A compact-payload **source-only draft** was prepared on 21 December, based on
`f37627f`, replacing inline target/dictionary fields with an optional immutable
reference. At that checkpoint the owner excluded PowerG5 access and builds/tests;
layout, correctness and timing were unverified. Subsequent native qualification
below rejects that runtime representation. The [compact-payload record](Plans/analysis-phases.md#compact-flavor-payload-draft--21-december-2026)
retains the source-only checkpoint and its validation plan.
An offline source/receipt audit confirms the compatibility route never selects
the native stream producer; option-on markers do not establish cache execution.
The control test has prepared, unexecuted assertions that compatibility runs
show no native worker markers. The old/new service comparison also crosses the
`662c61b` diagnostic checkpoint, so the pending matched comparison now includes
that bridge and an A/A control. Bundle layout, code generation and run variance
remain hypotheses; no new timing or functional qualification is established.
The owner then reauthorizes PowerG5 execution. Matched Release type layouts show
the compact candidate reduces the inline-cache bundle/sink from 160/256 to
144/240 bytes, versus 136/232 bytes in bridge `662c61b`. A 42-process packet
includes six identical-executable A/A controls and a four-version comparison of
native analysis/composed and compatibility, all at 1 MB/four requested workers.
Fresh inline-cache versus compact medians are **219.939 / 222.036 ms analysis**,
**315.884 / 316.408 ms composed**, and **106.365 / 106.037 ms compatibility**.
The small compatibility difference is below the A/A group-median difference
(0.4%); smaller types do not establish a useful latency fix. **Discard the
compact runtime change and restore `f37627f` byte-for-byte**, retaining the new
compatibility-control assertions. The [native qualification packet](Plans/analysis-phases.md#compact-flavor-payload-native-qualification--21-december-2026)
records layout, binary/interposer differences, A/A variation and full receipts.
No additional speed gain, repaired compatibility gate or 200-ms acceptance is
claimed. The native emission/finding-construction path remains an opportunity
for a separately measured change preserving all validation.
The rejected trial passes 34 focused Linux Release / 18 Debug tests, 655 flagged
Release / 654 normal Debug library/spec tests, three normal tool controls and
54 original full-report hashes. Eight final Release tests pass after runtime
restoration; all runtime sources match `f37627f`. The retained source archive is
`d620e6d4`, with the control-test addition only. All 533 result-archive file hashes
and final identities verify; rebuilt binary identity is explicitly not assumed.
Fresh macOS/TSan/DocC/API and the full release campaign remain deferred or open.
The next finding-construction diagnostic (`6bde4999`, 323 inputs) separates
prepared-message selection and the unchanged `LintFinding` initializer behind
the analysis flag. In 12 native processes/60 samples, line-continuation finding
construction accounts for about **1.4 ms**, message selection 0.4 ms, fix
construction 2.1 ms and diagnostic construction 0.9 ms; 3.3–3.4 ms remains
unassigned within emission. Those nested, instrumented intervals do not establish
copy costs or replace service timings. Recorder overhead is about 1.5% / 1.6%.
Qualification passes 23 focused Linux Release / five Debug tests, 654 normal
Debug library/spec tests, two original reports and one composed document; all
63 archive hashes verify. See the [finding-construction packet](Plans/analysis-phases.md#finding-construction-attribution--21-december-2026).
The whole-bundle reference experiment (`818c85ea`, 323 inputs) is subsequently
**rejected**: matched four-worker native analysis rises 219.939 → 221.512 ms,
composition 315.359 → 315.884 ms; none of eight service medians improves.
54 native processes include six A/A controls, and 50 full reports match original
hashes. Trial qualification passes 34 focused Release / 18 Debug, 655 flagged
Release / 654 normal Debug library/spec tests and three normal tool controls.
All 565 archived file hashes verify. Local/native source is restored to the
qualified `c6d6e9e` inputs; keep analysis-only counters. No Mac builds/tests run.
Smaller type layout and lower instrumented residual do not establish service
savings; seek actual service CPU attribution before another ownership variant.
See the [whole-bundle experiment](Plans/analysis-phases.md#whole-prepared-message-reference-experiment--21-december-2026).
Native CPU sampling is now complete on unchanged `c6d6e9e` / `6bde4999` inputs:
nine user-only `cycles:u` captures (199 Hz, 16-KiB DWARF stacks), three frozen
1-MB services, three repeats, four requested workers. The owner installs only
`perf`/`libpfm`; kernel settings and Swift toolchain stay unchanged. Selected
benchmark PIDs provide 14,642 samples, zero reported losses; 5.2–6.6% unresolved
leaf cycles and async/unwind/startup boundaries limit attribution. Native
analysis/composed medians put `swift_retain` + `swift_release` self shares near
17%, line lookup inclusive shares at 4.75% / 4.22%, and the deduplicated
`Document.children` family at 3.51% / 6.17%. These overlapping CPU shares are not
predicted wall-time savings. Three original reports and all 157 archive hashes
verify. No source changes, builds, test reruns or Mac builds/tests; both 200-ms
targets remain open. Next investigate repeated line-table ownership/access with
exact output and unprofiled service qualification. See the [CPU-sampling packet](Plans/analysis-phases.md#native-service-cpu-sampling--21-december-2026).
The subsequent borrowed line-table lookup (`2fe52295`, 324 inputs) is retained
behind `GMSETZER_LINT_PROTOTYPE`; normal builds keep the original path. It
borrows the existing cache for binary search, preserving cold materialization,
offsets and bounds, with no new cache or public API. Warm Release code bypasses
the owned getter and its release. Across six native four-worker pairs, analysis
and composition improve in five pairs each; median paired differences are
−1.38 / −1.97 ms (about 0.6%). The 78-process packet includes 18 A/A controls;
noise and opposite pairs preclude a precise causal or universal speedup claim.
Qualification passes 37 focused Linux Release / 21 Debug, 658 flagged Release /
657 normal Debug library/spec tests, three normal tool controls and 50 original
reports; all 686 archive hashes verify, with RSS ceilings preserved. No Mac
builds/tests run; other deferred gates and both 200-ms targets remain open.
Next investigate node-child access using its CPU callers. See the [borrowed lookup packet](Plans/analysis-phases.md#borrowed-line-table-lookup-trial--21-december-2026).
The next borrowed child-link traversal pilot is **rejected**. A private node
borrowing subscript does not change either traversal function's generated
machine code; the baseline already reads the link fields efficiently. After a
matching-interposer baseline rebuild, six pilot processes show no gain and six
original reports match. No full matrix or broad suites run for this trial.
All runtime sources return to `74f4494`; retain two topology/scratch regressions
only (`3537a057`, 324 inputs). Three final Linux Debug document tests pass, and
all 101 archive hashes plus source/pin/driver/product identities verify. Previous
full-suite evidence keeps its original source/test-set scope. No Mac builds/tests
run. Next investigate temporary child-index arrays in actual callers, with the
same exact-output and service gates. See the [child-link pilot](Plans/analysis-phases.md#borrowed-child-link-traversal-pilot--21-december-2026).
The 12 original measured time failures and fresh
off-control precision qualification remain acceptance work.
Recheck affected frozen cases after fixes; do not change inputs or approved ceilings
to manufacture a pass. The native-prose 5 MB bound is now an explicitly approved
known limitation, not a passed full-input gate. Performance acceptance and WP26
remain open. On 21 December the owner authorizes selective integration of the
existing parser-throughput work and assessment of the supplied cmark-techniques
note. The [parser integration plan](Plans/parser-techniques.md) records staged
source ports, preserved validation/API contracts and fresh Linux qualification;
old M2 estimates are not new acceptance evidence. The first bounded-storage
cohort is retained after Linux qualification: 661 normal Release/Debug and
662 flagged Release tests, 64 complete parser/HTML comparisons and 50 original
reports. Node stride falls 128 → 112 bytes; normal CommonMark 1-MB medians
36.340 → 34.963 ms, native four-worker analysis/composition
218.497 → 215.089 / 313.262 → 308.019 ms. The repeated 100-kB code service
costs about 0.150 ms (1.82%) more and remains under its 10-ms ceiling; do not
claim no regressions. All 882 archive hashes verify across 102 focused processes.
The private-draft stage is retained after Linux qualification: 664 normal
Release/Debug and 665 flagged Release library/spec tests, 64 exact parser/HTML
comparisons, 50 original reports and both five-test recorder suites pass.
CommonMark 1-MB medians fall 34.931 → 30.441 ms (12.9%); native four-worker
analysis/composition observe 216.793 → 214.303 / 308.806 → 305.922 ms.
The repeated small GFM parser costs 0.045 ms (1.23%) more; compatibility analysis
is slightly slower at 103.219 → 103.940 ms. Keep these tradeoffs explicit.
All 789 archive hashes verify across 90 focused processes; source and result
identities plus a separate instrumented diagnostic are in the integration plan.
The subsequent pure guard-order/comment correction also passes 664 normal
Release/Debug tests, 64 complete output comparisons and nine flagged
parser-recorder/control tests. Twenty-four fresh normal parser processes observe
CommonMark 1 MB 30.556 → 30.130 ms, GFM 100 kB 3.705 → 3.633 ms and
GFM 1 MB 44.040 → 43.221 ms; all twelve matched pairs improve. The initial
interposer mismatch stops before any timing; a fresh matching baseline qualifies
the comparison. All 220 archive hashes verify. Earlier service timings and
fifty-report checks retain their stage 2 source scope. Keep the per-leaf trigger
scan: current instrumented intervals are about 0.9 ms for mixed CommonMark and
3.2 ms for GFM/native parsing, with no established benefit from another block
scan. The 200-ms native service and fresh platform/release gates remain open.
The subsequent [lint caller-allocation cohort](Plans/analysis-phases.md#child-index-allocation-at-lint-callers--21-december-2026)
is retained after fresh Linux qualification. Five private implementations avoid
temporary child arrays and redundant sibling-pair storage while preserving
validated order, reference protection, budgets, cancellation and outputs. The
changes apply in normal and prototype builds: normal Release/Debug each pass
666 library/spec tests, 31 focused prototype Debug tests, 29 Release / 18 Debug
tool tests, five analysis-recorder tests and three default controls pass.
All 56 original reports match. A 60-process packet observes four-worker native
1-MB analysis 214.434 → 211.550 ms, composition 308.543 → 303.563 ms and
compatibility 103.285 → 101.057 ms. All eight main medians fall; 23/24 pairs
improve, with one opposite small-prose pair. Native-analysis allocations fall
about 1,618K → 1,489K; do not infer universal gains, peak-RSS savings or repair
of the older compatibility attribution. All RSS ceilings and 623 archive hashes
verify. The source archive is `abb80ad3` (326 inputs); the linked record retains
full source/result identities and the pre-timing test-selector correction.
Both 200-ms targets and the deferred platform/adoption/release gates remain open.
A [fresh current-source CPU packet](Plans/analysis-phases.md#current-source-node-metadata-profile-and-read-trial--21-december-2026)
at `48fe3a2` contains 14,552 selected-PID samples, zero reported losses and
three original matching reports; all 155 archive hashes verify. Node-array
getter self shares remain about 6–7%, retain/release 12–15%, with unresolved
leaf/unwind limits and no predicted wall-time saving. The subsequent checked
package-private metadata-read cohort is retained: four Syntax readers replace
142 scalar-only accesses in 40 analysis files, with exact transformation and
field-load/bounds proofs. Normal Release/Debug each pass 666 tests, 34 focused
prototype Debug tests, 29 Release / 18 Debug tool tests, five recorder tests and
three default controls pass; all 56 original reports match. A fresh 60-process
packet observes four-worker native 1-MB analysis 210.895 → 208.404 ms,
composition 304.087 → 301.203 ms and compatibility 101.122 → 99.418 ms.
All eight medians fall, 22/24 pairs improve; the tiny code-heavy difference is
within run variation. All frozen RSS ceilings and 627 archive hashes verify.
Source is `ff96a9b5` (326 inputs), against profiled `48fe3a2` / `abb80ad3`.
Bounds, validation, public APIs and dependencies stay unchanged. No general
allocation/peak-RSS saving, post-change CPU profile, default parallel adoption
or repaired compatibility acceptance is inferred. Both 200-ms targets and
fresh platform/full release gates remain open.
The final bounded [shared-index trial](Plans/analysis-phases.md#shared-structural-index-trial--21-december-2026)
is retained: reuse demanded recommended facts while preserving opaque custom/
footnote views and the legacy/custom-only lazy path. Source `6d1887c4` (326
inputs, two runtime files plus two tests) passes 668 normal Release/Debug tests
per configuration, 64 focused prototype Debug tests, 29 Release / 18 Debug tool
tests, five recorder tests and three normal default controls. All 56 original
reports match. Sixty unprofiled processes observe four-worker native 1-MB
analysis 208.273 → 203.031 ms, composition 301.990 → 294.650 ms and
compatibility 99.549 → 92.537 ms; all eight cell medians and 24/24 pairs improve.
All RSS ceilings pass (maximum 400.8 MiB); all 617 result-archive hashes verify.
The linked packet retains full source/archive identities. Both native 200-ms
and current platform/adoption/full-release gates remain open. The
[1.1 focus checkpoint](Plans/release-1.1-readiness.md) now puts production
integration and exact-source acceptance ahead of further speculative experiments.
This does not authorize a merge, publication or full acceptance campaign. Consuming-editor UI work stays outside
this release path.

**Release performance acceptance packet, 15 December 2026 (merged).**
[PR #80](https://github.com/kerker00/GMSetzer/pull/80) merged as `515b576`; its
merge tree matches reviewed `a6c80bf`, with only documentation after qualified
`8430a09`. Prepared from `0c24b40`, it changes development tools,
their optional CI and documentation; library runtime/API and old frozen inputs
remain unchanged. This packet consolidates the missing measurement scopes rather
than opening another runtime optimization. The active compact contract is
`Tools/ReleaseAcceptance/contract.json`; generated inventories and raw execution
records remain ignored under `.artifacts/lint-release-acceptance/`.

`ReleaseLintBenchmarks` registers 35 eligible positive cases:

| Scope | Nominal sizes | Count | Counted operation |
| --- | --- | --- | --- |
| Off control | 100 KB / 1 MB / 5 MB | 3 | Analysis of prepared GFM documents |
| Recommended | 100 KB / 1 MB / 5 MB | 6 | Separate analysis and composed services |
| markdownlint compatibility | 100 KB / 1 MB / 5 MB | 6 | Separate analysis and composed services; all 53 compatibility rules |
| Native prose | 100 KB / 1 MB | 4 | Separate analysis and composed services; all 168 native defaults |
| Native code-heavy | 100 KB / 1 MB / 5 MB | 6 | Separate analysis and composed services; all 168 native defaults |
| Supplied workspace | 1,000 / 10,000 documents | 2 | Snapshot/context/receipt/index construction and analysis; six frozen rules |
| Fix plan / application / whitespace fix-all / chained fix-all | 100 / 1,000 | 8 | Four separate operations, retaining original d3d setup/reparse boundaries |

Composed services count GFM parsing with syntax details, `SourceIndex`,
`DocumentIndex`, outline extraction and analysis in that order. Native services
also use the five previously frozen extensions and supplied closed-workspace
context. External receipt acquisition, configuration, native supplied metadata,
initial parsing for analysis-only cases and preflight/hash calculation are setup.
Internal analysis facts/indexes and per-iteration eligibility checks count. Plan
selection setup is excluded from planning; prepared plan construction is excluded
from application. Fix-all includes its configured analysis, planning, application
and reparsing rounds. Outputs stay alive through the benchmark's black hole.
The independently authored short-line `lint-compatibility-v1` input retains GFM
structures/Unicode and avoids a fixture consisting primarily of repeated long-line
violations. It does not replace the old full-GFM or prose overload controls.

The contract freezes exact source/configuration SHA-512 identities, byte counts,
findings, completeness and applicable plan/output/graph facts. All 35 construction
preflights completed locally; this establishes eligibility, **not timing or memory
acceptance**. Native prose 5 MB remains a known finding/projection overload and is
not a positive case. Code-heavy 5 MB is narrow coverage, not a substitute. Its
release boundary required an explicit owner decision compatible with the
mandatory gates; the owner accepted this documented limit before the campaign
below. The runner never reports full release acceptance.

| Budget scope | Frozen wall p50 limits | Frozen RSS ceiling |
| --- | --- | --- |
| Recommended additional analysis | Existing mandatory 5 / 50 / 250 ms | 256 / 512 / 1,024 MiB |
| All composed document services | Existing recommended goal extended as a proposal: 10 / 200 / 1,000 ms | 256 / 512 / 1,024 MiB |
| Compatibility additional analysis | 5 / 50 / 250 ms | 256 / 512 / 1,024 MiB |
| Native additional analysis | 10 / 200 / 1,000 ms where eligible | 256 / 512 / 1,024 MiB where eligible |
| Off control | 0.05 ms each | 256 / 512 / 1,024 MiB |
| Workspace 1,000 / 10,000 | 200 / 2,000 ms | 512 / 2,048 MiB |
| Fix plan, whitespace fix-all, chained fix-all 100 / 1,000 | 50 / 500 ms | 256 / 512 MiB |
| Fix application 100 / 1,000 | 10 / 100 ms | 256 / 512 MiB |

At packet preparation, limits beyond the previously adopted recommended goals
were proposals, fixed before sampling. The owner explicitly approved this unchanged
matrix on 15 December 2026 before the campaign below. They reuse the document
service ceilings and linear workspace/fix size ratios as explicit acceptance
targets, without inferring performance from preflight duration. Each of three independent fresh direct-driver
processes per case must satisfy its wall-p50 and RSS budget. Each process uses one
warmup, at most 10,000 iterations / five seconds, and a 180-second process timeout.
A zero rounded wall display, incomplete result, changed input, failed process,
missing/duplicate case or unavailable RSS fails acceptance. Malloc metrics retain
gross allocation count/bytes; they are not retained heap. RSS is `wait4`'s OS-reported
process/terminated-descendant high water including startup/setup, not a sum of
simultaneous process-tree resident memory or incremental analysis memory. macOS
reports bytes; Linux's KiB value is converted to bytes.

Build and list without sampling:

```sh
swift build --package-path Tools -c release --product BenchmarkTool
swift build --package-path Tools -c release --product ReleaseLintBenchmarks
bin=$(swift build --package-path Tools -c release --show-bin-path)
swift run --package-path Tools/SetzerTools setzer-tools lint-release-acceptance \
  --tool "$bin/BenchmarkTool" --binary "$bin/ReleaseLintBenchmarks" \
  --output .artifacts/lint-release-list
```

The guarded runner validates all listings against the compact contract. A sampled
process initializes only its selected case and repeats the exact inventory check.
It records source/binary/allocator hashes, revision, compiler, host CPU/RAM,
load, raw stdout/stderr, process outcome/RSS and SHA-256 archive manifest. It
rejects a dirty or changing measurement tree and preserves failed evidence.
The optional development-tools CI now also runs maintenance-tool tests and lists
the new target on Swift 6.2 macOS/Linux; listing does not sample.

Local qualification of this packet on macOS ARM with Swift 6.4.2: 29
`Tools` Release tests (22 corpus and seven reference tests), 115 maintenance-tool
tests in Debug and Release, and all 35 guarded Release listings/contracts pass.
The retained workspace graph and fix-all history hashes match the earlier active
contracts. Those build/list checks collected no benchmark samples; the approved
campaign follows below. Minimum-Swift qualification
passed in [CI run 49546117852](https://github.com/kerker00/GMSetzer/actions/runs/49546117852)
at exact source `8430a09bed35b0bed9d75b0cd97ba5b3fd5cb59c`: macOS Intel /
Swift 6.2.3 and Ubuntu 24.04 / Swift 6.2.0 each passed 29 development-tool and
115 maintenance-tool tests in both Debug and Release, existing benchmark listings
and the guarded 35-case release-contract listing. Root library/spec/API sources
are unchanged; their earlier evidence retains its original scope. The root and
DocC jobs were intentionally skipped in this development-tools-only run.
Raw CI logs and the SHA-256 manifest remain in the ignored packet archive.

A campaign needs separate owner approval after the packet is reviewable. Proposed
host: this existing macOS ARM host with Swift 6.4.2, no competing own workloads;
105 fresh sampling processes, allow approximately 20 minutes including setup.
Minimum-Swift/Linux tool checks qualify portability separately. PowerG5 sampling
or Tools transfer is not included in the existing source-only transfer consent.
For an approved campaign, create an ignored approval JSON containing `status`
`owner-approved`, exact `revision`, `contractSHA256`, `platform` (the runner's
`Host.platform`) and the explicit `nativeProse5MB` decision
`known-overload-not-full-gate`. Add `--run --approval <that-file>` to the list
command with a fresh output directory. This file records an actual owner decision;
it must not be generated as an assumed waiver. If that boundary is declined,
resolve the full prose case before sampling this release matrix. A successful
receipt means only `sampled-within-approved-scope`; release gates still require
separate reconciliation.

**First approved release performance campaign, 15 December 2026.** The owner
explicitly approved the 35-case / three-repeat matrix and accepted the native-prose
5 MB incomplete result as a documented limitation, without counting it as a full
pass. The exact clean source is `5a13620d0587e1e4acb89539c5fe675299b8182f`;
contract SHA-256 is `9aca8d6e8bf51f29cbe04e69e9dfc6d1167cf4f5a38e9a79b4ccbe5b5ea3fa77`.
The original qualified measurement-source and binary hashes still match. Host:
Apple M2, eight logical CPUs, 16 GiB RAM, Darwin 27.2.0 arm64, Swift 6.4.2.
No competing own build/measurement jobs ran. One-minute system load was 2.29
before and 2.25 after the completed campaign; per-process loads remain in receipts.
This is macOS performance evidence, not Linux timing or consumer/device acceptance.

An accidental window closure interrupted the first attempt during listing, with
zero accepted samples. That attempt remains archived separately. The unchanged
restart `campaign-5a13620-retry01` completed one guarded listing and **all 105
fresh measurement processes**, each exiting successfully without timeout. All
inventories match the frozen complete-result contract; source/binary/allocator
identity checks pass. The final archive manifest was independently verified.

**Result: performance acceptance fails.** Twenty cases pass all three repetitions,
12 fail time budgets in all three repetitions, and three off controls remain
unqualified because the microsecond export rounds their p50 to zero. This last
group is a measurement-precision problem, not evidence of slow disabled lint.
All 105 RSS values satisfy their respective frozen ceilings. Gross allocation
count/bytes are retained in raw results and are not live-heap measurements.

The following values are the largest wall p50 across three independent processes
per case, in milliseconds; the frozen contract retains exact bytes and budgets.

| Document scope | 100 KB | 1 MB | 5 MB | Verdict |
| --- | ---: | ---: | ---: | --- |
| Off analysis | rounded zero | rounded zero | rounded zero | Precision unresolved |
| Recommended analysis | 3.578 | 35.357 | 187.826 | Pass; limits 5 / 50 / 250 |
| Recommended composed | 6.250 | 62.554 | 330.826 | Pass; limits 10 / 200 / 1,000 |
| markdownlint analysis | 48.890 | 557.842 | 4,192.207 | Time failure; limits 5 / 50 / 250 |
| markdownlint composed | 51.282 | 573.047 | 3,978.297 | Time failure; limits 10 / 200 / 1,000 |
| Native prose analysis | 139.067 | 1,391.460 | Known incomplete; excluded | Time failure; limits 10 / 200 |
| Native prose composed | 152.044 | 1,558.184 | Known incomplete; excluded | Time failure; limits 10 / 200 |
| Native code analysis | 25.641 | 31.949 | 60.162 | 100 KB fails 10; larger cases pass |
| Native code composed | 27.984 | 36.962 | 74.514 | 100 KB fails 10; larger cases pass |

Both six-rule workspace cases pass: 1,000 documents take at most 84.869 ms /
33.39 MiB RSS, and 10,000 take 918.553 ms / 192.59 MiB, below 200 / 2,000 ms and
512 / 2,048 MiB. All eight fix cases pass. At 100 / 1,000, their worst wall p50
values are: planning 0.734 / 6.771 ms; application 0.305 / 3.078 ms; whitespace
fix-all 0.895 / 8.204 ms; chained fix-all 4.637 / 46.367 ms. Their RSS stays below
24 MiB. Document RSS peaks at 518.58 MiB and stays within the applicable ceilings.
These are the declared narrow scopes, not exhaustive workspace coverage.

Raw samples, inventories, process/load/RSS records, approval, summaries and
SHA-256 manifests stay under ignored `.artifacts/lint-release-acceptance/`.
No raw campaign data or new generated inputs are committed. The source/contracts
were unchanged during measurement; this result does not authorize higher limits,
a substituted corpus, a tag or publication. WP25d4b remains failed pending focused
runtime optimization and a finer off-control export, followed by affected frozen
case checks. WP26 has not started.

**First measured-blocker corrections, 15 December 2026 ([PR #81](https://github.com/kerker00/GMSetzer/pull/81),
merged as `450b734`, based on `fc3c4fb`).** The merged code matches qualified
`3d5698d`; subsequent changes only record documentation/qualification.
Rule-boundary timing in two
short diagnostic cases identified literal bare-URL matching as the largest
compatibility cost. Source inspection also found the same code-region range index
being rebuilt and sorted inside the heading loop. This packet moves that index
outside the loop, applies necessary ASCII-marker checks before literal-link regex
search, and delays regex compilation until a span can match. Short physical lines
skip unnecessary line-exemption construction when their bytes already fit every
applicable limit. ASCII scalar folding, word classification and table display
columns avoid general Unicode work; non-ASCII text retains the existing paths.
Cancellation polling, protected ranges, messages/fixes and all frozen limits remain
part of analysis. No temporary rule timers or diagnostic target remains in Sources
or the Tools manifest.

The release driver exports off controls in nanoseconds and other cases in the
original microseconds. The pinned exporter switches large nanosecond values to
scientific notation; limiting the finer unit to the short controls retains exact
plain-decimal parsing. Each process receipt records its unit; conversion to
milliseconds is decimal and exact. Legacy runners still request microseconds.
The contract, source generator, settings, phase boundaries and budgets are unchanged.

Five targeted diagnostic processes, using Release binaries with allocation
instrumentation and the original frozen inventories, observed:

| Case | First approved campaign, largest p50 (ms) | Targeted working-tree p50 (ms) | Limit (ms) |
| --- | ---: | ---: | ---: |
| Off analysis, 100 KB | Rounded zero; unqualified | 0.000500 (500 ns) | 0.05 |
| markdownlint analysis, 100 KB | 48.890 | 12.689 | 5 |
| markdownlint analysis, 5 MB | 4,192.207 | 681.050 | 250 |
| Native prose analysis, 100 KB | 139.067 | 92.733 | 10 |
| Native code analysis, 100 KB | 25.641 | 17.744 | 10 |

These are exploratory single-process checks of selected cases, not a repeated
35-case acceptance campaign or proof that the remaining time gates pass. All five
exported source/configuration/findings/phase inventories match the original
contract exactly. The final optional-regex-binding cleanup retains the same
algorithm but is not represented as a separately measured binary. Raw timing logs and input inventories stay in ignored
`.artifacts/lint-release-blockers/`. The intermediate diagnostic binaries were
not archived with exact hashes; these numbers therefore establish a debugging
lead, not final-source performance qualification. Final-source tests and listing
hashes are retained separately. The source has no new runtime
dependency or public API. The approved native-prose 5 MB limitation is retained.

Local final-source macOS ARM / Swift 6.4.2 Debug and Release each pass 635 tests
(13 specification plus 622 library tests), including protected 652 CommonMark and
672 GFM IDs. Maintenance tools pass 116 tests. Six DocC archives build with warnings
as errors; the frozen 1.0 source API check passes at 1,545 declarations across six
modules. PowerG5 / Linux x86_64 / Swift 6.4.3 also passes all 635 tests in
both Debug and Release on the final transferred source; hashes of the six changed
library files and new regression tests match locally. All 29 development-tool
Release tests pass locally, and the final guarded listing validates all 35 frozen
complete-case inventories. [CI run 49634918033](https://github.com/kerker00/GMSetzer/actions/runs/49634918033)
passes all five jobs at exact source `3d5698da18298b9e3f82085099b5365e7871bc81`:
macOS ARM / Swift 6.2.3 and Ubuntu 24.04 / Swift 6.2.0 each pass 635 library/spec
tests in Debug and Release. The Intel macOS and Ubuntu development-tool jobs each
pass 29 development-tool and 116 maintenance-tool tests in both configurations,
existing benchmark listings and the guarded 35-case release-contract listing.
The Intel DocC job builds six archives and passes the frozen API check at 1,545
declarations. The follow-up qualification change is documentation only. The first PowerG5 attempt passed Debug, then lost its Release
connection/result; that incomplete attempt is retained and is not a pass.

**Remaining blocker:** compatibility/native latency still exceeds the approved
ceilings. Further profiling and targeted optimization, minimum-Swift validation
and affected frozen-case repetitions remain required. This packet does not close
WP25d4b or authorize WP26, tagging or publication.

**Shared prose projection and direct text construction, merged in [PR #82](https://github.com/kerker00/GMSetzer/pull/82)
as `7e390d0`.** The merge tree matches reviewed `4f29906`, prepared from `7a6b82b`.
The workspace duplicate-paragraph check and metric rules previously built the
same decoded paragraph independently. A per-document, per-run cache now reuses
successful immutable `MetricText` values, with at most 4,096 entries and 1,000,000
scalar units admitted. A full cache falls back to computation; it neither skips
analysis nor raises a completeness/limit result. Consumers still debit their own
unchanged projection budgets. Cancellation is polled even on cache hits, raw
projections bypass the cache, and no global or cross-document cache is introduced.

A three-second CPU sample then identified intermediate scalar arrays and generic
scalar-view appending in text/word construction as allocation costs. The new
builder emits each valid scalar's UTF-8 bytes directly before constructing the
String. Scalar order, decoded spellings, NUL barriers, word boundaries and source
provenance stay unchanged. Regression tests exercise entities, combining marks,
emoji, protected content, independent documents, cached cancellation and analysis
past the cache entry bound.

Two selected Release diagnostics on this Mac (Apple M2 / Swift 6.4.2), with the
same allocation instrumentation and frozen inventories, observe:

| Native prose analysis | Before p50 | After p50 | Gross malloc count p50, before / after | After peak RSS |
| --- | ---: | ---: | ---: | ---: |
| 100 KB | 85.393 ms | 59.802 ms | 868 K / 366 K | 26.84 MiB |
| 1 MB | 844.104 ms | 622.854 ms | 8,528 K / 3,778 K | 130.27 MiB |

Allocation counts use the exporter's rounded K scale (1,000 requests), not live
heap. RSS is macOS `time -l`'s process/descendant high water including setup, not
summed concurrent residency. These are exploratory single-process checks, not
three-repeat release acceptance: approved 10 / 200 ms time limits still fail.
Both inventories match the original source/configuration/findings/phase contract.
Before/after source and executable SHA-256 identities, patches, outputs, CPU
sample and manifests stay in ignored `.artifacts/prose-projection/`; raw execution
data is not committed. The source generator, settings, phase boundaries and
approved budgets are unchanged.

Local validation: 637 library/spec tests on macOS ARM / Swift 6.4.2 in Debug and
Release, including protected 652 CommonMark and 672 GFM IDs; all 29 development-tool
Release tests; all 35 frozen complete-case listings; six DocC archives and frozen
API compatibility at 1,545 declarations. PowerG5 / Linux x86_64 / Swift 6.4.3
also passes all 637 tests in Debug and Release; tested changed-file hashes match
locally. [Minimum Swift 6.2 CI](https://github.com/kerker00/GMSetzer/actions/runs/49649997859)
passes all five jobs at exact source `4f29906cabe206efdc67244606c3c3950745538f`,
including 637 tests in Debug/Release on each platform, 29 development-tool tests,
116 maintenance-tool tests, six DocC archives and the 1,545-declaration API check.
The initial macOS ARM job was cancelled before executing any steps; its rerun
passed. Original and completed-run logs remain in the ignored evidence packet.
Further native and compatibility optimization and affected-case performance acceptance remain
open; this packet does not establish a release pass or start WP26.

**ASCII spacing and default link-confusable scans, merged in
[PR #83](https://github.com/kerker00/GMSetzer/pull/83) as `0306235`.** The merge
tree matches reviewed `c605c0e`, based on `2270707`. A CPU sample of the preceding
source identified scalar-array construction in spacing rules and repeated
canonical Unicode searches in ordinary ASCII link destinations. ASCII-only
spacing spans now scan whitespace gaps directly; CJK spacing skips spans that
cannot contain a CJK letter. Unicode spans and configured space/tab keys retain
the scalar path, including overlapping sub-runs. Gap ownership preserves the
preceding character's message when both ends match, original source ranges and
review-required fixes.

Link-confusable patterns are read once per rule invocation. Only the finite
built-in list permits skipping ASCII destinations after percent decoding.
Custom patterns keep canonical String matching: for example, a configured Kelvin
sign still matches ASCII `K`. Regression tests compare spacing messages, byte
ranges and applied fixes with the Unicode path, cover configured whitespace and
percent-encoded confusables, and verify that none of the built-in patterns can
canonically match ASCII.

Selected Release diagnostics on Apple M2 / Swift 6.4.2, with no competing own
builds, preserve both frozen native-prose inventories:

| Native prose analysis | Merged source p50 | Local change p50 | Gross malloc count p50, before / after | After peak RSS |
| --- | ---: | ---: | ---: | ---: |
| 100 KB | 56.361 ms | 46.498 ms | 366 K / 320 K | 26.55 MiB |
| 1 MB | 580.911 ms | 473.956 ms | 3,778 K / 3,321 K | 129.41 MiB |

These single-process diagnostics reduce latency by about 18%; they do not pass
the unchanged 10 / 200 ms limits or establish three-repeat release acceptance.
Malloc counts and RSS use the same exporter/process-high-water conventions as
the preceding packet. Source/binary hashes, patches, sample, inventories and raw
outputs remain in ignored `.artifacts/native-hotspots/`. An initial sandboxed
attempt could not collect RSS and is retained separately from the successful
diagnostic. No input, configuration, limit, public API or runtime dependency
changes are included. Compatibility latency, affected-case acceptance and WP26
remain open.

Local validation: all 641 library/spec tests pass in Debug and Release on macOS
ARM / Swift 6.4.2, including protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. All 35 frozen complete-case listings match
without sampling; six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations. PowerG5 did not answer the SSH
attempt. The subsequent [minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50234766207)
passes all five jobs at exact source `c605c0e2cbe784eab66b904681d6c277e7082276`:
641 library/spec tests in Debug and Release on both macOS ARM and Linux x86_64,
29 development-tool and 116 maintenance-tool tests in both configurations on
Intel macOS and Linux, six DocC archives, the frozen API check and benchmark
listings. This establishes Linux qualification through CI; a separate current
PowerG5 run was not performed. Logs and hashes remain in the ignored packet.

**Shared visible spans and reference scanning, merged in
[PR #84](https://github.com/kerker00/GMSetzer/pull/84) as `1c6299b`.** The merge
tree matches reviewed `0d9f220`, based on `2a7e9dd`. A selected 1 MB compatibility
CPU sample identifies repeated visible-text preparation and per-byte reference
protection lookups. Visible spans now reuse one immutable array per document/run;
the reference scanner visits sorted protected/resolved starts with a forward
cursor. Protection retains precedence at equal starts, and starts jumped over by
an enclosing range stay ignored. A deliberate regression fixture checks exact
reference spellings and byte ranges between alternating code, nested links/images
and HTML tags in both native and compatibility facts.

Two further preparations are avoided when unused: tab-free input returns before
the tab rule constructs region/text indexes, and compatibility blockquote checks
no longer build an additional native quote index. Native footnote-quote guards,
canonical label handling, findings, fixes and cancellation checks remain intact.
No input, default, limit, public API or runtime dependency changes are included.

Selected Release diagnostics on Apple M2 / Swift 6.4.2, without competing own
builds, match all five original frozen inventories:

| Analysis scope | Merged source p50 | Local change p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Compatibility, 100 KB | 11.813 ms | 9.380 ms | 5 ms |
| Compatibility, 1 MB | 114.098 ms | 89.653 ms | 50 ms |
| Compatibility, 5 MB | 627.573 ms | 505.938 ms | 250 ms |
| Native prose, 100 KB | 46.236 ms | 42.795 ms | 10 ms |
| Native prose, 1 MB | 485.491 ms | 441.450 ms | 200 ms |

These are exploratory single-process observations, not three-repeat acceptance.
Compatibility latency falls about 19–21% and native prose about 7–9%; all five
time limits still fail. Retaining the shared span array trades some memory for
reuse: the 5 MB compatibility process peak rises from 339.88 to 352.30 MiB,
remaining below its 1,024 MiB ceiling. RSS retains the process/descendant
high-water definition used above. Raw profiles, outputs, intermediate diagnostics,
patches and source/executable SHA-256 identities stay in ignored
`.artifacts/compat-hotspots/`, not Git. Performance acceptance and WP26 stay open.

Local validation: 642 library/spec tests pass in Debug and Release on macOS ARM /
Swift 6.4.2, including protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. All 35 frozen complete-case listings match
without sampling; six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations. PowerG5 again timed out.
[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50245974707)
passes all five jobs at exact source `0d9f2207caf82039eee31b8b698215fe914937d1`:
642 library/spec tests in Debug and Release on both macOS ARM and Linux x86_64,
29 development-tool and 116 maintenance-tool tests in both configurations on
Intel macOS and Linux, six DocC archives, the frozen API check and benchmark
listings. Logs and hashes remain in the ignored evidence packet.

**Streaming text metrics, merged in [PR #85](https://github.com/kerker00/GMSetzer/pull/85)
as `13b1f96`.** The merge tree matches reviewed `8a828a1`, based on `23eb785`.
A fresh native 1 MB CPU sample identifies temporary word buffers,
filtered scalar arrays in emphasis counts and intermediate arrays in the English
syllable heuristic. Metric spelling now initializes String storage directly;
its exact UTF-8 capacity and written bytes derive from the same immutable scalar
sequence. Emphasis counts stream scalars, using the ASCII whitespace set and the
unchanged Unicode property for non-ASCII values. Syllables stream the same
lowercased words, retaining silent-e handling and non-ASCII eligibility rules.
Word spelling, grapheme/scalar counts, provenance, limits and fixes stay unchanged.

Regression fixtures check UTF-8 width boundaries, small/large strings, NUL, CRLF,
combining marks, emoji, exact word bytes, ASCII/Unicode whitespace and heuristic
edge cases such as Kelvin-sign lowercasing and dotted-I rejection. All three
focused tests also pass with AddressSanitizer. No input, configuration, public
API, runtime dependency or release budget changes are included.

Selected Release diagnostics on Apple M2 / Swift 6.4.2, without competing own
builds, match all six frozen inventories:

| Native scope | Merged source p50 | Local change p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Prose analysis, 100 KB | 41.648 ms | 37.093 ms | 10 ms |
| Prose analysis, 1 MB | 433.586 ms | 374.079 ms | 200 ms |
| Prose composed, 100 KB | 55.640 ms | 50.397 ms | 10 ms |
| Prose composed, 1 MB | 568.852 ms | 510.132 ms | 200 ms |
| Code analysis, 100 KB | 9.347 ms | 8.421 ms | 10 ms |
| Code composed, 100 KB | 11.887 ms | 10.928 ms | 10 ms |

These single-process observations improve latency about 8–14%; they do not
establish three-repeat acceptance. Only code analysis is below its time ceiling
in these diagnostics, both before and after the change; the other five time
limits still fail. All six RSS ceilings hold, with a largest observed process
high water of 157.08 MiB. RSS retains the process/descendant definition above.
Raw profiles, samples, patches, inventories and source/executable hashes remain
in ignored `.artifacts/native-metric-hotspots/`. Performance acceptance and WP26
remain open.

Local validation: all 645 library/spec tests pass in Debug and Release on macOS
ARM / Swift 6.4.2, including protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. All 35 frozen complete-case listings match
without sampling; six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations.
[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50250168535)
passes all five jobs at exact source `8a828a1f871ed674278763fa70a9f4a359898677`:
645 library/spec tests in Debug and Release on both macOS ARM and Linux x86_64,
29 development-tool and 116 maintenance-tool tests in both configurations on
Intel macOS and Linux, six DocC archives, the frozen API check and benchmark
listings. Logs and hashes remain in the ignored evidence packet.

**Shared immutable lint views and configuration identity, merged in
[PR #86](https://github.com/kerker00/GMSetzer/pull/86) as `6ac9e97`.** The merge
tree matches reviewed `7773a3f`, based on `b65d290`. Fresh native and compatibility
profiles identify repeated protection/text/prose traversal and table-line
preparation. These immutable views now reuse document/run-local storage. Table
retention admits at most 4,096 entries and 1,000,000 row/pipe units; a full cache
computes uncached, without changing analysis limits or completeness. A regression
fixture checks all 4,100 tables, exact final-row offsets and independent documents
past the entry bound. Existing rule eligibility and cancellation points stay
unchanged.

A profile of the narrowly failing code case also identifies two complete
configuration-identity constructions inside one analyzer run. The report and its
diagnostic envelope now receive the same once-computed String. Its canonical
bytes, path-override semantics and public fields remain unchanged; no cache is
shared between analysis runs. No input, configuration, limit, public API or
runtime dependency changes are included.

Selected Release diagnostics on Apple M2 / Swift 6.4.2, without competing own
builds, match all eight frozen inventories:

| Scope | Merged source p50 | Local change p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Compatibility analysis, 100 KB | 9.167 ms | 8.643 ms | 5 ms |
| Compatibility analysis, 1 MB | 87.753 ms | 84.083 ms | 50 ms |
| Compatibility analysis, 5 MB | 498.598 ms | 491.782 ms | 250 ms |
| Compatibility composed, 100 KB | 12.075 ms | 11.657 ms | 10 ms |
| Native prose analysis, 100 KB | 36.569 ms | 31.867 ms | 10 ms |
| Native prose analysis, 1 MB | 375.652 ms | 332.399 ms | 200 ms |
| Native code analysis, 100 KB | 8.389 ms | 7.238 ms | 10 ms |
| Native code composed, 100 KB | 10.879 ms | 9.757 ms | 10 ms |

Two additional fresh-process code-composed diagnostics observe p50s of 9.626 and
9.691 ms, with identical frozen inventories. All three observed medians are
below 10 ms, but this is exploratory dirty-source evidence, not the clean-commit
acceptance campaign. Six other selected time limits still fail. Compatibility
improvements are small, particularly at 5 MB; they do not establish acceptance.
All selected RSS ceilings hold; the largest observed process/descendant high water
is 337.45 MiB. Raw profiles, intermediate observations, outputs, patches,
inventories and source/executable hashes remain in ignored
`.artifacts/lint-scan-hotspots/`. Performance acceptance and WP26 stay open.

Local validation: all 646 library/spec tests pass in Debug and Release on macOS
ARM / Swift 6.4.2, including protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. All 35 frozen complete-case listings match
without sampling; six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations.
[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50253248577)
at exact source `7773a3f97a2cd8015897ec1140a17495fc348a8b` has passed Linux library
tests, development tools on Linux/Intel macOS and DocC/API. The initial macOS ARM
job and its targeted retry were cancelled with no executed steps. Four other
jobs passed, but this run does not establish macOS ARM qualification. Original
and retry metadata are retained in
the ignored evidence packet.

**Deferred URL-reference exclusions, merged in
[PR #87](https://github.com/kerker00/GMSetzer/pull/87) as `10387f6`.** The merge
tree matches reviewed `4201385`, based on `ee96c2e`. The bare-URL rule
previously prepared native reference facts and a range index before knowing
whether any URL candidate required exclusion. The index is now prepared on its
first actual query and reused for the remaining candidates in that rule call.
Parsed-link and lexical-candidate guards keep their original order. Native label
folding, compatibility behavior, source ranges, advisory fixes and cancellation
checks remain unchanged. The regression test exercises both parsed GFM URLs and
the CommonMark regex path, using native and MD034 selectors, an excluded
reference-shaped URL and exact fix application.

A focused ablation found no material incremental benefit from a larger scanner
prototype, so that prototype is excluded from the final change. Selected Release
diagnostics on Apple M2 / Swift 6.4.2, without competing own builds, match all eight
frozen inventories. The three ablation cases and five remaining final cases use
identical source and executable hashes:

| Scope | Merged source p50 | Local change p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Compatibility analysis, 100 KB | 8.692 ms | 8.147 ms | 5 ms |
| Compatibility analysis, 1 MB | 84.673 ms | 78.250 ms | 50 ms |
| Compatibility analysis, 5 MB | 499.909 ms | 459.276 ms | 250 ms |
| Compatibility composed, 100 KB | 11.559 ms | 10.920 ms | 10 ms |
| Compatibility composed, 1 MB | 115.540 ms | 109.249 ms | 200 ms |
| Compatibility composed, 5 MB | 651.690 ms | 623.903 ms | 1,000 ms |
| Native prose analysis, 1 MB | 336.593 ms | 336.331 ms | 200 ms |
| Native code composed, 100 KB | 9.888 ms | 9.888 ms | 10 ms |

Compatibility observations improve about 4–8%; native controls are effectively
unchanged. At 1 MB, compatibility gross malloc requests fall from 481 K to 409 K
(rounded exporter units). Five selected time ceilings still fail. These are
single-process exploratory diagnostics, not clean-commit acceptance. All selected
RSS ceilings hold; the largest process/descendant high water is 506.66 MiB for
the 5 MB composed compatibility case, below its 1,024 MiB ceiling. No inputs,
configuration, limits, public API or runtime dependencies change. Raw outputs,
prototype/ablation records and source/executable hashes remain in ignored
`.artifacts/lint-reference-hotspots/`. Performance acceptance and WP26 stay open.

Local validation: 647 library/spec tests pass in Debug and Release on macOS ARM /
Swift 6.4.2, including protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. All 35 frozen complete-case listings match
without sampling; six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations.
[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50258551908)
at exact source `42013858d7a331c80c0fea31ccdbd86318d047e3` has passed Linux library
tests, Linux development tools and DocC/API. The run finished unsuccessfully:
macOS ARM was cancelled without executing steps; Intel development tools ended
during benchmark allocator preparation, before tests. The job log endpoint
returned `BlobNotFound`, so the preparation failure has no confirmed cause.
These outcomes do not establish current-source macOS CI qualification.

**Exact contiguous metric provenance, merged in
[PR #88](https://github.com/kerker00/GMSetzer/pull/88) as `5026ceb`.** The merge
tree matches reviewed `ca0644d`, based on `eb28aea`. `MetricText.build`
now projects scalar ranges directly when a leaf has one source segment whose
bytes exactly equal the decoded text. This proof establishes valid UTF-8 and a
contiguous mapping without copying the source into a temporary array or
revalidating each scalar. The existing projection budget is checked before
both paths. Changed spellings, multiple segments and invalid UTF-8 retain the
existing fallback and provenance behavior. No public API, dependencies,
configuration or acceptance budgets change.

Fresh-process Release diagnostics on Apple M2 / Swift 6.4.2 compare the base
source with this local implementation. All six frozen input inventories match:

| Scope | Base p50 | Local p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Native prose analysis, 100 KB | 35.160 ms | 30.802 ms | 10 ms |
| Native prose analysis, 1 MB | 356.254 ms | 315.359 ms | 200 ms |
| Native prose composed, 100 KB | 49.840 ms | 44.564 ms | 10 ms |
| Native prose composed, 1 MB | 522.191 ms | 451.150 ms | 200 ms |
| Native code composed, 100 KB | 10.150 ms | 9.601 ms | 10 ms |
| Unchanged compatibility analysis control, 1 MB | 85.328 ms | 78.053 ms | 50 ms |

The unchanged control also became faster, so these single-process observations
do not isolate a causal latency improvement or close a release gate. All four
prose timings and the compatibility control still exceed their ceilings.
Rounded gross malloc requests fall from 1,921 K to 1,775 K for 1 MB prose
analysis, and from 2,179 K to 2,033 K for composed prose; the unchanged control
remains at 409 K. All selected RSS ceilings hold (largest process high water:
162.86 MiB for composed prose at 1 MB, below 512 MiB). These are exploratory
diagnostics, not the clean-commit 105-repeat acceptance campaign. Source and
executable identities, raw measurements, CPU sample and SHA-256 manifest remain
in ignored `.artifacts/exact-metric-provenance/`.

Two regressions cover combining marks, multibyte scalars, nonzero offsets,
entity spelling changes, raw exact text and invalid UTF-8 provenance. Local
Debug and Release validation passes 649 library/spec tests, retaining all
protected 652 CommonMark and 672 GFM IDs. All 29
development-tool Release tests pass; all 35 frozen complete-case listings match
without sampling, six DocC archives build with warnings treated as errors and
the frozen API check passes at 1,545 declarations.
[Minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50290344933)
completed successfully at exact source `ca0644de38540f781049bb18e8a985d8b7856980`:
all five jobs passed, covering library Debug/Release on macOS ARM and Linux,
development/maintenance tools on Intel macOS and Linux, and DocC/API. This
supersedes the incomplete macOS qualification of PRs #86–87 for the current
source. Performance acceptance and WP26 remain open.

**Native prose overhead, local implementation, 18 December 2026.**
Branch `perf/native-prose-costs` starts at `8bc9575`. A fresh CPU sample of the
unchanged 1 MB native-prose analysis case identifies three avoidable costs:
repeated message reconstruction, extension-name checks on ordinary nodes and
repeated word folding. The local change addresses those specific paths:

- The message renderer appends literal spans and slices placeholder names;
  templates without placeholders return their original text. Delimiters retain
  Swift `Character` semantics, including combining marks. Argument lookup,
  decimal integers, nonrecursive replacement and legacy malformed-template
  rendering stay unchanged; catalog validation still rejects malformed templates.
- Flavor compatibility switches on node data, examining extension namespaces
  only for custom nodes. Ordinary nodes cannot have extension kinds; built-in
  table/task/strikethrough/link handling and custom namespace matching stay intact.
- Conciseness and word repetition reuse folded words within each rule call,
  capped at 256 entries and 16,384 scalar values; keys over 4,096 UTF-8 bytes
  are not retained. Overflow computes the original result without caching.
  Keys use byte equality, so composed/decomposed spellings remain distinct
  under the existing scalar policy even when String hashing collides for them.
  Cache lifetime is one rule invocation; cancellation/work/match budgets remain
  unchanged. No public API, dependencies, input contracts or ceilings change.

Focused Release diagnostics on Apple M2 / Swift 6.4.2 compare the base source
with the combined local implementation, without competing own builds. All six
frozen inventories match:

| Scope | Base p50 | Local p50 | Approved limit |
| --- | ---: | ---: | ---: |
| Native prose analysis, 100 KB | 30.540 ms | 28.361 ms | 10 ms |
| Native prose analysis, 1 MB | 315.621 ms | 299.106 ms | 200 ms |
| Native prose composed, 100 KB | 44.532 ms | 42.205 ms | 10 ms |
| Native prose composed, 1 MB | 452.985 ms | 434.110 ms | 200 ms |
| Native code composed, 100 KB | 9.593 ms | 9.241 ms | 10 ms |
| Compatibility analysis control, 1 MB | 77.857 ms | 77.005 ms | 50 ms |

Observed prose medians improve about 4–7%, while the compatibility control is
about 1% faster. These are exploratory fresh-process diagnostics, not the
clean-commit acceptance campaign or proof of a precise causal percentage.
Two additional fresh-process 1 MB prose-analysis medians are 294.126 and
292.815 ms, with identical frozen inventories and executable/source hashes.
All four prose time ceilings and the compatibility ceiling remain exceeded;
the code case was already below its ceiling. Gross malloc requests for 1 MB
prose analysis fall from 1,775 K to 1,639 K and composed prose from 2,033 K to
1,897 K (rounded exporter units); the control stays at 409 K. All selected RSS
ceilings hold; the largest process high water is 167.08 MiB for composed prose
at 1 MB, below 512 MiB. No new release gate is claimed closed.

Four regressions cover message UTF-8 and placeholder behavior, all five custom
namespaces and allowed-extension filtering, Unicode word folds and capacity
fallback. Final-source local validation passes 653 library/spec tests in Debug
and Release, retaining all protected 652 CommonMark and 672 GFM IDs; all 29
development-tool Release tests pass. Six DocC archives build with warnings as
errors and the frozen API check passes at 1,545 declarations. Minimum-Swift/
macOS/Linux CI is pending. Performance acceptance and WP26 remain open. Raw CPU
samples, intermediate outputs, measurements and source/executable identities
with a SHA-256 manifest stay in ignored `.artifacts/lint-message-rendering/`.

**Projection reuse experiment, rejected after measurement (base `52646f2`).**
A local prototype let later text requests reuse completed `MetricFacts.blocks`
beyond the separate 4,096-entry admission cache, using binary lookup without
raising cache limits or adding an index. The prototype passed 656 library/spec
tests in Debug and Release (including both existing projection regressions),
six DocC archives and the 1,545-declaration API check. Three additional tests
covered storage reuse, tied offsets, cancellation and failed metric construction.

Paired fresh-process Release diagnostics on Apple M2 / Swift 6.4.2 compared
hash-verified preserved `52646f2` executables with the prototype after all builds
finished. All six frozen inventories matched and selected RSS ceilings held.
Native-prose analysis at 1 MB was 285.999 versus 285.737 ms, with identical
1,639 K gross malloc requests; composed prose was 436.208 versus 432.013 ms,
with identical 1,897 K requests. Controls also varied. No material speedup or
allocation reduction is established, and the 200 ms limits still fail. The
initial reference run overlapped a test build and is excluded.

The review's ordering assumption was incorrect: rules run sorted by ID, so
cross-file duplicate checking precedes metric construction in this workload.
Reusing completed metrics therefore does not remove its earlier projection work.
The prototype and its added tests were removed; runtime/test sources are restored
to `52646f2`. The next architectural candidate is separating decoded projection
from eagerly derived word/sentence/character metrics, preserving rule order and
all limits. No performance gate closes. Prototype patch, logs, paired outputs
and identities remain in ignored `.artifacts/reuse-metric-projections/`.

**Separate text projection and metric statistics, local experiment (base `b454992`).**
On branch `perf/native-prose-costs`, `MetricText.Projection` contains only scalar
provenance and decoded spelling. The existing bounded cache retains projections;
workspace duplicate checking consumes those directly. Metric consumers construct
full `MetricText` values sharing the projection buffers and applying the original
word, sentence and grapheme algorithms. This uses value types without a new
per-projection reference object. Cancellation and projection/work budgets,
cache admission limits, public API and runtime dependencies stay unchanged.
A regression covers shared projection buffers, Unicode/graphemes, apostrophes,
decimals, sentence marks and copies. An earlier reference-object variant showed
no material speed benefit and slightly more allocations; it is excluded.
Local final-source validation passes 654 library/spec tests in Debug and Release,
including all protected 652 CommonMark and 672 GFM IDs; six DocC archives build
with warnings as errors and the frozen API check passes at 1,545 declarations.
All six frozen inventories match in paired Release diagnostics on Apple M2 /
Swift 6.4.2, with no competing own builds and all selected RSS ceilings holding
(largest observed process high water in the first comparison: 168.81 MiB).
At 1 MB, rounded gross malloc requests fall from 1,639 K to 1,613 K for prose
analysis and 1,897 K to 1,872 K for composed prose. The first paired p50s were
289.145 to 279.183 ms for analysis and 431.227 to 464.519 ms for composed;
compatibility control varied from 142.344 to 88.998 ms. A second paired check
observed 322.961 to 309.854 ms, 462.422 to 469.762 ms and control 88.474 to
86.901 ms respectively. The host/control variation prevents a precise causal
latency claim, and both observed composed comparisons are slower. The time
tradeoff remains unresolved despite lower allocations; all prose ceilings still
fail. This is a local refactoring experiment, not a merge recommendation or
performance acceptance. Minimum-Swift/macOS/Linux CI is pending. Before proposing
merge, repeat affected comparisons under stable host conditions and investigate
any persistent composed regression. Raw variants, logs and identities stay in ignored
`.artifacts/lazy-metric-statistics/`. Performance acceptance and WP26 remain open.


**Native Linux follow-up, 18 December 2026, exact source `a805d3c`.**
On the owner's existing dedicated CachyOS Linux x86_64 host (Core i5-6600K,
32 GB RAM, Swift 6.4.3), all 654 library/spec tests pass in Debug and Release,
including the protected CommonMark/GFM IDs. Source archives were verified against
the transferred files after execution; effective development dependency pins
match between baseline `b454992` and the refactoring. No code adaptation was
needed for Linux.

Six frozen cases were measured three times per revision in fresh processes,
after all builds finished. The second repetition reversed before/after order.
All 36 inventories match. These are medians of the three process p50s:

| Scope | Baseline | Refactoring |
| --- | ---: | ---: |
| Native prose analysis, 100 KB | 35.750 ms | 35.521 ms |
| Native prose analysis, 1 MB | 383.517 ms | 378.274 ms |
| Native prose composed, 100 KB | 53.936 ms | 53.740 ms |
| Native prose composed, 1 MB | 590.873 ms | 582.484 ms |
| Native code composed, 100 KB | 12.173 ms | 12.190 ms |
| Compatibility analysis control, 1 MB | 105.447 ms | 106.168 ms |

Both 1 MB prose scopes are faster in all three pairs, with a modest observed
improvement of about 1–2%; the Mac composed slowdown is not reproduced on this
host. Rounded gross malloc requests fall from 1,703 K to 1,678 K for analysis
and 1,998 K to 1,972 K for composed prose; the compatibility control stays at
419 K and varies about 1% in time. The largest observed process/descendant RSS
high water is 183.41 MiB. Linux memory is collected with Python's child resource
usage because GNU time is unavailable; benchmark timing comes from the same
BenchmarkTool metrics. These additional Linux comparisons do not substitute for
the frozen M2 release-acceptance campaign or establish minimum Swift 6.2 CI.
The original M2 time goals and final-source CI remain open. Raw archives, logs,
source/binary verification, per-process results and SHA-256 manifest stay in
ignored `.artifacts/powerg5-metric-statistics/`.

**WP25d3c workspace preparation, 12 December 2026 (merged in PR #77 as `2c47a19`).**
Branch `bench/lint-workspace-wp25d3c` starts at `a94c031`, retaining the preceding
release-plan documentation commit above local `origin/main` (`4c79304`). This
packet changes development tools and this handbook; library runtime/API,
single-document inputs, previous timing contracts and limits are unchanged.

`WorkspaceLintWorkload` independently generates `workspace-ring-v1`, a closed
ring with unique frontmatter IDs, one heading/fragment destination per document,
one navigation entry per document, one supplied reachable HTTP receipt, and two
authoritative generated bodies per document. Includes copy the next document's
heading range; build bodies use supplied exact output and current whole-source
input identities. No files are discovered and no HTTP requests or builds run.
The first document deliberately links to `missing.md#absent`.

| Documents | Source bytes | Parse nodes | Dependency edges | Expected findings | Completeness |
| --- | ---: | ---: | ---: | ---: | --- |
| 1,000 | 142,480 | 14,003 | 4,001 | 1 workspace, 0 document | Complete |
| 10,000 | 1,474,480 | 140,003 | 40,001 | 1 workspace, 0 document | Complete |

This profile explicitly enables six rules: cross-file links, unique frontmatter
(`fields: ["id"]`), external-link status, site-navigation targets, include sync
and build-section sync. Other options retain catalogue defaults. It exercises
graph, metadata, anchors, supplied receipts and generated comparisons at scale;
it is not all-native, all-workspace-rule, exhaustive option, large-body or
adversarial graph coverage. Catalog/TOC, duplicate prose, filenames and composed
services remain separate coverage decisions in WP25d3e. Default limits remain
10,000 documents, 256 MiB supplied bytes, 10,000 findings per document, and all
internal graph/derived-fact limits remain intact.

`WorkspaceLintQualificationProbe` accepts only `--list` or `--preflight` with
`--documents 1000|10000 --output <new-directory>`. List mode generates and verifies
frozen inputs but does not parse/analyze or claim eligibility. Preflight parses
and requires diagnostic-free input, complete reports, no skipped rules/directive
or coded issues, exactly the deliberate cross-file finding at document zero,
and the frozen dependency graph. Both modes reject changed input byte counts or
SHA-512 identities; preflight also rejects changed graph SHA-512. Length-prefixed
key/source bytes are exported as `inputs.bin`, with per-document hashes/ranges
and configuration in `inventory.json`; `graph.json` records exact sorted edges.
These are correctness/list runs with zero timing samples.

Future measurement boundaries are explicit: generation/loading, parsing and
exported-corpus fingerprinting are setup. The workspace operation begins with supplied context,
resource/navigation facts and build-receipt construction (including its source
snapshot hashing) in `snapshot`, then
includes analyzer preflight, internal indexes, lazy graph/metadata/anchor facts,
rules and report construction. There is no separate public index-build API;
do not label this analysis-only over prebuilt indexes. Each iteration constructs
a fresh snapshot and analyzer state; eligibility checks must be reported as
driver overhead. Source/parse ownership remains retained throughout an iteration.
The preflight's exported framing, hashing and JSON allocations are excluded from
future operation timings.

For peak RSS, the future approved campaign must use a fresh process for each
case/sample with `/usr/bin/time -l` on macOS (maximum resident set size in bytes)
or `/usr/bin/time -v` on Linux (maximum resident set size in KiB, converted to
bytes). Retain raw output, exit status, environment and source/binary/input
hashes. This is **whole-process peak**, including loading, parsing, retained
sources and reports, rather than incremental analyzer memory. Report a separate
setup-only process as a baseline; never subtract high-water marks to infer
incremental memory. Latency repeats, workspace time/RSS acceptance ceilings and
measurement authorization remain WP25d4 decisions; no RSS or latency verdict
is established here.

Validation on macOS arm64 / Swift 6.4.2: five targeted corpus tests pass,
covering exact ring edges/finding, missing HTTP receipt/partial inventory,
changed generated output, duplicate metadata/changed anchors and document-limit
rejection. Release probe build and both sizes' real preflight/list modes pass;
Python hashlib independently checks every exported source hash, the aggregate
framing and graph hashes, and list/preflight identities agree. The
[preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3c-preparation.json)
retains source/binary identities, summaries and compressed inventories/logs.
Root library suites, full tool suites, DocC/API, minimum Swift 6.2 and Linux
were not rerun. No Tools transfer, installation, timing campaign, CI dispatch,
push, PR, tag or publication occurred.

```sh
swift test --package-path Tools --filter WorkspaceLintWorkloadTests
swift build --package-path Tools --configuration release --product WorkspaceLintQualificationProbe
Tools/.build/release/WorkspaceLintQualificationProbe --list --documents 1000 --output /private/tmp/new-workspace-list-1000
Tools/.build/release/WorkspaceLintQualificationProbe --preflight --documents 10000 --output /private/tmp/new-workspace-preflight-10000
```

**WP25d3d fix preparation, 12 December 2026 (merged in PR #77 as `2c47a19`).**
On the owner's instruction to continue, this separate tool packet is added to
the active `bench/lint-workspace-wp25d3c` checkout, preserving the workspace
packet. Both packets merged in PR #77 (`2c47a19`). Earlier receipts retain the exact
source/manifest identities at their own checkpoint; the d3d receipt identifies
the combined development manifest and new fix sources. Runtime Sources, root
manifest/Tests, API and existing timing definitions are unchanged.

`FixLintWorkload` generates `fix-transactions-v1`. Advisory plan inputs are 100
or 1,000 ASCII documents, each with two single-space removals offered by the
native trailing-spaces rule. Source sizes are 2,280/24,780 bytes; each document
has a heading and a body line, and deliberately lacks a final newline. Its
expected transformed bytes are independently generated. Parser/analysis setup
must be complete, diagnostic-free and produce exactly two proposals per file.

| Plan control | Selected proposals at N documents | Retained edits | Skips | Conflicts / application |
| --- | ---: | ---: | --- | --- |
| Clean | 2N | 2N | 0 | No conflicts; every output matches |
| Exact duplicate | 2N + 1 | 2N | 1 duplicate | Output equals clean plan |
| Native EOF conflict | 2N + 1 | 2N − 1 | 2 conflict | 1 conflict; application throws `conflict` |
| Inconsistent supplied identity | 2N + 1 | 2N − 2 | 3 stale | `incomplete-context`; application throws `incomplete-plan` |

The conflict comes from a real final-newline proposal on the first document:
its insertion at EOF touches the trailing-space deletion. No custom diagnostic
or internal initializer is used. A second stale-input control changes an
**unedited** byte in the last supplied document after a clean plan is prepared;
application throws `stale-snapshot`, with every caller-owned input unchanged.
Whole-plan validation happens before transformed values are returned.

Fix-all uses a separate single-document, CommonMark/default-parser scope:

| Fix-all input | Paragraphs | Source bytes | Accepted rounds | Applied transactions | Final result |
| --- | ---: | ---: | ---: | ---: | --- |
| Whitespace | 100 / 1,000 | 1,290 / 13,890 | 1 | 100 / 1,000 | `converged`, no findings |
| Replacement chain (`foo` → `bar` → `baz`) | 100 / 1,000 | 1,590 / 16,890 | 2 | 200 / 2,000 | `converged`, no findings |
| Replacement cycle (`foo` → `bar` → `foo`) | 100 / 1,000 | 1,590 / 16,890 | 1 | 100 / 1,000 | `repeated-state`, 100 / 1,000 findings retained |

The chain/cycle explicitly allow review-required replacements, without granting
other consent categories. The maximum is three rounds, within the unchanged
library limit. A one-round chain control stops at `round-limit` with a fresh
report and all remaining findings; denying review permission stops without
changing bytes and skips every proposal. Cyclic/limited/stale/conflicted cases
are expected-refusal controls, never successful convergence or performance
acceptance. Safe whitespace and the completed chain also have small-scale
idempotence checks.

`FixLintQualificationProbe` accepts only `--list|--preflight --output <new-dir>`.
It loads the bundled [frozen contract](../Tools/Sources/FixLintQualificationProbe/fix-contract.json),
with 16 cases covering both sizes. Canonical length-prefixed UTF-8 fields bind
ASCII source keys/bytes, ordered plan edits and exact replacements, snapshots,
skips/conflicts and fix-all history. Preflight checks exact plan/output/history
SHA-512 and all expected counts/termination results against that contract;
list mode checks input/configuration metadata and declares `listed-only`, without
planning, application or fix-all. It does parse/analyze the plan inputs as
selection setup. Exported `.bin`/`.md` data permit independent hash verification.
No list result is declared a timing or completeness pass.

`FixLintBenchmarks` registers eight measured-case candidates, separately for
each size: clean planning, clean application, whitespace fix-all and chain
fix-all. Registration performs one correctness preflight; `benchmark list` does
not sample. Setup loads/generates inputs and configurations. For **planning**,
parsing, initial analysis, selections and source fingerprints are also setup;
the operation is `LintFixPlanner.plan` plus driver eligibility checks. For
**application**, the clean plan is setup; the operation includes validation of
all whole-source identities/edit boundaries/expected bytes, application and
returned dictionaries/arrays plus exact-output checks. For **fix-all**, initial
parse/analysis, snapshot hashing, each plan/application, semantic verification,
candidate reparses/reanalysis and final fresh report all belong to the operation.
Only generation/configuration and expected-output construction are setup.
All three scopes retain their input ownership. Per-iteration correctness checks
are driver overhead included in the eventual reported cost; JSON export and
qualification fingerprinting are outside sampling.

These are bounded cost cases, not MB-scale document, worst-case conflict graph,
all-rule/option, malformed-byte or workspace fix-all coverage. No new runtime
fixes or automatic I/O are added. Gross allocator traffic is not peak RSS;
the fresh-process RSS protocol above also applies here. Integration with the
source-scoped direct measurement driver, minimum Swift 6.2/Linux checks, case
selection and numeric time/RSS budgets remain WP25d3e/d4 work. No allowance or
performance ceiling is changed.

Validation: on macOS arm64 / Swift 6.4.2, nine targeted tests in two suites pass
(four fix-test functions, including seven parameter cases, plus five workspace
tests). Release probe preflight/list, eight real benchmark registrations and
independent exported-byte/hash checks are recorded in the
[preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3d-preparation.json).
No sampling, source transfer, Linux/minimum-Swift validation, CI dispatch,
push, PR, tag or publication occurred. Root/full Tools suites and DocC/API
were not rerun for this development-only change.

```sh
swift test --package-path Tools --filter 'FixLintWorkloadTests|WorkspaceLintWorkloadTests'
swift build --package-path Tools --configuration release --product FixLintQualificationProbe
Tools/.build/release/FixLintQualificationProbe --list --output /private/tmp/new-fix-list
Tools/.build/release/FixLintQualificationProbe --preflight --output /private/tmp/new-fix-preflight
swift package --package-path Tools benchmark list --target FixLintBenchmarks
```

**WP25d3e coverage review, 12 December 2026 (local; decisions open).**
This is a scoped, read-only review of the proposed measurement matrix and its
retained execution evidence. It changes no runtime, corpus, contract, budget,
benchmark registration or executable driver. The active branch and uncommitted
d3c/d3d preparation are preserved. The
[coverage report](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e-coverage-review.json)
binds the reviewed files/receipts and separates preparation from measured
acceptance. **The matrix is not ready for a campaign; WP25d3e remains open.**

| Scope | Existing preparation / execution | Missing evidence before its intended acceptance |
| --- | --- | --- |
| Legacy controls | Nine `mixed-v1` off/legacy/recommended registrations and historical WP10 measurements. The old 5 MB recommended report is partial. | Retain controls and old identities; they cannot close a current complete-input gate. |
| Recommended GFM | Three complete `lint-full-gfm-v1` candidates: 100,395 / 1,000,081 / 5,000,249 bytes, 1 / 18 / 91 findings. Registered, frozen and guarded by the direct driver. | Explicit scope adoption and fresh approved measurements against 5 / 50 / 250 ms additional analysis. Footnote/frontmatter conditional rules do not execute in this GFM-only source. |
| Recommended extension content | Correctness fixtures exist, but no dedicated scaled timing input in `LintBenchmarks` executes both conditional recommended members. | Add a separately named, frozen frontmatter/footnote case, including expected active rules, findings, parser/context identity and complete reports. Do not infer this coverage from extension registration alone. |
| Native default prose | All 168 IDs selected with supplied schema, tokenizer and workspace context. 100,324 / 1,000,130 bytes complete at 995 / 9,739 findings; 5,000,167 bytes reaches the finding cap and skips bounded services. | Small cases lack timing registrations/driver mode. The 5 MB prose distribution is not an eligible complete native case; resolve its bounds or obtain a precise compatible release-boundary decision. |
| Native code-heavy | Three complete registered/guarded candidates at 100,048 / 1,000,036 / 5,000,032 bytes, each 174 findings. | Supplementary scope adoption and measurements only. The 5 MB case is approximately 99.7% opaque code payload; it cannot replace prose, extension-content or exhaustive option coverage. |
| Footnote projection | The unchanged native control reports `incomplete-context`: `paragraph-indentation` is unsupported and `unused-suppression` records an incomplete run. Reproduced by one focused test during this review. | Implement/test the projection or explicitly decide its rule-specific release boundary. Quotes/lists inside footnotes have additional documented geometry boundaries; fixing this one control does not prove all combinations. |
| Markdownlint compatibility | WP24 retains 1,336 matching observations for the separate 53-rule `markdownlint-0.42.2` profile. | No dedicated compatibility timing corpus, registration or guarded direct-driver mode exists. Reference parity is correctness evidence, not latency evidence. Freeze native execution of that exact profile separately. |
| Workspace | Local d3c preflights complete for 1,000/10,000 documents, 4,001/40,001 edges and six selected rules; input/graph hashes and RSS protocol frozen. | No workspace benchmark target/registration, source-scoped sampling driver or RSS execution yet. Review expensive omitted families such as duplicate prose and TOC/catalog comparisons separately; six selected rules are not full workspace-rule coverage. Time/RSS budgets remain unset. |
| Advisory plan/application | Local d3d freezes 100/1,000 documents, 200/2,000 clean edits, duplicate/conflict/stale controls and exact output. Four positive benchmark registrations list successfully. | Bind each future process to frozen selections/plan/input/output identity and a clean source using a dedicated guarded runner. Set scoped time/RSS budgets; expected refusals remain controls. |
| Fix-all | Local d3d has four positive whitespace/chain registrations plus cycle, round-limit and review-policy controls; output/history hashes are frozen. | Guarded sampling integration and scoped budgets. The 1.3–16.9 KB workloads are bounded cost cases, not the 5 MB all-services gate or exhaustive fix behavior. |
| Composed services | `ParserBenchmarks` has `editor snapshot`: CommonMark parse, tree/position indexes, outline and the three legacy `NativeAnalyzer` rules. | It contains neither recommended 1.1 lint, all-native lint nor the markdownlint profile. Freeze explicit composed profiles and included services over identical bytes, with fresh complete reports and 10 / 200 / 1000 ms goals. Do not add independent medians or count the legacy snapshot as 1.1 composition. |

The recommended and composed ceilings remain independent. Native, workspace
and fix operations need explicit scoped budgets before measurement; this review
assigns no new numeric ceilings. The existing parser goals and M2 allowance
also remain unchanged. List-only/preflight evidence does not close L11-G06.
All-rule selection is not exhaustive option or grammar coverage; correctness
fixtures/reference comparisons and representative performance inputs serve
different purposes.

The native prose failure has **separate causes**. Its repeated input generates
many real default-profile findings; at 5 MB the retained first 10,000 findings
are `flavor-compatibility` findings. Withholding findings, disabling that rule,
changing defaults or raising the cap would change the contract. Keep that
overload input as a negative control. A separately reviewed prose distribution
with fewer genuine findings would still have to address the independently
reported paragraph-projection, schema-validation and metric-block bounds.

The current source explicitly caps aggregate duplicate-paragraph projection at
1,000,000 bytes (`WorkspaceFacts`); `MetricFacts` caps block roots at 100,000 and
aggregate projected bytes at 1,000,000. Native schema validation is bounded by
`LintDataLimits` (including 65,536 bytes, 10,000 nodes and 100,000 checks), and
`metadataSchema` constructs the supplied document's headings instance before
validation. The retained report says `limit-exceeded`; it does not identify
which schema counter fired, and this review does not guess. These are explicit
work/support boundaries, not evidence that the whole analyzer crashed. A
correction needs a bounded algorithm/design with semantic and limit tests;
editing constants or evading the counters is not an optimization.

The footnote boundary is also deliberate in the current code:
`metricParagraphIndent` rejects paragraphs with a footnote-definition ancestor
before it computes physical columns. The descriptor and package guide disclose
this limitation. A correction must use original-byte container geometry, retain
source provenance, handle list/quote nesting, tabs and line endings, and withhold
edits when a tab/boundary cannot be represented safely. Existing quote/list
footnote boundaries must remain explicit until separately addressed. Preserve
old control inputs/hashes and historical receipts; a corrected implementation
gets new execution evidence and revised expectations, rather than rewriting the
old partial receipt as a pass.

Recommended bounded follow-up order:

1. Prepare the footnote paragraph-projection correction with independently
   authored positive/negative/container cases, fix-policy/boundary checks and
   the original retained control. Review related quote/list cases separately.
2. Resolve a bounded native-prose design and representative complete workload.
   Retain the finding-overload control and all existing allowances; document
   any necessary product-boundary decision for the owner instead of assuming it.
3. Add separate recommended-extension, markdownlint-profile and composed
   preparations. Freeze exact parser/rule/context/options/services and bytes;
   compare each to its actual gate, keeping old controls intact.
4. Register the frozen workspace cases, decide representative coverage for its
   omitted rule families and finish workspace/fix direct-driver guards. Reuse
   the frozen d3c/d3d data; retain declared scope differences.
5. On clean committed preparation, validate new Tools with minimum Swift 6.2
   and Linux under the existing host/CI constraints; any PowerG5 Tools transfer
   still needs separate consent. Reconcile platform evidence after runtime changes.
6. Only after every required scope has an eligible case or an explicit compatible
   boundary, obtain adoption of the exact matrix, workspace/native/fix time/RSS
   budgets and campaign authorization in WP25d4. Sampling and release remain later.

Validation actually performed here: source/benchmark/driver inspection, receipt
and contract cross-checks, exact eight-name comparison with the retained d3d
Release listing, and one existing footnote-control test passing on macOS arm64 /
Swift 6.4.2 (it asserts the current unsupported status). Root Sources, Tests,
manifest and frozen API Git objects match the recorded d3a runtime and have no
tracked diff. This is source-identity corroboration of old evidence, not a new
full-suite/spec/API or latency result. The latest remote branches, PRs, CI,
release and Package Index were not refreshed in this targeted review. No fresh
benchmarks, stress series, Linux execution, runtime correction, push, PR or
publication occurred. No release-boundary exception has been approved.

##### Footnote paragraph-projection correction

On 12 December 2026 the owner requested implementation of the first WP25d3e
correction. It merged with the workspace/fix preparation in PR #77
(`2c47a19`). The preceding coverage report is a
historical **pre-correction** snapshot; its footnote observation is superseded
by the new execution receipt below, not edited retroactively into a pass.

`paragraph-indentation` now checks built-in footnote paragraphs instead of
rejecting every definition. `FootnoteParagraphGeometry` walks AST-proven
ancestors, caches opening/padding facts and replays footnote/list/quote prefixes
in original source columns. Footnotes retain their four-column continuation
padding; list padding derives from the actual opening spelling, including empty
markers, ordered/task items, nested definitions and physical tab stops. Lazy
list/quote continuation prefixes do not count as extra indentation.

Only excess original whitespace is proposed for removal. A tab shared between
structural and excess columns receives a finding without a replacement. Every
proposal remains review-required with independent `reflow` consent, and planner
application still validates the entire snapshot. Unknown host-defined container
subtrees remain opaque in the shared facts; mismatched known-definition geometry
is explicitly unsupported. A custom prefix is not assumed removable. The existing 2,000,000-step metric budget and cancellation
checks bound ancestor/prefix scans. No parser dependency, Foundation import,
runtime dependency, public signature, finding allowance or timing ceiling is
added or widened. The dedicated list/quote rules' footnote limitations remain.

The original `footnoteControl()` bytes and the old WP25d3a/d3b/d3e evidence are
retained unchanged. Its current expectation is complete analysis without skips,
directive errors or coded workspace issues; the native qualification probe now
enforces that expectation. The standalone rule fixture also keeps its original
input, replacing the former unsupported outcome with the expected line-two
finding. The 5 MB prose finding/projection/schema/block limits remain unresolved.

Tests cover fourteen correction shapes with LF/CRLF/CR, a BOM and token collection
both off/on (84 combinations), required/lazy/empty-marker prefixes, nested
footnotes/list/quote/task containers, escaped Unicode labels, partial tabs,
invalid original UTF-8, budget/cancellation and unknown custom containers.
Checks include exact output bytes, footnote HTML equivalence, complete reanalysis,
review/consent denial, scalar/CRLF edit boundaries and whole-snapshot stale-input
rejection. The
[execution receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e1-footnote-correction.json)
records actual final checks and source identities. Historical benchmark receipts
retain their original runtime hashes; they are not performance evidence for this
changed runtime. Minimum Swift, Apple builds, independent-client and measured
acceptance evidence must be reconciled in the final-source qualification.

Final local validation on macOS arm64 / Swift 6.4.2 passes in Debug and Release:
586 tests in 59 suites plus 13 specification/corpus tests per configuration,
protecting every baseline ID. Thirteen selected development-corpus tests in
four suites and all 111 maintenance-tool tests in twenty suites pass. All six
DocC archives build with warnings as errors; the frozen 1.0 API check passes
with 1,540 current declarations across six modules. The Release native preflight
rechecks all 168 small-input rule configurations, unchanged combined prose
reports and the retained 1,388-byte footnote input: still 23 findings, now
`complete` with no skipped rules. Independent SHA-256/SHA-512 checks bind every
input to the original WP25d3a bytes, including the still-partial 5 MB prose case.
The three unchanged native code-heavy registrations also build/list against
the corrected runtime. The direct driver validates their frozen contract with
`listed-only` status, unchanged source/binary hashes and no measured cases.

PowerG5 initially timed out; after the owner confirmed it was available, the
configured alias reached existing CachyOS / x86_64 / Swift 6.4.3. Automatic
approval review rejected an archive that also contained ledger/licence files.
The narrower `Package.swift`/`Sources`/`Tests` archive was approved: 233 files,
SHA-256 `cb5e59c5e7f57eee33f4f7ef35036fccae7514330958db273735e813b0114bec`,
verified on both hosts before extraction into a fresh task directory.

Linux Debug and Release now cover all 586 tests in 59 suites plus 13
specification/corpus tests per configuration. Three initially excluded
ledger-reading tests (catalogue inventory, accepted-alias agreement and the
168/53 rule/profile check) passed separately in both configurations after the
owner explicitly authorized the unchanged 149,846-byte ledger file. Its SHA-256
`a375b7c9c9d78ac498602ec116ac7ade8bd6bdaa18e9d8b09eb3d6b7fbb19c79`
matches on both hosts. No Linux checks remain excluded. No licence files, Git
data, Tools or credentials were transferred. No install or new execution
environment was started. Minimum Swift 6.2 and final-source Apple/client checks
remain open. This change includes no sampling campaign, push, PR, tag or
publication. Build/test durations establish no latency or RSS verdict.

##### Structural section facts correction

On 12 December 2026 the owner requested the next bounded native-prose step.
WP25d3e2 isolates `empty-section`'s structural work from
unnecessary paragraph projection. It does not change schema validation,
duplicate-paragraph processing, finding retention, input bytes or acceptance
ceilings. It merged alongside the previous preparation and footnote correction
in PR #77 (`2c47a19`).

Previously, `empty-section` requested full `MetricFacts`: all paragraph/heading/
table-cell roots, scalar/word projections, section titles/ranges and body starts.
The frozen 5,000,167-byte native input exceeded the projection-root allowance,
so this purely structural rule was skipped before it could inspect body presence.
`MetricSectionFacts` now independently builds the shared heading ranges/titles
and sorted body-block starts. A first-start binary search replaces the old
two-search/count-prefix presence query. Prose metrics reuse the immutable section
array and keep their original projections and word-count prefixes; no per-section
body rescan, reparsing or consumer-side preprocessing is introduced.

The shared snapshot owns two independent `Result` caches. A failed prose
projection does not prevent structural analysis; successful structure lookup
does not bypass prose limits. Section preparation keeps at most 100,000 headings
and 100,000 contributing body blocks, bounds cumulative heading source/title
bytes at 1,000,000 and charges title bytes, ancestor-stack work and AST visits
to the existing 2,000,000-step metric budget, reserving one step per section
for the subsequent empty-section queries within that same ceiling. Full prose still caps its combined
paragraph/heading/table-cell roots at 100,000 and projected bytes at 1,000,000.
No numeric limit increases. Unknown custom subtrees, code/opaque body presence,
comments/reference-only emptiness, nested ranges and `include_subsections` retain
their previous semantics. Cancellation/errors remain explicit. All index
construction and checks belong inside future analysis timing scope.

Six new test functions (seven invocations, including the two count-limit kinds)
cover genuine prose above 1 MB, more than 100,000 projection roots with admissible
heading/body counts, independent cache failures in both request orders, a manual
nested-section oracle and direct-scan comparison, shared prose word counts,
exact/over-limit heading bytes, unchanged heading/body count ceilings and
cancellation. Existing layout/prose, footnote, reference and specification tests
remain part of validation. No public API or runtime dependency is added.

The Release native preflight reproduces the original five input hashes. Its
168 individual audits, 100 KB / 1 MB findings (995 / 9,739) and complete retained
footnote control (23 findings) are unchanged. The 5 MB report remains explicitly
partial at 10,000 findings; its `empty-section` skip is removed, leaving
`cross-file-duplicate-content`, `document-schema` and `unused-suppression` skips.
A separate analysis of that same already-parsed 5 MB input with only
`empty-section` enabled must complete with no findings, skips or coded issues.
This removes one unnecessary dependency; it is not complete all-native prose
acceptance and does not replace the retained overload control with code-heavy
content or raise a ceiling.

The [execution receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e2-section-facts.json)
records actual validation, source/binary/input identity and the precise changed
report. Prior WP25d3a/d3e1 receipts keep their original runtime hashes and statuses.
Final current-toolchain validation on macOS arm64 / Swift 6.4.2 and Linux
x86_64 / Swift 6.4.3 passes 592 tests in 60 suites plus 13 specification/corpus
tests per configuration in both Debug and Release (605 total each). All 652
CommonMark/672 GFM baseline IDs remain protected. The thirteen selected Tools
corpus tests (including the isolated frozen 5 MB check) and 111 maintenance
tests pass. Six DocC archives build with warnings as errors; the frozen 1.0 API
check passes at 1,540 current declarations. Independent hashlib checks preserve
all five WP25d3a input byte counts and SHA-256/SHA-512 values; the only report
change from d3e1 is the intended removal of the 5 MB `empty-section` skip.
The three existing native code-heavy registrations build/list on the final
runtime; their direct driver validates the unchanged frozen inventory with
`listed-only` status, unchanged source/binary hashes and an empty measured-case
array. This is preparation evidence, not a latency or allocation verdict.

PowerG5 uses a fresh task directory and the existing toolchain. The verified
236-file source-only archive contains only Package.swift, Sources, Tests and
the previously explicitly approved unchanged ledger; no Tools, licence files,
Git data or credentials are transferred. A single subsequent Swift source
update makes the query-budget reservation explicit; its SHA-256 is checked on
both hosts before final Debug/Release runs. No new host, installation or
execution environment is introduced. Test/build durations are not latency
results, and these checks do not establish peak RSS.

No benchmark sampling, push, PR, tag or publication is part of this packet.
Minimum Swift 6.2 and final-source Apple/client/release qualification remain open.
The next separate design must address schema and workspace projection costs
without suppressing findings, weakening validation or silently changing budgets.

##### Schema node preflight

On 13 December 2026 the owner requested a reviewable checkpoint followed by a
small schema step. Five separate local commits save workspace preparation
(`d70078c`), fix preparation (`7a98012`), the historical coverage review
(`ac8db1c`), footnote geometry (`b347245`) and structural section facts
(`8f891f3`). Their source/artifact identities match the retained receipts;
historical receipts retain their original uncommitted status and documentation
hashes. These commits were subsequently pushed and merged in PR #77
(`2c47a19`); the published release is still 1.0.0.

The next WP25d3e3 change adds a necessary node-count preflight to
`document-schema`. The derived root object and headings array cost two data
nodes; each heading costs three more (object, level, text). At 3,333 headings,
even without metadata, the instance necessarily exceeds the existing 10,000-node
allowance. Analysis now stops with the existing schema-validation-stopped /
limit-exceeded unsupported outcome before materializing any heading titles for
such an instance. Cancellation is checked during both the count scan and the
remaining heading construction. The scan stops at the first certain overflow.

This is an allocation-avoidance correction, not a larger supported schema scope.
Under the bound, the same full instance still goes to the unchanged public
validator: metadata, decoded title bytes, keys, depth, checks, enum and agreements
remain subject to its existing semantics and limits. Metadata can exhaust the
shared allowance sooner; the count preflight does not certify validity. Title
projection below the heading-count bound remains eager and is not newly bounded
by this patch. No selected-field shortcut, empty headings substitution, higher
allowance, new public API or timing acceptance is introduced.

Four additional library tests cover 3,332/3,333 headings against independently
supplied public-validator data, metadata at 10,000/10,001 aggregate nodes,
65,536/65,537 UTF-8 bytes and whole-instance enum observations. The retained
5,000,167-byte native input is also tested with schema alone, independently of
its finding cap: its headings necessarily exceed the node allowance and the
schema outcome remains incomplete. The combined native outcomes remain the
same. Resolving full large-document schema coverage and workspace projection
is still separate work; mandatory release gates remain open.

Validation evidence and remaining host/toolchain gaps are recorded in the
[schema receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e3-schema-preflight.json).

On 13 December 2026 PowerG5 became reachable again. The exact node-only source
`4f0cdd2` now passes all 596 tests in 61 suites plus 13 specification/corpus tests
in Debug and Release on Linux x86_64 / Swift 6.4.3. The 239-file source-only
archive and every extracted file are SHA-256 verified before any subsequent
source update. It contains only Package.swift, Sources, Tests and the explicitly
authorized unchanged ledger; no Tools, licence files, Git data or credentials.
There are no excluded Linux checks. The original receipt retains its timeout
observation; this [Linux supplement](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e3-linux-supplement.json)
closes that execution gap for `4f0cdd2` only. No installation, new environment
or timing campaign is involved.

##### Bounded schema heading text

The WP25d3e4 correction, merged in PR #77 (`2c47a19`), bounds
heading-text materialization below the count preflight. Previously, a single
large decoded title or several titles together could be fully copied before
the validator rejected their byte total. The new internal `SchemaHeadingText`
projection reserves the known root/member names from the existing 65,536-byte
allowance, then shares the remainder across all heading titles. An over-budget
fragment is rejected before appending; no partial title or reduced instance is
passed to the schema. Original heading ranges and complete in-bound text remain
unchanged. Metadata's own key/value bytes stay subject to the unchanged final
validator; the heading reservation alone is only a necessary lower bound.

Projection retains the existing plain-text semantics: text/code strings and
space for soft/hard breaks, traversal through ordinary inline containers and
link/image children, opaque HTML/custom subtrees. Raw source bytes do not replace
decoded text accounting. A depth-sized sibling stack avoids allocating a pending
entry for every sibling. Cancellation is checked per visited node, including
within one heading. No new numeric AST-visit ceiling is introduced; existing
tree/string storage is outside this output bound. The public validator, default
limits, source ranges, full-instance enum/agreements, input corpus and finding
retention are unchanged. The retained 5 MB instance still exceeds the node bound
and is not made complete by this correction.

Seven additional library tests cover shared title bytes including an empty final
heading, metadata byte accounting, large entity/HTML source spelling with small
decoded output, LF/CRLF/CR decoded-title equivalence, nested sibling traversal
and root boundaries, opaque custom children, early overflow before a wide tail,
and cancellation within one heading. The frozen native and code-heavy inputs,
workspace/fix workloads and existing schema fixtures are checked separately.

Final macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3 Debug and
Release runs each pass all 603 tests in 62 suites plus 13 specification/corpus
tests, with no Linux exclusions. The four selected development-tool suites pass
13 tests. Six DocC archives build with warnings as errors; the frozen API check
passes at 1,540 current declarations. The rebuilt native preflight inventory
and all five retained input SHA-256 values match the preceding node-only packet
exactly; no combined finding/completeness/skip outcome is changed.

PowerG5 first validates the previously missing node-only checkpoint separately,
then verifies its entire 239-file source inventory before applying a four-file
source/test delta. All 241 final files match local SHA-256 values before the
new Debug/Release runs. Only Package.swift, Sources, Tests and the previously
explicitly authorized unchanged ledger are present in the transfer; no Tools,
licence files, Git data or credentials. Existing tools and the task's own
working directory are reused. Minimum Swift 6.2 and final-source Apple/client/
release qualification remain open. No latency or peak-RSS verdict is inferred
from test/build durations.

Final execution evidence and qualification gaps are recorded in the
[heading-text receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e4-schema-heading-text.json).
No benchmark sampling, push, PR, tag or publication is part of this correction.

##### Branch review and corrections

On 13 December 2026 the owner requested review and PR preparation for the complete
nine-commit series from current `origin/main` (`4c79304`) to `bfade8c`. The
working tree was clean. Review inventories all 165 changed paths, traces runtime
bounds/caches/cancellation/fix provenance and tool preflight/measurement contracts,
and verifies all 129 added compressed artifacts against their recorded SHA-256
values. The latest runtime, tests and documentation match the d3e4 receipt.
Root Package.swift, frozen API declarations, protected spec IDs and notices are
unchanged. This reviewed work merged in PR #77 as `2c47a19`; the latest
successful minimum-Swift CI remains historical (`305e856`, run `48781174188`).
It is not evidence for this new runtime. Published version remains 1.0.0.

Two review corrections were separately authorized. First, structural section
facts checked decoded title size only after `plainText` concatenation. Valid
host-built trees can have large semantic text with empty source ranges; the
source-size precheck therefore did not bound this intermediate output or observe
cancellation within the title. Schema and section facts now share the internal
`BoundedHeadingText` projector (renamed from `SchemaHeadingText`). Section title
fragments must fit the remaining existing 1,000,000-byte allowance before append,
and each visited title node consumes the existing preparation work budget.
Limits, title semantics, source ranges, caches and public signatures are retained.
Two additional tests cover aggregate programmatic titles at/above the limit and
cancellation during an oversized title. The latter fails on an isolated copy of
`bfade8c` with the old late limit error and passes with the correction; the
expected failing baseline log is retained separately from passing results.

Second, workspace scope prose had called all fingerprinting setup while
`snapshot` actually computes build-receipt source identities in the counted
operation. The handbook and source comment now distinguish exported-corpus
fingerprinting (setup) from build-receipt snapshot hashing (counted). No work,
input, executable behavior or timing boundary is moved to obtain a better result.

Final macOS arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3 Debug and
Release runs each pass 605 tests in 62 suites plus 13 specification/corpus tests
(618 total per configuration), with no excluded Linux checks. All 241 transferred
source/fixture files match local SHA-256 values. The transfer retains the existing
Package.swift/Sources/Tests/unchanged-ledger scope and excludes Tools, licences,
Git data and credentials. Thirteen corpus tests and 111 repository-tool tests
pass on the corrected source. Six DocC archives and the API check pass at 1,540
declarations. Fresh workspace preflights at both scales, all 16 fix controls and
the native preflight reproduce the old inventories exactly; all eight fix
benchmark registrations build/list without sampling. Initial review findings
are resolved after re-reading the changed integration paths.

Final-source checks, exact review inventory, corrected identities and remaining
qualification gaps are recorded in the
[review-correction receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3e5-review-corrections.json).
The work is now merged through PR #77 (`2c47a19`). This does not approve the
5 MB prose gate, adopt the code-heavy scope, authorize timing samples or establish
release acceptance. The verified task branch was removed and the normal checkout
returned to main after merge.

**WP25a qualification, 11 December 2026.** On
`ci/lint-minimum-swift-wp25a`, `.github/workflows/ci.yml` replaces the optimized
library-only build with `swift test -c release` for both existing OS lanes. Debug
and repository-tool tests remain, and the documentation job reports Swift and
Xcode versions before DocC/API checks. Manual/reusable triggers, read-only
permissions, pinned actions, OS matrix and timeouts are unchanged. The manifest,
protected baseline and frozen API files remain unchanged.

The [preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25a-preparation.json)
records the workflow hash, scope and local inventory. Only usable Xcode 27.2 /
Swift 6.4.2 was found in the checked local toolchain locations; swiftly lists no
installed release/snapshot toolchains, and the user `swift-latest` entry has no
Swift executable. Xcode lists macOS, iOS/device/simulator and
visionOS/device/simulator SDKs at 27.2. These are inventory observations, not
cross-build or minimum-version runtime results. No toolchain or SDK was installed.

Local validation: Ruby 2.6.10/Psych parses the workflow; checks confirm both test
configurations, the retained tool/DocC/API jobs, unchanged triggers/permissions
and pinned action commits. `swift test --disable-sandbox --package-path
Tools/SetzerTools` passes 103 tests in 18 suites on the existing Mac. The
first CI dispatch at `b3f44dc` exposed two Swift 6.2 type-checker timeouts in
`RecommendedRules.messages` and the new-frontmatter byte expression. The
correction splits both concatenations into typed sequential operations, retaining
message order and exact output bytes. The 46 focused catalog/rule/metadata tests
pass locally; the complete corrected CI matrix is the compiler regression check.
[PR #70](https://github.com/kerker00/GMSetzer/pull/70) and CI dispatch have the
owner's explicit approval. The first run was cancelled after the Linux failure
while both Mac jobs were still queued; it is not acceptance evidence.

The corrected [CI run 48781174188](https://github.com/kerker00/GMSetzer/actions/runs/48781174188)
passed all three jobs at `305e8564d4b057743498597a69a1fcdab4790b09`:

| Lane | Actual toolchain | Executed result |
| --- | --- | --- |
| macOS 26.7.3 arm64 | Xcode 26.2 (17C52), Apple Swift 6.2.3 | Debug and Release: 592 tests in 60 suites each; tools: 103 tests in 18 suites |
| Ubuntu 24.04.5 x86_64 | Swift 6.2.0 (`swift-6.2-RELEASE`) | Debug and Release: 592 tests in 60 suites each; tools: 103 tests in 18 suites |
| DocC/API, macOS arm64 | Xcode 26.2, Apple Swift 6.2.3 | Six DocC archives with documentation warnings as errors; frozen 1.0 API check: 1540 source declarations in six modules |

All 652 CommonMark and 672 GFM IDs remain protected. Swift 6.2 reports all
592 tests together; the prior Swift 6.4 receipt reported 579+13 separately.
The [execution receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25a-execution.json) retains
exact source/workflow Git objects, job steps, hashes and redacted execution logs,
including the first failure. The preparation receipt remains a historical snapshot.
Compiler output includes an unused `public import SetzerSyntax` warning in
`LintSkipMessages.swift`; documentation conversion passes its warning-as-error
check. Runner action-runtime/capacity annotations are retained as observations,
not failed checks. Evidence-only follow-ups do not rerun unchanged tested inputs.
WP25a merged through PR #70 as `dc199f5`; the tested source/workflow objects
match the merge. It remains unpublished. WP25b–d and WP26
remain open; no current 1.1 Apple target/minimum-OS, independent-client, fresh
reference or performance result is inferred from this run.

**WP25b Apple target builds, 11 December 2026.** Seven fresh Release builds at
`2a1ef33` pass with the existing Xcode 27.2 (27B52), Swift 6.4.2 and SDKs 27.2:

| Target | Architectures | Verified object platform | Verified deployment minimum |
| --- | --- | --- | --- |
| macOS | arm64, x86_64 | MACOS | 15.0 |
| iOS device | arm64 | IOS | 18.0 |
| iOS simulator | arm64, x86_64 | IOSSIMULATOR | 18.0 |
| visionOS device | arm64 | VISIONOS | 2.0 |
| visionOS simulator | arm64 | VISIONOSSIMULATOR | 2.0 |

Each lane uses `swift build --configuration release --target GMSetzer` with
explicit `--triple` and `--sdk`, building all six library modules through the
umbrella target's dependencies. Fresh per-lane scratch, cache, configuration,
security and module-cache directories remain under `/private/tmp`; SwiftPM
netrc/keychain lookups are disabled. Two independent lanes ran concurrently;
build wall times are not runtime performance measurements. No dependency,
toolchain, SDK or runtime was installed, and no signing, device/simulator launch,
tag or release occurred.

The [execution receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25b-execution.json) retains
exact commands, source objects, seven compressed redacted logs and hashes for
42 module objects and 42 binary Swift modules. `xcrun vtool -show-build` and
`xcrun lipo -archs` verify all six objects per lane against the expected device/
simulator platform, architecture, minimum OS and SDK. All tested source, Tests,
manifest, repository-tool, workflow, ledger, licence and frozen-API Git objects
match WP25a, so unchanged full tests/DocC/API were not repeated. The verbose
logs include the existing unused public-import warning and SwiftPM's deprecated
`--skip-update` option warning; neither fails a build.

This completes the scoped target-build checks on the WP25b branch;
[PR #71](https://github.com/kerker00/GMSetzer/pull/71) merged as `5d142ff`. Building with a current SDK and an older
deployment target does not establish execution on the minimum OS, consumer UI,
minimum-Swift Apple cross-builds, an independent HTTPS client or measured lint
costs. WP25c, WP25d and WP26 remain open.

**WP25c independent HTTPS consumer, 11 December 2026.** A new standalone SwiftPM
package outside this workspace pins the public PR #71 merge
`5d142ff225e7461a2dba0d69657bdbb12571388e` by revision over
`https://github.com/kerker00/GMSetzer.git`. With Xcode 27.2 / Swift 6.4.2 on
macOS arm64, both Debug and Release build and execute seven independently
authored public API smoke groups:

1. Parser, original source, Unicode coordinates, syntax tokens, HTML and umbrella facade.
2. Optional front matter and typed metadata through the extension product.
3. Catalogue presence (168 native IDs plus three legacy rules), native findings and localization.
4. Native configuration serialization/readback, markdownlint import and 53-rule profile selection.
5. Explicit advisory fix planning/application and stale-snapshot rejection.
6. Default and explicit conflict-policy fix-all entry points, fresh report/source and convergence.
7. Workspace dependency resolution and missing-target findings.

The manifest declares all six public products and the probe imports each one;
there are no sibling-checkout dependencies or `@testable` imports. The sole
`remoteSourceControl` pin, downloaded checkout HEAD and source Git objects match
the exact public revision. SwiftPM's task-local bare download repository points
to the HTTPS URL; its working checkout origin correctly points to that task-local
repository. Source, Tests, manifest, tools, workflow, ledger, licence and frozen
API Git objects match WP25a/WP25b.

Fresh task-local SwiftPM scratch/cache/config/security/module paths are used,
with the shared dependency cache disabled. System/global Git configuration,
credential helpers, prompts and askpass are disabled; inherited GitHub tokens
are removed from the child environment, and SwiftPM netrc/keychain lookups are
disabled. `HOME` is unchanged. The initial temporary client did not unwrap the
writer's optional bytes and failed compilation; this was corrected in the
client alone. Its log retains the fresh fetch, and corrected Debug/Release
share only this task directory. No library correction was needed.

The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25c-execution.json) retains exact commands,
client manifest, `Package.resolved`, probe, source identities and hashed redacted
logs including that authoring error. Preconditions remain active in Release.
The runtime version constant still reports 1.0.0; this is validation of an
unreleased development revision, not a 1.1 tag/release. These smoke groups do not
claim all-rule/spec/reference coverage, a minimum-Swift consumer run, Linux or
Apple device/simulator execution, minimum-OS/UI behavior or measured lint costs.
WP25c is complete on its branch;
[PR #72](https://github.com/kerker00/GMSetzer/pull/72) merged as `bec65bd`.
WP25d and WP26 remain open.

**WP25d1 input/completeness preparation, 11 December 2026.** The new
`BenchmarkCorpus.LintWorkload` generates `lint-full-gfm-v1`, a separate candidate
for complete recommended/GFM analysis. Unique headings and descriptive link
labels avoid the repeated diagnostic overload of `mixed-v1`; every 128th section
has one trailing-space finding with an advisory fix. Prose with emphasis, code,
links, lists, quotes, fenced code, tables and multibyte text is retained. The
old corpus, nine timing cases, finding cap and acceptance ceilings are unchanged.
Neither this new fixture nor its preflight is a relabelled old measurement.

| Input | Actual UTF-8 bytes | Findings | Recommended completeness |
| --- | ---: | ---: | --- |
| lint-full-gfm-v1, nominal 100 KB | 100395 | 1 | Complete |
| lint-full-gfm-v1, nominal 1 MB | 1000081 | 18 | Complete |
| lint-full-gfm-v1, nominal 5 MB | 5000249 | 91 | Complete |
| mixed-v1, nominal 5 MB control | 5000500 | 10000 | Finding limit reached; partial |

`LintQualificationProbe` exports exact input bytes and a configuration/report
inventory to a fresh directory, with no clock, warmup or sampling loop:

```sh
swift run --package-path Tools --configuration release LintQualificationProbe --output /private/tmp/new-lint-preflight
swift test --package-path Tools --filter LintWorkloadTests
```

Restricted local builds use `--disable-sandbox` and writable module caches as
above. The new probe is a development executable with the existing local
BenchmarkCorpus/GMSetzer dependencies; no library dependency is added. Its
manifest declares all twelve recommended rules but the GFM-only source/context
has no footnotes or front matter, so those two conditional members do not run.
No unsupported-rule skip is hidden; inventory includes skips and configuration
identity. Full-rule coverage is not claimed. The two focused tests, including
three nominal-size parameter cases, check deterministic bytes, frozen sizes/
finding counts, unique headings, complete reports and advisory fixes. They also
protect the old corpus sizes. Both tests and the Release preflight pass on the
existing M2 / macOS 27.2.1 / Xcode 27.2 / Swift 6.4.2. A first tool compile found
missing MainActor isolation on the helper; it was corrected before both passes.

The [preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d1-preparation.json)
retains exact source/binary/input hashes, commands and compressed redacted logs.
Generated input files stay under `/private/tmp` and can be reproduced by the
frozen generator. Library sources, root Tests/manifest, accepted tools/API inputs
and `Tools/Package.resolved` are unchanged; full library/DocC/API runs were not
repeated. Minimum-Swift/Linux checks of the new development executable are not
claimed. Test/build durations in logs are not latency evidence.

| Next compact step | Required result before timing acceptance |
| --- | --- |
| WP25d2 | Commit/list a direct measurement driver for the new recommended inputs, preserving the nine old controls. Enforce exact hashes, complete full-input reports and real samples; count internal fact/index construction inside analysis. |
| WP25d3 | Add native-all, workspace (1000/10000 supplied documents, graph construction and peak RSS) and fix-plan/fix-all scopes in separate changes, each with frozen inputs and explicit context/coverage. Partial or unsupported runs cannot establish full coverage. |
| WP25d4 | Obtain approval for the concrete measured matrix; run without competing own workloads, preserve failures/raw metrics and exact source identities, optimize if needed and repeat unchanged frozen inputs. |

The new corpus needs explicit reviewed scope adoption before an acceptance
verdict. The recommended additional-analysis goals stay 5/50/250 ms; parse and
host I/O remain separate, while any facts/indexes constructed by the analyzer
count inside its time. Composed all-service timing has its own unchanged
10/200/1000 ms goal. No full 5 MB timing gate is closed here. WP25d1 is locally
complete; [PR #73](https://github.com/kerker00/GMSetzer/pull/73) merged as `dcfbef6`.
Remaining WP25d and WP26 gates stay open.

**WP25d2 recommended measurement driver, 11 December 2026.** The Release
`LintBenchmarks` executable registers twelve cases: the nine existing mixed-v1
controls (off/native-legacy/recommended at each size) and three separately named
`recommended full GFM` cases over the unchanged `lint-full-gfm-v1` bytes. The
new input contract retains independent SHA-256/SHA-512 fingerprints, exact byte
counts and full-GFM configuration/finding/completeness expectations from WP25d1.
Setup records actual skips/directive issues and hashes before timing. The three
full-GFM cases also reject incomplete/skipped/directive-error reports or changed
finding counts inside each timed iteration; that validation cost counts inside
analysis. Shared facts/indexes constructed by the analyzer also count inside;
parsing, input hashing, configuration and preflight remain setup.

The direct `setzer-tools lint-benchmarks` driver requires all twelve exact case
names and validates the inventory against the committed contract. It rejects
stale/mismatched hashes, bytes, full-GFM configurations/findings, duplicate or
missing cases, and partial full-GFM reports. Each future measurement process
must reproduce the initial inventory digest; source and executable digests are
rechecked at completion. Existing metric validation rejects failed/ambiguous
exports or empty wall/allocation sample counts. A zero displayed median with
real samples remains valid. Measured mode requires a committed clean tree.
The contract and new validator are included in measurement-source digests.

The existing native-legacy control uses the 1.0 `NativeAnalyzer`, whose findings
are not subject to `LintRunControl`'s 10000 cap. An initial direct listing exposed
an incorrect generic upper bound in the new validator. It was narrowed to the
current LintAnalyzer cases, with a regression accepting a large legacy control
while rejecting an over-limit recommended report. No library allowance changed.
A separate new test initially expected zero as `0` rather than the formatter's
`0.00`; its assertion now compares numeric value, with no production formatting
change. Both diagnostic attempts are retained.

Validation on the existing M2 / macOS 27.2.1 / Xcode 27.2 / Swift 6.4.2: all
109 maintenance-tool tests in 19 suites pass; the real Release benchmark
build/list succeeds with twelve cases. The Release direct driver successfully
lists and validates all twelve again, with `sourceAndBinaryHashesUnchanged:
true`, status `listed-only` and an empty measured-cases array. The
[preparation receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d2-preparation.json) retains
exact commands, hashes, inventory, compressed logs and the failed listing.
This was a dirty development snapshot with identified source hashes; the
follow-up commit preserves those files. No actual BenchmarkTool `run` command
or timing series was executed. Test/build durations and synthetic parser-test
metrics do not establish latency results.

Build/list the target first; discover its release directory with
`swift build --package-path Tools --configuration release --show-bin-path`
rather than assuming a particular SwiftPM build layout. Then list/validate only:

```sh
swift run --package-path Tools/SetzerTools --configuration release setzer-tools lint-benchmarks --tool /absolute/release/bin/BenchmarkTool --binary /absolute/release/bin/LintBenchmarks --output /private/tmp/new-lint-list
```

Only after explicit approval of the concrete timing matrix, add `--run` on a
clean committed source. Each of the twelve future cases retains the existing
one warmup / at most 10000 iterations / five-second sampling configuration and
fresh direct-driver process. Full-GFM remains a reviewed candidate scope, with
conditional footnote/frontmatter members absent; the old partial 5 MB result
cannot close a full-input gate. No recommended or composed-service ceiling is
widened. Native-all, workspace and fix scopes (WP25d3), authorized measurements
(WP25d4), new minimum-Swift/Linux tool checks and WP26 remain open. Root library,
root Tests/manifest/API, Tools manifest/lockfile and frozen generator/control
bytes are unchanged. WP25d2 is complete on its branch;
[PR #74](https://github.com/kerker00/GMSetzer/pull/74) merged as `8b2683c`.

**WP25d3a native-default profile preparation, 11 December 2026.** The new
`native-all-ascii-v1` input and development-only `NativeLintQualificationProbe`
select all 168 canonical native rule IDs, excluding the three legacy IDs, at
catalogue default options with no overrides. An ASCII mixed document has
front matter, headings, prose/emphasis/code/links, lists, quotes, fenced code,
tables and one inline math expression. All GFM flags and the five existing
optional implementations are registered; syntax details are collected.

The host supplies an exact filename/key, fixed title/timestamp, whole-source
paste range, a minimal object-type schema and a named UTF-8/4 counting callback.
The counter is synthetic O(1) benchmark work, not a production tokenizer/model.
One closed supplied-document workspace, empty navigation/generated regions and
a synthetic reachable-200 receipt satisfy workspace prerequisites without
file/network I/O or freshness claims. This is not a large-workspace fixture or
generated-content comparison workload. Empty/default option lists can produce
no work; selecting a rule is not exhaustive feature/option correctness coverage.

Release preflight audits each native rule individually over the small ASCII
input: all 168 complete without a skipped rule. Combined default-profile results:

| Nominal size | Actual UTF-8 bytes | Findings | Completeness |
| --- | ---: | ---: | --- |
| 100 KB | 100324 | 995 | Complete, no skipped rules |
| 1 MB | 1000130 | 9739 | Complete, no skipped rules |
| 5 MB | 5000167 | 10000 | Finding limit reached; partial |

Dense default line-continuation/flavor findings are retained. The 5 MB report
also records unsupported bounds in `cross-file-duplicate-content` (1000000-byte
paragraph projection), `document-schema` (native validation allowance) and
`empty-section` (metric block allowance), plus `unused-suppression`'s explicit
`incomplete-run`. No cap was raised, no rule disabled and no partial run is
counted as full native acceptance.

The initial small input included a footnote and exposed the existing unsupported
footnote paragraph projection. That input is now a named retained control:
`paragraph-indentation` reports unsupported syntax and `unused-suppression`
reports incomplete ordinary analysis. The primary input has no footnote content;
registering its extension does not establish that content's coverage. Both
branches have focused tests. Three tests in one suite pass (the combined-size
test has three parameter cases), freezing byte/finding counts and complete versus
partial status. Release preflight passes on M2 / macOS 27.2.1 / Xcode 27.2 /
Swift 6.4.2, with no clocks, warmups or timing samples:

```sh
swift run --package-path Tools --configuration release NativeLintQualificationProbe --output /private/tmp/new-native-preflight
swift test --package-path Tools --filter NativeLintWorkloadTests
```

The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3a-preparation.json) retains exact
commands, source/binary/input hashes, all per-rule configuration identities,
complete/partial reports, context facts and compressed logs including the first
footnote exposure. Generated input bytes remain under `/private/tmp`. Root
library sources, Tests, manifest/API, ledger/licences, previous corpus generators,
WP25d2 timing driver/contract and the tool lockfile are unchanged. The development
manifest only adds the new local probe target. Unchanged full library/DocC/API
checks were not repeated; new minimum-Swift/Linux tool checks are not claimed.

This completes the scoped profile/preflight preparation locally, not full-size
native performance acceptance or timing-case integration. Before a full 5 MB
native timing verdict, a reviewed eligible scope must address the observed
finding/projection/schema/block limits while preserving the explicit controls
and existing allowances. Large-workspace and fix cases remain separate next
changes. Actual timing needs the later explicit approval.
[PR #75](https://github.com/kerker00/GMSetzer/pull/75) merged as `6bfc4ca`;
remaining WP25d and WP26 gates stay open.

**WP25d3b separately scoped native code-heavy candidate, 11 December 2026.**
`NativeCodeLintWorkload` generates `native-code-heavy-v1`: the unchanged native
profile's first complete 16711-byte mixed prefix followed by an opaque Swift
code fence. Its repeated 73-character `print` lines are Markdown content and
are never executed. Fences and final line endings remain complete. This freezes
a distinct low-node/prose-density candidate, rather than altering the existing
prose-heavy input or processing allowances:

| Nominal size | Actual bytes | Opaque code payload bytes | Findings | Completeness |
| --- | ---: | ---: | ---: | --- |
| 100 KB | 100048 | 83324 | 174 | Complete, no skipped rules |
| 1 MB | 1000036 | 983312 | 174 | Complete, no skipped rules |
| 5 MB | 5000032 | 4983308 | 174 | Complete, no skipped rules |

All 168 native IDs remain enabled at catalogue defaults, with exactly WP25d3a's
parser implementations, syntax details, key/title/timestamp, whole-source paste
range, minimal object schema, synthetic UTF-8/4 callback and single closed
workspace/receipt facts. No options are overridden or rules disabled. Mostly
opaque code naturally leaves some syntax/option/default paths without work;
this is not exhaustive feature coverage or all-native worst-case cost. The
same runtime still reports the original 5000167-byte prose-heavy input partial
at 10000 findings, with projection/schema/block allowance skips, and the separate
footnote control incomplete. Final preflight reproduces their exact prior
input hashes. Neither control is replaced, relabelled or counted as full coverage.

`NativeLintBenchmarks` registers the three code-heavy cases separately from
`LintBenchmarks`' twelve cases. Parse, schema/context preparation and input
fingerprints are setup. One-document workspace fact/index construction, rule
execution, the synthetic callback and per-iteration eligibility checks count
inside native analysis. Each iteration requires a complete one-document report,
unchanged finding/cross-document counts and no skipped rules, directive or coded
workspace issues. It is an analysis scope, not the composed all-services gate.

The direct driver selects this scope only with `--native-code-heavy`, loading
its independent frozen SHA-256/SHA-512/byte/distribution/configuration contract.
It checks 168 selected IDs, one supplied document, complete reports and exact
finding/context metadata. A native/recommended mode mismatch is rejected;
default invocation retains the original twelve-case contract. Both paths retain
clean-committed-source requirements for `--run`, nonempty/valid sample guards,
per-process inventory identity and source/binary hash checks. CLI, validator,
selected benchmark source, input contract and shared corpus source are included
in measurement digests.

Validation on the existing M2 / macOS 27.2.1 / Xcode 27.2 / Swift 6.4.2:
four focused corpus tests in two suites pass (three size cases for each profile),
including opaque-code range/byte checks and the old complete/partial/footnote
controls. All 111 maintenance-tool tests in 20 suites pass, including native/
recommended separation and changed hashes, code distribution, 168-rule count,
workspace/document/finding/configuration fields and completeness. Real Release
build/list succeeds for both targets; both Release direct-driver invocations
return `listed-only`, with 3/12 cases respectively, empty measured-case arrays
and unchanged source/binary digests. No real BenchmarkTool `run` command or
sampling series was executed. Logs' development-test/build durations and
synthetic parser-test metrics do not establish latency.

```sh
swift run --package-path Tools --configuration release NativeLintQualificationProbe --code-heavy --output /private/tmp/new-native-code-preflight
swift package --package-path Tools benchmark list --target NativeLintBenchmarks
swift run --package-path Tools/SetzerTools --configuration release setzer-tools lint-benchmarks --native-code-heavy --tool /absolute/release/bin/BenchmarkTool --binary /absolute/release/bin/NativeLintBenchmarks --output /private/tmp/new-native-code-list
```

The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3b-preparation.json) retains exact
commands, input/source/binary/allocator hashes, scope distribution, controls,
raw listing receipts and compressed logs. Generated input bytes stay under
`/private/tmp`. The shared metadata encoder is used by probe and benchmark;
Python independently verifies input SHA-256/SHA-512. Root Sources/Tests/manifest/
API, ledger/licences, previous generators/input bytes, previous twelve benchmark
definitions/contract and Tools lockfile are unchanged. The development manifest
adds only a local benchmark target; no library dependency is added. Unchanged
full library/DocC/API runs were not repeated; new minimum-Swift/Linux tool
validation remains open.

WP25d3b merged in [PR #76](https://github.com/kerker00/GMSetzer/pull/76) as `1e40457`. The code-heavy
candidate requires explicit reviewed scope adoption before an acceptance
verdict. No recommended or composed-service allowance is widened, no native
prose-heavy 5 MB or footnote limitation is resolved, and no timing gate is
closed here. Separate large-workspace/fix scopes, explicit measured-run approval
(WP25d4) and WP26 remain open.

## Requirements

- Preserve CommonMark 0.31.2 and the pinned GFM corpus with explicit profiles.
  Protect all recorded 652 CommonMark and 672 GFM example IDs; one new pass
  never compensates for a regression. Fixture/pin updates need separate review.
- Preserve the six existing products and add the seventh `SetzerMarkdown`
  product in 1.3. Keep pure Swift, Swift 6.2, macOS 15 / iOS 18 / visionOS 2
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
| `SetzerAnalysis` | Three stable 1.0 native rules; unreleased configurable document/workspace, metadata and generated-content analysis with advisory fix metadata and English/German messages | `SetzerSyntax` |
| `SetzerMarkdown` | Verified CommonMark/GFM writer, generated trees, bounded HTML input, conversion reports and destination policies (published 1.3) | `SetzerSyntax`, `SetzerParser`, `SetzerExtensions`, `SetzerHTML` |
| `GMSetzer` | Re-exports, validated `MarkdownHTML`, footnote/admonition HTML composition | All six lower-level products |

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

`Tools/SetzerTools` is a separate Swift package for repository maintenance:
release checks, the DocC build, evidence verification, generators and
measurement runners. It has no dependencies and does not depend on the
library, so it builds in seconds on macOS and Linux and never reaches library
users. `swift run --package-path Tools/SetzerTools setzer-tools help` lists
its commands:

- release and documentation: `release-version`, `lint-ledger`,
  `reference-catalogues`, `build-docs`, `check-api`;
- budget checks: `parse-budget`, `m2-budget`, `progressive-html-budget`;
- generators: `inline-tables` (offline, from `Scripts/Data`; `--check`
  compares only) and `update-specs` (downloads the pinned CommonMark/GFM
  specifications and replaces the fixtures after verifying their digests);
- measurement runners: `hardening-benchmarks`, `lint-benchmarks`,
  `fuzz-linux`, `scan-probe`, `parser-comparison`,
  `progressive-html-matrix`.

Build the runners with `-c release` (`swift run -c release --package-path
Tools/SetzerTools setzer-tools …`): a Debug build hashes the multi-megabyte
benchmark binaries about fifteen times more slowly. Its own JSON reader and
writer keep member order and reproduce the established file layouts byte for
byte (two-space indentation with ASCII `\uXXXX` escapes for evidence, and the
GFM fixture's one-space, unescaped layout), and SHA-256 is implemented from
FIPS 180-4, so evidence digests need no cryptography package. The archived
M6 evidence is read with the system `gzip` and a built-in tar reader, so
nothing is extracted to disk.

The repository uses one language (owner decision, 5 December 2026). The
Python scripts were replaced in four steps (release checks; budget checks;
the benchmark, fuzzing and comparison runners; the generators), and CI no
longer needs Python. The two markdownlint comparison scripts stay in
JavaScript, because they execute the pinned markdownlint itself; they run
only when reference results are re-recorded. Receipts written by the Swift
runners record `Tools/SetzerTools/Sources/SetzerToolsCore/…` runner sources
where earlier receipts recorded the `.py` runner, and spell the platform as
`Darwin-25.2.0-arm64` (system, kernel release, architecture); archived
evidence keeps its original files and is still verified against them. The
QEMU portability probe (`Tools/PortabilityProbe` and its runner) is retired
(owner decision, 5 December 2026): it proved the Swift 6.2 Linux ARM64 build
once on 20 November 2026, before native Linux hosts were available. Its
receipt in `Docs/Validation/Portability/` stays as history; Linux checks now
run on native hosts and in CI.

Port evidence, all on 5 December 2026 against the retired scripts on macOS
arm64 / Swift 6.4.2 and Linux x86_64 / Swift 6.4.3 (PowerG5); Swift 6.2 is
exercised only by CI:

- Release checks (46 tool tests): `build-docs` produced a byte-identical
  `coverage.json` and report, `check-api` the same 1046 declarations and a
  byte-identical `--write-baseline` file, and `lint-ledger --summary`
  identical output. `reference-catalogues --fetch` downloaded all seven pinned
  catalogues on both platforms; every file digest equals the 4 December
  receipt.
- Budget checks (72 tool tests): on the archived M1-B before/after results
  (also with `--baseline` and a regression limit), the frozen M2 baseline
  (`core` and `selected-inline`) and the M6 matrix (with and without
  `--source-root`), reports, error messages and exit codes are identical.
- Runners (94 tool tests): the canonical HTML of all 1324 CommonMark and GFM
  specification examples gives the same digests (1269 accepted, 55 rejected
  by both). Swift `String` equality treats NFC and NFD as equal, so the Swift
  events compare Unicode scalars. The `lint-benchmarks` and
  `hardening-benchmarks --list` listings and inventories and the
  `scan-probe --asan` probe output and verdict are byte-identical; receipts
  differ only in timestamps, load averages, the platform spelling and the
  recorded runner source. Timing runs, the fuzz campaign and the M6 matrix
  were not repeated for the port.
- Generators (103 tool tests): `inline-tables` reproduces
  `Sources/SetzerSyntax/InlineTables.swift` byte for byte apart from the
  generator name in its first comment line, and `update-specs` downloads both
  pinned sources and rewrites both fixtures byte-identically.

Use isolated writable scratch/cache/config/security/module paths in
restricted environments. Do not replace public tree validation with an
unchecked benchmark-only path. Full benchmarks and long test campaigns follow
existing owner authorisation.

`.github/workflows/ci.yml` defines minimum Swift 6.2 library/specification and
repository-tool checks on macOS and Linux, plus warning-as-error DocC/API checks.
WP25a executes full Release tests in place of the earlier optimized build-only
step; the corrected-source [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25a-execution.json)
records successful minimum-compiler execution on both OS lanes.
Since 4 December 2026 (owner decision) it no longer runs on pull
requests or pushes to `main`: the tag-triggered release workflow calls it, and it
can be started manually with `gh workflow run ci.yml --ref <branch>`. Pull
requests therefore rely on local validation, and the CI badge shows the last
manual run on `main`. Local Debug/Release validation and independent consumers have
separate receipts. Historical M8 cross-builds cover arm64 iOS 18 and visionOS 2
at their recorded source; they do not establish current 1.1 target builds,
minimum-OS execution or consumer UI behavior.

Test source/token positions across LF/CRLF/CR, BOM, tabs, escapes/entities,
Unicode, invalid UTF-8/NUL, empty ranges and nested projections. Exercise
extension switches independently and in combinations, transform ownership,
strict/tolerant configuration, raw HTML/URL/hook policies, grouped/full equality,
cancellation, stale fixes and snapshot independence. Distinguish random/mutated
ASan runs from coverage-guided fuzzing, and retain exact source identities.

Reference tests live in `Tools/`, for example:

```sh
swift test --package-path Tools --filter 'ContainerReferenceTests|InlineReferenceTests'
```

Use the authoritative CommonMark/GFM fixtures for their different specification
versions; explain oracle differences instead of changing fixtures to match a
reference parser. The optional normalizer only removes generated void-tag closing
slashes, never text whitespace, attributes, code or original raw HTML.


Documentation consolidation removes the 36 superseded standalone documents
from the current tree after folding their active contracts into the two
handbooks. Historical prose remains in Git history, without an archive copy.
All 223 local links/fragments and 14 immutable historical Git targets pass.
All 61 Python checks, six warning-as-error DocC archives, the 610-declaration
API comparison and `v1.0.0` version/notes preflight pass. Non-Markdown source
and evidence bytes remain unchanged. No additional local runtime test,
benchmark or stress campaign is claimed for this documentation-only change.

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

The owner requested and authorized a fresh **GMSetzer 1.1.0** comparison on
PowerG5 on 22 December. Source `26bcc6e` preserves all library sources and the
root manifest from the prepared main release candidate. Isolated Tools adapters
add markdown-it-py, markdown-it, marked and contextual swift-markdown alongside
GMSetzer, cmark-gfm, MD4C and pulldown-cmark. No optimization or public API change
is included. [PR #93](https://github.com/kerker00/GMSetzer/pull/93) merged these
adapters and evidence as `91e6679`; the working checkout is back on main.

The Linux x86_64 i5-6600K / 32-GB run uses Swift6.4.3, Rust1.100.0, GCC16.2.1,
Python3.14.10 and Node26.13.1. Native Release builds pass; six HTML preflight
regression tests pass locally and remotely. Seven parsers match structural HTML
for all three identical `mixed-v1` inputs (21 checks); default swift-markdown
outputs differ and remain retained/contextual, with no HTML timing row.
Eight rotated batch processes per case yield **45 cases / 360 samples**, with
startup/I/O excluded. Source (387 inputs), dependencies (123 hashes), runtime
and executable identities verify before/after. Verified archive SHA-256:
`a3cc41b2cd593b687ad557b6a013713f23c8955ea3f6e23caf6f83d758a85e29`;
92 archived file hashes verify independently by readback. Raw data stays ignored
under `.artifacts/current-parser-comparison/`.

At 1 MB, median parse times are GMSetzer **29.526 ms**, cmark **19.945 ms**,
swift-markdown **115.334 ms**, MD4C **4.650 ms**, pulldown-cmark **6.872 ms**,
markdown-it **91.273 ms**, marked **115.139 ms**, markdown-it-py **1064.418 ms**.
The current scoped swift-markdown ratio is about **3.9×**, not the old M2 ratio.
Callback/event/token/AST work and managed-runtime lifetimes differ; this is one
corpus, not universal service parity or a general language ranking.

The [README](../README.md#performance) shows the current comparison. The
[full timing summary](Performance/1.1.0.md#current-gmsetzer-11-cross-language-comparison--22-december)
retains all sizes, HTML rows, sample ranges, exact options and provenance.
The older M7 Apple-M2 comparison remains only as
[historical evidence](Performance/1.1.0.md#historical-m7-comparison-on-apple-m2),
with original numbers and immutable links. Different sources/hosts/harnesses
must not be combined into speedup claims.

No local Mac build/benchmark, fresh public synchronous-lint timing, full 35-case
lint campaign or new M2 acceptance is claimed. Minimum-Swift/macOS checks of the
new Tools adapters remain separate; existing merged-library CI does not qualify
those added adapters. The first branch CI has four successful jobs and the
owner-cancelled macOS Tools job; its source and partial evidence remain recorded
in the release record. The owner subsequently requests merged-main
requalification to finish 1.1. Exact merged-target tag approval and publication
review remain separate; original performance exceptions stay in place.

Compare matching CommonMark/GFM profiles over identical actual bytes with source
positions on for GMSetzer and C, including equivalent parse/tree teardown.
`swift-markdown` is context: its default features/tree differ. Keep parse,
pre-parsed render, optional annotations/indexes/analysis and composed pipelines
separate. Allocation request count, gross bytes, retained heap and peak RSS
are different measurements; do not infer one from another.

Commit the harness before a measured run. Record clean/dirty state, source and
executable hashes, Swift/OS/CPU/RAM, `Tools/Package.resolved`, options, actual byte
counts, sampling/warmup settings, units and raw output. Keep setup outside the
clock, avoid competing workloads and retain failed attempts. Build/list first:

```sh
swift package --package-path Tools benchmark list --target ParserBenchmarks
```

On native Linux, invoke the built `BenchmarkTool` directly after build/list,
following the [direct-driver report](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/M7/linux-x64-2026-11-21.md).
The SwiftPM parent caused measurable CPU competition in earlier runs. Run full
series only under the owner's applicable authorization; this documentation
cleanup runs no new benchmark or stress campaign.

The ratio goal remains at most 2× matching C time, aiming for parity. Original
Mac pure-parse absolute limits are 4 / 60 / 300 ms at nominal 100 KB / 1 MB /
5 MB; with all optional services they are 10 / 200 / 1000 ms. These are acceptance
goals on the declared measurement scope, not portable device guarantees. The
frozen M2 extra-total-parse allowance is 0.5 / 8 / 40 ms against its hashed M1
baseline. Selected callbacks and validation count inside it; an optimization
creates headroom rather than enlarging the allowance. New workloads require
explicit scoped acceptance rather than silently widening existing budgets.

Existing gates and inputs remain in place:

```sh
swift run --package-path Tools/SetzerTools setzer-tools parse-budget /path/to/raw-results.md
swift run --package-path Tools/SetzerTools setzer-tools m2-budget /path/to/raw-results.md \
  --baseline Docs/Validation/M1Acceptance/m2-baseline.md \
  --allowance Docs/Validation/M1Acceptance/inline-budget.json
```

Both print a JSON report and exit with 0 (pass), 1 (budget failure) or 2
(invalid or incomplete data). `parse-budget` also accepts `--baseline` with
`--max-regression-percent`; `m2-budget` accepts `--variant selected-registry`
or `selected-inline` to count selected rule work inside the same allowance.

Use each script's `--help` and the archived receipt for baseline/variant options.
Progressive resource checking requires matching runtime/tool inventories and
raw records; never relabel old hashes as a measurement of newer code. The
[HTML-copy report](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/M7/html-copies-2026-11-22.md) and
[inline-input report](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/M7/inline-input-2026-11-22.md) link their actual
42-case / 126-check progressive resource results. No general C parity,
constant-memory or minimum-device latency claim follows from them.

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
   submitting. After real builds exist, verify the seven documentation targets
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
required merely for inclusion. Root `.spi.yml` lists all seven documentation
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

### 1.0 — publish the existing scope

CommonMark/GFM, optional front matter/footnotes/math/alerts/callouts, original-byte
trees/tokens, position/query/analysis services and full/progressive HTML are
implemented. M8's validated HTML facade, six DocC catalogs and API guard are
merged. Complete owner review of the declared API/documentation and M7 robustness/
performance scope, verify the exact merged release source and follow the release
checklist. No intermediate 0.7 tag is required; new syntax stays outside 1.0.

### 1.1 — comprehensive native Markdown linting

**Owner direction, 4 December 2026:** make GMSetzer the common native analysis
engine; complete this library milestone before resuming the consuming editor's
feature work. Vale is excluded for now. Version 1.1.0 is now published as a
stable source release; see the [release record](Validation/Release/1.1.0.md).
The implementation plan and historical checkpoints below retain their original
evidence scope and documented performance limitations.
Baseline: `origin/main` `819e7d8`; the separate, unmerged
`feature/parser-throughput` work is preserved and is not an implicit prerequisite.

The former 1.1 proposal for new wikilink/attribute grammar moves to the following
syntax milestone. Linting must not silently activate that grammar. Existing
heading source anchors remain distinct from content-derived fragment identifiers.

#### Scope and release boundary

The goal is one analysis API for Markdown structure, consistency, accessibility,
document metadata and project integrity, with independently selectable rules,
exact original-source locations, explanations and advisory edits. Rules operate
on the same parse semantics as rendering. Valid literal Markdown fallbacks are
not parser errors; style rules can explicitly flag suspicious forms.

The reference inventory below freezes **427 overlapping reference entries**,
not 427 distinct GMSetzer rules: 53 active markdownlint rules, 80 maintained
remark-lint packages, 74 mdsmith rules, 91 rumdl entries, 68 documented
obsidian-linter rules, 38 mado entries and 23 gomarklint rules. Count and option
claims apply to those exact revisions, not the comparison website's moving
headlines. The mdsmith comparison is discovery material; upstream rule documents
and independently authored acceptance fixtures define each reference comparison.

Conflicting upstream defaults are separate named option profiles, not rules to
activate simultaneously. Track feature coverage, option/default parity, finding
parity and fix parity independently. Record deliberate differences with fixtures;
a faster or newer tool is not automatically a correctness oracle for another.

1.1 includes native equivalents of the document-local Markdown rules within
CommonMark/GFM and GMSetzer's already supported extensions; deterministic
front-matter/schema/metric rules; project checks over caller-supplied snapshots;
and explicit, safe source-edit planning. Equivalent findings from several
references map to one canonical rule rather than duplicate messages.

The following boundaries are deliberate and must appear in the coverage ledger:

- **Vale, general grammar/style-guide engines and LLM judgment:** outside 1.1.
  Literal terminology/replacement lists and deterministic numeric metrics remain
  possible without a language model. No built-in claims of linguistic correctness.
- **New foreign grammars:** full MDX/JSX, Quarto, Pandoc/MyST and directive grammars
  are not smuggled into this lint release. Rules requiring them are marked
  `unsupported-syntax`; recognised opaque regions or caller-supplied, validated
  facts may be checked, with that narrower scope named. No full flavour-parity claim.
- **Execution/distribution products:** CLI/LSP servers, editor plugins, npm custom
  JavaScript execution, CI hooks, build execution and embedded-code formatters are
  host products, not new runtime dependencies or library targets. Deterministic
  checks of their supplied data can still use the analysis API.
- **Networking/files:** hosts load files, resolve permissions and obtain HTTP or
  build receipts. The library neither crawls the filesystem nor fetches URLs.
  Missing, inaccessible, excluded and unknown targets are distinct outcomes.
- **Schema dialects:** provide the named declarative schema subset below; do not
  advertise complete CUE, JSON Schema, TOML or YAML language compatibility.
- **Formatting:** provide local fixes and explicit batch plans. A whole-document
  Markdown writer, general Prettier/Panache parity and formatting embedded code
  remain separate work. Syntax-preserving fixes cover overlapping lint functions.

These boundaries do not remove rows from the inventory. Every row must receive
one of `native`, `alias`, `host-input`, `unsupported-syntax`, `host-product` or
`excluded`, with rationale, own rule ID, options, fixtures and evidence. A row
cannot be labelled compatible merely because its name resembles an existing rule.
Any proposed removal of an in-scope behaviour is a scope decision, not a way to
make the release gate pass.

#### Public API and ownership contract

All work stays in the existing six products, primarily `SetzerAnalysis` and
`SetzerSyntax`. Keep Swift 6.2, declared Apple deployment floors, Linux, no
Foundation in library targets, no runtime dependencies and no consumer checkout.
The frozen 1.0 API and protected specification IDs are not regenerated to hide
changes. Existing public enums, including `NativeRule`, `DiagnosticCategory` and
`DiagnosticLocation`, do not acquire cases that break exhaustive client switches.

Preserve `NativeAnalyzer`, its three rules, identifiers, configuration identity,
default-off behaviour, message arguments, suppression semantics and existing fix
behaviour. New markdownlint-compatible behaviour must not change a legacy rule
silently; for example, the legacy first-heading and duplicate-heading semantics
need not equal an upstream rule's defaults. Legacy parity covers semantic fields
and configuration identity; the documented parser/provider release identity
continues to track `GMSetzerVersion.current` rather than pretending to remain 1.0.0.

**Naming decision, owner-confirmed 4 December 2026:** the rule collection is
called **GMSetzer Lint**. Every new native rule has one stable, descriptive ID
under `gmsetzer.lint.<name>`, for example `gmsetzer.lint.heading-increment`.
Names use lowercase ASCII words separated by hyphens; IDs are case-sensitive
and contain neither a release number nor a severity or translated wording.
Display names and explanations are separately localisable. A new numbered
`GMS001` identity scheme is not introduced.

Foreign identifiers are qualified references, for example `markdownlint/MD001`,
`remark-lint/heading-increment`, `mdsmith/MDS003` or `rumdl/MD001`. Store their
source revision, option profile and proven equivalence level in the descriptor.
Several references can describe one native rule; that does not create multiple
findings or establish identical behaviour automatically. Different defaults or
semantics need explicit profiles or distinct native rules. A reference becomes
an executable configuration alias only after its declared mapping is validated.
The original foreign identifier is retained for explanations and migration.

Native configuration uses canonical IDs or validated qualified aliases. Bare
foreign names/numbers are accepted only in the matching import/profile context,
where the upstream case and ordering rules apply. Never resolve a bare `MD001`
globally by whichever catalogue was registered first. Unknown or ambiguous
selectors are configuration issues. Changing a translated label does not rename
an ID; fundamentally changing a rule's meaning requires a new ID and a documented
migration. Existing 1.0 IDs remain supported with their existing semantics.

Add a parallel API. The following names and responsibilities are the planning
contract; final additive signatures are reviewed in L11-A before rule batches:

| Planned value/service | Responsibility |
| --- | --- |
| `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference` | Stable descriptive IDs, localisable names, categories/tags, validated qualified aliases, typed options/defaults, required context, explanation key, reference revision/profile/equivalence and fix capability. New IDs use `gmsetzer.lint.<name>`; legacy IDs remain intact. |
| `LintConfiguration`, `LintPreset`, `LintConfigurationCompiler` | Compile explicit layers into validated, immutable settings and a stable canonical identity. Configuration problems are separate from document findings. |
| `LintConfigurationSource`, `LintValue`, `LintConfigurationReader` | Caller-provided bytes and logical origin; JSON/JSONC and the explicitly supported YAML data subset. JSON values include null/bool/number/string/array/object; preserve order where compatibility requires it. No path discovery or code evaluation. |
| `LintContext`, `LintWorkspaceSnapshot` | Immutable caller-supplied logical document keys, exact source/parse snapshots, normalised relative paths and optional resource/foreign-region/build facts. No URL or application session types required. |
| `LintAnalyzer`, `LintReport`, `LintRunControl` | Single-document analysis, current-source findings, configuration identity, completeness/cancellation/resource status and deterministic ordering. Rules share indexed traversals. |
| `LintWorkspaceAnalyzer`, `WorkspaceLintReport` | Cross-document links/anchors, path and schema checks with related locations bound to each target snapshot. Unknown/unavailable inputs never become invented missing-file errors. |
| `LintFixDescriptor`, `LintFixPlanner` | Fix safety/applicability plus non-overlapping byte-edit plans, conflicts and complete snapshot preconditions; never editor or filesystem mutation. |
| `LintMessages` | Optional English/German lookup for every built-in finding and fix, with stable keys/typed arguments and plain fallback; language choice never reruns analysis. |

Use the existing validated `DocumentDiagnostic`, `DiagnosticReport`,
`SuggestedFix` and `SuggestedEdit` where they fit. Add companion types for
cross-document locations, classification and fix metadata rather than widening
existing enums. Pure rule analysis consumes an existing `Document`; it never
reparses or renders. A convenience facade in `GMSetzer` may orchestrate parsing
and later validation passes explicitly, retaining this dependency direction.

Each finding identifies its rule, severity, explanation, exact original byte
location, optional related locations and available fixes. Line/document findings
remain line/document findings; no fabricated character range. Scalar, malformed
UTF-8 subpart, surrogate and CRLF interiors are never rounded. Editor adapters
can derive UTF-16 from the same snapshot. Logical document keys are supplied by
the host and are not persistent file identity guarantees.

Sort reports by normalised logical path, byte location, rule ID and stable
finding discriminator; input dictionary/hash iteration cannot affect output.
Reports carry an explicit completeness status. Default limits: 10,000 findings
per document, 10,000 workspace documents and 256 MiB supplied workspace source;
callers can lower these. Exceeding a limit or cancellation is never a clean pass.
Rule callbacks remain trusted compiled code; limits cannot interrupt arbitrary
callbacks or establish a hard total-memory/time guarantee.

#### Proposed additive API (WP02, for owner review)

This proposal turns the planning contract above into reviewable Swift
signatures. It is not implemented; names and shapes become binding only after
owner review, and later packets may add members but not change reviewed ones.
Bodies, internal storage and private helpers are omitted.

**Design rules.**

1. **Open value sets are structs, not enums.** Categories, fix safety,
   completeness, context requirements, issue codes and similar sets grow with
   the rule packets. They are `RawRepresentable` structs with static constants,
   following `NodeKind`, so a later value never breaks an exhaustive client
   `switch`. The only new enum is `LintValue`, because the JSON data model is closed.
2. **Reuse validated 1.0 types.** Findings are `DocumentDiagnostic` values,
   edits are `SuggestedFix`/`SuggestedEdit`, and messages are
   `DiagnosticMessage` keys with typed arguments. Companion types add rule
   identity, fix metadata and cross-document locations without widening
   `DiagnosticCategory`, `DiagnosticLocation` or `ConfigurationIssue.Code`.
3. **Legacy stays intact.** `NativeAnalyzer`, `NativeRule`,
   `NativeAnalysisConfiguration` and `NativeAnalysisMessages` are unchanged.
   The catalogue also describes the three legacy IDs with their 1.0 semantics,
   so `LintAnalyzer` can run them; it never redirects them to new rules.
4. **Values only.** Everything is `Sendable` and `Hashable` where meaningful.
   There is no Foundation, no file or URL type and no application session type.
   The only callbacks are trusted compiled code: cancellation and a supplied tokenizer.
5. **Built-in rules only in 1.1, custom rules prepared.** Rules are
   implemented inside `SetzerAnalysis` and share internal traversals. 1.1 has
   no public custom-rule protocol (decision A), but the implementation must keep
   one possible later without changing reviewed types: every built-in rule
   conforms to one internal rule protocol whose requirements use only public
   types (`LintRuleDescriptor`, `LintContext`, `Document`, `LintFinding`,
   `LintFixDescriptor`); shared traversal state is reached through an internal
   visitor interface that could later be published; `LintRuleCatalog` is built
   from rule values rather than a hard-coded list, so it can later accept
   additional rules; and namespaces outside `gmsetzer.` stay reserved for
   such rules, so admitting them later is an additive change.

**Module placement.** All types below live in `SetzerAnalysis`, except the
parsing convenience facade, which lives in `GMSetzer`. `SetzerSyntax` gains no
new public type. The dependency direction is unchanged.

##### Identity, descriptors and catalogue

```swift
/// Stable rule identity: `gmsetzer.lint.<name>` or one of the three 1.0 IDs.
public struct LintRuleID: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public init?(_ rawValue: String)          // 1.1: gmsetzer IDs only; other namespaces reserved for custom rules
    public init(_ legacy: NativeRule)         // added in WP03: the unchanged 1.0 ID
    public var isLegacy: Bool { get }         // the three `gmsetzer.<name>` 1.0 IDs
    // Static constants are added per rule packet, e.g. `.headingIncrement` (decision D: yes).
}

/// Qualified foreign reference such as `markdownlint/MD001`.
public struct LintForeignRuleReference: Hashable, Sendable {
    public let catalogue: String              // "markdownlint", "remark-lint", ...
    public let identifier: String             // "MD001"
    public let names: [String]                // upstream aliases, e.g. ["heading-increment"]
    public let revision: String               // pinned 40-hex commit
    public let profile: String?               // option profile reproduced by the mapping
    public let equivalence: LintEquivalence
    public var qualifiedName: String { get }  // "markdownlint/MD001"
}

/// Parity is tracked separately per dimension; nothing is assumed.
public struct LintEquivalence: Hashable, Sendable {
    public let optionParity: LintParity
    public let findingParity: LintParity
    public let fixParity: LintParity
    public var isExecutableAlias: Bool { get } // option and finding parity verified
}
public struct LintParity: RawRepresentable, Hashable, Sendable {
    public static let unverified, verified, differs, notApplicable: LintParity
}

public struct LintCategory: RawRepresentable, Hashable, Sendable {
    public static let structure, consistency, whitespace, accessibility,
                      links, tables, code, metadata, metrics, project: LintCategory
    public var diagnosticCategory: DiagnosticCategory { get } // syntax/style/accessibility
}

public struct LintContextRequirement: RawRepresentable, Hashable, Sendable {
    public static let documentKey, workspace, resourceFacts, clock, tokenizer,
                      lexicon, linkReceipts, generatedContent, pasteFragment: LintContextRequirement
}

public struct LintFixCapability: RawRepresentable, Hashable, Sendable {
    public static let none, safe, reviewRequired, mixed: LintFixCapability
}

public struct LintRuleScope: RawRepresentable, Hashable, Sendable {
    public static let document, workspace: LintRuleScope
}

public struct LintRuleDescriptor: Hashable, Sendable {
    public let id: LintRuleID
    public let displayName: DiagnosticMessage      // localisable, never an identifier
    public let explanation: DiagnosticMessage
    public let category: LintCategory
    public let tags: [String]
    public let scope: LintRuleScope
    public let defaultSeverity: DiagnosticSeverity
    public let options: [LintOptionDescriptor]      // ordered as documented
    public let requirements: Set<LintContextRequirement>
    public let requiredExtensions: Set<String>      // e.g. footnotes, front matter
    public let fixes: LintFixCapability
    public let references: [LintForeignRuleReference]
}

public struct LintOptionDescriptor: Hashable, Sendable {
    public let name: String
    public let kind: LintOptionKind
    public let defaultValue: LintValue
    public let explanation: DiagnosticMessage
}
/// Typed option shapes; validation lives in the configuration compiler.
public struct LintOptionKind: Hashable, Sendable {
    public static let boolean, string, stringList: LintOptionKind
    public static func integer(in range: ClosedRange<Int>) -> LintOptionKind
    public static func number(in range: ClosedRange<Double>) -> LintOptionKind
    public static func choice(_ values: [String]) -> LintOptionKind
    public static func list(of element: LintOptionKind) -> LintOptionKind
    public static func object(_ fields: [LintOptionDescriptor]) -> LintOptionKind
}

public struct LintRuleCatalog: Sendable {
    public static let builtIn: LintRuleCatalog
    public var descriptors: [LintRuleDescriptor] { get }   // sorted by ID
    public func descriptor(for id: LintRuleID) -> LintRuleDescriptor?
    /// Resolves a canonical ID or a qualified alias; a bare foreign name
    /// resolves only inside the given import profile.
    public func resolve(_ selector: String, profile: LintImportProfile = .native) -> LintSelectorResolution
}
public struct LintSelectorResolution: Hashable, Sendable {
    public let selector: String
    public let rules: [LintRuleID]                 // empty when unknown
    public let status: LintSelectorStatus          // .canonical, .alias, .tag, .ambiguous, .unknown, .unvalidatedAlias
}
public struct LintImportProfile: RawRepresentable, Hashable, Sendable {
    public static let native, markdownlint: LintImportProfile
}
```

##### Configuration data and compilation

```swift
/// JSON data model. Closed by the JSON specification, hence an enum.
public enum LintValue: Hashable, Sendable {
    case null
    case boolean(Bool)
    case integer(Int)
    case number(Double)                       // finite only; rejected otherwise
    case string(String)
    case array([LintValue])
    case object(LintObject)
}
/// Order-preserving object with unique keys (duplicates are reader issues).
public struct LintObject: Hashable, Sendable, Sequence {
    public init?(_ members: [(key: String, value: LintValue)])  // nil on duplicate key
    public subscript(key: String) -> LintValue? { get }
    public var keys: [String] { get }
}

public struct LintConfigurationFormat: RawRepresentable, Hashable, Sendable {
    public static let json, jsonc, yamlSubset: LintConfigurationFormat
}
/// Caller-supplied bytes; the library never discovers or opens files.
public struct LintConfigurationSource: Hashable, Sendable {
    public var origin: String                 // logical name for messages, e.g. "docs/.gmsetzerlint.json"
    public var bytes: [UInt8]
    public var format: LintConfigurationFormat
    public var profile: LintImportProfile
    public init(origin: String, bytes: [UInt8], format: LintConfigurationFormat = .json,
                profile: LintImportProfile = .native)
}
public struct LintConfigurationLimits: Hashable, Sendable {
    public var maximumBytes = 1 << 20, maximumDepth = 64, maximumLayers = 64
}
public enum LintConfigurationReader {
    /// Parses one source into a layer; `extends` references are returned for
    /// the host to resolve, never followed by the library.
    public static func read(_ source: LintConfigurationSource,
                            limits: LintConfigurationLimits = .init()) -> LintConfigurationReadResult
}
public struct LintConfigurationReadResult: Sendable {
    public let layer: LintConfigurationLayer?
    public let extends: [String]
    public let issues: [LintConfigurationIssue]
}

public struct LintPreset: RawRepresentable, Hashable, Sendable {
    public static let none, recommended, consistent, markdownlint: LintPreset
}
public struct LintRuleSetting: Hashable, Sendable {
    public var enabled: Bool?                 // nil keeps the inherited state
    public var severity: DiagnosticSeverity?
    public var options: LintObject
}
/// One ordered layer; assignment order is preserved where upstream semantics need it.
public struct LintConfigurationLayer: Hashable, Sendable {
    public var origin: String
    public var profile: LintImportProfile
    public var preset: LintPreset?
    public var assignments: [LintRuleAssignment]
    public var pathOverrides: [LintPathOverride]
    public var directives: LintDirectivePolicy? // .native, .markdownlint, .disabled; nil inherits
}
public struct LintPathOverride: Hashable, Sendable {
    public var patterns: [String]             // documented glob subset over document keys
    public var assignments: [LintRuleAssignment]
    public var range: SourceRange?
}
public struct LintRuleAssignment: Hashable, Sendable {
    public var selector: String               // canonical ID, qualified alias, tag or preset-scoped name
    public var setting: LintRuleSetting
    public var range: SourceRange?            // position in the configuration bytes, for issues
}

public enum LintConfigurationCompiler {
    /// Layers run from outermost to nearest; host overrides come last.
    /// `graph` lists each layer's resolved `extends` origins for cycle checks.
    public static func compile(_ layers: [LintConfigurationLayer],
                               graph: [String: [String]] = [:],
                               catalog: LintRuleCatalog = .builtIn,
                               limits: LintConfigurationLimits = .init()) -> LintConfigurationResult
}
public struct LintConfigurationResult: Sendable {
    public let configuration: LintConfiguration   // always usable; invalid parts are dropped *and* reported
    public let issues: [LintConfigurationIssue]
}
public struct LintConfiguration: Hashable, Sendable {
    public static let off: LintConfiguration      // the API default: no rule enabled
    public let directives: LintDirectivePolicy    // the nearest layer's policy
    public var identity: String { get }           // canonical, process-hash independent
    public func effectiveRules(for key: LintDocumentKey?) -> [LintEffectiveRule]
}
/// Explainable effective setting: value plus the layer/selector that set it.
public struct LintEffectiveRule: Hashable, Sendable {
    public let id: LintRuleID
    public let severity: DiagnosticSeverity
    public let options: LintObject
    public let origins: [LintSettingOrigin]
}
public struct LintConfigurationIssue: Hashable, Sendable {
    public let code: LintConfigurationIssueCode   // open struct: unknownRule, unknownOption,
                                                   // invalidValue, duplicateKey, cycle, missingOrigin,
                                                   // unsupportedConstruct, ambiguousSelector, limitExceeded ...
    public let origin: String
    public let range: SourceRange?                 // inside the configuration bytes, never the document
    public let message: DiagnosticMessage
}
```

##### Context, analysis and reports

```swift
/// Host-supplied logical key: normalised relative path with `/`, no `..`.
/// Not a persistent file identity.
public struct LintDocumentKey: Hashable, Comparable, Sendable {
    public let rawValue: String
    public init?(path: String)
    public var fileName: String { get }
}

public struct LintContext: Sendable {
    public var key: LintDocumentKey?
    public var dialect: MarkdownDialect = .commonMark
    public var extensions: Set<String>             // added in WP04: a Document does not record its parser extensions
    public var clock: LintTimestamp?               // supplied value, never the system clock; arrives with its first rule (G)
    public var tokenizer: LintTokenizer?
    public var lexicons: [String: [String]]        // named literal term lists
    public var foreignRegions: [LintForeignRegion] // validated opaque regions; arrives with packet E
    public var pasteFragment: SourceRange?         // fragment inside the supplied snapshot
    public var facts: LintObject                   // further named, typed facts
    public init()
}
public struct LintTokenizer: Sendable {
    public let name: String                        // reported with every token count
    public init(name: String, count: @escaping @Sendable (ArraySlice<UInt8>) -> Int)
}

public struct LintRunControl: Sendable {
    public var maximumFindings = 10_000            // per document
    public var maximumDocuments = 10_000
    public var maximumWorkspaceBytes = 256 << 20
    public var isCancelled: @Sendable () -> Bool = { false }
    public init()
}

public enum LintAnalyzer {
    public static let provider = "gmsetzer.lint"
    /// Pure analysis of an existing parse: no reparse, no rendering, no effects.
    public static func analyze(_ document: Document, context: LintContext = .init(),
                               configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> LintReport
}

public struct LintFinding: Hashable, Sendable {
    public let rule: LintRuleID
    public let diagnostic: DocumentDiagnostic       // code == rule.rawValue
    public let discriminator: String                // stable tie-breaker within one rule and location
    public let fixes: [LintFixDescriptor]           // parallel to diagnostic.fixes
}
public struct LintCompleteness: RawRepresentable, Hashable, Sendable {
    public static let complete, findingLimitReached, cancelled, incompleteContext: LintCompleteness
}
public struct LintReport: Sendable {
    public let source: [UInt8]
    public let configurationIdentity: String
    public let findings: [LintFinding]              // byte location, rule ID, discriminator
    public let completeness: LintCompleteness
    public let skippedRules: [LintSkippedRule]      // enabled-rule skips, including an incomplete ordinary run
    public var diagnosticReport: DiagnosticReport { get } // existing 1.0 view and ordering
}
```

##### Workspace

```swift
public struct LintWorkspaceDocument: Sendable {
    public let key: LintDocumentKey
    public let document: Document
    public var context: LintContext
}
public struct LintResourceStatus: RawRepresentable, Hashable, Sendable {
    public static let present, missing, inaccessible, excluded, unknown: LintResourceStatus
}
public struct LintResourceFact: Hashable, Sendable {
    public let key: LintDocumentKey
    public let isDirectory: Bool
    public let status: LintResourceStatus
}
public struct LintLinkReceipt: Hashable, Sendable {
    public let destination: String
    public let outcome: LintLinkOutcome             // open struct: reachable, clientError, serverError, transportError, notChecked
    public let statusCode: Int?
}
public struct LintWorkspaceSnapshot: Sendable {
    public init(documents: [LintWorkspaceDocument], resources: [LintResourceFact] = [],
                linkReceipts: [LintLinkReceipt] = [], generatedContent: [LintDocumentKey: [UInt8]] = [:],
                isComplete: Bool)
}
public struct LintLocation: Hashable, Sendable {
    public let document: LintDocumentKey
    public let location: DiagnosticLocation
}
public enum LintWorkspaceAnalyzer {
    public static func analyze(_ snapshot: LintWorkspaceSnapshot, configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> WorkspaceLintReport
}
public struct WorkspaceLintReport: Sendable {
    public let documents: [LintDocumentReport]                        // sorted by key
    public let crossDocumentFindings: [LintWorkspaceFinding]          // related locations carry their key
    public let dependencies: [LintDependencyEdge]                     // portable values for renames/moves
    public let completeness: LintCompleteness
}
```

##### Fixes, planning and messages

```swift
public struct LintFixSafety: RawRepresentable, Hashable, Sendable {
    public static let safe, reviewRequired: LintFixSafety
}
public struct LintFixConsent: RawRepresentable, Hashable, Sendable {
    public static let reflow, keyReorder, caseChange, linkRewrite, clockEdit: LintFixConsent
}
public struct LintFixDescriptor: Hashable, Sendable {
    public let fix: SuggestedFix
    public let safety: LintFixSafety
    public let reason: DiagnosticMessage?            // required for reviewRequired
    public let consent: Set<LintFixConsent>          // explicit policy needed before applying
}

/// Complete-input identity: byte length plus SHA-512 of the whole snapshot
/// (decision C), computed by an internal pure-Swift implementation.
public struct LintSnapshotIdentity: Hashable, Sendable {
    public init(_ source: [UInt8])
}
public struct LintFixPolicy: Hashable, Sendable {
    public var allowReviewRequired = false
    public var consent: Set<LintFixConsent> = []
}
public struct LintFixSelection: Hashable, Sendable {
    public let document: LintDocumentKey?
    public let snapshot: LintSnapshotIdentity
    public let finding: LintFinding
    public let fixIndex: Int
}
public enum LintFixPlanner {
    public static func plan(_ selections: [LintFixSelection], policy: LintFixPolicy = .init()) -> LintFixPlan
}
public struct LintFixPlan: Sendable {
    public let targets: [LintFixTarget]               // one per document, sorted by key
    public let conflicts: [LintFixConflict]           // overlap/insertion collisions, never resolved silently
    public let skipped: [LintSkippedFix]              // with explainable reason
    /// Checks every target snapshot before the host commits any change.
    public func validate(_ snapshots: [LintDocumentKey?: [UInt8]]) throws
    public func applying(to snapshots: [LintDocumentKey?: [UInt8]]) throws -> [LintDocumentKey?: [UInt8]]
}

public enum LintMessages {
    public static let supportedLanguages: [String]    // ["de", "en"]
    public static func text(for message: DiagnosticMessage, languageTag: String) -> String
}
```

`GMSetzer` adds a convenience facade that owns parsing, so `SetzerAnalysis`
keeps no parser dependency:

```swift
public enum MarkdownLint {
    public static func lint(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                            context: LintContext = .init(), configuration: LintConfiguration,
                            control: LintRunControl = .init()) throws -> LintReport
    /// Opt-in fix-all: at most `maximumRounds` (≤ 10) reparse/reanalyse rounds,
    /// repeated-state detection and an explicit stop reason.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              context: LintContext = .init(), configuration: LintConfiguration,
                              policy: LintFixPolicy = .init(), maximumRounds: Int = 10) throws -> LintFixAllResult
}
```

##### Supporting value types

These complete the signatures above. Each is a plain value; `open` marks a
`RawRepresentable` struct with static constants (design rule 1).

| Type | Shape |
| --- | --- |
| `LintSelectorStatus` | open: `canonical`, `alias`, `tag`, `ambiguous`, `unknown`, `unvalidatedAlias` |
| `LintDirectivePolicy` | open: `native`, `markdownlint`, `disabled` |
| `LintSettingOrigin` | layer origin, selector, optional configuration range |
| `LintConfigurationIssueCode` | open: `invalidSyntax`, `unknownKey`, `unknownRule`, `unknownOption`, `unknownPreset`, `invalidValue`, `duplicateKey`, `ambiguousSelector`, `unvalidatedAlias`, `cycle`, `missingOrigin`, `layerOrder`, `unsupportedConstruct`, `limitExceeded` |
| `LintTimestamp` | validated ISO 8601 date or date-time text supplied by the host; compared lexically after normalisation, never via the system clock |
| `LintForeignRegion` | source range, grammar name (`mdx`, `quarto`, ...), validated facts as `LintObject` |
| `LintSkippedRule` | Rule ID, detail and open `LintSkipReason`: missing requirement, missing extension, workspace scope, unknown rule, unsupported syntax or `incompleteRun` (`incomplete-run`). For deferred suppression auditing, detail is `LintCompleteness.rawValue`. |
| `LintDocumentReport` | document key and its `LintReport` |
| `LintWorkspaceFinding` | `LintFinding` plus its `LintLocation` and related `LintLocation`s |
| `LintDependencyEdge` | source key, target key, kind (`link`, `include`, `catalog`, `toc`), source range |
| `LintLinkOutcome` | open: `reachable`, `clientError`, `serverError`, `transportError`, `notChecked` |
| `LintFixTarget` | optional document key, `LintSnapshotIdentity`, ordered whole fixes/selections and flattened source-ordered edits |
| `LintFixConflict` | the competing selections and the overlapping byte range |
| `LintSkippedFix` | selection, missing consents and reason: stale, consent/review required, conflict, duplicate, no-op, invalid selection or unsupported safety |
| `LintFixAllResult` | accepted source/history, optional fresh report, issue and snapshot identity, unapplied plan, separate rejected report; stop (`converged`, `noApplicableFixes`, `roundLimit`, `repeatedState`, `conflict`, `incomplete`) |

##### Owner decisions on the proposal

| | Question | Decision (owner, 4 December 2026) |
| --- | --- | --- |
| A | Public custom-rule protocol in 1.1? | **No**, but the implementation must keep it possible later; see design rule 5 for the binding constraints. |
| B | Finding order | **As planned:** `LintReport` orders by byte location, rule ID and discriminator. `diagnosticReport` keeps the 1.0 `DiagnosticReport` order, which places severity before the code. |
| C | Complete-snapshot precondition | **Byte length plus SHA-512** over the whole snapshot, using an internal pure-Swift SHA-512, in addition to the exact edited bytes. Full snapshots are not retained in a plan. |
| D | Static rule-ID constants such as `LintRuleID.headingIncrement` | **Yes.** Each rule packet adds the constants for its rules; typos are caught at compile time and the additions are additive. |

#### Rule families and implementation packets

| Packet | Scope / deliverable | Required completion evidence |
| --- | --- | --- |
| **L11-A — catalogue and additive foundation** | Freeze every reference row and option profile; implement registry, descriptors, typed settings, completeness and deterministic reporting. Preserve all legacy entry points. | Catalogue coverage has no unclassified rows; legacy golden results/API baseline pass; independently authored source-position and ordering tests. |
| **L11-B — configuration and suppressions** | Native configuration plus markdownlint import, presets, per-path overrides, scoped inline exceptions and explainable effective settings. | Precedence/alias/unknown-option tests; Unicode/code/comment cases; configuration errors never underline unrelated document text. |
| **L11-C — whitespace and headings** | All spacing/newline/heading rules in the fixed markdownlint/remark inventories, including suspected malformed headings, heading consistency and duplicate scopes. | All reference option/default cases, positive and negative fixtures; legal code/literal text excluded as specified; legacy semantics unchanged. |
| **L11-D — lists, quotes and inline style** | Bullet/ordered/task lists, nesting/indentation, blockquote continuity, emphasis/strong/strikethrough, hard breaks and horizontal rules. | Tight/loose/nested/empty cases, tabs/projections, task-checkbox cases, emphasis-versus-literal examples and safe edit tests. |
| **L11-E — code, HTML and extension boundaries** | Code fence style/language, fenced/indented code, shell-prompt checks, HTML policy and supported callout/math/extension consistency. Explicit foreign-region handling. | Nested fences, info strings, opaque content and supported extension combinations; no execution or diagnostics inside protected content by accident. |
| **L11-F — links, images, tables and footnotes** | All local link/reference/image rules, descriptive link/alt text, table shape/pipes/alignment, footnote definitions/references and optional normalisation edits. | Escapes/entities, reference-label normalisation, Unicode, duplicate/unused definitions, code/HTML exclusions and original-byte fixes; no guessed targets. |
| **L11-G — metadata and deterministic document checks** | Front-matter structure/style, portable schemas, required sections/mentions/patterns, file/section/paragraph limits, repetition, terminology, readability and token-budget data. | Named schema/metric scope, grammar rejection tests, fixed clock/tokenizer inputs, no linguistic/model claims, every mdsmith/obsidian row classified. |
| **L11-H — project context and generated-region validation** | Cross-file links/fragments, caller-selectable slugs, resource/directory conventions, file kinds, cross-file metadata agreement, duplicate content and TOC/include/catalog/build freshness checks. | Multi-document fixtures; cycles, relative paths/case/duplicates/unknown permissions, incoming/outgoing references and stale input; dependency edges are portable values. |
| **L11-I — advisory fixes and batch planning** | Safe/review-required fixes, conflict detection, multi-file edit proposals, explicit fix-all rounds and explainable skipped fixes. | Exact-source preconditions, overlapping/insertion conflicts, idempotence/cycle detection and parse/semantic checks for the declared safe subset. |
| **L11-J — hardening, portability and reference acceptance** | Complete differential corpus, parser/spec regressions, API/DocC, minimum Swift/macOS/Linux checks and measured all-rule costs. | Protected spec IDs unchanged; old consumers compile; exact reference revisions/results retained; no unsupported row counted as parity. |
| **L11-K — source release and consumer handoff** | Final 1.1.0 identity, release notes, source-only archives and independent exact-version consumer. | Owner merge/release approval, immutable release commit/tag, reproducible source archives and compatible native lint API. Consumer UI remains separate. |

Order is A → B → C → D → E → F → G → H → I → J → K. I's low-level
fix metadata is designed in A and exercised by every earlier rule packet; the
batch orchestrator is finalised in I. Rule families do not wait until J for tests.
Each packet uses a scoped branch/PR and owner merge; do not rewrite or reuse the
unmerged throughput branch. If that work merges separately, rebase/reconcile and
rerun affected parser equivalence checks before combining claims.

#### Work packages (PR-sized)

**Owner decisions, 4 December 2026:** the packets above are split into the
PR-sized work packages below; each uses its own branch from `main` and an owner
merge. The `.recommended` preset is delivered early as a vertical slice (WP10)
across C and F, so that the new API is proven on real rules before the large
families build on it. The remaining packet order is unchanged. After WP01
reported 168 distinct native rules (see the
[frozen reference ledger](#frozen-reference-ledger-planning-baseline)), the owner
kept the complete scope in 1.1, including WP20 and WP22 (4 December 2026).
This table records the agreed package sequence; the [current-state record](#current-state) identifies implemented and merged work.

| WP | Packet | Scope | Done when |
| --- | --- | --- | --- |
| **WP01 — machine-readable ledger** | A | Move the 427 frozen rows into a data file with a Python check; map every row to a planned `gmsetzer.lint.<name>` ID or a boundary class and merge overlaps. | No unclassified row; pinned revisions and counts verified; the number of distinct native rules is reported for the scope decision. |
| **WP02 — API proposal review** | A | Final additive signatures for the planned values/services, including low-level fix metadata. Documentation only. | Owner has reviewed and accepted the signatures. |
| **WP03 — catalogue types** | A | `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference`, `LintValue` and typed options; the three legacy rules described without new enum cases. | API check shows only additive changes; legacy golden results unchanged. |
| **WP04 — analyzer and report** | A | `LintAnalyzer`, `LintReport`, `LintRunControl`: shared single traversal, deterministic ordering, completeness, limits and cancellation. | Ordering/source-position tests; off mode produces no findings. |
| **WP05 — messages** | A | `LintMessages` English/German infrastructure. `LintFixDescriptor` (`safe` / `review-required`) moved to WP04 because `LintFinding` needs it. | Every later rule can ship its messages with it. |
| **WP06 — analysis measurement baseline** | A/J | Committed harness for pure analysis cost with frozen inputs. | Harness committed; the measured run follows owner authorisation. |
| **WP07 — native configuration** | B | `LintConfiguration`, compiler, `.none`/`.recommended`/`.consistent`, canonical identity, JSON/JSONC reader for `.gmsetzerlint.json(c)`. | Precedence/unknown-option tests; configuration issues separate from findings. |
| **WP08 — inline directives** | B | Native directives in eligible HTML comments only; scoped suppressions. | Code/escaped/malformed directive cases. |
| **WP09 — markdownlint import** | B | YAML subset, MD aliases/names/tags and markdownlint directives in their profile. Needs WP11a and the alias acceptance WP09a; WP11b is not a prerequisite. | Aliases run only where WP09a verified them; rejected YAML constructs reported. |
| **WP10 — `.recommended` slice** | C/F | MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053, MD056, MD059 equivalents plus `footnote-undefined` and `frontmatter-duplicate-key`. | Complete fixtures, messages and fixes for the preset; first analysis cost measured. |
| **WP11a — C1 core whitespace and lines** | C | `hard-tabs` (MD010), `multiple-blank-lines` (MD012), `final-newline` (MD047), `line-ending-style`, `indentation-character`, `multiple-consecutive-spaces`. | Fixtures protect Markdown indentation, code and hard breaks; safe fixes keep structure and displayed text, structural or literal edits need review. |
| **WP11b — C1 text hygiene** | C | `character-spacing`, `cjk-latin-spacing`, `ellipsis-character`, `hyphenated-line-break`, `invalid-utf8`, `invisible-characters`, `mojibake`, `merge-conflict-markers`, `unclosed-html-comment`. | Conservative detection, above all for mojibake, invisible characters and typography; meaning-changing fixes need review. |
| **WP09a — markdownlint alias acceptance** | B/J | The 13 markdownlint mappings of WP10 and WP11a (MD001, MD009, MD010, MD012, MD024, MD042, MD045, MD047, MD051, MD052, MD053, MD056, MD059) against the pinned markdownlint: defaults, every supported option and normalised findings including source ranges and exclusions; the six open WP10 comparison cases are included. | Option and finding parity marked verified only with an executed receipt; fix parity is a separate dimension; unresolved aliases stay blocked. |
| **WP09b — host settings support** | B | The library side of a settings screen in which every rule can be switched and configured, including a global off switch; see [Settings support](#settings-support-for-host-applications). | Settings round trip, global off, option metadata and validation tests; no UI type in the library. |
| **WP12 — C2 length rules** | C | MD013, heading/line length with explicitly defined measurement units. | Unit/profile fixtures, including markdownlint counting. |
| **WP13a — C3 heading spacing** | C | Six rules: MD018–MD023, including open/closed ATX separators, blank lines and indentation. | Own/reference option and source-range evidence; safe versus review-required fixes; legacy rules unchanged. |
| **WP13b — C3 heading style and structure** | C | Five rules: MD003, MD025, MD026, MD036 and MD041; consistent style follows the first occurrence. | Packet C evidence; legacy heading semantics unchanged. |
| **WP14 — D1 lists** | D | Markers, indentation, ordered values, spacing, task checkboxes. | Packet D evidence for list rows. |
| **WP15 — D2 quotes and inline style** | D | Blockquotes, emphasis/strong/strikethrough markers, hard breaks, horizontal rules. | Packet D evidence for the remaining rows. |
| **WP16 — E code, HTML, extensions** | E | Code style/language, shell prompts, HTML policy, extension consistency; foreign syntax classified `unsupported-syntax`; `flavor-compatibility` (moved from C by owner decision, 4 December 2026). | Packet E evidence. |
| **WP17 — F1 links, references, images** | F | Remaining link/reference/image and literal-URL rules, definition order/case. | Packet F evidence for these rows. |
| **WP18 — F2 tables and footnotes** | F | MD055, MD058, MD060, padding/alignment/hidden cells, footnote rules. | Packet F evidence for the remaining rows. |
| **WP19 — G1 front matter and schemas** | G | Front-matter structure/style and the declarative schema subset. | Packet G evidence for these rows. |
| **WP20 — G2 metrics and structure** | G | Required sections, proper names, limits, repetition, readability, token budget. | Packet G evidence. |
| **WP21 — H1 workspace analysis** | H | `LintWorkspaceAnalyzer`: cross-file links/fragments, slugs, file-name rules. | Packet H multi-document evidence. |
| **WP22 — H2 generated regions and C completion** | H/C | TOC/catalog/include and supplied build freshness; six outstanding heading rules. Full-snapshot identity foundation brought forward from WP23. | Packet H/C evidence. |
| **WP23 — fix planner** | I | `LintFixPlanner`: multi-file plans, conflicts, at most ten fix-all rounds. | Packet I evidence. |
| **WP24 — reference acceptance** | J | Differential runs against the pinned reference tools under `Tools/`. | Packet J evidence; long runs need owner authorisation. |
| **WP25 — hardening and performance** | J | Platforms, regressions and all-rule cost against the acceptance ceilings. | Packet J evidence. |
| **WP26 — 1.1.0 release** | K | Release identity, notes and archives. | Packet K evidence; tag and release only after separate owner confirmation. |

Order: WP01 → WP02 → WP03–WP06 → WP07–WP08 → WP10 → WP11a → WP11b → WP09a →
WP09 → WP09b → WP12 → WP13a → WP13b → WP14–WP22 → WP23 → WP24–WP25 → WP26. Every rule package adds its fixtures,
messages and ledger rows; it does not wait for J.

#### Configuration and rule semantics

- **Native presets:** `.none` is the API default. `.recommended` selects the
  native equivalents of MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053,
  MD056 and MD059, plus `gmsetzer.lint.footnote-undefined` and
  `gmsetzer.lint.frontmatter-duplicate-key` when those extensions are selected.
  `.consistent` adds the equivalents of MD003, MD004, MD029, MD046, MD047,
  MD048, MD049 and MD050, inferring supported markers from the first valid
  occurrence at the documented document/list scope and identifying that origin.
  `.markdownlint` selects exactly the 53 frozen upstream rules/default options,
  without silently adding project or extension checks. A records the concrete
  descriptors/alias mappings for these fixed memberships. Conflicting policies
  never all become enabled accidentally.
- **Resolution:** host-provided explicit overrides follow ordered project layers
  from outermost to nearest. Native project data uses `.gmsetzerlint.json` or
  `.gmsetzerlint.jsonc`; importing `.markdownlint.json/.jsonc/.yaml/.yml` is explicit
  input, not a filesystem scan. `extends` references are resolved by the host and
  supplied as a bounded acyclic graph; missing/cyclic origins are configuration issues.
- **Compatibility:** accept the frozen MD aliases/names, documented tags/options,
  severities and comment directives only in their declared profile. Preserve
  meaningful source order for default/tag/explicit assignments; canonical final
  identity is independent of process hashes. Unknown rules/options and unsupported
  executable configs/custom plugins are reported, never silently dropped.
- **Data formats:** JSON is complete for configuration data; JSONC supports line/
  block comments and trailing commas outside strings. YAML supports mappings,
  sequences, quoted/plain scalars and block scalars required by named fixtures;
  anchors, merges, aliases, tags and executable extensions are rejected explicitly
  until individually specified. Duplicate keys, non-finite/out-of-range numbers,
  nesting and byte limits have deterministic errors. This is a declared import
  subset, not a complete YAML/TOML/CUE implementation.
- **Inline policy:** support GMSetzer directives and the frozen markdownlint
  disable/enable/line/next-line/file/capture/restore/configure behaviours in that
  compatibility profile. Parse actual eligible HTML comments, not arbitrary matches
  in code or escaped literals. Scope names use canonical aliases and validated
  original coordinates; malformed/unknown directives are separate diagnostics.
- **Style measurement:** define each rule's units, hard-break exclusions, nested
  projections and source-versus-decoded text. markdownlint profile reproduces its
  pinned counting/normalisation; native Unicode modes are separately named.
  Display width in a consumer's font is not a library byte/character count.
- **Context:** required metadata/resource/project facts are advertised by each
  descriptor. Incomplete facts produce an explicit incomplete/unknown outcome,
  not false findings. External URL verification consumes host-supplied receipts;
  request scheduling, authentication, rate limiting and network effects remain host-owned.
- **Schemas:** native declarative schemas cover required/allowed keys, primitive
  field types, enum/range/count constraints, nested mappings/sequences, literal/glob
  patterns and field-agreement constraints. Unknown schema constructs are rejected.
  Typed front-matter/kind data and constraints are reusable without application names.
- **Metrics:** word/character/section counts name their Unicode/tokenisation policy.
  Readability states its formula and applicable language; token counts require a
  named supplied tokenizer or are explicitly estimates. No current locale, clock,
  model, network or filesystem is consulted. Time-dependent metadata uses a supplied
  clock value; generated/build freshness uses supplied expected content/receipts.
- **Generated regions:** built-in TOC/catalog expectations can be derived from
  supplied documents/paths; include/build expectations may be supplied. Validate
  declared boundaries and cycles. Never execute a recipe, include a real file or
  overwrite content. Renames/moves return dependency information and advisory
  multi-file edits, not filesystem operations.

#### Fix and editor handoff contract

Mark fixes as `safe` or `review-required` with a reason; absence of a fix is
normal. A safe fix must preserve the declared Markdown/extension semantics and
unaffected original bytes. Reflow, front-matter key reordering, case changes,
link rewrites and supplied-clock edits require explicit policy/consent. Never
silently sort lists, change hard breaks, discard comments or deduplicate metadata.

A plan checks complete input-snapshot identity in addition to edited substrings.
All target documents are checked before a host commits any multi-file change.
Collisions are surfaced rather than resolved by whichever rule ran last. Fix-all
is opt-in; use at most ten explicit rounds, reanalysis on each new snapshot and
repeated-state detection. Stop with remaining findings/conflicts/incomplete status;
do not call that a fully fixed document. Parsing for semantic validation belongs
to the facade/host, not a new parser dependency in `SetzerAnalysis`.

The consuming editor owns blue wavy underlines, severity presentation, hover/
context menus, problem lists, accessibility rotors, localization preferences,
latest-result scheduling and undo/IME-safe application. GMSetzer supplies every
required range, stable message key/arguments, explanation, related target and fix.
No color, SwiftUI/AppKit/UIKit type or application revision enters the library.
The library can be accepted by independent consumers before editor UI acceptance.

#### Settings support for host applications

Owner decision, 4 December 2026: every rule must be switchable and configurable
in a host application's settings, including a global switch that turns linting
off, and with everything such a screen needs. The settings screen itself stays
in the consuming application; GMSetzer supplies the data and operations, without
SwiftUI/AppKit/UIKit types. WP09b closed the gaps below; later rule packages
need no settings work because the screen is driven by the catalogue. The
consumer view is in [host settings support](README.md#host-settings-support).

| Need | Library support | State |
| --- | --- | --- |
| Global off switch | `LintConfiguration.off` does no analysis work and reports nothing; a host toggles between it and the compiled configuration. The layer key `fixes` (`LintFixOffer`: `all`, `safe`, `none`) filters proposals without changing findings; inline directives switch off with `directives: disabled`. | Exists (off WP04, fix offer WP09b) |
| List every rule | `LintRuleCatalog.builtIn.descriptors` with ID, category, tags, default severity, scope, required extensions/context, fix capability and foreign references; English/German name and explanation through `LintMessages`. Rules that need an absent extension or context are shown as unavailable with the reason, not hidden: `LintRuleCatalog.availability(of:in:)` gives the analyzer's skip reason and detail. | Exists (availability WP09b) |
| Group, search, filter | Category and tags, canonical ID, foreign identifiers and names, localized text. | Exists |
| Switch and tune one rule | A host layer with `LintRuleAssignment`/`LintRuleSetting`: enabled, severity and options; selectors also work for tags (switch a whole group). | Exists (WP07) |
| Typed option controls | Each option has a public, read-only shape so a UI can render a toggle, number field with range, choice list, text, list or regex field, plus its default and localized explanation: `LintOptionKind.control` (open `LintOptionControl`), `integerRange`, `numberRange`, `choices`, `element`, `fields` and `accepts(_:)`. | Exists (WP09b) |
| Presets and reset | Presets as starting points; reset one rule, a group or everything to the preset or rule defaults; list the settings that differ from the chosen preset: `LintConfigurationLayer.resetting(_:to:catalog:)` with `LintResetTarget` (`inherited`, `ruleDefaults`) and `LintConfiguration.differences(from:for:)`. | Exists (helpers WP09b) |
| Explain the effective value | `effectiveRules(for:)` with the origin of every value (preset, project file, host layer). | Exists |
| Validate input | Compiler issues with codes, localized messages and the selector/option they concern, so a UI can mark the field; issues carry `selector`, `rule` and `option`. | Exists (field reference WP09b) |
| Persist and share | Write a host layer back as canonical `.gmsetzerlint.json`, so `read(write(layer))` reproduces it and CLI/CI use the same settings; comments of hand-written files are not preserved. markdownlint files are imported since WP09. `LintConfigurationWriter.write(_:extends:)` writes native layers only. | Exists (writer WP09b) |
| Per-folder and per-file rules | Path overrides and inline directives. | Exists (WP07/WP08) |
| Fix preferences | Offer safe fixes only, or also review-required ones (`fixes: safe`); consents such as `linkRewrite` are granted by the fix planner when fixes are applied. | Offer filter exists (WP09b); independent review/consent grants exist in the WP23 planner |
| Apply changes | A changed setting changes `identity`; the host reanalyses without reparsing, except when parser extensions change. | Exists |

WP09b acceptance: tests show that the global off switch does no rule work; that
every built-in option has a public shape, default and German/English
explanation; that writing and reading a host layer round-trips, including
options, path overrides, preset and directive policy; that reset and preset
difference helpers are exact; and that an invalid option value yields an issue
naming the rule and option. The public additions are additive and checked by the
API check. Consumer UI acceptance remains outside this repository.

#### Acceptance gates and retained evidence

**21 December release exception:** the owner chose release preparation with
unmet/unqualified performance objectives documented as known limitations.
L11-G06 latency/full-campaign closure and parallel production adoption no longer
block 1.1 preparation. This does not mark them passed or waive resource bounds,
correctness, compatibility or the remaining final-source checks. Preserve the
original targets and evidence; see the [decision](Plans/release-1.1-readiness.md).

| Gate | Mandatory result before 1.1 release |
| --- | --- |
| L11-G01 coverage | Every frozen reference entry and option is classified and traceable to an own rule or an explicit boundary; every claimed equivalent has an executed comparison. No unclassified/untested in-scope row is accepted as complete. |
| L11-G02 correctness | Independently authored positive/negative/corner fixtures for every rule; LF/CRLF/CR, BOM, tabs, Unicode/combining/emoji/RTL/CJK, invalid bytes, empty input, projected containers and all supported extensions. No global regex substitute for Markdown context. |
| L11-G03 compatibility | Frozen 1.0 signatures, enum cases, defaults, old native findings/messages/fixes and all 652 CommonMark/672 GFM protected example IDs preserved. Do not edit the baseline to make regressions disappear. |
| L11-G04 deterministic/config | Stable effective configuration, output order and suppression scope; complete error reporting for unknown/unsupported/duplicate/cyclic data; off mode remains off. |
| L11-G05 edits | Source/semantic preservation for the safe subset; stale/overlap/CRLF/scalar/invalid-byte cases; independent multi-file snapshot validation; deterministic skipped edits and convergence limits. |
| L11-G06 bounds/performance | Measure pure analysis separately from parse/index, fixes and workspace loading. Reuse shared passes; no per-finding reparse or quadratic all-line rescans. Respect existing parser budgets, including off mode. |
| L11-G07 platforms | Current/minimum Swift 6.2, Debug/Release and existing macOS/Linux lanes; declared Apple target builds and independent clients. Minimum-OS runtime/UI evidence remains scoped separately. |
| L11-G08 docs/release | Every descriptor has options/defaults, examples, exclusions, fix-safety and English/German messages; warnings-as-errors DocC and API check pass. Release identity/notes/archives match the exact accepted source; owner separately authorises tag/release. |

Retain fixtures, catalogue/reference identities and machine-readable outcomes in
existing Tests/Tools and `Docs/Validation` locations, with hashes and exact
commands. Do not import another project's implementation, translated source,
AI-paraphrased algorithm or foreign test bodies. Their published specifications,
rule documentation and program behaviour are references; develop our own code
and fixtures. Test-only reference tools are pinned under Tools and never become
library runtime dependencies.

Prepare these campaigns per packet; commands below describe the intended checks,
not new executed evidence:

```sh
swift test --filter LintCatalogTests
swift test --filter LintConfigurationTests
swift test --filter WhitespaceRuleTests
swift test --filter WorkspaceLintTests
swift test --filter LintFixPlannerTests
swift test --filter LintFixAllTests
swift test
swift test -c release
swift test --package-path Tools/SetzerTools
swift run --package-path Tools/SetzerTools setzer-tools build-docs
swift run --package-path Tools/SetzerTools setzer-tools check-api --graph-dir .build/documentation/symbolgraph
```

The named suites now exist; a zero-match filter is not evidence. These command
examples do not substitute for the per-packet execution records. Obtain existing required authorisation for
long test/benchmark campaigns before execution. Use existing Linux hosts/CI;
creating VMs/containers is not part of this plan. No new execution is implied by these command examples.

For the recommended single-document preset, initial Release acceptance ceilings
on the existing declared Mac benchmark host are **5 / 50 / 250 ms additional
analysis** at nominal 100 KB / 1 MB / 5 MB, excluding parse and loading. Freeze
inputs/runtime identity and establish the first measured baseline in A/J; these
are proposed acceptance limits, not existing results or portable promises.
The WP06/WP10 harness is `LintBenchmarks` in `Tools/`. It parses frozen
`mixed-v1` at nominal 100 KB / 1 MB / 5 MB once outside the clock and measures
`.off`, the three 1.0 rules through `NativeAnalyzer`, and `.recommended`.
All three use the same GFM profile, selected in WP10 before the first measured
baseline; the original WP06 unmeasured harness used CommonMark. Actual sizes
are 100,284 / 1,000,100 / 5,000,500 UTF-8 bytes. The corpus contains no front
matter or footnotes, so those two conditional members do not run. The repeated
headings/link text cause `.recommended` to reach its 10,000-finding cap at
5 MB; this is explicitly partial and cannot satisfy the full-document gate.
WP25d2 retains these nine mixed-v1 controls and adds three frozen complete
recommended/GFM candidates. There is still no markdownlint/all-rule timing mode;
compatibility acceptance does not add one automatically. List with
`swift package --package-path Tools benchmark list --target LintBenchmarks`;
measured runs follow the [performance measurement](#performance-measurements)
rules and need owner authorisation. Owner decision, 4 December 2026: the first
measured baseline runs with WP10, when the `.recommended` preset exists; an
`.off`-only run would show little.
After building/listing, `swift run -c release --package-path Tools/SetzerTools
setzer-tools lint-benchmarks --tool Tools/.build/release/BenchmarkTool --binary
Tools/.build/release/LintBenchmarks --output /path/to/new-results --run` executes the authorized twelve cases through
the direct driver (nine controls plus three complete GFM candidates). It records source/binary/allocator hashes, environment,
configuration identities, actual sizes, preflight completeness and raw output.
Warmup is one iteration, with at most 10,000 iterations / five seconds per case.

WP10 measured medians on Apple M2 / 16 GB / macOS 27.0.1 / Swift 6.4.2 /
Xcode 27.2 (4 December 2026), pure analysis over GFM parses:

| Actual UTF-8 bytes | Off | Native legacy | Recommended | Recommended completeness |
| ---: | ---: | ---: | ---: | --- |
| 100,284 | below 1 μs display resolution | 0.332 ms | 4.608 ms | Complete, 547 findings |
| 1,000,100 | below 1 μs display resolution | 3.332 ms | 44.335 ms | Complete, 5,473 findings |
| 5,000,500 | below 1 μs display resolution | 17.809 ms | 115.147 ms | Partial, 10,000-finding cap |

The [optimized receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/optimized/receipt.json)
identifies committed source `55f20c5`, a clean tree, binaries/allocator/lockfile,
configuration, actual sizes, sample counts and unchanged hashes. The 100 KB /
1 MB medians fall under 5/50 ms; the partial 5 MB result cannot close the 250 ms
full-document gate. Off mode has real samples and zero allocation requests;
its displayed zero median is a resolution limit, not a claim of zero time.
No own build/test workload ran during timing; the desktop host was not dedicated
and active desktop/system background processes were observed. These results are
scoped evidence, not portable latency promises.

The [initial measured series](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/initial/receipt.json)
at `9f8b461` records 7.541 / 75.497 / 172.098 ms for recommended analysis
(last case partial), exceeding the first two ceilings. Both earlier driver
attempts are retained: a tagged-name filter produced no samples, and the next
attempt rejected a real off-mode median rounded to zero. Neither is counted as
a successful series. The [sampling profile](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/profile/gmsetzer-wp10-profile.sample)
is diagnostic evidence only; its instrumented run is not an acceptance timing.
Measure full compatibility/all-rule workloads separately within the existing
all-services **10 / 200 / 1000 ms** goal. A conflict with an established parser/
service budget requires review; never silently enlarge a gate. Workspace
measurements use fixed 1,000/10,000-document fixtures, include dependency-graph
construction and report peak resident memory; repeated changes may reuse
host-supplied immutable indexes, with full-invalidation equivalence checks.


#### Frozen reference ledger (planning baseline)

Captured on 4 December 2026 from first-party documentation/package metadata.
These rows assign work and define comparison inputs; they do not report passes.
Reference IDs are not GMSetzer implementation code. Every option/default, native
ID, positive/negative fixture and reference result is filled into the executable
coverage ledger by L11-A/B and updated with its owning packet. Compatibility is
only claimed after those checks. All seven input lists are exhaustive at their
pinned revisions; overlaps do not inflate the native rule count.

| Reference | Frozen source | Entries | Authoritative catalogue |
| --- | --- | ---: | --- |
| markdownlint | `92992da11c2da77f8c4261378563098f3dc77f80` | 53 | [documentation](https://github.com/DavidAnson/markdownlint/blob/92992da11c2da77f8c4261378563098f3dc77f80/doc/Rules.md) |
| remark-lint (maintained packages) | `ce81d46b649884aae040562c670c588dd32d706d` | 80 | [documentation](https://github.com/remarkjs/remark-lint/blob/ce81d46b649884aae040562c670c588dd32d706d/readme.md) |
| mdsmith | `28af6a912eaa37361e3a6419363d43400498b9d7` | 74 | [documentation](https://github.com/jeduden/mdsmith/tree/28af6a912eaa37361e3a6419363d43400498b9d7/internal/rules) |
| rumdl | `7b3d918b5a746ed1ac12003bcc39a2eb09601de9` | 91 | [documentation](https://github.com/rvben/rumdl/blob/7b3d918b5a746ed1ac12003bcc39a2eb09601de9/rules.json) |
| obsidian-linter (documented rules) | `4a73414626c3c8bd66329d4f507b724e9a436855` | 68 | [documentation](https://github.com/platers/obsidian-linter/tree/4a73414626c3c8bd66329d4f507b724e9a436855/docs/docs/settings) |
| mado (documented matrix entries) | `fa8fca7837f235efe5ed1472b237c8f56d72c2b0` | 38 | [documentation](https://github.com/akiomik/mado/blob/fa8fca7837f235efe5ed1472b237c8f56d72c2b0/README.md) |
| gomarklint | `250fbe1aace625f5c53f27eff3aabd1b2d0e04a0` | 23 | [documentation](https://github.com/shinagawa-web/gomarklint/blob/250fbe1aace625f5c53f27eff3aabd1b2d0e04a0/docs/content/docs/rules.md) |

The [discovery comparison](https://mdsmith.dev/background/markdown-linters/)
also names formatters, prose frameworks and application products. Prettier,
Panache, textlint's arbitrary npm plugins, Hugo, mdbase and Obsidian application
behaviour are not blanket compatibility targets. Their overlapping Markdown
checks fit the families above; complete execution engines/new grammars need
separate scope. Vale is explicitly excluded by the owner.

`native` means independently implemented analysis of supported syntax/data;
`host-input` means the same API can check supplied facts but performs no effects.
The foreign-syntax and execution boundaries remain visible and are never counted
as complete native parity. Legacy MD002/MD006 requests from mado need separately
named compatibility rules/fixtures; do not silently alias them to newer defaults.

The machine-readable [reference ledger](Validation/L11/reference-ledger.json)
is the single source for all 427 entries (WP01). Each entry records its packet,
boundary class, the planned `gmsetzer.lint.<name>` rules it maps to, its
equivalence status and a rationale where needed; the ledger also lists every
planned rule with its owning packet. Check it with:

```sh
swift run --package-path Tools/SetzerTools setzer-tools lint-ledger --summary
```

The check rejects unclassified or duplicate entries, unknown or malformed rule
IDs, boundary classes that claim rules, native entries outside their rule's
packet, unreferenced rules not marked as GMSetzer-only, and reference counts
that differ from the table above. On 4 December 2026 the seven catalogues were
compared with their pinned upstream revisions: every list matches exactly. The
[comparison receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-catalogues.json) records each
downloaded file's URL, size and SHA-256; repeat it with
`swift run --package-path Tools/SetzerTools setzer-tools reference-catalogues --fetch <empty-directory>`
(needs network access).

**WP01 result (planning data, no executed equivalence):** the 427 entries map to
**168 planned native rules** (B 1, C 38, D 30, E 14, F 38, G 31, H 16).
`gmsetzer.lint.frontmatter-duplicate-key` is GMSetzer-only. Entry classes:
378 `native`, 30 `host-input`, 16 `unsupported-syntax` (directive, MDX/JSX,
Quarto, Slidev, Dataview fields, Obsidian inline tags), 2 `host-product`
(mdsmith git hooks and build-recipe safety) and 1 `excluded` (the obsidian-linter
paste page's "Limitations" section, which is not a rule). No entry is `alias`
yet: an alias is assigned only after its mapping is validated. Every mapped
entry starts as `unverified`. WP24 verifies all 53 markdownlint references
against the explicitly named `markdownlint-0.42.2` profile. The ledger retains
prior native-profile classifications separately as `nativeProfileEquivalence`;
old differences are not rewritten as native equivalence. The six other tools'
option/default profiles are explicit native-profile boundaries, with their raw
executed observations retained independently from compatibility claims.

Classification moved 24 entries to another packet so that one rule has one
owner; each keeps its former packet as `plannedPacket`. Examples: all
emphasis-as-heading entries join C with MD036; checkbox rules join D with task
lists; rumdl MD087 (unused disable comments) joins B with inline directives;
paste-time rules are host-supplied fragments in I; Quarto, Slidev, Dataview
and Obsidian-tag entries are foreign syntax in E; MD057 and MD073/MD074 join
the workspace and generated-region work in H.

Owner decisions, 4 December 2026: WP11 is split into WP11a (core whitespace and
lines) and WP11b (text hygiene); `flavor-compatibility` moves from C to E with
WP16 (now C 37, E 15; 25 moved entries); the markdownlint alias acceptance is a
separate package WP09a after WP11b and before WP09. Fix parity stays a separate
evidence dimension and does not block executable aliases.

<a id="12--tools-for-ai-agents-and-automation"></a>

### 1.2 — portable document services

**Status:** published as 1.2.0; four-package scope approved by the owner on
22 December 2026 after publishing 1.1.0. All WP12 APIs are merged via PR #96
(`0cf761e`), with implementation/platform qualification recorded above. Release
1.2.0 is now published; see [contracts](DocumentServices.md) and the
[release record](Validation/Release/1.2.0.md).
The [detailed plan](Plans/release-1.2-document-services.md) defines delivery order,
architecture, per-package acceptance and the integrated release gate.

| Order | Package | Library deliverable |
| --- | --- | --- |
| 1 | WP12.1 — sections and shared contracts | Public section relationships, heading/body ownership and exact original-source selections; shared result/provenance/limit conventions |
| 2 | WP12.2 — text projections and metrics | Policy-defined text with original-source mapping and public document/section/subtree metrics, reusing reviewed internal lint services |
| 3 | WP12.3 — traversal and typed queries | Source-ordered traversal, subtree control and typed block/link/image/task/table results suitable for consumer-defined structured output |
| 4 | WP12.4 — protected source partitions | Deterministic complete byte partitions, protected block boundaries and explicit oversized/unsupported cases |

**Common contract:** immutable document ownership, exact original byte ranges
and ordered segments, explicit generated text, completeness/limits/cancellation,
additive 1.x APIs, no Foundation/runtime dependencies and macOS/Linux acceptance.
Preserve existing lint/HTML/fix semantics and every protected specification ID.
Do not publish private lint caches or freeze internal AST storage as an output
format. Existing internal metrics/section facts are implementation inputs, not
an automatically valid extraction API.

**GMSetzerCLI and other adapters own:** selectors and snapshot-scoped output IDs;
JSON/JSONL envelopes/schema versions and SARIF; tokenizer/model integration,
context ranking/packing, agent presets and MCP; configuration discovery,
filesystem/process/terminal access and exit codes. The library supplies typed
Markdown facts and source provenance. CLI milestones and versions remain
independent, and shipping consumers adopt tested tagged library releases.

**Done when:** all four packages and public examples are accepted; source
partitions reassemble every original byte exactly once; protected blocks are
never silently cut; limits do not masquerade as complete results; six DocC
catalogs, the frozen/source-compatible API guards, protected corpora,
macOS/Linux Debug/Release, independent consumers and declared Apple-target
builds pass for the exact release source. Release publication needs separate
owner approval. No sibling consumer checkout is needed to build or test.

**Follow-up:** 1.3 delivered public Markdown writing and HTML input; see the
[detailed plan](Plans/release-1.3-markdown-writer.md). The agreed 1.4 scope is
subtree output and writing existing extensions; new syntax and general
transformations remain later work. Source-splice editing still
needs an independent reparse/stale-source contract. Streaming/incremental parsing
and parallel-lint production integration are not part of 1.2. Apple UI/model-provider
integrations remain in consumers.

### 1.3 — public Markdown writer and HTML input

**Status:** WP13.1–3 merged via PR #99 (`d285409`) after integrated
qualification and published as 1.3.0. See the [release record](Validation/Release/1.3.0.md). This supersedes the former 1.3 syntax / 1.4
writer ordering and the unscheduled HTML-input proposal of 20 December.
The [detailed plan](Plans/release-1.3-markdown-writer.md) defines delivery packages,
semantic acceptance and the import boundary for future scanned documents.

**Goal:** expose a public, consumer-neutral writer that emits normalized
CommonMark/GFM from a validated document tree. Deliver it first, then a bounded
HTML reader using the same tree-to-Markdown path. HTML conversion takes priority
over additional authoring syntax.

| Order | Package | Library deliverable |
| --- | --- | --- |
| 1 | WP13.1 — writer and semantic contract | Public AST-to-Markdown API, explicit CommonMark/GFM profile, generated-tree ownership, structured conversion reports and strict/best-effort modes |
| 2 | WP13.2 — formatting options | Deterministic indentation, list markers/numbering, fences and safe line-wrapping policy |
| 3 | WP13.3 — HTML input | Bounded document/fragment reader, caller-controlled link/image destinations and explicit conversion losses |
| Optional | WP13.4 — subtree Markdown output | Self-contained section/subtree output with reference dependencies; defer to 1.4 if not independently accepted |
| Gate | WP13.R — integrated acceptance | Semantic round trips, normalization stability, public consumers, API/DocC/spec/platform qualification |

**GMSetzerCLI and other adapters own:** files, stdin/stdout, `mdsetzer format`,
Markdown output selection, `--check`, preview/diff and controlled overwriting.
The library owns serialization and semantic correctness. CLI versions remain
independent and adopt a tested published writer tag.

**Done when:** parse/write/parse preserves the declared semantic model for
CommonMark and GFM, formatting is stable on repetition, supported HTML converts
through the public writer and unsupported content cannot silently appear
successful. New APIs remain additive, portable and runtime-dependency-free.
A normalizing writer does not preserve original spelling or whitespace.
Structured conversion reports, a strict default with explicit best-effort
opt-in, HTML fragments and caller-controlled link/image handling are required
scope. Optional subtree output must not delay the required release packages.

<a id="html-input--planned-for-13"></a>

<a id="html-input--13-feature-branch"></a>

### HTML input — 1.3 (merged)

**Goal:** read HTML into a validated document tree, then use the public 1.3
writer for Markdown. Typical inputs are pasted rich text, clipped web pages,
HTML files and HTML that GMSetzer itself rendered. WP13.3 follows writer
acceptance; arbitrary CSS/browser layout fidelity is outside its contract.

- Cover a declared subset of headings, paragraphs, emphasis, links, images,
  lists, block quotes, code and GFM tables. Extensions need explicit coverage.
- Define text fallback, omission or refusal for unsupported elements, with
  conversion diagnostics; scripts, styles and event attributes are discarded.
  Apply the existing safe URL policy before emitting Markdown destinations.
- Keep parsing bounded for malformed or hostile inputs, without network/resource
  loading, Foundation or runtime dependencies; reuse generated entity data.
- Keep HTML input provenance separate from generated Markdown coordinates.
- Accept full documents and fragments through explicit input modes, including
  standalone paragraphs, lists, tables and mixed block/inline content.
- Provide an optional caller base URL and a pure link/image destination mapper;
  validate destinations before and after mapping, without fetching resources.
- Reuse public structured conversion reports and strict/best-effort modes.
  Strict mode refuses semantic loss; best effort reports every simplification
  or omission. Limited reports/results must not appear complete.

**Done when:** render/read/render and HTML/read/write/parse tests preserve the
specified subset; malformed inputs terminate within budgets and conversion
losses are visible. Strict mode accepts the declared lossless subset; foreign
HTML outside that subset needs explicit best-effort handling or refusal. See
[WP13.3](Plans/release-1.3-markdown-writer.md#wp133--html-input).

### Future scanned documents — shared writer, separate import adapters

Scans and image/PDF documents can use the same validated-tree-to-Markdown path
after OCR and layout recognition. OCR engines, PDF/image decoding, model/provider
integration, files and resource loading belong in adapters, outside the portable
core and outside 1.3. A later import design must retain page/region provenance,
recognition uncertainty, reading order and explicit unsupported-layout handling.
The 1.3 writer must accept validated generated trees without requiring invented
Markdown source ranges. This prepares reuse without promising an OCR feature.

### 1.4 — self-contained Markdown output and existing extensions

**Owner-agreed focus, 23 December 2026:** finish the deferred WP13.4 subtree/
section writer and writing coverage for existing front matter, footnotes, math,
alerts and callouts. The [1.4 delivery plan](Plans/release-1.4-writer-completeness.md)
defines four work packages, selection/dependency rules, matching reparse grammar,
strict/refusal behavior and release gates. Implementation merged through [PR #101](https://github.com/kerker00/GMSetzer/pull/101)
as `8d66c13` and is published as 1.4.0. Exact-main qualification, targeted tagged
recovery and publication are recorded in the [release record](Validation/Release/1.4.0.md).

**Done when:** selected output is self-contained, resolves necessary reference/
footnote dependencies deterministically and preserves its decoded meaning after
reparse. Existing opt-in extension output has explicit configuration, collision/
nesting rules and verified payload semantics. Source-free trees, bounds and
cancellation remain supported; no stale or invented source coordinates escape.
CommonMark/GFM defaults and 1.x source compatibility remain protected.

New syntax and general transformations move to later independently scoped work:
wikilinks, heading IDs/classes, definition lists, highlight, superscript/subscript,
spoiler/inserted spans, smart punctuation and emoji. Source-splice editing still
requires its own invalidation contract. OCR/scan/PDF engines remain later adapters.

### 1.5 — validated document transformations (foundation on feature branch)

The owner agreed this next scope on 23 December 2026 after 1.4 and the bounded
WP-R2 cache work. The [delivery plan](Plans/release-1.5-document-transformations.md)
defines heading hierarchy changes, pure link/image destination mapping and
combining selected content with dependency reconciliation. Shared preflight,
budgets, reports and origin mappings come first; transforms return new validated
source-free snapshots without changing inputs or inventing source coordinates.
WP15.1–2 are implemented on `feature/1.5-transform-foundation`, with copy/scoped
heading plans, source-free results and explicit provenance. They are not
merged/published; WP15.3–4 and integrated acceptance remain open. See the [foundation contract](DocumentTransformations.md).
HTML and later scan adapters can use the same cleanup path; OCR/PDF decoding and resource I/O stay
in adapters. Source-splice editing requires a separate invalidation contract.

### 1.6 and later — reusable document extensions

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
| Published (1.3) | HTML input reader (HTML to tree, Markdown through the writer) | Bounded subset reader, reports/modes and safe destination mapping; see [HTML input](#html-input--13-merged) |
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

The current documentation is deliberately limited to [the package guide](README.md)
and this document. Superseded plans, individual feature narratives, reviews,
acceptances and status logs are removed from the current tree. Their original
texts remain in Git history; links to necessary historical context pin the
pre-cleanup commit rather than keeping duplicate documents in an archive.
Dates, counts and pending-status statements in those snapshots refer to their
recorded checkpoint, not today's release state.

`API/` contains the frozen compatibility baseline. `Validation/` retains only
active contracts and a compact archive index; full measurements, logs, profiles,
intermediate receipts and generated inventories belong in ignored `.artifacts/`
or an explicitly chosen external archive. `Releases/` holds version-specific
release notes read by automation. Test expectations, pinned generator inputs,
API/spec baselines and their licences remain versioned. Normal tests use small
synthetic fixtures rather than depending on historical measurement campaigns. The one-off
Python measurement scripts once archived beside the M7 data were retired on
5 December 2026 to keep the repository to one language;
[BenchmarkData/retired-scripts.json](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/retired-scripts.json)
records each path, digest and the last commit that contains it, and the
directory hash manifests no longer list them.
