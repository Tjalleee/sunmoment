"""Forecast ahead for markets OUTSIDE Europe where we have legal real
prices: days the market has not priced yet, learned ONLY from that
market's own legal prices (plus the calendar). No other market's data,
no weather (no archive of old forecasts to test it honestly).

Markets and sources (internal notes):

- ON (Ontario): IESO day-ahead Ontario Zonal Price, CAD/MWh, hourly,
  reports-public.ieso.ca (written answer IESO 7-12-2026: "used without
  limitation"). The report folder keeps about 90 days; older days stay
  in our cache (.cache/prijsschatting), so the history grows run by run.
- NZNI / NZSI (New Zealand): Electricity Authority EMI, final energy
  prices at the reference nodes OTA2201 and BEN2201, NZD/MWh, per half
  hour (CC BY 4.0, written answers 6/7-12-2026).
- NSW1, QLD1, VIC1, SA1, TAS1 (Australia, NEM): AEMO's 5-minute RRP from
  NEMWEB (nemweb.com.au: the MMSDM monthly archive and the daily
  Public_Prices files), AUD/MWh ("AEMO material may be used for any
  purpose" with attribution, written answer 6-12-2026).

NOT here: JEPX (Japan). JEPX said yes to SHOWING its prices with the
source, not to a data feed; a forecast trained on JEPX data is a new use
we did not ask about (question for JEPX, internal notes
stroomprijzen-wereldwijd-2026-12.md, section 9).

Method: one LightGBM model per zone over horizons 1..H days after the
last complete day K of real prices, on prices relative to the level of
the last 7 known days and divided by their spread (28 days), so it
carries over to new price levels. Features: local hour, weekday, month,
weekend, horizon, and from days <= K only: the same hour on day K, on the
latest same weekday, the mean daily profile of the last 7 days, the
mean/min/max of day K. Band: conformal (residuals of a model trained on
the first 80% of the training rows, on the last 20%), per horizon.

Measurement: walk-forward over the last [TEST_DAYS] days, refit every
[STEP_DAYS] days, training only on target days before (block start -
H), so never on a price that was unknown when the forecast was made.
Baselines: copy day K, copy the latest same weekday, the 7-day mean
profile. Gate: kwaliteit.gate per horizon; the zone publishes the
horizons 1..H* that all pass. Band scale chosen on the first half of the
test days, coverage reported on the second half.
"""

from __future__ import annotations

import csv
import datetime as dt
import io
import math
import os
import re
import sys
from dataclasses import dataclass
from zoneinfo import ZoneInfo

from . import bronnen, kwaliteit, licentie

UTC = dt.timezone.utc
H_MAX = 7
TEST_DAYS = 182
STEP_DAYS = 28
WARMUP_DAYS = 42
HISTORY_DAYS = 730
MAX_PLAUSIBLE = 100000.0

METHOD = "vooruit v1 (eigen marktprijzen, relatief niveau, conforme band)"


@dataclass(frozen=True)
class Market:
    zones: tuple
    tz: dt.tzinfo
    unit: str
    source: str          # src line of the files
    licence: str
    bron: str            # entry in kwaliteit.json "bronnen"
    known_ahead: int     # days after today the app already has real prices for
    switch_env: str      # extra OFF switch in app/tool (empty: none)
    key: str = ""        # source in licentie.SOURCES
    datasets: tuple = ()  # what we fetch, for the "herkomst" block


MARKETS = {
    "ON": Market(("ON",), dt.timezone(dt.timedelta(hours=-5)), "CAD/MWh",
                 "Eigen voorspelling SunMoment (geen marktprijs), gemaakt uit: IESO",
                 # Review of the legal review 23-12-2026 (E2): the IESO's
                 # notice first.
                 licentie.IESO_COPYRIGHT + ". Used with IESO's written answer of 7-12-2026; "
                 "bewerkt: eigen voorspelling van SunMoment, geen marktprijs",
                 kwaliteit.SRC_IESO, 1, "", "ieso",
                 ("DAHourlyOntarioZonalPrice (reports-public.ieso.ca)",)),
    "NZ": Market(("NZNI", "NZSI"), ZoneInfo("Pacific/Auckland"), "NZD/MWh",
                 "Eigen voorspelling SunMoment (geen marktprijs), gemaakt uit: Electricity Authority",
                 # Legal review 23-12-2026, section 1.9 (word for word).
                 "CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), Electricity Authority; "
                 "bewerkt: eigen voorspelling, geen marktprijs",
                 kwaliteit.SRC_EA, 0, "", "ea",
                 ("Wholesale/Datasets/DispatchAndPricing/FinalEnergyPrices (OTA2201, BEN2201)",)),
    "AU": Market(("NSW1", "QLD1", "VIC1", "SA1", "TAS1"), dt.timezone(dt.timedelta(hours=10)),
                 "AUD/MWh",
                 "Eigen voorspelling SunMoment (geen marktprijs), gemaakt uit: AEMO",
                 # Legal review 23-12-2026, section 1.9 (word for word).
                 "AEMO material, any purpose with attribution to AEMO; bewerkt: eigen voorspelling, "
                 "geen marktprijs; AEMO keurt deze voorspelling niet goed",
                 kwaliteit.SRC_AEMO, 1, "", "aemo",
                 ("MMSDM monthly archive, table TRADING PRICE (nemweb.com.au)",
                  "Reports/Current/Public_Prices, table DREGION (nemweb.com.au)")),
}
ZONE_MARKET = {z: k for k, m in MARKETS.items() for z in m.zones}

