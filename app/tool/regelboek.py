"""The rule book: checks app/regels/*.json and writes the Dart tables.

The rules of each country and state (savings ranges, kinds of scheme, old
schemes, fixed cheap hours, holidays, capacity rules, the evening peak,
plug-in limits, and the facts "Regels in jouw land" explains) are data:
one JSON file per kind of rule in app/regels/.
This tool is the gate (internal notes §4, spoor 1):

  python3 -I app/tool/regelboek.py --check   # checks; exit 1 on an error or
                                             # when the Dart file is behind
  python3 -I app/tool/regelboek.py --write   # checks, then rewrites
                                             # app/lib/data/regelboek_gen.dart
  python3 -I app/tool/regelboek.py --list    # the review calendar: every
                                             # rule by its review day
  python3 -I app/tool/regelboek.py --rooster # the countries of the daily
                                             # rule check, per weekday
  python3 -I app/tool/regelboek.py --check --strict
                                             # a review day in the past is
                                             # an error too

What is refused (an error):
  - a rule without an id, a source name, a link or research report, the day
    the source was opened, or a review day;
  - an amount without a currency, a low end above the high end;
  - an end day before the start day; two rules of one kind for one place
    whose days overlap;
  - a place code that is no country ("IT"), state ("US-CA") or region
    ("BE-VLG") the app knows;
  - hours that overlap, a period the tariff does not list, a holiday set
    that does not exist (a set is any rule of holidays.json: fixed days,
    days from Easter, weekdays of a month, or single dates of one year);
  - a summary that says other hours than the rows: "cheap_hours" (of the
    rule, or of a period that has its own) against the cheap hours of
    every weekday row of that period, and "weekend_cheap" against the
    Saturday and Sunday rows (u1price, C42).

What is listed (a warning, never an error without --strict):
  - a review day in the past: the rule must be looked at again. Six months
    after that day the app stops showing its amount or hours by itself
    (product decision of 13 November 2026);
  - a rule that cites only the research report, not the page itself.

Standard library only, so it runs with python3 -I.
"""
import argparse
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
ROOT = os.path.dirname(APP)
RULES = os.path.join(APP, "regels")
OUT = os.path.join(APP, "lib", "data", "regelboek_gen.dart")

# Months after the review day that an amount or hour is still shown.
SHELF_MONTHS = 6

FILES = [
    "savings.json", "schemes.json", "legacy.json", "tariffs.json",
    "holidays.json", "capacity.json", "grid_peak.json", "plug_in.json",
    "questions.json", "facts.json",
]
# Kinds whose rules carry an amount or hours: they expire.
EXPIRES = {"savings", "tariffs", "grid_peak", "plug_in"}

BANDS = ["low", "offPeak", "mid", "peak"]
SCHEMES = {
    "national_netting": "nationalNetting",
    "everyone_nets": "everyoneNets",
    "export_pays_more": "exportPaysMore",
    "monthly_blocks": "monthlyBlocks",
    # Research of 29 November 2026.
    "export_earns_nothing": "exportEarnsNothing",
    "net_billing": "netBilling",
    # Cluster kappa (29 November 2026): netting per time block (Kerala).
    "zone_netting": "zoneNetting",
    # Persona audit F10 (6 December 2026): the buyback rate is in the own
    # contract (Texas); the app asks for it, no amount.
    "buyback_own": "buybackOwn",
}
# Research of 29 November 2026: what an old scheme does with exports.
LEGACY_FORMS = {"netting": "netting", "feed_in_above_price": "feedInAbovePrice"}
# Audit of 9 December 2026, error 3: how a feed-in above the price is paid
# (internal notes §1): on all generation, on what
# is left over, or on the month's surplus. Only on export_pays_more and on
# an old scheme of the form feed_in_above_price; left out where unknown.
EXPORT_BASIS = {"gross": "gross", "net": "net", "monthly_net": "monthlyNet"}
FORMS = {"measured_peak": "measuredPeak", "reference_power": "referencePower",
         # Research of 29 November 2026: Norway (per grid company) and
         # Slovenia (agreed power per time block).
         "demand_steps": "demandSteps",
         "agreed_power_blocks": "agreedPowerBlocks",
         # Cluster kappa (29 November 2026): each day's highest
         # quarter-hour, summed over the bill (Southern Nevada, 2027).
         "daily_peaks": "dailyPeaks",
         # Spain (Circular 3/2020, art. 9.4): above the contracted power
         # the meter cuts the supply.
         "power_cut": "powerCut"}
# "fri": research of 29 November 2026, a weekend on Friday and Saturday
# (Israel): a row with "fri" and "sat" before the one with "sun" and
# "weekday".
DAYS = {"all", "holiday", "weekend", "weekday", "fri", "sat", "sun"}
REGIONS = {"flanders", "wallonia", "brussels", "greatBritain", "northernIreland"}
# Regions of the ten countries (the app's own codes).
# u1price (C20): Northern Ireland ("GB-NIR"), whose plug-in rule is not
# Great Britain's.
OWN_REGIONS = {"BE-VLG", "BE-WAL", "BE-BRU", "GB-NIR", "AT-2", "AT-5", "AT-KWT"}
# The ten worked-out countries (and Liechtenstein, Luxembourg): their
# rules are asked through Country in the app, never as a world place.
OWN_COUNTRIES = {"NL", "BE", "DE", "AT", "CH", "LI", "LU", "GB", "FR", "DK"}
# The periods ranked cheap (core/tariff.dart tariffQuarters).
CHEAP_BANDS = {"low", "offPeak"}
REMARKS = {"freeCap24"}
# Kernflow B8 (§5): what a country question asks, and after what.
ASKS = {"tariff": "tariff", "dear_hours": "dearHours"}
AFTER = {"netting_different": "nettingDifferent"}
# V6: the facts "Regels in jouw land" explains (facts.json), each a
# sentence of its own in lib/l10n.
FACTS = {
    "netting_ends": "nettingEnds",
    "feed_in_minimum": "feedInMinimum",
    "feed_in_costs": "feedInCosts",
    "battery_tax": "batteryTax",
    "time_varying_offer": "timeVaryingOffer",
    "surplus_capped": "surplusCapped",
    "negative_price_no_payment": "negativePriceNoPayment",
    # Rule book gaps of 5 December 2026 (EEG § 9, § 14a EnWG, CPUC NBT).
    "export_cap": "exportCap",
    "export_cap_half": "exportCapHalf",
    "time_variable_grid_fee": "timeVariableGridFee",
    "export_credit_locked": "exportCreditLocked",
    # More countries (25 December 2026).
    "complaint_help": "complaintHelp",
    "battery_rebate_shrinks": "batteryRebateShrinks",
    "feed_in_tax_free": "feedInTaxFree",
    "feed_in_credit_gone": "feedInCreditGone",
    "feed_in_ten_years": "feedInTenYears",
    "old_scheme_ten_years": "oldSchemeTenYears",
    "panel_subsidy": "panelSubsidy",
    "no_vat": "noVat",
    "peak_export_rebate": "peakExportRebate",
    "hourly_feed_in_choice": "hourlyFeedInChoice",
    "panel_tax_deduction": "panelTaxDeduction",
    "share_surplus": "shareSurplus",
    "credits_expire": "creditsExpire",
    "credits_other_home": "creditsOtherHome",
    "offset_same_month": "offsetSameMonth",
    "register_panels": "registerPanels",
    "feed_in_needs_contract": "feedInNeedsContract",
    "sell_up_to_half": "sellUpToHalf",
    "tax_credit_left": "taxCreditLeft",
    "old_scheme_date": "oldSchemeDate",
    "register_after": "registerAfter",
    "register_before": "registerBefore",
    "no_vat_home": "noVatHome",
    "small_solar_tax_free": "smallSolarTaxFree",
    "feed_in_twenty_years": "feedInTwentyYears",
    "feed_in_market_hour": "feedInMarketHour",
    "remote_turn_down": "remoteTurnDown",
    "power_cut_socket": "powerCutSocket",
    "panel_support": "panelSupport",
}
# The facts whose sentence fills in a name (of a body, register or scheme).
NAMED_FACTS = {"complaint_help", "register_after", "register_before",
               "panel_support"}
