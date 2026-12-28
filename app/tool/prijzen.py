#!/usr/bin/env python3
"""Day-ahead prices for SunMoment's "dynamic contract" option.

Fetches the day-ahead prices of today and tomorrow from Energi Data Service
(Energinet, Denmark), dataset DayAheadPrices, and writes one small JSON file
per bidding zone per delivery day:

    <out>/prijs/v1/<ZONE>/<YYYY-MM-DD>.json

The workflow .github/workflows/prijzen.yml uploads them to Bunny Storage,
next to the weather files. The phones only ever talk to Bunny: no phone
asks Energi Data Service, and no location is sent anywhere (the file is
the same for everyone in a zone).

Source and licence (checked 01-11-2026):
- Dataset: https://api.energidataservice.dk/meta/dataset/DayAheadPrices
  (15-minute resolution since 2025-10-01; zones DK1, DK2, DE, NO2, SE3, SE4;
  prices in EUR per MWh; "Making a request every five minutes or so between
  13:00 and 14:00 CET is sufficient").
- Licence: CC BY 4.0, also commercially. Credit line:
  "Source: Energinet (www.energidataservice.dk)".
  https://www.energidataservice.dk/terms-and-conditions
- API guide: the API is "not meant as the source for all units for vendor
  applications"; a vendor must download the data and be the source itself.
  https://www.energidataservice.dk/guides/api-guides
  That is what this mirror does.

Denmark's grid tariff per grid company (since 3-11-2026): the same run
also mirrors the household tariff ("Nettarif C") of each grid company from
the dataset DatahubPricelist (same source, same licence), one file per
company and an index:

    <out>/prijs/v1/net/index.json         (name and id of each company)
    <out>/prijs/v1/net/<GLN>.json         (24 prices per day, DKK per kWh)

https://api.energidataservice.dk/meta/dataset/DatahubPricelist : "Price1
indicates the first hour of the day (00.00-01.00) local Danish time. If the
price is a flat rate price, only price 1 is used." Updated daily "before
9 am". A grid company cannot be told from a town in this dataset: the user
picks it from the list. A failure here never stops the prices above.

The price zone of each grid company (since 6-11-2026): the dataset
ConsumptionGridAreaHour (same source, same licence) gives per grid area
its company name ("GridCompanyName", several names joined by ", ") and its
PriceArea (DK1 or DK2). The index then has "zones" per company, matched on
the name without the area's number. The app warns when the town and the
grid company lie in different zones, and uses the grid company's zone.
https://api.energidataservice.dk/meta/dataset/ConsumptionGridAreaHour

Australia (since 6-12-2026): the same run also writes the NEM regions
NSW1, QLD1, VIC1, SA1 and TAS1 from AEMO NEMWEB (prijzen_nem.py), in AUD
per MWh per half hour, credited "Bron: AEMO" in the app.

New Zealand, Japan and Ontario (built 22-12-2026): only with
--markt nz, jepx and/or ieso the same run also writes the files of
prijzen_nz.py (EMI, NZNI and NZSI), prijzen_jepx.py (JEPX, JP1..JP9; also
needs JEPX_MIRROR_OK=1) and prijzen_ieso.py (IESO, ON). Without --markt
nothing changes. Adding it to the workflow is a product decision
(internal notes); the app switches are kNzPrices, kJepxPrices and
kIesoPrices.

Poland (built 27-12-2026, OFF): --markt pl writes the file of prijzen_pl.py
(PSE, zone PL), only with PSE_REUSE_OK=1; the app switch is kPlPrices.

The stop list (since 23-12-2026, prijzen_stop.py): zones named in the
environment variable PRIJZEN_STOP (the repository variable of the same
name, set by the workflow) get no file at all; when every Energinet zone
is stopped, Energi Data Service is not even asked. The workflow also
removes such files itself and deletes the ones already on Bunny.

Only the Python standard library is used. Usage:

    python -I app/tool/prijzen.py --out DIR            # live
    python -I app/tool/prijzen.py --out DIR --input sample.json \
        --grid-input grid.json
"""

