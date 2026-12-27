#!/usr/bin/env python3
"""The store's age signal: Dart, Android and iOS follow one switch.

`kAgeSignal` in lib/config.dart is the one source of truth:

- Dart: AgeSignal (lib/data/age_signal.dart) asks nothing while it is off.
- Android: android/app/build.gradle.kts reads the same line and takes
  src/ageSignal/on with Google's library, or src/ageSignal/off without it.
- iOS: on, the compilation condition AGE_SIGNAL (ios/Flutter/*.xcconfig)
  and the entitlement com.apple.developer.declared-age-range
  (ios/Runner/Runner.entitlements); off, neither. The capability "Declared
  Age Range" must first be on for the app's identifier in the Apple
  developer account: signing fails on an entitlement the profile lacks.

  python3 -I -B tool/age_signal.py --apply   # after changing kAgeSignal:
                                             # the iOS files in step
  python3 -I -B tool/age_signal.py --check   # the files match the switch
"""

import argparse
import os
import plistlib
import re
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTITLEMENT = "com.apple.developer.declared-age-range"
CONDITION = "SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited) AGE_SIGNAL"
ENTITLEMENTS = os.path.join("ios", "Runner", "Runner.entitlements")
XCCONFIGS = [os.path.join("ios", "Flutter", n)
             for n in ("Debug.xcconfig", "Release.xcconfig")]
ENTITLEMENT_XML = f"\t<key>{ENTITLEMENT}</key>\n\t<true/>\n"
SWITCH = re.compile(r"^const kAgeSignal = (true|false);$", re.M)
LIBRARY = "com.google.android.play:age-signals"


def read(app, path):
    with open(os.path.join(app, path), encoding="utf-8") as f:
        return f.read()


def write(app, path, text):
    with open(os.path.join(app, path), "w", encoding="utf-8") as f:
        f.write(text)


def switch_on(app):
    found = SWITCH.findall(read(app, os.path.join("lib", "config.dart")))
    if len(found) != 1:
        raise SystemExit("lib/config.dart: 'const kAgeSignal = true|false;' "
                         "not found exactly once")
    return found[0] == "true"


def apply(app):
    """Puts the iOS files in step; returns the ones that changed."""
    on = switch_on(app)
    changed = []
    for path in XCCONFIGS:
        old = read(app, path)
        new = "".join(l for l in old.splitlines(True)
                      if l.strip() != CONDITION)
        if on:
            if new and not new.endswith("\n"):
                new += "\n"
            new += CONDITION + "\n"
        if new != old:
            write(app, path, new)
            changed.append(path)
    old = read(app, ENTITLEMENTS)
    new = old.replace(ENTITLEMENT_XML, "")
    if on:
        end = new.rfind("</dict>")
        if end < 0:
            raise SystemExit(f"{ENTITLEMENTS}: no closing </dict>")
        new = new[:end] + ENTITLEMENT_XML + new[end:]
    if new != old:
        write(app, ENTITLEMENTS, new)
        changed.append(ENTITLEMENTS)
    return changed


def check(app):
    on = switch_on(app)
    problems = []
    for path in XCCONFIGS:
        has = any("AGE_SIGNAL" in l for l in read(app, path).splitlines()
                  if not l.lstrip().startswith("//"))
        if has != on:
            problems.append(f"{path}: AGE_SIGNAL {'missing' if on else 'set'} "
                            "(run --apply)")
    with open(os.path.join(app, ENTITLEMENTS), "rb") as f:
        entitled = plistlib.load(f).get(ENTITLEMENT)
    if entitled != (True if on else None):
        problems.append(f"{ENTITLEMENTS}: {ENTITLEMENT} "
                        f"{'missing' if on else 'set'} (run --apply)")
    gradle = read(app, os.path.join("android", "app", "build.gradle.kts"))
    if ("const kAgeSignal = (true|false);" not in gradle or
            'src/ageSignal/${if (ageSignal) "on" else "off"}/kotlin'
            not in gradle):
        problems.append("build.gradle.kts does not follow kAgeSignal")
    # Every line with the library stands behind the switch.
    for line in gradle.splitlines():
        if LIBRARY in line and not re.match(
                r"\s*if \(ageSignal\) implementation\(", line):
            problems.append("build.gradle.kts: the age library is not "
                            "behind the switch")
    # Nothing outside src/ageSignal/on may use the library.
    src = os.path.join(app, "android", "app", "src")
    for folder, _, files in os.walk(src):
        if os.path.relpath(folder, src).startswith(
                os.path.join("ageSignal", "on")):
            continue
        for name in files:
            if name.endswith((".kt", ".java", ".xml")):
                with open(os.path.join(folder, name),
                          encoding="utf-8") as f:
                    if "play.agesignals" in f.read():
                        problems.append(f"{name}: uses the age library "
                                        "outside src/ageSignal/on")
    swift = read(app, os.path.join("ios", "Runner", "AgeSignal.swift"))
    code = [l for l in swift.splitlines()
            if l.strip() and not l.lstrip().startswith("//")]
    if not code or code[0] != "#if AGE_SIGNAL" or code[-1] != "#endif":
        problems.append("AgeSignal.swift: not wholly behind AGE_SIGNAL")
    return on, problems


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--apply", action="store_true")
    g.add_argument("--check", action="store_true")
    ap.add_argument("--app", default=APP, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    if args.apply:
        for p in apply(args.app):
            print("changed:", p)
    on, problems = check(args.app)
    for p in problems:
        print("PROBLEM:", p)
    if not problems:
        print(f"kAgeSignal = {str(on).lower()}: Android and iOS agree")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