# A fact that ends on one day for everyone: useless without that day.
DATED_FACTS = {"old_scheme_date"}


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def parse_day(text):
    if not isinstance(text, str) or not re.fullmatch(r"\d{4}-\d{2}-\d{2}", text):
        return None
    try:
        return datetime.date.fromisoformat(text)
    except ValueError:
        return None


def add_months(day, months):
    y, m = divmod(day.month - 1 + months, 12)
    year, month = day.year + y, m + 1
    for d in (day.day, 30, 29, 28):
        try:
            return datetime.date(year, month, d)
        except ValueError:
            continue
    raise ValueError(day)


def known_places():
    """Country codes and state codes the app's tables know."""
    countries = set(re.findall(r"'([A-Z]{2})'", read(
        os.path.join(APP, "lib", "data", "world_currencies.dart"))))
    regions = set(re.findall(r"'([A-Z]{2}-[A-Z0-9]{1,3})'", read(
        os.path.join(APP, "lib", "data", "world_regions.dart"))))
    # Location facts (5 December 2026): the states of a village's area
    # (data/world_areas.dart: Labuan MY-15, Ajman AE-AJ have no town).
    path = os.path.join(APP, "lib", "data", "world_areas.dart")
    if os.path.exists(path):
        regions |= set(re.findall(r": '([A-Z]{2}-[A-Z0-9]{1,3})'", read(path)))
    return countries, regions | OWN_REGIONS


def country_currencies():
    """Group AO (round 7): the currency (ISO 4217) per country code, as the
    app shows its amounts (lib/data/world_currencies.dart, CLDR)."""
    text = read(os.path.join(APP, "lib", "data", "world_currencies.dart"))
    text = text.split("const currencyDigits")[0]
    return dict(re.findall(r"'([A-Z]{2})': '([A-Z]{3})'", text))


# The place lists read once per process: each Book.load needs them (twice
# for the towns), and reading the three files (some 1 million lines) took
# most of a check's time. Keyed on the files' size and change time, so a
# list written in between is read again.
_ASSET_CACHE = {}


def _from_assets(kind, names, build):
    paths = [os.path.join(APP, "assets", n) for n in names]
    key = (kind, tuple(
        (p, st.st_size, st.st_mtime_ns) if (st := _stat(p)) else (p, None)
        for p in paths))
    if key not in _ASSET_CACHE:
        _ASSET_CACHE[key] = frozenset(
            build([p for p in paths if os.path.exists(p)]))
    return _ASSET_CACHE[key]


def _stat(path):
    try:
        return os.stat(path)
    except OSError:
        return None


def known_areas():
    """Location facts (5 December 2026): (area, country code) of the
    villages (assets/places_world_villages.tsv, GeoNames admin-1 name),
    for "areas" and "not_areas" of a tariff."""
    def build(paths):
        out = set()
        for path in paths:
            for line in read(path).splitlines():
                cols = line.split("\t")
                if len(cols) >= 7 and cols[6]:
                    out.add((cols[6], cols[3]))
        return out
    return _from_assets("areas", ("places_world_villages.tsv",), build)


def known_towns():
    """u2price (low, dim 9): (town, country code) of the app's place lists
    (assets/places_world.tsv, places_villages.tsv and, cluster kappa,
    places_world_villages.tsv: "Henderson, NV"), for "towns" and
    "not_towns" of a tariff or another rule."""
    def build(paths):
        out = set()
        for path in paths:
            for line in read(path).splitlines():
                cols = line.split("\t", 4)
                if len(cols) >= 4:
                    out.add((cols[0], cols[3]))
        return out
    return _from_assets("towns", ("places_world.tsv", "places_villages.tsv",
                                  "places_world_villages.tsv"), build)


def town_regions():
    """Cluster kappa (29 November 2026): the region code of each town of
    data/world_regions.dart ("Kelowna" -> "CA-BC"), as worldRegionOf in
    the app; a world village carries its state ("Henderson, NV")."""
    out = {}
    text = read(os.path.join(APP, "lib", "data", "world_regions.dart"))
    for m in re.finditer(r"'([A-Z]{2}-[A-Z0-9]{1,3})': \[(.*?)\]", text, re.S):
        for name in re.findall(r"'((?:[^'\\]|\\.)*)'", m.group(2)):
            out[(name.replace("\\'", "'"), m.group(1)[:2])] = m.group(1)
    return out


def town_scope(r):
    """Cluster kappa: the towns a rule holds in, as (positive, names):
    (True, towns) for "towns", (False, not_towns) for every town but
    those."""
    if r.get("towns"):
        return True, set(r["towns"])
    return False, set(r.get("not_towns") or [])


def scopes_meet(a, b):
    """Whether two town scopes ([town_scope]) share a town."""
    (pa, na), (pb, nb) = a, b
    if pa and pb:
        return bool(na & nb)
    if pa:
        return bool(na - nb)
    if pb:
        return bool(nb - na)
    return True


# u2price (low, dim 9): the keys a tariff's "where" may have.
WHERE_KEYS = {"cc", "adm", "region", "towns", "not_towns", "auto",
              # Location facts (5 December 2026).
              "areas", "not_areas", "not_adm",
              # Only where this company runs the grid.
              "grid_area"}


def grid_companies(cc, root=ROOT):
    """The companies with a map of their grid (tool/grid_areas_gen.py)."""
    path = os.path.join(root, "app", "lib", "data", "grid_areas_gen.dart")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    table = text.split(f"const kGridCompanies{cc.capitalize()} =", 1)[1]
    return set(re.findall(r"^  \('(.*)', '.*'\),$", table.split("\n];", 1)[0],
                          re.M))


def minutes(text):
    m = re.fullmatch(r"(\d{2}):(\d{2})", text) if isinstance(text, str) else None
    if not m:
        return None
    v = int(m.group(1)) * 60 + int(m.group(2))
    return v if 0 <= v <= 1440 and int(m.group(2)) < 60 else None


