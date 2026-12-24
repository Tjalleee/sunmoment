"""Tests for app/tool/prijsschatting (our own price estimate). No network:
synthetic tables only.

24 December 2026: the European estimate is gone (Energinet's day-ahead
prices are not under Energinet's open licence, case EDSC0001029); its
model tests went with it. EnerginetUitTest checks that nothing of
Energinet is left.

    python3 -I -B -m unittest discover -s app/tool -p 'prijsschatting_test.py'
    (needs numpy, pandas, scikit-learn, lightgbm:
     app/tool/prijsschatting/requirements.txt)
"""

import datetime as dt
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402
import pandas as pd  # noqa: E402

from prijsschatting import bronnen, metrics, uitvoer, zones  # noqa: E402

try:
    import lightgbm  # noqa: F401
    HAVE_LGBM = True
except ImportError:  # pragma: no cover
    HAVE_LGBM = False

UTC = dt.timezone.utc

# prijzen.yml runs these tests in a job that has PRIJZEN_STOP set (the
# stop list, app/tool/prijzen_stop.py): the tests must not depend on it.
_SAVED_STOP = None


def setUpModule():
    global _SAVED_STOP
    _SAVED_STOP = os.environ.pop("PRIJZEN_STOP", None)


def tearDownModule():
    if _SAVED_STOP is not None:
        os.environ["PRIJZEN_STOP"] = _SAVED_STOP


