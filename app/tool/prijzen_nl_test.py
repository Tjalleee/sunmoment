"""Tests for tool/prijzen_nl.py (Dutch prices, built ahead behind
kNlPrices; refuses to run without a written licence).

    python -I -m unittest discover -s app/tool -p 'prijzen_nl_test.py'

Fixture (app/test/fixtures/): entsoe_a44_nl_2026-12-21_sample.xml, a
constructed sample in the shape of an ENTSO-E A44 answer (no download:
there is no licence to fetch the data).
"""

import contextlib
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
import prijzen_nl  # noqa: E402

FIX = os.path.join(HERE, "..", "test", "fixtures", "entsoe_a44_nl_2026-12-21_sample.xml")
MADE = dt.datetime(2026, 12, 21, 12, 0, tzinfo=dt.timezone.utc)
UTC = dt.timezone.utc
NS = "urn:iec62325.351:tc57wg16:451-3:publicationdocument:7:3"


def _fixture():
    with open(FIX, encoding="utf-8") as fh:
        return fh.read()


def _a44(start, end, res, points, curve="A03", zone="10YNL----------L"):
    pts = "".join(f"<Point><position>{p}</position><price.amount>{v}</price.amount></Point>"
                  for p, v in points)
    return (f'<Publication_MarketDocument xmlns="{NS}"><type>A44</type><TimeSeries>'
            f"<in_Domain.mRID>{zone}</in_Domain.mRID>"
            f"<contract_MarketAgreement.type>A01</contract_MarketAgreement.type>"
            f"<currency_Unit.name>EUR</currency_Unit.name>"
            f"<price_Measure_Unit.name>MWH</price_Measure_Unit.name>"
            f"<curveType>{curve}</curveType><Period><timeInterval>"
            f"<start>{start}</start><end>{end}</end></timeInterval>"
            f"<resolution>{res}</resolution>{pts}</Period></TimeSeries>"
            f"</Publication_MarketDocument>")


@contextlib.contextmanager
def _licensed():
    """As if the licence were there: the variable and the source named."""
    with mock.patch.dict(os.environ, {prijzen_nl.LICENSED_ENV: "1"}), \
            mock.patch.object(prijzen_nl, "SOURCE", "Testbron"), \
            mock.patch.object(prijzen_nl, "LICENCE", "testlicentie"):
        yield


class RefusalTest(unittest.TestCase):
    def test_refuses_without_the_variable(self):
        why = prijzen_nl.refusal({})
        self.assertIn("licentie", why)
        self.assertIn(prijzen_nl.LICENSED_ENV, why)
        self.assertIsNotNone(prijzen_nl.refusal({prijzen_nl.LICENSED_ENV: "yes"}))

    def test_refuses_while_the_source_is_not_named(self):
        # As shipped: the placeholder source, no licence text.
        self.assertEqual(prijzen_nl.SOURCE, prijzen_nl.SOURCE_PENDING)
        self.assertEqual(prijzen_nl.LICENCE, "")
        why = prijzen_nl.refusal({prijzen_nl.LICENSED_ENV: "1"})
        self.assertIn("SOURCE", why)

    def test_main_refuses_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as out, \
                mock.patch.dict(os.environ, {}, clear=True):
            err = io.StringIO()
            with contextlib.redirect_stderr(err), \
                    mock.patch.object(prijzen_nl, "fetch") as fetch:
                code = prijzen_nl.main(["--out", out])
            self.assertEqual(code, 2)
            fetch.assert_not_called()
            self.assertIn("Geweigerd", err.getvalue())
            self.assertEqual(os.listdir(out), [])

    def test_runs_with_the_licence(self):
        with _licensed():
            self.assertIsNone(prijzen_nl.refusal())

    def test_token_is_not_in_errors(self):
        with mock.patch.dict(os.environ, {prijzen_nl.TOKEN_ENV: "geheim123"}), \
                mock.patch("urllib.request.urlopen", side_effect=OSError("down")), \
                mock.patch("time.sleep"):
            with self.assertRaises(RuntimeError) as e:
                prijzen_nl.fetch(dt.date(2026, 12, 21))
        self.assertNotIn("geheim123", str(e.exception))