from __future__ import annotations

import argparse
import contextlib
import datetime as dt
import json
import math
import os
import re
import shutil
import signal
import sys
import threading
import time
import urllib.parse
import urllib.request
from zoneinfo import ZoneInfo

API = "https://api.energidataservice.dk/dataset/DayAheadPrices"
ZONES = ("DK1", "DK2", "DE", "NO2", "SE3", "SE4")

# The delivery day of the day-ahead market, and the time the API's start
# and end parameters use ("The date and time refer to the Danish timezone",
# API guide). All six zones keep this clock (CET/CEST).
DK = ZoneInfo("Europe/Copenhagen")
UTC = dt.timezone.utc
STEP_MIN = 15

SOURCE = "Energinet (www.energidataservice.dk)"
# Review of the legal review 23-12-2026 (internal notes-
# review-2026-12.md, E3), word for word: the licence link and that the data
# is modified (CC BY 4.0 section 3(a)(1)(B) and (C)); also the grid tariffs.
LICENCE = ("CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); bewerkt: per dag in één "
           "bestand gezet door SunMoment")
# An honest User-Agent: the app and its website (no e-mail address).
AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


def _get_json(req: urllib.request.Request, timeout: int, tries: int = 3,
              wait: float = 20.0) -> dict:
    """The JSON answer of [req], asked up to [tries] times (cycle 3
    pipeline review: GitHub starts this workflow hours late and in practice
    once a day, so one passing network error used to mean no prices of
    tomorrow until the next evening)."""
    for k in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as res:
                return json.load(res)
        except Exception:  # noqa: BLE001 - any error: wait and ask again
            if k == tries - 1:
                raise
            time.sleep(wait * (k + 1))
    raise AssertionError("unreachable")


def fetch(first_day: dt.date, days: int = 2, timeout: int = 60) -> dict:
    """The raw API answer for [first_day] and the [days]-1 days after it."""
    end = first_day + dt.timedelta(days=days)
    query = urllib.parse.urlencode(
        {
            "start": first_day.isoformat(),
            "end": end.isoformat(),
            "filter": json.dumps({"PriceArea": list(ZONES)}, separators=(",", ":")),
            "sort": "TimeUTC asc",
            # 6 zones x 2 days x at most 100 quarters = 1200.
            "limit": "5000",
        }
    )
    req = urllib.request.Request(
        f"{API}?{query}", headers={"User-Agent": AGENT}
    )
    return _get_json(req, timeout)


def quarters_in(day: dt.date) -> int:
    """How many quarter hours the delivery day has: 92, 96 or 100 (DST)."""
    a = dt.datetime(day.year, day.month, day.day, tzinfo=DK)
    nxt = day + dt.timedelta(days=1)
    b = dt.datetime(nxt.year, nxt.month, nxt.day, tzinfo=DK)
    return int((b.astimezone(UTC) - a.astimezone(UTC)).total_seconds() // (STEP_MIN * 60))


def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=DK).astimezone(UTC)


def _utc(s: str) -> dt.datetime:
    # The API gives "2026-11-02T00:00:00" without a zone: TimeUTC is UTC.
    # Cycle 3, group T (angle 194): should the API ever add a zone, it is
    # honoured ("+01:00" is Danish winter time, not UTC), never dropped.
    t = dt.datetime.fromisoformat(s)
    return t.replace(tzinfo=UTC) if t.tzinfo is None else t.astimezone(UTC)


