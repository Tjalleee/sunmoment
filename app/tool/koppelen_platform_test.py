"""Tests for koppelen_platform.py (linking: Dart, Android and iOS agree).

  python3 -I -B -m unittest discover -s app/tool -p 'koppelen_platform_test.py'
"""
import json
import os
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ios_koppelen  # noqa: E402
import koppelen_platform as k  # noqa: E402
from ios_koppelen_test import set_switch, strip_keys  # noqa: E402

OFF = "const kDeviceLinkForAll = false;"
ON = "const kDeviceLinkForAll = true;"


def edit(app, rel, old, new):
    path = os.path.join(app, rel)
    with open(path, encoding="utf-8") as f:
        text = f.read()
    assert old in text, (rel, old)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text.replace(old, new))


class TheRepository(unittest.TestCase):
    def test_the_real_files_agree(self):
        public, problems = k.check(k.APP)
        self.assertEqual(problems, [])
        # K9: the check follows the switch in lib/config.dart; with it on
        # (the release of 23 December 2026) the iOS keys are there, with
        # it off they are not. Either stand is right when they agree.
        self.assertIs(public, ios_koppelen.device_link_public(k.APP))
        self.assertEqual(ios_koppelen.check(k.APP, public), [])

    def test_the_app_browses_these_types(self):
        self.assertEqual(k.browsed_types(k.APP) - k.REFUSED_TYPES,
                         {"_shelly._tcp", "_energydongle._tcp",
                          "_chargee_p1._tcp", "_ecoflow._tcp",
                          "_esphomelib._tcp", "_everhome._tcp",
                          "_home-assistant._tcp", "_iometer._tcp",
                          "_nrgkick._tcp", "_openevse._tcp",
                          "_stromleser._tcp", "_wattwaechter._tcp",
                          "_http._tcp"})
        # Not on the iPhone: its search connects to every web server.
        self.assertNotIn("_http._tcp",
                         k.ios_koppelen.load(k.APP)["bonjour_services"])

    def test_the_brand_off_list_ships_empty(self):
        with open(os.path.join(k.APP, k.BRAND_OFF), encoding="utf-8") as f:
            self.assertEqual(json.load(f)["off"], [])


