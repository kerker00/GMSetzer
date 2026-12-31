# Native editing API branch qualification

**Publication follow-up, 31 December 2026:** these APIs now ship in
[GMSetzer 1.6.0](Release/1.6.0.md), with complete exact-main and tagged-consumer
qualification. The tables and runtime identity below retain their historical
branch-checkpoint scope; they are not the current publication verdict.

This record retains pre-merge qualification and the later completed integration.
It does not establish publication or release acceptance.
Runtime/test source is `d079c44`; a later documentation-only commit records it.
Published v1.5.0 remains `37badb66ade5346dc8041032d28e266107e326d2` and does
not include the APIs below. The development runtime identity stays 1.5.0 until
the owner's reviewed release workflow chooses/publishes the next identity.

## Review and merge — 27 December 2026

All nine PRs #109–117 are reviewed and merged under explicit owner delegation.
Dependent PRs were integrated into their original parents before root #109
reached main at `665119f1cd344999ea1d4d4dea0e1007836788a5`. That full tree equals reviewed leaf 510b3e4;
runtime/tests remain identical to d079c44. No unaddressed merge blocker remains
in the reviewed 27 changed paths. The #116 navigation correction is included.

A fresh anonymous HTTPS checkout of 510b3e4 builds on macOS. Existing
[PR run 52156025909](https://github.com/kerker00/GMSetzer/actions/runs/52156025909)
passes Linux / Swift 6.2 / build at the same exact leaf; this is not minimum-
toolchain test or final-main release acceptance. Review/merge identities and
comments are retained separately in the external review archive.

## Goals and delivery state

| Goal | In main code | Executed evidence | Published |
| --- | --- | --- | --- |
| Checked selected local safe fixes | Fresh membership, permitted fix index, byte/key/semantic guards and candidate reanalysis | Native tests, including captured workspace context and stale navigation refusal | No |
| Reusable reference/anchor facts | Native normalized keys, located components and native duplicate-anchor policy | Native source/Unicode/component tests | No |
| Safe reference rename | Exact contiguous edits, visible-label preservation, ambiguity/collision/literal-binding refusal | Native strict expected-semantics tests | No |
| Workspace destination facts | Facade over existing native target/fragment policy | Root/percent/separator/boundary tests | No |
| File link maintenance | Exact Markdown component edits and source-relative rebasing; no file I/O | Native expected-transform/candidate equivalence and refusal tests | No |
| Still-open destination context | At most two native closing probes, original single-line ranges and source spelling | Native code/HTML/escape/Unicode/limit tests | No |
| Portable independent library | Unchanged eight products, no runtime dependency or new core Foundation import | Current macOS/Linux branch qualification below | Existing v1.5.0 only |

Implementation packages are separate owner-reviewed stacked PRs
[#109](https://github.com/kerker00/GMSetzer/pull/109),
[#110](https://github.com/kerker00/GMSetzer/pull/110),
[#111](https://github.com/kerker00/GMSetzer/pull/111),
[#112](https://github.com/kerker00/GMSetzer/pull/112),
[#113](https://github.com/kerker00/GMSetzer/pull/113),
[#114](https://github.com/kerker00/GMSetzer/pull/114),
[#115](https://github.com/kerker00/GMSetzer/pull/115) and
[#116](https://github.com/kerker00/GMSetzer/pull/116), followed by qualification
record [#117](https://github.com/kerker00/GMSetzer/pull/117). No branch was merged during
the original qualification phase; the later delegated merges are recorded above.
No tag/release/registry publication was created by either phase. Assisted commits
and PR descriptions retain Codex assistance and recognized co-author trailers.

## Executed qualification

| Environment / check | Result |
| --- | --- |
| macOS arm64, Apple Swift 6.4.2 / Xcode 27.2, Debug | 803 tests pass: 787 parser/library, 15 spec, one extension HTML |
| Same macOS environment, Release | 803 tests pass |
| Existing PowerG5 Linux x86_64, Swift 6.4.3, Debug/Release | 803 / 803 tests pass at d079c44 |
| Protected specification IDs | 652 CommonMark and 672 GFM preserved; baseline/fixture licences unchanged |
| Native DocC | Eight archives build with warnings as errors at d079c44 |
| Frozen 1.0 source API guard | Pass; 2066 declarations across eight modules |
| Source architecture/provenance | No manifest/runtime dependency/core Foundation addition; no reference implementation code copied |

The final native source archive transferred without Git metadata/credentials has
SHA-256 `276eff07bce68d6853125fae5fba32bbebab6551ef9287df4206ee549f1b0449`.
It includes Package.swift, Sources, Tests, the required lint reference ledger and
licences. The archive was verified before extraction. No new environment, host
installation or service change was used. Linux aarch64 and device-runtime checks
were not run in this task.

DocC build success is not a complete per-symbol documentation review. The API
guard checks the frozen source contract, not all default-value/raw-value/behavior
compatibility or a binary ABI promise. Public comments/contracts and source
changes were reviewed separately at the new API boundaries.

## Review result and consumer boundary

Review compared main `8b9e849` with the changed native source slices: completion
context/spelling, file/ref rename, selected fixes, reference facts and anchor/
destination facts. It traced exact-byte ownership, incomplete/budget/cancellation
states, native policy reuse, candidate expected-semantics checks and supplied
workspace context. The manifest, notices and protected spec baseline are unchanged.
Unrelated existing runtime subsystems were not re-reviewed as new work.

A confirmed review finding at c36ac8a reproduced acceptance of stale caller
navigation ranges after selected byte edits and a later invalid-location error.
PR #116 requires refreshed selected-document source/line navigation context before
candidate analysis, while retaining document-wide locations. The focused six-test
selected-fix suite and complete 803-test suites pass after that correction.
The earlier optional-preset spelling in the combined-policy test is now explicit
`LintPreset.none`. No other blocking source finding remained in these reviewed
slices; this is not approval to publish a release.

The [CLI consumer qualification](https://github.com/kerker00/GMSetzerCLI/blob/main/Docs/Validation/LSPEditorExpansion.md)
separately qualifies versioned edits, grants, worker/project
generations, actual editor application/undo and identity-aware CLI/MCP reports.
Those application receipts do not add transport/session state or filesystem
authority to this library. Native build/test/release needs no consumer checkout.
Native plans remain the contracts for unsupported/discontinuous/opaque content;
no caller is promised arbitrary Markdown source splicing or atomic file moves.

## Publication gates and evidence retention

At the qualification checkpoint, successful native CI51677854616 and release
CI51760710954 covered published v1.5.0 source 37badb6. They do not qualify these
new APIs. With the delegated merges complete, exact final main must complete minimum-Swift,
Apple-target, documentation/API and release CI under the normal checklist before
any tag/publication authorization. Independent exact-published-tag consumers and
the CLI pin/default enablement follow publication; local-path consumers are not a
substitute. No old CI result is presented as current branch/final-main evidence.
Current Swift Package Index status could not be verified because the site was
unavailable; no listing was submitted or modified.

Raw source snapshots, commands, test/API/DocC logs, API symbol graphs and the
reproduced red regression stay outside both repositories in
`Setzling/.artifacts/lsp-editor-qualification-2026-12-27.tar.gz`.
Archive SHA-256:
`81b4c0a25f137dc57a589da3db0e96669e478e48f0cecfd1fd6730d271fd6312`.
Its per-file SHA-256 manifest verifies; the cross-consumer receipt checker passes
58 assertions. The linked consumer record distinguishes final evidence from
superseded failures. This compact record retains executed scope and remaining
qualification gaps without committing raw execution dumps.

The separate original-PR review/merge ledger, per-PR notes, exact tree/credit
checks and fresh build evidence are retained in
`Setzling/.artifacts/lsp-pr-review-2026-12-27.tar.gz`, SHA-256
`dec63c50a3ba7006b7ec341ca51bb1b918f6918fdd08338cc3c84a155c1ecd65`.
Later descriptive reconciliation has its own PR; it changes no qualified runtime.