class Book:
    def __init__(self, rules_dir=RULES, root=ROOT, today=None):
        self.dir = rules_dir
        self.root = root
        # The rule check's day: after midnight in the Netherlands a source
        # checked "today" is no date in the future for a UTC runner.
        self.today = today or amsterdam_today()
        self.errors = []
        self.warnings = []
        self.kinds = {}
        self.ids = set()
        self.countries, self.regions = known_places()
        self._towns = None
        self._currencies = None
        self._town_regions = None

    def err(self, where, text):
        self.errors.append(f"{where}: {text}")

    def load(self):
        for name in FILES:
            path = os.path.join(self.dir, name)
            if not os.path.exists(path):
                self.err(name, "het bestand ontbreekt")
                continue
            try:
                data = json.loads(read(path))
            except ValueError as e:
                self.err(name, f"geen geldige JSON ({e})")
                continue
            kind = data.get("kind")
            if kind != name[:-5]:
                self.err(name, f'"kind" moet "{name[:-5]}" zijn')
                continue
            rules = data.get("rules")
            if not isinstance(rules, list):
                self.err(name, '"rules" ontbreekt')
                continue
            self.kinds[kind] = rules
            for r in rules:
                self.check_meta(name, kind, r)
        check = {
            "savings": self.check_savings, "schemes": self.check_schemes,
            "legacy": self.check_legacy, "tariffs": self.check_tariffs,
            "holidays": self.check_holidays, "capacity": self.check_capacity,
            "grid_peak": self.check_grid_peak, "plug_in": self.check_plug_in,
            "questions": self.check_questions, "facts": self.check_facts,
        }
        for kind, rules in self.kinds.items():
            check[kind](rules)
        return not self.errors

    # --- what every rule has

    def check_meta(self, name, kind, r):
        rid = r.get("id")
        tag = f"{name} {rid or '(zonder id)'}"
        if not isinstance(rid, str) or not re.fullmatch(r"[a-z0-9_-]+", rid or ""):
            self.err(tag, "geen (geldig) id")
        elif (kind, rid) in self.ids:
            self.err(tag, "dit id staat er twee keer")
        self.ids.add((kind, rid))
        src = r.get("source")
        if not isinstance(src, dict) or not src.get("name"):
            self.err(tag, "geen bron (source.name)")
            src = {}
        url, doc = src.get("url"), src.get("doc")
        if not url and not doc:
            self.err(tag, "de bron heeft geen link (source.url) en geen "
                          "onderzoeksverslag (source.doc)")
        if url and not re.fullmatch(r"https://[^\s]+", url):
            self.err(tag, "source.url moet met https:// beginnen")
        # The public source has no research reports: nothing to look up there.
        if (doc and os.path.isdir(os.path.join(self.root, "docs"))
                and not os.path.exists(os.path.join(self.root, doc))):
            self.err(tag, f"source.doc bestaat niet: {doc}")
        # "official": true marks a page of a government body, regulator or
        # law; only those reach the website's country block (D4).
        if "official" in src and (src["official"] is not True or not url):
            self.err(tag, "source.official is alleen true, met een link (source.url)")
        checked = parse_day(src.get("checked"))
        if checked is None:
            self.err(tag, "geen datum waarop de bron is geopend "
                          "(source.checked, JJJJ-MM-DD)")
        elif checked > self.today:
            self.err(tag, "source.checked ligt in de toekomst")
        review = parse_day(r.get("review_by"))
        if review is None:
            self.err(tag, 'geen "nakijken vóór" (review_by, JJJJ-MM-DD)')
        elif checked and review <= checked:
            self.err(tag, "review_by ligt niet na source.checked")
        start, end = r.get("valid_from"), r.get("valid_until")
        for key, v in (("valid_from", start), ("valid_until", end)):
            if v is not None and parse_day(v) is None:
                self.err(tag, f"{key} is geen datum (JJJJ-MM-DD)")
        if parse_day(start) and parse_day(end) and parse_day(end) < parse_day(start):
            self.err(tag, "valid_until ligt vóór valid_from")
        if review is not None:
            if review < self.today:
                hide = add_months(review, SHELF_MONTHS)
                tail = (f"; het bedrag of de uren verdwijnen na {hide}"
                        if kind in EXPIRES else "")
                self.warnings.append(
                    f"{tag}: nakijken vóór {review} is verstreken{tail}")
        if url is None and doc:
            self.warnings.append(
                f"{tag}: alleen het onderzoeksverslag als bron, geen link "
                f"naar de pagina zelf ({doc})")

    def check_where(self, tag, where):
        if not isinstance(where, str):
            self.err(tag, '"where" ontbreekt')
        elif re.fullmatch(r"[A-Z]{2}", where):
            if where not in self.countries:
                self.err(tag, f"onbekende landcode {where}")
        elif where not in self.regions:
            self.err(tag, f"onbekende regiocode {where}")

    def check_currency(self, tag, cc, currency):
        """Group AO (round 7): an amount in the currency the app shows for
        that country (world_currencies.dart). The app writes the rule's
        number with the country's money: 0.10 USD in Kenya would read as
        0.10 shilling."""
        if self._currencies is None:
            self._currencies = country_currencies()
        want = self._currencies.get(cc)
        if want and currency != want:
            self.err(tag, f"munt {currency} is niet die van {cc} ({want})")

    def check_towns(self, tag, r):
        """Cluster kappa (29 November 2026): "towns" or "not_towns" on a
        rule (as on a tariff's "where"): names of the app's place lists in
        the rule's country, and in its state where "where" is a state."""
        if "towns" in r and "not_towns" in r:
            self.err(tag, '"towns" of "not_towns", niet allebei')
        where = r.get("where") or ""
        self.check_not_adm(tag, where, r)
        for key in ("towns", "not_towns"):
            if key not in r:
                continue
            names = r[key]
            if not isinstance(names, list) or not names or not all(
                    isinstance(t, str) and t for t in names):
                self.err(tag, f'"{key}" moet een lijst plaatsnamen zijn')
                continue
            if self._towns is None:
                self._towns = known_towns()
                self._town_regions = town_regions()
            cc = where[:2]
            for t in names:
                if self._towns and (t, cc) not in self._towns:
                    self.err(tag, f"onbekende plaats in {key}: {t} ({cc})")
                    continue
                if len(where) > 2:
                    m = re.search(r", ([A-Z]{2,3})$", t)
                    region = (f"{cc}-{m.group(1)}" if m
                              else self._town_regions.get((t, cc)))
                    if region != where:
                        self.err(tag, f"{t} ligt niet in {where} "
                                      f"(world_regions.dart: {region})")

    def check_not_adm(self, tag, cc, r):
        """Location facts (5 December 2026): "not_adm", the states of a
        country where a rule or tariff does not hold ("MY-12")."""
        if "not_adm" not in r:
            return
        codes = r["not_adm"]
        if not isinstance(codes, list) or not codes or not all(
                isinstance(c, str) for c in codes):
            self.err(tag, '"not_adm" moet een lijst regiocodes zijn')
            return
        if not re.fullmatch(r"[A-Z]{2}", cc or ""):
            self.err(tag, '"not_adm" alleen bij een land')
            return
        for c in codes:
            if not c.startswith(cc + "-"):
                self.err(tag, f"not_adm {c} hoort niet bij {cc}")
            else:
                self.check_where(tag, c)

    def check_overlap(self, name, rules, key=lambda r: r.get("where")):
        seen = {}
        for r in rules:
            a = r.get("valid_from") or "0000-00-00"
            b = r.get("valid_until") or "9999-99-99"
            scope = town_scope(r)
            for (a2, b2, other, scope2) in seen.get(key(r), []):
                if a <= b2 and a2 <= b and scopes_meet(scope, scope2):
                    self.err(f"{name} {r.get('id')}",
                             f"overlapt in datum met {other}")
            seen.setdefault(key(r), []).append((a, b, r.get("id"), scope))

    # --- per kind

    def check_savings(self, rules):
        for r in rules:
            tag = f"savings.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            self.check_towns(tag, r)
            low, high = r.get("low"), r.get("high")
            num = lambda v: isinstance(v, (int, float)) and not isinstance(v, bool)
            if not num(low) or not num(high) or low <= 0 or high < low:
                self.err(tag, "low en high moeten bedragen zijn, low ≤ high")
            if not re.fullmatch(r"[A-Z]{3}", r.get("currency") or ""):
                self.err(tag, "een bedrag zonder munt (currency, ISO 4217)")
            else:
                self.check_currency(tag, (r.get("where") or "")[:2],
                                    r["currency"])
            # The amount already allows for the country's own netting: the
            # app then never asks "Ik saldeer" there (Romania).
            if "netting_counted" in r and r["netting_counted"] is not True:
                self.err(tag, "netting_counted is alleen true")
            # Advies-audit 2026-12 (4c): an amount for a plug-in (balcony)
            # set only, beside the country's own (Germany: no EEG payment
            # for a Steckersolargerät). Only for the ten countries.
            if "plug_in" in r:
                if r["plug_in"] is not True:
                    self.err(tag, "plug_in is alleen true")
                elif (r.get("where") or "")[:2] not in OWN_COUNTRIES:
                    self.err(tag, "plug_in alleen voor de tien uitgewerkte landen")
        self.check_overlap("savings.json", rules,
                           key=lambda r: (r.get("where"), bool(r.get("plug_in"))))

    def check_schemes(self, rules):
        for r in rules:
            tag = f"schemes.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            self.check_towns(tag, r)
            if r.get("scheme") not in SCHEMES:
                self.err(tag, f"onbekende soort regeling {r.get('scheme')!r}")
            self.check_export_basis(tag, r, r.get("scheme") == "export_pays_more")
            if r.get("scheme") == "national_netting" and not r.get("valid_until"):
                self.err(tag, "national_netting vraagt een einddatum (valid_until)")
            # Research of 29 November 2026: the end closes the scheme for
            # new households only (Georgia, Serbia).
            if "ends_for_new_only" in r and (
                    r["ends_for_new_only"] is not True or not r.get("valid_until")):
                self.err(tag, "ends_for_new_only is alleen true, met een "
                              "einddatum (valid_until)")
            # Everyone nets in a whole country: never one of the ten (their
            # netting is Country.nettingEnds), and no amount there at the
            # same time (the app would show neither).
            where = r.get("where") or ""
            if r.get("scheme") == "everyone_nets" and len(where) == 2:
                if where in OWN_COUNTRIES:
                    self.err(tag, "everyone_nets voor een heel land kan niet "
                                  "voor de tien uitgewerkte landen")
                for g in self.kinds.get("savings", []):
                    if (g.get("where") == where and overlaps(r, g)
                            and scopes_meet(town_scope(r), town_scope(g))):
                        self.err(tag, f"ook een bedrag voor {where} "
                                      f"({g.get('id')}) in dezelfde tijd")
        self.check_overlap("schemes.json", rules,
                           key=lambda r: (r.get("where"), r.get("scheme")))

    def check_legacy(self, rules):
        for r in rules:
            tag = f"legacy.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            self.check_towns(tag, r)
            if not r.get("name"):
                self.err(tag, "geen naam van de oude regeling (name)")
            if r.get("form", "netting") not in LEGACY_FORMS:
                self.err(tag, f"onbekende vorm {r.get('form')!r}")
            self.check_export_basis(tag, r,
                                    r.get("form") == "feed_in_above_price")
        self.check_overlap("legacy.json", rules)

    def check_export_basis(self, tag, r, allowed):
        if "export_basis" not in r:
            return
        if not allowed:
            self.err(tag, "export_basis alleen bij export_pays_more of "
                          "feed_in_above_price")
        elif r["export_basis"] not in EXPORT_BASIS:
            self.err(tag, f"onbekende export_basis {r['export_basis']!r}")
        elif not r.get("export_basis_note"):
            self.err(tag, "export_basis zonder bron (export_basis_note)")

    def check_capacity(self, rules):
        for r in rules:
            tag = f"capacity.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            self.check_towns(tag, r)
            if r.get("form") not in FORMS:
                self.err(tag, f"onbekende vorm {r.get('form')!r}")
            if not isinstance(r.get("advice"), bool):
                self.err(tag, '"advice" moet true of false zijn')
        self.check_overlap("capacity.json", rules)

    def check_grid_peak(self, rules):
        for r in rules:
            tag = f"grid_peak.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            a, b = r.get("from_hour"), r.get("to_hour")
            if not (isinstance(a, int) and isinstance(b, int) and 0 <= a < b <= 24):
                self.err(tag, "from_hour en to_hour moeten uren zijn, van < tot")
            if not (r.get("source") or {}).get("url"):
                self.err(tag, "een oproep vraagt de officiële pagina (source.url)")
        self.check_overlap("grid_peak.json", rules)

    def check_plug_in(self, rules):
        for r in rules:
            tag = f"plug_in.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            w = r.get("watts")
            if not isinstance(w, int) or isinstance(w, bool) or not 100 <= w <= 5000:
                self.err(tag, "watts moet een geheel getal zijn (100–5000)")
            # Review 16 extra: "plug": false = not with a plug in a socket,
            # only fixed by an installer (Denmark, Sikkerhedsstyrelsen).
            if "plug" in r and not isinstance(r["plug"], bool):
                self.err(tag, "plug moet true of false zijn")
            # Masterplan batch 4: "below": true = less than [watts], not up
            # to it (Austria: "weniger als 800 W", E-Control).
            if "below" in r and not isinstance(r["below"], bool):
                self.err(tag, "below moet true of false zijn")
            # Fixer 58 (review 146): "register": true = below [watts] no
            # registration is needed, from [watts] the set must be
            # registered (Flanders), not forbidden.
            if "register" in r and not isinstance(r["register"], bool):
                self.err(tag, "register moet true of false zijn")
            if r.get("plug") is False and not (r.get("source") or {}).get("url"):
                self.err(tag, "\"plug\": false vraagt de officiële pagina (source.url)")
        self.check_overlap("plug_in.json", rules)

    def check_questions(self, rules):
        tariff_ids = {r.get("id") for r in self.kinds.get("tariffs", [])}
        for r in rules:
            tag = f"questions.json {r.get('id')}"
            if r.get("scheme") is not None:
                if r.get("where") is not None:
                    self.err(tag, '"where" of "scheme", niet allebei')
                if r.get("scheme") not in SCHEMES:
                    self.err(tag, f"onbekende soort regeling {r.get('scheme')!r}")
            else:
                self.check_where(tag, r.get("where"))
            ask = r.get("ask")
            if ask not in ASKS:
                self.err(tag, f"onbekende vraag {ask!r}")
            tariffs = r.get("tariffs") or []
            if ask == "tariff":
                if not tariffs:
                    self.err(tag, "een tariefvraag noemt een tarief (tariffs)")
                for tid in tariffs:
                    if tid not in tariff_ids:
                        self.err(tag, f"onbekend tarief {tid!r}")
            elif tariffs:
                self.err(tag, "alleen een tariefvraag noemt tarieven")
            if r.get("after") is not None and r.get("after") not in AFTER:
                self.err(tag, f"onbekend moment {r.get('after')!r}")
            d = r.get("day")
            if not isinstance(d, int) or isinstance(d, bool) or not 0 <= d <= 60:
                self.err(tag, "day moet een dag van gebruik zijn (0–60)")

    def check_facts(self, rules):
        for r in rules:
            tag = f"facts.json {r.get('id')}"
            self.check_where(tag, r.get("where"))
            if r.get("fact") not in FACTS:
                self.err(tag, f"onbekend feit {r.get('fact')!r}")
            # A fact is a sentence about the law: always its page.
            if not (r.get("source") or {}).get("url"):
                self.err(tag, "een feit vraagt de officiële pagina (source.url)")
            # Some facts fill in a word of their sentence; no other has one.
            if (r.get("fact") in NAMED_FACTS) != bool(r.get("name")):
                self.err(tag, "name hoort bij " + ", ".join(sorted(NAMED_FACTS))
                         + ", en alleen daar")
            if r.get("fact") in DATED_FACTS and not r.get("valid_until"):
                self.err(tag, f"{r['fact']} vraagt valid_until")
            months = r.get("months")
            if (r.get("fact") == "credits_expire") != (
                    type(months) is int and months > 0):
                self.err(tag, "months hoort bij credits_expire, en alleen daar")
        self.check_overlap("facts.json", rules,
                           key=lambda r: (r.get("where"), r.get("fact")))

    def check_holidays(self, rules):
        for r in rules:
            tag = f"holidays.json {r.get('id')}"
            days = r.get("days")
            if not isinstance(days, list) or not days:
                self.err(tag, "geen dagen")
                continue
            for d in days:
                kinds = [k for k in ("fixed", "easter", "nth_weekday",
                                     "weekday_before", "date") if k in d]
                if len(kinds) != 1:
                    self.err(tag, f"een dag heeft precies één soort nodig: {d}")
                    continue
                v = d[kinds[0]]
                ok = {
                    "fixed": lambda v: isinstance(v, list) and len(v) == 2
                    and 1 <= v[0] <= 12 and 1 <= v[1] <= 31,
                    "easter": lambda v: isinstance(v, int) and -60 <= v <= 60,
                    "nth_weekday": lambda v: isinstance(v, list) and len(v) == 3
                    and 1 <= v[0] <= 12 and 1 <= v[1] <= 7 and v[2] in (-1, 1, 2, 3, 4),
                    "weekday_before": lambda v: isinstance(v, list) and len(v) == 3
                    and 1 <= v[0] <= 12 and 1 <= v[1] <= 31 and 1 <= v[2] <= 7,
                    # Research of 29 November 2026: one day of one year,
                    # from the official list of that year.
                    "date": lambda v: parse_day(v) is not None,
                }[kinds[0]](v)
                if not ok:
                    self.err(tag, f"ongeldige dag: {d}")
                # R4 (round 4): a day the month does not have (30 February,
                # 31 April) became another day in Dart (DateTime rolls
                # over: 2 March); 29 February would be 1 March in three
                # years of four.
                elif kinds[0] in ("fixed", "weekday_before") and v[1] > (
                        29 if v[0] == 2 else 30 if v[0] in (4, 6, 9, 11)
                        else 31) - (kinds[0] == "fixed" and v[0] == 2):
                    self.err(tag, f"die dag heeft de maand niet: {d}")
                if isinstance(d.get("from_year"), int) and isinstance(
                        d.get("until_year"), int) and d["from_year"] > d["until_year"]:
                    self.err(tag, f"from_year ligt na until_year: {d}")
                for key in ("from_year", "until_year"):
                    if key in d and not isinstance(d[key], int):
                        self.err(tag, f"{key} moet een jaar zijn: {d}")
                if "date" in d and ("from_year" in d or "until_year" in d):
                    self.err(tag, f"een datum heeft geen from_year/until_year: {d}")
            if not re.fullmatch(r"[a-z][a-z0-9_]*", r.get("id") or ""):
                self.err(tag, "het id van een set is kleine letters, cijfers en _")

    def check_tariffs(self, rules):
        holiday_ids = {h.get("id") for h in self.kinds.get("holidays", [])}
        towns = known_towns()
        areas = known_areas()
        for r in rules:
            tag = f"tariffs.json {r.get('id')}"
            for key in ("name", "label", "cheap_hours"):
                if not r.get(key):
                    self.err(tag, f'"{key}" ontbreekt')
            bands = r.get("bands") or []
            if not bands or any(b not in BANDS for b in bands):
                self.err(tag, f"onbekende periodes: {bands}")
            if r.get("holidays") is not None and r["holidays"] not in holiday_ids:
                self.err(tag, f"feestdagen {r['holidays']!r} bestaan niet")
            names_holiday = any(
                "holiday" in (row.get("days") or [])
                for p in r.get("periods") or [] for row in p.get("rows") or [])
            if bool(r.get("holidays")) != names_holiday:
                self.err(tag, "\"holidays\" en een rij met \"holiday\" horen "
                              "bij elkaar")
            # A grid fee the user picks next to a fixed price (§ 14a EnWG,
            # Modul 3): never one of the contracts, so not "listed".
            if r.get("grid_fee") and r.get("listed") is not False:
                self.err(tag, '"grid_fee" vraagt "listed": false')
            if r.get("remark") is not None and r["remark"] not in REMARKS:
                self.err(tag, f"onbekende opmerking {r['remark']!r}")
            where = r.get("where")
            if not isinstance(where, list) or (not where and r.get("listed", True)):
                self.err(tag, '"where" ontbreekt')
            for w in where or []:
                extra = set(w) - WHERE_KEYS
                if extra:
                    self.err(tag, f"onbekende sleutels in where: {sorted(extra)}")
                if "auto" in w and not isinstance(w["auto"], bool):
                    self.err(tag, "auto moet true of false zijn")
                for key in ("towns", "not_towns"):
                    for t in w.get(key) or []:
                        if towns and (t, w.get("cc")) not in towns:
                            self.err(tag, f"{key}: {t!r} staat niet in de "
                                          f"plaatsen van {w.get('cc')}")
                for key in ("areas", "not_areas"):
                    if key not in w:
                        continue
                    if not isinstance(w[key], list) or not w[key]:
                        self.err(tag, f'"{key}" moet een lijst gebieden zijn')
                        continue
                    for t in w[key]:
                        if areas and (t, w.get("cc")) not in areas:
                            self.err(tag, f"{key}: {t!r} is geen gebied van "
                                          f"de dorpen van {w.get('cc')}")
                self.check_not_adm(tag, w.get("cc"), w)
                if "grid_area" in w and (
                        w.get("cc") not in ("DE", "CH")
                        or w["grid_area"] not in grid_companies(w["cc"])):
                    self.err(tag, f"grid_area: {w['grid_area']!r} heeft geen "
                                  "netgebied (tool/grid_areas_gen.py)")
                code = w.get("adm") or w.get("cc")
                self.check_where(tag, code)
                if w.get("adm") and not w["adm"].startswith((w.get("cc") or "") + "-"):
                    self.err(tag, f"adm {w['adm']} hoort niet bij {w.get('cc')}")
                if w.get("region") is not None and w["region"] not in REGIONS:
                    self.err(tag, f"onbekende regio {w['region']!r}")
            periods = r.get("periods") or []
            if not periods:
                self.err(tag, "geen uren (periods)")
            spans = []
            for p in periods:
                a = p.get("from") or "0000-00-00"
                b = p.get("until") or "9999-99-99"
                for key in ("from", "until"):
                    if p.get(key) is not None and parse_day(p[key]) is None:
                        self.err(tag, f"{key} is geen datum")
                # R5 (round 4): a period that ends before it starts holds on
                # no day: the app would count every hour as the dear one.
                if p.get("from") and p.get("until") and a > b:
                    self.err(tag, f"een periode eindigt vóór ze begint ({a}, {b})")
                if any(a <= b2 and a2 <= b for a2, b2 in spans):
                    self.err(tag, "de periodes overlappen in datum")
                spans.append((a, b))
                rows = p.get("rows") or []
                if not rows:
                    self.err(tag, "een periode zonder rijen")
                for row in rows:
                    self.check_row(tag, row, bands)
                if not self.errors:
                    self.check_summary(tag, r, p)
            if len(spans) > 1:
                spans.sort()
                for (a, b), (a2, b2) in zip(spans, spans[1:]):
                    nxt = parse_day(b)
                    if nxt is None or parse_day(a2) != nxt + datetime.timedelta(days=1):
                        self.err(tag, f"een gat tussen de periodes na {b}")
            prices = r.get("prices")
            if prices is not None:
                if prices.get("valid_until") is not None and parse_day(
                        prices["valid_until"]) is None:
                    self.err(tag, "prices.valid_until is geen datum")
                # The amounts vanish after prices.valid_until (priceOf), so
                # the review has to come before that day, not after it.
                elif prices.get("valid_until") is not None and parse_day(
                        r.get("review_by")) and parse_day(r["review_by"]) > parse_day(
                        prices["valid_until"]):
                    self.err(tag, "review_by ligt na prices.valid_until: de "
                                  "bedragen verdwijnen dan vóór het nakijken")
                rows = prices.get("rows") or []
                for row in rows:
                    v = row.get("price")
                    if row.get("band") not in bands or not isinstance(
                            v, (int, float)) or v < 0:
                        self.err(tag, f"ongeldige prijs: {row}")
                # Group AO (round 7): the app ranks the periods by their
                # name (low < offPeak < mid < peak, tariffQuarters), the
                # money by their price: a "cheap" period that costs more
                # than a dearer one would send runs to the dearer hours.
                # Per month: a row of its months, else the row without.
                said = set()
                for month in range(1, 13):
                    price = {}
                    for row in rows:
                        b, v = row.get("band"), row.get("price")
                        if b not in BANDS or not isinstance(v, (int, float)):
                            continue
                        months = row.get("months")
                        if months and month in months:
                            price[b] = v
                        elif not months:
                            price.setdefault(b, v)
                    priced = sorted(price.items(),
                                    key=lambda x: BANDS.index(x[0]))
                    for (b1, p1), (b2, p2) in zip(priced, priced[1:]):
                        if p1 > p2 and (b1, b2) not in said:
                            said.add((b1, b2))
                            self.err(tag, f"periode {b1} kost meer dan {b2} "
                                          f"({p1} > {p2}, maand {month})")
                paid = any(row.get("price", 0) > 0 for row in rows)
                if paid and not re.fullmatch(r"[A-Z]{3}", prices.get("currency") or ""):
                    self.err(tag, "een prijs zonder munt (prices.currency)")
                elif paid:
                    for w in r.get("where") or []:
                        cc = (w.get("cc") or w.get("adm") if isinstance(w, dict)
                              else w) or ""
                        self.check_currency(tag, cc[:2], prices["currency"])
                if paid and not prices.get("label"):
                    self.err(tag, "een prijs zonder bron (prices.label)")

    def check_summary(self, tag, r, p):
        """u1price (C42): the summary text says what the rows say."""
        # An empty text of a period: no hour is cheap in it (a German grid
        # fee that is the same all day in two quarters of the year).
        text = p["cheap_hours"] if "cheap_hours" in p else r.get("cheap_hours") or ""
        said = {x.strip() for x in text.split(",") if x.strip()}
        rows = p.get("rows") or []
        where = f" (periode vanaf {p['from']})" if p.get("from") else ""
        for row in rows:
            days = row.get("days") or []
            if "all" in days or "weekday" in days:
                got = cheap_spans(row)
                # A row for some months only (Hungary's A2 follows summer
                # time) may be cheap for longer: the summary then names
                # the hours that are cheap all year.
                if row.get("months") and spans_cover(got, said):
                    continue
                if got != said:
                    self.err(tag, f"cheap_hours {text!r} klopt niet met de "
                                  f"rijen{where}: "
                                  f"{', '.join(sorted(got)) or 'geen'}")
        weekend = True
        for name in ("sat", "sun"):
            for month in range(1, 13):
                row = first_row(rows, name, month)
                if row is None or cheap_spans(row) != {"00:00–24:00"}:
                    weekend = False
        if bool(r.get("weekend_cheap")) != weekend:
            self.err(tag, f"weekend_cheap moet {b(weekend)} zijn: zo zeggen "
                          f"de rijen van zaterdag en zondag{where}")

    def check_row(self, tag, row, bands):
        days = row.get("days") or []
        if not days or any(d not in DAYS for d in days):
            self.err(tag, f"onbekende dagen: {days}")
        months = row.get("months")
        if months is not None and (not months or any(
                not isinstance(m, int) or not 1 <= m <= 12 for m in months)):
            self.err(tag, f"ongeldige maanden: {months}")
        if row.get("else") not in bands:
            self.err(tag, f'"else" is geen periode van dit tarief: {row.get("else")!r}')
        spans = []
        for h in row.get("hours") or []:
            a, b = (minutes(h[0]), minutes(h[1])) if len(h) == 3 else (None, None)
            if a is None or b is None or a >= b or h[2] not in bands:
                self.err(tag, f"ongeldige uren: {h}")
                continue
            if any(a < b2 and a2 < b for a2, b2 in spans):
                self.err(tag, f"de uren overlappen: {h}")
            spans.append((a, b))

    # --- the Dart tables

    def dart(self):
        out = [
            "// GENERATED by tool/regelboek.py from app/regels/*.json.",
            "// Do not edit: change the JSON and run",
            "//   python3 -I app/tool/regelboek.py --write",
            "// ignore_for_file: lines_longer_than_80_chars",
            "import '../core/regelboek.dart';",
            "import '../core/tariff.dart' show Band;",
            "import 'places.dart' show Region;",
            "",
        ]
        k = self.kinds
        out.append("const savingsRules = <SavingsRule>[")
        def savings_line(r):
            return (f"  SavingsRule({self.meta(r, 'savings')}, {q(r['where'])}, "
                    f"{num(r['low'])}, {num(r['high'])}, {q(r['currency'])}"
                    f"{', nettingCounted: true' if r.get('netting_counted') else ''}"
                    f"{towns_args(r)}),")
        for r in k["savings"]:
            if not r.get("plug_in"):
                out.append(savings_line(r))
        # Advies-audit 2026-12 (4c): the amounts for a plug-in set only,
        # apart, so no lookup of the country's own amount meets them.
        out.append("];\n\nconst plugInSavingsRules = <SavingsRule>[")
        for r in k["savings"]:
            if r.get("plug_in"):
                out.append(savings_line(r))
        out.append("];\n\nconst schemeRules = <SchemeRule>[")
        for r in k["schemes"]:
            tail = ", endsForNewOnly: true" if r.get("ends_for_new_only") else ""
            tail += basis_arg(r)
            tail += towns_args(r)
            out.append(f"  SchemeRule({self.meta(r, 'schemes')}, {q(r['where'])}, "
                       f"SchemeKind.{SCHEMES[r['scheme']]}{tail}),")
        out.append("];\n\nconst legacyRules = <LegacyRule>[")
        for r in k["legacy"]:
            form = r.get("form", "netting")
            tail = (f", form: LegacyForm.{LEGACY_FORMS[form]}"
                    if form != "netting" else "")
            tail += basis_arg(r)
            tail += towns_args(r)
            out.append(f"  LegacyRule({self.meta(r, 'legacy')}, {q(r['where'])}, "
                       f"{q(r['name'])}{tail}),")
        out.append("];\n\nconst capacityRules = <CapacityRule>[")
        for r in k["capacity"]:
            out.append(f"  CapacityRule({self.meta(r, 'capacity')}, {q(r['where'])}, "
                       f"CapacityForm.{FORMS[r['form']]}, "
                       f"advice: {b(r['advice'])}{towns_args(r)}),")
        out.append("];\n\nconst gridPeakRules = <GridPeakRule>[")
        for r in k["grid_peak"]:
            out.append(f"  GridPeakRule({self.meta(r, 'grid_peak')}, {q(r['where'])}, "
                       f"{r['from_hour']}, {r['to_hour']}),")
        out.append("];\n\nconst plugInRules = <PlugInRule>[")
        for r in k["plug_in"]:
            out.append(f"  PlugInRule({self.meta(r, 'plug_in')}, {q(r['where'])}, "
                       f"{r['watts']}"
                       f"{', plug: false' if r.get('plug') is False else ''}"
                       f"{', below: true' if r.get('below') is True else ''}"
                       f"{', register: true' if r.get('register') is True else ''}),")
        out.append("];\n\nconst questionRules = <QuestionRule>[")
        for r in k["questions"]:
            parts = [self.meta(r, "questions"),
                     q(r["where"]) if r.get("where") else "null",
                     f"QuestionAsk.{ASKS[r['ask']]}",
                     f"day: {r['day']}"]
            if r.get("scheme"):
                parts.append(f"scheme: SchemeKind.{SCHEMES[r['scheme']]}")
            if r.get("tariffs"):
                parts.append(f"tariffs: [{', '.join(q(x) for x in r['tariffs'])}]")
            if r.get("after"):
                parts.append(f"after: QuestionAfter.{AFTER[r['after']]}")
            out.append(f"  QuestionRule({', '.join(parts)}),")
        out.append("];\n\nconst factRules = <FactRule>[")
        for r in k["facts"]:
            extra = f", name: {q(r['name'])}" if r.get("name") else ""
            if r.get("months"):
                extra += f", months: {r['months']}"
            out.append(f"  FactRule({self.meta(r, 'facts')}, {q(r['where'])}, "
                       f"FactKind.{FACTS[r['fact']]}{extra}),")
        out.append("];\n\nconst holidayRules = <HolidayRule>[")
        for r in k["holidays"]:
            days = []
            for d in r["days"]:
                if "fixed" in d:
                    kind, args = "fixed", [d["fixed"][0], d["fixed"][1], 0]
                elif "easter" in d:
                    kind, args = "easter", [d["easter"], 0, 0]
                elif "nth_weekday" in d:
                    kind, args = "nthWeekday", d["nth_weekday"]
                elif "date" in d:
                    y, m, dd = (int(x) for x in d["date"].split("-"))
                    kind, args = "date", [y, m, dd]
                else:
                    kind, args = "weekdayBefore", d["weekday_before"]
                tail = ""
                if "from_year" in d or "until_year" in d:
                    tail = f", {d.get('from_year', 'null')}, {d.get('until_year', 'null')}"
                days.append(f"HolidayDay(HolidayKind.{kind}, "
                            f"{args[0]}, {args[1]}, {args[2]}{tail})")
            out.append(f"  HolidayRule({self.meta(r, 'holidays')}, {q(r['id'])}, [")
            out += [f"    {d}," for d in days]
            out.append(f"  ]{', shiftToWeekday: true' if r.get('shift_to_weekday') else ''}),")
        out.append("];\n\nconst tariffRules = <TariffRule>[")
        for r in k["tariffs"]:
            out.append(f"  TariffRule({self.meta(r, 'tariffs')},")
            out.append(f"      id: {q(r['id'])}, name: {q(r['name'])}, label: {q(r['label'])},")
            out.append("      where: [")
            for w in r["where"]:
                parts = [q(w["cc"])]
                if w.get("adm"):
                    parts.append(f"adm: {q(w['adm'])}")
                if w.get("region"):
                    parts.append(f"region: Region.{w['region']}")
                if w.get("towns"):
                    parts.append(f"towns: [{', '.join(q(t) for t in w['towns'])}]")
                if w.get("not_towns"):
                    parts.append(f"notTowns: [{', '.join(q(t) for t in w['not_towns'])}]")
                for key, arg in (("areas", "areas"), ("not_areas", "notAreas"),
                                 ("not_adm", "notAdm")):
                    if w.get(key):
                        parts.append(f"{arg}: [{', '.join(q(t) for t in w[key])}]")
                if w.get("grid_area"):
                    parts.append(f"gridArea: {q(w['grid_area'])}")
                if w.get("auto") is False:
                    parts.append("auto: false")
                out.append(f"        TariffWhere({', '.join(parts)}),")
            out.append("      ],")
            out.append(f"      bands: [{', '.join('Band.' + x for x in r['bands'])}],")
            out.append(f"      cheapHours: {q(r['cheap_hours'])},")
            if r.get("holidays"):
                out.append(f"      holidays: {q(r['holidays'])},")
            for key, name in (("weekend_cheap", "weekendCheap"), ("proposal", "proposal")):
                if r.get(key):
                    out.append(f"      {name}: true,")
            if r.get("listed") is False:
                out.append("      listed: false,")
            if r.get("grid_fee"):
                out.append("      gridFee: true,")
            if r.get("remark"):
                out.append(f"      remark: {q(r['remark'])},")
            out.append("      periods: [")
            for p in r["periods"]:
                out.append("        TariffPeriod([")
                for row in p["rows"]:
                    parts = [f"[{', '.join(q(d) for d in row['days'])}]",
                             f"Band.{row['else']}"]
                    if row.get("months"):
                        parts.append(f"months: [{', '.join(str(m) for m in row['months'])}]")
                    if row.get("hours"):
                        hours = ", ".join(
                            f"TariffHours({minutes(h[0])}, {minutes(h[1])}, Band.{h[2]})"
                            for h in row["hours"])
                        parts.append(f"hours: [{hours}]")
                    out.append(f"          TariffRow({', '.join(parts)}),")
                tail = "".join(f", {name}: {q(p[key])}" for key, name in
                               (("from", "from"), ("until", "until"),
                                ("cheap_hours", "cheapHours"))
                               if p.get(key) or (key == "cheap_hours" and key in p))
                out.append(f"        ]{tail}),")
            out.append("      ],")
            prices = r.get("prices")
            if prices:
                if prices.get("currency"):
                    out.append(f"      priceCurrency: {q(prices['currency'])},")
                if prices.get("label"):
                    out.append(f"      priceLabel: {q(prices['label'])},")
                if prices.get("valid_until"):
                    out.append(f"      priceUntil: {q(prices['valid_until'])},")
                out.append("      prices: [")
                for row in prices["rows"]:
                    months = (f", months: [{', '.join(str(m) for m in row['months'])}]"
                              if row.get("months") else "")
                    out.append(f"        TariffPrice(Band.{row['band']}, "
                               f"{num(row['price'])}{months}),")
                out.append("      ],")
            out.append("  ),")
        out.append("];")
        return "\n".join(out) + "\n"

    def meta(self, r, kind):
        src = r["source"]
        parts = [q(r["id"]), f"sourceName: {q(src['name'])}"]
        if src.get("url"):
            parts.append(f"sourceUrl: {q(src['url'])}")
        if src.get("doc"):
            parts.append(f"sourceDoc: {q(src['doc'])}")
        parts.append(f"checked: {q(src['checked'])}")
        parts.append(f"reviewBy: {q(r['review_by'])}")
        if kind in EXPIRES:
            hide = add_months(parse_day(r["review_by"]), SHELF_MONTHS)
            parts.append(f"hideAfter: {q(hide.isoformat())}")
        if r.get("valid_from"):
            parts.append(f"validFrom: {q(r['valid_from'])}")
        if r.get("valid_until"):
            parts.append(f"validUntil: {q(r['valid_until'])}")
        return f"RuleMeta({', '.join(parts)})"

    def calendar(self):
        """Every rule by its review day, with the days it starts or ends."""
        rows = []
        for kind, rules in self.kinds.items():
            for r in rules:
                dates = [f"nakijken vóór {r.get('review_by')}"]
                if r.get("valid_from"):
                    dates.append(f"geldt vanaf {r['valid_from']}")
                if r.get("valid_until"):
                    dates.append(f"geldt tot en met {r['valid_until']}")
                rows.append((r.get("review_by") or "", kind, r.get("id"),
                             ", ".join(dates)))
        return sorted(rows)


