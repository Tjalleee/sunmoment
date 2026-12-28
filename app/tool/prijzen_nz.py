#!/usr/bin/env python3
"""New Zealand's wholesale price forecast (Electricity Authority, EMI) for
SunMoment's "dynamic contract" option, in the same file format as
app/tool/prijzen.py:

    <out>/prijs/v1/<ZONE>/<YYYY-MM-DD>.json      (NZNI, NZSI)

Behind the app switch kNzPrices (on since 27 December 2026). The price
workflow (.github/workflows/prijzen.yml) runs it every day through
prijzen.py --markt nz (internal notes, row EMI).

New Zealand has no day-ahead market: the spot price is set in real time,
per node and half hour (trading period). What is known ahead is the
pricing manager's forecast. Source: EMI wholesale datasets (read
22-12-2026; the Authority is moving them from www.emi.ea.govt.nz to
https://www.ea.govt.nz/data-and-insights/datasets/wholesale/forecast-prices/prsl/ ,
read 27-12-2026):

- PRSL, the long price-responsive schedule: "produced every two hours at
  about ten minutes past the hour. It extends for up to 72 trading periods
  into the future". The runs of one day are zipped (PRSL<YYYYMMDD>.zip,
  folder PRSL/<year>) and "uploaded to EMI datasets in a single batch job
  early in the morning of the following day". The CSVs have no header and
  six columns: point of connection, trading date (dd/mm/yyyy), trading
  period (1..50), price ($/MWh), run time (dd/mm/yyyy hh:mm:ss) and price
  type (G for PRSL). The zips themselves are in Azure blob storage
  (emidatasets.blob.core.windows.net): the new page links to them there
  and the old EMI address redirects to them. This script asks the storage
  itself first and the EMI address only when that fails, so the end of
  www.emi.ea.govt.nz changes nothing.

So the last run of yesterday (about 22:10) reaches about 10:00 tomorrow:
it covers TODAY whole. Tomorrow's prices are never complete in the
published data (they are on WITS live, which is NZX's, not EMI's): the app
gets today's forecast only, from early morning New Zealand time. A file is
a forecast, not a final price; it is remade whenever a newer zip is there.
Final prices (DispatchAndPricing/FinalEnergyPrices) only come after the
day and are of no use for planning.

Zones and reference nodes (own choice, explained in internal notes):
NZNI = Otahuhu (OTA2201, Auckland) for the North Island, NZSI = Benmore
(BEN2201, Waitaki) for the South Island: the two nodes the market itself
uses as reference (the ASX New Zealand electricity futures settle on
them). Prices at other nodes differ by losses and constraints, but the
cheap and dear half hours of a day are mostly the same within an island.
The Chatham Islands are not on the grid: no zone.

The trading day is New Zealand's own clock (Pacific/Auckland, NZST UTC+12,
NZDT UTC+13): 48 trading periods, 46 on the day summer time starts and 50
on the day it ends, counted from local midnight.

Licence (written answers of the Electricity Authority's Chief Data Officer,
6 and 7-12-2026, internal notes): EMI data under CC BY 4.0, "spot
prices are not restricted material", "Attribution as above, no rate limits,
no fees", and yes for a paid app. The app shows "Bron: Electricity
Authority" (S.bron) where it uses these prices.

Only the Python standard library is used (zoneinfo needs the system's time
zone data, as on GitHub's Ubuntu runners).
"""

from __future__ import annotations

import csv
import datetime as dt
import io
import json
import math
import os
import sys
import urllib.error
import urllib.request
import zipfile
from zoneinfo import ZoneInfo

# The folders with the day zips (<year>/PRSL<YYYYMMDD>.zip), in the order
# they are asked. The second one is being taken down by the Authority.
PRSL_DIRS = (
    "https://emidatasets.blob.core.windows.net/publicdata/Datasets/Wholesale/ForecastPrices/PRSL/",
    "https://www.emi.ea.govt.nz/Wholesale/Datasets/ForecastPrices/PRSL/",
)