class BronnenTest(unittest.TestCase):
    def test_workflow_never_uses_ned(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../.github')):
            raise __import__('unittest').SkipTest('needs workflow files that are not in the open export')
        # The workflow that publishes the estimate: no NED secret, no
        # --met-ned (the option is gone), and NED stays switched off.
        wf = os.path.join(HERE, "..", "..", ".github", "workflows", "prijzen.yml")
        with open(wf, encoding="utf-8") as fh:
            text = fh.read()
        self.assertNotIn("NED_API_KEY", text)
        code = "\n".join(line for line in text.splitlines()
                          if not line.strip().startswith("#"))
        self.assertNotIn("--met-ned", code)
        self.assertIn("prijsschatting schat", text)

    def test_cache_dir_is_gitignored(self):
        with open(os.path.join(HERE, "..", "..", ".gitignore"), encoding="utf-8") as fh:
            gi = fh.read()
        self.assertIn(".cache/", gi)


class MetricsTest(unittest.TestCase):
    def test_perfect(self):
        y = np.arange(48, dtype=float) - 10
        s = metrics.scores(y, y, np.repeat([1, 2], 24))
        self.assertEqual(s["mae"], 0)
        self.assertEqual(s["within10"], 1)
        self.assertEqual(s["cheap3"], 1)
        self.assertEqual(s["neg_recall"], 1)

    def test_cheapest_overlap_partial(self):
        y = np.arange(24, dtype=float)
        p = y.copy()
        p[0] = 100  # the cheapest hour estimated dear
        self.assertAlmostEqual(metrics.cheapest_overlap(y, p, np.zeros(24)), 2 / 3)

    def test_nan_ignored(self):
        s = metrics.scores([1, np.nan, 3], [1, 2, np.nan])
        self.assertEqual(s["n"], 1)


class KwaliteitTest(unittest.TestCase):
    from prijsschatting import kwaliteit as K  # noqa: N814

    KEYS = ["gepubliceerd", "zeker", "mae_eur_mwh", "mae_ct_kwh", "top3_goedkoop_pct",
            "band_dekking_pct", "getoetst_op", "methode", "bronnen", "waarom_niet"]

    def test_no_european_zone_is_published(self):
        # 24-12-2026: every European zone not published, with the reason,
        # no sources and no numbers (they came from Energinet's prices).
        self.assertEqual(self.K.published_europe(), ())
        e = self.K.europe_entries()
        self.assertEqual(set(e), set(zones.ESTIMATE_ZONES))
        for z, v in e.items():
            self.assertFalse(v["gepubliceerd"], z)
            self.assertEqual(v["waarom_niet"], self.K.EUROPE_WHY_NOT, z)
            self.assertEqual(v["bronnen"], [], z)
            self.assertIsNone(v["mae_eur_mwh"], z)
            self.assertIsNone(v["getoetst_op"], z)
        self.assertIn("Energinet", self.K.EUROPE_WHY_NOT)
        self.assertIn("24 december 2026", self.K.EUROPE_WHY_NOT)

    def test_gate_rules(self):
        ok = {"mae": [6.0], "mae_base": [7.0], "cheap3": [0.8], "cheap3_base": [0.8],
              "band": 0.8, "test_days": 100}
        self.assertEqual(self.K.gate(ok, analog=True)[:2], (True, "middel"))
        self.assertEqual(self.K.gate({**ok, "mae": [5.0]}, analog=False)[:2], (True, "hoog"))
        self.assertFalse(self.K.gate({**ok, "mae": [6.9]}, analog=True)[0])   # < 5% better
        self.assertFalse(self.K.gate({**ok, "mae": [6.0, 7.1], "mae_base": [7.0, 7.0]},
                                     analog=True)[0])                       # one analog fails
        self.assertFalse(self.K.gate({**ok, "band": 0.70}, analog=True)[0])
        self.assertFalse(self.K.gate({**ok, "band": 0.95}, analog=True)[0])
        self.assertFalse(self.K.gate({**ok, "cheap3": [0.7]}, analog=True)[0])
        self.assertFalse(self.K.gate({**ok, "test_days": 10}, analog=True)[0])
        self.assertFalse(self.K.gate(None, analog=True)[0])

    def test_file_schema_is_stable(self):
        from prijsschatting import vooruit
        ahead = {"ON": vooruit.gate_entry("ON", None, "Te weinig geschiedenis.")}
        doc = self.K.build(dt.date(2026, 12, 23), ahead)
        self.assertEqual(self.K.validate(doc), [])
        self.assertEqual(list(doc), ["versie", "bijgewerkt", "zones", "lic", "herkomst"])
        self.assertEqual(doc["lic"]["licentie"], "CC-BY-4.0")
        # ON's numbers come from IESO prices: its notice is in the credits.
        self.assertTrue(any("Independent Electricity System Operator" in v
                            for v in doc["lic"]["bronvermelding"]))
        self.assertEqual(doc["bijgewerkt"], "2026-12-23")
        for z, e in doc["zones"].items():
            self.assertEqual(list(e), self.KEYS, z)
        self.assertEqual(doc["zones"]["ON"]["methode"], "vooruit")
        with tempfile.TemporaryDirectory() as out:
            rel = self.K.write(doc, out)
            self.assertEqual(rel, "prijs/v1/schatting/kwaliteit.json")
            with open(os.path.join(out, rel), encoding="utf-8") as fh:
                self.assertEqual(json.load(fh), doc)

    def test_validate_catches_mistakes(self):
        doc = self.K.build(dt.date(2026, 12, 23))
        bad = json.loads(json.dumps(doc))
        bad["zones"]["NL"]["zeker"] = "redelijk"
        bad["zones"]["BE"]["waarom_niet"] = None
        bad["zones"]["FR"]["bronnen"] = ["NED"]
        bad["zones"]["PL"]["bronnen"] = ["Energinet (CC BY 4.0)"]
        errs = self.K.validate(bad)
        self.assertTrue(any("NL" in e for e in errs))
        self.assertTrue(any("BE" in e for e in errs))
        self.assertTrue(any("FR" in e for e in errs))
        self.assertTrue(any("PL: Energinet" in e for e in errs))
        # Without any published zone the file needs no credits (none
        # are behind it), but a published zone without sources is wrong.
        self.assertEqual(self.K.validate(doc), [])
        pub = json.loads(json.dumps(doc))
        pub["zones"]["NL"].update(gepubliceerd=True, waarom_niet=None, mae_eur_mwh=1.0,
                                  mae_ct_kwh=0.1, top3_goedkoop_pct=80,
                                  band_dekking_pct=80, getoetst_op="x")
        self.assertTrue(any("NL: bronnen" in e for e in self.K.validate(pub)))
        nolic = json.loads(json.dumps(doc))
        del nolic["lic"]["geen_goedkeuring"]
        self.assertIn("lic onvolledig", self.K.validate(nolic))



def _price_series(days, tz, seed=0, start="2025-01-01"):
    """Hourly prices with a daily and weekly shape, a slow level drift and
    noise, keyed by UTC hour start."""
    rng = np.random.default_rng(seed)
    idx = pd.date_range(start, periods=24 * days, freq="h", tz="UTC")
    loc = idx.tz_convert(tz)
    level = 60 + 20 * np.sin(np.arange(len(idx)) / (24 * 40))
    v = (level + 25 * np.sin(2 * np.pi * (loc.hour - 7) / 24) - 10 * (loc.dayofweek >= 5)
         + rng.normal(0, 4, len(idx)))
    return {t.to_pydatetime(): float(x) for t, x in zip(idx, v)}


class VooruitTest(unittest.TestCase):
    from prijsschatting import vooruit as V  # noqa: N814

    def test_emi_csv(self):
        text = ("TradingDate,TradingPeriod,PointOfConnection,DollarsPerMegawattHour\n"
                "2026-04-05,1,OTA2201,100.5\n2026-04-05,2,OTA2201,101.5\n"
                "2026-04-05,50,BEN2201,90\n2026-04-05,1,HAY2201,999\n"
                "05/04/2026,3,OTA2201,102\n")
        out = self.V.emi_parse(text)
        self.assertEqual(set(out), {"NZNI", "NZSI"})
        ni = out["NZNI"]
        # 5 April 2026: NZDT ends; local midnight is 11:00 UTC the day before.
        t0 = dt.datetime(2026, 4, 4, 11, tzinfo=UTC)
        self.assertEqual(ni[t0], 100.5)
        self.assertEqual(ni[t0 + dt.timedelta(minutes=60)], 102.0)
        self.assertEqual(len(out["NZSI"]), 1)
        self.assertNotIn(999.0, ni.values())
        h = self.V.hourly(ni, 2)
        self.assertEqual(h, {t0: 101.0})

    def test_nemweb_csv(self):
        # MMS rows as NEMWEB writes them: TRADING PRICE (monthly archive)
        # and DREGION (Public_Prices). SETTLEMENTDATE is the END of the
        # interval, NEM time (UTC+10).
        hd_t = ("I,TRADING,PRICE,3,SETTLEMENTDATE,RUNNO,REGIONID,PERIODID,RRP,EEP,"
                "INVALIDFLAG,LASTCHANGED")
        hd_d = "I,DREGION,,3,SETTLEMENTDATE,RUNNO,REGIONID,INTERVENTION,RRP,EEP"
        rows = ["C,SETP.WORLD,DVD_TRADINGPRICE,AEMO,PUBLIC,2026/12/08,10:14:18,1,MONTHLY_ARCHIVE,1",
                hd_t]
        for i in range(1, 13):
            end = f"2026/12/01 00:{5 * i:02d}:00" if i < 12 else "2026/12/01 01:00:00"
            rows.append(f'D,TRADING,PRICE,3,"{end}",1,NSW1,{i},{10 * i},0,0,"x"')
        rows.append('D,TRADING,PRICE,3,"2026/12/01 00:05:00",1,SA1,1,999,0,1,"x"')  # invalid
        rows.append('D,TRADING,PRICE,3,"2026/12/01 00:05:00",1,XYZ1,1,5,0,0,"x"')   # no region
        rows.append(hd_d)
        rows.append('D,DREGION,,3,"2026/12/02 04:05:00",1,VIC1,0,-40.5,0')
        rows.append('D,DREGION,,3,"2026/12/02 04:05:00",1,VIC1,1,700,0')  # intervention run
        rows.append("C,END OF REPORT,20")
        out = self.V.nem_parse("\n".join(rows))
        self.assertEqual(set(out), {"NSW1", "VIC1"})
        pts = out["NSW1"]
        self.assertIn(dt.datetime(2026, 11, 30, 14, 0, tzinfo=UTC), pts)
        h = self.V.hourly(pts, 12)
        self.assertEqual(h, {dt.datetime(2026, 11, 30, 14, tzinfo=UTC): 65.0})
        self.assertEqual(self.V.hourly(dict(list(pts.items())[:11]), 12), {})
        self.assertEqual(out["VIC1"], {dt.datetime(2026, 12, 1, 18, 0, tzinfo=UTC): -40.5})

    def test_aemo_history_from_nemweb_only(self):
        # Months from the MMSDM archive, the rest (current month, and a
        # month whose archive is not out yet) from the daily files; only
        # nemweb.com.au is asked, never aemo.com.au.
        import zipfile

        def zipped(lines):
            b = io.BytesIO()
            with zipfile.ZipFile(b, "w") as z:
                z.writestr("X.CSV", "\n".join(lines))
            return b.getvalue()

        def day_rows(table, day, value):
            hd = ("I,TRADING,PRICE,3,SETTLEMENTDATE,RUNNO,REGIONID,PERIODID,RRP,EEP,INVALIDFLAG"
                  if table == "T" else "I,DREGION,,3,SETTLEMENTDATE,RUNNO,REGIONID,INTERVENTION,RRP")
            rows = [hd]
            start = dt.datetime(day.year, day.month, day.day, 1)
            for i in range(1, 13):
                t = (start + dt.timedelta(minutes=5 * i)).strftime("%Y/%m/%d %H:%M:%S")
                rows.append(f'D,TRADING,PRICE,3,"{t}",1,QLD1,{i},{value},0,0' if table == "T"
                            else f'D,DREGION,,3,"{t}",1,QLD1,0,{value}')
            return rows

        today = dt.date(2026, 12, 23)
        listing = ('<A HREF="/Reports/Current/Public_Prices/PUBLIC_PRICES_202611200000_20261121040501.zip">'
                   '<A HREF="/Reports/Current/Public_Prices/PUBLIC_PRICES_202612220000_20261223040501.zip">')
        asked = []

        class R(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        def fake_open(req, timeout=0):
            import urllib.error
            url = req.full_url
            asked.append(url)
            if url.endswith("/Public_Prices/"):
                return R(listing.encode())
            if "MMSDM_2026_10" in url:
                return R(zipped(day_rows("T", dt.date(2026, 10, 3), 11)))
            if "PUBLIC_PRICES_20261120" in url:
                return R(zipped(day_rows("D", dt.date(2026, 11, 20), 22)))
            if "PUBLIC_PRICES_20261222" in url:
                return R(zipped(day_rows("D", dt.date(2026, 12, 22), 33)))
            raise urllib.error.HTTPError(url, 404, "nf", {}, None)

        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}), \
                mock.patch.object(bronnen._OPENER, "open", side_effect=fake_open):
            out = self.V.aemo_history(today)
        self.assertEqual(sorted(set(out["QLD1"].values())), [11.0, 22.0, 33.0])
        self.assertTrue(asked)
        self.assertTrue(all(u.startswith("https://nemweb.com.au/") for u in asked), asked)
        self.assertTrue(any("PUBLIC_ARCHIVE%23TRADINGPRICE%23FILE01%23202610010000.zip" in u
                            for u in asked))

    def test_real_nemweb_file_equals_aemo_website(self):
        """Real NEMWEB excerpt (Reports/Current/Public_Prices, market days
        30-11 and 1-12-2026, table DREGION, NSW1 rows, first 9 columns),
        fetched 23-12-2026, against the real excerpt of the website file
        PRICE_AND_DEMAND_202612_NSW1.csv (fetched the same day): the same
        5-minute prices, so NEMWEB replaces the website (legal review)."""
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', 'test/fixtures/aemo_price_and_demand_202612_NSW1_cut.csv')):
            raise __import__('unittest').SkipTest('needs test/fixtures/aemo_price_and_demand_202612_NSW1_cut.csv, which is not in the open export')
        fix = os.path.join(HERE, "..", "test", "fixtures")
        with open(os.path.join(fix, "nemweb_public_prices_20261201_NSW1_cut.csv"),
                  encoding="utf-8") as fh:
            pts = self.V.nem_parse(fh.read())["NSW1"]
        self.assertEqual(len(pts), 288)
        h = self.V.hourly(pts, 12)
        self.assertEqual(len(h), 24)
        t0 = dt.datetime(2026, 11, 30, 14, tzinfo=UTC)   # 00:00 NEM time on 1-12
        self.assertEqual(min(h), t0)
        self.assertEqual(max(h), t0 + dt.timedelta(hours=23))
        nem = self.V.MARKETS["AU"].tz
        with open(os.path.join(fix, "aemo_price_and_demand_202612_NSW1_cut.csv"),
                  encoding="utf-8") as fh:
            rows = [r.split(",") for r in fh.read().strip().splitlines()[1:]]
        n = 0
        for r in rows:
            end = dt.datetime.strptime(r[1], "%Y/%m/%d %H:%M:%S").replace(tzinfo=nem)
            start = (end - dt.timedelta(minutes=5)).astimezone(UTC)
            self.assertAlmostEqual(pts[start], float(r[3]), delta=0.006, msg=r[1])
            n += 1
        self.assertEqual(n, 288)

    def test_real_emi_file(self):
        """Real excerpt (header + OTA2201, BEN2201, HAY2201) of
        20261220_FinalEnergyPrices.csv, fetched 23-12-2026."""
        with open(os.path.join(HERE, "..", "test", "fixtures",
                               "emi_final_prices_20261220_cut.csv"), encoding="utf-8") as fh:
            text = fh.read()
        out = self.V.emi_parse(text)
        self.assertEqual({z: len(v) for z, v in out.items()}, {"NZNI": 48, "NZSI": 48})
        t0 = dt.datetime(2026, 12, 19, 11, tzinfo=UTC)   # midnight NZDT on 20-12
        first = [r.split(",") for r in text.splitlines()
                 if r.startswith("2026-12-20,1,OTA2201,")][0]
        self.assertEqual(out["NZNI"][t0], float(first[3]))
        self.assertEqual(len(self.V.hourly(out["NZSI"], 2)), 24)

    def test_emi_history_falls_back(self):
        """ByMonth missing -> "_incomplete" monthly file; the latest days
        may only exist as interim prices ("_I"), never cached."""
        asked = []

        def fake(name, url, parse, keep):
            asked.append((url.rsplit("/", 1)[-1], keep))
            if url.endswith("202611_FinalEnergyPrices.csv") or url.endswith("_I.csv") \
                    or "_incomplete" in url or url.endswith("20261201_FinalEnergyPrices.csv"):
                return {"NZNI": {}, "NZSI": {}}
            return {}

        with mock.patch.object(self.V, "_compact", side_effect=fake), \
                mock.patch.object(self.V, "HISTORY_DAYS", 40):
            self.V.emi_history(dt.date(2026, 12, 3))
        names = dict(asked)
        self.assertIn("202611_FinalEnergyPrices.csv", names)
        self.assertNotIn("202611_FinalEnergyPrices_incomplete.csv", names)
        self.assertIn("202610_FinalEnergyPrices_incomplete.csv", names)
        self.assertNotIn("20261015_FinalEnergyPrices.csv", names)
        self.assertNotIn("20261201_FinalEnergyPrices_I.csv", names)
        self.assertIs(names["20261202_FinalEnergyPrices_I.csv"], False)

    def test_ieso_xml(self):
        hours = "".join(f"<HourlyPriceComponents><PricingHour>{h}</PricingHour>"
                        f"<ZonalPrice>{20 + h}</ZonalPrice></HourlyPriceComponents>"
                        for h in range(1, 25))
        xml = ('<Document xmlns="http://www.ieso.ca/schema"><DocBody>'
               f"<DeliveryDate>2026-12-01</DeliveryDate>{hours}</DocBody></Document>")
        out = self.V.ieso_parse(xml)
        self.assertEqual(len(out), 24)
        self.assertEqual(out[dt.datetime(2026, 12, 1, 5, tzinfo=UTC)], 21.0)

    def test_forbidden_sources_refused(self):
        for url in ("https://www.jepx.jp/x.csv", "https://oasis.caiso.com/x",
                    "https://api.ned.nl/v1/x"):
            with self.assertRaises(RuntimeError):
                self.V._get(url)

    def test_features_use_no_price_after_the_last_known_day(self):
        tz = self.V.MARKETS["ON"].tz
        prices = _price_series(60, tz)
        t = self.V.day_table(prices, tz)
        fr = self.V.frame(t)
        later = dict(prices)
        days = sorted(t.index)
        k = days[40]
        for ts in list(later):
            if ts.astimezone(tz).date() > k:
                later[ts] = later[ts] + 500.0
        fr2 = self.V.frame(self.V.day_table(later, tz))
        cols = ["lag_d0", "lag_week", "prof7", "mean_d0", "min_d0", "max_d0", "L", "G"]
        a = fr[fr["known"] <= k].set_index(["day", "hour", "h"])[cols]
        b = fr2[fr2["known"] <= k].set_index(["day", "hour", "h"])[cols]
        pd.testing.assert_frame_equal(a, b)

    def test_walk_forward_trains_only_on_known_days(self):
        tz = self.V.MARKETS["ON"].tz
        fr = self.V.frame(self.V.day_table(_price_series(120, tz), tz))
        seen = []

        class M:
            def fit(self, tr):
                seen.append(tr["day"].max())
                return self

            def predict(self, part):
                self.first = part["day"].min()
                seen[-1] = (seen[-1], part["day"].min(), part["known"].min())
                return np.zeros(len(part))

            def band(self, part, scale=1.0):
                z = np.zeros(len(part))
                return z - 1, z + 1

        te = self.V.walk_forward(fr, make=M)
        self.assertFalse(te.empty)
        for last_train, first_test, first_known in seen:
            self.assertLess(last_train, first_test)
            self.assertLessEqual(last_train, first_known)

    @unittest.skipUnless(HAVE_LGBM, "lightgbm")
    def test_measure_and_gate_on_a_predictable_market(self):
        tz = self.V.MARKETS["ON"].tz
        prices = _price_series(150, tz)
        made = dt.datetime(2025, 5, 31, 20, tzinfo=UTC)
        ent, files = self.V.run_zone("ON", prices, made)
        self.assertEqual(list(ent), KwaliteitTest.KEYS)
        self.assertEqual(ent["methode"], "vooruit")
        self.assertIsNotNone(ent["mae_eur_mwh"])
        # A market with a clear daily/weekly shape and a drifting level:
        # the model beats the rules of thumb and passes the gate.
        self.assertTrue(ent["gepubliceerd"], ent["waarom_niet"])
        if ent["gepubliceerd"]:
            self.assertTrue(files)
            for rel, f in files.items():
                self.assertTrue(rel.startswith("prijs/v1/schatting/ON/"))
                self.assertIs(f["schatting"], True)
                self.assertEqual(f["unit"], "CAD/MWh")
                self.assertIn("IESO", f["src"])
                self.assertEqual(len(f["p"]), 24)
                self.assertTrue(all(lo <= p <= hi for lo, p, hi in zip(f["lo"], f["p"], f["hi"])))
                # never a day the app already has a real price for
                self.assertGreater(f["day"], "2025-06-01")
        else:
            self.assertEqual(files, {})
            self.assertTrue(ent["waarom_niet"])

    def test_too_little_history_is_not_published(self):
        tz = self.V.MARKETS["NZ"].tz
        ent, files = self.V.run_zone("NZNI", _price_series(30, tz),
                                     dt.datetime(2025, 2, 1, tzinfo=UTC))
        self.assertFalse(ent["gepubliceerd"])
        self.assertIn("geschiedenis", ent["waarom_niet"])
        self.assertEqual(files, {})
        self.assertEqual(ent["bronnen"], [self.V.MARKETS["NZ"].bron])

    def test_unreachable_history_gives_honest_entries(self):
        def boom(today):
            raise OSError("geblokkeerd")
        with mock.patch("sys.stderr"):
            ent, files, _ = self.V.run(["AU"], dt.datetime(2026, 12, 23, tzinfo=UTC),
                                       history={"AU": boom})
        self.assertEqual(set(ent), {"NSW1", "QLD1", "VIC1", "SA1", "TAS1"})
        self.assertTrue(all(not e["gepubliceerd"] and e["mae_eur_mwh"] is None
                            for e in ent.values()))
        self.assertEqual(files, {})

    @unittest.skipUnless(HAVE_LGBM, "lightgbm missing")
    def test_gate_only_for_known_days_is_not_published(self):
        """VIC1 and TAS1 on 23-12-2026: the gate passes for 1-2 days ahead,
        but the app already has the real NEM prices for those days, so no
        file; kwaliteit.json must then say "not published" with the reason."""
        tz = self.V.MARKETS["AU"].tz
        made = dt.datetime(2026, 12, 23, 6, tzinfo=UTC)
        prices = _price_series(120, tz, start="2026-08-24")
        prices = {t: v for t, v in prices.items() if t.astimezone(tz).date() < dt.date(2026, 12, 23)}
        r = {"mae": 8.0, "mae_base": 10.0, "base": "prof7", "cheap3": 0.5, "cheap3_base": 0.5}
        meas = {"per_h": {1: r, 2: r}, "test_days": 60, "periode": "2026-10 t/m 2026-12",
                "horizons": [1, 2], "band_scale": 1.0, "band": 0.8, "mae": 8.0, "cheap3": 0.5}
        with mock.patch.object(self.V, "measure", return_value=meas), \
                mock.patch.object(self.V, "walk_forward", return_value=None):
            ent, files = self.V.run_zone("VIC1", prices, made)
        self.assertEqual(files, {})
        self.assertFalse(ent["gepubliceerd"])
        self.assertEqual(ent["zeker"], "laag")
        self.assertIn("2 dagen", ent["waarom_niet"])
        self.assertEqual(ent["mae_eur_mwh"], 8.0)

    def test_history_months_cached_compactly(self):
        rows = ["I,TRADING,PRICE,3,SETTLEMENTDATE,RUNNO,REGIONID,PERIODID,RRP,EEP,INVALIDFLAG"] + [
            f'D,TRADING,PRICE,3,"2026/11/01 {(5 * i) // 60:02d}:{(5 * i) % 60:02d}:00",1,SA1,{i},{i},0,0'
            for i in range(1, 25)]
        body = "\n".join(rows).encode()

        class R(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        url = "https://nemweb.com.au/x.zip"
        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}), \
                mock.patch.object(bronnen._OPENER, "open", return_value=R(body)) as net, \
                mock.patch.object(bronnen, "RUN_LOG", []):
            parse = lambda t: {"SA1": self.V.hourly(self.V.nem_parse(t)["SA1"], 12)}  # noqa: E731
            a = self.V._compact("nem_maand_202611", url, parse, keep=True)
            b = self.V._compact("nem_maand_202611", url, parse, keep=True)
            self.assertEqual(net.call_count, 1)
            self.assertEqual(a, b)
            self.assertEqual(len(a["SA1"]), 2)
            files = sorted(os.listdir(d))
            self.assertEqual(files, ["vooruit_nem_maand_202611.json",
                                     "vooruit_nem_maand_202611.json.meta"])
            # The manifest keeps the SHA-256 of the raw answer, also from the cache.
            import hashlib
            sha = hashlib.sha256(body).hexdigest()
            self.assertEqual([e["sha256"] for e in bronnen.RUN_LOG], [sha, sha])
            self.assertEqual([e["uit_cache"] for e in bronnen.RUN_LOG], [False, True])

    def test_dst_day_files(self):
        nz = self.V.MARKETS["NZ"].tz
        rows = {h: (1.0, 0.0, 2.0) for h in range(24)}
        made = dt.datetime(2026, 4, 1, tzinfo=UTC)
        self.assertEqual(len(self.V.day_file("NZNI", dt.date(2026, 4, 5), rows, made, "middel")["p"]), 25)
        self.assertEqual(len(self.V.day_file("NZNI", dt.date(2026, 9, 27), rows, made, "middel")["p"]), 23)
        del rows[5]
        self.assertIsNone(self.V.day_file("NZNI", dt.date(2026, 6, 1), rows, made, "middel"))

    def test_no_jepx_market(self):
        self.assertNotIn("JP", " ".join(self.V.ZONE_MARKET))
        self.assertEqual(set(self.V.MARKETS), {"ON", "NZ", "AU"})


