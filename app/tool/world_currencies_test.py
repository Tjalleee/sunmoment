"""Tests for world_currencies.py (generates lib/data/world_currencies.dart).

  python3 -I -B -m unittest discover -s app/tool -p 'world_currencies_test.py'
"""
import contextlib
import io
import json
import os
import re
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import world_currencies as wc  # noqa: E402


@contextlib.contextmanager
def cwd(path):
    old = os.getcwd()
    os.chdir(path)
    try:
        yield
    finally:
        os.chdir(old)


class CurrentCurrency(unittest.TestCase):
    def test_first_current_legal_tender(self):
        self.assertEqual(wc.current_currency([
            {'NLG': {'_from': '1813-01-01', '_to': '2002-02-28'}},
            {'EUR': {'_from': '1999-01-01'}},
        ]), 'EUR')
        # Not legal tender, then the main one: Palestine lists ILS first.
        self.assertEqual(wc.current_currency([
            {'USD': {'_from': '1990-01-01', '_tender': 'false'}},
            {'ILS': {'_from': '1985-09-04'}},
            {'JOD': {'_from': '1996-02-12'}},
        ]), 'ILS')
        self.assertIsNone(wc.current_currency([]))
        self.assertIsNone(wc.current_currency(
            [{'XXX': {'_from': '1970-01-01', '_tender': 'false'}}]))

    def test_dart_string(self):
        self.assertEqual(wc.q("it's"), "'it\\'s'")
        self.assertEqual(wc.q('$'), "'\\$'")
        self.assertEqual(wc.q('a\\b'), "'a\\\\b'")


class Generate(unittest.TestCase):
    def test_main_writes_the_dart_file(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root, True)
        os.makedirs(os.path.join(root, 'lib', 'data'))
        with open(os.path.join(root, 'lib', 'data', 'world_countries.dart'),
                  'w', encoding='utf-8') as f:
            f.write("const x = {\n  'JP': [\n  'AQ': [\n};\n")
        src = os.path.join(root, 'cldr')
        os.makedirs(src)
        regions = {'JP': [{'JPY': {'_from': '1871-06-01'}}],
                   'AQ': [{'XXX': {'_tender': 'false'}}]}
        for cc in wc.DETAILED:
            regions[cc] = [{'CHF' if cc in ('CH', 'LI') else
                            'GBP' if cc == 'GB' else
                            'DKK' if cc == 'DK' else 'EUR': {}}]
        with open(os.path.join(src, 'currencyData.json'), 'w') as f:
            json.dump({'supplemental': {
                'version': {'_cldrVersion': '99'},
                'currencyData': {
                    'region': regions,
                    'fractions': {'DEFAULT': {'_digits': '2'},
                                  'JPY': {'_digits': '0'}}}}}, f)
        with open(os.path.join(src, 'currencies_en.json'), 'w') as f:
            json.dump({'main': {'en': {'numbers': {'currencies': {
                'JPY': {'symbol': 'JP¥', 'symbol-alt-narrow': '¥'},
                'EUR': {'symbol': '€'},
                'CHF': {'symbol': 'CHF'}}}}}}, f)
        with cwd(root), contextlib.redirect_stdout(io.StringIO()):
            wc.main(src)
        with open(os.path.join(root, 'lib', 'data', 'world_currencies.dart'),
                  encoding='utf-8') as f:
            out = f.read()
        self.assertIn('CLDR 99', out)
        self.assertIn("  'JP': 'JPY',", out)
        self.assertIn("  'JPY': 0,", out)
        self.assertIn("  'JPY': '¥',", out)        # the narrow symbol
        self.assertNotIn("'CHF': 'CHF'", out)      # no symbol besides the code
        self.assertRegex(out, r"countriesWithoutCurrency = <String>\{\n"
                              r"  'AQ',\n\};")


class Committed(unittest.TestCase):
    def test_every_listed_country_is_in_the_generated_file(self):
        with cwd(APP):
            codes = set(wc.world_codes()) | set(wc.DETAILED)
        with open(os.path.join(APP, 'lib', 'data', 'world_currencies.dart'),
                  encoding='utf-8') as f:
            text = f.read()
        part = re.search(r'worldCurrencies = <String, String>\{(.*?)\};',
                         text, re.S).group(1)
        have = set(re.findall(r"'([A-Z]{2})': '[A-Z]{3}'", part))
        none = set(re.findall(r"'([A-Z]{2})'", re.search(
            r'countriesWithoutCurrency = <String>\{(.*?)\};',
            text, re.S).group(1)))
        self.assertGreater(len(codes), 200)
        self.assertEqual(sorted(codes - have - none), [],
                         'run tool/world_currencies.py again')
        self.assertEqual(sorted((have | none) - codes), [])


if __name__ == '__main__':
    unittest.main()
