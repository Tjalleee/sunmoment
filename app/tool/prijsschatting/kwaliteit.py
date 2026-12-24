"""Quality gate per zone, and the machine-readable quality file next to
the estimates:

    <out>/prijs/v1/schatting/kwaliteit.json

Schema (versie 1; the app builds its "how good is this estimate?" screen
on it, keep it stable):

    {"versie": 1, "bijgewerkt": "<ISO date>",
     "zones": {"ON": {"gepubliceerd": true, "zeker": "middel",
                      "mae_eur_mwh": 6.5, "mae_ct_kwh": 0.65,
                      "top3_goedkoop_pct": 80, "band_dekking_pct": 80,
                      "getoetst_op": "Ontario, juli 2025 tot december 2026",
                      "methode": "vooruit",
                      "bronnen": ["IESO (openbare data, schriftelijk ja)"],
                      "waarom_niet": null}, ...}}

Since 24 December 2026 every European zone (NL, BE, ...) is listed with
"gepubliceerd": false and [EUROPE_WHY_NOT], "bronnen": [] (nothing was
made): the European estimate learned from Energinet's day-ahead prices,
which are not under Energinet's open licence (case EDSC0001029,
bronnen.py). Its stored measurement (DK1, DK2) is gone with it: those
numbers were made from the same prices.

Next to "versie", "bijgewerkt" and "zones" the file carries "lic" (our
licence, CC BY 4.0, with the credit of every source behind the numbers)
and "herkomst" (provenance; licentie.py). The app ignores both.

zeker: "hoog" | "middel" | "laag". For a market outside Europe the
amounts are in that market's currency per MWh (AUD, NZD, CAD): the key
keeps its name "mae_eur_mwh" for a stable schema, and the doc says so;
"mae_ct_kwh" is then cents of that currency per kWh.

The gate (internal notes, section "Wereldwijd"):
a zone is published only when ALL of these hold, measured without
look-ahead (walk-forward on the market's own prices for the forecast
ahead):

1. there is enough of the market's own history (at least
   [MIN_TEST_DAYS] test days);
2. the MAE is at least [MAE_GAIN] lower than the best simple baseline
   (copy the last known day, the week before, or the mean daily profile
   of the last 7 days) on every horizon that is published;
3. the cheapest-3-hours overlap is not more than [CHEAP3_DROP] worse
   than the baseline's;
4. the stated 80% band covers between [BAND_MIN] and [BAND_MAX] of the
   real prices on a period that was NOT used to calibrate it.

The forecast zones are measured anew every run.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import sys

MAE_GAIN = 0.05       # at least 5% lower MAE than the best baseline
CHEAP3_DROP = 0.02    # at most 2 points worse on the cheapest-3 overlap
BAND_MIN, BAND_MAX = 0.75, 0.90
MIN_TEST_DAYS = 28
HIGH_GAIN = 0.20      # "hoog": measured on the zone's own prices and >= 20% better

REL_PATH = "prijs/v1/schatting/kwaliteit.json"

SRC_AEMO = "AEMO (gebruik met bronvermelding toegestaan)"
SRC_EA = "Electricity Authority (CC BY 4.0)"
SRC_IESO = "IESO (openbare data, schriftelijk ja)"

# -- Europe: not made since 24 December 2026 ------------------------------
#
# The European estimate (the nowcast after the auction for NL, BE, ...)
# was trained and measured on Energinet's day-ahead prices (DK1, DK2
# against DE). Energinet wrote (case EDSC0001029) that "Day-Ahead Prices"
# is excluded from its open licence; its terms page lists Elspot Prices
# too. So the model, its inputs and its measurement are gone, and every
# European zone is listed as not published with this reason.
EUROPE_WHY_NOT = ("Geen schatting: die werd gemaakt uit de day-ahead-prijzen van "
                  "Energinet, en die mogen we sinds 24 december 2026 niet meer gebruiken "
                  "(geen open licentie). Er is geen andere legale prijsbron.")
MONTHS = ("januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus",
          "september", "oktober", "november", "december")


def month_span_text(first: dt.date, last: dt.date) -> str:
    """"juli 2024 tot december 2026"."""
    return (f"{MONTHS[first.month - 1]} {first.year} tot "
            f"{MONTHS[last.month - 1]} {last.year}")

def gate(m: dict | None, analog: bool) -> tuple[bool, str, str | None]:
    """(published, zeker, waarom_niet) for one measurement [m] with keys
    mae, mae_base (list per analog/horizon, or a number), cheap3,
    cheap3_base, band (holdout coverage 0..1), test_days. [analog]: the
    zone itself could not be measured (only an analog) -> at most
    "middel"."""
    if not m:
        return False, "laag", "Niet gemeten."
    if m.get("test_days", 0) < MIN_TEST_DAYS:
        return False, "laag", (f"Te weinig geschiedenis om eerlijk te toetsen "
                               f"({m.get('test_days', 0)} toetsdagen, minstens {MIN_TEST_DAYS}).")
    maes = _as_list(m["mae"])
    bases = _as_list(m["mae_base"])
    ratios = [a / b for a, b in zip(maes, bases) if b and b > 0]
    if not ratios or max(ratios) > 1 - MAE_GAIN:
        worst = max(ratios) if ratios else float("nan")
        return False, "laag", (f"Niet duidelijk beter dan een simpele vuistregel "
                               f"(fout {100 * worst:.0f}% van die van de vuistregel; "
                               f"eis: hoogstens {100 * (1 - MAE_GAIN):.0f}%).")
    c3, c3b = _as_list(m.get("cheap3")), _as_list(m.get("cheap3_base"))
    if c3 and c3b and min(a - b for a, b in zip(c3, c3b)) < -CHEAP3_DROP:
        return False, "laag", "De goedkoopste uren kloppen minder vaak dan bij de vuistregel."
    band = m.get("band")
    if band is None or not (BAND_MIN <= band <= BAND_MAX):
        return False, "laag", (f"De band zegt 80%, maar dekte {100 * (band or 0):.0f}% "
                               f"(eis: {100 * BAND_MIN:.0f}–{100 * BAND_MAX:.0f}%).")
    sure = "hoog" if (not analog and max(ratios) <= 1 - HIGH_GAIN) else "middel"
    return True, sure, None


def _as_list(v):
    if v is None:
        return []
    return list(v) if isinstance(v, (list, tuple)) else [v]


def entry(published: bool, sure: str, why: str | None, method: str, sources: list[str],
          tested_on: str | None, mae: float | None, cheap3: float | None,
          band: float | None) -> dict:
    """One zone of kwaliteit.json, keys in the fixed order of the schema."""
    def r1(x):
        return None if x is None else round(float(x), 1)
    return {
        "gepubliceerd": bool(published),
        "zeker": sure if published else "laag",
        "mae_eur_mwh": r1(mae),
        "mae_ct_kwh": None if mae is None else round(float(mae) / 10.0, 2),
        "top3_goedkoop_pct": None if cheap3 is None else int(round(100 * cheap3)),
        "band_dekking_pct": None if band is None else int(round(100 * band)),
        "getoetst_op": tested_on,
        "methode": method,
        "bronnen": list(sources),
        "waarom_niet": None if published else (why or "Niet gemeten."),
    }


def europe_entries() -> dict[str, dict]:
    """kwaliteit.json entries for every European zone: none published
    since 24 December 2026 ([EUROPE_WHY_NOT]), no sources (nothing made)."""
    from .zones import ESTIMATE_ZONES
    return {z: entry(False, "laag", EUROPE_WHY_NOT, "nu-schatting", [], None, None, None, None)
            for z in ESTIMATE_ZONES}


def published_europe() -> tuple[str, ...]:
    return tuple(z for z, e in europe_entries().items() if e["gepubliceerd"])


# The stop list (app/tool/prijzen_stop.py, repository variable
# PRIJZEN_STOP): a stopped zone is listed as not published with this
# reason. The app fails closed on "gepubliceerd": false.
STOPPED_WHY_NOT = "Tijdelijk gestopt."


def stopped_entry(zone: str, old: dict | None = None) -> dict:
    """The entry of a stopped [zone]: [old] (its measured entry, if any)
    with "gepubliceerd": false, "zeker": "laag" and the reason; without
    [old] a bare entry with the zone's method and sources."""
    if old is not None:
        return dict(old, gepubliceerd=False, zeker="laag", waarom_niet=STOPPED_WHY_NOT)
    from . import vooruit
    mk = vooruit.MARKETS.get(vooruit.ZONE_MARKET.get(zone, ""))
    if mk is not None:
        return entry(False, "laag", STOPPED_WHY_NOT, "vooruit", [mk.bron],
                     None, None, None, None)
    return entry(False, "laag", STOPPED_WHY_NOT, "nu-schatting", [], None, None, None, None)


