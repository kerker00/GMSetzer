# 1.1 release decision and readiness — 21 December 2026

## Delivery completed — 22 December 2026

[GMSetzer 1.1.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.1.0) is
published stable, source only, at immutable `1a9c369`. Main CI51007802628 and
tagged Release51012738259 pass; the exact-version consumers, notes, zero
uploaded assets and both source archives are verified. See the completed
[release record](../Validation/Release/1.1.0.md). The owner authorized publication
on 22 December. The next release is the four-package
[1.2 document-services plan](release-1.2-document-services.md).

The decisions and former remaining-delivery order below are retained as history;
the completed release record supersedes their pending publication status.

## Owner decision

After the optimization campaign, the owner explicitly chose to stop pursuing
further performance improvements and focus on releasing the existing implementation.
This supersedes the earlier same-day delivery order at
[`7a5e462`](https://github.com/kerker00/GMSetzer/blob/7a5e462ce790903b91b3869e980401ea15cddc8e/Docs/Plans/release-1.1-readiness.md).

Prepare **1.1.0 using the existing synchronous public execution path**. Keep
qualified normal-build parser/analysis improvements. Defer production integration
of the internal async/four-worker prototype and further optimization experiments.
New syntax, agent tooling and later parser features remain outside 1.1.

Accept unmet/unqualified performance objectives as **documented release
limitations**, rather than requiring further optimization or another full
benchmark campaign before preparation. This is an explicit release exception,
not a passed performance gate. Preserve numerical budgets, fixtures, raw
receipts and failed/unqualified verdicts unchanged. In particular:

- The first full 35-case campaign at `5a13620` had 20 passes, 12 latency failures
  and three unqualified off controls. It does not qualify the current source.
- The latest focused four-worker prototype at `7a5e462` observes
  203.031 / 294.650 ms for 1-MB native analysis/composition. Both 200-ms targets
  remain unmet. Those figures do not describe the shipped synchronous path.
- The previously accepted native-prose 5-MB boundary remains incomplete, never
  a full-input pass. Callers must inspect completeness and skipped reasons.
- No fresh full 35-case, quiet-M2 or concurrent-request performance acceptance
  is claimed. Deferred performance work retains those outstanding questions.

Resource bounds, validation, cancellation, deterministic results, protected
specification IDs and source compatibility remain required. Do not waive a
correctness, safety or API regression under this performance exception.

### Owner-requested parser comparison — 22 December

After withholding the tag, the owner requested a fresh cross-language comparison
of **GMSetzer 1.1.0** on PowerG5 and authorized task-local JavaScript dependencies.
This compares existing parsers without resuming optimization or changing the
release exception. PR #93 adds development adapters only and is merged as
`91e6679`; library sources and the root manifest remain unchanged.
The [current results](../Performance/1.1.0.md#current-gmsetzer-11-cross-language-comparison--22-december)
cover eight parsers, three sizes, 45 cases and 360 samples, with 21 matching HTML
checks and a separately scoped swift-markdown row. Source/dependency identities
and the 92-file result archive verify. No fresh synchronous-lint, full-budget or
M2 acceptance follows. The earlier tag proposal was withheld; the owner now
requests completion after PR #93. A new exact merged-target tag approval is
required after qualification.

## Release scope and evidence

The post-PR93 main retry at `8790651` (CI51000731695) reaches a separate
infrastructure blocker: GitHub cannot acquire the hosted macOS ARM library
runner and cancels that job without executing a step. The
`ci/release-macos-runner` fix merged in PR #94 as `c4fbe40` and uses the
already established Intel/Xcode26.2 lane
for native macOS library/client checks, retaining every command and all seven
SDK builds. Require actual merged-source qualification before tagging; this changes native
CI architecture coverage, not library support, code or performance budgets.

**Merged checkpoint, 22 December:** [PR #92](https://github.com/kerker00/GMSetzer/pull/92)
is merged as `314f2eb`, with the same tree as reviewed `fb603ae`. Both branch
tips are contained and removed; the normal checkout is on main. Full corrected-
source CI and final documentation/API checks pass; the compact
[release record](../Validation/Release/1.1.0.md) retains exact sources, all seven
Apple builds, both independent clients, counts and archive identities. Items1–2
are complete. Subsequent full main [CI50983060639](https://github.com/kerker00/GMSetzer/actions/runs/50983060639)
passes at `3dc5e37`, and documentation-only [CI50988414643](https://github.com/kerker00/GMSetzer/actions/runs/50988414643)
passes at `605a28f`. PR #93 is now merged at `91e6679`. Its first branch CI
passes four jobs; the unresponsive macOS development-tool job was cancelled at
the owner's request. The owner requests a fresh full merged-main run, including
all seven Apple variants. Require its success before proposing the exact tag
target; publication remains separate.

The prepared source reports `GMSetzerVersion.current == "1.1.0"`; the published
release remains **1.0.0** until separately approved tagging/publication.
[1.1 notes](../Releases/1.1.0.md) describe the included 168 native rule IDs,
three legacy rules, 53-rule compatibility profile, settings, workspace checks
and advisory fix planning/fix-all.

Before the identity bump, `7a5e462` has PowerG5 / Swift 6.4.3 Debug and Release
668-test passes each, all 652 CommonMark / 672 GFM IDs protected, and focused
prototype evidence with 56 original reports, 60 measurement processes and 617
verified archived file hashes. See the [qualified index packet](analysis-phases.md#shared-structural-index-trial--21-december-2026).
The version bump intentionally changes result-provider identity; older report
hashes remain historical rather than expectations for the new version.

Before the current release checks, the latest verified [CI run 50335116125](https://github.com/kerker00/GMSetzer/actions/runs/50335116125)
covered `3fd7bbc`, not this release source. Older Apple-build, independent-client
and Swift Package Index observations retain their original scope. The existing
owner beta tag is preserved and does not establish stable-release qualification.

The initial identity-only `1.1.0` packet passed PowerG5 / Linux x86_64 /
Swift 6.4.3 normal Release and Debug suites: **668 tests each** (655 + 13).
All protected specification IDs remain required and pass. Four release-version
tool tests pass, and the actual `release-version v1.1.0` preflight confirms
matching source identity/final notes. Only the central version string changes
runtime source relative to `7a5e462`; no parallel integration or optimization
was added. Source capsule SHA-256 (360 inputs):
`06a8239e413ef1ee39258c9e940c6c84bedb1b1f3494d8d0d175658f98dae72e`.
Result archive SHA-256:
`57eb00caf353a6036f55b046de49c9fae0fe7db4f588d0821bed68cdd670f73d`;
all 14 archived file hashes verify locally under ignored
`.artifacts/release-1.1-preparation/`. Source/pin checks verify before/after.
No benchmarks, local Mac builds or minimum-Swift/DocC/API checks ran in this
packet. This evidence predates the Linux manifest fix. The current merged
checkpoint above supersedes its delivery status.

## Remaining delivery order

| Order | Work | Exit condition |
| --- | --- | --- |
| 1 | Prepare runtime identity, final notes, consumer examples and explicit limitations. | Source-only reviewable changes, normal Linux tests and existing release-version preflight. No performance campaign or new API integration. |
| 2 | Reconcile main's documentation and submit the release preparation. | Current task branch remains checked out. Owner reviews and merges the PR; push/PR require their normal approval. |
| 3 | Qualify the exact merged source. | Passing minimum Swift 6.2 macOS/Linux Debug/Release, affected tools, six warnings-as-errors DocC catalogs and frozen API check; refresh applicable declared Apple-target and independent-consumer checks. Reconcile L11-G01–G08 with this explicit G06 performance exception. |
| 4 | Authorize the exact version/commit tag. | Owner approves immutable `v1.1.0` only after correctness/platform checks; never move existing tags. |
| 5 | Verify tagged checks and the draft. | Exact-version anonymous-HTTPS consumer, automatic source ZIP/tar.gz, matching notes/target and no binary assets. |
| 6 | Publish after separate owner approval. | Record the immutable identity, checks, known performance limitations and actual Index state. |

The existing CI now offers `apple_targets=true` for seven SDK deployment builds
and `release_consumer=true` for an independent anonymous-HTTPS consumer on the
existing macOS/Linux test lanes. The client comes from our own WP25c source,
uses only public APIs and verifies the dependency's exact revision/origin. On a
stable release tag it resolves the exact package version and gates draft creation.
Both branch checks now pass as linked above; final main execution is still required.
The additional PowerG5 client attempt did not start because the host was unreachable.
The CI client at `64a059b` then exposed a Linux link failure in standard numeric
operations, despite passing root library/tool tests. The manifest now declares
Linux-only system `libm` linking for SetzerAnalysis; numeric behavior and public
APIs are unchanged. Keep the failed run `50920458278` as evidence and require a
passing independent client on the corrected source before proceeding. This is
now satisfied in run50922851319 on both macOS/Linux and Debug/Release.

No local Mac builds are authorized in the present session. Use PowerG5 for
existing authorized Linux checks and the existing CI lane for macOS/minimum
Swift/DocC/API. Arrange any remaining Apple-target check without starting an
unapproved local build or replacement execution environment. Consumer UI/device
behavior belongs in the consuming repository.

Follow the [release checklist](../Development.md#release-checklist). This release
decision authorizes preparation; it does not authorize a push, PR, tag or public
release by itself. The owner merges and controls publication.