class WorkflowQualityTest(unittest.TestCase):
    def test_workflow_publishes_quality_file_and_gated_zones(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../.github')):
            raise __import__('unittest').SkipTest('needs workflow files that are not in the open export')
        wf = os.path.join(HERE, "..", "..", ".github", "workflows", "prijzen.yml")
        with open(wf, encoding="utf-8") as fh:
            text = fh.read()
        self.assertIn("--kwaliteit", text)
        self.assertIn("--vooruit", text)
        self.assertIn("./prijs/v1/schatting/kwaliteit.json)", text)
        self.assertNotIn("--zonder-poort", text)
        # The JEPX mirror may run in the price job (product decision 23-12-2026,
        # after JEPX's answer), but never in the estimate jobs.
        start = text.index("\n  schatting:\n")
        end = text.index("\n  schatting-melding:\n")
        self.assertNotIn("JEPX_MIRROR_OK: ", text[start:end])


class HostWhitelistTest(unittest.TestCase):
    """Legal review 23-12-2026, section 2.3: a whitelist in the central
    fetcher, not only a blacklist."""

    def test_only_listed_hosts(self):
        for url in ("https://reports-public.ieso.ca/public/DAHourlyOntarioZonalPrice/",
                    "https://www.emi.ea.govt.nz/Wholesale/x.csv",
                    "https://emidatasets.blob.core.windows.net/publicdata/x.csv",
                    "https://nemweb.com.au/Reports/Current/Public_Prices/"):
            self.assertEqual(bronnen.check_url(url), url)
        for url in ("https://transparency.entsoe.eu/api", "https://www.epexspot.com/x",
                    "https://www.nordpoolgroup.com/x", "https://www.eex.com/x",
                    "https://api.energy-charts.info/price", "https://www.jepx.jp/x.csv",
                    "https://aemo.com.au/aemo/data/nem/priceanddemand/x.csv",
                    "https://www.aemo.com.au/x", "http://api.energidataservice.dk/x",
                    "https://api.energidataservice.dk/dataset/DayAheadPrices",
                    "https://api.energidataservice.dk/dataset/Forecasts_Hour",
                    "https://www.smard.de/app/chart_data/411/DE/index_hour.json",
                    "https://api.ned.nl/v1/utilizations",
                    "https://api.energidataservice.dk.example.com/x",
                    "https://example.com/?https://api.energidataservice.dk/"):
            with self.assertRaises(bronnen.HostNotAllowed, msg=url):
                bronnen.check_url(url)

    def test_every_source_constant_is_allowed(self):
        from prijsschatting import vooruit
        for url in (vooruit.IESO_DIR, vooruit.EMI_FINAL, vooruit.NEM_DAILY_DIR,
                    vooruit.NEM_MONTH.format(y=2026, m=11)):
            bronnen.check_url(url)

    def test_fetcher_refuses_before_any_network(self):
        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}), \
                mock.patch.object(bronnen._OPENER, "open") as net, \
                mock.patch("urllib.request.urlopen") as raw:
            with self.assertRaises(bronnen.HostNotAllowed):
                bronnen._cached_get("https://transparency.entsoe.eu/api?documentType=A44")
            with self.assertRaises(bronnen.HostNotAllowed):
                bronnen.open_url("https://www.epexspot.com/x")
            net.assert_not_called()
            raw.assert_not_called()
            self.assertEqual(os.listdir(d), [])

    def test_redirect_to_other_host_refused(self):
        import urllib.request
        h = bronnen._CheckedRedirect()
        req = urllib.request.Request("https://www.emi.ea.govt.nz/x.csv")
        with self.assertRaises(bronnen.HostNotAllowed):
            h.redirect_request(req, None, 302, "Found", {}, "https://evil.example.com/x.csv")
        ok = h.redirect_request(req, None, 302, "Found", {},
                                "https://emidatasets.blob.core.windows.net/publicdata/x.csv")
        self.assertEqual(ok.full_url, "https://emidatasets.blob.core.windows.net/publicdata/x.csv")

    def test_honest_user_agent(self):
        import importlib
        agents = [bronnen.AGENT] + [importlib.import_module(m).AGENT for m in
                                    ("prijzen", "prijzen_ieso", "prijzen_nem", "prijzen_nz",
                                     "prijzen_jepx", "prijzen_nl")]
        for a in agents:
            self.assertIn("SunMoment", a)
            self.assertIn("https://sunmoment.earth", a)
            self.assertNotIn("research", a.lower())
            self.assertNotIn("@", a)


