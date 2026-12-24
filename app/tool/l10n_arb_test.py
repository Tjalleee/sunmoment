"""Tests for l10n_arb.py (review 4, #52).

  python3 -I -B -m unittest discover -s app/tool -p 'l10n_arb_test.py'
"""
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l10n_arb as arb  # noqa: E402

PL = arb.Lang("pl", {"one": ["one"], "few": ["few"],
                     "many": ["many", "other"]}, {})


def icu(expr, params, lang=PL):
    return arb.convert(expr, arb.Env(lang, params))


class ConvertTest(unittest.TestCase):
    def test_plain_and_adjacent_literals(self):
        self.assertEqual(icu("'Zonnige ' \"dag\"", []), "Zonnige dag")

    def test_escapes(self):
        self.assertEqual(icu(r"'a b \'c\' \$d'", []), "a b 'c' $d")

    def test_placeholders(self):
        self.assertEqual(icu("'$n× op ${naam}'", [("n", "int"),
                                                  ("naam", "String")]),
                         "{n}× op {naam}")

    def test_plural_maps_the_helper_arguments(self):
        self.assertEqual(
            icu("'$n ${_plural(n, one: 'panel', few: 'panele', "
                "many: 'paneli')}'", [("n", "int")]),
            "{n} {n, plural, one{panel} few{panele} many{paneli} "
            "other{paneli}}")

    def test_helper_is_expanded(self):
        dny = arb.members("String _dny(int d) => "
                          "_plural(d, one: '$d den', few: '$d dny', "
                          "many: '$d dní');")[0]
        lang = arb.Lang("cs", PL.plural_map, {"_dny": dny})
        self.assertEqual(icu("'Ještě ${_dny(n)}'", [("n", "int")], lang),
                         "Ještě {n, plural, one{{n} den} few{{n} dny} "
                         "many{{n} dní} other{{n} dní}}")

    def test_logic_is_not_converted(self):
        for expr in ["n == 0 ? 'a' : 'b'", "'${approx(x)}'",
                     "'$gedaan'", "'a {b}'"]:
            with self.assertRaises(arb.NotConvertible, msg=expr):
                icu(expr, [("n", "int"), ("x", "String")])


class MembersTest(unittest.TestCase):
    def test_kinds(self):
        ms = arb.members("""
          @override
          String get a => 'x';
          /// Doc.
          String b(int n, {required bool c}) => c ? 'y' : 'z';
          String get d { return 'q'; }
          String e(String s);
          static int f() => 1;
        """)
        self.assertEqual([m.name for m in ms], ["a", "b", "d", "e", "f"])
        self.assertEqual(ms[1].params, [("n", "int"), ("c", "bool")])
        self.assertEqual(ms[1].doc, "Doc.")
        self.assertIsNotNone(ms[2].block)
        self.assertTrue(ms[3].abstract)
        self.assertTrue(ms[4].static)


class IcuCheckTest(unittest.TestCase):
    def test_placeholders(self):
        self.assertEqual(arb.icu_placeholders(
            "{n, plural, one{يوم واحد} other{{n} {x} dagen}}"), {"n", "x"})

    def test_malformed(self):
        for msg in ["{n", "a}", "{n, plural, one{x}}",
                    "{n, plural, single{x} other{y}}", "{n, choice, x}"]:
            with self.assertRaises(ValueError, msg=msg):
                arb.icu_placeholders(msg)

    def test_missing_key_is_reported(self):
        tmpl = {"@@locale": "nl", "a": "x", "b": "{n}",
                "@b": {"placeholders": {"n": {"type": "int"}}}}
        other = {"@@locale": "de", "b": "{m}"}
        problems = arb.check_files({"app_nl.arb": json.dumps(tmpl),
                                    "app_de.arb": json.dumps(other)})
        self.assertTrue(any("missing 1 key(s): a" in p for p in problems))
        self.assertTrue(any("unknown placeholder(s) m" in p
                            for p in problems))


class TreeTest(unittest.TestCase):
    def test_export_covers_every_language_and_key(self):
        files = arb.export()
        self.assertEqual(len(files), len(arb.load_languages()))
        self.assertEqual(arb.check_files(files), [])
        nl = json.loads(files["app_nl.arb"])
        self.assertEqual(nl["panelenAantal"],
                         "{n, plural, one{{n} paneel} other{{n} panelen}}")
        ar = json.loads(files["app_ar.arb"])
        self.assertIn("two{لوحان}", ar["panelenAantal"])


if __name__ == "__main__":
    unittest.main()
