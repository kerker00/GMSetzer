#!/usr/bin/env python3
"""Check the GMSetzer Lint 1.1 reference ledger for complete, consistent classification."""

import argparse
from collections import Counter
import json
from pathlib import Path
import re

CLASSES = ("native", "alias", "host-input", "unsupported-syntax", "host-product", "excluded")
RULE_CLASSES = {"native", "alias", "host-input"}
EQUIVALENCE = {"unverified", "verified", "differs", "none"}
PACKETS = {f"L11-{letter}" for letter in "ABCDEFGHIJK"}
RULE_ID = re.compile(r"gmsetzer\.lint\.[a-z0-9]+(?:-[a-z0-9]+)*")
REVISION = re.compile(r"[0-9a-f]{40}")
LEDGER = Path("Docs/Validation/L11/reference-ledger.json")


def validate_ledger(data):
    """Return a list of problems; an empty list means the ledger is consistent."""
    problems = []
    if data.get("schemaVersion") != 1:
        problems.append("schemaVersion must be 1")
    if tuple(data.get("classes", {})) != CLASSES:
        problems.append(f"classes must be exactly {', '.join(CLASSES)} in this order")

    rules = {}
    for rule in data.get("rules", []):
        rule_id = rule.get("id", "")
        if not RULE_ID.fullmatch(rule_id):
            problems.append(f"invalid rule ID {rule_id!r}")
        if rule_id in rules:
            problems.append(f"duplicate rule ID {rule_id}")
        if rule.get("packet") not in PACKETS:
            problems.append(f"{rule_id}: unknown packet {rule.get('packet')!r}")
        if not rule.get("title"):
            problems.append(f"{rule_id}: missing title")
        rules[rule_id] = rule
    ids = [rule.get("id", "") for rule in data.get("rules", [])]
    if ids != sorted(ids):
        problems.append("rules must be sorted by ID")

    references = {}
    for reference in data.get("references", []):
        key = reference.get("key")
        if key in references:
            problems.append(f"duplicate reference {key}")
        if not REVISION.fullmatch(reference.get("revision", "")):
            problems.append(f"{key}: revision must be a full commit hash")
        references[key] = reference

    seen = set()
    used = set()
    counts = Counter()
    for entry in data.get("entries", []):
        reference, name = entry.get("reference"), entry.get("entry")
        label = f"{reference}/{name}"
        if reference not in references:
            problems.append(f"{label}: unknown reference")
        if (reference, name) in seen:
            problems.append(f"{label}: duplicate entry")
        seen.add((reference, name))
        counts[reference] += 1
        kind = entry.get("class")
        if kind not in CLASSES:
            problems.append(f"{label}: unclassified ({kind!r})")
            continue
        if entry.get("packet") not in PACKETS:
            problems.append(f"{label}: unknown packet {entry.get('packet')!r}")
        mapped = entry.get("rules", [])
        unknown = [rule_id for rule_id in mapped if rule_id not in rules]
        if unknown:
            problems.append(f"{label}: unknown rules {', '.join(unknown)}")
        if len(set(mapped)) != len(mapped):
            problems.append(f"{label}: repeated rule")
        used.update(mapped)
        if kind in RULE_CLASSES:
            if not mapped:
                problems.append(f"{label}: class {kind} needs at least one rule")
            if entry.get("equivalence") not in EQUIVALENCE - {"none"}:
                problems.append(f"{label}: mapped entry needs a verified, differing or unverified equivalence")
            if entry.get("equivalence") == "differs" and not entry.get("note"):
                problems.append(f"{label}: a differing equivalence needs a note")
        else:
            if mapped:
                problems.append(f"{label}: class {kind} cannot map to rules")
            if entry.get("equivalence") != "none":
                problems.append(f"{label}: unmapped entry must have equivalence none")
            if not entry.get("note"):
                problems.append(f"{label}: class {kind} needs a rationale note")
        if kind == "native" and not unknown and mapped:
            if entry.get("packet") not in {rules[rule_id]["packet"] for rule_id in mapped}:
                problems.append(f"{label}: packet differs from every mapped rule's packet")

    for key, reference in references.items():
        if reference.get("entries") != counts[key]:
            problems.append(f"{key}: declares {reference.get('entries')} entries, ledger has {counts[key]}")
    for rule_id, rule in rules.items():
        if rule_id not in used and rule.get("origin") != "gmsetzer":
            problems.append(f"{rule_id}: not referenced by any entry and not marked origin gmsetzer")
    return problems


def development_counts(text):
    """Read the reference/entry counts from the frozen-ledger table in Development.md."""
    section = text.split("#### Frozen reference ledger", 1)
    if len(section) != 2:
        raise ValueError("Development.md has no frozen reference ledger section")
    rows = re.findall(r"^\| ([^|\n]+?) \| `([0-9a-f]{40})` \| (\d+) \|", section[1], re.MULTILINE)
    return {revision: int(count) for _, revision, count in rows}


def validate_development(data, text):
    expected = {reference["revision"]: reference["entries"] for reference in data.get("references", [])}
    actual = development_counts(text)
    if actual != expected:
        return [f"Development.md reference table {actual} does not match ledger {expected}"]
    return []


def summary(data):
    classes = Counter(entry["class"] for entry in data["entries"])
    packets = Counter(rule["packet"] for rule in data["rules"])
    lines = [f"{len(data['entries'])} reference entries map to {len(data['rules'])} planned native rules."]
    lines.append("Entries by class: " + ", ".join(f"{name} {classes[name]}" for name in CLASSES if classes[name]))
    lines.append("Rules by packet: " + ", ".join(f"{name} {packets[name]}" for name in sorted(packets)))
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--summary", action="store_true", help="print class and packet counts")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    try:
        data = json.loads((root / LEDGER).read_text())
        problems = validate_ledger(data)
        problems += validate_development(data, (root / "Docs/Development.md").read_text())
    except (ValueError, OSError, KeyError, TypeError) as error:
        parser.exit(1, f"{error}\n")
    if problems:
        parser.exit(1, "\n".join(problems) + "\n")
    print(summary(data) if args.summary else "Lint reference ledger is complete and consistent.")


if __name__ == "__main__":
    main()
