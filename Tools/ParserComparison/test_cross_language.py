"""Guard against hiding meaningful output differences in benchmark preflight."""
import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location("comparison", Path(__file__).with_name("cross-language.py"))
comparison = importlib.util.module_from_spec(spec)
spec.loader.exec_module(comparison)
canonical = comparison.CanonicalHTML.canonical


class HTMLPreflightTests(unittest.TestCase):
    def test_structural_formatting_and_void_spelling(self):
        self.assertEqual(canonical('<ul>\n<li>a<br />b</li>\n</ul>'), canonical('<ul><li>a<br>b</li></ul>'))

    def test_inline_whitespace_is_significant(self):
        self.assertNotEqual(canonical('<p>a <em>b</em></p>'), canonical('<p>a<em>b</em></p>'))

    def test_preformatted_whitespace_is_significant(self):
        self.assertNotEqual(canonical('<pre><code>a\n</code></pre>'), canonical('<pre><code>a</code></pre>'))

    def test_unicode_spelling_is_significant(self):
        self.assertNotEqual(canonical('<p>é</p>'), canonical('<p>e\u0301</p>'))

    def test_attributes_and_text_are_significant(self):
        self.assertNotEqual(canonical('<a href="a">x</a>'), canonical('<a href="b">x</a>'))
        self.assertNotEqual(canonical('<p>x</p>'), canonical('<p>y</p>'))

    def test_invalid_nesting_fails(self):
        with self.assertRaises(ValueError):
            canonical('<p>x</div>')
        with self.assertRaises(ValueError):
            canonical('<p>x')


if __name__ == '__main__':
    unittest.main()