class ForbiddenHostsTest(unittest.TestCase):
    """Legal review 23-12-2026, section 1.4 and 8.1 #13: the forbidden list
    also in the central fetcher (bronnen.check_url, so _cached_get, open_url
    and every redirect), before the whitelist and before the cache."""

    def test_forbidden_names_refused_even_if_whitelisted(self):
        with mock.patch.object(bronnen, "ALLOWED_HOSTS",
                               bronnen.ALLOWED_HOSTS | {"api.energy-charts.info",
                                                        "www.jepx.jp"}):
            for url in ("https://api.energy-charts.info/price", "https://www.jepx.jp/x.csv"):
                with self.assertRaises(bronnen.HostNotAllowed, msg=url):
                    bronnen.check_url(url)

    def test_cached_copy_of_a_forbidden_source_is_never_read(self):
        import hashlib
        url = "https://www.jepx.jp/market/x.csv"
        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}), \
                mock.patch.object(bronnen, "ALLOWED_HOSTS",
                                  bronnen.ALLOWED_HOSTS | {"www.jepx.jp"}):
            key = hashlib.sha256(url.encode()).hexdigest()[:32]
            with open(os.path.join(bronnen.cache_dir(), key), "wb") as fh:
                fh.write(b"old copy")
            with self.assertRaises(bronnen.HostNotAllowed):
                bronnen._cached_get(url)

    def test_vooruit_uses_the_same_list_plus_ned(self):
        from prijsschatting import vooruit
        for f in bronnen.FORBIDDEN_HOSTS:
            self.assertIn(f, vooruit.FORBIDDEN_HOSTS)
        self.assertIn("ned.nl", vooruit.FORBIDDEN_HOSTS)
        # Since 24-12-2026 NED and Energinet are on the central list too.
        self.assertIn("ned.nl", bronnen.FORBIDDEN_HOSTS)
        self.assertIn("energidataservice.dk", bronnen.FORBIDDEN_HOSTS)