# The ten worked-out countries: the rule check looks at them every day.
TEN = ("NL", "BE", "DE", "AT", "CH", "LI", "LU", "GB", "FR", "DK")
WEEKDAYS = ("maandag", "dinsdag", "woensdag", "donderdag", "vrijdag",
            "zaterdag", "zondag")


def rooster(book):
    """The other countries of the rule check, per weekday (0 = Monday).

    Rule check, step 1c (internal notes): every
    country in the rule book (the first two letters of "where", and the id
    of a holiday set that is a country code; a tariff's "cc"), without the ten, in
    alphabetical order; place i goes to weekday i % 7. Only codes the app
    knows as a country count, so the holiday set "ontario" adds no "ON"
    (owner, 15 December 2026)."""
    codes = set()
    for kind, rules in book.kinds.items():
        for r in rules:
            where = r.get("where")
            for w in where if isinstance(where, list) else [where]:
                if isinstance(w, str):
                    codes.add(w[:2].upper())
                # R6 (round 4): a tariff names its places as {"cc": ...};
                # Costa Rica, Cambodia, North Macedonia and Mongolia have
                # only a tariff and were in no day of the rule check.
                elif isinstance(w, dict) and isinstance(w.get("cc"), str):
                    codes.add(w["cc"][:2].upper())
            rid = r.get("id")
            if kind == "holidays" and isinstance(rid, str) and len(rid) == 2:
                codes.add(rid.upper())
    others = sorted(c for c in codes & book.countries if c not in TEN)
    return {d: others[d::7] for d in range(7)}


