"""Tests for tool/prijzen.py with saved answers of Energi Data Service.

    python -I -m unittest discover -s app/tool -p 'prijzen_test.py'

Fixtures (app/test/fixtures/), in the shape of answers fetched on
01-11-2026. Since 24-12-2026 the prices in them are invented: Energinet's
day-ahead prices are not under its open licence (case EDSC0001029), so no
real ones stay in the repository. Times, zones and structure are real:
- eds_dayahead_2026-11-01.json: DK1 and DE, 1 and 2 November 2026;
- eds_dayahead_dk1_2026-10-25_dst.json: DK1 on the day summer time ended
  (25 hours, 100 quarters).

Fixture fetched on 03-11-2026 (DatahubPricelist, charge type D03, the
query of fetch_grid), cut down to 13 grid companies and the tariffs that
matter here: eds_pricelist_2026-11-03.json.
"""

import contextlib
import datetime as dt
import io
import json
import os
import sys
import re
import subprocess
import tempfile
import textwrap
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prijzen  # noqa: E402
import prijzen_stop  # noqa: E402

FIX = os.path.join(HERE, "..", "test", "fixtures")


# prijzen.yml runs these tests in a job that has PRIJZEN_STOP set (the
# stop list): the tests below must not depend on it.
_SAVED_STOP = None


def setUpModule():
    global _SAVED_STOP
    _SAVED_STOP = os.environ.pop(prijzen_stop.ENV, None)


def tearDownModule():
    if _SAVED_STOP is not None:
        os.environ[prijzen_stop.ENV] = _SAVED_STOP
MADE = dt.datetime(2026, 11, 1, 12, 20, tzinfo=dt.timezone.utc)


def load(name):
    with open(os.path.join(FIX, name), encoding="utf-8") as fh:
        return json.load(fh)


class PrijzenTest(unittest.TestCase):
    def test_quarters_per_day(self):
        self.assertEqual(prijzen.quarters_in(dt.date(2026, 11, 1)), 96)
        self.assertEqual(prijzen.quarters_in(dt.date(2026, 10, 25)), 100)
        self.assertEqual(prijzen.quarters_in(dt.date(2026, 3, 29)), 92)

    def test_split_and_files(self):
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_files(load("eds_dayahead_2026-11-01.json"), out, MADE)
            self.assertEqual(written, [
                "prijs/v1/DE/2026-11-01.json",
                "prijs/v1/DE/2026-11-02.json",
                "prijs/v1/DK1/2026-11-01.json",
                "prijs/v1/DK1/2026-11-02.json",
            ])
            with open(os.path.join(out, "prijs/v1/DK1/2026-11-01.json")) as fh:
                f = json.load(fh)
            self.assertEqual(f["v"], 1)
            self.assertEqual(f["zone"], "DK1")
            self.assertEqual(f["day"], "2026-11-01")
            # Midnight in Copenhagen (CET) is 23:00 UTC the day before.
            self.assertEqual(f["start"], "2026-10-31T23:00:00Z")
            self.assertEqual(f["step"], 15)
            self.assertEqual(len(f["p"]), 96)
            self.assertEqual(f["src"], "Energinet (www.energidataservice.dk)")
            # With the licence link and "bewerkt" (review of the legal
            # review 23-12-2026, E3).
            self.assertEqual(f["lic"], prijzen.LICENCE)
            self.assertIn("https://creativecommons.org/licenses/by/4.0/", f["lic"])
            self.assertIn("bewerkt", f["lic"])
            # Small: well under the 10 kB of the research note.
            self.assertLess(os.path.getsize(os.path.join(out, "prijs/v1/DK1/2026-11-01.json")), 2000)

    def test_first_price_matches_the_source(self):
        answer = load("eds_dayahead_2026-11-01.json")
        first = next(r for r in answer["records"]
                     if r["PriceArea"] == "DK1" and r["TimeUTC"] == "2026-10-31T23:00:00")
        rows = prijzen.split(answer)[("DK1", dt.date(2026, 11, 1))]
        self.assertAlmostEqual(rows[0][1], first["DayAheadPriceEUR"])

    def test_dst_day_has_100_quarters(self):
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_files(load("eds_dayahead_dk1_2026-10-25_dst.json"), out, MADE)
            self.assertEqual(written, ["prijs/v1/DK1/2026-10-25.json"])
            with open(os.path.join(out, written[0])) as fh:
                f = json.load(fh)
            self.assertEqual(len(f["p"]), 100)
            # Midnight in Copenhagen in summer time (CEST) is 22:00 UTC.
            self.assertEqual(f["start"], "2026-10-24T22:00:00Z")

    def test_incomplete_day_is_skipped(self):
        answer = load("eds_dayahead_2026-11-01.json")
        answer["records"] = [r for r in answer["records"]
                             if r["TimeUTC"] != "2026-11-01T12:00:00"]
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_files(answer, out, MADE)
        # 12:00 UTC on 1 November is gone for both zones: only the 2nd stays.
        self.assertEqual(written, ["prijs/v1/DE/2026-11-02.json",
                                   "prijs/v1/DK1/2026-11-02.json"])

    def test_unknown_zone_and_missing_price_are_ignored(self):
        answer = {"records": [
            {"TimeUTC": "2026-11-01T00:00:00", "PriceArea": "FI", "DayAheadPriceEUR": 1.0},
            {"TimeUTC": "2026-11-01T00:00:00", "PriceArea": "DK1", "DayAheadPriceEUR": None},
        ]}
        self.assertEqual(prijzen.split(answer), {})

    def test_not_a_number_makes_the_day_incomplete(self):
        # Python's json reads NaN; written as such, the file would not be
        # JSON for the app. The day is skipped instead.
        answer = load("eds_dayahead_2026-11-01.json")
        for r in answer["records"]:
            if r["PriceArea"] == "DK1" and r["TimeUTC"] == "2026-11-01T12:00:00":
                r["DayAheadPriceEUR"] = float("nan")
            if r["PriceArea"] == "DE" and r["TimeUTC"] == "2026-11-02T12:00:00":
                r["DayAheadPriceEUR"] = True
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_files(answer, out, MADE)
            self.assertEqual(written, ["prijs/v1/DE/2026-11-01.json",
                                       "prijs/v1/DK1/2026-11-02.json"])
            for rel in written:
                with open(os.path.join(out, rel)) as fh:
                    self.assertNotIn("NaN", fh.read())

    def test_a_record_without_time_does_not_stop_the_run(self):
        answer = load("eds_dayahead_2026-11-01.json")
        answer["records"].append({"PriceArea": "DK1", "DayAheadPriceEUR": 1.0})
        answer["records"].append({"PriceArea": "DK1", "DayAheadPriceEUR": 1.0,
                                  "TimeUTC": "gisteren"})
        with tempfile.TemporaryDirectory() as out:
            self.assertEqual(len(prijzen.write_files(answer, out, MADE)), 4)

    def test_a_doubled_quarter_skips_the_day(self):
        answer = load("eds_dayahead_2026-11-01.json")
        extra = next(r for r in answer["records"]
                     if r["PriceArea"] == "DK1" and r["TimeUTC"] == "2026-11-01T12:00:00")
        answer["records"].append(dict(extra))
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_files(answer, out, MADE)
        self.assertNotIn("prijs/v1/DK1/2026-11-01.json", written)
        self.assertEqual(len(written), 3)

    def test_spring_dst_day_has_92_quarters(self):
        # 29 March 2026: 23 hours in Copenhagen. Made from the source's
        # shape; the file starts at 23:00 UTC the day before.
        day = dt.date(2026, 3, 29)
        start = dt.datetime(2026, 3, 28, 23, 0)
        records = [{"PriceArea": "DK1", "DayAheadPriceEUR": 50.0 + i,
                    "TimeUTC": (start + dt.timedelta(minutes=15 * i)).isoformat()}
                   for i in range(92)]
        rows = prijzen.split({"records": records})[("DK1", day)]
        f = prijzen.day_file("DK1", day, rows, MADE)
        self.assertEqual(len(f["p"]), 92)
        self.assertEqual(f["start"], "2026-03-28T23:00:00Z")
        # One quarter short: no file.
        self.assertIsNone(prijzen.day_file("DK1", day, rows[:-1], MADE))

    def test_main_fails_with_too_few_files(self):
        with tempfile.TemporaryDirectory() as out:
            rc = prijzen.main(["--out", out, "--input",
                               os.path.join(FIX, "eds_dayahead_2026-11-01.json")])
            self.assertEqual(rc, 1)  # 2 zones, not all 6
            rc = prijzen.main(["--out", out, "--min-files", "4", "--input",
                               os.path.join(FIX, "eds_dayahead_2026-11-01.json")])
            self.assertEqual(rc, 0)



