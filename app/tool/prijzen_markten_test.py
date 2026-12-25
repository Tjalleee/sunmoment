"""Tests for the price mirrors of New Zealand (prijzen_nz.py, EMI), Japan
(prijzen_jepx.py, JEPX) and Ontario (prijzen_ieso.py, IESO), each behind
its own app switch (kNzPrices, kJepxPrices, kIesoPrices; all off).

    python3 -I -B -m unittest discover -s app/tool -p 'prijzen_markten_test.py'

Fixtures (app/test/fixtures/):
- jepx_spot_summary_synthetic.csv: CONSTRUCTED (23-12-2026) in the shape
  of JEPX's download spot_summary_<year>.csv: the same header and 19
  columns, Shift_JIS, the days 2026-12-22 and 2026-12-23 with 48 periods
  each; every number is invented (a sine over the day plus a step per
  area; the last period of 2026-12-23 is fixed for the asserts). It
  replaced a cut of the real download: JEPX allowed showing its prices in
  the app, not passing on raw data (legal review 23-12-2026).
- ieso_da_ozp_2026-12-22.xml: IESO's real report
  PUB_DAHourlyOntarioZonalPrice_20261222.xml (fetched 22-12-2026).
- emi_prsl_2026-12-21_sample.csv: CONSTRUCTED in the documented PRSL
  format (six columns, no header): EMI's zip links redirect to Azure blob
  storage, which this build environment could not reach.
"""

import contextlib
import datetime as dt
import io
import json
import os
import sys
import tempfile
import unittest
import zipfile
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prijzen_ieso  # noqa: E402
import prijzen_jepx  # noqa: E402
import prijzen_nem  # noqa: E402
import prijzen_nz  # noqa: E402

FIX = os.path.join(HERE, "..", "test", "fixtures")
UTC = dt.timezone.utc
MADE = dt.datetime(2026, 12, 22, 12, 0, tzinfo=UTC)


def _read(name, mode="r"):
    with open(os.path.join(FIX, name), mode, **({} if "b" in mode else {"encoding": "utf-8"})) as fh:
        return fh.read()


