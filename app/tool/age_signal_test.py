import contextlib
import io
import os
import plistlib
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import age_signal as tool  # noqa: E402


class AgeSignalTest(unittest.TestCase):
    def setUp(self):
        self.app = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.app)
        for path in [os.path.join("lib", "config.dart"), tool.ENTITLEMENTS,
                     os.path.join("ios", "Runner", "AgeSignal.swift"),
                     os.path.join("android", "app", "build.gradle.kts"),
                     *tool.XCCONFIGS]:
            os.makedirs(os.path.dirname(os.path.join(self.app, path)),
                        exist_ok=True)
            shutil.copy(os.path.join(tool.APP, path),
                        os.path.join(self.app, path))
        shutil.copytree(os.path.join(tool.APP, "android", "app", "src",
                                     "ageSignal"),
                        os.path.join(self.app, "android", "app", "src",
                                     "ageSignal"))

    def switch(self, on):
        path = os.path.join("lib", "config.dart")
        tool.write(self.app, path, tool.SWITCH.sub(
            f"const kAgeSignal = {str(on).lower()};",
            tool.read(self.app, path)))

    def files(self):
        return [tool.read(self.app, p)
                for p in [tool.ENTITLEMENTS, *tool.XCCONFIGS]]

    def test_the_repository_agrees(self):
        self.assertEqual(tool.check(tool.APP)[1], [])

    def test_on_needs_apply_and_off_undoes_it(self):
        self.switch(False)
        tool.apply(self.app)
        before = self.files()
        self.switch(True)
        self.assertEqual(len(tool.check(self.app)[1]), 3)
        self.assertEqual(len(tool.apply(self.app)), 3)
        self.assertEqual(tool.apply(self.app), [])
        self.assertEqual(tool.check(self.app), (True, []))
        with open(os.path.join(self.app, tool.ENTITLEMENTS), "rb") as f:
            plist = plistlib.load(f)
        self.assertIs(plist[tool.ENTITLEMENT], True)
        self.assertIn("com.apple.security.application-groups", plist)
        self.switch(False)
        self.assertEqual(len(tool.check(self.app)[1]), 3)
        tool.apply(self.app)
        self.assertEqual(self.files(), before)
        self.assertEqual(tool.check(self.app), (False, []))

    def test_the_library_stays_behind_the_switch(self):
        path = os.path.join("android", "app", "build.gradle.kts")
        text = tool.read(self.app, path)
        tool.write(self.app, path, text.replace(
            "if (ageSignal) implementation(", "implementation("))
        self.assertTrue(tool.check(self.app)[1])

    def test_the_command_line(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(tool.main(["--check", "--app", self.app]), 0)
        self.assertIn("agree", out.getvalue())


if __name__ == "__main__":
    unittest.main()