def amsterdam_today():
    """The date in the Netherlands (the rule check's day)."""
    try:
        from zoneinfo import ZoneInfo
        return datetime.datetime.now(ZoneInfo("Europe/Amsterdam")).date()
    except Exception:  # no time zone data: UTC is at most a day off
        return datetime.datetime.now(datetime.timezone.utc).date()


def overlaps(r, g):
    """Whether the days of rules [r] and [g] overlap."""
    a, b = r.get("valid_from") or "0000-00-00", r.get("valid_until") or "9999-99-99"
    a2, b2 = g.get("valid_from") or "0000-00-00", g.get("valid_until") or "9999-99-99"
    return a <= b2 and a2 <= b


def first_row(rows, day, month):
    """The row that counts on an ordinary (not a holiday) [day] ("sat",
    "sun") in [month], as TariffRow.matches, or None."""
    names = {"all", "weekend", day}
    for row in rows:
        if row.get("months") and month not in row["months"]:
            continue
        if names & set(row.get("days") or []):
            return row
    return None


def cheap_spans(row):
    """The cheap stretches of a row ("22:00–08:00"), over midnight merged;
    "00:00–24:00" for a whole cheap day."""
    band = [row.get("else")] * 1440
    for h in row.get("hours") or []:
        for m in range(minutes(h[0]), minutes(h[1])):
            band[m] = h[2]
    cheap = [x in CHEAP_BANDS for x in band]
    if all(cheap):
        return {"00:00–24:00"}
    if not any(cheap):
        return set()
    hm = lambda m: f"{m // 60:02d}:{m % 60:02d}"
    first = cheap.index(False)
    out, start = set(), None
    for k in range(1, 1441):
        m = (first + k) % 1440
        if cheap[m] and start is None:
            start = m
        elif not cheap[m] and start is not None:
            out.add(f"{hm(start)}–{hm(m)}")
            start = None
    return out


