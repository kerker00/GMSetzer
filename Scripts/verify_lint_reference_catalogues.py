#!/usr/bin/env python3
"""Compare the GMSetzer Lint reference ledger with the pinned upstream catalogues.

`--fetch DIR` downloads the pinned catalogue files into an empty directory.
Without it, files already in DIR are used. The comparison parses each file as
text only and checks that every ledger entry, and nothing else, appears in the
upstream list. `--write-receipt` records file hashes, counts and the command.
"""

import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
import urllib.request

LEDGER = Path("Docs/Validation/L11/reference-ledger.json")
RECEIPT = Path("Docs/Validation/L11/reference-catalogues.json")
OBSIDIAN_PAGES = ("content", "footnote", "heading", "paste", "spacing", "yaml")


def sources(references):
    """Pinned files per reference: (local name, URL)."""
    by_key = {reference["key"]: reference for reference in references}

    def raw(key, path):
        reference = by_key[key]
        repository = reference["repository"].removeprefix("https://github.com/")
        return f"https://raw.githubusercontent.com/{repository}/{reference['revision']}/{path}"

    result = {
        "markdownlint": [("markdownlint-Rules.md", raw("markdownlint", "doc/Rules.md"))],
        "remark-lint": [("remark-lint-readme.md", raw("remark-lint", "readme.md"))],
        "rumdl": [("rumdl-rules.json", raw("rumdl", "rules.json"))],
        "mado": [("mado-README.md", raw("mado", "README.md"))],
        "gomarklint": [("gomarklint-rules.md", raw("gomarklint", "docs/content/docs/rules.md"))],
        "obsidian-linter": [(f"obsidian-{page}-rules.md", raw("obsidian-linter", f"docs/docs/settings/{page}-rules.md"))
                            for page in OBSIDIAN_PAGES],
    }
    mdsmith = by_key["mdsmith"]
    repository = mdsmith["repository"].removeprefix("https://github.com/")
    result["mdsmith"] = [("mdsmith-rules-listing.json",
                          f"https://api.github.com/repos/{repository}/contents/internal/rules?ref={mdsmith['revision']}")]
    return result


def level_two_headings(text):
    """`## ` headings outside fenced code blocks."""
    headings, fence = [], None
    for line in text.splitlines():
        marker = re.match(r"\s*(`{3,}|~{3,})", line)
        if marker:
            token = marker.group(1)
            if fence is None:
                fence = token
            elif token[0] == fence[0] and len(token) >= len(fence):
                fence = None
            continue
        if fence is None and line.startswith("## "):
            headings.append(line[3:].strip())
    return headings


def parse(key, files):
    """Upstream entry names for one reference, from its downloaded files."""
    if key == "markdownlint":
        return re.findall(r"^## `(MD\d+)`", files["markdownlint-Rules.md"], re.M)
    if key == "remark-lint":
        readme = files["remark-lint-readme.md"]
        if "<!--rules start-->" not in readme or "<!--rules end-->" not in readme:
            raise ValueError("remark-lint readme has no maintained-rules markers")
        section = readme.split("<!--rules start-->", 1)[1].split("<!--rules end-->", 1)[0]
        return sorted(set(re.findall(r"`(remark-lint-[a-z0-9-]+)`", section)))
    if key == "mdsmith":
        listing = json.loads(files["mdsmith-rules-listing.json"])
        return [item["name"] for item in listing if item.get("type") == "dir" and item["name"].startswith("MDS")]
    if key == "rumdl":
        return [f"{rule['code']} {rule['name']}" for rule in json.loads(files["rumdl-rules.json"])]
    if key == "obsidian-linter":
        return [f"{page}: {heading}" for page in OBSIDIAN_PAGES
                for heading in level_two_headings(files[f"obsidian-{page}-rules.md"])]
    if key == "mado":
        return re.findall(r"^\| (MD\d+) \|", files["mado-README.md"], re.M)
    if key == "gomarklint":
        # Rule tables precede the per-rule sections; later tables list slug options.
        tables = files["gomarklint-rules.md"].split("\n## external-link", 1)[0]
        return re.findall(r"^\| `([a-z0-9-]+)`", tables, re.M)
    raise ValueError(f"unknown reference {key}")


def compare(ledger, directory):
    """Return (results per reference, problems)."""
    results, problems = [], []
    pinned = sources(ledger["references"])
    for key in (reference["key"] for reference in ledger["references"]):
        entries = pinned[key]
        files, hashes = {}, []
        for name, url in entries:
            data = (directory / name).read_bytes()
            files[name] = data.decode("utf-8")
            hashes.append({"file": name, "url": url, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()})
        try:
            upstream = parse(key, files)
        except (ValueError, KeyError, TypeError) as error:
            problems.append(f"{key}: unreadable catalogue ({error})")
            upstream = []
        planned = [entry["entry"] for entry in ledger["entries"] if entry["reference"] == key]
        missing, extra = sorted(set(planned) - set(upstream)), sorted(set(upstream) - set(planned))
        if missing or extra or len(upstream) != len(set(upstream)):
            problems.append(f"{key}: ledger-only {missing}, upstream-only {extra}")
        matches = not (missing or extra) and len(upstream) == len(set(upstream))
        reference = next(item for item in ledger["references"] if item["key"] == key)
        results.append({"reference": key, "revision": reference["revision"], "entries": len(upstream),
                        "matches": matches, "files": hashes})
    return results, problems


def fetch(ledger, directory):
    directory.mkdir(parents=True, exist_ok=True)
    if any(directory.iterdir()):
        raise ValueError(f"{directory} must be empty for --fetch")
    for entries in sources(ledger["references"]).values():
        for name, url in entries:
            request = urllib.request.Request(url, headers={"User-Agent": "gmsetzer-ledger-check"})
            with urllib.request.urlopen(request, timeout=30) as response:
                (directory / name).write_bytes(response.read())


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("directory", type=Path, help="directory with (or for) the pinned catalogue files")
    parser.add_argument("--fetch", action="store_true", help="download the pinned files into an empty directory")
    parser.add_argument("--write-receipt", metavar="DATE", help="record hashes and counts with this ISO date")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    ledger = json.loads((root / LEDGER).read_text())
    try:
        if args.fetch:
            fetch(ledger, args.directory)
        results, problems = compare(ledger, args.directory)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{error}\n")
    for result in results:
        print(f"{result['reference']}: {result['entries']} entries, {'match' if result['matches'] else 'MISMATCH'}")
    if problems:
        parser.exit(1, "\n".join(problems) + "\n")
    if args.write_receipt:
        receipt = {
            "description": "Pinned upstream catalogues compared with the GMSetzer Lint reference ledger.",
            "date": args.write_receipt,
            "command": "python3 -I Scripts/verify_lint_reference_catalogues.py --fetch <empty-directory>",
            "ledger": str(LEDGER),
            "ledgerSha256": hashlib.sha256((root / LEDGER).read_bytes()).hexdigest(),
            "result": "all seven catalogues match the ledger exactly",
            "references": results,
        }
        (root / RECEIPT).write_text(json.dumps(receipt, indent=2) + "\n")
        print(f"Wrote {RECEIPT}")
    print("All pinned catalogues match the ledger.", file=sys.stderr)


if __name__ == "__main__":
    main()