class LegalReviewTextsTest(unittest.TestCase):
    """Legal review 23-12-2026: the licence texts of section 1.9 word for
    word, with the licence link, and "getoetst_op" in plain words (C8)."""

    CC = "https://creativecommons.org/licenses/by/4.0/"

    def test_licence_texts_with_link(self):
        from prijsschatting import vooruit
        self.assertEqual(vooruit.MARKETS["NZ"].licence,
                         "CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), Electricity "
                         "Authority; bewerkt: eigen voorspelling, geen marktprijs")
        self.assertEqual(vooruit.MARKETS["AU"].licence,
                         "AEMO material, any purpose with attribution to AEMO; bewerkt: eigen "
                         "voorspelling, geen marktprijs; AEMO keurt deze voorspelling niet goed")
        import prijzen_nz
        self.assertEqual(prijzen_nz.LICENCE,
                         "CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), Electricity "
                         "Authority; bewerkt (één bestand per eiland en dag)")
        rows = {hr: (30.0, 20.0, 40.0) for hr in range(24)}
        made = dt.datetime(2026, 12, 20, 13, 0, tzinfo=UTC)
        nz = vooruit.day_file("NZNI", dt.date(2026, 12, 22), rows, made, "middel")
        self.assertIn(self.CC, nz["lic"]["samenvatting"])

    def test_ieso_notice_first_and_exchanges_forbidden(self):
        # Review of the legal review (E2, E5).
        from prijsschatting import licentie, vooruit
        import prijzen_ieso
        self.assertTrue(prijzen_ieso.LICENCE.startswith(licentie.IESO_COPYRIGHT))
        self.assertTrue(vooruit.MARKETS["ON"].licence.startswith(licentie.IESO_COPYRIGHT))
        for f in ("nordpoolgroup.com", "epexspot.com", "eex.com", "eex-group.com"):
            self.assertIn(f, bronnen.FORBIDDEN_HOSTS)
            self.assertIn(f, vooruit.FORBIDDEN_HOSTS)

    def test_tested_on_in_plain_words(self):
        from prijsschatting import kwaliteit
        self.assertEqual(kwaliteit.month_span_text(dt.date(2024, 7, 1), dt.date(2026, 12, 20)),
                         "juli 2024 tot december 2026")
        from prijsschatting import vooruit
        meas = {"per_h": {1: {"mae": 1.0, "mae_base": 2.0, "cheap3": 0.4, "cheap3_base": 0.4},
                          2: {"mae": 1.0, "mae_base": 2.0, "cheap3": 0.4, "cheap3_base": 0.4}},
                "horizons": [1, 2], "test_days": 300, "band": 0.8, "mae": 1.0, "cheap3": 0.4,
                "periode": "2024-07 t/m 2026-12", "periode_tekst": "juli 2024 tot december 2026"}
        t = vooruit.gate_entry("NSW1", meas)["getoetst_op"]
        self.assertEqual(t, "de echte prijzen van NSW1 zelf, achteraf naast de schatting gelegd, "
                            "juli 2024 tot december 2026, 1 tot 2 dagen vooruit")
        self.assertNotIn("walk-forward", t)


