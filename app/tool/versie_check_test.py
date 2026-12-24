"""Tests for versie_check.py.

  python3 -I -B -m unittest discover -s app/tool -p 'versie_check_test.py'
"""
import contextlib
import io
import os
import re
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import versie_check as vc  # noqa: E402

NEWS = "const kWhatsNewVersion = '1.0.3';\n"
LEDGER = "# uitleg\nandroid 57 1.0.3 2026-11-12\nandroid 64 1.0.10 2026-11-15\n"
ROOT = os.path.dirname(vc.APP)


class VersieCheck(unittest.TestCase):
    def test_a_next_build_is_fine(self):
        self.assertEqual(vc.check("android", "1.0.11", "65", LEDGER, NEWS), [])
        self.assertEqual(vc.check("android", "1.0.10", "65", LEDGER, NEWS), [])
        self.assertEqual(
            vc.check("android", "1.0.11-proef3", "65", LEDGER, NEWS), [])

    def test_the_old_default_1_0_0_is_refused(self):
        # The field "Run workflow" used to offer 1.0.0: lower than the
        # version in the shop and lower than kWhatsNewVersion.
        p = vc.check("android", "1.0.0", "65", LEDGER, NEWS)
        self.assertEqual(len(p), 2)
        self.assertIn("kWhatsNewVersion", p[0])
        self.assertIn("lager dan de laatste upload", p[1])

    def test_a_number_that_was_used_is_refused(self):
        for n in ("64", "57", "1"):
            p = vc.check("android", "1.0.11", n, LEDGER, NEWS)
            self.assertEqual(len(p), 1, n)
            self.assertIn("Neem 65 of hoger", p[0])

    def test_versions_compare_as_numbers(self):
        # 1.0.9 < 1.0.10: not as text.
        self.assertTrue(vc.check("android", "1.0.9", "65", LEDGER, NEWS))
        self.assertEqual(vc.check("android", "1.1.0", "65", LEDGER, NEWS), [])

    def test_malformed_input(self):
        for name in ("1.0", "v1.0.11", "1.0.11 ", "1.0.11-proef0",
                     "1.0.11-proef21", ""):
            self.assertTrue(
                any("Versie" in x for x in
                    vc.check("android", name, "65", LEDGER, NEWS)), name)
        for number in ("0", "v65", " 65", "6.5", "2100000001", ""):
            self.assertTrue(
                any("Bouwnummer" in x for x in
                    vc.check("android", "1.0.11", number, LEDGER, NEWS)),
                number)

    def test_ios_without_lines_only_checks_whats_new(self):
        self.assertEqual(vc.check("ios", "1.0.3", "1", LEDGER, NEWS), [])
        self.assertTrue(vc.check("ios", "1.0.2", "1", LEDGER, NEWS))
        both = LEDGER + "ios 3 1.0.11 2026-12-01\n"
        self.assertTrue(vc.check("ios", "1.0.11", "3", both, NEWS))
        self.assertEqual(vc.check("ios", "1.0.11", "4", both, NEWS), [])

    def test_a_broken_ledger_or_constant_is_named(self):
        p = vc.check("android", "1.0.11", "65", "android 65\n", NEWS)
        self.assertTrue(any("regel 1" in x for x in p))
        p = vc.check("android", "1.0.11", "65", LEDGER, "nothing")
        self.assertTrue(any("niet te lezen" in x for x in p))

    def test_the_real_files(self):
        rows, errors = vc.parse_ledger(vc.read(vc.LEDGER))
        self.assertEqual(errors, [])
        self.assertTrue(rows)
        # Per platform the numbers and the versions only go up.
        for platform in vc.PLATFORMS:
            mine = [r for r in rows if r[0] == platform]
            self.assertEqual(mine, sorted(mine, key=lambda r: r[1]))
            names = [vc.parse_name(r[2]) for r in mine]
            self.assertEqual(names, sorted(names))
        self.assertIsNotNone(
            vc.parse_name(vc.whats_new_version(vc.read(vc.WHATS_NEW))))

    def test_main_prints_dutch_and_exit_code(self):
        err = io.StringIO()
        with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(vc.main(["--platform", "android", "--name",
                                      "1.0.0", "--number", "1"]), 1)
        self.assertIn("Versie 1.0.0 is lager", err.getvalue())

    def test_the_builds_call_it_and_offer_no_stale_default(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../.github')):
            raise __import__('unittest').SkipTest('needs workflow files that are not in the open export')
        sh = vc.read(os.path.join(vc.HERE, "release.sh"))
        self.assertIn("tool/versie_check.py --platform android", sh)
        self.assertLess(sh.index("versie_check.py"),
                        sh.index("tool/release_check.sh\n"))
        wf = os.path.join(ROOT, ".github", "workflows")
        ios = vc.read(os.path.join(wf, "ios.yml"))
        self.assertIn("tool/versie_check.py --platform ios", ios)
        for name in ("ios.yml", "release-bundel.yml"):
            text = vc.read(os.path.join(wf, name))
            block = text[text.index("      build_name:"):
                         text.index("      build_number:")]
            self.assertIsNone(re.search(r"default:", block), name)


if __name__ == "__main__":
    unittest.main()
