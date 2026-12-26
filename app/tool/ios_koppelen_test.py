"""Tests for ios_koppelen.py (the iOS local-network keys for linking).

  python3 -I -B -m unittest discover -s app/tool -p 'ios_koppelen_test.py'
"""
import os
import plistlib
import re
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ios_koppelen as k  # noqa: E402

SWITCH_LINE = re.compile(r"^const kDeviceLinkForAll = (?:true|false);$", re.M)


def set_switch(app, on):
    """Put kDeviceLinkForAll in [app]/lib/config.dart on or off (a copy)."""
    path = os.path.join(app, "lib", "config.dart")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    text, n = SWITCH_LINE.subn(
        f"const kDeviceLinkForAll = {'true' if on else 'false'};", text)
    assert n == 1, path
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def strip_keys(app):
    """Undo ios_koppelen.apply in a copy of ios/Runner: the shop files as
    they are with kDeviceLinkForAll off, whatever the real switch is."""
    runner = os.path.join(app, "ios", "Runner")
    path = os.path.join(runner, "Info.plist")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    text = re.sub(r"\t<key>%s</key>\n\t<string>[^<]*</string>\n" % k.KEY,
                  "", text)
    text = re.sub(r"\t<key>%s</key>\n\t<array>\n(?:\t\t<string>[^<]*"
                  r"</string>\n)*\t</array>\n" % k.BONJOUR, "", text)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    for lang in k.langs(app):
        path = os.path.join(runner, f"{lang}.lproj", "InfoPlist.strings")
        with open(path, encoding="utf-8") as f:
            text = f.read()
        text = re.sub(r'\n?/\* KOPPEL-1, added by tool/ios_koppelen\.py '
                      r'--apply\. \*/\n', "", text)
        text = re.sub(r'^"%s" = "(?:[^"\\]|\\.)*";\n?' % k.KEY, "", text,
                      flags=re.M)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)


# The brands the app finds by the name they announce in the home wifi.
SERVICES = [
    "_shelly._tcp", "_energydongle._tcp", "_chargee_p1._tcp",
    "_ecoflow._tcp", "_esphomelib._tcp", "_everhome._tcp",
    "_home-assistant._tcp", "_iometer._tcp", "_nrgkick._tcp",
    "_openevse._tcp", "_stromleser._tcp", "_wattwaechter._tcp",
]


class ShopBuild(unittest.TestCase):
    def test_the_real_files_follow_the_switch(self):
        # K9: lib/config.dart kDeviceLinkForAll decides (off: no keys).
        self.assertEqual(k.check(k.APP), [])
        with open(os.path.join(k.APP, "ios", "Runner", "Info.plist"),
                  "rb") as f:
            plist = plistlib.load(f)
        if k.device_link_public(k.APP):
            self.assertEqual(plist[k.KEY], k.load(k.APP)["usage_description"])
        else:
            self.assertNotIn(k.KEY, plist)

    def test_every_language_has_a_text(self):
        data = k.load(k.APP)
        self.assertEqual(set(data["translations"]), set(k.langs(k.APP)))
        self.assertEqual(data["usage_description"], data["translations"]["en"])
        self.assertEqual(data["bonjour_services"],
                         SERVICES)

    def test_the_switch_is_read_from_config_dart(self):
        tmp = tempfile.mkdtemp()
        try:
            os.makedirs(os.path.join(tmp, "lib"))
            path = os.path.join(tmp, "lib", "config.dart")
            for text, want in (("const kDeviceLinkForAll = true;\n", True),
                               ("const kDeviceLinkForAll = false;\n", False)):
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
                self.assertIs(k.device_link_public(tmp), want)
            with open(path, "w", encoding="utf-8") as f:
                f.write("const kDeviceLinkForAll = kOther;\n")
            with self.assertRaises(SystemExit):
                k.device_link_public(tmp)
        finally:
            shutil.rmtree(tmp)


class Apply(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.app = os.path.join(self.tmp, "app")
        shutil.copytree(os.path.join(k.APP, "ios", "Runner"),
                        os.path.join(self.app, "ios", "Runner"),
                        ignore=shutil.ignore_patterns("*.xcassets"))
        shutil.copytree(os.path.join(k.APP, "ios", "koppelen"),
                        os.path.join(self.app, "ios", "koppelen"))
        # Start from the shop files without the keys, whatever the real
        # switch is today (K9: the release turned it on).
        strip_keys(self.app)
        self.assertEqual(k.check(self.app, public=False), [])

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_apply_adds_the_keys_once_and_the_plist_stays_valid(self):
        first = k.apply(self.app)
        self.assertEqual(len(first), 1 + len(k.langs(self.app)))
        self.assertEqual(k.apply(self.app), [])  # second run: nothing
        with open(os.path.join(self.app, "ios", "Runner", "Info.plist"),
                  "rb") as f:
            plist = plistlib.load(f)
        self.assertEqual(plist[k.KEY], k.load(self.app)["usage_description"])
        self.assertEqual(plist[k.BONJOUR],
                         SERVICES)
        # The keys that were there stay.
        self.assertIn("NSCameraUsageDescription", plist)
        self.assertIn("UIApplicationSceneManifest", plist)
        problems = k.check(self.app, public=False)
        self.assertIn(f"Info.plist: {k.KEY} is in the shop build", problems)
        # K9: with linking public the same files are right.
        self.assertEqual(k.check(self.app, public=True), [])

    def test_apply_after_strip_gives_back_the_real_files(self):
        # With the switch on, the real ios/Runner is exactly what --apply
        # writes; with it off, it has none of the keys.
        if not k.device_link_public(k.APP):
            self.skipTest("kDeviceLinkForAll is off")
        k.apply(self.app)
        files = ["Info.plist"] + [os.path.join(f"{lang}.lproj",
                                               "InfoPlist.strings")
                                  for lang in k.langs(self.app)]
        for rel in files:
            with open(os.path.join(k.APP, "ios", "Runner", rel), "rb") as f:
                real = f.read()
            with open(os.path.join(self.app, "ios", "Runner", rel), "rb") as f:
                self.assertEqual(f.read(), real, rel)

    def test_public_without_apply_names_every_file(self):
        problems = k.check(self.app, public=True)
        self.assertEqual(len(problems), 2 + len(k.langs(self.app)), problems)

    def test_apply_adds_each_translation_as_one_valid_line(self):
        k.apply(self.app)
        data = k.load(self.app)
        for lang in k.langs(self.app):
            path = os.path.join(self.app, "ios", "Runner", f"{lang}.lproj",
                                "InfoPlist.strings")
            with open(path, encoding="utf-8") as f:
                text = f.read()
            lines = re.findall(r'^"%s" = "(.*)";$' % k.KEY, text, re.M)
            self.assertEqual(lines, [k.esc_strings(data["translations"][lang])],
                             lang)
            self.assertIn('"NSCameraUsageDescription"', text, lang)


if __name__ == "__main__":
    unittest.main()