# Market data that must NEVER go into this module (licence register);
# the central fetcher's list (bronnen.check_url) plus NED, which this
# module never uses (not even with PRIJSSCHATTING_GEEN_NED unset).
FORBIDDEN_HOSTS = bronnen.FORBIDDEN_HOSTS + ("ned.nl",)


def local_day_start(tz, day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=tz).astimezone(UTC)


def hourly(points: dict[dt.datetime, float], need: int) -> dict[dt.datetime, float]:
    """Mean per UTC hour of sub-hourly prices keyed by interval START;
    only hours with all [need] intervals."""
    acc: dict[dt.datetime, list[float]] = {}
    for t, v in points.items():
        h = t.replace(minute=0, second=0, microsecond=0)
        acc.setdefault(h, []).append(v)
    return {h: sum(v) / len(v) for h, v in acc.items() if len(v) == need}


# -- Sources ---------------------------------------------------------------

def _get(url: str, fresh: bool = False) -> bytes | None:
    if any(f in url for f in FORBIDDEN_HOSTS):
        raise RuntimeError(f"bron niet toegestaan: {url}")
    import urllib.error
    try:
        return bronnen._cached_get(url, fresh=fresh, tries=3)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def _unzip(raw: bytes) -> bytes:
    """The first file of a zip (NEMWEB serves zipped CSVs), else [raw]."""
    if raw[:2] != b"PK":
        return raw
    import zipfile
    with zipfile.ZipFile(io.BytesIO(raw)) as z:
        names = [n for n in z.namelist() if not n.endswith("/")]
        return z.read(names[0]) if names else b""