class JepxTest(unittest.TestCase):
    def test_fixture_is_shift_jis_and_decodes(self):
        raw = _read("jepx_spot_summary_synthetic.csv", "rb")
        with self.assertRaises(UnicodeDecodeError):
            raw.decode("utf-8")
        self.assertTrue(prijzen_jepx.decode(raw).startswith("受渡日"))
        self.assertTrue(prijzen_jepx.decode("受渡日".encode("utf-8")).startswith("受渡日"))

    def test_parse_rows(self):
        p = prijzen_jepx.parse(prijzen_jepx.decode(_read("jepx_spot_summary_synthetic.csv", "rb")))
        self.assertEqual(sorted(p), sorted(prijzen_jepx.AREAS))
        d23 = dt.date(2026, 12, 23)
        # 2026/12/23 period 48 (invented): 北海道 30.00, 九州 12.50 yen per kWh.
        self.assertEqual(p["JP1"][d23][48], 30000.0)
        self.assertEqual(p["JP9"][d23][48], 12500.0)
        self.assertEqual(len(p["JP3"][d23]), 48)

    def test_files_of_today_and_tomorrow(self):
        text = prijzen_jepx.decode(_read("jepx_spot_summary_synthetic.csv", "rb"))
        now = dt.datetime(2026, 12, 22, 11, 0, tzinfo=prijzen_jepx.JST)
        files = prijzen_jepx.build([text], prijzen_jepx.wanted_days(now), MADE)
        self.assertEqual(len(files), 18)
        f = files["prijs/v1/JP3/2026-12-23.json"]
        self.assertEqual(f["zone"], "JP3")
        # Midnight JST (UTC+9, no daylight saving) is 15:00 UTC.
        self.assertEqual(f["start"], "2026-12-22T15:00:00Z")
        self.assertEqual(f["step"], 30)
        self.assertEqual(f["unit"], "JPY/MWh")
        self.assertEqual(len(f["p"]), 48)
        self.assertEqual(f["p"][-1], 25000.0)
        self.assertIn("JEPX", f["src"])
        # Only the area prices of the day: no volumes in the file.
        self.assertEqual(set(f), {"v", "zone", "day", "start", "step", "unit", "p",
                                  "made", "src", "lic"})

    def test_missing_period_no_file(self):
        text = prijzen_jepx.decode(_read("jepx_spot_summary_synthetic.csv", "rb"))
        cut = "\n".join(l for l in text.splitlines() if not l.startswith("2026/12/23,17,"))
        files = prijzen_jepx.build([cut], [dt.date(2026, 12, 23)], MADE)
        self.assertEqual(files, {})

    def test_fiscal_year(self):
        self.assertEqual(prijzen_jepx.fiscal_year(dt.date(2027, 1, 15)), 2026)
        self.assertEqual(prijzen_jepx.fiscal_year(dt.date(2027, 3, 31)), 2026)
        self.assertEqual(prijzen_jepx.fiscal_year(dt.date(2027, 4, 1)), 2027)

    def test_wrong_header_is_an_error(self):
        with self.assertRaises(ValueError):
            prijzen_jepx.parse("a,b,c\n2026/12/22,1,3\n")

    def test_refuses_to_publish_without_the_owner(self):
        self.assertIn(prijzen_jepx.MIRROR_ENV, prijzen_jepx.refusal({}))
        self.assertIsNone(prijzen_jepx.refusal({prijzen_jepx.MIRROR_ENV: "1"}))
        with tempfile.TemporaryDirectory() as out, \
                mock.patch.dict(os.environ, {}, clear=True), \
                mock.patch.object(prijzen_jepx, "fetch") as fetch:
            err = io.StringIO()
            with contextlib.redirect_stderr(err):
                code = prijzen_jepx.main(["--out", out])
            self.assertEqual(code, 2)
            fetch.assert_not_called()
            self.assertIn("Geweigerd", err.getvalue())
            self.assertEqual(os.listdir(out), [])

    def test_run_from_a_local_file(self):
        with tempfile.TemporaryDirectory() as out:
            written = prijzen_jepx.run(
                out, MADE, os.path.join(FIX, "jepx_spot_summary_synthetic.csv"),
                dt.datetime(2026, 12, 22, 20, 0, tzinfo=prijzen_jepx.JST))
            self.assertIn("prijs/v1/JP6/2026-12-22.json", written)
            with open(os.path.join(out, "prijs/v1/JP6/2026-12-22.json"), encoding="utf-8") as fh:
                self.assertEqual(json.load(fh)["day"], "2026-12-22")


class IesoTest(unittest.TestCase):
    def test_parse_real_report(self):
        day, prices = prijzen_ieso.parse(_read("ieso_da_ozp_2026-12-22.xml"))
        self.assertEqual(day, dt.date(2026, 12, 22))
        self.assertEqual(sorted(prices), list(range(1, 25)))
        self.assertEqual(prices[1], 35.78)
        self.assertEqual(prices[24], 31.89)

    def test_file_on_eastern_standard_time(self):
        files = prijzen_ieso.build({dt.date(2026, 12, 22): _read("ieso_da_ozp_2026-12-22.xml")}, MADE)
        f = files["prijs/v1/ON/2026-12-22.json"]
        # EST all year (UTC-5): the market day starts at 05:00 UTC, also in
        # summer.
        self.assertEqual(f["start"], "2026-12-22T05:00:00Z")
        self.assertEqual(prijzen_ieso.day_start_utc(dt.date(2026, 7, 1)),
                         dt.datetime(2026, 7, 1, 5, tzinfo=UTC))
        self.assertEqual(f["step"], 60)
        self.assertEqual(f["unit"], "CAD/MWh")
        self.assertEqual(len(f["p"]), 24)
        self.assertEqual(f["p"][0], 35.78)
        self.assertIn("IESO", f["src"])

    def test_report_of_another_day_or_missing_hour(self):
        xml = _read("ieso_da_ozp_2026-12-22.xml")
        self.assertEqual(prijzen_ieso.build({dt.date(2026, 12, 23): xml}, MADE), {})
        cut = xml.replace("<PricingHour>13</PricingHour>", "<PricingHour>x</PricingHour>")
        self.assertEqual(prijzen_ieso.build({dt.date(2026, 12, 22): cut}, MADE), {})

    def test_tomorrow_not_published_is_no_error(self):
        import urllib.error
        err = urllib.error.HTTPError(prijzen_ieso.url_for(dt.date(2026, 12, 23)), 404, "nf", {}, None)
        with mock.patch("urllib.request.urlopen", side_effect=err):
            self.assertIsNone(prijzen_ieso._get("https://example.test/x.xml"))

    def test_wanted_days_by_est(self):
        # 03:00 UTC on 23 December is still 22 December in EST.
        now = dt.datetime(2026, 12, 23, 3, 0, tzinfo=UTC)
        self.assertEqual(prijzen_ieso.wanted_days(now),
                         [dt.date(2026, 12, 22), dt.date(2026, 12, 23)])

    def test_run_from_local_files(self):
        with tempfile.TemporaryDirectory() as out:
            written = prijzen_ieso.run(out, MADE, [os.path.join(FIX, "ieso_da_ozp_2026-12-22.xml")])
            self.assertEqual(written, ["prijs/v1/ON/2026-12-22.json"])