def api_changed(answer) -> str | None:
    """Why [answer] looks like a changed API (cycle 3, group T, angle 194),
    or None. No records at all is no sign (the auction can be late); records
    of which not one has a zone, a time and a price under the names we read
    are. The run fails anyway (too few files); this line in the log says
    where to look: the dataset's page, not Bunny or the network."""
    if not isinstance(answer, dict) or not isinstance(answer.get("records"), list):
        keys = ", ".join(sorted(answer)) if isinstance(answer, dict) else type(answer).__name__
        return f"Het antwoord heeft geen 'records' meer (wel: {keys})."
    records = [r for r in answer["records"] if isinstance(r, dict)]
    if not records:
        return None
    if any(r.get("PriceArea") in ZONES and isinstance(r.get("DayAheadPriceEUR"), (int, float))
           and "TimeUTC" in r for r in records):
        return None
    seen = ", ".join(sorted(set().union(*(r.keys() for r in records[:20]))))
    return (f"{len(records)} records, maar geen met PriceArea, TimeUTC en "
            f"DayAheadPriceEUR (velden nu: {seen}).")


def split(answer: dict) -> dict[tuple[str, dt.date], list[tuple[dt.datetime, float]]]:
    """The records per (zone, delivery day), sorted by time. Unknown zones
    and records without a price are left out."""
    out: dict[tuple[str, dt.date], list[tuple[dt.datetime, float]]] = {}
    for r in answer.get("records", []):
        zone = r.get("PriceArea")
        price = r.get("DayAheadPriceEUR")
        # Not a price: missing, true/false, or NaN/Infinity (Python's json
        # reads those; the file would then not be JSON for the app).
        if (zone not in ZONES or isinstance(price, bool)
                or not isinstance(price, (int, float)) or not math.isfinite(price)):
            continue
        # A record without a readable time is left out (its day is then
        # incomplete and skipped), never the whole run.
        try:
            t = _utc(str(r["TimeUTC"]))
        except (KeyError, ValueError):
            continue
        day = t.astimezone(DK).date()
        out.setdefault((zone, day), []).append((t, float(price)))
    for v in out.values():
        v.sort(key=lambda x: x[0])
    return out


def day_file(zone: str, day: dt.date, rows: list[tuple[dt.datetime, float]],
             made: dt.datetime) -> dict | None:
    """The file for one zone and day, or None when the day is not complete
    (a missing or doubled quarter): the app then shows no price advice
    rather than a wrong one."""
    n = quarters_in(day)
    start = day_start_utc(day)
    if len(rows) != n:
        return None
    for i, (t, _) in enumerate(rows):
        if t != start + dt.timedelta(minutes=STEP_MIN * i):
            return None
    return {
        "v": 1,
        "zone": zone,
        "day": day.isoformat(),
        "start": start.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "step": STEP_MIN,
        "unit": "EUR/MWh",
        # Rounded to the cent per MWh, as the source gives them.
        "p": [round(p, 2) for _, p in rows],
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": SOURCE,
        "lic": LICENCE,
    }


def write_files(answer: dict, out_dir: str, made: dt.datetime,
                skip=frozenset()) -> list[str]:
    """Writes every complete zone-day of [answer], except the zones in
    [skip] (stopped, prijzen_stop.py); returns the paths relative to
    [out_dir], sorted."""
    written = []
    for (zone, day), rows in sorted(split(answer).items()):
        if zone in skip:
            continue
        f = day_file(zone, day, rows, made)
        if f is None:
            print(f"Onvolledig, overgeslagen: {zone} {day} ({len(rows)} kwartieren)",
                  file=sys.stderr)
            continue
        rel = f"prijs/v1/{zone}/{day.isoformat()}.json"
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), allow_nan=False)
        written.append(rel)
    return written


GRID_API = "https://api.energidataservice.dk/dataset/DatahubPricelist"

# How far ahead the files reach (a tariff of next month is often known).
GRID_DAYS = 60

# The household tariff (C customers, low voltage): the notes the grid
# companies use for it, compared trimmed and in lower case (DatahubPricelist
# on 03-11-2026). Hurup Elværk Net names it by consumption: up to 100,000
# kWh a year, which is every household.
HOUSEHOLD_NOTES = {
    "nettarif c",
    "nettarif c time",
    "c-kunde nettarif",
    "c-kunder nettarif",
    "nettarif c - tidsdifferentieret",
    "nettarif fra 0-100000 kwh",
}

