# ``SetzerExtensionsHTML``

Render native footnotes, alerts and callouts without importing the GMSetzer umbrella.

## Overview

Combine the existing renderer policies with `AdmonitionHTML.renderer` and
`FootnotesHTMLRenderer`. The tree remains immutable; raw HTML, URL safety,
custom titles, source anchors and progressive rendering retain their existing
contracts. This product depends only on syntax, parsing/extensions and HTML;
it does not link `SetzerAnalysis` or `SetzerMarkdown`.

The original `GMSetzer.AdmonitionHTML` and `GMSetzer.FootnotesHTMLRenderer`
declarations remain compatibility wrappers, including their module-qualified
names, defaults and returned plan types. Import one presentation API at a time
or use explicit module qualification when importing both.

## Topics

### Extension presentation
- ``AdmonitionHTML``
- ``FootnotesHTMLRenderer``