def _compact(name: str, url: str, parse, keep: bool) -> dict[str, dict[str, float]]:
    """Downloads [url] and parses it with [parse] (-> {zone: {utc: price}});
    with [keep] only the parsed hourly values are cached (a small JSON in
    the cache, not the raw file: EMI's monthly files hold every node).
    Next to it a small ".meta" file keeps the URL, the SHA-256 of the raw
    answer and when it was fetched, for the run manifest."""
    import json
    path = os.path.join(bronnen.cache_dir(), f"vooruit_{name}.json")
    if keep and os.path.exists(path):
        with open(path, "rb") as fh:
            body = fh.read()
        meta = {}
        if os.path.exists(path + ".meta"):
            with open(path + ".meta", encoding="utf-8") as fh:
                meta = json.load(fh)
        t = meta.get("opgehaald")
        bronnen.note_fetch(url, body, True,
                           dt.datetime.strptime(t, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=UTC)
                           if t else dt.datetime.fromtimestamp(os.path.getmtime(path), UTC),
                           sha256=meta.get("sha256"))
        return json.loads(body)
    if any(f in url for f in FORBIDDEN_HOSTS):
        raise RuntimeError(f"bron niet toegestaan: {url}")
    import hashlib
    import urllib.error
    try:
        raw = bronnen.open_url(url, timeout=300)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return {}
        raise
    sha = hashlib.sha256(raw).hexdigest()
    bronnen.note_fetch(url, raw, False)
    out = {z: {t.strftime("%Y-%m-%dT%H:%M:%SZ"): v for t, v in pts.items()}
           for z, pts in parse(_unzip(raw).decode("utf-8", "replace")).items()}
    if keep:
        tmp = path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump(out, fh, separators=(",", ":"))
        os.replace(tmp, path)
        with open(path + ".meta", "w", encoding="utf-8") as fh:
            json.dump({"url": url, "sha256": sha,
                       "opgehaald": dt.datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")}, fh)
    return out


def _from_compact(d: dict[str, float]) -> dict[dt.datetime, float]:
    return {dt.datetime.strptime(k, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=UTC): v
            for k, v in d.items()}


IESO_DIR = "https://reports-public.ieso.ca/public/DAHourlyOntarioZonalPrice/"


def ieso_parse(xml: str) -> dict[dt.datetime, float]:
    """One IESO day-ahead report -> price per UTC hour start."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    import prijzen_ieso
    day, prices = prijzen_ieso.parse(xml)
    start = prijzen_ieso.day_start_utc(day)
    return {start + dt.timedelta(hours=h - 1): p for h, p in prices.items()}


def ieso_history(today: dt.date) -> dict[str, dict[dt.datetime, float]]:
    """Every day still in the report folder, plus older ones in our cache."""
    out: dict[dt.datetime, float] = {}
    days = set()
    listing = _get(IESO_DIR, fresh=True)
    if listing:
        for m in re.finditer(r"PUB_DAHourlyOntarioZonalPrice_(\d{8})\.xml", listing.decode("utf-8", "replace")):
            days.add(dt.datetime.strptime(m.group(1), "%Y%m%d").date())
    # Older days that left the folder: only from the cache (never refetched).
    for k in range(HISTORY_DAYS):
        d = today - dt.timedelta(days=k)
        url = f"{IESO_DIR}PUB_DAHourlyOntarioZonalPrice_{d:%Y%m%d}.xml"
        path = os.path.join(bronnen.cache_dir(), _key(url))
        if d in days or os.path.exists(path):
            days.add(d)
    for d in sorted(days):
        url = f"{IESO_DIR}PUB_DAHourlyOntarioZonalPrice_{d:%Y%m%d}.xml"
        try:
            raw = _get(url, fresh=(today - d).days <= 2 and d in days)
        except Exception:  # noqa: BLE001 - a missing day stays missing
            continue
        if raw:
            try:
                out.update(ieso_parse(raw.decode("utf-8")))
            except Exception:  # noqa: BLE001
                continue
    return {"ON": out}


def _key(url: str) -> str:
    import hashlib
    return hashlib.sha256(url.encode()).hexdigest()[:32]


EMI_FINAL = "https://www.emi.ea.govt.nz/Wholesale/Datasets/DispatchAndPricing/FinalEnergyPrices/"
NZ_NODES = {"NZNI": "OTA2201", "NZSI": "BEN2201"}


def _col(header: list[str], *names: str) -> int:
    low = [h.strip().lower().replace(" ", "") for h in header]
    for n in names:
        if n.lower() in low:
            return low.index(n.lower())
    raise ValueError(f"kolom ontbreekt: {names}")


def emi_parse(text: str) -> dict[str, dict[dt.datetime, float]]:
    """EMI final energy prices (CSV with a header: TradingDate,
    TradingPeriod, PointOfConnection, DollarsPerMegawattHour) -> per zone,
    price per half-hour START (UTC). Trading period p starts (p - 1) x 30
    minutes after local midnight (46/50 periods on DST days)."""
    rows = list(csv.reader(io.StringIO(text)))
    if not rows:
        return {}
    hd = rows[0]
    i_d = _col(hd, "TradingDate")
    i_p = _col(hd, "TradingPeriod")
    i_n = _col(hd, "PointOfConnection", "Node", "PointOfConnectionCode")
    i_v = _col(hd, "DollarsPerMegawattHour", "Price", "FinalPrice")
    want = {v: k for k, v in NZ_NODES.items()}
    tz = MARKETS["NZ"].tz
    out: dict[str, dict[dt.datetime, float]] = {z: {} for z in NZ_NODES}
    for r in rows[1:]:
        if len(r) <= max(i_d, i_p, i_n, i_v):
            continue
        node = r[i_n].strip()
        if node not in want:
            continue
        try:
            s = r[i_d].strip()
            day = (dt.date.fromisoformat(s) if "-" in s
                   else dt.datetime.strptime(s, "%d/%m/%Y").date())
            p = int(r[i_p])
            v = float(r[i_v])
        except ValueError:
            continue
        if not (1 <= p <= 50) or not math.isfinite(v) or abs(v) > MAX_PLAUSIBLE:
            continue
        t = local_day_start(tz, day) + dt.timedelta(minutes=30 * (p - 1))
        out[want[node]][t] = v
    return out


def emi_history(today: dt.date) -> dict[str, dict[dt.datetime, float]]:
    """Whole past months from ByMonth, this month day by day (hourly
    means of the two half hours).

    Real folder (read 23-12-2026): ByMonth holds 2025-04 .. 2026-11, but
    December 2025 is named "202512_FinalEnergyPrices_incomplete.csv"; a
    month without a monthly file is fetched day by day. The latest day
    is often only there as interim prices ("_I" suffix, declared final
    by 2pm the next business day): used for the last 3 days only, never
    cached."""
    def parse(text):
        return {z: hourly(p, 2) for z, p in emi_parse(text).items()}

    def day(d: dt.date) -> dict:
        part = _compact(f"emi_{d:%Y%m%d}", f"{EMI_FINAL}{d:%Y%m%d}_FinalEnergyPrices.csv",
                        parse, keep=(today - d).days > 3)
        if not part and (today - d).days <= 3:
            part = _compact(f"emi_{d:%Y%m%d}_I", f"{EMI_FINAL}{d:%Y%m%d}_FinalEnergyPrices_I.csv",
                            parse, keep=False)
        return part

    out: dict[str, dict[dt.datetime, float]] = {z: {} for z in NZ_NODES}
    parts = []
    m = (today - dt.timedelta(days=HISTORY_DAYS)).replace(day=1)
    this_month = today.replace(day=1)
    while m < this_month:
        nxt = (m + dt.timedelta(days=32)).replace(day=1)
        part = _compact(f"emi_{m:%Y%m}", f"{EMI_FINAL}ByMonth/{m:%Y%m}_FinalEnergyPrices.csv",
                        parse, keep=True)
        if not part:
            part = _compact(f"emi_{m:%Y%m}_incomplete",
                            f"{EMI_FINAL}ByMonth/{m:%Y%m}_FinalEnergyPrices_incomplete.csv",
                            parse, keep=True)
        if part:
            parts.append(part)
        else:
            d = m
            while d < nxt:
                parts.append(day(d))
                d += dt.timedelta(days=1)
        m = nxt
    d = this_month
    while d < today:
        parts.append(day(d))
        d += dt.timedelta(days=1)
    for part in parts:
        for z, pts in part.items():
            out.setdefault(z, {}).update(_from_compact(pts))
    return out


# AEMO through NEMWEB (nemweb.com.au), AEMO's channel for machines, not
# the website aemo.com.au (its terms say "personal use or as authorised"
# and it sits behind a bot check). Checked on 23-12-2026 that it is the
# same data as the website's PRICE_AND_DEMAND files: the 5-minute RRP of
# November 2026 for SA1 (8640 intervals) and of 22-12-2026 for all five
# regions (1200 intervals) were identical to the cent.
# - Whole past months: the monthly MMSDM archive, table TRADING PRICE
#   (5-minute RRP per region, SETTLEMENTDATE = END of the interval),
#   about 0.7 MB zipped per month, published some days into the next month.
# - The last ~60 days: Reports/Current/Public_Prices, one zip per market
#   day (04:05 .. 04:00 NEM time), table DREGION (the dispatch RRP, the
#   same 5-minute price since five-minute settlement).
NEMWEB = "https://nemweb.com.au"
NEM_MONTH = (NEMWEB + "/Data_Archive/Wholesale_Electricity/MMSDM/{y}/MMSDM_{y}_{m:02d}/"
             "MMSDM_Historical_Data_SQLLoader/DATA/"
             "PUBLIC_ARCHIVE%23TRADINGPRICE%23FILE01%23{y}{m:02d}010000.zip")
NEM_DAILY_DIR = NEMWEB + "/Reports/Current/Public_Prices/"


def nem_parse(text: str) -> dict[str, dict[dt.datetime, float]]:
    """An NEMWEB MMS CSV ("C"/"I"/"D" rows) -> per NEM region, the RRP per
    5-minute START (UTC). Tables TRADING PRICE (rows with INVALIDFLAG 1
    are skipped) and DREGION (only INTERVENTION 0, the pricing run)."""
    nem = MARKETS["AU"].tz
    want = set(MARKETS["AU"].zones)
    head: dict[tuple[str, str], list[str]] = {}
    out: dict[str, dict[dt.datetime, float]] = {}
    for row in csv.reader(io.StringIO(text)):
        if len(row) < 4:
            continue
        key = (row[1], row[2])
        if row[0] == "I":
            head[key] = row[4:]
            continue
        if row[0] != "D" or key not in (("TRADING", "PRICE"), ("DREGION", "")):
            continue
        r = dict(zip(head.get(key, []), row[4:]))
        region = r.get("REGIONID")
        if region not in want:
            continue
        if r.get("INVALIDFLAG", "0") not in ("0", "") or r.get("INTERVENTION", "0") not in ("0", ""):
            continue
        try:
            end = dt.datetime.strptime(r["SETTLEMENTDATE"].strip(), "%Y/%m/%d %H:%M:%S").replace(tzinfo=nem)
            v = float(r["RRP"])
        except (KeyError, ValueError):
            continue
        if math.isfinite(v) and abs(v) <= MAX_PLAUSIBLE:
            out.setdefault(region, {})[(end - dt.timedelta(minutes=5)).astimezone(UTC)] = v
    return out


def aemo_history(today: dt.date) -> dict[str, dict[dt.datetime, float]]:
    """Two years of hourly RRP per NEM region from NEMWEB: monthly
    archives for whole months, the daily Public_Prices files for the
    rest (the current month, and the last month until its archive is out)."""
    def parse(text):
        return {z: hourly(p, 12) for z, p in nem_parse(text).items()}
    out: dict[str, dict[dt.datetime, float]] = {z: {} for z in MARKETS["AU"].zones}

    def add(part):
        for z, pts in part.items():
            if z in out:
                out[z].update(_from_compact(pts))

    listing = _get(NEM_DAILY_DIR, fresh=True) or b""
    daily = {}
    for mt in re.finditer(r"PUBLIC_PRICES_(\d{8})0000_\d{14}\.zip", listing.decode("utf-8", "replace")):
        daily[dt.datetime.strptime(mt.group(1), "%Y%m%d").date()] = mt.group(0)
    this_month = today.replace(day=1)
    m = (today - dt.timedelta(days=HISTORY_DAYS)).replace(day=1)
    while m <= today:
        nxt = (m + dt.timedelta(days=32)).replace(day=1)
        part = {}
        if m < this_month:
            part = _compact(f"nem_maand_{m:%Y%m}", NEM_MONTH.format(y=m.year, m=m.month),
                            parse, keep=True)
        if part:
            add(part)
        else:
            for d, fname in sorted(daily.items()):
                if m <= d < nxt:
                    add(_compact(f"nem_dag_{d:%Y%m%d}", NEM_DAILY_DIR + fname, parse, keep=True))
        m = nxt
    return out


HISTORY = {"ON": ieso_history, "NZ": emi_history, "AU": aemo_history}


# -- Frame and model ---------------------------------------------------------

def day_table(prices: dict[dt.datetime, float], tz):
    """Local day x local hour (0..23) table of hourly prices; an hour
    that occurs twice (DST end) keeps the first, a missing one is NaN."""
    import numpy as np
    import pandas as pd
    if not prices:
        return pd.DataFrame(columns=range(24), dtype=float)
    s = pd.Series(prices, dtype=float).sort_index()
    idx = pd.DatetimeIndex(s.index)
    idx = idx.tz_localize("UTC") if idx.tz is None else idx.tz_convert("UTC")
    loc = idx.tz_convert(tz)
    df = pd.DataFrame({"d": loc.date, "h": loc.hour, "v": s.to_numpy()})
    t = df.drop_duplicates(["d", "h"]).pivot(index="d", columns="h", values="v")
    t = t.reindex(columns=range(24))
    full = pd.date_range(min(t.index), max(t.index), freq="D").date
    t = t.reindex(full)
    t.index = list(full)
    return t.astype(float).where(np.isfinite(t.astype(float)))


def frame(table, hmax: int = H_MAX, extra_days: int = 0):
    """Rows: (target day, hour, h) for h = 1..hmax, features only from
    day K = target - h and before. [extra_days]: also target days after
    the table's last day (for the live forecast)."""
    import numpy as np
    import pandas as pd
    days = list(table.index)
    if not days:
        return pd.DataFrame()
    last = days[-1]
    all_days = days + [last + dt.timedelta(days=i) for i in range(1, extra_days + 1)]
    T = table.reindex(all_days)
    complete = T.notna().sum(axis=1) >= 23
    dmean, dmin, dmax = T.mean(axis=1), T.min(axis=1), T.max(axis=1)
    level7 = dmean.rolling(7, min_periods=5).mean()
    spread28 = pd.Series(T.stack().groupby(level=0).std(), index=T.index).rolling(
        28, min_periods=10).mean()
    prof7 = T.rolling(7, min_periods=5).mean()
    pos = {d: i for i, d in enumerate(all_days)}
    rows = []
    for d in all_days:
        i = pos[d]
        for h in range(1, hmax + 1):
            k = i - h
            if k < 0 or not complete.iloc[k]:
                continue
            wk = i - 7 * math.ceil(h / 7)
            L, G = level7.iloc[k], spread28.iloc[k]
            if not np.isfinite(L) or not np.isfinite(G):
                continue
            G = max(float(G), 5.0)
            for hr in range(24):
                rows.append((d, hr, h, T.iat[i, hr], T.iat[k, hr],
                             T.iat[wk, hr] if wk >= 0 else np.nan, prof7.iat[k, hr],
                             dmean.iloc[k], dmin.iloc[k], dmax.iloc[k], L, G, all_days[k]))
    fr = pd.DataFrame(rows, columns=["day", "hour", "h", "y", "lag_d0", "lag_week", "prof7",
                                     "mean_d0", "min_d0", "max_d0", "L", "G", "known"])
    dd = pd.to_datetime(fr["day"])
    fr["dow"] = dd.dt.dayofweek
    fr["month"] = dd.dt.month
    fr["offday"] = (fr["dow"] >= 5).astype(int)
    return fr


REL = ["lag_d0", "lag_week", "prof7", "mean_d0", "min_d0", "max_d0"]
FEATS = ["hour", "dow", "month", "offday", "h"] + REL


class AheadModel:
    def __init__(self, n: int = 200, seed: int = 1, cover: float = 0.8):
        self.n, self.seed, self.cover = n, seed, cover
        self.m = None
        self.res_q: dict = {}

    @staticmethod
    def X(fr):
        import numpy as np
        cols = []
        for c in FEATS:
            v = fr[c].to_numpy(float)
            if c in REL:
                v = (v - fr["L"].to_numpy(float)) / fr["G"].to_numpy(float)
            cols.append(v)
        return np.column_stack(cols)

    def _fit(self, fr):
        import lightgbm as lgb
        t = (fr["y"].to_numpy(float) - fr["L"].to_numpy(float)) / fr["G"].to_numpy(float)
        return lgb.LGBMRegressor(objective="l1", n_estimators=self.n, learning_rate=0.05,
                                 num_leaves=15, min_child_samples=100, subsample=0.8,
                                 subsample_freq=1, colsample_bytree=0.8,
                                 random_state=self.seed, verbose=-1, n_jobs=1).fit(self.X(fr), t)

    def fit(self, fr):
        import numpy as np
        fr = fr[fr["y"].notna()].sort_values("day")
        days = sorted(fr["day"].unique())
        cut = days[int(len(days) * 0.8)]
        a, b = fr[fr["day"] < cut], fr[fr["day"] >= cut]
        if len(a) > 200 and len(b) > 48:
            m0 = self._fit(a)
            r = (b["y"].to_numpy(float) - self._pred(m0, b)) / b["G"].to_numpy(float)
            lo, hi = (1 - self.cover) / 2, 1 - (1 - self.cover) / 2
            self.res_q["*"] = (np.quantile(r, lo), np.quantile(r, hi))
            for h in sorted(b["h"].unique()):
                rh = r[b["h"].to_numpy() == h]
                if len(rh) >= 100:
                    self.res_q[int(h)] = (np.quantile(rh, lo), np.quantile(rh, hi))
        self.m = self._fit(fr)
        return self

    def _pred(self, m, fr):
        return fr["L"].to_numpy(float) + fr["G"].to_numpy(float) * m.predict(self.X(fr))

    def predict(self, fr):
        return self._pred(self.m, fr)

    def band(self, fr, scale: float = 1.0):
        import numpy as np
        p = self.predict(fr)
        g = fr["G"].to_numpy(float)
        q = [self.res_q.get(int(h), self.res_q.get("*", (np.nan, np.nan))) for h in fr["h"]]
        lo = np.array([x[0] for x in q])
        hi = np.array([x[1] for x in q])
        return p + scale * g * lo, p + scale * g * hi


def walk_forward(fr, test_days: int = TEST_DAYS, step: int = STEP_DAYS, hmax: int = H_MAX,
                 make=AheadModel):
    """Predictions and band for the last [test_days] target days, refit
    every [step] days on target days < block start - hmax (all known at
    every issue moment in the block). Returns the test rows with p, lo,
    hi added (NaN where there was too little to train on)."""
    import numpy as np
    days = sorted(fr["day"].unique())
    if len(days) < WARMUP_DAYS + 7:
        return fr.iloc[0:0].assign(p=[], lo=[], hi=[])
    start = days[max(WARMUP_DAYS, len(days) - test_days)]
    test = fr[fr["day"] >= start].copy()
    test["p"] = np.nan
    test["lo"] = np.nan
    test["hi"] = np.nan
    b = start
    while b <= days[-1]:
        e = b + dt.timedelta(days=step)
        sel = (test["day"] >= b) & (test["day"] < e)
        tr = fr[(fr["day"] < b - dt.timedelta(days=hmax)) & fr["y"].notna()]
        if sel.any() and len(tr["day"].unique()) >= WARMUP_DAYS - hmax:
            m = make().fit(tr)
            part = test[sel]
            test.loc[sel, "p"] = m.predict(part)
            lo, hi = m.band(part)
            test.loc[sel, "lo"] = lo
            test.loc[sel, "hi"] = hi
        b = e
    return test[test["p"].notna()]


def measure(test, hmax: int = H_MAX) -> dict:
    """Per horizon: MAE of the model and of the best baseline, cheapest-3
    overlap of both; band scale on the first half of the test days and
    coverage on the second half; the published horizons 1..H*."""
    import numpy as np
    from .metrics import cheapest_overlap
    out = {"per_h": {}, "test_days": 0}
    test = test[test["y"].notna()]
    if test.empty:
        return out
    days = sorted(test["day"].unique())
    out["test_days"] = len(days)
    out["periode"] = f"{days[0]:%Y-%m} t/m {days[-1]:%Y-%m}"
    # The same in plain words for "getoetst_op" (B1, legal review C8).
    out["periode_tekst"] = kwaliteit.month_span_text(
        dt.date.fromisoformat(str(days[0])[:10]), dt.date.fromisoformat(str(days[-1])[:10]))
    for h in range(1, hmax + 1):
        t = test[test["h"] == h]
        if t.empty:
            continue
        y = t["y"].to_numpy(float)
        key = t["day"].astype(str).to_numpy()
        base = {}
        for b in ("lag_d0", "lag_week", "prof7"):
            pb = t[b].to_numpy(float)
            ok = np.isfinite(pb)
            if ok.mean() > 0.95:
                base[b] = float(np.mean(np.abs(np.where(ok, pb, np.nan) - y)[ok]))
        if not base:
            continue
        bb = min(base, key=base.get)
        idx = np.arange(len(t))
        out["per_h"][h] = {
            "mae": float(np.mean(np.abs(t["p"].to_numpy(float) - y))),
            "mae_base": base[bb], "base": bb,
            "cheap3": cheapest_overlap(y, t["p"].to_numpy(float), key),
            "cheap3_base": cheapest_overlap(y, np.nan_to_num(t[bb].to_numpy(float)), key),
        }
        del idx
    # Published horizons: the longest run 1..H* where every horizon passes
    # the MAE and cheapest-3 parts of the gate.
    hs = []
    for h in range(1, hmax + 1):
        r = out["per_h"].get(h)
        if not r:
            break
        g = {"mae": r["mae"], "mae_base": r["mae_base"], "cheap3": r["cheap3"],
             "cheap3_base": r["cheap3_base"], "band": 0.8, "test_days": out["test_days"]}
        if not kwaliteit.gate(g, analog=False)[0]:
            break
        hs.append(h)
    out["horizons"] = hs
    use = test[test["h"].isin(hs or [1])]
    half = days[len(days) // 2]
    cal, hold = use[use["day"] < half], use[use["day"] >= half]

    def cover(part, s):
        p, lo, hi, y = (part[c].to_numpy(float) for c in ("p", "lo", "hi", "y"))
        a, b = p + s * (lo - p), p + s * (hi - p)
        ok = np.isfinite(a) & np.isfinite(b)
        return float(np.mean((y[ok] >= a[ok]) & (y[ok] <= b[ok]))) if ok.any() else float("nan")

    grid = [round(0.8 + 0.05 * i, 2) for i in range(25)]
    scale = min(grid, key=lambda s: (abs(cover(cal, s) - 0.8), s)) if len(cal) else 1.0
    out["band_scale"] = scale
    out["band"] = cover(hold, scale) if len(hold) else float("nan")
    sel = [out["per_h"][h] for h in (hs or [1]) if h in out["per_h"]]
    if sel:
        out["mae"] = float(np.mean([r["mae"] for r in sel]))
        out["cheap3"] = float(np.mean([r["cheap3"] for r in sel]))
    return out


def gate_entry(zone: str, meas: dict | None, why_missing: str | None = None) -> dict:
    """kwaliteit.json entry of a forecast zone."""
    mk = MARKETS[ZONE_MARKET[zone]]
    if not meas or not meas.get("per_h"):
        return kwaliteit.entry(False, "laag", why_missing or "Nog niet gemeten.", "vooruit",
                               [mk.bron], None, None, None, None)
    hs = meas.get("horizons") or []
    sel = [meas["per_h"][h] for h in (hs or [1]) if h in meas["per_h"]]
    g = {"mae": [r["mae"] for r in sel], "mae_base": [r["mae_base"] for r in sel],
         "cheap3": [r["cheap3"] for r in sel], "cheap3_base": [r["cheap3_base"] for r in sel],
         "band": meas.get("band"), "test_days": meas.get("test_days", 0)}
    ok, sure, why = kwaliteit.gate(g, analog=False)
    if not hs:
        ok = False
        why = why or "Al één dag vooruit niet duidelijk beter dan een simpele vuistregel."
    # B1 (legal review 23-12-2026, C8): no jargon such as "walk-forward".
    span = (f"1 tot {hs[-1]} dagen vooruit" if len(hs) > 1 else "1 dag vooruit")
    period = meas.get("periode_tekst") or meas.get("periode", "")
    tested = (f"de echte prijzen van {zone} zelf, achteraf naast de schatting gelegd"
              + (f", {period}" if period else "") + f", {span}")
    return kwaliteit.entry(ok, sure, why, "vooruit", [mk.bron], tested,
                           meas.get("mae"), meas.get("cheap3"), meas.get("band"))


def provenance(market: str, made: dt.datetime) -> dict:
    """The "herkomst" block of [market]'s files (after its downloads)."""
    mk = MARKETS[market]
    return licentie.herkomst_block("voorspelling, geen marktprijs", METHOD, [
        {"key": mk.key, "datasets": list(mk.datasets),
         "gebruik": "own past market prices of the zone (training and input); no other data"},
    ], made)


def day_file(zone: str, day: dt.date, rows, made: dt.datetime, sure: str,
             herkomst: dict | None = None) -> dict | None:
    """Estimate file of one local market day ([rows]: hour -> (p, lo, hi)),
    in the format of the real files, step 60, or None if an hour misses."""
    mk = MARKETS[ZONE_MARKET[zone]]
    start = local_day_start(mk.tz, day)
    n = int((local_day_start(mk.tz, day + dt.timedelta(days=1)) - start).total_seconds() // 3600)
    vals = []
    for i in range(n):
        hr = (start + dt.timedelta(hours=i)).astimezone(mk.tz).hour
        r = rows.get(hr)
        if r is None or any(v != v or abs(v) > MAX_PLAUSIBLE for v in r):
            return None
        vals.append(r)
    out = {
        "v": 1, "zone": zone, "day": day.isoformat(),
        "start": start.strftime("%Y-%m-%dT%H:%M:%SZ"), "step": 60, "unit": mk.unit,
        "p": [round(r[0], 2) for r in vals],
        "lo": [round(min(r[1], r[0]), 2) for r in vals],
        "hi": [round(max(r[2], r[0]), 2) for r in vals],
        "made": made.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "src": mk.source,
        "lic": licentie.lic_block([mk.key], mk.licence),
        "herkomst": herkomst or provenance(ZONE_MARKET[zone], made),
        "schatting": True,
        "methode": METHOD, "zeker": sure,
        "invoer": [f"eigen prijzen {zone} ({mk.bron.split(' (')[0]})"],
    }
    if mk.key == "ieso":
        # IESO Terms of Use (https://www.ieso.ca/Terms-of-Use): this notice
        # on all reproductions.
        out["copyright"] = licentie.IESO_COPYRIGHT
    return out


def run_zone(zone: str, prices: dict[dt.datetime, float], made: dt.datetime,
             publish: bool = True, herkomst: dict | None = None) -> tuple[dict, dict[str, dict]]:
    """Measures [zone] on its own history and, when it passes the gate,
    forecasts the days after the last complete day that the app has no
    real price for yet. Returns (kwaliteit entry, files by path)."""
    import numpy as np
    mk = MARKETS[ZONE_MARKET[zone]]
    table = day_table(prices, mk.tz)
    complete = table.notna().sum(axis=1) >= 23 if len(table) else []
    if len(table) == 0 or int(complete.sum()) < WARMUP_DAYS + kwaliteit.MIN_TEST_DAYS:
        n = 0 if len(table) == 0 else int(complete.sum())
        return gate_entry(zone, None, f"Te weinig geschiedenis om eerlijk te toetsen ({n} "
                                      f"dagen; minstens {WARMUP_DAYS + kwaliteit.MIN_TEST_DAYS})."), {}
    # The table ends at the last complete day K.
    last = max(d for d, c in zip(table.index, complete) if c)
    table = table.loc[:last]
    fr = frame(table, extra_days=H_MAX)
    meas = measure(walk_forward(fr[fr["day"] <= last]))
    ent = gate_entry(zone, meas)
    if not (ent["gepubliceerd"] and publish):
        return ent, {}
    hs = meas["horizons"]
    m = AheadModel().fit(fr[(fr["day"] <= last) & fr["y"].notna()])
    today = made.astimezone(mk.tz).date()
    first = max(last + dt.timedelta(days=1), today + dt.timedelta(days=mk.known_ahead + 1))
    files = {}
    for h in hs:
        day = last + dt.timedelta(days=h)
        if day < first:
            continue
        part = fr[(fr["day"] == day) & (fr["h"] == h)]
        if len(part) < 24:
            continue
        p = m.predict(part)
        lo, hi = m.band(part, meas["band_scale"])
        rows = {int(hr): (float(a), float(b), float(c))
                for hr, a, b, c in zip(part["hour"], p, lo, hi) if np.isfinite(a)}
        f = day_file(zone, day, rows, made, ent["zeker"], herkomst)
        if f is not None:
            files[f"prijs/v1/schatting/{zone}/{day.isoformat()}.json"] = f
    if not files:
        # Passing the gate only for days the app already has real prices
        # for publishes nothing; kwaliteit.json must then not say "yes".
        n = hs[-1] if hs else 0
        ent = dict(ent, gepubliceerd=False, zeker="laag",
                   waarom_niet=(f"Haalt de toets alleen tot {n} "
                                f"{'dag' if n == 1 else 'dagen'} vooruit; voor die dagen "
                                "heeft de app al de echte prijs, dus geen schatting nodig."))
    return ent, files


def run(markets, made: dt.datetime, history=None) -> tuple[dict, dict, dict]:
    """(kwaliteit entries, files, measurements) for [markets]. A market
    whose history cannot be fetched gets an unpublished entry saying so."""
    history = history or HISTORY
    entries, files, meas = {}, {}, {}
    today = made.date()
    for key in markets:
        mk = MARKETS[key]
        try:
            hist = history[key](today)
        except Exception as e:  # noqa: BLE001 - no history: not published
            print(f"vooruit {key}: geen geschiedenis ({type(e).__name__}: {e})", file=sys.stderr)
            for z in mk.zones:
                entries[z] = gate_entry(z, None, "De geschiedenis van de echte prijzen kon niet "
                                                 "worden opgehaald; dus niet getoetst.")
            continue
        herkomst = provenance(key, made)
        for z in mk.zones:
            ent, fs = run_zone(z, hist.get(z, {}), made, herkomst=herkomst)
            entries[z] = ent
            files.update(fs)
            print(f"vooruit {z}: gepubliceerd={ent['gepubliceerd']} mae={ent['mae_eur_mwh']} "
                  f"band={ent['band_dekking_pct']} {ent['waarom_niet'] or ''}", file=sys.stderr)
    return entries, files, meas
