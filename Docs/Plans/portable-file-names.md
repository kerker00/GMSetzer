# Opt-in portable filename policy (G24)

`gmsetzer.lint.file-name-characters` retains its existing default ASCII/optional
Unicode stem policy. The new boolean `portable` option defaults to false. With
true, every component of the supplied logical document key is checked, including
directory names and complete suffixes, under the documented ordinary Windows
filename conventions. No I/O, normalization, platform probing or rename occurs.

The policy rejects ASCII controls, `< > : " / \\ | ? *`, trailing ASCII spaces
or periods, and ASCII-case-insensitive CON/PRN/AUX/NUL names before the first
extension. COM/LPT device numbers 1–9 and the documented superscript ¹/²/³ forms
are also refused. Similar ordinary names, number 0/10, Unicode spelling and dot
prefixes are preserved subject to the original stem policy. A finding is at the
document location and offers no automatic fix. Existing exact key identity and
the `unicode` option remain authoritative.

This is a portable spelling lint policy, not proof of arbitrary filesystem
creatability. Case/normalization collisions, volume-specific length/alias limits,
ACLs and extended/device namespace behavior remain outside its contract. It does
not replace native Windows build/runtime qualification, which the owner deferred
on 27 December 2026 until a Windows host is available.

Independent expected-name tests cover device aliases and multi-extensions,
forbidden suffix characters, parent components, trailing whitespace/periods,
Unicode and near-miss valid names, no fix generation and unchanged defaults.
The four focused tests and all 807 package tests pass in Debug and Release on
macOS arm64 / Apple Swift 6.4.2, including all 652 CommonMark and 672 GFM IDs.
Linux x86_64 / Swift 6.4.4 also passes all 807 tests in Debug and Release at
runtime/test source `560971f`; [PR #119](https://github.com/kerker00/GMSetzer/pull/119)
is reviewed and merged. No native Windows
execution, minimum-Swift qualification or new publication is implied.

Primary specification: [Microsoft filename conventions](https://learn.microsoft.com/en-us/windows/win32/fileio/naming-a-file#naming-conventions).

## Legacy behavior identity

The effective policy with `portable` absent or false retains the pre-option
`LintConfiguration.identity` spelling. Metadata still exposes the accepted
`portable: false` default; true remains part of the behavior identity. Only this
known opt-out gate is omitted from the final effective rule's canonical options.
Other defaults and rules retain their existing identity components. Ordered path
override steps keep explicit false, since it can reset an earlier true setting.

The first 1.6 main CI run (52168766405 at d6c94a0) correctly rejected the changed
native release inventory in the development-tool listing lane. The run is not
release qualification; remaining jobs were cancelled after diagnosis. The frozen
35-case contract, input/configuration digests, validator, sampling policy and
numeric budgets are unchanged. Two native tests independently check the old
literal identity, retained metadata, distinct true identity and a meaningful
false path override. Development-tool regression checks compare both native
100 KB inventories directly with the retained contract; no new golden is
generated from actual output and no timing samples are executed.

Both focused identity tests and all 818 native Debug tests pass on macOS arm64 /
Swift 6.4.2. The two development-workload tests pass, and the complete 35-case
inventory-only probe matches every retained contract row exactly, including all
input/configuration digests and finding counts. Debug preparation is correctness
evidence, not a Release timing or memory result. Native Release/Linux and the new
exact-main six-job run remain separate completion checks recorded in the PR.