class NzTest(unittest.TestCase):
    NOW = dt.datetime(2026, 12, 22, 9, 0, tzinfo=prijzen_nz.NZ)

    def test_newest_run_wins_and_other_nodes_are_skipped(self):
        p = prijzen_nz.parse(_read("emi_prsl_2026-12-21_sample.csv"))
        self.assertEqual(sorted(p), ["BEN2201", "OTA2201"])
        run, price = p["OTA2201"][(dt.date(2026, 12, 22), 1)]
        self.assertEqual(price, 150.0)
        self.assertEqual(run.hour, 22)

    def test_today_complete_tomorrow_not(self):
        files = prijzen_nz.build([_read("emi_prsl_2026-12-21_sample.csv")], self.NOW, MADE)
        self.assertEqual(sorted(files), ["prijs/v1/NZNI/2026-12-22.json",
                                         "prijs/v1/NZSI/2026-12-22.json"])
        f = files["prijs/v1/NZSI/2026-12-22.json"]
        # Midnight in New Zealand summer (NZDT, UTC+13) is 11:00 UTC.
        self.assertEqual(f["start"], "2026-12-21T11:00:00Z")
        self.assertEqual(f["step"], 30)
        self.assertEqual(f["unit"], "NZD/MWh")
        self.assertEqual(len(f["p"]), 48)
        self.assertEqual(f["p"][25], -0.01)
        self.assertEqual(f["p"][0], 120.0)
        self.assertIn("Electricity Authority", f["src"])

    def test_daylight_saving_days(self):
        # Summer time starts on 27 September 2026 (46 periods) and ends on
        # 4 April 2027 (50 periods).
        self.assertEqual(prijzen_nz.periods_of(dt.date(2026, 9, 27)), 46)
        self.assertEqual(prijzen_nz.periods_of(dt.date(2027, 4, 4)), 50)
        self.assertEqual(prijzen_nz.periods_of(dt.date(2026, 12, 22)), 48)
        self.assertEqual(prijzen_nz.midnight_utc(dt.date(2026, 7, 1)),
                         dt.datetime(2026, 6, 30, 12, tzinfo=UTC))

    def test_old_forecast_stops_the_run(self):
        late = self.NOW + dt.timedelta(days=2)
        with self.assertRaises(RuntimeError):
            prijzen_nz.build([_read("emi_prsl_2026-12-21_sample.csv")], late, MADE)
        with self.assertRaises(RuntimeError):
            prijzen_nz.build([""], self.NOW, MADE)

    def test_listing_and_zip(self):
        html = ('<a href="/Wholesale/Datasets/ForecastPrices/PRSL/2026/PRSL20261221.zip">x</a>'
                '<a href="/Wholesale/Datasets/ForecastPrices/PRSL/2026/PRSL20261220.zip">y</a>'
                '<a href="/Wholesale/Datasets/ForecastPrices/NRSL/2026/NRSL20261221.zip">z</a>')
        self.assertEqual(prijzen_nz.listing(html)[-1],
                         "/Wholesale/Datasets/ForecastPrices/PRSL/2026/PRSL20261221.zip")
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as z:
            z.writestr("PRSL20261221221029.csv", _read("emi_prsl_2026-12-21_sample.csv"))
        self.assertEqual(len(prijzen_nz.csvs_of(buf.getvalue())), 1)

    def test_run_from_a_local_zip(self):
        with tempfile.TemporaryDirectory() as d:
            zp = os.path.join(d, "PRSL20261221.zip")
            with zipfile.ZipFile(zp, "w") as z:
                z.writestr("PRSL20261221221029.csv", _read("emi_prsl_2026-12-21_sample.csv"))
            written = prijzen_nz.run(os.path.join(d, "out"), MADE, [zp], self.NOW)
            self.assertEqual(len(written), 2)