def build(today: dt.date, ahead: dict[str, dict] | None = None, stopped=()) -> dict:
    """The whole kwaliteit.json: every European zone not published
    ([europe_entries]), plus [ahead] (entries of the forecast zones, made
    by vooruit.py). Zones in [stopped] (the stop list) are listed as not
    published, "Tijdelijk gestopt."."""
    from . import licentie, vooruit
    zones = europe_entries()
    for z, e in (ahead or {}).items():
        zones[z] = e
    for z in sorted(stopped):
        zones[z] = stopped_entry(z, zones.get(z))
    keys = []
    sources = []
    for m in sorted({vooruit.ZONE_MARKET[z] for z in (ahead or {}) if z in vooruit.ZONE_MARKET}):
        mk = vooruit.MARKETS[m]
        keys.append(mk.key)
        sources.append({"key": mk.key, "datasets": list(mk.datasets),
                        "gebruik": f"measurement of the forecast ahead ({', '.join(mk.zones)})"})
    made = dt.datetime(today.year, today.month, today.day, tzinfo=dt.timezone.utc)
    return {"versie": 1, "bijgewerkt": today.isoformat(), "zones": zones,
            "lic": licentie.lic_block(keys),
            "herkomst": licentie.herkomst_block("kwaliteitscijfers (eigen meting)",
                                                "kwaliteitspoort v1", sources, made)}