class Copy(unittest.TestCase):
    """A copy of the files the check reads, to change one at a time."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.app = os.path.join(self.tmp, "app")
        src = k.APP
        shutil.copytree(os.path.join(src, "lib", "devices"),
                        os.path.join(self.app, "lib", "devices"))
        shutil.copy(os.path.join(src, "lib", "config.dart"),
                    os.path.join(self.app, "lib", "config.dart"))
        shutil.copytree(os.path.join(src, "ios", "Runner"),
                        os.path.join(self.app, "ios", "Runner"),
                        ignore=shutil.ignore_patterns("*.xcassets"))
        shutil.copytree(os.path.join(src, "ios", "koppelen"),
                        os.path.join(self.app, "ios", "koppelen"))
        shutil.copytree(os.path.join(src, "cdn"),
                        os.path.join(self.app, "cdn"))
        a = os.path.join("android", "app")
        os.makedirs(os.path.join(self.app, a))
        shutil.copy(os.path.join(src, a, "build.gradle.kts"),
                    os.path.join(self.app, a, "build.gradle.kts"))
        for part in ("main", "link"):
            for folder in ("xml", "xml-v26"):
                os.makedirs(os.path.join(self.app, a, "src", part, "res",
                                         folder))
            for rel in ("AndroidManifest.xml",
                        os.path.join("res", "xml",
                                     "network_security_config.xml"),
                        os.path.join("res", "xml-v26",
                                     "network_security_config.xml")):
                shutil.copy(os.path.join(src, a, "src", part, rel),
                            os.path.join(self.app, a, "src", part, rel))
        # Start from the shop stand (switch off, no iOS keys), whatever the
        # real switch is today: each test turns on what it needs.
        set_switch(self.app, False)
        strip_keys(self.app)

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def problems(self):
        return k.check(self.app)[1]

    def test_the_copy_agrees(self):
        self.assertEqual(k.check(self.app), (False, []))

    def test_switch_on_without_the_ios_keys_fails(self):
        edit(self.app, "lib/config.dart", OFF, ON)
        problems = self.problems()
        self.assertTrue(any("Info.plist" in p and "--apply" in p
                            for p in problems), problems)
        self.assertTrue(any(".lproj/InfoPlist.strings" in p
                            for p in problems), problems)

    def test_switch_on_with_the_ios_keys_agrees(self):
        edit(self.app, "lib/config.dart", OFF, ON)
        ios_koppelen.apply(self.app)
        public, problems = k.check(self.app)
        self.assertIs(public, True)
        self.assertEqual(problems, [])

    def test_ios_keys_without_the_switch_fail(self):
        ios_koppelen.apply(self.app)
        problems = self.problems()
        self.assertIn(f"Info.plist: {ios_koppelen.KEY} is in the shop build",
                      problems)

    def test_switch_on_with_an_old_ios_text_fails(self):
        edit(self.app, "lib/config.dart", OFF, ON)
        ios_koppelen.apply(self.app)
        path = os.path.join(self.app, "ios", "koppelen", "local_network.json")
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        data["translations"]["nl"] = "Een andere tekst."
        with open(path, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)
        problems = self.problems()
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("nl.lproj", problems[0])

    def test_the_switch_must_be_there_exactly_once(self):
        edit(self.app, "lib/config.dart", OFF, "const kDeviceLinkForAll = !x;")
        self.assertTrue(any("not found exactly once" in p
                            for p in self.problems()))

    def test_gradle_must_read_the_switch(self):
        edit(self.app, "android/app/build.gradle.kts",
             "val deviceLink = deviceLinkPublic ||",
             "val deviceLink = false ||")
        self.assertTrue(any("build.gradle.kts" in p
                            for p in self.problems()))

    def test_no_multicast_or_plain_http_in_the_main_files(self):
        edit(self.app, "android/app/src/main/AndroidManifest.xml",
             "<uses-permission android:name=\"android.permission.INTERNET\"/>",
             "<uses-permission android:name=\"android.permission.INTERNET\"/>"
             f"<uses-permission android:name=\"{k.MULTICAST}\"/>")
        edit(self.app, "android/app/src/main/res/xml/"
             "network_security_config.xml",
             'cleartextTrafficPermitted="false"',
             'cleartextTrafficPermitted="true"')
        problems = self.problems()
        self.assertTrue(any("src/main/AndroidManifest" in p
                            for p in problems), problems)
        self.assertTrue(any("src/main network_security" in p
                            for p in problems), problems)

    def test_the_link_files_keep_multicast_and_plain_http(self):
        edit(self.app, "android/app/src/link/AndroidManifest.xml",
             f"<uses-permission android:name=\"{k.MULTICAST}\"/>", "")
        edit(self.app, "android/app/src/link/res/xml/"
             "network_security_config.xml",
             'cleartextTrafficPermitted="true"',
             'cleartextTrafficPermitted="false"')
        problems = self.problems()
        self.assertTrue(any("no multicast permission" in p
                            for p in problems), problems)
        self.assertTrue(any("does not allow plain HTTP" in p
                            for p in problems), problems)

    def test_every_android_version_folder_is_checked(self):
        # Android 8.0 and later read res/xml-v26: plain HTTP there in the
        # shop files, or none in the linking files, is as wrong as in
        # res/xml.
        edit(self.app, "android/app/src/main/res/xml-v26/"
             "network_security_config.xml",
             'cleartextTrafficPermitted="false"',
             'cleartextTrafficPermitted="true"')
        edit(self.app, "android/app/src/link/res/xml-v26/"
             "network_security_config.xml",
             'cleartextTrafficPermitted="true"',
             'cleartextTrafficPermitted="false"')
        problems = self.problems()
        self.assertTrue(any("src/main network_security" in p and
                            "res/xml-v26" in p for p in problems), problems)
        self.assertTrue(any("does not allow plain HTTP" in p and
                            "res/xml-v26" in p for p in problems), problems)

    def test_a_version_folder_only_in_main_fails(self):
        # Without the linking twin, the shop file of that folder would win
        # on Android 8.0 and later, and a linked device could not be read.
        os.remove(os.path.join(self.app, "android", "app", "src", "link",
                               "res", "xml-v26",
                               "network_security_config.xml"))
        self.assertTrue(any("both need the same res/xml* folders" in p
                            for p in self.problems()), self.problems())

    def test_a_bonjour_type_the_app_does_not_browse_fails(self):
        path = os.path.join(self.app, "ios", "koppelen", "local_network.json")
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        data["bonjour_services"].append("_hwenergy._tcp")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)
        self.assertTrue(any("bonjour_services" in p
                            for p in self.problems()))

    def test_a_brand_off_key_must_be_a_known_brand(self):
        path = os.path.join(self.app, k.BRAND_OFF)
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"v": 1, "off": ["fronius_solar_api"]}, f)
        self.assertEqual(self.problems(), [])
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"v": 1, "off": ["Fronius"]}, f)
        self.assertTrue(any("not in kDeviceLinkBrands" in p
                            for p in self.problems()))
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"off": []}, f)
        self.assertTrue(any('"v": 1' in p for p in self.problems()))


if __name__ == "__main__":
    unittest.main()
