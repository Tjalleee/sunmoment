#!/usr/bin/env python3
"""Dutch day-ahead prices (bidding zone NL) for SunMoment's "dynamic
contract" option, in the same file format as app/tool/prijzen.py:

    <out>/prijs/v1/NL/<YYYY-MM-DD>.json

BUILT AHEAD, NOT IN USE. No source has given a written licence for the
Dutch day-ahead prices yet (EPEX, Nord Pool, EnergyZero, SMARD and
ENTSO-E were asked; internal notes, internal notes,
internal notes §3). So this script refuses to run
unless the environment variable NL_PRICES_LICENSED is "1" AND [SOURCE]
and [LICENCE] below name the licensed source. It is in no workflow; the
app reads these files only with kNlPrices on (app/lib/config.dart, off).
What to do when a licence comes: internal notes, item 14.

The fetch step is one function, [fetch]: it returns the prices per
resolution (minutes) by the UTC start of each step. Plug the licensed
source in there; the rest (whole days, DST, the file) stays.

[fetch] now reads the ENTSO-E Transparency Platform RESTful API (the
owner's account has API access since 7-12-2026), day-ahead prices,
article 12.1.d of Regulation 543/2013:

    GET https://web-api.tp.entsoe.eu/api?securityToken=<token>
        &documentType=A44&in_Domain=10YNL----------L
        &out_Domain=10YNL----------L
        &periodStart=YYYYMMDDHHMM&periodEnd=YYYYMMDDHHMM   (UTC)

The answer is a Publication_MarketDocument (XML): TimeSeries, each with
Periods (timeInterval start/end in UTC, resolution PT15M or PT60M) and
Points (position from 1, price.amount in EUR per MWh). With curveType A03
a Point is left out when the price equals the one before: it is filled
forward up to the Period's end. No data gives an
Acknowledgement_MarketDocument instead. ENTSO-E's terms put day-ahead
prices NOT under its free re-use licence (CC BY 4.0 covers only its list,
and 12.1.d is not on it): API access is not a licence.

The token comes from the environment variable ENTSOE_TOKEN; it is never
printed or written.

Only the Python standard library is used. Usage:

    NL_PRICES_LICENSED=1 ENTSOE_TOKEN=... python -I app/tool/prijzen_nl.py --out DIR
    NL_PRICES_LICENSED=1 python -I app/tool/prijzen_nl.py --out DIR --input a44.xml
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import math
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from zoneinfo import ZoneInfo

ZONE = "NL"
EIC = "10YNL----------L"
API = "https://web-api.tp.entsoe.eu/api"
TOKEN_ENV = "ENTSOE_TOKEN"
LICENSED_ENV = "NL_PRICES_LICENSED"

# The market day runs from midnight Central European time (CET/CEST).
AMS = ZoneInfo("Europe/Amsterdam")
UTC = dt.timezone.utc

# The name and licence of the licensed source, written into each file
# ("src", "lic"). Set both when the written licence arrives, together with
# kNlPriceSource in app/lib/data/day_prices.dart (the app's "Bron: …").
SOURCE_PENDING = "[NL-BRON NOG NIET BEKEND]"
SOURCE = SOURCE_PENDING
LICENCE = ""

# Resolutions the app reads (DayPrices.parse: 15, 30 or 60), finest first.
STEPS = (15, 30, 60)

# The app refuses above 100000 EUR/MWh too: a broken file, not a price.
MAX_PLAUSIBLE = 100000.0

AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


class NotLicensed(RuntimeError):
    """The script may not run: no written licence (see [refusal])."""


def refusal(env: dict[str, str] | None = None) -> str | None:
    """Why this script may not run now, or None when it may."""
    env = os.environ if env is None else env
    if env.get(LICENSED_ENV) != "1":
        return (f"Geweigerd: er is nog geen schriftelijke licentie voor de "
                f"Nederlandse day-ahead-prijzen (internal notes). Zet "
                f"{LICENSED_ENV}=1 pas als die er is (internal notes, punt 14).")
    if SOURCE == SOURCE_PENDING or not SOURCE.strip() or not LICENCE.strip():
        return ("Geweigerd: SOURCE en LICENCE in app/tool/prijzen_nl.py noemen "
                "de gelicentieerde bron nog niet (en kNlPriceSource in "
                "app/lib/data/day_prices.dart).")
    return None


# -- Parsing (ENTSO-E A44) ---------------------------------------------------

def _local(tag: str) -> str:
    """The tag without its XML namespace."""
    return tag.rsplit("}", 1)[-1]


def _child(el: ET.Element, name: str) -> ET.Element | None:
    for c in el:
        if _local(c.tag) == name:
            return c
    return None


def _text(el: ET.Element | None, *path: str) -> str | None:
    for name in path:
        if el is None:
            return None
        el = _child(el, name)
    return el.text.strip() if el is not None and el.text else None


def _utc(s: str) -> dt.datetime:
    """'2026-12-20T23:00Z' (ENTSO-E writes UTC with Z) as an aware time."""
    s = s.strip()
    if s.endswith("Z"):
        s = s[:-1] + "+00:00"
    t = dt.datetime.fromisoformat(s)
    return t.replace(tzinfo=UTC) if t.tzinfo is None else t.astimezone(UTC)


_DURATION = re.compile(r"^PT(?:(\d+)H)?(?:(\d+)M)?$")


def minutes_of(resolution: str) -> int | None:
    """'PT15M' -> 15, 'PT60M' or 'PT1H' -> 60; None for anything else."""
    m = _DURATION.match(resolution.strip())
    if not m or not (m.group(1) or m.group(2)):
        return None
    return int(m.group(1) or 0) * 60 + int(m.group(2) or 0)


def _price(v: str | None) -> float | None:
    try:
        p = float(v)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return None
    if not math.isfinite(p) or abs(p) > MAX_PLAUSIBLE:
        return None
    return p


def parse_a44(xml_text: str) -> dict[int, dict[dt.datetime, float]]:
    """Per resolution (minutes), the price of each step by its UTC start,
    from an ENTSO-E A44 answer. An Acknowledgement (no data) gives {}.
    Series for another zone, in another currency or unit, or not the
    day-ahead auction are left out. A step that two series give with
    different prices is dropped (its day is then incomplete)."""
    root = ET.fromstring(xml_text)
    if _local(root.tag) != "Publication_MarketDocument":
        return {}
    out: dict[int, dict[dt.datetime, float]] = {}
    clash: set[tuple[int, dt.datetime]] = set()
    for ts in root:
        if _local(ts.tag) != "TimeSeries":
            continue
        zone = _text(ts, "in_Domain.mRID")
        if zone not in (None, EIC):
            continue
        if _text(ts, "contract_MarketAgreement.type") not in (None, "A01"):
            continue
        if _text(ts, "currency_Unit.name") not in (None, "EUR"):
            continue
        if _text(ts, "price_Measure_Unit.name") not in (None, "MWH"):
            continue
        fill = _text(ts, "curveType") == "A03"
        for period in ts:
            if _local(period.tag) != "Period":
                continue
            try:
                start = _utc(_text(period, "timeInterval", "start") or "")
                end = _utc(_text(period, "timeInterval", "end") or "")
            except ValueError:
                continue
            step = minutes_of(_text(period, "resolution") or "")
            if step not in STEPS or end <= start:
                continue
            slots = int((end - start).total_seconds() // (step * 60))
            given: dict[int, float | None] = {}
            for pt in period:
                if _local(pt.tag) != "Point":
                    continue
                try:
                    pos = int(_text(pt, "position") or "")
                except ValueError:
                    continue
                if 1 <= pos <= slots:
                    # A price that is not a number: the step stays missing
                    # (and is not filled forward from the one before).
                    given[pos] = _price(_text(pt, "price.amount"))
            last: float | None = None
            for pos in range(1, slots + 1):
                if pos in given:
                    last = given[pos]
                elif not fill:
                    continue
                if last is None:
                    continue
                t = start + dt.timedelta(minutes=step * (pos - 1))
                have = out.setdefault(step, {})
                if t in have and have[t] != last:
                    clash.add((step, t))
                have[t] = last
    for step, t in clash:
        out[step].pop(t, None)
    return out


# -- Whole days and files ----------------------------------------------------

def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=AMS).astimezone(UTC)


def steps_in(day: dt.date, step: int) -> int:
    """How many steps the delivery day has: with 15 minutes 92, 96 or 100
    (the nights summer time starts and ends)."""
    a = day_start_utc(day)
    b = day_start_utc(day + dt.timedelta(days=1))
    return int((b - a).total_seconds() // (step * 60))


def day_file(day: dt.date, prices: dict[int, dict[dt.datetime, float]],
             made: dt.datetime) -> dict | None:
    """The file of one delivery day at the finest resolution that covers
    the whole day, or None when none does (then the app shows no price
    advice rather than a wrong one)."""
    start = day_start_utc(day)
    for step in STEPS:
        by_start = prices.get(step, {})
        n = steps_in(day, step)
        row = [by_start.get(start + dt.timedelta(minutes=step * i)) for i in range(n)]
        if n and all(p is not None for p in row):
            return {
                "v": 1,
                "zone": ZONE,
                "day": day.isoformat(),
                "start": start.strftime("%Y-%m-%dT%H:%M:%SZ"),
                "step": step,
                "unit": "EUR/MWh",
                "p": [round(p, 2) for p in row],  # type: ignore[arg-type]
                "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
                "src": SOURCE,
                "lic": LICENCE,
            }
    return None


def build(prices: dict[int, dict[dt.datetime, float]], days: list[dt.date],
          made: dt.datetime) -> dict[str, dict]:
    """The complete files of [days], by path below the output folder."""
    out = {}
    for day in days:
        f = day_file(day, prices, made)
        if f is None:
            print(f"Onvolledig, overgeslagen: {ZONE} {day}", file=sys.stderr)
            continue
        out[f"prijs/v1/{ZONE}/{day.isoformat()}.json"] = f
    return out


def write(files: dict[str, dict], out_dir: str) -> list[str]:
    written = []
    for rel, f in sorted(files.items()):
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), allow_nan=False)
        written.append(rel)
    return written


# -- The fetch step (the one place for the licensed source) ------------------

def _get(url: str, timeout: int = 60, tries: int = 3, wait: float = 20.0) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": AGENT})
    for k in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as res:
                return res.read().decode("utf-8")
        except urllib.error.HTTPError as e:
            # No data: ENTSO-E answers 400 with an Acknowledgement.
            body = e.read().decode("utf-8", errors="replace")
            if "Acknowledgement_MarketDocument" in body:
                return body
            if k == tries - 1:
                # Never the URL: it holds the token.
                raise RuntimeError(f"ENTSO-E gaf HTTP {e.code}") from None
        except Exception as e:  # noqa: BLE001 - any error: wait and ask again
            if k == tries - 1:
                raise RuntimeError(f"ENTSO-E niet bereikbaar: {type(e).__name__}") from None
        time.sleep(wait * (k + 1))
    raise AssertionError("unreachable")


def entsoe_url(first_day: dt.date, days: int, token: str) -> str:
    stamp = "%Y%m%d%H%M"
    return API + "?" + urllib.parse.urlencode({
        "securityToken": token,
        "documentType": "A44",
        "in_Domain": EIC,
        "out_Domain": EIC,
        "periodStart": day_start_utc(first_day).strftime(stamp),
        "periodEnd": day_start_utc(first_day + dt.timedelta(days=days)).strftime(stamp),
    })


def fetch(first_day: dt.date, days: int = 2) -> dict[int, dict[dt.datetime, float]]:
    """THE FETCH STEP: the prices of [first_day] and the [days]-1 days
    after it, per resolution (minutes) by the UTC start of each step.
    Replace the body with the licensed source; now ENTSO-E (A44)."""
    token = os.environ.get(TOKEN_ENV, "").strip()
    if not token:
        raise RuntimeError(f"Geen {TOKEN_ENV} in de omgeving.")
    return parse_a44(_get(entsoe_url(first_day, days, token)))


def run(out_dir: str, made: dt.datetime, input_file: str | None = None) -> list[str]:
    """Fetches (or reads a saved A44 answer), builds and writes the files
    of today and tomorrow; returns their paths relative to [out_dir].
    Raises [NotLicensed] while the licence is not there."""
    why = refusal()
    if why:
        raise NotLicensed(why)
    today = made.astimezone(AMS).date()
    days = [today, today + dt.timedelta(days=1)]
    if input_file:
        with open(input_file, encoding="utf-8") as fh:
            prices = parse_a44(fh.read())
    else:
        prices = fetch(today, len(days))
    return write(build(prices, days, made), out_dir)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--input", help="a saved ENTSO-E A44 answer instead of the network")
    ap.add_argument("--now", help="UTC time 'YYYY-MM-DDTHH:MM' instead of now (with --input)")
    args = ap.parse_args(argv)
    made = (dt.datetime.fromisoformat(args.now).replace(tzinfo=UTC) if args.now
            else dt.datetime.now(UTC).replace(microsecond=0))
    try:
        written = run(args.out, made, args.input)
    except NotLicensed as e:
        print(e, file=sys.stderr)
        return 2
    for rel in written:
        print(rel)
    if not written:
        print("Geen volledige dag voor NL.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