NZ = ZoneInfo("Pacific/Auckland")
UTC = dt.timezone.utc
STEP_MIN = 30

# Zone -> reference node (point of connection).
NODES = {"NZNI": "OTA2201", "NZSI": "BEN2201"}

SOURCE = "Electricity Authority (EMI, forecast prices PRSL)"
# Legal review 23-12-2026 (internal notes-
# 2026-12.md), section 1.9, word for word: the licence link (CC BY 4.0
# section 3(a)(1)(C)) and that the data is modified.
LICENCE = ("CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), Electricity Authority; "
           "bewerkt (één bestand per eiland en dag)")

# A run older than this is not used: yesterday's last run is about 26 hours
# old at the end of today.
MAX_RUN_AGE = dt.timedelta(hours=36)

# Far beyond any New Zealand spot price (scarcity prices reach about
# 10000 NZD/MWh).
MAX_PLAUSIBLE = 100000.0

AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


def _price(v: str) -> float | None:
    try:
        p = float(v)
    except (TypeError, ValueError):
        return None
    if not math.isfinite(p) or abs(p) > MAX_PLAUSIBLE:
        return None
    return p


def parse(text: str) -> dict[str, dict[tuple[dt.date, int], tuple[dt.datetime, float]]]:
    """Per reference node, per (trading date, trading period): the run time
    and price of the newest run seen in [text] (one PRSL CSV)."""
    want = set(NODES.values())
    out: dict[str, dict[tuple[dt.date, int], tuple[dt.datetime, float]]] = {}
    for r in csv.reader(io.StringIO(text)):
        if len(r) < 5 or r[0].strip() not in want:
            continue
        if len(r) > 5 and r[5].strip() not in ("G", ""):
            continue
        try:
            day = dt.datetime.strptime(r[1].strip(), "%d/%m/%Y").date()
            tp = int(r[2])
            run = dt.datetime.strptime(r[4].strip(), "%d/%m/%Y %H:%M:%S").replace(tzinfo=NZ)
        except ValueError:
            continue
        p = _price(r[3])
        if p is None or not 1 <= tp <= 50:
            continue
        node = out.setdefault(r[0].strip(), {})
        old = node.get((day, tp))
        if old is None or run >= old[0]:
            node[(day, tp)] = (run, p)
    return out


def merge(parts) -> dict[str, dict[tuple[dt.date, int], tuple[dt.datetime, float]]]:
    """[parse] results together: per period the newest run wins."""
    out: dict[str, dict[tuple[dt.date, int], tuple[dt.datetime, float]]] = {}
    for part in parts:
        for node, periods in part.items():
            m = out.setdefault(node, {})
            for k, v in periods.items():
                if k not in m or v[0] >= m[k][0]:
                    m[k] = v
    return out


def midnight_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=NZ).astimezone(UTC)