def spans_cover(got, said):
    """True when every minute of the stretches [said] lies in [got]
    (both as cheap_spans gives them)."""
    def mins(spans):
        out = set()
        for s in spans:
            a, b = (minutes(x) for x in s.split("–"))
            if a is None or b is None:
                return None
            out.update(m % 1440 for m in range(a, b if b > a else b + 1440))
        return out
    have, want = mins(got), mins(said)
    return bool(want) and have is not None and want <= have


def basis_arg(r):
    b = r.get("export_basis")
    return f", exportBasis: ExportBasis.{EXPORT_BASIS[b]}" if b else ""


def towns_args(r):
    """Cluster kappa: the named arguments for a rule's "towns" or
    "not_towns" (nothing without them)."""
    out = ""
    if r.get("towns"):
        out += f", towns: [{', '.join(q(t) for t in r['towns'])}]"
    if r.get("not_towns"):
        out += f", notTowns: [{', '.join(q(t) for t in r['not_towns'])}]"
    if r.get("not_adm"):
        out += f", notAdm: [{', '.join(q(t) for t in r['not_adm'])}]"
    return out


def q(text):
    """A Dart string literal."""
    s = text.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    return f"'{s}'"


def num(v):
    return repr(float(v)) if isinstance(v, float) else str(v)