# A discount on that tariff for every customer (Konstant Net: "Rabat
# Nettarif C"), added to it. Not the ones for own production, local
# collectives or feed-in.
_NOT_HOUSEHOLD = ("indfødning", "indfodning", "lokal", "produktion", "egenproducent")


def _norm(note) -> str:
    return " ".join(str(note or "").split()).lower()


def is_household(note) -> bool:
    return _norm(note) in HOUSEHOLD_NOTES


def is_household_discount(note) -> bool:
    n = _norm(note)
    return (n.startswith("rabat") and "nettarif c" in n
            and not any(w in n for w in _NOT_HOUSEHOLD))


def fetch_grid(today: dt.date, timeout: int = 120) -> dict:
    """All tariffs (charge type D03) valid from about a year ago until
    [GRID_DAYS] ahead: a tariff of a whole year starts on 1 January."""
    query = urllib.parse.urlencode(
        {
            "start": (today - dt.timedelta(days=400)).isoformat(),
            "end": (today + dt.timedelta(days=GRID_DAYS + 1)).isoformat(),
            "filter": json.dumps({"ChargeType": ["D03"]}, separators=(",", ":")),
            "limit": "0",
        }
    )
    req = urllib.request.Request(
        f"{GRID_API}?{query}", headers={"User-Agent": AGENT}
    )
    return _get_json(req, timeout)


def _hours(r: dict) -> list[float] | None:
    """The 24 hourly prices of a record (a flat price only has Price1)."""
    def num(v) -> bool:
        return (isinstance(v, (int, float)) and not isinstance(v, bool)
                and math.isfinite(v))

    first = r.get("Price1")
    if not num(first):
        return None
    rest = [r.get(f"Price{i}") for i in range(2, 25)]
    # A flat price: only Price1. Group AO (round 7): a tariff per hour
    # with one hour missing or broken is no flat price: that hour took
    # Price1 (the night's low price) without a word, and the app would
    # have counted a dear evening hour as cheap. Such a record is left
    # out (the day then has no grid tariff, or the other record decides).
    if all(v is None for v in rest):
        return [float(first)] * 24
    if not all(num(v) for v in rest):
        return None
    return [float(first)] + [float(v) for v in rest]


def _valid_on(r: dict, day: str) -> bool:
    # ValidFrom and ValidTo are Danish local times; a tariff starts at
    # midnight. A missing ValidTo: until further notice.
    start = str(r.get("ValidFrom") or "")[:10]
    end = str(r.get("ValidTo") or "")[:10]
    return bool(start) and start <= day and (not end or day < end)


def _latest(records: list[dict]) -> dict[str, dict]:
    """Per charge code, the record that started last."""
    by_code: dict[str, dict] = {}
    for r in records:
        code = str(r.get("ChargeTypeCode"))
        if code not in by_code or str(r.get("ValidFrom")) > str(by_code[code].get("ValidFrom")):
            by_code[code] = r
    return by_code


def household_day(records: list[dict], day: str) -> list[float] | None:
    """The household tariff of one company on [day] (DKK per kWh, without
    VAT), or None: no tariff, or two that differ (then the app cannot know
    which one the user pays and says nothing rather than something wrong)."""
    valid = [r for r in records if _valid_on(r, day)]
    base = [p for r in _latest([r for r in valid if is_household(r.get("Note"))]).values()
            if (p := _hours(r)) is not None]
    if not base:
        return None
    first = [round(v, 4) for v in base[0]]
    if any([round(v, 4) for v in p] != first for p in base[1:]):
        return None
    total = list(base[0])
    for r in _latest([r for r in valid if is_household_discount(r.get("Note"))]).values():
        p = _hours(r)
        if p is not None:
            total = [a + b for a, b in zip(total, p)]
    return [round(v, 4) for v in total]


