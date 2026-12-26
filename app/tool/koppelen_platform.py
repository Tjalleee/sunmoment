#!/usr/bin/env python3
"""Linking in the store build: Dart, Android and iOS follow one switch.

K9 (23 December 2026, internal notes). `kDeviceLinkForAll` in
lib/config.dart is the one source of truth for the store build:

- Dart: kDeviceLink and deviceLinkTrialRow are built from it.
- Android: android/app/build.gradle.kts reads the same line and then builds
  the release with src/link (plain HTTP in the home wifi, the multicast
  permission), as `-P deviceLink=true` does for a test build.
- iOS: tool/ios_koppelen.py --check requires the local-network keys in
  ios/Runner when it is on, and none when it is off.

This check also holds the platform files to what the code really does:
- the multicast permission only in src/link (and debug/profile), and only
  while a reader takes the multicast lock (mDNS search, SMA Energy Meter);
- NSBonjourServices exactly the mDNS types lib/devices browses, without
  HomeWizard's (maker refused in writing, kDeviceLinkRefused);
- the list of brands turned off from afar (cdn/koppelen/v1/merken-uit.json,
  lib/data/brand_revocations.dart) is valid and names only known brands.

  python3 -I tool/koppelen_platform.py --check
"""

import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ios_koppelen  # noqa: E402

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MULTICAST = "android.permission.CHANGE_WIFI_MULTICAST_STATE"
BRAND_OFF = os.path.join("cdn", "koppelen", "v1", "merken-uit.json")

# The mDNS types of HomeWizard (lib/devices/discovery.dart kHwV1Type,
# kHwV2Type): only a HomeWizard link is looked for with them, and HomeWizard
# refused in writing (config.dart kDeviceLinkRefused), so iOS never needs
# to browse them. Remove a type here only with the brand's written yes.
REFUSED_TYPES = {"_hwenergy._tcp", "_homewizard._tcp"}

# discovery.dart looks for these on Android only (kHttpType).
ANDROID_ONLY_TYPES = {"_http._tcp"}
REFUSED_KEYS = {"homewizard_v1", "homewizardV2"}


def read(app, *parts):
    with open(os.path.join(app, *parts), encoding="utf-8") as f:
        return f.read()


def strip_xml_comments(text):
    return re.sub(r"<!--.*?-->", "", text, flags=re.S)


def nsc_variants(app, part):
    """{folder: text without comments} of network_security_config.xml in
    every res/xml* folder of android/app/src/<part>. Android reads one of
    them, by its version (res/xml-v26 from Android 8.0 on)."""
    res = os.path.join(app, "android", "app", "src", part, "res")
    found = {}
    for folder in sorted(os.listdir(res)):
        path = os.path.join(res, folder, "network_security_config.xml")
        if (folder == "xml" or folder.startswith("xml-")) and \
                os.path.isfile(path):
            found[folder] = strip_xml_comments(
                read(res, folder, "network_security_config.xml"))
    return found


def strip_dart_comments(text):
    return re.sub(r"//[^\n]*", "", text)


def brand_keys(config):
    """The keys of kDeviceLinkBrands in config.dart."""
    m = re.search(r"const kDeviceLinkBrands = <String>\{(.*?)\n\};", config,
                  re.S)
    if not m:
        return None
    return set(re.findall(r"'([^']+)'", strip_dart_comments(m.group(1))))


def refused_keys(config):
    m = re.search(r"const kDeviceLinkRefused = <String>\{([^}]*)\}", config)
    return set(re.findall(r"'([^']+)'", m.group(1))) if m else set()


def browsed_types(app):
    """The mDNS service types lib/devices really browses."""
    consts = {}
    texts = {}
    root = os.path.join(app, "lib", "devices")
    for dirpath, _, files in os.walk(root):
        for name in files:
            if not name.endswith(".dart"):
                continue
            path = os.path.join(dirpath, name)
            with open(path, encoding="utf-8") as f:
                text = strip_dart_comments(f.read())
            texts[path] = text
            for k, v in re.findall(
                    r"const (k\w+) = '(_[A-Za-z0-9_\-]+\._(?:tcp|udp))';", text):
                consts[k] = v
    used = set()
    for text in texts.values():
        # discovery.dart kWifiKinds: WifiKind(DeviceProtocol.x, kType, ...).
        used.update(re.findall(
            r"\bWifiKind\(\s*DeviceProtocol\.\w+,\s*(k\w+)", text))
        used.update(re.findall(
            r"\b(?:look|browseService|_browse)\(\s*(k\w+)", text))
        # refind.dart: `for (final t in types) ... _browse(t)` with
        # `types = ... const [kHwV2Type, kHwV1Type] ...`.
        if re.search(r"\b_browse\(\s*t\s*\)", text):
            for group in re.findall(r"const \[([^\]]*)\]", text):
                used.update(re.findall(r"\bk\w+Type\b", group))
    return {consts[k] for k in used if k in consts}


def check_dart(app, problems):
    config = read(app, "lib", "config.dart")
    try:
        public = ios_koppelen.device_link_public(app)
    except SystemExit as e:
        problems.append(str(e))
        return None, config
    if not re.search(r"^const kDeviceLink =[^;]*\bkDeviceLinkForAll\b",
                     config, re.M):
        problems.append("config.dart: kDeviceLink is not built from "
                        "kDeviceLinkForAll")
    if not re.search(r"^bool deviceLinkTrialRow =[^;]*\bkDeviceLinkForAll\b",
                     config, re.M):
        problems.append("config.dart: deviceLinkTrialRow does not follow "
                        "kDeviceLinkForAll")
    if not REFUSED_KEYS <= refused_keys(config):
        problems.append("config.dart: kDeviceLinkRefused changed; update "
                        "REFUSED_TYPES in tool/koppelen_platform.py")
    return public, config


