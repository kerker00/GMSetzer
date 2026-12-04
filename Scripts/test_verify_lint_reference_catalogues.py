import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    "verify_lint_reference_catalogues", Path(__file__).with_name("verify_lint_reference_catalogues.py"))
verify = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verify)

ROOT = Path(__file__).resolve().parents[1]


class CatalogueParserTests(unittest.TestCase):
    def test_headings_inside_fences_are_ignored(self):
        # A shorter fence never closes a longer one; tildes never close backticks.
        text = "## Rule one\n\n````md\n## Not a rule\n```\n~~~~\n## Still code\n````\n\n## Rule two\n~~~\n## x\n~~~\n"
        self.assertEqual(verify.level_two_headings(text), ["Rule one", "Rule two"])

    def test_remark_reads_only_the_maintained_rule_list(self):
        readme = "`remark-lint-intro`\n<!--rules start-->\n* [`remark-lint-a`](x)\n* [`remark-lint-b`](x)\n" \
                 "<!--rules end-->\n* [`remark-lint-community`](x)\n"
        self.assertEqual(verify.parse("remark-lint", {"remark-lint-readme.md": readme}),
                         ["remark-lint-a", "remark-lint-b"])

    def test_gomarklint_ignores_slug_option_tables(self):
        rules = "| `final-blank-line` | x |\n| `max-line-length` | x |\n\n## external-link\n\n| `github` | slug |\n"
        self.assertEqual(verify.parse("gomarklint", {"gomarklint-rules.md": rules}),
                         ["final-blank-line", "max-line-length"])

    def test_mdsmith_uses_rule_directories_only(self):
        listing = json.dumps([{"name": "MDS001-a", "type": "dir"}, {"name": "astutil", "type": "dir"},
                              {"name": "MDS002.md", "type": "file"}])
        self.assertEqual(verify.parse("mdsmith", {"mdsmith-rules-listing.json": listing}), ["MDS001-a"])

    def test_compare_reports_missing_and_extra_entries(self):
        ledger = json.loads((ROOT / verify.LEDGER).read_text())
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            for entries in verify.sources(ledger["references"]).values():
                for name, _ in entries:
                    (directory / name).write_text("[]" if name.endswith(".json") else "")
            (directory / "markdownlint-Rules.md").write_text("## `MD001` - x\n## `MD999` - y\n")
            results, problems = verify.compare(ledger, directory)
        markdownlint = next(problem for problem in problems if problem.startswith("markdownlint"))
        self.assertIn("MD999", markdownlint)
        self.assertIn("MD003", markdownlint)
        self.assertEqual([result["reference"] for result in results], [r["key"] for r in ledger["references"]])
        self.assertFalse(any(result["matches"] for result in results))
        self.assertTrue(any("remark-lint: unreadable catalogue" in problem for problem in problems))

    def test_retained_receipt_matches_the_ledger_pins_and_counts(self):
        ledger = json.loads((ROOT / verify.LEDGER).read_text())
        receipt = json.loads((ROOT / verify.RECEIPT).read_text())
        expected = [(r["key"], r["revision"], r["entries"]) for r in ledger["references"]]
        actual = [(r["reference"], r["revision"], r["entries"]) for r in receipt["references"]]
        self.assertEqual(actual, expected)
        self.assertTrue(all(r["matches"] for r in receipt["references"]))
        for reference in receipt["references"]:
            for file in reference["files"]:
                self.assertIn(reference["revision"], file["url"])
                self.assertRegex(file["sha256"], r"^[0-9a-f]{64}$")


if __name__ == "__main__":
    unittest.main()
