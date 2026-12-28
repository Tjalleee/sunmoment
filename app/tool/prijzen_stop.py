#!/usr/bin/env python3
"""The stop list for price and estimate files: one place to stop a zone
or a whole source within a day, without a code change.

Why (23 December 2026): we told Nord Pool in writing that if they hold
that the prices Energinet publishes (DE, DK1, DK2, NO2, SE3, SE4), or an
estimate made from them, need a licence, we stop using them within 24
hours. This makes that stop one setting.

Since 24 December 2026 the workflow always puts "energinet" in front of
the variable (PRIJZEN_STOP="energinet <variable>"): Energinet wrote (case
EDSC0001029) that its dataset Day-Ahead Prices is on the excluded list of
its open-data terms, so not under CC BY 4.0. Run locally, set
PRIJZEN_STOP=energinet yourself to get what production does.

The list is the GitHub repository variable PRIJZEN_STOP (Settings ->
Secrets and variables -> Actions -> Variables), read by
.github/workflows/prijzen.yml and passed to every job as the environment
variable PRIJZEN_STOP. Codes separated by commas (spaces are fine too),
upper or lower case:

    zone codes      DE, DK1, NL, ON, NZNI, NSW1, JP3, ...  (ZONE_CODES)
    source groups   energinet, aemo, ea, ieso, jepx, pse, schatting, alles

A zone code stops the zone's price files (prijs/v1/<ZONE>/) AND its
estimate files (prijs/v1/schatting/<ZONE>/). Every European estimate is
built from Energinet prices (trained on DK1/DK2 against DE, inputs the
neighbouring Energinet zones), so stopping ANY Energinet zone also stops
every European estimate (NL now). Groups:

    energinet   DE DK1 DK2 NO2 SE3 SE4, and every European estimate
    aemo        NSW1 QLD1 VIC1 SA1 TAS1 (prices and forecast ahead)
    ea          NZNI NZSI (Electricity Authority; prices and forecast)
    ieso        ON (prices and forecast)
    jepx        JP1 .. JP9 (prices; there is no JEPX estimate)
    pse         PL (prices, prijzen_pl.py; the estimate for PL is energinet's)
    schatting   every estimate, no price files
    alles       everything above

An unknown code is an error (exit 2 here, a failed run in the workflow):
a typo must never quietly stop nothing. An empty or blank list stops
nothing. Danish grid tariffs (prijs/v1/net/) are not day-ahead prices and
are not in this list.

The workflow holds its own copy of this parser (job "stoplijst"), so the
stop also works while the tag data-prod points at older code;
prijzen_stop_test.py runs that copy against this file.

Usage (standard library only):

    PRIJZEN_STOP="energinet" python3 -I app/tool/prijzen_stop.py check
    python3 -I app/tool/prijzen_stop.py --lijst "DE,NL" prijzen
    python3 -I app/tool/prijzen_stop.py --lijst "DE,NL" schattingen
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from dataclasses import dataclass

ENV = "PRIJZEN_STOP"
REASON = "Tijdelijk gestopt."

ENERGINET = ("DE", "DK1", "DK2", "NO2", "SE3", "SE4")
AEMO = ("NSW1", "QLD1", "VIC1", "SA1", "TAS1")
EA = ("NZNI", "NZSI")
IESO = ("ON",)
JEPX = tuple(f"JP{i}" for i in range(1, 10))
PSE = ("PL",)
# prijzen_nl.py (built ahead, in no workflow) would write prijs/v1/NL/.
OTHER_PRICES = ("NL",)
# The European estimate zones (prijsschatting/zones.py ESTIMATE_ZONES) and
# the forecast ahead (prijsschatting/vooruit.py MARKETS).
EUROPE_ESTIMATES = ("NL", "BE", "AT", "CH", "CZ", "PL", "FR", "SK", "HU", "SI",
                    "IT_NORD", "ES", "PT")
AHEAD_ESTIMATES = IESO + EA + AEMO

PRICE_ZONES = ENERGINET + AEMO + EA + IESO + JEPX + PSE + OTHER_PRICES
ESTIMATE_ZONES = EUROPE_ESTIMATES + AHEAD_ESTIMATES
ZONE_CODES = tuple(dict.fromkeys(PRICE_ZONES + ESTIMATE_ZONES))

# group -> (price zones, estimate zones)
GROUPS: dict[str, tuple[tuple[str, ...], tuple[str, ...]]] = {
    "energinet": (ENERGINET, EUROPE_ESTIMATES),
    "aemo": (AEMO, AEMO),
    "ea": (EA, EA),
    "ieso": (IESO, IESO),
    "jepx": (JEPX, ()),
    "pse": (PSE, ()),
    "schatting": ((), ESTIMATE_ZONES),
    "alles": (PRICE_ZONES, ESTIMATE_ZONES),
}


@dataclass(frozen=True)
class Stop:
    prijzen: frozenset = frozenset()
    schattingen: frozenset = frozenset()

    def __bool__(self) -> bool:
        return bool(self.prijzen or self.schattingen)


def parse(text: str | None) -> Stop:
    """The stop list in [text]; ValueError naming every unknown code."""
    prices: set[str] = set()
    estimates: set[str] = set()
    unknown: list[str] = []
    for raw in re.split(r"[,;\s]+", text or ""):
        if not raw:
            continue
        if raw.lower() in GROUPS:
            p, e = GROUPS[raw.lower()]
            prices.update(p)
            estimates.update(e)
            continue
        code = raw.upper()
        if code not in ZONE_CODES:
            unknown.append(raw)
            continue
        if code in PRICE_ZONES:
            prices.add(code)
        if code in ESTIMATE_ZONES:
            estimates.add(code)
        if code in ENERGINET:
            estimates.update(EUROPE_ESTIMATES)
    if unknown:
        raise ValueError(
            f"{ENV}: onbekende code(s): {', '.join(unknown)}. Toegestaan: groepen "
            f"{', '.join(GROUPS)}; zones {', '.join(ZONE_CODES)}.")
    return Stop(frozenset(prices), frozenset(estimates))


def from_env(environ=None) -> Stop:
    """The stop list of the environment variable [ENV] (ValueError when it
    holds an unknown code)."""
    environ = os.environ if environ is None else environ
    return parse(environ.get(ENV, ""))


def zone_of(rel: str) -> tuple[str, str] | None:
    """("prijs", zone) for prijs/v1/<ZONE>/<day>.json, ("schatting", zone)
    for prijs/v1/schatting/<ZONE>/<day>.json, else None."""
    parts = rel.replace(os.sep, "/").split("/")
    if len(parts) == 5 and parts[:3] == ["prijs", "v1", "schatting"]:
        return "schatting", parts[3]
    if len(parts) == 4 and parts[:2] == ["prijs", "v1"] and parts[2] not in ("net", "schatting"):
        return "prijs", parts[2]
    return None


def stopped(rel: str, stop: Stop) -> bool:
    """Whether the file [rel] (relative to the output folder) belongs to a
    stopped zone."""
    z = zone_of(rel)
    if z is None:
        return False
    kind, zone = z
    return zone in (stop.prijzen if kind == "prijs" else stop.schattingen)


def drop(written: list[str], out_dir: str, stop: Stop) -> list[str]:
    """Removes the files of stopped zones that a writer put in [out_dir];
    returns the paths that stay."""
    keep = []
    for rel in written:
        if stopped(rel, stop):
            try:
                os.remove(os.path.join(out_dir, rel))
            except FileNotFoundError:
                pass
            print(f"Gestopt ({ENV}), niet gepubliceerd: {rel}", file=sys.stderr)
        else:
            keep.append(rel)
    return keep


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--lijst", help=f"the list itself instead of ${ENV}")
    ap.add_argument("wat", choices=("check", "prijzen", "schattingen"))
    a = ap.parse_args(argv)
    try:
        stop = parse(a.lijst) if a.lijst is not None else from_env()
    except ValueError as e:
        print(f"::error::{e}", file=sys.stderr)
        return 2
    if a.wat == "prijzen":
        print(" ".join(sorted(stop.prijzen)))
    elif a.wat == "schattingen":
        print(" ".join(sorted(stop.schattingen)))
    else:
        print(f"Prijzen gestopt: {' '.join(sorted(stop.prijzen)) or '-'}")
        print(f"Schattingen gestopt: {' '.join(sorted(stop.schattingen)) or '-'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
