# Historical tooling and measurements

Moved from `Docs/Development.md` at `a98f916` on 24 December 2026.
These checkpoint statements, commands, flags and counts describe their recorded
source; they are not current release or qualification claims. Read the
[current handbook](../Development.md) for active policy and workflows.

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

The [README](../../README.md#performance) shows the current comparison. The
[full timing summary](../Performance/1.1.0.md#current-gmsetzer-11-cross-language-comparison--22-december)
retains all sizes, HTML rows, sample ranges, exact options and provenance.
The older M7 Apple-M2 comparison remains only as
[historical evidence](../Performance/1.1.0.md#historical-m7-comparison-on-apple-m2),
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
