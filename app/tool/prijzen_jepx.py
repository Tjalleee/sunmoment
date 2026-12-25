#!/usr/bin/env python3
"""Japan's day-ahead spot prices (JEPX, nine areas) for SunMoment's
"dynamic contract" option, in the same file format as app/tool/prijzen.py:

    <out>/prijs/v1/<AREA>/<YYYY-MM-DD>.json      (JP1 .. JP9)

Behind the app switch kJepxPrices (on since 23 December 2026). The price
workflow (.github/workflows/prijzen.yml) runs it every day through
prijzen.py --markt jepx, with JEPX_MIRROR_OK=1 (internal notes, row
JEPX).

Source: JEPX, spot market summary (read 22-12-2026):
https://www.jepx.jp/electricpower/market-data/spot/ , button
"データダウンロード" (download): one CSV per fiscal year (April to March),
spot_summary_<FY>.csv, Shift_JIS. Columns: 受渡日 (delivery day,
yyyy/mm/dd), 時刻コード (period 1..48, half hours from 00:00 JST),
volumes, システムプライス (system price) and エリアプライス北海道 .. 九州
(the nine area prices), all in yen per kWh. The auction for the next day
closes at 10:00 JST; the result is in the CSV soon after.

Japan keeps no daylight saving: JST is UTC+9 all year, so every day has
48 half hours and starts at 15:00 UTC the evening before. The app keeps
prices per MWh (as EUR/MWh and AUD/MWh), so the yen per kWh are written
as yen per MWh (times 1000): unit "JPY/MWh".

Areas (JEPX area numbers): JP1 Hokkaido, JP2 Tohoku, JP3 Tokyo, JP4 Chubu,
JP5 Hokuriku, JP6 Kansai, JP7 Chugoku, JP8 Shikoku, JP9 Kyushu. Okinawa is
not connected to the JEPX market: no area, no prices.

Licence (written answer of JEPX, 7-12-2026, internal notes): showing
the prices in a paid app, fetched from jepx.jp, with "Source: JEPX", and
not passing the raw data on as a data feed: "記載の方法でのご利用については
特に問題ございません。" The app shows "Bron: JEPX" (S.bron) where it uses
these prices. Whether our small per-area per-day files on the CDN (read
only by the app) fit "not as a data feed" is an OWNER question: this
script refuses to run unless JEPX_MIRROR_OK=1 is set (internal notes,
row JEPX). The files hold only the area prices of one day, no volumes.

Only the Python standard library is used.
"""

from __future__ import annotations

import csv
import datetime as dt
import io
import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request

PAGE = "https://www.jepx.jp/electricpower/market-data/spot/"
DOWNLOAD = "https://www.jepx.jp/_download.php"

JST = dt.timezone(dt.timedelta(hours=9))
UTC = dt.timezone.utc
STEP_MIN = 30
HALF_HOURS = 48

# Area code -> the area's name as the CSV header writes it
# ("エリアプライス<name>(円/kWh)").
AREAS = {
    "JP1": "北海道",
    "JP2": "東北",
    "JP3": "東京",
    "JP4": "中部",
    "JP5": "北陸",
    "JP6": "関西",
    "JP7": "中国",
    "JP8": "四国",
    "JP9": "九州",
}

SOURCE = "JEPX (www.jepx.jp)"
LICENCE = "JEPX: display in the app with the credit Source: JEPX; no data feed"

MIRROR_ENV = "JEPX_MIRROR_OK"

# Yen per MWh. JEPX's highest area price ever was about 250 yen per kWh
# (January 2021); far beyond that is a broken file, not a price.
MAX_PLAUSIBLE = 10_000_000.0

AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"


def refusal(env=None) -> str | None:
    """Why the script must not publish, or None. The owner sets
    JEPX_MIRROR_OK=1 only once it is settled that the per-day files on our
    CDN fit JEPX's condition "not as a data feed"."""
    env = os.environ if env is None else env
    if env.get(MIRROR_ENV) != "1":
        return (f"Geweigerd: {MIRROR_ENV}=1 ontbreekt. JEPX gaf toestemming voor tonen in de "
                "app, niet voor doorgeven als datafeed; of onze kopie per dag op de CDN past, "
                "beslist SunMoment (internal notes, rij JEPX).")
    return None


def fiscal_year(day: dt.date) -> int:
    """JEPX's file year: April to March (2027-01-15 is in 2026's file)."""
    return day.year if day.month >= 4 else day.year - 1


def decode(raw: bytes) -> str:
    """The download is Shift_JIS (cp932); the site's own reader gives
    UTF-8. Both are read."""
    if raw.startswith(b"\xef\xbb\xbf"):
        return raw[3:].decode("utf-8")
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("cp932")


def _price(v: str) -> float | None:
    try:
        p = float(v) * 1000.0
    except (TypeError, ValueError):
        return None
    if not math.isfinite(p) or abs(p) > MAX_PLAUSIBLE:
        return None
    return p


