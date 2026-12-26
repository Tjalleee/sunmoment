"""Tests for regelboek.py (the rule book's gate).

  python3 -I -B -m unittest discover -s app/tool -p 'regelboek_test.py'
"""
import contextlib
import copy
import datetime
import io
import json
import os
import re
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import regelboek as rb  # noqa: E402


def latest_checked():
    """The latest "checked" date in the rule book. Batch UI (P070-1): the
    tests read their "today" from the book, so a source opened later
    does not turn them red (a fixed day did)."""
    days = []
    for name in os.listdir(rb.RULES):
        if name.endswith(".json"):
            with open(os.path.join(rb.RULES, name), encoding="utf-8") as f:
                days += re.findall(r'"checked":\s*"(\d{4}-\d{2}-\d{2})"',
                                   f.read())
    return max(days)


class DayTest(unittest.TestCase):
    def test_the_day_is_the_dutch_day(self):
        # 23:30 UTC on 31 December is 1 January here: a source checked
        # today is no date in the future, and the website build then says
        # that salderen has stopped (website_build.today).
        import website_build

        class Clock(datetime.datetime):
            @classmethod
            def now(cls, tz=None):
                t = datetime.datetime(2026, 12, 31, 23, 30, tzinfo=datetime.timezone.utc)
                return t.astimezone(tz)
        real = rb.datetime.datetime
        rb.datetime.datetime = Clock
        try:
            self.assertEqual(rb.Book().today, datetime.date(2027, 1, 1))
            self.assertEqual(website_build.today(), "2027-01-01")
        finally:
            rb.datetime.datetime = real


class RegelboekTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)
        for name in rb.FILES:
            shutil.copy(os.path.join(rb.RULES, name), self.tmp)

    def edit(self, name, change):
        path = os.path.join(self.tmp, name)
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        change(data["rules"])
        with open(path, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)

    # update 3 (u3bron): the last day a source was opened (it was a fixed
    # 21 November; batch UI, P070-1: read from the book).
    def book(self, today=None):
        b = rb.Book(rules_dir=self.tmp,
                    today=datetime.date.fromisoformat(
                        today or latest_checked()))
        b.load()
        return b

    def rule(self, rules, rid):
        return next(r for r in rules if r["id"] == rid)

    def assertError(self, book, text):
        self.assertTrue(any(text in e for e in book.errors),
                        f"{text!r} not in {book.errors}")

    # --- the place lists, read once per process

    def test_the_place_lists_are_read_again_when_a_file_changes(self):
        app = os.path.join(self.tmp, "app")
        os.makedirs(os.path.join(app, "assets"))
        path = os.path.join(app, "assets", "places_world.tsv")
        with open(path, "w", encoding="utf-8") as f:
            f.write("Alpha\t1\t2\tNL\tEurope/Amsterdam\t\t\n")
        old_app, rb.APP = rb.APP, app
        self.addCleanup(setattr, rb, "APP", old_app)
        first = rb.known_towns()
        self.assertEqual(first, {("Alpha", "NL")})
        self.assertIs(rb.known_towns(), first, "read once")
        with open(path, "w", encoding="utf-8") as f:
            f.write("Alpha\t1\t2\tNL\tEurope/Amsterdam\t\t\n"
                    "Beta\t1\t2\tBE\tEurope/Brussels\t\t\n")
        os.utime(path, ns=(1, 2))
        self.assertEqual(rb.known_towns(), {("Alpha", "NL"), ("Beta", "BE")})
        self.assertEqual(rb.known_areas(), frozenset())

    # --- the real book

    def test_the_real_book_is_good_and_the_dart_file_is_current(self):
        with contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(rb.main(["--check"]), 0)

    def test_every_rule_has_source_and_dates(self):
        b = self.book()
        self.assertEqual(b.errors, [])
        n = 0
        for rules in b.kinds.values():
            for r in rules:
                n += 1
                self.assertTrue(r["source"]["name"])
                self.assertTrue(r["source"].get("url") or r["source"].get("doc"))
                self.assertIsNotNone(rb.parse_day(r["source"]["checked"]))
                self.assertIsNotNone(rb.parse_day(r["review_by"]))
        self.assertGreater(n, 130)

    def test_no_review_day_is_past_today(self):
        # On the day the book was made nothing was due.
        self.assertEqual(
            [w for w in self.book().warnings if "verstreken" in w], [])

    # --- what is refused

    def test_a_rule_without_a_source_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").pop("source"))
        self.assertError(self.book(), "gap-it: geen bron")

    def test_a_source_needs_a_link_or_a_report(self):
        def change(r):
            src = self.rule(r, "gap-it")["source"]
            src.pop("doc", None)
            src.pop("url", None)
        self.edit("savings.json", change)
        self.assertError(self.book(), "geen link")

    def test_a_report_that_does_not_exist_is_refused(self):
        if not __import__('os').path.exists(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '../docs')):
            raise __import__('unittest').SkipTest('needs internal notes that are not in the open export')
        self.edit("savings.json", lambda r: self.rule(r, "gap-it")["source"]
                  .update(doc="internal notes"))
        # A root of its own: with the folder of reports the link is looked
        # up, without it (the public source) there is nothing to look up.
        missing = "gap-it: source.doc bestaat niet"
        with tempfile.TemporaryDirectory() as root:
            day = datetime.date.fromisoformat(latest_checked())
            b = rb.Book(rules_dir=self.tmp, root=root, today=day)
            b.load()
            self.assertFalse([e for e in b.errors if missing in e])
            os.mkdir(os.path.join(root, "docs"))
            b = rb.Book(rules_dir=self.tmp, root=root, today=day)
            b.load()
            self.assertError(b, missing)

    def test_a_rule_without_dates_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").pop("review_by"))
        self.assertError(self.book(), "nakijken vóór")
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-us-fl")["source"].pop("checked"))
        self.assertError(self.book(), "source.checked")

    def test_an_amount_without_a_currency_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").pop("currency"))
        self.assertError(self.book(), "een bedrag zonder munt")

    # Group AO (round 7): the amount in the country's own currency.
    def test_an_amount_in_another_currency_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").update(
            currency="USD"))
        self.assertError(self.book(), "munt USD is niet die van IT (EUR)")

    def test_a_price_in_another_currency_is_refused(self):
        self.edit("tariffs.json", lambda r: self.rule(
            r, "th_tou")["prices"].update(currency="USD"))
        self.assertError(self.book(), "munt USD is niet die van TH (THB)")

    def test_a_cheap_period_dearer_than_peak_is_refused(self):
        def change(rs):
            for row in self.rule(rs, "th_tou")["prices"]["rows"]:
                if row["band"] == "offPeak":
                    row["price"] = 9.0
        self.edit("tariffs.json", change)
        self.assertError(self.book(), "periode offPeak kost meer dan peak")

    def test_low_above_high_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").update(low=0.5))
        self.assertError(self.book(), "low ≤ high")

    def test_an_end_before_the_start_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").update(
            valid_from="2027-01-01", valid_until="2026-12-31"))
        self.assertError(self.book(), "valid_until ligt vóór valid_from")

    def test_two_rules_for_one_place_may_not_overlap(self):
        # Saudi Arabia has two amounts, one after the other: fine.
        self.assertEqual(self.book().errors, [])
        self.edit("savings.json", lambda r: self.rule(r, "gap-sa").update(
            valid_until="2027-01-01"))
        self.assertError(self.book(), "overlapt in datum")

    # Cluster kappa (29 November 2026): towns / not_towns on a rule.
    def test_towns_must_be_places_of_the_rule_and_not_overlap(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-za-cpt").update(
            towns=["Atlantis City"]))
        self.assertError(self.book(), "onbekende plaats in towns")

    def test_a_town_outside_the_state_is_refused(self):
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-us-nv-s").update(towns=["Reno", "Miami"]))
        self.assertError(self.book(), "Miami ligt niet in US-NV")

    def test_towns_and_not_towns_together_are_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-ca-bc").update(
            towns=["Vancouver"]))
        self.assertError(self.book(), '"towns" of "not_towns"')

    def test_a_grid_area_must_be_on_the_map(self):
        def change(rules):
            w = self.rule(rules, "ch_ebl_double")["where"][0]
            w["grid_area"] = "Elektra Nirgendwo"
        self.edit("tariffs.json", change)
        self.assertError(self.book(), "heeft geen netgebied")

    def test_a_town_rule_overlaps_only_where_the_towns_meet(self):
        # BC Hydro's amount without the FortisBC towns, and the FortisBC
        # netting in them: no overlap. A BC Hydro rule for Kelowna too
        # would overlap the old scheme of the same towns.
        self.assertEqual(self.book().errors, [])
        self.edit("legacy.json", lambda r: r.append(dict(
            self.rule(r, "old-ca-bc"), id="old-ca-bc-2",
            towns=["Vancouver"], not_towns=None)))
        self.edit("legacy.json", lambda r: self.rule(r, "old-ca-bc-2").pop(
            "not_towns"))
        self.assertError(self.book(), "overlapt in datum")

    def test_an_unknown_place_is_refused(self):
        self.edit("savings.json", lambda r: self.rule(r, "gap-it").update(where="QQ"))
        self.assertError(self.book(), "onbekende landcode QQ")
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-us-fl").update(where="US-ZZ"))
        self.assertError(self.book(), "onbekende regiocode US-ZZ")

    def test_hours_that_overlap_are_refused(self):
        def change(r):
            row = self.rule(r, "es_20td")["periods"][0]["rows"][1]
            row["hours"].append(["13:00", "15:00", "peak"])
        self.edit("tariffs.json", change)
        self.assertError(self.book(), "de uren overlappen")

    def test_periods_with_a_gap_are_refused(self):
        def change(r):
            self.rule(r, "pt_bi")["periods"][1]["from"] = "2027-07-03"
        self.edit("tariffs.json", change)
        self.assertError(self.book(), "een gat tussen de periodes")

    def test_a_holiday_the_month_does_not_have_is_refused(self):
        # R4 (round 4): Dart rolls 30 February over to 2 March.
        for day in ({"fixed": [2, 30]}, {"fixed": [4, 31]},
                    {"fixed": [2, 29]}, {"weekday_before": [6, 31, 1]},
                    {"fixed": [12, 25], "from_year": 2030,
                     "until_year": 2028}):
            with self.subTest(day=day):
                self.setUp()
                self.edit("holidays.json",
                          lambda rs: self.rule(rs, "nl")["days"].append(day))
                b = self.book()
                self.assertTrue(any("holidays.json nl" in e for e in b.errors),
                                b.errors)
        self.setUp()
        self.edit("holidays.json",
                  lambda rs: self.rule(rs, "nl")["days"].append(
                      {"fixed": [12, 31]}))
        self.assertEqual(self.book().errors, [])

    def test_a_period_that_ends_before_it_starts_is_refused(self):
        # R5 (round 4): such a period holds on no day.
        def change(rs):
            p = self.rule(rs, "es_20td")["periods"][0]
            p["from"], p["until"] = "2027-05-01", "2027-04-01"
        self.edit("tariffs.json", change)
        self.assertError(self.book(), "eindigt vóór ze begint")

    def test_a_price_needs_a_currency(self):
        self.edit("tariffs.json", lambda r: self.rule(
            r, "on_tou")["prices"].pop("currency"))
        self.assertError(self.book(), "een prijs zonder munt")

    def test_a_grid_peak_needs_the_official_page(self):
        self.edit("grid_peak.json", lambda r: r[0]["source"].pop("url"))
        self.assertError(self.book(), "officiële pagina")

    def test_a_duplicate_id_is_refused(self):
        self.edit("legacy.json", lambda r: r.append(copy.deepcopy(r[0])))
        self.assertError(self.book(), "staat er twee keer")

    # --- what is listed

    def test_a_past_review_day_is_listed_not_refused(self):
        b = self.book(today="2027-06-01")
        self.assertEqual(b.errors, [])
        late = [w for w in b.warnings if "verstreken" in w]
        self.assertTrue(any("gap-nl" in w and "2027-08-01" in w for w in late),
                        late[:3])
        # A kind of scheme is listed too, without "disappears".
        fl = [w for w in self.book(today="2028-01-01").warnings
              if "everyone-nets-us-fl" in w and "verstreken" in w]
        self.assertEqual(len(fl), 1)
        self.assertNotIn("verdwijnen", fl[0])

    def test_plug_false_is_a_bool_with_a_link(self):
        # Review 16 extra: Denmark, not with a plug (Sikkerhedsstyrelsen).
        self.assertIn("plug: false", self.book().dart())
        self.edit("plug_in.json",
                  lambda rules: self.rule(rules, "plug-dk").update(plug="no"))
        self.assertError(self.book(), "plug moet")

    def test_below_is_a_bool_and_plug_in_watts_expire(self):
        # Masterplan batch 4: Austria "weniger als 800 W"; the watts are an
        # amount, so they get a shelf life like the other amounts.
        dart = self.book().dart()
        self.assertIn("'AT', 800, below: true", dart)
        self.assertIn("hideAfter: '2028-05-01'), 'AT', 800", dart)
        self.edit("plug_in.json",
                  lambda rules: self.rule(rules, "plug-at").update(below="ja"))
        self.assertError(self.book(), "below moet")

    def test_strict_fails_on_a_past_review_day(self):
        with contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()) as err:
            self.assertEqual(rb.main(["--check", "--today",
                                      latest_checked(), "--strict"]), 0)
            self.assertEqual(rb.main(["--check", "--today", "2027-06-01",
                                      "--strict"]), 1)
            self.assertEqual(rb.main(["--check", "--today", "2027-06-01"]), 0)
        self.assertIn("NAKIJKEN", err.getvalue())

    # --- the Dart tables

    def test_shelf_life_is_six_months_after_the_review_day(self):
        self.assertEqual(rb.add_months(datetime.date(2027, 2, 1), 6),
                         datetime.date(2027, 8, 1))
        self.assertEqual(rb.add_months(datetime.date(2026, 8, 31), 6),
                         datetime.date(2027, 2, 28))
        dart = self.book().dart()
        self.assertIn("RuleMeta('gap-nl'", dart)
        self.assertIn("reviewBy: '2027-02-01', hideAfter: '2027-08-01'", dart)
        # A kind of scheme never gets a shelf life.
        line = next(l for l in dart.split("\n") if "'everyone-nets-us-fl'" in l)
        self.assertNotIn("hideAfter", line)

    def test_a_dart_file_that_is_behind_fails_the_check(self):
        real = rb.OUT
        rb.OUT = os.path.join(self.tmp, "regelboek_gen.dart")
        self.addCleanup(setattr, rb, "OUT", real)
        with contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(rb.main(["--check"]), 1)
            self.assertEqual(rb.main(["--write"]), 0)
            self.assertEqual(rb.main(["--check"]), 0)

    # u1price (C42): the summary says what the rows say.
    def test_cheap_hours_must_match_the_rows_per_period(self):
        def stale(rules):
            pt = self.rule(rules, "pt_bi")
            del pt["periods"][2]["cheap_hours"]
        self.edit("tariffs.json", stale)
        self.assertError(self.book(), "cheap_hours '22:00–08:00' klopt niet")

    # A row for some months may be cheap for longer, never shorter.
    def test_month_rows_must_keep_the_summary_cheap(self):
        self.assertTrue(rb.spans_cover({"23:00–07:00"}, {"23:00–06:00"}))
        self.assertTrue(rb.spans_cover({"22:00–06:00"}, {"23:00–06:00"}))
        self.assertFalse(rb.spans_cover({"00:00–06:00"}, {"23:00–06:00"}))

        def shorter(rules):
            hu = self.rule(rules, "hu_a2")
            hu["periods"][0]["rows"][-1]["hours"] = [["00:00", "05:00", "offPeak"]]
        self.edit("tariffs.json", shorter)
        self.assertError(self.book(), "cheap_hours '23:00–06:00' klopt niet")

    def test_weekend_cheap_must_match_saturday_and_sunday(self):
        self.edit("tariffs.json",
                  lambda rules: self.rule(rules, "it_f123").update(
                      weekend_cheap=True))
        self.assertError(self.book(), "weekend_cheap moet false zijn")

    def test_cheap_spans_merge_over_midnight(self):
        row = {"days": ["all"], "else": "peak",
               "hours": [["22:00", "24:00", "offPeak"],
                         ["00:00", "08:00", "offPeak"]]}
        self.assertEqual(rb.cheap_spans(row), {"22:00–08:00"})
        self.assertEqual(rb.cheap_spans({"days": ["sun"], "else": "low"}),
                         {"00:00–24:00"})

    # Rule-book code of 29 November 2026.

    def test_everyone_nets_for_a_country_not_for_the_ten(self):
        self.assertEqual(self.book().errors, [])
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-mx").update(where="NL"))
        self.assertError(self.book(), "niet voor de tien uitgewerkte landen")

    def test_everyone_nets_and_an_amount_do_not_overlap(self):
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-mx").update(where="IT"))
        self.assertError(self.book(), "ook een bedrag voor IT")

    def test_ends_for_new_only_needs_an_end(self):
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-ge").pop("valid_until"))
        self.assertError(self.book(), "ends_for_new_only is alleen true")

    def test_a_holiday_date_and_a_friday_row(self):
        def bad_date(r):
            self.rule(r, "uy")["days"].append({"date": "2026-02-30"})
        self.edit("holidays.json", bad_date)
        self.assertError(self.book(), "ongeldige dag")
        real = rb.Book(today=datetime.date.fromisoformat(latest_checked()))
        self.assertTrue(real.load())
        self.assertIn("HolidayKind.date, 2026, 2, 16", real.dart())
        self.assertIn("fri", rb.DAYS)

    def test_new_forms_and_kinds_are_known(self):
        self.edit("capacity.json", lambda r: self.rule(
            r, "capacity-no").update(form="hourly_magic"))
        self.assertError(self.book(), "onbekende vorm")
        self.edit("legacy.json", lambda r: self.rule(
            r, "old-au-qld").update(form="nope"))
        self.assertError(self.book(), "onbekende vorm 'nope'")
        for kind in ("export_earns_nothing", "net_billing"):
            self.assertIn(kind, rb.SCHEMES)

    # Audit of 9 December 2026, error 3: gross or net, only where exporting
    # pays more, with a source, in the Dart table.
    def test_export_basis_is_checked(self):
        self.edit("schemes.json", lambda r: self.rule(
            r, "export-pays-more-hk").update(export_basis="half"))
        self.assertError(self.book(), "onbekende export_basis 'half'")
        self.edit("schemes.json", lambda r: self.rule(
            r, "export-pays-more-hk").update(export_basis="gross"))
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-mx").update(export_basis="net",
                                         export_basis_note="x"))
        self.assertError(self.book(), "export_basis alleen bij")
        self.edit("schemes.json", lambda r: self.rule(
            r, "everyone-nets-mx").pop("export_basis"))
        self.edit("legacy.json", lambda r: self.rule(
            r, "old-au-qld").pop("export_basis_note"))
        self.assertError(self.book(), "export_basis zonder bron")
        real = rb.Book(today=datetime.date.fromisoformat(latest_checked()))
        self.assertTrue(real.load())
        self.assertIn("exportBasis: ExportBasis.monthlyNet", real.dart())

    def test_plug_in_savings_are_apart(self):
        # Advies-audit 2026-12 (4c): an amount for a balcony set only.
        self.edit("savings.json", lambda r: self.rule(
            r, "gap-de-plug-in").update(plug_in="yes"))
        self.assertError(self.book(), "plug_in is alleen true")
        self.edit("savings.json", lambda r: self.rule(
            r, "gap-de-plug-in").update(plug_in=True, where="IT"))
        self.assertError(self.book(), "plug_in alleen voor de tien")
        real = rb.Book(today=datetime.date.fromisoformat(latest_checked()))
        self.assertTrue(real.load())
        dart = real.dart()
        plug = dart.index("const plugInSavingsRules")
        self.assertGreater(dart.index("'gap-de-plug-in'"), plug)
        self.assertLess(dart.index("'gap-de'"), plug)

    def test_the_rooster_has_every_country_once_and_no_ontario(self):
        plan = rb.rooster(self.book())
        codes = [c for day in plan.values() for c in day]
        self.assertEqual(len(codes), len(set(codes)))
        self.assertNotIn("ON", codes)
        self.assertFalse(set(rb.TEN) & set(codes))
        self.assertIn("CA", codes)
        self.assertIn("US", codes)
        # R6 (round 4): countries with only a tariff are checked too.
        for cc in ("CR", "KH", "MK", "MN"):
            self.assertIn(cc, codes)
        self.assertLessEqual(max(map(len, plan.values()))
                             - min(map(len, plan.values())), 1)
        out = io.StringIO()
        with contextlib.redirect_stdout(out), \
                contextlib.redirect_stderr(io.StringIO()):
            # R6: the book's own latest day (a fixed 15 December failed
            # once a source was opened later: "checked in the future").
            self.assertEqual(rb.main(["--rooster", "--today",
                                      latest_checked()]), 0)
        self.assertIn("dinsdag", out.getvalue())
        self.assertIn("<- vandaag", out.getvalue())

    def test_strings_are_escaped_for_dart(self):
        self.assertEqual(rb.q("Elektrum's $5"), "'Elektrum\\'s \\$5'")


if __name__ == "__main__":
    unittest.main()