def check_android(app, problems):
    gradle = read(app, "android", "app", "build.gradle.kts")
    if ('rootProject.file("../lib/config.dart")' not in gradle or
            "const kDeviceLinkForAll = (true|false);" not in gradle or
            not re.search(r"val deviceLink = deviceLinkPublic \|\|", gradle)):
        problems.append("build.gradle.kts: the release does not follow "
                        "kDeviceLinkForAll in lib/config.dart")
    if not re.search(r'name == "release" && deviceLink\)\s*\{\s*'
                     r'manifest\.srcFile\("src/link/AndroidManifest\.xml"\)',
                     gradle) or 'res.srcDir("src/link/res")' not in gradle:
        problems.append("build.gradle.kts: src/link is not used for a "
                        "release with linking")
    src = os.path.join("android", "app", "src")
    link_manifest = strip_xml_comments(read(app, src, "link",
                                            "AndroidManifest.xml"))
    main_manifest = strip_xml_comments(read(app, src, "main",
                                            "AndroidManifest.xml"))
    link_nsc = nsc_variants(app, "link")
    main_nsc = nsc_variants(app, "main")
    if MULTICAST in main_manifest:
        problems.append("src/main/AndroidManifest.xml asks for multicast: "
                        "only src/link may (linking builds)")
    uses_lock = any(
        "withMulticastLock(" in strip_dart_comments(read(app, *p))
        for p in (("lib", "devices", "discovery.dart"),
                  ("lib", "devices", "readers", "sma_energy_meter.dart")))
    if uses_lock and MULTICAST not in link_manifest:
        problems.append("src/link/AndroidManifest.xml: no multicast "
                        "permission, but the mDNS search or the SMA Energy "
                        "Meter takes the multicast lock")
    if not uses_lock and MULTICAST in link_manifest:
        problems.append("src/link/AndroidManifest.xml asks for multicast, "
                        "but no reader takes the multicast lock")
    for folder, text in sorted(link_nsc.items()):
        if 'cleartextTrafficPermitted="true"' not in text:
            problems.append(f"src/link network_security_config.xml "
                            f"(res/{folder}) does not allow plain HTTP to "
                            "devices in the home wifi")
    for folder, text in sorted(main_nsc.items()):
        if 'cleartextTrafficPermitted="true"' in text:
            problems.append(f"src/main network_security_config.xml "
                            f"(res/{folder}) allows plain HTTP: only "
                            "src/link may")
    # Android picks the file per version folder (res/xml, res/xml-v26):
    # a folder that only src/main has would win over src/link on that
    # Android version, and linking would lose plain HTTP there.
    if set(link_nsc) != set(main_nsc):
        problems.append("network_security_config.xml: src/main has "
                        f"{sorted(main_nsc)} and src/link has "
                        f"{sorted(link_nsc)}; both need the same res/xml* "
                        "folders")


def check_ios(app, public, problems):
    problems.extend(ios_koppelen.check(app, public))
    want = set(ios_koppelen.load(app)["bonjour_services"])
    browsed = browsed_types(app) - REFUSED_TYPES - ANDROID_ONLY_TYPES
    if want != browsed:
        problems.append(
            "ios/koppelen/local_network.json bonjour_services "
            f"{sorted(want)} is not what lib/devices browses "
            f"{sorted(browsed)}")


def check_brand_off(app, config, problems):
    path = os.path.join(app, BRAND_OFF)
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError) as e:
        problems.append(f"{BRAND_OFF}: unreadable ({e})")
        return
    keys = brand_keys(config)
    if keys is None:
        problems.append("config.dart: kDeviceLinkBrands not found")
        return
    if not isinstance(data, dict) or data.get("v") != 1:
        problems.append(f"{BRAND_OFF}: needs \"v\": 1")
        return
    off = data.get("off")
    if not isinstance(off, list) or len(off) > 200:
        problems.append(f"{BRAND_OFF}: \"off\" must be a list (at most 200)")
        return
    for k in off:
        if not isinstance(k, str) or not re.fullmatch(r"[A-Za-z0-9_]{1,40}",
                                                      k):
            problems.append(f"{BRAND_OFF}: bad key {k!r}")
        elif k not in keys:
            problems.append(f"{BRAND_OFF}: {k!r} is not in kDeviceLinkBrands")
    if len(json.dumps(data).encode()) > 16 * 1024:
        problems.append(f"{BRAND_OFF}: larger than 16 kB (the app's limit)")


def check(app):
    problems = []
    public, config = check_dart(app, problems)
    check_android(app, problems)
    if public is not None:
        check_ios(app, public, problems)
    check_brand_off(app, config, problems)
    return public, problems


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true", required=True)
    ap.add_argument("--app", default=APP, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    public, problems = check(args.app)
    for p in problems:
        print("PROBLEM:", p)
    if not problems:
        print(f"kDeviceLinkForAll = {'true' if public else 'false'}: Dart, "
              "Android and iOS agree; brand-off list valid")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