def parse(text: str) -> dict[str, dict[dt.date, dict[int, float]]]:
    """Per area, per delivery day (JST), the price of each period 1..48 in
    yen per MWh."""
    rows = csv.reader(io.StringIO(text))
    head = next(rows, None)
    if not head:
        return {}
    col = {}
    for area, name in AREAS.items():
        for i, h in enumerate(head):
            if h.startswith("エリアプライス" + name):
                col[area] = i
    if len(col) != len(AREAS):
        raise ValueError("onbekende kolommen in het JEPX-bestand")
    out: dict[str, dict[dt.date, dict[int, float]]] = {}
    for r in rows:
        if len(r) < 2:
            continue
        try:
            day = dt.datetime.strptime(r[0].strip(), "%Y/%m/%d").date()
            period = int(r[1])
        except ValueError:
            continue
        if not 1 <= period <= HALF_HOURS:
            continue
        for area, i in col.items():
            p = _price(r[i]) if i < len(r) else None
            if p is not None:
                out.setdefault(area, {}).setdefault(day, {})[period] = p
    return out


def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=JST).astimezone(UTC)


def day_file(area: str, day: dt.date, periods: dict[int, float],
             made: dt.datetime) -> dict | None:
    """The file of one area and day, or None when a period is missing."""
    if any(k not in periods for k in range(1, HALF_HOURS + 1)):
        return None
    return {
        "v": 1,
        "zone": area,
        "day": day.isoformat(),
        "start": day_start_utc(day).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "step": STEP_MIN,
        "unit": "JPY/MWh",
        "p": [round(periods[k], 1) for k in range(1, HALF_HOURS + 1)],
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": SOURCE,
        "lic": LICENCE,
    }


def build(texts: list[str], days: list[dt.date], made: dt.datetime) -> dict[str, dict]:
    """The complete files of [days], by path below the output folder."""
    merged: dict[str, dict[dt.date, dict[int, float]]] = {}
    for t in texts:
        for area, by_day in parse(t).items():
            for day, periods in by_day.items():
                merged.setdefault(area, {}).setdefault(day, {}).update(periods)
    out = {}
    for area in AREAS:
        for day in days:
            f = day_file(area, day, merged.get(area, {}).get(day, {}), made)
            if f is not None:
                out[f"prijs/v1/{area}/{day.isoformat()}.json"] = f
    return out


def wanted_days(now: dt.datetime) -> list[dt.date]:
    today = now.astimezone(JST).date()
    return [today, today + dt.timedelta(days=1)]


# -- Network ---------------------------------------------------------------

def _download(fy: int, timeout: int = 120, tries: int = 3, wait: float = 10.0) -> bytes:
    """The fiscal year's CSV through the page's own download button."""
    body = urllib.parse.urlencode({"dir": "spot_summary",
                                   "file": f"spot_summary_{fy}.csv"}).encode()
    req = urllib.request.Request(DOWNLOAD, data=body, headers={
        "User-Agent": AGENT, "Referer": PAGE,
        "Content-Type": "application/x-www-form-urlencoded"})
    for k in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as res:
                raw = res.read()
            if not raw:
                raise RuntimeError("leeg antwoord van JEPX")
            return raw
        except Exception:  # noqa: BLE001 - any error: wait and ask again
            if k == tries - 1:
                raise
            time.sleep(wait * (k + 1))
    raise AssertionError("unreachable")


def fetch(days: list[dt.date]) -> list[str]:
    """The files of the fiscal years of [days]. On 31 March that is two:
    until the first auction for 1 April the new year's file may be missing
    or empty. One that cannot be fetched or read is a warning, so the
    other year's days still come out; all of them failing is an error."""
    texts, last = [], None
    for fy in sorted({fiscal_year(d) for d in days}):
        try:
            text = decode(_download(fy))
            parse(text)
            texts.append(text)
        except Exception as e:  # noqa: BLE001 - logged, the other year goes on
            last = e
            print(f"::warning::JEPX: spot_summary_{fy}.csv niet te lezen: "
                  f"{type(e).__name__}: {e}", file=sys.stderr)
    if not texts and last is not None:
        raise last
    return texts


def write(files: dict[str, dict], out_dir: str) -> list[str]:
    written = []
    for rel, f in sorted(files.items()):
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), allow_nan=False)
        written.append(rel)
    return written


def run(out_dir: str, made: dt.datetime, input_file: str | None = None,
        now: dt.datetime | None = None) -> list[str]:
    """Fetches (or reads [input_file]), builds and writes the files of
    today and tomorrow (JST); returns their paths. Refuses to publish
    without JEPX_MIRROR_OK=1 ([refusal]); a local file is always read."""
    now = now or made
    days = wanted_days(now)
    if input_file:
        with open(input_file, "rb") as fh:
            texts = [decode(fh.read())]
    else:
        why = refusal()
        if why:
            raise RuntimeError(why)
        texts = fetch(days)
    return write(build(texts, days, made), out_dir)


def main(argv=None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--input", help="a spot_summary CSV instead of the network")
    ap.add_argument("--now", help="JST 'YYYY-MM-DDTHH:MM'")
    a = ap.parse_args(argv)
    made = dt.datetime.now(UTC).replace(microsecond=0)
    now = dt.datetime.fromisoformat(a.now).replace(tzinfo=JST) if a.now else made
    try:
        written = run(a.out, made, a.input, now)
    except RuntimeError as e:
        print(e, file=sys.stderr)
        return 2
    for rel in written:
        print(rel)
    return 0


if __name__ == "__main__":
    sys.exit(main())