class LicenceAndProvenanceTest(unittest.TestCase):
    MADE = dt.datetime(2026, 6, 1, 12, tzinfo=UTC)

    def test_input_digest_follows_the_inputs(self):
        with mock.patch.object(bronnen, "RUN_LOG", []):
            bronnen.note_fetch("https://www.emi.ea.govt.nz/a", b"1", False)
            a = bronnen.input_digest(["www.emi.ea.govt.nz"])
            bronnen.note_fetch("https://nemweb.com.au/b", b"2", False)
            self.assertEqual(bronnen.input_digest(["www.emi.ea.govt.nz"]), a)
            bronnen.note_fetch("https://www.emi.ea.govt.nz/c", b"3", False)
            b = bronnen.input_digest(["www.emi.ea.govt.nz"])
        self.assertNotEqual(a["sha256"], b["sha256"])
        self.assertEqual((a["bestanden"], b["bestanden"]), (1, 2))

    def test_ahead_files_credit_their_source(self):
        from prijsschatting import vooruit
        rows = {h: (30.0, 20.0, 40.0) for h in range(24)}
        on = vooruit.day_file("ON", dt.date(2026, 6, 2), rows, self.MADE, "middel")
        self.assertEqual(on["copyright"], licentie_mod().IESO_COPYRIGHT)
        self.assertIn("Copyright © 2004-2026 Independent Electricity System Operator",
                      on["copyright"])
        self.assertIn("Terms of Use", on["copyright"])
        self.assertTrue(any("Independent Electricity System Operator" in v
                            for v in on["lic"]["bronvermelding"]))
        au = vooruit.day_file("NSW1", dt.date(2026, 6, 2), rows, self.MADE, "middel")
        self.assertIn("AEMO endorses neither", " ".join(au["lic"]["bronvermelding"]))
        self.assertNotIn("copyright", au)
        nz = vooruit.day_file("NZNI", dt.date(2026, 6, 2), rows, self.MADE, "middel")
        self.assertIn("Electricity Authority", " ".join(nz["lic"]["bronvermelding"]))
        # Legal review 23-12-2026, sections 1.0, 1.5, 1.9: the CC BY source
        # (EA) keeps its licence link; AEMO is credited as AEMO's own
        # permission, not as CC BY; every file carries the sources'
        # warranty disclaimers and adds no restriction to their data.
        cc = "https://creativecommons.org/licenses/by/4.0/"
        self.assertIn(cc, " ".join(nz["lic"]["bronvermelding"]))
        self.assertNotIn(cc, " ".join(au["lic"]["bronvermelding"]))
        self.assertEqual(au["herkomst"]["bronnen"][0]["licentie"],
                         "AEMO material, any purpose with attribution to AEMO")
        self.assertEqual(nz["herkomst"]["bronnen"][0]["voorwaarden"],
                         "https://www.ea.govt.nz/copyright-disclaimer-transparency/")
        self.assertIn("Electricity Authority accepts no liability", nz["lic"]["geen_garantie"])
        self.assertIn("AEMO gives no warranty", au["lic"]["geen_garantie"])
        for f in (on, au, nz):
            self.assertIn("adds no restriction", f["lic"]["bronnen_eigen_licentie"])
            self.assertEqual(f["lic"]["licentie"], "CC-BY-4.0")
            self.assertEqual(f["lic"]["maker"], "SunMoment")
            self.assertIs(f["schatting"], True)
            self.assertEqual(len(f["herkomst"]["bronnen"]), 1)

    def test_ieso_mirror_files_carry_the_notice(self):
        import prijzen_ieso
        f = prijzen_ieso.day_file(dt.date(2026, 12, 1), {h: 20.0 for h in range(1, 25)},
                                  self.MADE)
        self.assertEqual(f["copyright"], licentie_mod().IESO_COPYRIGHT)