def b(v):
    return "true" if v else "false"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--strict", action="store_true",
                    help="a review day in the past is an error")
    ap.add_argument("--rooster", action="store_true",
                    help="the countries of the rule check per weekday")
    ap.add_argument("--today", help="JJJJ-MM-DD (for tests)")
    args = ap.parse_args(argv)
    today = parse_day(args.today) if args.today else None
    book = Book(today=today)
    ok = book.load()
    late = [w for w in book.warnings if "is verstreken" in w]
    other = [w for w in book.warnings if "is verstreken" not in w]
    if args.list and ok:
        for day, kind, rid, dates in book.calendar():
            print(f"{day}  {kind:<10} {rid:<28} {dates}")
    if args.rooster and ok:
        day = today or amsterdam_today()
        plan = rooster(book)
        n = sum(len(v) for v in plan.values())
        print(f"Elke dag: {', '.join(TEN)}. Andere landen: {n}, elk één "
              "keer per week:")
        for d in range(7):
            mark = "  <- vandaag" if d == day.weekday() else ""
            print(f"  {d} {WEEKDAYS[d]:<9} {', '.join(plan[d])}{mark}")
    for e in book.errors:
        print(f"FOUT  {e}", file=sys.stderr)
    for w in late:
        print(f"NAKIJKEN  {w}", file=sys.stderr)
    if other:
        print(f"Let op: {len(other)} regels noemen alleen het "
              "onderzoeksverslag als bron (source.doc), nog geen link naar "
              "de pagina zelf.", file=sys.stderr)
    if not ok:
        return 1
    if args.strict and late:
        return 1
    text = book.dart()
    if args.write:
        with open(OUT, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"Geschreven: {os.path.relpath(OUT, ROOT)}")
    elif args.check:
        if not os.path.exists(OUT) or read(OUT) != text:
            print("FOUT  app/lib/data/regelboek_gen.dart loopt achter op "
                  "app/regels: draai regelboek.py --write", file=sys.stderr)
            return 1
    n = sum(len(v) for v in book.kinds.values())
    print(f"Regelboek goed: {n} regels in {len(book.kinds)} soorten; "
          f"{len(late)} over hun nakijkdatum.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