class ApiChangeTest(unittest.TestCase):
    """Cycle 3, group T (angle 194): Energinet changes its API."""

    def test_time_with_an_explicit_offset_is_honoured(self):
        # Today "2026-11-02T00:00:00" (UTC, no zone). Should the API add a
        # zone, a time in Danish time must not be read as UTC: that shifts
        # every quarter by an hour.
        self.assertEqual(prijzen._utc("2026-11-02T00:00:00+01:00"),
                         dt.datetime(2026, 11, 1, 23, 0, tzinfo=dt.timezone.utc))
        self.assertEqual(prijzen._utc("2026-11-02T00:00:00Z"),
                         dt.datetime(2026, 11, 2, 0, 0, tzinfo=dt.timezone.utc))
        self.assertEqual(prijzen._utc("2026-11-02T00:00:00"),
                         dt.datetime(2026, 11, 2, 0, 0, tzinfo=dt.timezone.utc))

    def test_renamed_fields_are_named_in_the_log(self):
        # Records come, but not one has the fields we read: say so, so the
        # issue points at the API and not at Bunny or the network.
        answer = {"records": [{"TimeUTC": "2026-11-02T00:00:00", "PriceArea": "DK1",
                               "DayAheadPriceEur": 1.0}] * 3}
        self.assertIn("DayAheadPriceEUR", prijzen.api_changed(answer))
        self.assertIn("records", prijzen.api_changed({"result": []}))
        self.assertIsNone(prijzen.api_changed(load("eds_dayahead_2026-11-01.json")))
        # An empty answer is no sign of a change (the auction is late).
        self.assertIsNone(prijzen.api_changed({"records": []}))
        with tempfile.TemporaryDirectory() as out, \
                tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
            json.dump(answer, fh)
        err = io.StringIO()
        try:
            with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
                with tempfile.TemporaryDirectory() as out:
                    rc = prijzen.main(["--out", out, "--input", fh.name])
        finally:
            os.unlink(fh.name)
        self.assertEqual(rc, 1)
        self.assertIn("::error::", err.getvalue())


GRID_TODAY = dt.date(2026, 11, 3)
MADE_GRID = dt.datetime(2026, 11, 3, 12, 20, tzinfo=dt.timezone.utc)