class ParseTest(unittest.TestCase):
    def test_fixture_quarters_filled_forward(self):
        p = prijzen_nl.parse_a44(_fixture())
        q = p[15]
        start = dt.datetime(2026, 12, 20, 23, tzinfo=UTC)
        self.assertEqual(len(q), 96)
        self.assertEqual(q[start], 80.0)
        # Positions 2-4 left out (A03): the price of position 1.
        self.assertEqual(q[start + dt.timedelta(minutes=45)], 80.0)
        self.assertEqual(q[start + dt.timedelta(minutes=15 * 4)], 75.5)
        self.assertEqual(q[start + dt.timedelta(minutes=15 * 28)], -3.2)
        self.assertEqual(q[start + dt.timedelta(minutes=15 * 40)], 0.0)
        # The last quarter: filled from position 89 up to the Period's end.
        self.assertEqual(q[start + dt.timedelta(minutes=15 * 95)], 90.1)
        # The other zone's 999 is not read.
        self.assertNotIn(999.0, q.values())
        self.assertEqual(len(p[60]), 48)

    def test_acknowledgement_is_no_data(self):
        ack = ('<Acknowledgement_MarketDocument xmlns="urn:iec62325.351:tc57wg16:451-1:'
               'acknowledgementdocument:7:0"><Reason><code>999</code>'
               '<text>No matching data found</text></Reason></Acknowledgement_MarketDocument>')
        self.assertEqual(prijzen_nl.parse_a44(ack), {})

    def test_resolutions(self):
        self.assertEqual(prijzen_nl.minutes_of("PT15M"), 15)
        self.assertEqual(prijzen_nl.minutes_of("PT60M"), 60)
        self.assertEqual(prijzen_nl.minutes_of("PT1H"), 60)
        self.assertIsNone(prijzen_nl.minutes_of("P1D"))
        self.assertIsNone(prijzen_nl.minutes_of("PT"))

    def test_a01_curve_is_not_filled(self):
        xml = _a44("2026-12-20T23:00Z", "2026-12-21T23:00Z", "PT60M",
                   [(1, "10"), (3, "30")], curve="A01")
        h = prijzen_nl.parse_a44(xml)[60]
        self.assertEqual(len(h), 2)

    def test_not_a_number_is_not_filled_over(self):
        pts = [(i, "50") for i in range(1, 25)]
        pts[5] = (6, "NaN")
        xml = _a44("2026-12-20T23:00Z", "2026-12-21T23:00Z", "PT60M", pts, curve="A01")
        p = prijzen_nl.parse_a44(xml)
        self.assertEqual(len(p[60]), 23)
        self.assertIsNone(prijzen_nl.day_file(dt.date(2026, 12, 21), p, MADE))

    def test_two_series_disagreeing_drop_the_step(self):
        a = _a44("2026-12-20T23:00Z", "2026-12-21T23:00Z", "PT60M", [(1, "10")])
        b = _a44("2026-12-20T23:00Z", "2026-12-21T23:00Z", "PT60M", [(1, "10"), (5, "11")])
        # One document with both series.
        body = a.replace("</Publication_MarketDocument>", "") + \
            b[b.index("<TimeSeries>"):]
        h = prijzen_nl.parse_a44(body)[60]
        start = dt.datetime(2026, 12, 20, 23, tzinfo=UTC)
        self.assertEqual(h[start], 10.0)
        self.assertNotIn(start + dt.timedelta(hours=4), h)


