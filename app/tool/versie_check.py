"""Is the version of this build consistent with what was released before?

Cycle 3, group Z (angle 254, internal notes).
The version of a build is typed by hand in three places: the release tag
or the two fields of "Run workflow" (Android and iPhone each), and
kWhatsNewVersion in lib/data/whats_new.dart. Nothing compared them: the
field's default "1.0.0" built a version lower than the one in the shops,
and a kWhatsNewVersion above the build never shows its card.

  python3 -I app/tool/versie_check.py --platform android --name 1.0.11 --number 65

Fails (exit 1, one Dutch line each) when
  - the name is not 1.2.3 (or 1.2.3-proefN) or the number is no whole
    number from 1 to 2100000000;
  - the name is lower than kWhatsNewVersion (the card "Wat is er nieuw"
    would never show; or the name is a typo);
  - the number is not higher than the highest in app/versies.txt for this
    platform, or the name is lower than the name of that upload.
app/versies.txt is the list of uploads (one line each, added by hand
after an upload). A platform without lines is only checked against
kWhatsNewVersion. Standard library only.
"""
from __future__ import annotations

import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
LEDGER = os.path.join(APP, "versies.txt")
WHATS_NEW = os.path.join(APP, "lib", "data", "whats_new.dart")
PLATFORMS = ("android", "ios")
MAX_NUMBER = 2100000000


def read(path: str) -> str:
    with open(path, encoding="utf-8") as f:
        return f.read()


def parse_name(name: str) -> tuple[int, int, int] | None:
    """(1, 0, 11) of "1.0.11" or "1.0.11-proef3"; None when malformed."""
    m = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)(-proef(?:[1-9]|1\d|20))?", name)
    return tuple(int(g) for g in m.groups()[:3]) if m else None


def whats_new_version(text: str) -> str | None:
    m = re.search(r"const kWhatsNewVersion = '([^']*)';", text)
    return m.group(1) if m else None


def parse_ledger(text: str) -> tuple[list[tuple[str, int, str, str]], list[str]]:
    """(rows, errors): rows are (platform, number, name, day)."""
    rows, errors = [], []
    for n, raw in enumerate(text.splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        if (len(parts) != 4 or parts[0] not in PLATFORMS
                or not parts[1].isdigit() or parse_name(parts[2]) is None
                or not re.fullmatch(r"\d{4}-\d{2}-\d{2}", parts[3])):
            errors.append(f"versies.txt regel {n} klopt niet: '{raw.strip()}' "
                          "(bedoeld: android 65 1.0.11 2026-11-20).")
            continue
        rows.append((parts[0], int(parts[1]), parts[2], parts[3]))
    return rows, errors


def check(platform: str, name: str, number: str, ledger_text: str,
          whats_new_text: str) -> list[str]:
    """The problems (empty: fine)."""
    problems = []
    version = parse_name(name)
    if version is None:
        problems.append(f"Versie '{name}' klopt niet: bijvoorbeeld 1.0.11 "
                        "(of 1.0.11-proef3 voor een testversie).")
    if not re.fullmatch(r"[1-9]\d{0,9}", number) or int(number) > MAX_NUMBER:
        problems.append(f"Bouwnummer '{number}' klopt niet: een heel getal "
                        f"van 1 tot {MAX_NUMBER}.")
        num = None
    else:
        num = int(number)
    news = whats_new_version(whats_new_text)
    news_version = parse_name(news) if news else None
    if news_version is None:
        problems.append("kWhatsNewVersion in lib/data/whats_new.dart is niet "
                        "te lezen (bedoeld: '1.0.3').")
    elif version is not None and version < news_version:
        problems.append(
            f"Versie {name} is lager dan kWhatsNewVersion ({news}). Dan "
            "komt de kaart 'Wat is er nieuw' nooit. Typ de versie van deze "
            "bouw (hoger dan de vorige), of zet kWhatsNewVersion terug.")
    rows, errors = parse_ledger(ledger_text)
    problems += errors
    mine = [r for r in rows if r[0] == platform]
    if mine:
        _, last_num, last_name, last_day = max(mine, key=lambda r: r[1])
        if num is not None and num <= last_num:
            problems.append(
                f"Bouwnummer {num} is niet hoger dan de laatste upload "
                f"({last_num}, versie {last_name}, {last_day}). Neem "
                f"{last_num + 1} of hoger.")
        if version is not None and version < parse_name(last_name):
            problems.append(
                f"Versie {name} is lager dan de laatste upload ({last_name}, "
                f"bouwnummer {last_num}). Een versie gaat alleen omhoog.")
    return problems


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--platform", choices=PLATFORMS, required=True)
    ap.add_argument("--name", required=True)
    ap.add_argument("--number", required=True)
    ap.add_argument("--ledger", default=LEDGER)
    ap.add_argument("--whats-new", default=WHATS_NEW)
    args = ap.parse_args(argv)
    try:
        ledger = read(args.ledger)
    except OSError:
        ledger = ""
    try:
        news = read(args.whats_new)
    except OSError:
        news = ""
    problems = check(args.platform, args.name, args.number, ledger, news)
    for p in problems:
        print(p, file=sys.stderr)
    if problems:
        return 1
    print(f"Versie goed: {args.platform} {args.name} ({args.number}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
