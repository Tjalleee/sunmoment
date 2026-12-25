#!/usr/bin/env python3
"""Australia's wholesale prices (NEM regions) for SunMoment's "dynamic
contract" option, in the same file format as app/tool/prijzen.py:

    <out>/prijs/v1/<REGION>/<YYYY-MM-DD>.json      (NSW1, QLD1, VIC1, SA1, TAS1)

Source: AEMO NEMWEB, public reports (read 6-12-2026):

- https://nemweb.com.au/Reports/Current/PredispatchIS_Reports/ : the
  30-minute pre-dispatch run, one zip of one CSV (MMS "C/I/D" rows). Table
  PREDISPATCH REGION_PRICES: REGIONID, INTERVENTION, RRP ($/MWh) and
  DATETIME, the END of the half hour in NEM time. A run reaches the end of
  the current trading day (04:00); the runs from about 12:30 also cover
  the whole next calendar day.
- https://nemweb.com.au/Reports/Current/TradingIS_Reports/ : one zip per
  5 minutes. Table TRADING PRICE: SETTLEMENTDATE (the END of the 5-minute
  interval, NEM time), REGIONID, RRP ($/MWh). Used for the half hours of
  today that are over.

NEM time is AEST, UTC+10 all year (the market keeps no daylight saving);
a file's day runs from 00:00 to 24:00 NEM time, 48 half hours. RRP is the
regional reference price in Australian dollars per MWh, without GST; it
can be far below zero (down to the market floor) or up to the market
price cap: such a price is written as it is.

Licence (written answer of AEMO, 6-12-2026, internal notes): "AEMO
material may be used for any purpose, provided that AEMO is clearly and
accurately attributed as the source", and the use must not imply that
AEMO endorses the app or figures derived from the material. The app shows
"Bron: AEMO" (Strings.prijsBronAemo) where it uses these prices.

Only the Python standard library is used. prijzen.py calls [run]; a
failure here is a warning there, never a reason to keep the European
files from the phones.
"""

from __future__ import annotations

import concurrent.futures
import csv
import datetime as dt
import io
import json
import math
import os
import re
import sys
import time
import urllib.request
import zipfile

BASE = "https://nemweb.com.au"
PREDISPATCH_DIR = "/Reports/Current/PredispatchIS_Reports/"
TRADING_DIR = "/Reports/Current/TradingIS_Reports/"

REGIONS = ("NSW1", "QLD1", "VIC1", "SA1", "TAS1")
NEM = dt.timezone(dt.timedelta(hours=10))
UTC = dt.timezone.utc
STEP_MIN = 30
HALF_HOURS = 48

SOURCE = "AEMO (NEMWEB)"
LICENCE = "AEMO copyright; any purpose with attribution to AEMO as the source"

# Far beyond the NEM's market price cap and floor: a value outside is a
# broken file, not a price (the app refuses above 100000 too).
MAX_PLAUSIBLE = 100000.0

AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


def _nem_time(s: str) -> dt.datetime:
    """'2026/12/07 05:30:00' (NEM time) as an aware datetime."""
    return dt.datetime.strptime(s.strip(), "%Y/%m/%d %H:%M:%S").replace(tzinfo=NEM)


def _price(v: str) -> float | None:
    try:
        p = float(v)
    except (TypeError, ValueError):
        return None
    if not math.isfinite(p) or abs(p) > MAX_PLAUSIBLE:
        return None
    return p


def _tables(text: str):
    """The data rows of an MMS CSV, each as a dict by its table's own
    column names (the "I" row before it), with the table as (group, name)."""
    head: dict[tuple[str, str], list[str]] = {}
    for row in csv.reader(io.StringIO(text)):
        if len(row) < 4:
            continue
        if row[0] == "I":
            head[(row[1], row[2])] = row[4:]
        elif row[0] == "D":
            cols = head.get((row[1], row[2]))
            if cols:
                yield (row[1], row[2]), dict(zip(cols, row[4:]))


def predispatch_prices(text: str) -> dict[str, dict[dt.datetime, float]]:
    """Per region, the price of each half hour by its END (NEM time), from
    a PREDISPATCHIS CSV. Only the run without intervention (INTERVENTION
    0), which sets the price."""
    out: dict[str, dict[dt.datetime, float]] = {}
    for table, r in _tables(text):
        if table != ("PREDISPATCH", "REGION_PRICES"):
            continue
        region = r.get("REGIONID")
        if region not in REGIONS or r.get("INTERVENTION", "0") not in ("0", ""):
            continue
        p = _price(r.get("RRP"))
        try:
            end = _nem_time(r["DATETIME"])
        except (KeyError, ValueError):
            continue
        if p is not None:
            out.setdefault(region, {})[end] = p
    return out


