"""Command line of the price estimate (run from app/tool):

    python -m prijsschatting schat --out DIR --vooruit ON,NZ,AU --kwaliteit
        # the forecast ahead outside Europe, and kwaliteit.json
    python -m prijsschatting schat --out DIR --manifest FILE
        # also the internal run manifest (every URL, SHA-256, time and
        # licence version; a workflow artefact, never on the CDN)
    python -m prijsschatting bronnen                     # sources and licences

24 December 2026: no European estimate any more (NL, BE, ...). It was
made from Energinet's day-ahead prices, which are not under Energinet's
open licence (case EDSC0001029; bronnen.py, internal notes). --zones
is still accepted (the workflow passes --zones NL,BE): every European
zone is reported as not made and listed in kwaliteit.json with
"gepubliceerd": false and the reason. Nothing is fetched for them.

Only zones that pass the quality gate (kwaliteit.py) are written.

The stop list (environment variable PRIJZEN_STOP, app/tool/prijzen_stop.py):
stopped zones get no file, are not computed, and kwaliteit.json lists
them with "gepubliceerd": false and "waarom_niet": "Tijdelijk gestopt.".
An unknown code in the list: exit 2, nothing written.

Downloads are cached in .cache/prijsschatting (gitignored).
"""

from __future__ import annotations

import argparse
import datetime as dt
import sys

from .zones import ESTIMATE_ZONES

UTC = dt.timezone.utc


def _stop_list():
    """The stop list of the environment (app/tool/prijzen_stop.py, one
    folder up from this package)."""
    import os
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if here not in sys.path:
        sys.path.insert(0, here)
    import prijzen_stop
    return prijzen_stop.from_env()


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(prog="prijsschatting", description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("schat")
    s.add_argument("--out", required=True)
    s.add_argument("--zones", default="",
                   help="European zones: none is made since 24-12-2026 (kwaliteit.json says why)")
    s.add_argument("--now", help="UTC 'YYYY-MM-DDTHH:MM' instead of now")
    s.add_argument("--vooruit", default="",
                   help="markets outside Europe for the forecast ahead: ON,NZ,AU")
    s.add_argument("--kwaliteit", action="store_true",
                   help="also write prijs/v1/schatting/kwaliteit.json")
    s.add_argument("--manifest",
                   help="write the internal run manifest here (keep it OUT of --out)")
    sub.add_parser("bronnen")
    a = ap.parse_args(argv)
    if a.cmd == "bronnen":
        from . import bronnen
        print(bronnen.__doc__)
        return 0
    if a.cmd == "schat":
        from . import bronnen
        import os
        if a.manifest and os.path.abspath(a.manifest).startswith(os.path.abspath(a.out) + os.sep):
            print("--manifest hoort niet in --out (het wordt niet gepubliceerd)", file=sys.stderr)
            return 2
        try:
            stop = _stop_list()
        except ValueError as e:
            print(f"::error::{e}", file=sys.stderr)
            return 2
        made = (dt.datetime.fromisoformat(a.now).replace(tzinfo=UTC) if a.now
                else dt.datetime.now(UTC).replace(microsecond=0))
        for z in (z for z in a.zones.split(",") if z):
            if z in stop.schattingen:
                print(f"{z}: gestopt (PRIJZEN_STOP)", file=sys.stderr)
            elif z in ESTIMATE_ZONES:
                print(f"{z}: niet gemaakt (geen legale prijsbron sinds 24-12-2026, "
                      "zie kwaliteit.json)", file=sys.stderr)
            else:
                print(f"{z}: onbekende zone", file=sys.stderr)
                return 2
        written: list[str] = []
        ahead = {}
        markets = [m for m in a.vooruit.split(",") if m]
        if markets:
            from . import uitvoer, vooruit
            # A market whose zones are all stopped is not computed.
            for m in markets:
                if m in vooruit.MARKETS and all(z in stop.schattingen
                                                for z in vooruit.MARKETS[m].zones):
                    print(f"vooruit {m}: gestopt (PRIJZEN_STOP)", file=sys.stderr)
            markets = [m for m in markets if not (
                m in vooruit.MARKETS
                and all(z in stop.schattingen for z in vooruit.MARKETS[m].zones))]
            if markets:
                ahead, files, _ = vooruit.run(markets, made)
                files = {p: f for p, f in files.items()
                         if p.split("/")[3] not in stop.schattingen}
                written += uitvoer.write(files, a.out)
        if a.kwaliteit:
            from . import kwaliteit
            doc = kwaliteit.build(made.date(), ahead, stopped=stop.schattingen)
            errs = kwaliteit.validate(doc)
            if errs:
                print("kwaliteit.json klopt niet: " + "; ".join(errs), file=sys.stderr)
                return 1
            written.append(kwaliteit.write(doc, a.out))
        if a.manifest:
            import json
            with open(a.manifest, "w", encoding="utf-8") as fh:
                json.dump(bronnen.run_manifest(made), fh, ensure_ascii=False, indent=1)
        for w in written:
            print(w)
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
