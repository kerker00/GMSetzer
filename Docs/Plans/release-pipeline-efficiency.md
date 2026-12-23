# Release pipeline efficiency

**Status: WP-R1 merged through [PR #100](https://github.com/kerker00/GMSetzer/pull/100)
as `3767540`; bounded WP-R2 implementation is on `feature/exact-build-caches`.** The owner confirmed this sequence on
23 December 2026 after publishing 1.3.0. This package changes release
orchestration, not Markdown behavior. Future WP-R2 work uses a separate feature
branch/PR; the owner merges. Existing release tags and their workflow/source
evidence remain unchanged.

## Observed cost

[Full main CI51115917878](https://github.com/kerker00/GMSetzer/actions/runs/51115917878)
at `9cd5414` passed all six jobs. Wall time was about 24 minutes; concurrent
job times must not be added as wall time:

| Work | Observed time |
| --- | --- |
| Seven Apple variants, sequential inside one job | 23.8 min total; 23.2 min building |
| macOS development tools | 23.8 min: allocator setup 2.5, tests/builds 17.4, benchmark listing without sampling 3.4 |
| macOS library and independent revision client | 20.5 min: Debug 5.6, Release 9.4, independent client 4.1 |
| Linux library and independent revision client | 8.2 min; independent client 1.8 |
| Six DocC catalogs/API | 2.6 min total; 2.0 min catalog build |

Before that, preparation-branch CI51097979685 already ran the same runtime,
tests, tools, workflow and DocC inputs. Tag Release51121624309 repeats library,
repository-tool and DocC checks after successful exact-commit main qualification.
This repeated work is the first target. The tag's first DocC attempt separately
hit its 15-minute limit; the runner reported completion late. Preserve that
timing outlier separately from successful main timings. The unchanged selective
DocC retry passes in 4m11s; the precise cause of the original delay remains
unestablished because its log endpoint returned HTTP 404.
No fixed speed-up claim is established by this analysis.

## WP-R1: reuse complete qualification of the exact release commit

Keep one mandatory full main qualification, including all six current jobs and
all protected tests, public API checks, Apple variants and independent clients.
At tag validation, read completed CI runs for the exact tag commit through the
[GitHub workflow-run API](https://docs.github.com/en/rest/actions/workflow-runs).
Require canonical repository/workflow, manual main event, matching commit,
success and the complete expected job/step inventory. In particular, skipped
Apple/development jobs or an omitted independent-client step cannot qualify.
No match, incomplete evidence or an API error must refuse release preparation.
Never accept merely a nearby commit, a matching version string, a green badge,
a cache hit or a success from an unrelated workflow. An explicit qualified run
ID may avoid ambiguity; always verify it against the tag commit and required
scope rather than trusting caller input.

After that gate, run only the release-specific checks: tag shape/ancestry,
version and final notes; fresh anonymous-HTTPS exact-version consumers in
Debug/Release on macOS and Linux; source ZIP/tar comparison and draft metadata.
Keep the independent clients' clean resolution paths, disabled credentials and
all nine current public API groups (eight in the historical 1.2 run). The observed client steps were about 4.1/1.8
minutes; these are a starting point for measurement, not an end-to-end guarantee.
Keep owner merge/tag/publication controls; do not introduce automatic publication.

Use a dedicated reusable consumer workflow or an explicit consumer-only mode.
GitHub's [reusable workflow mechanism](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows)
shares orchestration; it does not itself reuse a previous successful execution.
The qualification gate must do that verification explicitly.

Acceptance: small independent fixtures reject wrong commit/repository/workflow,
non-main runs, cancelled/partial results, skipped required jobs and missing
client steps. Test successful qualification and API failure handling. Execute
the consumer-only path against the published 1.3.0 tag without creating a new
tag/draft/publication; verify its exact resolved commit. Preserve all old
checklists until the replacement gate is implemented and reviewed. Update
release.yml, the contributor guide and release checklist together in that PR.

## WP-R2: reduce repeated cold compilation

Profile step timings first. Add scoped SwiftPM build caches only where compiler,
OS/architecture, SDK/Xcode, manifests/pins, relevant source and build flags match.
Run tests and validators after restoration; a cache is never a qualification
receipt. Keep credentials and unrelated configuration out of caches. The
independent public-HTTPS client retains its isolated resolution behavior.
Validate cache hits/misses with real CI receipts; invalidate safely on toolchain,
manifest or source changes. Do not promise warm-cache timings before measuring.

Consider a bounded Apple-target matrix after inspecting runner availability and
cost. Parallel SDK builds alone do not remove the current 23.8-minute development-
tool bottleneck. Start with limited concurrency and preserve every declared
variant; evaluate total billed minutes as well as elapsed time. No new runner,
self-hosted service, VM/container or SDK installation is part of this plan.

## Routine preparation

For an already accepted feature followed only by a small version/notes package,
choose local and focused branch checks appropriate to the change; the complete
exact-commit main gate remains mandatory. This avoids treating every descriptive
commit as a fresh platform certification campaign. Record qualified inputs and
never describe unexecuted tests as executed at a later documentation-only head.

## 1.3 publication follow-up — 23 December 2026

The owner again asked whether pre-PR checks had to be repeated. Runtime/test/
workflow inputs were unchanged from accepted `8f0c793`; only descriptive docs
and final notes changed. The unmodified checklist still required complete main
CI51363272767 and tagged Release51369555903 at `ca7d158`. Both succeeded; no
local full-suite repetition or new benchmark sampling was added. The
[1.3 release record](../Validation/Release/1.3.0.md) retains exact scopes.

The proposed reuse gate was still unimplemented at 1.3 publication.
For the next implementation, update the expected inventory to **seven DocC
catalogs and nine independent consumer groups** (six full main jobs); the
1.2 timing table and its eight-group scope above remain historical evidence.

## WP-R1 implementation — 23 December 2026

`setzer-tools release-qualification --commit <40-character-sha> [--run-id <id>]`
reads the canonical GitHub CI workflow and exact-commit successful manual main
runs. It checks repository name **and immutable repository ID**, workflow ID/path,
event/branch/commit, the latest completed successful attempt, all six expected
jobs and every required successful step. A partial rerun that does not contain
the complete six-job attempt cannot qualify: rerun all jobs. Counted pagination
is bounded to 1,000 entries and rejects inconsistent/truncated results. A fresh
run read after the job inventory rejects a concurrent rerun. API failures stop
the command. A receipt can be written with `--output <new-file>`; receipts are
never accepted as input evidence. Job/step renames require a reviewed policy update.

`ci.yml` now has an explicit `consumer_only` mode. It verifies the tag commit's
qualification and runs fresh exact-version clients on macOS/Linux in Debug/Release. Manual rehearsals additionally
check repository tools in Debug/Release; tag calls reuse their full-main evidence.
The existing full-main profile and required step names remain intact. The release workflow validates ancestry,
identity/notes and qualification, calls this mode, then creates the owner-review
draft. It does not rerun library/spec tests, DocC, Apple builds or development
benchmarks after a complete exact-commit qualification. No caches are introduced.

The shared `release-consumer` command replaces the inline shell client. It
requires a new directory, isolates SwiftPM paths, disables Git helpers/system/
global config and SwiftPM credentials/dependency caches, and verifies a single
canonical pin, clean checkout and exact revision/version after both modes.
The existing nine-group client source and manifest template are unchanged.
Source ZIP/tar byte comparison, draft notes/flags/assets readback and publication
remain mandatory owner-controlled checklist steps; this change does not turn
consumer CI into proof of those publication checks.

Rehearsal (no new tag, draft or publication):

```sh
gh workflow run ci.yml --ref main \
  -f consumer_only=true -f consumer_tag=v1.3.0
```

[CI51407812961](https://github.com/kerker00/GMSetzer/actions/runs/51407812961)
passes both OS lanes at `cc513fe`: 131 tool tests per configuration/host, four
exact-version consumers with nine API groups each, and clean canonical resolution
to the published 1.3.0 commit. Consumer steps take 1m46s Linux / 6m15s macOS;
these include fresh builds and do not establish future release wall time. The
final workflow scopes tool tests to manual rehearsals and splits the gate into
its own step; the compiled Swift/client inputs remain identical. See Development
for exact source/toolchains, final-condition checks and the unexecuted tag-event
scope. WP-R2 cache/
parallelism work will use a separate change and measured hit/miss evidence.


## 1.4 consumer follow-up

The first revision consumer exposed macOS Bash 3.2's treatment of an empty
array under nounset: full library/SDK/API checks passed, but the client command
stopped before launch. The argument vector now always contains revision/output;
optional version arguments are appended. Six local Bash 3.2 profiles check
revision, branch-only, tag-only, full-tag, invalid-tag and forbidden empty-tag
cases, including paths with spaces. Explicit exits keep guards effective on
Bash 3.2 as well as newer shells.

For an already qualified **untagged** source, manually dispatch `ci.yml` on its
branch with `consumer_only=true` and an empty `consumer_tag`. It runs only fresh
Debug/Release revision clients; tool/library/DocC/Apple suites are omitted. This
mode refuses tag refs and non-manual events and has no draft/publication step.
It cannot pass the full six-job inventory gate. Release callers retain their
nonempty tag input and mandatory exact-main qualification unchanged. Tagged
manual rehearsals retain their repository-tool tests. The 1.4 client has eleven
API groups; the nine-group measurements above remain historical 1.3 evidence.


The follow-up consumer check
[CI51429644582](https://github.com/kerker00/GMSetzer/actions/runs/51429644582)
passes at `14fdce3`: fresh revision consumers pass eleven groups on macOS/Linux
in both modes. Qualified library/test/client bytes remain identical to `67d75e0`;
this workflow-only correction does not require repeating the passing 725-test
OS/mode suites or seven Apple builds. Full exact-commit six-job main qualification
still applies before tagging. See the [1.4 qualification](release-1.4-writer-completeness.md#qualification--23-december-2026).


## WP-R2 implementation scope

The first cache covers only the dependency-free root package and
`Tools/SetzerTools` native builds. It excludes development-package dependencies,
DocC and cross-SDK builds. Independent consumers retain fresh, separate paths;
consumer-only runs never restore these caches. There are no prefix fallback
keys. Every cached run executes its original test commands and validators.

Keys include tracked paths/modes and source/test/manifest bytes, the workflow recipe, OS/architecture,
hosted-image identity, absolute checkout path, full compiler/target information
and, on macOS, Xcode plus SDK version/build. The pinned cache action is v6.1.0.
A source, compiler, manifest, SDK or workflow change selects a different key.
CI alone normalizes tracked build-input mtimes to 2000-01-01 UTC so identical
inputs can reuse products after a fresh checkout. Owner checkout mtimes are
never changed. Build products are acceleration data, never release evidence.

`repository_tools_only=true` runs repository-tool Debug/Release tests on both
native hosts without library/DocC/Apple/development/consumer jobs. Its cache
profile is distinct from full native testing. This focused mode cannot satisfy
the unchanged six-job release qualification inventory. Tagged manual rehearsals
retain their existing behavior. Default and full-main required step names stay
unchanged.

Acceptance is pending real cold/warm runs on both native hosts; no timing benefit
is claimed yet. Apple parallelism and development-tool caching remain separate,
measured follow-ups rather than implicit changes to runner capacity or installs.


### Annotated-tag checkout correction

The first real 1.4 tag run exposed a different Git condition from a branch
rehearsal: checkout fetches the peeled release commit into its local tag ref.
Fetching the remote annotated tag back into that ref fails with `would clobber
existing tag`. The consumer gate now fetches into a private
`refs/gmsetzer/consumer-tag` ref and resolves that ref in both steps. It neither
forces nor deletes the checkout tag. An own local Git integration fixture
executes the actual workflow fetch/revision lines for annotated and lightweight
remote tags, retaining the existing local peeled tag; the old recipe fails the
annotated case. Release tags are never rewritten to repair orchestration.
