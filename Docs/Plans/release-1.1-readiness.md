# 1.1 release focus — 21 December 2026

Owner direction: finish 1.1 soon. Close the current bounded structural-index
trial, then stop opening speculative optimization packets. New syntax, agent
tools and later parser features remain outside this release. This ordering
does not waive a mandatory gate, change a budget or authorize publication.

## Verified checkpoint

- Published: **1.0.0**, released 23 November. `v1.1.0-beta.1` is an existing
  owner tag, not a passed stable release. Do not move it.
- Main: `6faef61`; active work: `perf/parallel-lint-prototype`, checkpoint before
  the index trial at `ef7783f`. At that point main has five commits absent from the
  branch (descriptive roadmaps/CLI naming); the branch has 36 absent from main.
  Reconcile those descriptions before submitting the implementation.
- Latest successful [CI run 50335116125](https://github.com/kerker00/GMSetzer/actions/runs/50335116125)
  covers `3fd7bbc`, **not** the current runtime. No open PR was returned by the
  GitHub query. The failed beta-tag release run does not qualify 1.1.
- `ef7783f` has PowerG5 / Swift 6.4.3 Debug and Release evidence: 666 tests
  each, protected 652 CommonMark / 672 GFM IDs, and 56 original full-report
  matches in focused prototype qualification. See the
  [analysis packet](analysis-phases.md#current-source-node-metadata-profile-and-read-trial--21-december-2026).
- Its four-worker prototype medians are **208.404 ms analysis / 301.203 ms
  composed** at 1 MB. Both 200-ms targets remain open. The public synchronous
  path remains serial; these results do not qualify that production path.
- Root manifest still has six library products and no external runtime
  dependencies; source scan finds no Foundation import, forced cast, TODO,
  unchecked Sendable or nonisolated-unsafe declaration. This scan is not a
  concurrency proof. Notices and protected baselines remain unchanged.
- Current-source Mac/minimum-Swift, TSan, DocC/API, Apple-target and independent
  consumer checks are pending. Existing older receipts keep their own scope.
  Swift Package Index listing/build state could not be verified in this check.

The bounded index trial subsequently completes and is **retained**: source
`6d1887c4`, 668 normal Release/Debug tests each, 56 original reports, 60 focused
measurement processes. Four-worker 1-MB analysis/composition is now
**203.031 / 294.650 ms**. Both 200-ms targets and the production-adoption gate
remain open; see the [qualified packet](analysis-phases.md#shared-structural-index-trial--21-december-2026).
The first delivery item below is complete; item 2 is next.

## Delivery order

| Priority | Bounded deliverable | Exit condition |
| --- | --- | --- |
| 1 | Finish the already frozen index-reuse candidate. | Retain only after meaningful measured benefit, original-output equivalence and focused qualification; otherwise discard. Do not automatically start another micro-optimization. |
| 2 | Resolve and implement the production execution boundary. Preserve the synchronous API; review whether bounded execution can run under it or needs an explicit additive API. Audit callback ordering, cancellation, private facts, global worker reservations, nested/concurrent calls, overflow and serial fallback. | Reviewable production path with documented behavior, exact serial-oracle comparisons and focused race/cancellation tests. No Task/semaphore bridge on a cooperative executor. Do not substitute the async prototype in a frozen production benchmark and call the old API accepted. |
| 3 | Qualify that production source against the frozen performance contract. | Fresh affected-case evidence first; then obtain approval for the exact-source full 35-case campaign and record every pass/fail, including the unresolved off-control precision checks. Keep the approved native-prose 5-MB boundary explicit as incomplete, never a full-input pass. Linux evidence does not replace the required quiet-M2 comparison. |
| 4 | Refresh final-source compatibility/platform evidence. | Minimum Swift 6.2 macOS/Linux Debug/Release, protected IDs, affected tools, six warnings-as-errors DocC catalogs, frozen additive API check, applicable TSan, declared Apple builds and an independent anonymous-HTTPS consumer. Keep consumer UI/device evidence in its consuming repository. |
| 5 | Prepare and merge 1.1 release material. | Reconcile L11-G01–G08, runtime identity `1.1.0`, final notes, examples, limitations and notices. Owner merges; exact merged-source CI passes. |
| 6 | Tag, verify draft and publish through the existing checklist. | Separate exact-commit tag approval, tagged checks, exact-version consumer/source-archive verification, then separate publication approval. |

No local Mac builds are authorized in the present session. Use PowerG5 for
the authorized Linux checks; arrange the Mac/M2 acceptance lane when available.
Do not open a replacement host, VM or container to bypass that constraint.
If the production source still misses mandatory budgets, report the specific
remaining failure and seek an explicit scope decision before another bounded
correction. Urgency alone is not acceptance.

This is the delivery priority overlay; the detailed
[parallel execution contracts](parallel-lint-analysis.md#execution-api-decision),
[WP25/WP26 sequence](../Development.md#remaining-path-to-110), and
[release checklist](../Development.md#release-checklist) remain authoritative.
