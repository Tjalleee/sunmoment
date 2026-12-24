#!/usr/bin/env python3
"""Put the iOS local-network keys for linking back, for a DEVICE_LINK build.

Linking a meter or inverter (KOPPEL, `kDeviceLink` in lib/config.dart) is
not in the shop build (internal notes, 18 November 2026). So the shop
Info.plist has no NSLocalNetworkUsageDescription and no NSBonjourServices,
and the InfoPlist.strings files have no local-network line
(internal notes, "Taak voor de App Store-indiening: het lokale netwerk").

A build that does have linking needs them again: iOS asks for the local
network with that text, and the system Bonjour search (AppDelegate.swift,
channel app.sunmoment/bonjour) only finds the service types listed in
NSBonjourServices. The keys and the 23 translations live in
ios/koppelen/local_network.json.

  python3 tool/ios_koppelen.py --apply   # before `flutter build` with
                                         # DEVICE_LINK=true (ios.yml), or a
                                         # local debug run on an iPhone
  python3 tool/ios_koppelen.py --check   # the shop files match the switch

K9 (23 December 2026): `kDeviceLinkForAll` in lib/config.dart is the one
source of truth for the store build. --check reads it: off, the files in
ios/Runner must have none of the keys (as before); on, they must have all
of them, with exactly the texts and service types of local_network.json.
So the release commit that turns the switch on runs --apply once and
commits ios/Runner with it (internal notes).

--apply changes the files in place; on a developer's machine, undo it
afterwards with `git checkout -- ios/Runner`. Running it twice changes
nothing the second time.
"""

import argparse
import json
import os
import plistlib
import re
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = "NSLocalNetworkUsageDescription"
BONJOUR = "NSBonjourServices"


def esc_xml(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def esc_strings(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


SWITCH = re.compile(r"^const kDeviceLinkForAll = (true|false);$", re.M)


def device_link_public(app):
    """kDeviceLinkForAll in lib/config.dart (the build reads the same line)."""
    with open(os.path.join(app, "lib", "config.dart"), encoding="utf-8") as f:
        found = SWITCH.findall(f.read())
    if len(found) != 1:
        raise SystemExit("lib/config.dart: 'const kDeviceLinkForAll = "
                         "true|false;' not found exactly once")
    return found[0] == "true"


def strings_line(text):
    """The NSLocalNetworkUsageDescription values in an InfoPlist.strings."""
    return re.findall(r'^"%s" = "((?:[^"\\]|\\.)*)";$' % KEY, text, re.M)


def load(app):
    with open(os.path.join(app, "ios", "koppelen", "local_network.json"),
              encoding="utf-8") as f:
        return json.load(f)


def runner(app):
    return os.path.join(app, "ios", "Runner")


def langs(app):
    return sorted(d[:-6] for d in os.listdir(runner(app))
                  if d.endswith(".lproj") and d != "Base.lproj")


def apply(app):
    data = load(app)
    changed = []
    plist = os.path.join(runner(app), "Info.plist")
    with open(plist, encoding="utf-8") as f:
        text = f.read()
    if f"<key>{KEY}</key>" not in text:
        services = "".join(f"\t\t<string>{esc_xml(s)}</string>\n"
                           for s in data["bonjour_services"])
        block = (f"\t<key>{KEY}</key>\n"
                 f"\t<string>{esc_xml(data['usage_description'])}</string>\n"
                 f"\t<key>{BONJOUR}</key>\n\t<array>\n{services}\t</array>\n")
        end = text.rfind("</dict>")
        if end < 0:
            raise SystemExit(f"{plist}: no closing </dict>")
        text = text[:end] + block + text[end:]
        with open(plist, "w", encoding="utf-8") as f:
            f.write(text)
        changed.append(plist)
    for lang in langs(app):
        line = data["translations"].get(lang)
        if line is None:
            continue
        path = os.path.join(runner(app), f"{lang}.lproj", "InfoPlist.strings")
        with open(path, encoding="utf-8") as f:
            text = f.read()
        if f'"{KEY}"' in text:
            continue
        if text and not text.endswith("\n"):
            text += "\n"
        text += ("\n/* KOPPEL-1, added by tool/ios_koppelen.py --apply. */\n"
                 f'"{KEY}" = "{esc_strings(line)}";\n')
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        changed.append(path)
    return changed


def check(app, public=None):
    """Problems with ios/Runner against the switch ([public]: read from
    lib/config.dart when None)."""
    if public is None:
        public = device_link_public(app)
    data = load(app)
    problems = []
    plist_path = os.path.join(runner(app), "Info.plist")
    with open(plist_path, encoding="utf-8") as f:
        text = f.read()
    if public:
        with open(plist_path, "rb") as f:
            plist = plistlib.load(f)
        if plist.get(KEY) != data["usage_description"]:
            problems.append(f"Info.plist: {KEY} missing or not the text of "
                            "local_network.json (run --apply)")
        if plist.get(BONJOUR) != data["bonjour_services"]:
            problems.append(f"Info.plist: {BONJOUR} missing or not the types "
                            "of local_network.json (run --apply)")
    else:
        for k in (KEY, BONJOUR):
            if f"<key>{k}</key>" in text:
                problems.append(f"Info.plist: {k} is in the shop build")
    for lang in langs(app):
        path = os.path.join(runner(app), f"{lang}.lproj", "InfoPlist.strings")
        with open(path, encoding="utf-8") as f:
            lines = strings_line(f.read())
        want = data["translations"].get(lang)
        if want is None:
            problems.append(f"local_network.json: no text for {lang}")
        if public:
            if want is not None and lines != [esc_strings(want)]:
                problems.append(f"{lang}.lproj/InfoPlist.strings: {KEY} "
                                "missing or not the text of "
                                "local_network.json (run --apply)")
        elif lines:
            problems.append(f"{lang}.lproj/InfoPlist.strings: {KEY}")
    if not data.get("bonjour_services"):
        problems.append("local_network.json: no Bonjour service types")
    return problems


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--apply", action="store_true")
    g.add_argument("--check", action="store_true")
    ap.add_argument("--app", default=APP, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    if args.apply:
        for p in apply(args.app):
            print("added to:", os.path.relpath(p, args.app))
        return 0
    public = device_link_public(args.app)
    problems = check(args.app, public)
    for p in problems:
        print("PROBLEM:", p)
    if not problems:
        if public:
            print("kDeviceLinkForAll = true: the store build has the "
                  "local-network keys of ios/koppelen/local_network.json")
        else:
            print("shop build: no local-network keys; linking keys ready in "
                  "ios/koppelen/local_network.json")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