def trading_prices(text: str) -> dict[str, dict[dt.datetime, float]]:
    """Per region, the 5-minute price by the END of its interval (NEM
    time), from a TRADINGIS CSV."""
    out: dict[str, dict[dt.datetime, float]] = {}
    for table, r in _tables(text):
        if table != ("TRADING", "PRICE"):
            continue
        region = r.get("REGIONID")
        if region not in REGIONS:
            continue
        p = _price(r.get("RRP"))
        try:
            end = _nem_time(r["SETTLEMENTDATE"])
        except (KeyError, ValueError):
            continue
        if p is not None:
            out.setdefault(region, {})[end] = p
    return out


def half_hours_from_trading(five: dict[dt.datetime, float]) -> dict[dt.datetime, float]:
    """The mean of the six 5-minute prices of each half hour that has all
    six, by the half hour's END. A half hour with one missing is left out
    (the pre-dispatch price is then used, or the day is incomplete)."""
    groups: dict[dt.datetime, dict[dt.datetime, float]] = {}
    for end, p in five.items():
        # 00:05..00:30 belong to the half hour ending 00:30.
        minutes = end.hour * 60 + end.minute
        up = -(-minutes // STEP_MIN) * STEP_MIN
        half_end = end.replace(hour=0, minute=0, second=0) + dt.timedelta(minutes=up)
        groups.setdefault(half_end, {})[end] = p
    # Review-027/088: complete means exactly the six ends on the 5-minute
    # grid (00:05, 00:10 .. 00:30), not just six records.
    want = lambda e: {e - dt.timedelta(minutes=5 * k) for k in range(6)}
    return {e: sum(v.values()) / 6 for e, v in groups.items()
            if set(v) == want(e)}


def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=NEM).astimezone(UTC)


def day_file(region: str, day: dt.date, by_end: dict[dt.datetime, float],
             made: dt.datetime) -> dict | None:
    """The file of one region and NEM day, or None when a half hour is
    missing (then the app shows no price advice rather than a wrong one)."""
    start = dt.datetime(day.year, day.month, day.day, tzinfo=NEM)
    prices = []
    for i in range(HALF_HOURS):
        end = start + dt.timedelta(minutes=STEP_MIN * (i + 1))
        p = by_end.get(end)
        if p is None:
            return None
        prices.append(round(p, 2))
    return {
        "v": 1,
        "zone": region,
        "day": day.isoformat(),
        "start": start.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "step": STEP_MIN,
        "unit": "AUD/MWh",
        "p": prices,
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": SOURCE,
        "lic": LICENCE,
    }


def merge(predispatch: dict[str, dict[dt.datetime, float]],
          actual: dict[str, dict[dt.datetime, float]]) -> dict[str, dict[dt.datetime, float]]:
    """Per region and half hour: the trading price where the half hour is
    over (all six 5-minute prices known), else the pre-dispatch price."""
    out: dict[str, dict[dt.datetime, float]] = {}
    for region in REGIONS:
        m = dict(predispatch.get(region, {}))
        m.update(actual.get(region, {}))
        if m:
            out[region] = m
    return out


def files_for(merged: dict[str, dict[dt.datetime, float]],
              days: list[dt.date], made: dt.datetime) -> dict[str, dict]:
    """The complete files of [days], by path below the output folder."""
    out = {}
    for region in REGIONS:
        for day in days:
            f = day_file(region, day, merged.get(region, {}), made)
            if f is not None:
                out[f"prijs/v1/{region}/{day.isoformat()}.json"] = f
    return out


# -- Network ---------------------------------------------------------------

def _get(url: str, timeout: int = 60, tries: int = 3, wait: float = 10.0) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": AGENT})
    for k in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as res:
                return res.read()
        except Exception:  # noqa: BLE001 - any error: wait and ask again
            if k == tries - 1:
                raise
            time.sleep(wait * (k + 1))
    raise AssertionError("unreachable")


def listing(directory: str, html: str) -> list[str]:
    """The zip files of a NEMWEB directory page, as paths, sorted."""
    names = re.findall(r'HREF="([^"]+\.zip)"', html, flags=re.I)
    want = directory.rstrip("/").split("/")[-1].lower()
    return sorted({n for n in names if n.lower().split("/")[-2] == want})


def _csv_of(zipped: bytes) -> str:
    with zipfile.ZipFile(io.BytesIO(zipped)) as z:
        name = next(n for n in z.namelist() if n.lower().endswith(".csv"))
        return z.read(name).decode("utf-8", errors="replace")