def company_periods(records: list[dict], today: dt.date, days: int = GRID_DAYS) -> list[dict]:
    """The days from [today] on, merged into periods of equal prices:
    [{"from": "2026-11-03", "to": "2026-11-07", "p": [24 prices]}], "to"
    not included. Stops at the first day without a tariff."""
    out: list[dict] = []
    for i in range(days):
        d = (today + dt.timedelta(days=i)).isoformat()
        p = household_day(records, d)
        if p is None:
            break
        nxt = (today + dt.timedelta(days=i + 1)).isoformat()
        if out and out[-1]["p"] == p and out[-1]["to"] == d:
            out[-1]["to"] = nxt
        else:
            out.append({"from": d, "to": nxt, "p": p})
    return out


def base_name(owner: str) -> str:
    """"N1 A/S - 131" -> "N1 A/S": the grid area's number is not on the
    bill's name of the company."""
    return re.sub(r"\s+-\s+\d+$", "", " ".join(owner.split()))


def grid_files(answer: dict, today: dt.date, made: dt.datetime,
               days: int = GRID_DAYS) -> dict[str, dict]:
    """The files to write, by path below prijs/v1/net/: one per company
    (GLN number) with a household tariff today, and index.json. Companies
    with one name (several grid areas) and the same prices in all periods
    (today and the known changes after it) are one entry in the index (the
    first GLN); with other prices, one entry each with the area's number."""
    by_gln: dict[str, list[dict]] = {}
    owner: dict[str, str] = {}
    for r in answer.get("records", []):
        gln, name = r.get("GLN_Number"), r.get("ChargeOwner")
        if r.get("ChargeType") != "D03" or not gln or not name:
            continue
        by_gln.setdefault(str(gln), []).append(r)
        owner.setdefault(str(gln), " ".join(str(name).split()))
    stamp = made.strftime("%Y-%m-%dT%H:%M:%SZ")
    files: dict[str, dict] = {}
    groups: dict[str, list[str]] = {}
    for gln in sorted(by_gln):
        periods = company_periods(by_gln[gln], today, days)
        if not periods:
            continue
        files[f"{gln}.json"] = {
            "v": 1,
            "id": gln,
            "name": owner[gln],
            "unit": "DKK/kWh",
            "vat": False,
            "periods": periods,
            "made": stamp,
            "src": SOURCE,
            "lic": LICENCE,
        }
        groups.setdefault(base_name(owner[gln]), []).append(gln)
    def same_periods(a: list[dict], b: list[dict]) -> bool:
        # All periods, not only today's: one area may change on 1 January
        # and another not (fixer 67).
        return len(a) == len(b) and all(
            x["from"] == y["from"] and x["to"] == y["to"]
            and max(abs(u - v) for u, v in zip(x["p"], y["p"])) <= 0.001
            for x, y in zip(a, b))

    entries = []
    for name, glns in groups.items():
        first = files[f"{glns[0]}.json"]["periods"]
        same = all(same_periods(files[f"{g}.json"]["periods"], first) for g in glns)
        if same:
            entries.append({"name": name, "id": glns[0]})
        else:
            entries.extend({"name": owner[g], "id": g} for g in glns)
    entries.sort(key=lambda e: (e["name"].casefold(), e["id"]))
    files["index.json"] = {"v": 1, "companies": entries, "made": stamp,
                           "src": SOURCE, "lic": LICENCE}
    return files


ZONE_API = "https://api.energidataservice.dk/dataset/ConsumptionGridAreaHour"


def fetch_zones(today: dt.date, timeout: int = 120) -> dict:
    """One day of grid areas with their company and price zone (a week
    ago: the newest days may not be in the dataset yet)."""
    day = today - dt.timedelta(days=7)
    query = urllib.parse.urlencode(
        {
            "start": day.isoformat(),
            "end": (day + dt.timedelta(days=1)).isoformat(),
            "columns": "PriceArea,GridArea,GridCompanyName",
            "limit": "0",
        }
    )
    req = urllib.request.Request(
        f"{ZONE_API}?{query}", headers={"User-Agent": AGENT}
    )
    return _get_json(req, timeout)


