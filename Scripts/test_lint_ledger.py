import copy
import importlib.util
import json
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location("check_lint_ledger", Path(__file__).with_name("check_lint_ledger.py"))
ledger = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ledger)

ROOT = Path(__file__).resolve().parents[1]
REVISION = "0" * 40


def minimal():
    return {
        "schemaVersion": 1,
        "classes": {name: name for name in ledger.CLASSES},
        "references": [{"key": "ref", "revision": REVISION, "entries": 2}],
        "rules": [{"id": "gmsetzer.lint.heading-increment", "packet": "L11-C", "title": "Heading level jump"}],
        "entries": [
            {"reference": "ref", "entry": "A", "packet": "L11-C", "class": "native",
             "rules": ["gmsetzer.lint.heading-increment"], "equivalence": "unverified"},
            {"reference": "ref", "entry": "B", "packet": "L11-E", "class": "unsupported-syntax",
             "rules": [], "equivalence": "none", "note": "Foreign grammar."},
        ],
    }


class LintLedgerTests(unittest.TestCase):
    def test_minimal_ledger_is_accepted(self):
        self.assertEqual(ledger.validate_ledger(minimal()), [])

    def test_unclassified_entry_is_rejected(self):
        data = minimal()
        data["entries"][0]["class"] = "compatible"
        self.assertTrue(any("unclassified" in problem for problem in ledger.validate_ledger(data)))

    def test_unknown_rule_and_bad_identifier_are_rejected(self):
        data = minimal()
        data["entries"][0]["rules"] = ["gmsetzer.lint.missing"]
        data["rules"].append({"id": "MD001", "packet": "L11-C", "title": "Foreign number"})
        problems = ledger.validate_ledger(data)
        self.assertTrue(any("unknown rules" in problem for problem in problems))
        self.assertTrue(any("invalid rule ID 'MD001'" in problem for problem in problems))

    def test_boundary_classes_cannot_claim_rules_and_need_rationale(self):
        data = minimal()
        data["entries"][1]["rules"] = ["gmsetzer.lint.heading-increment"]
        del data["entries"][1]["note"]
        problems = ledger.validate_ledger(data)
        self.assertTrue(any("cannot map to rules" in problem for problem in problems))
        self.assertTrue(any("rationale" in problem for problem in problems))

    def test_executed_equivalences_apply_only_to_mapped_entries(self):
        data = minimal()
        data["entries"][0]["equivalence"] = "verified"
        self.assertEqual(ledger.validate_ledger(data), [])
        data["entries"][0]["equivalence"] = "differs"
        self.assertTrue(any("needs a note" in problem for problem in ledger.validate_ledger(data)))
        data["entries"][0]["note"] = "Deliberate difference."
        self.assertEqual(ledger.validate_ledger(data), [])
        data["entries"][1]["equivalence"] = "verified"
        self.assertTrue(any("equivalence none" in problem for problem in ledger.validate_ledger(data)))

    def test_native_entry_packet_must_match_its_rule(self):
        data = minimal()
        data["entries"][0]["packet"] = "L11-F"
        self.assertTrue(any("packet differs" in problem for problem in ledger.validate_ledger(data)))

    def test_declared_counts_and_unused_rules_are_checked(self):
        data = minimal()
        data["references"][0]["entries"] = 3
        data["rules"].append({"id": "gmsetzer.lint.orphan", "packet": "L11-C", "title": "Unused"})
        problems = ledger.validate_ledger(data)
        self.assertTrue(any("declares 3 entries" in problem for problem in problems))
        self.assertTrue(any("gmsetzer.lint.orphan: not referenced" in problem for problem in problems))
        data["rules"][-1]["origin"] = "gmsetzer"
        self.assertFalse(any("orphan" in problem for problem in ledger.validate_ledger(data)))

    def test_duplicate_entries_are_rejected(self):
        data = minimal()
        data["entries"].append(copy.deepcopy(data["entries"][0]))
        self.assertTrue(any("duplicate entry" in problem for problem in ledger.validate_ledger(data)))

    def test_development_table_must_match_ledger_counts(self):
        text = f"#### Frozen reference ledger\n\n| ref | `{REVISION}` | 2 | [doc](x) |\n"
        self.assertEqual(ledger.validate_development(minimal(), text), [])
        self.assertTrue(ledger.validate_development(minimal(), text.replace("| 2 |", "| 5 |")))

    def test_repository_ledger_is_consistent(self):
        data = json.loads((ROOT / ledger.LEDGER).read_text())
        self.assertEqual(ledger.validate_ledger(data), [])
        self.assertEqual(ledger.validate_development(data, (ROOT / "Docs/Development.md").read_text()), [])
        self.assertEqual(len(data["entries"]), 427)


if __name__ == "__main__":
    unittest.main()