_STAMP = re.compile(r"_(\d{12})_")


def stamp_of(path: str) -> dt.datetime | None:
    """The interval in a NEMWEB file name (NEM time), e.g.
    PUBLIC_TRADINGIS_202612070525_... -> 2026-12-07 05:25."""
    m = _STAMP.search(path.rsplit("/", 1)[-1])
    if not m:
        return None
    return dt.datetime.strptime(m.group(1), "%Y%m%d%H%M").replace(tzinfo=NEM)


def _trading_or_none(path: str) -> str | None:
    """One TRADINGIS CSV; None (and a warning) when it cannot be fetched or
    read: about 280 of them make a day, and one that fails only leaves its
    own half hour to the pre-dispatch price (today's file may then stay
    away), never tomorrow's file for all five regions."""
    try:
        return _csv_of(_get(BASE + path, timeout=30))
    except Exception as e:  # noqa: BLE001 - logged, the others go on
        print(f"::warning::{path.rsplit('/', 1)[-1]} niet te lezen: "
              f"{type(e).__name__}: {e}", file=sys.stderr)
        return None


def fetch(now: dt.datetime) -> tuple[str, list[str]]:
    """The newest PREDISPATCHIS CSV and the TRADINGIS CSVs of today so far
    (NEM time)."""
    pre = listing(PREDISPATCH_DIR, _get(BASE + PREDISPATCH_DIR).decode("latin-1"))
    if not pre:
        raise RuntimeError("geen PREDISPATCHIS-bestanden")
    # Review-026: AEMO writes a new run every half hour. One older than three
    # hours (the folder not updated) is not mixed with today's prices as
    # if it were new: the run stops and the files already out stay.
    stamp = stamp_of(pre[-1])
    if stamp is None or now - stamp > dt.timedelta(hours=3):
        raise RuntimeError(f"PREDISPATCHIS te oud of zonder tijd: {pre[-1]}")
    predispatch = _csv_of(_get(BASE + pre[-1]))
    today = now.astimezone(NEM).date()
    trading = [p for p in listing(TRADING_DIR, _get(BASE + TRADING_DIR).decode("latin-1"))
               if (s := stamp_of(p)) is not None
               and (s - dt.timedelta(minutes=5)).date() == today]
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        texts = [t for t in pool.map(_trading_or_none, trading) if t is not None]
    return predispatch, texts


def build(predispatch_csv: str, trading_csvs: list[str], now: dt.datetime,
          made: dt.datetime) -> dict[str, dict]:
    """The files of today and tomorrow (NEM days) that are complete."""
    actual: dict[str, dict[dt.datetime, float]] = {}
    for t in trading_csvs:
        for region, v in trading_prices(t).items():
            actual.setdefault(region, {}).update(v)
    halves = {r: half_hours_from_trading(v) for r, v in actual.items()}
    merged = merge(predispatch_prices(predispatch_csv), halves)
    today = now.astimezone(NEM).date()
    return files_for(merged, [today, today + dt.timedelta(days=1)], made)


def write(files: dict[str, dict], out_dir: str) -> list[str]:
    written = []
    for rel, f in sorted(files.items()):
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), allow_nan=False)
        written.append(rel)
    return written


def run(out_dir: str, made: dt.datetime, predispatch_file: str | None = None,
        trading_files: list[str] | None = None, now: dt.datetime | None = None) -> list[str]:
    """Fetches (or reads the given CSV files), builds and writes the NEM
    files; returns their paths relative to [out_dir]."""
    now = now or made
    if predispatch_file:
        with open(predispatch_file, encoding="utf-8") as fh:
            pre = fh.read()
        trading = []
        for p in trading_files or []:
            with open(p, encoding="utf-8") as fh:
                trading.append(fh.read())
    else:
        pre, trading = fetch(now)
    return write(build(pre, trading, now, made), out_dir)


if __name__ == "__main__":
    import argparse

    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--predispatch", help="a PREDISPATCHIS CSV instead of the network")
    ap.add_argument("--trading", nargs="*", default=[], help="TRADINGIS CSVs")
    ap.add_argument("--now", help="NEM time 'YYYY-MM-DDTHH:MM' (with --predispatch)")
    a = ap.parse_args()
    made = dt.datetime.now(UTC).replace(microsecond=0)
    now = (dt.datetime.fromisoformat(a.now).replace(tzinfo=NEM) if a.now else made)
    for rel in run(a.out, made, a.predispatch, a.trading, now):
        print(rel)
    sys.exit(0)