def _company_key(name: str) -> str:
    return base_name(name).casefold()


def company_zones(answer: dict) -> dict[str, list[str]]:
    """Per company name (without the area's number, in lower case) the
    price zones of its grid areas, e.g. {"radius elnet a/s": ["DK2"]}. A
    record may name several companies ("Elnet Midt A/S, Grindsted Elnet
    A/S"): each gets the zone."""
    out: dict[str, set[str]] = {}
    for r in answer.get("records", []):
        zone = r.get("PriceArea")
        names = r.get("GridCompanyName")
        if zone not in ("DK1", "DK2") or not isinstance(names, str):
            continue
        for name in re.split(r",\s+(?=[^,]*\b(?:A/S|A\.m\.b\.A|A M B A|Transformatorforening)\b)", names):
            if name.strip():
                out.setdefault(_company_key(name), set()).add(zone)
    return {k: sorted(v) for k, v in out.items()}


def add_zones(files: dict[str, dict], zones: dict[str, list[str]]) -> None:
    """Writes "zones" into the index entries whose company is known."""
    for c in files.get("index.json", {}).get("companies", []):
        z = zones.get(_company_key(c["name"]))
        if z:
            c["zones"] = z


def write_grid(answer: dict, out_dir: str, today: dt.date, made: dt.datetime,
               zones: dict[str, list[str]] | None = None) -> list[str]:
    written = []
    files = grid_files(answer, today, made)
    if zones:
        add_zones(files, zones)
    for name, f in sorted(files.items()):
        rel = f"prijs/v1/net/{name}"
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), ensure_ascii=False, allow_nan=False)
        written.append(rel)
    return written


# From this hour (Danish time) tomorrow's prices should be out: the
# day-ahead results come at about 12:55 CET and Energi Data Service has them
# soon after (see the workflow).
TOMORROW_FROM_HOUR = 14


def missing_tomorrow(written: list[str], now: dt.datetime,
                     skip=frozenset()) -> list[str]:
    """The zones without a file for tomorrow (Danish date), when [now] is
    late enough that it should be there; else []. Stopped zones ([skip])
    are never missing."""
    local = now.astimezone(DK)
    if local.hour < TOMORROW_FROM_HOUR:
        return []
    day = (local.date() + dt.timedelta(days=1)).isoformat()
    return [z for z in ZONES
            if z not in skip and f"prijs/v1/{z}/{day}.json" not in written]


# --markt name -> (module, name in the warnings).
MARKETS = {"nz": ("prijzen_nz", "Nieuw-Zeeland (EMI)"),
           "jepx": ("prijzen_jepx", "Japan (JEPX)"),
           "ieso": ("prijzen_ieso", "Ontario (IESO)"),
           "pl": ("prijzen_pl", "Polen (PSE)")}
# --markt name -> its zones (for the stop list, prijzen_stop.py).
MARKET_ZONES = {"nz": ("NZNI", "NZSI"),
                "jepx": tuple(f"JP{i}" for i in range(1, 10)),
                "ieso": ("ON",),
                "pl": ("PL",)}
NEM_ZONES = ("NSW1", "QLD1", "VIC1", "SA1", "TAS1")


def _stop_module():
    # python -I leaves the script's folder off sys.path.
    here = os.path.dirname(os.path.abspath(__file__))
    if here not in sys.path:
        sys.path.insert(0, here)
    import prijzen_stop
    return prijzen_stop


# The most seconds one market source may take. The job stops after 15
# minutes: on 25 December 2026 a slow New Zealand server used 14 of them,
# so the finished files of the other countries were not uploaded.
MARKET_SECONDS = 90


class TooSlow(BaseException):
    """Not an Exception: a source's own "wait and ask again" must not
    catch it."""