class FileTest(unittest.TestCase):
    def test_steps_per_day(self):
        self.assertEqual(prijzen_nl.steps_in(dt.date(2026, 12, 21), 15), 96)
        self.assertEqual(prijzen_nl.steps_in(dt.date(2027, 3, 28), 15), 92)
        self.assertEqual(prijzen_nl.steps_in(dt.date(2026, 10, 25), 15), 100)
        self.assertEqual(prijzen_nl.steps_in(dt.date(2026, 10, 25), 60), 25)

    def test_quarters_preferred_hours_as_fallback(self):
        files = prijzen_nl.build(prijzen_nl.parse_a44(_fixture()),
                                 [dt.date(2026, 12, 21), dt.date(2026, 12, 22)], MADE)
        today = files["prijs/v1/NL/2026-12-21.json"]
        self.assertEqual(today["step"], 15)
        self.assertEqual(len(today["p"]), 96)
        self.assertEqual(today["start"], "2026-12-20T23:00:00Z")
        self.assertEqual(today["zone"], "NL")
        self.assertEqual(today["unit"], "EUR/MWh")
        self.assertEqual(today["v"], 1)
        tomorrow = files["prijs/v1/NL/2026-12-22.json"]
        self.assertEqual(tomorrow["step"], 60)
        self.assertEqual(tomorrow["p"][:13], [55.0] * 12 + [10.0])
        self.assertEqual(tomorrow["p"][-1], 95.0)

    def test_spring_dst_day(self):
        # 29 March 2026: 23 hours, from 23:00 UTC the evening before.
        xml = _a44("2026-03-28T23:00Z", "2026-03-29T22:00Z", "PT15M", [(1, "40")])
        f = prijzen_nl.day_file(dt.date(2026, 3, 29), prijzen_nl.parse_a44(xml), MADE)
        self.assertEqual(f["start"], "2026-03-28T23:00:00Z")
        self.assertEqual(len(f["p"]), 92)

    def test_autumn_dst_day(self):
        # 25 October 2026: 25 hours, from 22:00 UTC the evening before.
        xml = _a44("2026-10-24T22:00Z", "2026-10-25T23:00Z", "PT15M", [(1, "40"), (100, "41")])
        f = prijzen_nl.day_file(dt.date(2026, 10, 25), prijzen_nl.parse_a44(xml), MADE)
        self.assertEqual(f["start"], "2026-10-24T22:00:00Z")
        self.assertEqual(len(f["p"]), 100)
        self.assertEqual(f["p"][-1], 41.0)

    def test_incomplete_day_no_file(self):
        # The Period stops an hour early: no quarter covers 22:00-23:00 UTC.
        xml = _a44("2026-12-20T23:00Z", "2026-12-21T22:00Z", "PT15M", [(1, "40")])
        self.assertIsNone(prijzen_nl.day_file(dt.date(2026, 12, 21),
                                              prijzen_nl.parse_a44(xml), MADE))

    def test_main_with_licence_writes_files(self):
        with _licensed(), tempfile.TemporaryDirectory() as out:
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                code = prijzen_nl.main(["--out", out, "--input", FIX,
                                        "--now", "2026-12-21T12:00"])
            self.assertEqual(code, 0)
            self.assertEqual(buf.getvalue().split(), [
                "prijs/v1/NL/2026-12-21.json", "prijs/v1/NL/2026-12-22.json"])
            with open(os.path.join(out, "prijs/v1/NL/2026-12-21.json"), encoding="utf-8") as fh:
                f = json.load(fh)
            self.assertEqual(f["src"], "Testbron")
            self.assertEqual(f["lic"], "testlicentie")

    def test_url_has_the_query_of_a44(self):
        url = prijzen_nl.entsoe_url(dt.date(2026, 12, 21), 2, "tok")
        self.assertIn("documentType=A44", url)
        self.assertIn("in_Domain=10YNL----------L", url)
        self.assertIn("out_Domain=10YNL----------L", url)
        self.assertIn("periodStart=202612202300", url)
        self.assertIn("periodEnd=202612222300", url)


if __name__ == "__main__":
    unittest.main()
