"""Writing the estimate files below their own folder, so they can never
be taken for an exchange price:

    <out>/prijs/v1/schatting/<ZONE>/<YYYY-MM-DD>.json

The files themselves (with "schatting": true, "lic" and "herkomst") are
made by vooruit.py (the forecast ahead outside Europe) and kwaliteit.py
(kwaliteit.json).

24 December 2026: the European day files (NL, BE, ...) and their
15-minute shape from the German price are gone with the European
estimate: both were made from Energinet's day-ahead prices, which are not
under Energinet's open licence (bronnen.py, internal notes). The
format the app reads stays documented in app/lib/data/day_prices.dart.
"""

from __future__ import annotations

import datetime as dt
import json
import os
from zoneinfo import ZoneInfo

CET = ZoneInfo("Europe/Berlin")
UTC = dt.timezone.utc


def day_start_utc(day: dt.date) -> dt.datetime:
    return dt.datetime(day.year, day.month, day.day, tzinfo=CET).astimezone(UTC)


def rel_path(zone: str, day: dt.date) -> str:
    return f"prijs/v1/schatting/{zone}/{day.isoformat()}.json"


def write(files: dict[str, dict], out_dir: str) -> list[str]:
    out = []
    for rel, f in sorted(files.items()):
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(f, fh, separators=(",", ":"), allow_nan=False)
        out.append(rel)
    return out