class OneBadFileTest(unittest.TestCase):
    """One file that is missing, late or broken never takes the files
    beside it along."""

    def quiet(self, call, *a):
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            out = call(*a)
        return out, err.getvalue()

    def test_jepx_new_fiscal_year_not_there_yet(self):
        good = _read("jepx_spot_summary_synthetic.csv", "rb")
        days = [dt.date(2027, 3, 31), dt.date(2027, 4, 1)]

        for new in (RuntimeError("leeg antwoord van JEPX"), b"<html>404</html>"):
            def download(fy, new=new):
                if fy == 2026:
                    return good
                if isinstance(new, Exception):
                    raise new
                return new
            with mock.patch.object(prijzen_jepx, "_download", download):
                texts, err = self.quiet(prijzen_jepx.fetch, days)
            self.assertEqual(texts, [prijzen_jepx.decode(good)])
            self.assertIn("spot_summary_2027.csv", err)

        def nothing(fy):
            raise RuntimeError("weg")
        with mock.patch.object(prijzen_jepx, "_download", nothing), \
                contextlib.redirect_stderr(io.StringIO()), self.assertRaises(RuntimeError):
            prijzen_jepx.fetch(days)

    def zipped(self, text):
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as z:
            z.writestr("a.csv", text)
        return buf.getvalue()

    def nz_get(self, bodies):
        def get(url, **_):
            for key, body in bodies.items():
                if url.endswith(key):
                    if isinstance(body, Exception):
                        raise body
                    return body
            raise AssertionError(url)
        return mock.patch.object(prijzen_nz, "_get", get)

    def page(self, year, *days):
        return "".join(f'<a href="/Wholesale/Datasets/ForecastPrices/PRSL/{year}/'
                       f'PRSL{d}.zip">' for d in days).encode()

    def test_nz_first_days_of_january(self):
        # 1 January 2027 in New Zealand: the page of 2027 answers 404.
        now = dt.datetime(2026, 12, 31, 14, 0, tzinfo=UTC)
        with self.nz_get({"PRSL/2027": OSError("404"),
                          "PRSL/2026": self.page(2026, "20261230", "20261231"),
                          "PRSL20261231.zip": self.zipped("x")}):
            self.assertEqual(prijzen_nz.fetch(now), ["x"])
        with self.nz_get({"PRSL/2027": OSError("404"), "PRSL/2026": OSError("503")}), \
                self.assertRaises(OSError):
            prijzen_nz.fetch(now)

    def test_nz_newest_zip_cut_off(self):
        now = dt.datetime(2026, 12, 21, 14, 0, tzinfo=UTC)
        with self.nz_get({"PRSL/2026": self.page(2026, "20261220", "20261221"),
                          "PRSL20261221.zip": self.zipped("x")[:30],
                          "PRSL20261220.zip": self.zipped("y")}):
            texts, err = self.quiet(prijzen_nz.fetch, now)
        self.assertEqual(texts, ["y"])
        self.assertIn("PRSL20261221.zip", err)

    def test_ieso_unreadable_tomorrow_keeps_today(self):
        xml = _read("ieso_da_ozp_2026-12-22.xml")
        d, n = dt.date(2026, 12, 22), dt.date(2026, 12, 23)
        for bad in (xml[:400], "<html><body>busy</body></html>"):
            files, err = self.quiet(prijzen_ieso.build, {d: xml, n: bad}, MADE)
            self.assertEqual(list(files), ["prijs/v1/ON/2026-12-22.json"])
            self.assertIn("2026-12-23", err)

        def get(url):
            if "20261223" in url:
                raise OSError("503")
            return xml.encode()
        with mock.patch.object(prijzen_ieso, "_get", get):
            got, _ = self.quiet(prijzen_ieso.fetch, [d, n])
        self.assertEqual(list(got), [d])

    def test_nem_one_trading_file_gone(self):
        now = dt.datetime(2026, 12, 7, 1, 0, tzinfo=prijzen_nem.NEM)
        pre = "/Reports/Current/PredispatchIS_Reports/PUBLIC_PREDISPATCHIS_202612070100_1.zip"
        ts = [f"/Reports/Current/TradingIS_Reports/PUBLIC_TRADINGIS_2026120700{m}_1.zip"
              for m in ("05", "10", "15")]

        def get(url, **_):
            if url.endswith("PredispatchIS_Reports/"):
                return f'<A HREF="{pre}">'.encode()
            if url.endswith("TradingIS_Reports/"):
                return "".join(f'<A HREF="{t}">' for t in ts).encode()
            if url.endswith(ts[1]):
                raise OSError("404")
            if url.endswith(ts[2]):
                return b"<html>"
            return self.zipped("pre" if url.endswith(pre) else "trade")
        with mock.patch.object(prijzen_nem, "_get", get):
            (first, texts), err = self.quiet(prijzen_nem.fetch, now)
        self.assertEqual((first, texts), ("pre", ["trade"]))
        self.assertEqual(err.count("::warning::"), 2)


