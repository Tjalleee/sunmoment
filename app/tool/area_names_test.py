"""Tests for area_names.py (A-44 T1, cluster theta, 29 Nov 2026).

  python3 -I -B -m unittest discover -s app/tool -p 'area_names_test.py'
"""
import os
import re
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import area_names as gen  # noqa: E402

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Tidy(unittest.TestCase):
    def test_wikipedia_leftovers(self):
        self.assertIsNone(gen.tidy('dk85', 'קטגוריה:שלן'))
        self.assertEqual(gen.tidy('chge', 'Genebra (cantão)'), 'Genebra')
        self.assertEqual(gen.tidy('nlli', 'Limburg, Hollanda'), 'Limburg')

    def test_old_french_regions(self):
        self.assertIsNone(gen.tidy('frges', 'Alsace-Champagne-Ardenne-Lorraine'))
        self.assertIsNone(gen.tidy('frocc', 'Languedoc-Roussillon-Midi-Pyrénées'))
        self.assertIsNone(gen.tidy('frcvl', 'Centre'))
        self.assertEqual(gen.tidy('frcvl', 'Centro-Valle della Loira'),
                         'Centro-Valle della Loira')
        self.assertEqual(gen.tidy('frocc', 'Oksytania'), 'Oksytania')


class Load(unittest.TestCase):
    def test_draft_levels_and_inherit(self):
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, 'xx.xml'), 'w', encoding='utf-8') as f:
                f.write('<subdivision type="deby" draft="provisional">Baviera</subdivision>\n'
                        '<subdivision type="debe" draft="unconfirmed">X</subdivision>\n'
                        '<subdivision type="gbeng">↑↑↑</subdivision>\n'
                        '<subdivision type="fridf">Île-de-France²</subdivision>\n')
            got = gen.load(d, 'xx')
        self.assertEqual(got, {'deby': 'Baviera', 'fridf': 'Île-de-France'})


class Generated(unittest.TestCase):
    def test_every_area_of_the_villages_has_a_code(self):
        seen = set()
        with open(os.path.join(APP, 'assets', 'places_villages.tsv'),
                  encoding='utf-8') as f:
            for line in f:
                parts = line.rstrip('\n').split('\t')
                if len(parts) > 4 and parts[4]:
                    seen.add(parts[4])
        self.assertEqual(seen - set(gen.AREAS), set())
        # One code per area.
        codes = list(gen.AREAS.values())
        self.assertEqual(len(codes), len(set(codes)))

    def test_generated_file_has_no_leftovers(self):
        with open(os.path.join(APP, 'lib', 'data', 'area_names_gen.dart'),
                  encoding='utf-8') as f:
            text = f.read()
        self.assertNotIn('↑', text)
        self.assertNotRegex(text, r"'[a-zA-Z]+': '[^']*[:()][^']*'")
        self.assertNotIn('Languedoc', text)
        # Only names that match the Wikipedia title in that language stay
        # (tester round, 30 Nov 2026): Aargau's is one of them.
        self.assertTrue(re.search(r"'Aargau': \{[^}]*'ja': 'アールガウ州'", text))


if __name__ == '__main__':
    unittest.main()
