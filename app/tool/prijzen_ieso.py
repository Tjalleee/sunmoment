#!/usr/bin/env python3
"""Ontario's day-ahead prices (IESO, Ontario Zonal Price) for SunMoment's
"dynamic contract" option, in the same file format as app/tool/prijzen.py:

    <out>/prijs/v1/ON/<YYYY-MM-DD>.json

Behind the app switch kIesoPrices (off: a product decision). The price
workflow (.github/workflows/prijzen.yml) already runs it every day through
prijzen.py --markt ieso, so the files are there; the app reads them only
with the switch on (internal notes, row IESO).

Source: IESO public reports (read 22-12-2026),
https://reports-public.ieso.ca/public/DAHourlyOntarioZonalPrice/ : one XML
per delivery day, PUB_DAHourlyOntarioZonalPrice_<YYYYMMDD>.xml (the newest
version; older versions carry _v1, _v2 ...). Since Market Renewal (1 May
2025) the HOEP is gone; the day-ahead market sets one price for Ontario's
loads, the Ontario Zonal Price, in Canadian dollars per MWh, per hour.
DocBody holds DeliveryDate and 24 HourlyPriceComponents, each with
PricingHour (1..24, the hour ENDING then) and ZonalPrice. The day-ahead
result for tomorrow is published at about 13:30 the day before.

IESO counts the market day on Eastern Standard Time all year (UTC-5, no
daylight saving; checked: the report of 1 November 2026, when the clocks
went back, has 24 hours, not 25). So a file's day starts at 05:00 UTC, and
in summer at 01:00 on Ontario's clock; the app cuts the town's own day
from two files, as for Australia's NEM.

Licence (written answer of IESO Customer Relations, 7-12-2026,
internal notes): "The public data is available to be used without
limitation, since it is public." A follow-up about the Ontario Zonal Price
in particular was sent on 22-12-2026; the answer is still pending. The app
shows "Bron: IESO" (S.bron) where it uses these prices.

Copyright notice: the IESO Terms of Use (https://www.ieso.ca/Terms-of-Use,
read 23-12-2026) license use and reproduction "provided that the following
is included on all reproductions": the notice in [COPYRIGHT]. Every file
carries it in the field "copyright" (the app ignores unknown fields).

Only the Python standard library is used.
"""

from __future__ import annotations

import datetime as dt
import json
import math
import os
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET

BASE = "https://reports-public.ieso.ca/public/DAHourlyOntarioZonalPrice/"
NS = "{http://www.ieso.ca/schema}"

ZONE = "ON"
EST = dt.timezone(dt.timedelta(hours=-5))
UTC = dt.timezone.utc
STEP_MIN = 60
HOURS = 24

SOURCE = "IESO (reports-public.ieso.ca)"
# Word for word from the IESO Terms of Use, https://www.ieso.ca/Terms-of-Use
# (same text in prijsschatting/licentie.py, IESO_COPYRIGHT).
COPYRIGHT = ("Copyright © 2004-2026 Independent Electricity System Operator, all rights "
             "reserved. This information is subject to the Terms of Use set out in the "
             "IESO's website (www.ieso.ca)")
# Review of the legal review 23-12-2026 (E2), word for word: the IESO's
# notice first in "lic".
LICENCE = (COPYRIGHT + ". Used with IESO's written answer of 7-12-2026; ranked per day by "
           "SunMoment")

# Far beyond Ontario's price limits (its maximum is about 2000 CAD/MWh).
MAX_PLAUSIBLE = 100000.0

AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


def url_for(day: dt.date) -> str:
    return f"{BASE}PUB_DAHourlyOntarioZonalPrice_{day:%Y%m%d}.xml"


