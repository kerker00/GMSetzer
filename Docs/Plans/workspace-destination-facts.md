# Native workspace destination facts

The dependent feature branch exposes `LintWorkspaceDestination`, a public facade
over the existing native workspace destination resolver. Consumers obtain the
same checked root-relative exact-byte key and decoded fragment used by linting,
without copying URL/path semantics into their adapters. Scheme/network targets
have a nil key; unsupported or malformed local spellings throw a typed refusal.
The existing 4096-byte destination bound, root escape and encoded separator
refusals remain unchanged. No filesystem reads, URL fetching or Foundation
dependency are introduced. A resolved key does not prove a resource exists.

Two tests cover directory-relative/root-relative keys, query/fragment splitting,
percent-decoding, external destinations, malformed spelling, root escape and the
exact/plus-one destination limit. Local `swift build` and `swift test` pass:
778 parser/library tests, 15 spec tests protecting 652 CommonMark and 672 GFM IDs,
and one extension HTML test (794 total).
The API is unpublished development work stacked
on native reference rename. Minimum-toolchain, Linux exact-head and publication
qualification remain separate gates; no version identity changes here.
