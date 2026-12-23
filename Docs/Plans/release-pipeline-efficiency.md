# Release pipeline efficiency

**Status: planned following the owner's request on 22 December 2026.** This
package changes release orchestration, not Markdown behavior. Implement through
a separate feature branch/PR after publishing 1.2.0; the owner merges. Existing
release tags and their workflow/source evidence remain unchanged.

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
all eight public API groups. The observed client steps were about 4.1/1.8
minutes; these are a starting point for measurement, not an end-to-end guarantee.
Keep owner merge/tag/publication controls; do not introduce automatic publication.

Use a dedicated reusable consumer workflow or an explicit consumer-only mode.
GitHub's [reusable workflow mechanism](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows)
shares orchestration; it does not itself reuse a previous successful execution.
The qualification gate must do that verification explicitly.

Acceptance: small independent fixtures reject wrong commit/repository/workflow,
non-main runs, cancelled/partial results, skipped required jobs and missing
client steps. Test successful qualification and API failure handling. Execute
the consumer-only path against the published 1.2.0 tag without creating a new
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

The proposed reuse gate remains unimplemented and needs its own workflow PR.
For the next implementation, update the expected inventory to **seven DocC
catalogs and nine independent consumer groups** (six full main jobs); the
1.2 timing table and its eight-group scope above remain historical evidence.
