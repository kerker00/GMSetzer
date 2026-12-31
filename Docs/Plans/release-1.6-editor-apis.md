# 1.6 source-only release preparation

**Completed, 31 December 2026:** [1.6.0 is published](../Validation/Release/1.6.0.md).
The following preparation contract retains its original sequence and gates.
The tag remains at `b7818a9`; consumer default adoption is separately scoped.

The candidate gathers merged native editor APIs (#109–117), portable filename
policy (#119) and footnote occurrence facts (#120). It adds final
[1.6 notes](../Releases/1.6.0.md) and a matching runtime identity. Published 1.5.0
and its immutable tag remain unchanged. No tag, draft release or publication is
created by preparation. Consumers keep their existing published dependency until
the new tag is authorized, qualified and resolvable.

Qualification exposed a mixed-document refusal: the rename parser admitted
explicit footnotes while its strict comparison writer did not. The candidate
aligns that writer with the selected native footnote profile in both core
reference rename and file-link maintenance. Two focused native regression tests
pass, preserving binding and links inside definition bodies; the existing actual
editor fixture reproduces the old `semanticChange` refusal with the previous
binary. Unknown custom syntax continues to refuse. This is a package correction,
not an additional grammar default or a bypass of semantic checks.

The independent release client grows from fifteen to twenty public API groups,
retaining all older checks and adding native reference/anchor facts, core rename,
selected local/workspace fixes, destination facts, file-link maintenance,
still-open completion, footnote binding/mixed-document rename/cancellation and
opt-in portable names. Local path-client checks supplement the required fresh
anonymous public-revision/exact-tag clients; they do not replace them.

The retained [native editor record](../Validation/NativeEditorAPIs.md) qualifies
its original runtime/test source. The later footnote source `57b7337` passes all
814 package tests in Debug and Release on macOS arm64 / Apple Swift 6.4.2 and
Linux x86_64 / Swift 6.4.4, eight warning-as-error DocC archives, the frozen
2,073-declaration API guard and a Linux Swift 6.2 PR build. Those results do not
qualify a changed runtime identity or an exact final release commit. All 652
CommonMark and 672 GFM IDs remain protected; baselines and notices are unchanged.

After the preparation PR is reviewed and merged, run the existing complete main
workflow with `development_tools=true`, `apple_targets=true` and
`release_consumer=true`. Require all six jobs and their mandatory steps at the
exact merged commit, including minimum-Swift native tests, repository/development
tools, DocC/API, all declared Apple builds and fresh anonymous revision clients.
Do not add another documentation commit after this qualification without
qualifying its new exact commit too.

Only after that evidence passes, request explicit owner authorization for the
exact `v1.6.0` tag target. The tag is already publicly resolvable; it is a separate
approval from later GitHub Release publication. Verify immutable target, tagged
consumers, source archives, notes and release flags before requesting publication.
No Windows host, VM, SDK installation, new test environment, benchmark campaign
or Package Index submission is authorized by this package.

The normal command-line consumer still resolves GMSetzer 1.3.0. Its optional
editor preview has independent macOS/Linux source and actual-editor checks;
native release evidence does not substitute for exact-tag CLI adoption or
platform binary packaging. Windows work remains deferred by the owner until a
build/test host is available.