def licentie_mod():
    from prijsschatting import licentie
    return licentie


class RunManifestTest(unittest.TestCase):
    def test_fetches_are_logged_with_hash_and_licence(self):
        import hashlib

        class R(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        url = "https://nemweb.com.au/Reports/Current/Public_Prices/x.zip"
        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}), \
                mock.patch.object(bronnen._OPENER, "open", return_value=R(b'{"records":[]}')) as net, \
                mock.patch.object(bronnen, "RUN_LOG", []):
            bronnen._cached_get(url)
            bronnen._cached_get(url)
            self.assertEqual(net.call_count, 1)
            self.assertEqual(net.call_args[0][0].get_header("User-agent"), bronnen.AGENT)
            m = bronnen.run_manifest(dt.datetime(2026, 1, 2, tzinfo=UTC), code="abc")
        self.assertEqual(m["code"], "abc")
        self.assertEqual([e["uit_cache"] for e in m["ophalingen"]], [False, True])
        e = m["ophalingen"][0]
        self.assertEqual(e["url"], url)
        self.assertEqual(e["sha256"], hashlib.sha256(b'{"records":[]}').hexdigest())
        self.assertEqual(e["licentie_versie"], bronnen.SOURCES["nemweb.com.au"]["versie"])
        self.assertIn("nemweb.com.au", m["bronnen"])
        self.assertIn("niet publiceren", m["soort"])

    def test_manifest_never_inside_the_upload_folder(self):
        from prijsschatting.__main__ import main
        with tempfile.TemporaryDirectory() as d, mock.patch("sys.stderr"):
            self.assertEqual(main(["schat", "--out", d, "--zones", "", "--manifest",
                                   os.path.join(d, "prijs", "m.json")]), 2)

    def test_manifest_written_next_to_the_output(self):
        from prijsschatting.__main__ import main
        with tempfile.TemporaryDirectory() as d, mock.patch("sys.stdout"):
            out, man = os.path.join(d, "out"), os.path.join(d, "runmanifest.json")
            self.assertEqual(main(["schat", "--out", out, "--zones", "", "--manifest", man]), 0)
            with open(man, encoding="utf-8") as fh:
                self.assertIn("ophalingen", json.load(fh))
            self.assertFalse(os.path.exists(out) and os.listdir(out))

    def test_workflow_keeps_the_manifest_off_the_cdn(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../.github')):
            raise __import__('unittest').SkipTest('needs workflow files that are not in the open export')
        wf = os.path.join(HERE, "..", "..", ".github", "workflows", "prijzen.yml")
        with open(wf, encoding="utf-8") as fh:
            text = fh.read()
        self.assertIn('--manifest "$RUNNER_TEMP/runmanifest.json"', text)
        self.assertNotIn("schatting/runmanifest", text)
        self.assertIn("name: prijsschatting-runmanifest", text)


class EnerginetUitTest(unittest.TestCase):
    """24 December 2026: Energinet's day-ahead prices are not under its
    open licence (case EDSC0001029). Nothing of Energinet is left in the
    pipeline: no host, no fetcher, no feature, no source, no European
    estimate."""

    HERE_PKG = os.path.join(HERE, "prijsschatting")

    def test_energinet_host_refused_also_from_the_cache(self):
        import hashlib
        url = "https://api.energidataservice.dk/dataset/DayAheadPrices?start=2026-01-01"
        with tempfile.TemporaryDirectory() as d, \
                mock.patch.dict(os.environ, {"PRIJSSCHATTING_CACHE": d}):
            key = hashlib.sha256(url.encode()).hexdigest()[:32]
            with open(os.path.join(bronnen.cache_dir(), key), "wb") as fh:
                fh.write(b'{"records":[]}')
            with self.assertRaises(bronnen.HostNotAllowed):
                bronnen._cached_get(url)

    def test_no_energinet_in_the_code(self):
        from prijsschatting import licentie
        self.assertNotIn("api.energidataservice.dk", bronnen.SOURCES)
        self.assertNotIn("energinet", licentie.SOURCES)
        self.assertNotIn("smard", licentie.SOURCES)
        for gone in ("dataset", "model", "backtest", "verbeter", "rapport"):
            self.assertFalse(os.path.exists(os.path.join(self.HERE_PKG, gone + ".py")), gone)
        for name in os.listdir(self.HERE_PKG):
            if not name.endswith(".py"):
                continue
            with open(os.path.join(self.HERE_PKG, name), encoding="utf-8") as fh:
                code = "\n".join(l for l in fh.read().splitlines()
                                 if not l.strip().startswith("#"))
            for word in ("DayAheadPrices", "Elspotprices", "Forecasts_Hour", "f_DK1_",
                         "eds_prices", "eds_quarters", "SpotPriceEUR"):
                self.assertNotIn(word, code, (name, word))

    def test_schat_makes_no_european_file(self):
        from prijsschatting.__main__ import main
        with tempfile.TemporaryDirectory() as d, mock.patch("sys.stdout"), \
                mock.patch("sys.stderr"), mock.patch.dict(os.environ, {"PRIJZEN_STOP": ""}), \
                mock.patch("prijsschatting.bronnen.open_url") as net:
            self.assertEqual(main(["schat", "--out", d, "--zones", "NL,BE", "--kwaliteit"]), 0)
            net.assert_not_called()
            files = sorted(os.path.relpath(os.path.join(r, f), d).replace(os.sep, "/")
                           for r, _, fs in os.walk(d) for f in fs)
            self.assertEqual(files, ["prijs/v1/schatting/kwaliteit.json"])
            with open(os.path.join(d, files[0]), encoding="utf-8") as fh:
                doc = json.load(fh)
        from prijsschatting import kwaliteit
        self.assertEqual(kwaliteit.validate(doc), [])
        self.assertIs(doc["zones"]["NL"]["gepubliceerd"], False)
        self.assertEqual(doc["zones"]["NL"]["waarom_niet"], kwaliteit.EUROPE_WHY_NOT)
        self.assertNotIn("Energinet", json.dumps(doc["lic"]))
        self.assertNotIn("Energinet", json.dumps(doc["herkomst"]["bronnen"]))

    def test_measuring_europe_is_off(self):
        from prijsschatting import kwaliteit
        with mock.patch("sys.stderr"):
            self.assertEqual(kwaliteit.main(["meet"]), 2)


class FixtureTest(unittest.TestCase):
    """app/test/fixtures/schatting_on_*.json and schatting_kwaliteit_*.json
    are exact pipeline output (with invented prices);
    app/test/price_estimate_licence_test.dart reads them with the app's
    parsers. When the format changes, rebuild them with [build_fixtures]
    (FIXTURES_WRITE=1) and run that Dart test. schatting_nl_2026-12-21.json
    is a frozen sample of the old European file (24-12-2026: no longer
    made; the app's parser for it stays tested with it)."""

    FIX = os.path.join(HERE, "..", "test", "fixtures")

    @staticmethod
    def build_fixtures() -> dict:
        from prijsschatting import kwaliteit, vooruit
        made = dt.datetime(2026, 12, 20, 13, 0, tzinfo=UTC)
        rows = {hr: (30.0 + hr, 20.0 + hr, 40.0 + hr) for hr in range(24)}
        on = vooruit.day_file("ON", dt.date(2026, 12, 22), rows, made, "middel")
        ahead = {"ON": vooruit.gate_entry("ON", None, "Te weinig geschiedenis.")}
        k = kwaliteit.build(dt.date(2026, 12, 20), ahead)
        return {"schatting_on_2026-12-22.json": on,
                "schatting_kwaliteit_2026-12-20.json": k}

    def test_fixtures_are_current_pipeline_output(self):
        env = {k: v for k, v in os.environ.items() if k != "GITHUB_SHA"}
        with mock.patch.dict(os.environ, env, clear=True), \
                mock.patch.object(bronnen, "RUN_LOG", []):
            docs = self.build_fixtures()
        for name, doc in docs.items():
            path = os.path.join(self.FIX, name)
            if os.environ.get("FIXTURES_WRITE") == "1":
                with open(path, "w", encoding="utf-8") as fh:
                    json.dump(doc, fh, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
                    fh.write("\n")
            with open(path, encoding="utf-8") as fh:
                self.assertEqual(json.load(fh), json.loads(json.dumps(doc)), name)


class StopListTest(unittest.TestCase):
    """The stop list (PRIJZEN_STOP, app/tool/prijzen_stop.py): stopped
    zones get no estimate and kwaliteit.json says "Tijdelijk gestopt."."""

    def test_kwaliteit_lists_stopped_zones_as_not_published(self):
        from prijsschatting import kwaliteit, vooruit
        ahead = {"ON": kwaliteit.entry(True, "middel", None, "vooruit", [kwaliteit.SRC_IESO],
                                       "Ontario", 10.0, 0.8, 0.8)}
        doc = kwaliteit.build(dt.date(2026, 12, 23), ahead,
                              stopped={"NL", "ON", "NZNI", "NSW1"})
        self.assertEqual(kwaliteit.validate(doc), [])
        z = doc["zones"]
        for code in ("NL", "ON", "NZNI", "NSW1"):
            self.assertIs(z[code]["gepubliceerd"], False, code)
            self.assertEqual(z[code]["zeker"], "laag", code)
            self.assertEqual(z[code]["waarom_niet"], "Tijdelijk gestopt.", code)
        # A measured entry keeps its numbers; a zone not run gets a bare one.
        self.assertEqual(z["ON"]["mae_eur_mwh"], 10.0)
        self.assertEqual(z["NZNI"]["methode"], "vooruit")
        self.assertEqual(z["NZNI"]["bronnen"], [vooruit.MARKETS["NZ"].bron])
        self.assertEqual(z["NSW1"]["bronnen"], [kwaliteit.SRC_AEMO])
        self.assertEqual(z["NL"]["bronnen"], [])
        self.assertNotIn("NZSI", z)
        # Without a stop: as before.
        self.assertEqual(kwaliteit.build(dt.date(2026, 12, 23), ahead)["zones"]["ON"]["gepubliceerd"],
                         True)
        self.assertEqual(kwaliteit.STOPPED_WHY_NOT, "Tijdelijk gestopt.")

    def schat(self, stop, *args):
        from prijsschatting.__main__ import main
        with tempfile.TemporaryDirectory() as d, mock.patch("sys.stdout"), \
                mock.patch("sys.stderr"), mock.patch.dict(os.environ, {"PRIJZEN_STOP": stop}), \
                mock.patch("prijsschatting.bronnen.open_url") as est, \
                mock.patch("prijsschatting.vooruit.run", return_value=({}, {}, {})) as ahead:
            rc = main(["schat", "--out", d, *args])
            files = sorted(os.path.relpath(os.path.join(r, f), d).replace(os.sep, "/")
                           for r, _, fs in os.walk(d) for f in fs)
            doc = None
            q = os.path.join(d, "prijs", "v1", "schatting", "kwaliteit.json")
            if os.path.exists(q):
                with open(q, encoding="utf-8") as fh:
                    doc = json.load(fh)
        return rc, files, doc, est, ahead

    def test_energinet_stop_computes_no_european_estimate(self):
        rc, files, doc, est, ahead = self.schat("energinet", "--zones", "NL,BE",
                                                "--vooruit", "ON", "--kwaliteit")
        self.assertEqual(rc, 0)
        est.assert_not_called()          # NL, BE: nothing fetched or computed
        ahead.assert_called_once()       # Ontario is not stopped
        self.assertEqual(ahead.call_args[0][0], ["ON"])
        self.assertEqual(files, ["prijs/v1/schatting/kwaliteit.json"])
        self.assertIs(doc["zones"]["NL"]["gepubliceerd"], False)
        self.assertEqual(doc["zones"]["NL"]["waarom_niet"], "Tijdelijk gestopt.")

    def test_stopped_market_is_not_run_and_listed(self):
        rc, files, doc, est, ahead = self.schat("ieso,ea", "--zones", "", "--vooruit", "ON,NZ",
                                                "--kwaliteit")
        self.assertEqual(rc, 0)
        ahead.assert_not_called()
        for code in ("ON", "NZNI", "NZSI"):
            self.assertEqual(doc["zones"][code]["waarom_niet"], "Tijdelijk gestopt.", code)

    def test_stopped_zone_files_are_dropped(self):
        from prijsschatting.__main__ import main
        files = {f"prijs/v1/schatting/{z}/2026-12-25.json": {"schatting": True}
                 for z in ("NZNI", "NZSI")}
        with tempfile.TemporaryDirectory() as d, mock.patch("sys.stdout"), \
                mock.patch("sys.stderr"), mock.patch.dict(os.environ, {"PRIJZEN_STOP": "NZSI"}), \
                mock.patch("prijsschatting.vooruit.run", return_value=({}, files, {})):
            self.assertEqual(main(["schat", "--out", d, "--zones", "", "--vooruit", "NZ"]), 0)
            self.assertTrue(os.path.exists(os.path.join(d, "prijs/v1/schatting/NZNI/2026-12-25.json")))
            self.assertFalse(os.path.exists(os.path.join(d, "prijs/v1/schatting/NZSI")))

    def test_unknown_code_writes_nothing(self):
        rc, files, doc, est, ahead = self.schat("NL,oeps", "--zones", "NL", "--kwaliteit")
        self.assertEqual(rc, 2)
        self.assertEqual(files, [])
        est.assert_not_called()


if __name__ == "__main__":
    unittest.main()