@contextlib.contextmanager
def time_limit(seconds: float):
    """Raises [TooSlow] when the block takes longer, also in the middle of
    a network read. No limit where signals do not work (Windows, threads)."""
    if (not hasattr(signal, "SIGALRM")
            or threading.current_thread() is not threading.main_thread()):
        yield
        return

    def stop(_signum, _frame):
        raise TooSlow(f"langer dan {seconds:g} seconden")

    old = signal.signal(signal.SIGALRM, stop)
    signal.setitimer(signal.ITIMER_REAL, seconds)
    try:
        yield
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, old)


def _drop_zones(zones, out_dir: str) -> None:
    """Removes what a stopped source wrote: a file may be cut off."""
    for z in zones:
        shutil.rmtree(os.path.join(out_dir, "prijs", "v1", z), ignore_errors=True)


def run_markets(names, out_dir: str, made: dt.datetime, stop=None) -> list[str]:
    """Runs the mirrors of the named markets ([MARKETS]); a failure of one
    is a warning in the log, never a reason to stop the others. A market
    whose zones are all in [stop] (prijzen_stop.Stop) is not run; files of
    single stopped zones are removed again."""
    written: list[str] = []
    ps = _stop_module()
    stop = stop or ps.Stop()
    for name in names:
        module, label = MARKETS[name]
        if all(z in stop.prijzen for z in MARKET_ZONES[name]):
            print(f"{label}: gestopt ({ps.ENV}).", file=sys.stderr)
            continue
        try:
            with time_limit(MARKET_SECONDS):
                files = __import__(module).run(out_dir, made)
            files = ps.drop(files, out_dir, stop)
            written += files
            if not files:
                print(f"::warning::Geen volledige dag voor {label}.", file=sys.stderr)
        except (Exception, TooSlow) as e:  # noqa: BLE001 - logged, prices go on
            if isinstance(e, TooSlow):
                _drop_zones(MARKET_ZONES[name], out_dir)
            print(f"::warning::Prijzen {label} niet bijgewerkt: {type(e).__name__}: {e}",
                  file=sys.stderr)
    return written


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--input", help="a saved API answer instead of the network")
    ap.add_argument("--save", help="also save the raw API answer here")
    ap.add_argument("--min-files", type=int, default=len(ZONES),
                    help="fail when fewer files come out (default: one day for every zone)")
    ap.add_argument("--grid-input", help="a saved DatahubPricelist answer instead of the network")
    ap.add_argument("--grid-save", help="also save the raw DatahubPricelist answer here")
    ap.add_argument("--no-grid", action="store_true", help="skip the grid tariffs")
    ap.add_argument("--no-nem", action="store_true",
                    help="skip Australia's NEM regions (AEMO NEMWEB, prijzen_nem.py)")
    ap.add_argument("--markt", nargs="*", default=[], choices=sorted(MARKETS),
                    help="also these markets (off unless named): nz (EMI), jepx (JEPX), ieso (IESO), pl (PSE)")
    args = ap.parse_args(argv)

    # The stop list (repository variable PRIJZEN_STOP, prijzen_stop.py):
    # stopped zones get no file at all. A typo stops the run (exit 2).
    ps = _stop_module()
    try:
        stop = ps.from_env()
    except ValueError as e:
        print(f"::error::{e}", file=sys.stderr)
        return 2
    skip = frozenset(z for z in ZONES if z in stop.prijzen)
    if skip:
        print(f"Gestopt ({ps.ENV}): {' '.join(sorted(skip))}", file=sys.stderr)
    # --min-files counts the zones that are not stopped.
    min_files = max(0, args.min_files - len(skip)) if args.min_files == len(ZONES) \
        else args.min_files

    made = dt.datetime.now(UTC).replace(microsecond=0)
    if args.input:
        with open(args.input, encoding="utf-8") as fh:
            answer = json.load(fh)
    elif len(skip) == len(ZONES):
        # Every Energinet zone stopped: not even asked.
        answer = {"records": []}
    else:
        today = made.astimezone(DK).date()
        answer = fetch(today)
        if args.save:
            with open(args.save, "w", encoding="utf-8") as fh:
                json.dump(answer, fh)
    changed = None if len(skip) == len(ZONES) else api_changed(answer)
    if changed:
        print(f"::error::Energi Data Service lijkt veranderd: {changed} "
              f"Zie {API.replace('/dataset/', '/meta/dataset/')}", file=sys.stderr)
    written = write_files(answer, args.out, made, skip=skip)
    for rel in written:
        print(rel)
    # Tomorrow missing late in the day is no reason to keep today's files
    # from the phones, but it must not go unseen: the workflow raises its
    # alarm when this file exists (it is not uploaded).
    if not args.input:
        gone = missing_tomorrow(written, made, skip=skip)
        if gone:
            with open(os.path.join(args.out, "morgen_ontbreekt.txt"), "w",
                      encoding="utf-8") as fh:
                fh.write(" ".join(gone) + "\n")
            print(f"::warning::Geen prijzen van morgen voor {' '.join(gone)}.",
                  file=sys.stderr)
    # The grid tariffs: a failure is a warning in the log, never a reason
    # to keep the day-ahead prices from the phones.
    if not args.no_grid and (args.grid_input or not args.input):
        try:
            if args.grid_input:
                with open(args.grid_input, encoding="utf-8") as fh:
                    grid = json.load(fh)
            else:
                grid = fetch_grid(made.astimezone(DK).date())
                if args.grid_save:
                    with open(args.grid_save, "w", encoding="utf-8") as fh:
                        json.dump(grid, fh)
            # The zones are extra: without them the list works as before.
            zones = None
            if not args.grid_input:
                try:
                    zones = company_zones(fetch_zones(made.astimezone(DK).date()))
                except Exception as e:  # noqa: BLE001 - logged, list goes on
                    print(f"::warning::Geen prijszones per netbedrijf: {e}", file=sys.stderr)
            net = write_grid(grid, args.out, made.astimezone(DK).date(), made,
                             zones=zones)
            for rel in net:
                print(rel)
            if len(net) < 2:
                print("::warning::Geen nettarieven (DatahubPricelist).", file=sys.stderr)
        except Exception as e:  # noqa: BLE001 - logged, prices go on
            print(f"::warning::Nettarieven niet bijgewerkt: {type(e).__name__}: {e}",
                  file=sys.stderr)
    # Australia's NEM regions (AEMO NEMWEB, prijzen_nem.py): a failure is
    # a warning in the log, never a reason to keep the European files from
    # the phones; they do not count for --min-files.
    nem_stopped = all(z in stop.prijzen for z in NEM_ZONES)
    if nem_stopped and not args.no_nem and not args.input:
        print(f"NEM-regio's (AEMO): gestopt ({ps.ENV}).", file=sys.stderr)
    if not args.no_nem and not args.input and not nem_stopped:
        try:
            import prijzen_nem
            with time_limit(2 * MARKET_SECONDS):
                nem = prijzen_nem.run(args.out, made)
            nem = ps.drop(nem, args.out, stop)
            for rel in nem:
                print(rel)
            if not nem:
                print("::warning::Geen volledige dag voor de NEM-regio's (AEMO).",
                      file=sys.stderr)
        except (Exception, TooSlow) as e:  # noqa: BLE001 - logged, prices go on
            if isinstance(e, TooSlow):
                _drop_zones(NEM_ZONES, args.out)
            print(f"::warning::NEM-prijzen (AEMO) niet bijgewerkt: {type(e).__name__}: {e}",
                  file=sys.stderr)
    # New Zealand, Japan, Ontario: only when named with --markt; as for
    # the NEM, a failure is a warning and they do not count for
    # --min-files.
    if not args.input:
        for rel in run_markets(args.markt, args.out, made, stop):
            print(rel)
    if len(written) < min_files:
        print(f"Te weinig bestanden: {len(written)} (minimaal {min_files}).",
              file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