class OperationsTest(unittest.TestCase):
    """Cycle 3 pipeline review: retries and the tomorrow alarm."""

    def test_tomorrow_missing_only_late_in_the_day(self):
        utc = prijzen.UTC
        some = ["prijs/v1/DK1/2026-11-17.json"]
        # 12:00 UTC = 13:00 CET: not yet expected.
        self.assertEqual(prijzen.missing_tomorrow(
            [], prijzen.dt.datetime(2026, 11, 16, 12, 0, tzinfo=utc)), [])
        # 19:00 UTC = 20:00 CET: expected for every zone.
        late = prijzen.dt.datetime(2026, 11, 16, 19, 0, tzinfo=utc)
        self.assertEqual(prijzen.missing_tomorrow(some, late),
                         [z for z in prijzen.ZONES if z != "DK1"])
        every = [f"prijs/v1/{z}/2026-11-17.json" for z in prijzen.ZONES]
        self.assertEqual(prijzen.missing_tomorrow(every, late), [])
        # 23:30 UTC = 00:30 CET of the 17th: the 18th is not expected yet
        # (and the 17th is now "today", which --min-files guards).
        self.assertEqual(prijzen.missing_tomorrow(
            every, prijzen.dt.datetime(2026, 11, 16, 23, 30, tzinfo=utc)), [])

    def test_get_json_retries_then_succeeds(self):
        calls = []

        class Res(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        def fake(req, timeout):
            calls.append(1)
            if len(calls) < 3:
                raise OSError("503")
            return Res(b'{"records": []}')

        orig = prijzen.urllib.request.urlopen
        prijzen.urllib.request.urlopen = fake
        try:
            got = prijzen._get_json(prijzen.urllib.request.Request("https://x"), 5, wait=0)
        finally:
            prijzen.urllib.request.urlopen = orig
        self.assertEqual(got, {"records": []})
        self.assertEqual(len(calls), 3)

    def test_get_json_gives_up(self):
        def fake(req, timeout):
            raise OSError("down")

        orig = prijzen.urllib.request.urlopen
        prijzen.urllib.request.urlopen = fake
        try:
            with self.assertRaises(OSError):
                prijzen._get_json(prijzen.urllib.request.Request("https://x"), 5,
                                  tries=2, wait=0)
        finally:
            prijzen.urllib.request.urlopen = orig


class NettariefTest(unittest.TestCase):
    def setUp(self):
        self.answer = load("eds_pricelist_2026-11-03.json")
        self.files = prijzen.grid_files(self.answer, GRID_TODAY, MADE_GRID)

    def test_radius_matches_the_source(self):
        # Radius Elnet, "Nettarif C" (DT_C_01), valid 1-10-2026 to 1-1-2027:
        # 0.106175 at night, 0.955573 from 17 to 21 (also in the research).
        f = self.files["5790000705689.json"]
        self.assertEqual(f["name"], "Radius Elnet A/S")
        self.assertEqual(f["unit"], "DKK/kWh")
        first = f["periods"][0]
        self.assertEqual(first["from"], "2026-11-03")
        self.assertEqual(first["to"], "2027-01-01")
        self.assertEqual(len(first["p"]), 24)
        self.assertAlmostEqual(first["p"][0], 0.1062)
        self.assertAlmostEqual(first["p"][17], 0.9556)
        self.assertAlmostEqual(first["p"][20], 0.9556)
        # The tariff of 2027 is known already: a second period.
        self.assertEqual(f["periods"][1]["from"], "2027-01-01")
        self.assertEqual(f["src"], "Energinet (www.energidataservice.dk)")
        self.assertEqual(f["lic"], prijzen.LICENCE)

    def test_flat_tariff_fills_the_day(self):
        # Elinord: one price (only Price1 in the source).
        p = self.files["5790001095277.json"]["periods"][0]["p"]
        self.assertEqual(p, [0.1864] * 24)

    def test_an_hourly_tariff_with_a_hole_is_refused(self):
        # Group AO (round 7): one hour missing is no flat price.
        r = {f"Price{i}": 0.1 if i < 18 else 0.9 for i in range(1, 25)}
        self.assertEqual(prijzen._hours(r)[17], 0.9)
        r["Price18"] = None
        self.assertIsNone(prijzen._hours(r))
        r["Price18"] = "0.9"
        self.assertIsNone(prijzen._hours(r))
        self.assertEqual(prijzen._hours({"Price1": 0.2}), [0.2] * 24)

    def test_discount_is_added(self):
        # Konstant Net: tariff 0.5449 at 17-18 h, discount -0.0996.
        p = self.files["5790000683345.json"]["periods"][0]["p"]
        self.assertAlmostEqual(p[17], 0.4453)

    def test_household_by_consumption(self):
        # Hurup Elværk Net: "Nettarif fra 0-100000 kWh".
        p = self.files["5790000610839.json"]["periods"][0]["p"]
        self.assertAlmostEqual(p[17], 1.5803)

    def test_company_without_household_tariff_is_left_out(self):
        # Læsø Elnet has no C tariff; Energinet has no ChargeOwner here.
        self.assertNotIn("5790001103460.json", self.files)
        self.assertNotIn("5790000432752.json", self.files)
        names = [c["name"] for c in self.files["index.json"]["companies"]]
        self.assertNotIn("Læsø Elnet A/S", names)

    def test_one_entry_per_company_with_the_same_prices(self):
        idx = self.files["index.json"]["companies"]
        names = [c["name"] for c in idx]
        # N1 has three grid areas (016, 131, 344) with the same tariff
        # (0.0879 / 0.087854): one entry without the number. Konstant too.
        self.assertEqual(names.count("N1 A/S"), 1)
        self.assertEqual(names.count("Konstant Net A/S"), 1)
        self.assertFalse(any(n.startswith("N1 A/S -") for n in names))
        self.assertEqual(names, sorted(names, key=str.casefold))
        for c in idx:
            self.assertIn(f'{c["id"]}.json', self.files)

    def test_areas_that_differ_later_stay_apart(self):
        # Fixer 67: two areas of one company with the same tariff today,
        # but another one from 1 January 2027, are two entries.
        def rec(gln, area, price_2027):
            base = {"ChargeType": "D03", "ChargeTypeCode": "C", "Note": "Nettarif C",
                    "GLN_Number": gln, "ChargeOwner": f"Test Net A/S - {area}"}
            return [dict(base, ValidFrom="2026-10-01T00:00:00",
                         ValidTo="2027-01-01T00:00:00", Price1=0.2),
                    dict(base, ValidFrom="2027-01-01T00:00:00", ValidTo=None,
                         Price1=price_2027)]
        answer = {"records": rec("111", "001", 0.3) + rec("222", "002", 0.3)}
        idx = prijzen.grid_files(answer, GRID_TODAY, MADE_GRID)["index.json"]["companies"]
        self.assertEqual(idx, [{"name": "Test Net A/S", "id": "111"}])
        answer = {"records": rec("111", "001", 0.3) + rec("222", "002", 0.4)}
        idx = prijzen.grid_files(answer, GRID_TODAY, MADE_GRID)["index.json"]["companies"]
        self.assertEqual([c["id"] for c in idx], ["111", "222"])
        self.assertEqual([c["name"] for c in idx],
                         ["Test Net A/S - 001", "Test Net A/S - 002"])

    def test_weekly_tariff_becomes_periods(self):
        # Aal El-Net publishes week by week (weekend lower at 17-21 h).
        periods = self.files["5790001095451.json"]["periods"]
        self.assertGreater(len(periods), 2)
        for a, b in zip(periods, periods[1:]):
            self.assertEqual(a["to"], b["from"])
            self.assertNotEqual(a["p"], b["p"])

    def test_two_different_household_tariffs_give_nothing(self):
        recs = [
            {"ChargeType": "D03", "ChargeTypeCode": "A", "Note": "Nettarif C",
             "ValidFrom": "2026-11-01T00:00:00", "ValidTo": None, "Price1": 0.1},
            {"ChargeType": "D03", "ChargeTypeCode": "B", "Note": "Nettarif C time",
             "ValidFrom": "2026-11-01T00:00:00", "ValidTo": None, "Price1": 0.2},
        ]
        self.assertIsNone(prijzen.household_day(recs, "2026-11-03"))
        recs[1]["Price1"] = 0.1
        self.assertEqual(prijzen.household_day(recs, "2026-11-03"), [0.1] * 24)

    def test_newest_record_of_a_code_wins(self):
        recs = [
            {"ChargeType": "D03", "ChargeTypeCode": "A", "Note": "Nettarif C",
             "ValidFrom": "2026-01-01T00:00:00", "ValidTo": None, "Price1": 0.1},
            {"ChargeType": "D03", "ChargeTypeCode": "A", "Note": "Nettarif C",
             "ValidFrom": "2026-11-02T00:00:00", "ValidTo": None, "Price1": 0.3},
        ]
        self.assertEqual(prijzen.household_day(recs, "2026-11-01"), [0.1] * 24)
        self.assertEqual(prijzen.household_day(recs, "2026-11-03"), [0.3] * 24)

    def test_zones_per_company(self):
        # ConsumptionGridAreaHour of 27-10-2026 (one record per grid area):
        # Radius in DK2 (Zealand), N1 and Konstant in DK1 with several
        # areas, and a record that names six companies at once.
        zones = prijzen.company_zones(load("eds_gridareas_2026-10-27.json"))
        self.assertEqual(zones["radius elnet a/s"], ["DK2"])
        self.assertEqual(zones["n1 a/s"], ["DK1"])
        self.assertEqual(zones["konstant net a/s"], ["DK1"])
        self.assertEqual(zones["trefor el-net øst a/s"], ["DK2"])
        self.assertEqual(zones["trefor el-net a/s"], ["DK1"])
        for name in ("elnet midt a/s", "grindsted elnet a/s", "rah net a/s",
                     "flow elnet a/s", "veksel a/s", "tarm elværk net a/s"):
            self.assertEqual(zones[name], ["DK1"], name)
        prijzen.add_zones(self.files, zones)
        idx = {c["name"]: c for c in self.files["index.json"]["companies"]}
        self.assertEqual(idx["Radius Elnet A/S"]["zones"], ["DK2"])
        self.assertEqual(idx["N1 A/S"]["zones"], ["DK1"])
        # Every company of the list has its zone.
        self.assertTrue(all("zones" in c for c in idx.values()))

    def test_unknown_zone_is_left_out(self):
        prijzen.add_zones(self.files, {})
        self.assertFalse(any("zones" in c
                             for c in self.files["index.json"]["companies"]))

    def test_written_files_are_small(self):
        with tempfile.TemporaryDirectory() as out:
            written = prijzen.write_grid(self.answer, out, GRID_TODAY, MADE_GRID)
            self.assertIn("prijs/v1/net/index.json", written)
            self.assertIn("prijs/v1/net/5790000705689.json", written)
            for rel in written:
                self.assertLess(os.path.getsize(os.path.join(out, rel)), 8000, rel)

    def test_main_with_saved_answers(self):
        with tempfile.TemporaryDirectory() as out:
            rc = prijzen.main(["--out", out, "--min-files", "4",
                               "--input", os.path.join(FIX, "eds_dayahead_2026-11-01.json"),
                               "--grid-input", os.path.join(FIX, "eds_pricelist_2026-11-03.json")])
            self.assertEqual(rc, 0)
            self.assertTrue(os.path.exists(os.path.join(out, "prijs/v1/net/index.json")))

    def test_broken_grid_answer_does_not_stop_the_prices(self):
        with tempfile.TemporaryDirectory() as out:
            bad = os.path.join(out, "bad.json")
            with open(bad, "w") as fh:
                fh.write("{")
            rc = prijzen.main(["--out", out, "--min-files", "4",
                               "--input", os.path.join(FIX, "eds_dayahead_2026-11-01.json"),
                               "--grid-input", bad])
            self.assertEqual(rc, 0)
            self.assertFalse(os.path.exists(os.path.join(out, "prijs/v1/net")))




# -- Australia: AEMO NEMWEB (prijzen_nem.py) --------------------------------
#
# Fixtures (app/test/fixtures/), fetched on 6-12-2026 (UTC) from
# nemweb.com.au/Reports/Current:
# - nemweb_predispatchis_2026-12-07_cut.csv: PUBLIC_PREDISPATCHIS of the
#   run for 2026-12-07 05:30 NEM time, cut down to its C rows, the
#   CASE_SOLUTION and REGION_PRICES headers ("I" rows) as they are, the
#   first half hour of every region and SA1 from 10:00 to 19:30;
# - nemweb_tradingis_2026-12-07_0525.csv: PUBLIC_TRADINGIS of the 5-minute
#   interval ending 2026-12-07 05:25, whole.

import prijzen_nem  # noqa: E402


def _fix(name):
    with open(os.path.join(FIX, name), encoding="utf-8") as fh:
        return fh.read()



def _pre_csv(prices_by_end):
    """A PREDISPATCHIS CSV in the layout of the fixture (its own "I" row),
    with one REGION_PRICES row per (region, end, price)."""
    lines = _fix("nemweb_predispatchis_2026-12-07_cut.csv").splitlines()
    head = next(l for l in lines if l.startswith("I,PREDISPATCH,REGION_PRICES"))
    out = [lines[0], head]
    for region, end, price in prices_by_end:
        out.append(
            f'D,PREDISPATCH,REGION_PRICES,2,2026120703,1,{region},01,0,{price},0,'
            + ',' * 16 + f'"2026/12/07 05:01:55","{end:%Y/%m/%d %H:%M:%S}",'
            + '0,0,0,0,0,0,0,0,0,0')
    out.append(lines[-1])
    return "\n".join(out) + "\n"


NEMT = prijzen_nem.NEM


class NemParseTest(unittest.TestCase):
    def test_predispatch_fixture(self):
        p = prijzen_nem.predispatch_prices(_fix("nemweb_predispatchis_2026-12-07_cut.csv"))
        self.assertEqual(sorted(p), sorted(prijzen_nem.REGIONS))
        first = dt.datetime(2026, 12, 7, 5, 30, tzinfo=NEMT)
        self.assertAlmostEqual(p["QLD1"][first], 124.68054)
        # SA1 at 19:30 NEM time (the end of the half hour), as in the file.
        self.assertAlmostEqual(p["SA1"][dt.datetime(2026, 12, 7, 19, 30, tzinfo=NEMT)], 73.09067)
        # Negative prices are kept as they are.
        self.assertTrue(any(v < 0 for v in p["SA1"].values()))

    def test_trading_fixture(self):
        t = prijzen_nem.trading_prices(_fix("nemweb_tradingis_2026-12-07_0525.csv"))
        end = dt.datetime(2026, 12, 7, 5, 25, tzinfo=NEMT)
        self.assertEqual({r: v[end] for r, v in t.items()},
                         {"SA1": 50.65, "NSW1": 111.14, "QLD1": 114.73,
                          "TAS1": 0.01, "VIC1": 0.01})

    def test_intervention_rows_and_junk_are_skipped(self):
        end = dt.datetime(2026, 12, 7, 6, 0, tzinfo=NEMT)
        csv_text = _pre_csv([("SA1", end, 10), ("WA1", end, 5), ("NSW1", end, "nan"),
                             ("VIC1", end, 1e9)])
        bad = csv_text.replace(",SA1,01,0,10,", ",SA1,01,1,999,")
        self.assertEqual(prijzen_nem.predispatch_prices(bad), {})
        p = prijzen_nem.predispatch_prices(csv_text)
        self.assertEqual(p, {"SA1": {end: 10.0}})

    def test_half_hours_from_trading(self):
        start = dt.datetime(2026, 12, 7, 0, 0, tzinfo=NEMT)
        five = {start + dt.timedelta(minutes=5 * (i + 1)): float(i) for i in range(12)}
        # The last interval of the day ends at 24:00 (next day's 00:00).
        late = dt.datetime(2026, 12, 8, 0, 0, tzinfo=NEMT)
        for k in range(6):
            five[late - dt.timedelta(minutes=5 * k)] = -1000.0
        del five[start + dt.timedelta(minutes=60)]  # 00:55-01:00 missing
        h = prijzen_nem.half_hours_from_trading(five)
        self.assertEqual(h[start + dt.timedelta(minutes=30)], 2.5)
        self.assertNotIn(start + dt.timedelta(minutes=60), h)
        self.assertEqual(h[late], -1000.0)

    def test_half_hour_needs_the_six_grid_ends(self):
        # Review-027/088: six records, but one off the 5-minute grid, is not
        # a complete half hour.
        start = dt.datetime(2026, 12, 7, 0, 0, tzinfo=NEMT)
        five = {start + dt.timedelta(minutes=5 * (i + 1)): 10.0 for i in range(5)}
        five[start + dt.timedelta(minutes=27)] = 10.0
        self.assertEqual(prijzen_nem.half_hours_from_trading(five), {})

    def test_old_predispatch_stops_the_run(self):
        # Review-026: the newest pre-dispatch run older than three hours is
        # not mixed with today's prices.
        page = ('<A HREF="/Reports/Current/PredispatchIS_Reports/'
                'PUBLIC_PREDISPATCHIS_202612070500_20261207043500.zip">x</A>')
        now = dt.datetime(2026, 12, 7, 9, 0, tzinfo=NEMT)
        old_get = prijzen_nem._get
        prijzen_nem._get = lambda url: page.encode("latin-1")
        try:
            with self.assertRaises(RuntimeError):
                prijzen_nem.fetch(now)
        finally:
            prijzen_nem._get = old_get


class NemFileTest(unittest.TestCase):
    def _day(self, day, value=lambda i: 50.0 - 10 * i):
        start = dt.datetime(day.year, day.month, day.day, tzinfo=NEMT)
        return {start + dt.timedelta(minutes=30 * (i + 1)): value(i) for i in range(48)}

    def test_whole_day_file(self):
        day = dt.date(2026, 12, 8)
        f = prijzen_nem.day_file("SA1", day, self._day(day), MADE)
        self.assertEqual(f["zone"], "SA1")
        self.assertEqual(f["day"], "2026-12-08")
        # Midnight NEM time (UTC+10, no daylight saving) is 14:00 UTC.
        self.assertEqual(f["start"], "2026-12-07T14:00:00Z")
        self.assertEqual(f["step"], 30)
        self.assertEqual(f["unit"], "AUD/MWh")
        self.assertEqual(len(f["p"]), 48)
        self.assertEqual(f["p"][0], 50.0)
        # Far below zero (market floor) and at the cap: written as they are.
        self.assertEqual(f["p"][-1], 50.0 - 470)
        self.assertIn("AEMO", f["src"])

    def test_cap_and_floor_kept(self):
        day = dt.date(2026, 12, 8)
        f = prijzen_nem.day_file("NSW1", day,
                                 self._day(day, lambda i: 20300.0 if i == 36 else -1000.0), MADE)
        self.assertEqual(max(f["p"]), 20300.0)
        self.assertEqual(min(f["p"]), -1000.0)

    def test_missing_half_hour_no_file(self):
        day = dt.date(2026, 12, 8)
        d = self._day(day)
        d.pop(next(iter(d)))
        self.assertIsNone(prijzen_nem.day_file("SA1", day, d, MADE))

    def test_today_from_trading_and_predispatch(self):
        today = dt.date(2026, 12, 7)
        start = dt.datetime(2026, 12, 7, tzinfo=NEMT)
        now = dt.datetime(2026, 12, 7, 5, 10, tzinfo=NEMT)
        # Pre-dispatch from the half hour ending 05:30 to 24:00.
        pre = [("VIC1", start + dt.timedelta(minutes=30 * (i + 1)), -5.5)
               for i in range(10, 48)]
        # Trading: every 5 minutes from 00:05 to 05:10 at 7.0.
        lines = _fix("nemweb_tradingis_2026-12-07_0525.csv").splitlines()
        trading = []
        for k in range(1, 63):
            end = start + dt.timedelta(minutes=5 * k)
            trading.append("\n".join(
                l.replace('"2026/12/07 05:25:00"', f'"{end:%Y/%m/%d %H:%M:%S}"')
                 .replace(",VIC1,65,0.01,", ",VIC1,65,7.0,")
                for l in lines))
        files = prijzen_nem.build(_pre_csv(pre), trading, now, MADE)
        self.assertEqual(list(files), ["prijs/v1/VIC1/2026-12-07.json"])
        p = files["prijs/v1/VIC1/2026-12-07.json"]["p"]
        self.assertEqual(p[:10], [7.0] * 10)
        self.assertEqual(p[10:], [-5.5] * 38)

    def test_run_writes_files(self):
        day = dt.date(2026, 12, 8)
        pre = [(r, e, v) for r in ("QLD1", "TAS1") for e, v in self._day(day).items()]
        with tempfile.TemporaryDirectory() as d:
            src = os.path.join(d, "pre.csv")
            with open(src, "w", encoding="utf-8") as fh:
                fh.write(_pre_csv(pre))
            out = os.path.join(d, "out")
            now = dt.datetime(2026, 12, 7, 13, 0, tzinfo=NEMT)
            written = prijzen_nem.run(out, MADE, src, [], now)
            self.assertEqual(written, ["prijs/v1/QLD1/2026-12-08.json",
                                       "prijs/v1/TAS1/2026-12-08.json"])
            with open(os.path.join(out, written[0]), encoding="utf-8") as fh:
                self.assertEqual(json.load(fh)["start"], "2026-12-07T14:00:00Z")

    def test_listing_and_stamp(self):
        html = ('<A HREF="/Reports/CURRENT/TradingIS_Reports/PUBLIC_TRADINGIS_202612070525_0000000552607782.zip">x</A>'
                '<A HREF="/Reports/CURRENT/Other/PUBLIC_X_202612070525_1.zip">y</A>')
        got = prijzen_nem.listing(prijzen_nem.TRADING_DIR, html)
        self.assertEqual(len(got), 1)
        self.assertEqual(prijzen_nem.stamp_of(got[0]),
                         dt.datetime(2026, 12, 7, 5, 25, tzinfo=NEMT))


# -- The stop list (prijzen_stop.py, repository variable PRIJZEN_STOP) -------

WORKFLOW = os.path.join(HERE, "..", "..", ".github", "workflows", "prijzen.yml")


class StopListTest(unittest.TestCase):
    P = staticmethod(prijzen_stop.parse)

    def test_empty_and_blank_stop_nothing(self):
        for text in (None, "", "   ", " , ,, ", "\n\t"):
            stop = self.P(text)
            self.assertFalse(stop, repr(text))
            self.assertEqual(stop.prijzen, frozenset())
            self.assertEqual(stop.schattingen, frozenset())

    def test_zone_codes_any_case_and_separator(self):
        stop = self.P(" nzni ;  JP3,nsw1  ")
        self.assertEqual(stop.prijzen, {"NZNI", "JP3", "NSW1"})
        # NZNI and NSW1 also have a forecast ahead; JEPX has no estimate.
        self.assertEqual(stop.schattingen, {"NZNI", "NSW1"})

    def test_an_energinet_zone_stops_every_european_estimate(self):
        stop = self.P("DE")
        self.assertEqual(stop.prijzen, {"DE"})
        self.assertEqual(stop.schattingen, set(prijzen_stop.EUROPE_ESTIMATES))
        self.assertIn("NL", stop.schattingen)
        self.assertNotIn("ON", stop.schattingen)

    def test_estimate_zone_alone(self):
        stop = self.P("BE")
        self.assertEqual(stop.prijzen, set())
        self.assertEqual(stop.schattingen, {"BE"})
        # NL: the estimate, and prijzen_nl.py's price folder (not in use).
        self.assertEqual(self.P("nl"), prijzen_stop.Stop(frozenset({"NL"}), frozenset({"NL"})))
        self.assertEqual(self.P("it_nord").schattingen, {"IT_NORD"})

    def test_groups(self):
        e = self.P("energinet")
        self.assertEqual(e.prijzen, {"DE", "DK1", "DK2", "NO2", "SE3", "SE4"})
        self.assertIn("NL", e.schattingen)
        self.assertEqual(self.P("aemo").prijzen, {"NSW1", "QLD1", "VIC1", "SA1", "TAS1"})
        self.assertEqual(self.P("aemo").schattingen, {"NSW1", "QLD1", "VIC1", "SA1", "TAS1"})
        self.assertEqual(self.P("EA"), prijzen_stop.Stop(frozenset({"NZNI", "NZSI"}),
                                                       frozenset({"NZNI", "NZSI"})))
        self.assertEqual(self.P("ieso"), prijzen_stop.Stop(frozenset({"ON"}), frozenset({"ON"})))
        self.assertEqual(self.P("jepx").prijzen, {f"JP{i}" for i in range(1, 10)})
        self.assertEqual(self.P("jepx").schattingen, set())
        s = self.P("schatting")
        self.assertEqual(s.prijzen, set())
        self.assertEqual(s.schattingen, set(prijzen_stop.ESTIMATE_ZONES))
        a = self.P("alles")
        self.assertEqual(a.prijzen, set(prijzen_stop.PRICE_ZONES))
        self.assertEqual(a.schattingen, set(prijzen_stop.ESTIMATE_ZONES))
        both = self.P("DE,DK1,NL,jepx")
        self.assertEqual(both.prijzen, {"DE", "DK1", "NL"} | {f"JP{i}" for i in range(1, 10)})

    def test_unknown_codes_are_rejected_loudly(self):
        for text in ("DK3", "DE,XX", "nordpool", "NZ", "AU", "energinet,DE,foo,bar", "D E"):
            with self.assertRaises(ValueError, msg=text):
                self.P(text)
        with self.assertRaises(ValueError) as cm:
            self.P("DE, foo ,DK9")
        msg = str(cm.exception)
        self.assertIn("foo", msg)
        self.assertIn("DK9", msg)
        self.assertIn("energinet", msg)  # names what is allowed

    def test_from_env(self):
        self.assertFalse(prijzen_stop.from_env({}))
        self.assertEqual(prijzen_stop.from_env({"PRIJZEN_STOP": "ieso"}).prijzen, {"ON"})
        with self.assertRaises(ValueError):
            prijzen_stop.from_env({"PRIJZEN_STOP": "DK1,oops"})

    def test_cli(self):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            self.assertEqual(prijzen_stop.main(["--lijst", "ieso,DK1", "prijzen"]), 0)
            self.assertEqual(prijzen_stop.main(["--lijst", "x", "check"]), 2)
        self.assertEqual(out.getvalue().split(), ["DK1", "ON"])
        self.assertIn("::error::", err.getvalue())

    def test_lists_match_the_writers(self):
        # The zone lists must follow the code that writes the files.
        self.assertEqual(set(prijzen_stop.ENERGINET), set(prijzen.ZONES))
        self.assertEqual(prijzen_stop.AEMO, prijzen.NEM_ZONES)
        import prijzen_nem
        import prijzen_jepx
        self.assertEqual(prijzen_stop.AEMO, prijzen_nem.REGIONS)
        self.assertEqual(prijzen_stop.JEPX, tuple(prijzen_jepx.AREAS))
        self.assertEqual(prijzen.MARKET_ZONES["jepx"], prijzen_stop.JEPX)
        self.assertEqual(prijzen.MARKET_ZONES["nz"], prijzen_stop.EA)
        self.assertEqual(prijzen.MARKET_ZONES["ieso"], prijzen_stop.IESO)
        self.assertEqual(prijzen.MARKET_ZONES["pl"], prijzen_stop.PSE)
        self.assertEqual(set(prijzen.MARKET_ZONES), set(prijzen.MARKETS))
        from prijsschatting import zones
        self.assertEqual(prijzen_stop.EUROPE_ESTIMATES, zones.ESTIMATE_ZONES)
        # 24-12-2026: the estimate has no Energinet anchors any more.
        self.assertFalse(hasattr(zones, "ANCHORS"))

    def test_paths(self):
        stop = self.P("DK1")
        self.assertTrue(prijzen_stop.stopped("prijs/v1/DK1/2026-12-24.json", stop))
        self.assertTrue(prijzen_stop.stopped("prijs/v1/schatting/NL/2026-12-24.json", stop))
        self.assertFalse(prijzen_stop.stopped("prijs/v1/DE/2026-12-24.json", stop))
        self.assertFalse(prijzen_stop.stopped("prijs/v1/net/index.json", stop))
        self.assertFalse(prijzen_stop.stopped("prijs/v1/schatting/kwaliteit.json", stop))
        self.assertFalse(prijzen_stop.stopped("prijs/v1/schatting/DK1/2026-12-24.json", stop))


class StopFilesTest(unittest.TestCase):
    ANSWER = os.path.join(FIX, "eds_dayahead_2026-11-01.json")

    def run_main(self, stop, *args):
        err = io.StringIO()
        with tempfile.TemporaryDirectory() as out, contextlib.redirect_stderr(err), \
                contextlib.redirect_stdout(io.StringIO()), \
                mock.patch.dict(os.environ, {prijzen_stop.ENV: stop}):
            rc = prijzen.main(["--out", out, "--input", self.ANSWER, *args])
            files = sorted(os.path.relpath(os.path.join(r, f), out).replace(os.sep, "/")
                           for r, _, fs in os.walk(out) for f in fs)
        return rc, files, err.getvalue()

    def test_stopped_zone_gets_no_file(self):
        rc, files, err = self.run_main("DK1", "--min-files", "2")
        self.assertEqual(rc, 0)
        self.assertEqual(files, ["prijs/v1/DE/2026-11-01.json", "prijs/v1/DE/2026-11-02.json"])
        self.assertIn("Gestopt", err)

    def test_default_min_files_counts_only_live_zones(self):
        # The fixture has DE and DK1: with the other four stopped, the
        # default (one day per zone) asks for 2 files, not 6.
        rc, files, _ = self.run_main("DK2,NO2,SE3,SE4")
        self.assertEqual(rc, 0)
        self.assertEqual(len(files), 4)
        self.assertEqual(self.run_main("")[0], 1)

    def test_all_energinet_stopped_asks_nothing(self):
        with mock.patch.object(prijzen, "fetch") as fetch, \
                mock.patch.object(prijzen, "fetch_grid", side_effect=OSError("offline")), \
                mock.patch.object(prijzen, "run_markets", return_value=[]), \
                mock.patch.dict(sys.modules, {"prijzen_nem": mock.Mock(run=lambda o, m: [])}), \
                mock.patch.dict(os.environ, {prijzen_stop.ENV: "energinet"}), \
                tempfile.TemporaryDirectory() as out, \
                contextlib.redirect_stderr(io.StringIO()), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(prijzen.main(["--out", out]), 0)
            fetch.assert_not_called()
            self.assertFalse(os.path.exists(os.path.join(out, "prijs", "v1", "DK1")))
            self.assertFalse(os.path.exists(os.path.join(out, "morgen_ontbreekt.txt")))

    def test_unknown_code_stops_the_run(self):
        rc, files, err = self.run_main("DK1,typo", "--min-files", "0")
        self.assertEqual(rc, 2)
        self.assertEqual(files, [])
        self.assertIn("typo", err)

    def test_missing_tomorrow_ignores_stopped_zones(self):
        late = dt.datetime(2026, 11, 1, 15, 0, tzinfo=dt.timezone.utc)
        self.assertEqual(len(prijzen.missing_tomorrow([], late)), 6)
        self.assertEqual(prijzen.missing_tomorrow([], late, skip=frozenset(prijzen.ZONES)), [])

    def test_markets_and_nem_respect_the_stop(self):
        ran = []

        def fake_run(out_dir, made):
            ran.append(out_dir)
            rels = ["prijs/v1/NZNI/2026-11-02.json", "prijs/v1/NZSI/2026-11-02.json"]
            for rel in rels:
                os.makedirs(os.path.dirname(os.path.join(out_dir, rel)), exist_ok=True)
                with open(os.path.join(out_dir, rel), "w") as fh:
                    fh.write("{}")
            return rels

        with tempfile.TemporaryDirectory() as out, \
                mock.patch.dict(sys.modules, {"prijzen_nz": mock.Mock(run=fake_run)}), \
                contextlib.redirect_stderr(io.StringIO()):
            got = prijzen.run_markets(["nz"], out, MADE, prijzen_stop.parse("NZSI"))
            self.assertEqual(got, ["prijs/v1/NZNI/2026-11-02.json"])
            self.assertFalse(os.path.exists(os.path.join(out, "prijs/v1/NZSI/2026-11-02.json")))
            self.assertEqual(prijzen.run_markets(["nz"], out, MADE, prijzen_stop.parse("ea")), [])
            self.assertEqual(len(ran), 1)  # the stopped market was not even run


def _jobs(text):
    """The workflow's jobs as {name: block text}, from the text itself
    (no YAML package needed; the YAML test below checks the same)."""
    body = text[text.index("\njobs:\n"):]
    parts = re.split(r"\n  ([a-z][a-z-]*):\n", body)
    return dict(zip(parts[1::2], parts[2::2]))


def _stoplijst_script(text):
    block = _jobs(text)["stoplijst"]
    start = block.index("python3 -I - <<'PY'\n") + len("python3 -I - <<'PY'\n")
    end = block.index("\n          PY\n", start)
    return textwrap.dedent(block[start:end])


class WorkflowStopTest(unittest.TestCase):
    """prijzen.yml: the stop list reaches every job that builds or
    uploads, the delete step lives in the workflow itself, and the
    workflow's own parser agrees with prijzen_stop.py."""

    BUILD_OR_UPLOAD = ("stoplijst", "bestanden", "schatting", "schatting-upload", "stoppen")

    @classmethod
    def setUpClass(cls):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../.github')):
            raise __import__('unittest').SkipTest('needs workflow files that are not in the open export')
        with open(WORKFLOW, encoding="utf-8") as fh:
            cls.text = fh.read()
        cls.jobs = _jobs(cls.text)

    def test_every_building_or_uploading_job_gets_the_list(self):
        for name in self.BUILD_OR_UPLOAD:
            # Energinet is always stopped (24-12-2026, case EDSC0001029).
            self.assertIn("PRIJZEN_STOP: energinet ${{ vars.PRIJZEN_STOP }}", self.jobs[name], name)
        # Every job with the Bunny key (it uploads) is among them.
        for name, block in self.jobs.items():
            if "BUNNY_STORAGE_PASSWORD" in block:
                self.assertIn(name, self.BUILD_OR_UPLOAD, name)
        # The builders wait for the list (a typo stops their uploads).
        for name in ("bestanden", "schatting", "stoppen"):
            self.assertRegex(self.jobs[name], r"needs: (stoplijst|\[stoplijst)", name)
        self.assertIn("needs: [stoplijst, schatting]", self.jobs["schatting-upload"])

    def test_uploads_drop_stopped_zones(self):
        self.assertIn('for z in $STOP_PRIJZEN; do', self.jobs["bestanden"])
        self.assertIn('rm -rf "prijs/v1/$z"', self.jobs["bestanden"])
        up = self.jobs["schatting-upload"]
        self.assertIn('rm -rf "prijs/v1/schatting/$z"', up)
        self.assertIn('python3 -I -c "$KWALITEIT_STOP_PY"', up)
        # With a stop, kwaliteit.json goes up first.
        self.assertLess(up.index('files="$(find prijs/v1/schatting -name kwaliteit.json)'),
                        up.index('files="$(find prijs/v1/schatting -name \'*.json\' ! -name kwaliteit.json'))

    def test_delete_step_lives_in_the_workflow(self):
        stop = self.jobs["stoppen"]
        # No checkout: nothing of the tag data-prod runs here.
        self.assertNotIn("actions/checkout", stop)
        self.assertNotIn("app/tool", stop)
        self.assertIn("-X DELETE", stop)
        self.assertIn('-H "AccessKey: $BUNNY_KEY"', stop)
        self.assertIn("secrets.BUNNY_STORAGE_PASSWORD", stop)
        # kwaliteit.json is put up before anything is deleted.
        self.assertLess(stop.index("--upload-file kwaliteit.json"), stop.index("-X DELETE"))
        self.assertIn("https://api.bunny.net/purge", stop)
        self.assertIn("needs.stoplijst.outputs.actief == '1'", stop)
        self.assertNotIn("alleen_stop", stop.split("steps:")[0])  # runs also with it

    def test_manual_trigger(self):
        self.assertIn("      alleen_stop:\n", self.text)
        for name in ("bestanden", "schatting"):
            self.assertIn("!inputs.alleen_stop", self.jobs[name], name)
        self.assertIn("stop-melding", self.jobs)

    def test_yaml_loads(self):
        try:
            import yaml
        except ImportError:
            self.skipTest("no PyYAML here; the text checks above still ran")
        doc = yaml.safe_load(self.text)
        jobs = doc["jobs"]
        self.assertEqual(set(jobs), set(self.jobs))
        for name in self.BUILD_OR_UPLOAD:
            self.assertEqual(jobs[name]["env"]["PRIJZEN_STOP"], "energinet ${{ vars.PRIJZEN_STOP }}")
        on = doc.get("on", doc.get(True))
        self.assertEqual(on["workflow_dispatch"]["inputs"]["alleen_stop"]["type"], "boolean")
        steps = jobs["stoppen"]["steps"]
        self.assertTrue(any("-X DELETE" in s.get("run", "") for s in steps))
        self.assertIn("KWALITEIT_STOP_PY", doc["env"])
        script = next(s["run"] for s in jobs["stoplijst"]["steps"] if s.get("id") == "lijst")
        self.assertIn(_stoplijst_script(self.text), script)

    def run_workflow_parser(self, text):
        with tempfile.TemporaryDirectory() as d:
            out = os.path.join(d, "out")
            open(out, "w").close()
            env = {k: v for k, v in os.environ.items() if k != prijzen_stop.ENV}
            env.update(PRIJZEN_STOP=text, GITHUB_OUTPUT=out)
            r = subprocess.run([sys.executable, "-I", "-"], input=_stoplijst_script(self.text),
                               text=True, capture_output=True, env=env)
            with open(out, encoding="utf-8") as fh:
                got = dict(line.split("=", 1) for line in fh.read().splitlines())
        return r.returncode, got, r.stdout

    def test_workflow_parser_agrees_with_prijzen_stop(self):
        for text in ("", "  ", "DE", "dk1, nl", "energinet", "aemo", "ea", "ieso", "jepx",
                     "schatting", "alles", "BE;ON NZSI", "it_nord,JP9", "energinet,schatting"):
            rc, got, _ = self.run_workflow_parser(text)
            want = prijzen_stop.parse(text)
            self.assertEqual(rc, 0, text)
            self.assertEqual(got["prijzen"].split(), sorted(want.prijzen), text)
            self.assertEqual(got["schattingen"].split(), sorted(want.schattingen), text)
            self.assertEqual(got["actief"], "1" if want else "0", text)
        for text in ("DK3", "DE,oops", "NZ"):
            rc, got, stdout = self.run_workflow_parser(text)
            self.assertEqual(rc, 1, text)
            self.assertEqual(got, {}, text)
            self.assertIn("::error::", stdout)

    def test_kwaliteit_rewrite_in_the_workflow(self):
        # The workflow's own rewrite of kwaliteit.json (used whatever code
        # made the file) gives what prijsschatting itself would write.
        start = self.text.index("  KWALITEIT_STOP_PY: |\n") + len("  KWALITEIT_STOP_PY: |\n")
        script = textwrap.dedent(self.text[start:self.text.index("\njobs:\n")])
        from prijsschatting import kwaliteit
        today = dt.date(2026, 12, 23)
        stop = prijzen_stop.parse("energinet,ieso,NZSI")
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "kwaliteit.json")
            kwaliteit.write(kwaliteit.build(today), d)
            os.replace(os.path.join(d, kwaliteit.REL_PATH), path)
            env = dict(os.environ, STOP_SCHATTINGEN=" ".join(sorted(stop.schattingen)))
            r = subprocess.run([sys.executable, "-I", "-c", script, path], env=env,
                               text=True, capture_output=True)
            self.assertEqual(r.returncode, 0, r.stderr)
            with open(path, encoding="utf-8") as fh:
                got = json.load(fh)
        want = kwaliteit.build(today, stopped=stop.schattingen)
        self.assertEqual(kwaliteit.validate(got), [])
        self.assertEqual(got["zones"], want["zones"])
        for z in ("NL", "BE", "ON", "NZSI"):
            self.assertIs(got["zones"][z]["gepubliceerd"], False, z)
            self.assertEqual(got["zones"][z]["waarom_niet"], "Tijdelijk gestopt.", z)
        self.assertNotIn("NZNI", got["zones"])

    def run_check(self, local, cdn, key="true", purge_helps=False):
        """The step "Controle" with a fake curl that serves [cdn] and a
        sleep that does not wait. [purge_helps]: the second purge makes
        the CDN fetch the new files."""
        block = self.jobs["bestanden"]
        block = block[block.index("- name: Controle (openbaar te lezen?)"):]
        block = block[block.index("        run: |\n") + len("        run: |\n"):]
        script = textwrap.dedent(block[:block.index("\n\n")])
        with tempfile.TemporaryDirectory() as d:
            for top, files in (("tmp/prijs", local), ("cdn", cdn)):
                os.makedirs(os.path.join(d, top), exist_ok=True)
                for rel, body in files.items():
                    path = os.path.join(d, top, rel)
                    os.makedirs(os.path.dirname(path), exist_ok=True)
                    with open(path, "w", encoding="utf-8") as fh:
                        fh.write(body)
            tools = os.path.join(d, "bin")
            os.makedirs(tools)
            for name, text in (("sleep", "exit 0"), ("curl", (
                    'while [ $# -gt 1 ]; do [ "$1" = -o ] && out="$2"; shift; done\n'
                    f'f="{d}/cdn/${{1#https://cdn/}}"\n'
                    'if [ -f "$f" ]; then cp "$f" "$out"; printf 200; else printf 404; fi'))):
                path = os.path.join(tools, name)
                with open(path, "w", encoding="utf-8") as fh:
                    fh.write("#!/bin/bash\n" + text + "\n")
                os.chmod(path, 0o755)
            os.makedirs(os.path.join(d, "tmp/prijs/prijs/v1"), exist_ok=True)
            os.makedirs(os.path.join(d, "weer"))
            with open(os.path.join(d, "weer/cdn_purge.py"), "w", encoding="utf-8") as fh:
                fh.write("import shutil\n" + (
                    f"shutil.copytree({d + '/tmp/prijs'!r}, {d + '/cdn'!r}, dirs_exist_ok=True)\n"
                    if purge_helps else ""))
            r = subprocess.run(["bash", "-e", "-c", script], cwd=d, text=True, capture_output=True,
                               env={**os.environ, "PATH": tools + os.pathsep + os.environ["PATH"],
                                    "RUNNER_TEMP": os.path.join(d, "tmp"),
                                    "PUBLIC_URL": "https://cdn/", "HAS_PURGE_KEY": key})
        return r.returncode, r.stdout

    def test_the_check_reads_the_files_of_this_run(self):
        files = {"prijs/v1/JP3/2026-12-25.json": "new", "prijs/v1/net/index.json": "n"}
        self.assertEqual(self.run_check(files, files)[0], 0)
        old = {**files, "prijs/v1/net/index.json": "old"}
        code, out = self.run_check(files, old)
        self.assertEqual(code, 1)
        self.assertIn("oude kopie van: prijs/v1/net/index.json", out)
        # The edge kept a copy from a lagging replica: purged once more.
        self.assertEqual(self.run_check(files, old, purge_helps=True)[0], 0)
        # Without the purge key an old copy is only a warning.
        code, out = self.run_check(files, old, key="false")
        self.assertEqual(code, 0)
        self.assertIn("::warning::", out)
        code, out = self.run_check(files, {"prijs/v1/net/index.json": "n"}, key="false")
        self.assertEqual(code, 1)
        self.assertIn("JP3/2026-12-25.json(404)", out)
        self.assertEqual(self.run_check({}, {})[0], 1)

    def test_the_cdn_is_purged_between_upload_and_check(self):
        job = self.jobs["bestanden"]
        self.assertLess(job.index("- name: Naar Bunny.net"), job.index("--versions prijs/v1"))
        self.assertLess(job.index("--versions prijs/v1"), job.index("- name: Controle ("))

    def test_the_estimate_runs_twice_a_week_while_it_is_not_published(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', 'tool/data_versheid.py')):
            raise __import__('unittest').SkipTest('needs tool/data_versheid.py, which is not in the open export')
        job = self.jobs["schatting"]
        self.assertIn("- cron: \"10 19 * * *\"", self.text)
        self.assertIn("github.event.schedule == '10 19 * * *'", job)
        step = job[job.index("        id: klaar"):]
        step = step[step.index("        run: |\n") + 15:]
        script = textwrap.dedent(step[:step.index("\n\n")])
        for event, publish, day, done in (
                ("schedule", "", "2", True), ("schedule", "", "4", False),
                ("schedule", "1", "2", False), ("workflow_dispatch", "", "2", False)):
            with tempfile.TemporaryDirectory() as d:
                os.makedirs(os.path.join(d, "app/tool/prijsschatting"))
                open(os.path.join(d, "app/tool/prijsschatting/__main__.py"), "w").close()
                with open(os.path.join(d, "app/tool/data_versheid.py"), "w") as fh:
                    fh.write("# schatting-klaar\n")
                with open(os.path.join(d, "date"), "w") as fh:
                    fh.write(f"#!/bin/bash\necho {day}\n")
                os.chmod(os.path.join(d, "date"), 0o755)
                out = os.path.join(d, "out")
                open(out, "w").close()
                r = subprocess.run(["bash", "-e", "-c", script], cwd=d, capture_output=True,
                                   text=True, env={**os.environ, "GITHUB_EVENT_NAME": event,
                                                   "PUBLICEREN": publish, "GITHUB_OUTPUT": out,
                                                   "PUBLIC_URL": "",
                                                   "PATH": d + os.pathsep + os.environ["PATH"]})
                self.assertEqual(r.returncode, 0, r.stderr)
                with open(out) as fh:
                    self.assertEqual("klaar=1" in fh.read(), done, (event, publish, day))

    def test_run_scripts_are_valid_bash(self):
        try:
            import yaml
        except ImportError:
            self.skipTest("no PyYAML here")
        doc = yaml.safe_load(self.text)
        for name, job in doc["jobs"].items():
            for step in job["steps"]:
                if "run" not in step:
                    continue
                script = re.sub(r"\$\{\{[^}]*\}\}", "x", step["run"])
                r = subprocess.run(["bash", "-n"], input=script, text=True, capture_output=True)
                self.assertEqual(r.returncode, 0, f"{name}: {step.get('name')}: {r.stderr}")


if __name__ == "__main__":
    unittest.main()