class PrijzenMarktTest(unittest.TestCase):
    def test_off_unless_named_and_failures_are_warnings(self):
        import prijzen
        self.assertEqual(sorted(prijzen.MARKETS), ["ieso", "jepx", "nz"])
        with tempfile.TemporaryDirectory() as out:
            self.assertEqual(prijzen.run_markets([], out, MADE), [])
            err = io.StringIO()
            with contextlib.redirect_stderr(err), \
                    mock.patch.dict(os.environ, {}, clear=True), \
                    mock.patch.object(prijzen_jepx, "fetch") as fetch, \
                    mock.patch.object(prijzen_ieso, "fetch", return_value={
                        dt.date(2026, 12, 22): _read("ieso_da_ozp_2026-12-22.xml")}):
                got = prijzen.run_markets(["jepx", "ieso"], out, MADE)
            fetch.assert_not_called()
            self.assertIn("Japan (JEPX)", err.getvalue())
            self.assertEqual(got, ["prijs/v1/ON/2026-12-22.json"])

    def test_a_slow_source_does_not_hold_up_the_others(self):
        import time

        import prijzen

        def slow(out, _made):
            os.makedirs(os.path.join(out, "prijs", "v1", "NZNI"))
            for _ in range(3):  # as _get: waits and asks again
                try:
                    time.sleep(20)
                except Exception:  # noqa: BLE001
                    pass
            return ["prijs/v1/NZNI/2026-12-22.json"]

        with tempfile.TemporaryDirectory() as out:
            err = io.StringIO()
            t = time.monotonic()
            with contextlib.redirect_stderr(err), \
                    mock.patch.object(prijzen, "MARKET_SECONDS", 0.2), \
                    mock.patch.object(prijzen_nz, "run", side_effect=slow), \
                    mock.patch.object(prijzen_ieso, "run",
                                      return_value=["prijs/v1/ON/2026-12-22.json"]):
                got = prijzen.run_markets(["nz", "ieso"], out, MADE)
            self.assertLess(time.monotonic() - t, 10)
            self.assertEqual(got, ["prijs/v1/ON/2026-12-22.json"])
            self.assertIn("TooSlow", err.getvalue())
            self.assertFalse(os.path.exists(os.path.join(out, "prijs", "v1", "NZNI")))


if __name__ == "__main__":
    unittest.main()