def write(doc: dict, out_dir: str) -> str:
    path = os.path.join(out_dir, REL_PATH)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(doc, fh, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    return REL_PATH


def validate(doc: dict) -> list[str]:
    """Problems with [doc] against the schema (empty when fine)."""
    errs = []
    if set(doc) != {"versie", "bijgewerkt", "zones", "lic", "herkomst"} or doc.get("versie") != 1:
        errs.append("bovenste sleutels of versie")
    lic = doc.get("lic") or {}
    # A published zone needs its sources credited (24-12-2026: a file
    # with only unpublished zones may have none).
    published = any(e.get("gepubliceerd") for e in (doc.get("zones") or {}).values())
    if (lic.get("licentie") != "CC-BY-4.0" or not lic.get("url") or lic.get("bewerkt") is not True
            or (published and not lic.get("bronvermelding")) or not lic.get("geen_goedkeuring")):
        errs.append("lic onvolledig")
    if published and not (doc.get("herkomst") or {}).get("bronnen"):
        errs.append("herkomst zonder bronnen")
    try:
        dt.date.fromisoformat(doc.get("bijgewerkt", ""))
    except (TypeError, ValueError):
        errs.append("bijgewerkt is geen datum")
    keys = {"gepubliceerd", "zeker", "mae_eur_mwh", "mae_ct_kwh", "top3_goedkoop_pct",
            "band_dekking_pct", "getoetst_op", "methode", "bronnen", "waarom_niet"}
    for z, e in (doc.get("zones") or {}).items():
        if set(e) != keys:
            errs.append(f"{z}: sleutels {sorted(set(e) ^ keys)}")
            continue
        if e["zeker"] not in ("hoog", "middel", "laag"):
            errs.append(f"{z}: zeker")
        if e["methode"] not in ("nu-schatting", "vooruit"):
            errs.append(f"{z}: methode")
        if ((e["gepubliceerd"] and not e["bronnen"])
                or not all(isinstance(s, str) and s for s in e["bronnen"])):
            errs.append(f"{z}: bronnen")
        if any("Energinet" in s for s in e["bronnen"]):
            errs.append(f"{z}: Energinet in bronnen")
        if any("NED" in s for s in e["bronnen"]):
            errs.append(f"{z}: NED in bronnen")
        if e["gepubliceerd"]:
            if e["waarom_niet"] is not None:
                errs.append(f"{z}: gepubliceerd met waarom_niet")
            for k in ("mae_eur_mwh", "mae_ct_kwh", "top3_goedkoop_pct", "band_dekking_pct",
                      "getoetst_op"):
                if e[k] is None:
                    errs.append(f"{z}: {k} ontbreekt")
        elif not e["waarom_niet"]:
            errs.append(f"{z}: waarom_niet ontbreekt")
    return errs


def main(argv=None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv[:1] == ["meet"]:
        # 24-12-2026: measured on Energinet's prices, which may no longer
        # be used; there is no European estimate to measure.
        print("De Europese meting is uit sinds 24-12-2026 (Energinet-prijzen niet "
              "toegestaan); zie bronnen.py.", file=sys.stderr)
        return 2
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