def parse(xml: str) -> tuple[dt.date, dict[int, float]]:
    """The delivery day and the price per pricing hour (1..24)."""
    root = ET.fromstring(xml)
    body = root.find(f"{NS}DocBody")
    if body is None:
        raise ValueError("geen DocBody")
    day = dt.date.fromisoformat((body.findtext(f"{NS}DeliveryDate") or "").strip())
    prices: dict[int, float] = {}
    for h in body.findall(f"{NS}HourlyPriceComponents"):
        try:
            hour = int(h.findtext(f"{NS}PricingHour") or "")
            p = float(h.findtext(f"{NS}ZonalPrice") or "")
        except ValueError:
            continue
        if 1 <= hour <= HOURS and math.isfinite(p) and abs(p) <= MAX_PLAUSIBLE:
            prices[hour] = p
    return day, prices


def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=EST).astimezone(UTC)


def day_file(day: dt.date, prices: dict[int, float], made: dt.datetime) -> dict | None:
    """The file of one day, or None when an hour is missing."""
    if any(h not in prices for h in range(1, HOURS + 1)):
        return None
    return {
        "v": 1,
        "zone": ZONE,
        "day": day.isoformat(),
        "start": day_start_utc(day).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "step": STEP_MIN,
        "unit": "CAD/MWh",
        "p": [round(prices[h], 2) for h in range(1, HOURS + 1)],
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": SOURCE,
        "lic": LICENCE,
        "copyright": COPYRIGHT,
    }


def build(xmls: dict[dt.date, str], made: dt.datetime) -> dict[str, dict]:
    """The complete files, by path below the output folder. A report that
    is about another day than asked is left out."""
    out = {}
    for asked, xml in sorted(xmls.items()):
        try:
            day, prices = parse(xml)
        except (ET.ParseError, ValueError) as e:
            # One unreadable report (cut off, or an error page) never
            # takes the other day with it.
            print(f"::warning::IESO: rapport van {asked} niet te lezen: {e}", file=sys.stderr)
            continue
        if day != asked:
            continue
        f = day_file(day, prices, made)
        if f is not None:
            out[f"prijs/v1/{ZONE}/{day.isoformat()}.json"] = f
    return out


def wanted_days(now: dt.datetime) -> list[dt.date]:
    today = now.astimezone(EST).date()
    return [today, today + dt.timedelta(days=1)]


# -- Network ---------------------------------------------------------------

def _get(url: str, timeout: int = 60, tries: int = 3, wait: float = 10.0) -> bytes | None:
    """The body, or None for 404 (tomorrow not published yet)."""
    req = urllib.request.Request(url, headers={"User-Agent": AGENT})
    for k in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as res:
                return res.read()
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            if k == tries - 1:
                raise
        except Exception:  # noqa: BLE001 - any error: wait and ask again
            if k == tries - 1:
                raise
        time.sleep(wait * (k + 1))
    raise AssertionError("unreachable")


def fetch(days: list[dt.date]) -> dict[dt.date, str]:
    out = {}
    last = None
    for d in days:
        try:
            raw = _get(url_for(d))
            if raw:
                out[d] = raw.decode("utf-8")
        except Exception as e:  # noqa: BLE001 - logged, the other day goes on
            last = e
            print(f"::warning::IESO: rapport van {d} niet opgehaald: "
                  f"{type(e).__name__}: {e}", file=sys.stderr)
    if not out and last is not None:
        raise last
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


def run(out_dir: str, made: dt.datetime, input_files: list[str] | None = None,
        now: dt.datetime | None = None) -> list[str]:
    """Fetches today's and tomorrow's reports (EST days), or reads the
    given XML files, and writes the complete days; returns their paths."""
    now = now or made
    if input_files:
        xmls = {}
        for p in input_files:
            with open(p, encoding="utf-8") as fh:
                text = fh.read()
            xmls[parse(text)[0]] = text
    else:
        xmls = fetch(wanted_days(now))
    return write(build(xmls, made), out_dir)


def main(argv=None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--input", nargs="*", default=[], help="report XMLs instead of the network")
    a = ap.parse_args(argv)
    made = dt.datetime.now(UTC).replace(microsecond=0)
    for rel in run(a.out, made, a.input or None):
        print(rel)
    return 0


if __name__ == "__main__":
    sys.exit(main())