def periods_of(day: dt.date) -> int:
    """46, 48 or 50: the half hours between two local midnights."""
    nxt = day + dt.timedelta(days=1)
    return int((midnight_utc(nxt) - midnight_utc(day)).total_seconds() // (STEP_MIN * 60))


def day_file(zone: str, day: dt.date, by_period: dict[tuple[dt.date, int], tuple[dt.datetime, float]],
             made: dt.datetime) -> dict | None:
    """The file of one zone and New Zealand day, or None when a trading
    period is missing."""
    n = periods_of(day)
    prices = []
    for tp in range(1, n + 1):
        v = by_period.get((day, tp))
        if v is None:
            return None
        prices.append(round(v[1], 2))
    return {
        "v": 1,
        "zone": zone,
        "day": day.isoformat(),
        "start": midnight_utc(day).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "step": STEP_MIN,
        "unit": "NZD/MWh",
        "p": prices,
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": SOURCE,
        "lic": LICENCE,
    }


def newest_run(merged) -> dt.datetime | None:
    runs = [v[0] for periods in merged.values() for v in periods.values()]
    return max(runs) if runs else None


def build(texts: list[str], now: dt.datetime, made: dt.datetime) -> dict[str, dict]:
    """The complete files of today and tomorrow (New Zealand days), by path
    below the output folder. Raises when the newest run is too old."""
    merged = merge(parse(t) for t in texts)
    run = newest_run(merged)
    if run is None or now - run > MAX_RUN_AGE:
        raise RuntimeError(f"PRSL te oud of leeg (nieuwste run: {run})")
    today = now.astimezone(NZ).date()
    out = {}
    for zone, node in NODES.items():
        for day in (today, today + dt.timedelta(days=1)):
            f = day_file(zone, day, merged.get(node, {}), made)
            if f is not None:
                out[f"prijs/v1/{zone}/{day.isoformat()}.json"] = f
    return out


# -- Network ---------------------------------------------------------------

def _get(url: str, timeout: int = 20) -> bytes:
    """One try: [fetch] goes on to the next address itself, and the four
    addresses together must fit in prijzen.py's MARKET_SECONDS."""
    req = urllib.request.Request(url, headers={"User-Agent": AGENT})
    with urllib.request.urlopen(req, timeout=timeout) as res:
        return res.read()


def zip_urls(now: dt.datetime) -> list[str]:
    """The addresses of the zips that can hold today's forecast, best
    first: yesterday's (New Zealand's clock) in each folder, then the day
    before's (in the night yesterday's is not there yet)."""
    today = now.astimezone(NZ).date()
    days = [today - dt.timedelta(days=k) for k in (1, 2)]
    return [f"{d}{day.year}/PRSL{day:%Y%m%d}.zip" for day in days for d in PRSL_DIRS]


def csvs_of(zipped: bytes) -> list[str]:
    with zipfile.ZipFile(io.BytesIO(zipped)) as z:
        return [z.read(n).decode("utf-8", errors="replace")
                for n in sorted(z.namelist()) if n.lower().endswith(".csv")]


def fetch(now: dt.datetime) -> list[str]:
    """The CSVs of the newest PRSL day zip that can be read ([zip_urls]);
    build() refuses runs that are too old. Raises when none can."""
    last: Exception | None = None
    for url in zip_urls(now):
        try:
            return csvs_of(_get(url))
        except Exception as e:  # noqa: BLE001 - logged, the next address is tried
            last = e
            # 404 is normal: in the night yesterday's zip is not there yet.
            tag = "" if isinstance(e, urllib.error.HTTPError) and e.code == 404 else "::warning::"
            print(f"{tag}{url} niet te lezen: {type(e).__name__}: {e}", file=sys.stderr)
    assert last is not None
    raise last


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
    """Fetches the newest PRSL zip (or reads the given CSV or zip files),
    builds and writes the complete days; returns their paths."""
    now = now or made
    if input_files:
        texts = []
        for p in input_files:
            with open(p, "rb") as fh:
                raw = fh.read()
            texts += csvs_of(raw) if p.lower().endswith(".zip") else [raw.decode("utf-8")]
    else:
        texts = fetch(now)
    return write(build(texts, now, made), out_dir)


def main(argv=None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--input", nargs="*", default=[], help="PRSL CSVs or zips instead of the network")
    ap.add_argument("--now", help="New Zealand time 'YYYY-MM-DDTHH:MM' (with --input)")
    a = ap.parse_args(argv)
    made = dt.datetime.now(UTC).replace(microsecond=0)
    now = dt.datetime.fromisoformat(a.now).replace(tzinfo=NZ) if a.now else made
    try:
        written = run(a.out, made, a.input or None, now)
    except RuntimeError as e:
        print(e, file=sys.stderr)
        return 2
    for rel in written:
        print(rel)
    return 0


if __name__ == "__main__":
    sys.exit(main())
