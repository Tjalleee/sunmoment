#!/usr/bin/env python3
"""How a run of a washing machine, dishwasher and tumble dryer spreads its
kWh over the run, from REFIT (CC BY 4.0). Run once by hand; the result is
the `runShape` of each appliance in app/lib/core/appliance_spec.dart
(read through `kRunShapes` in app/lib/core/run_shape.dart).

Source: REFIT: Electrical Load Measurements (Cleaned), D. Murray and
L. Stankovic, University of Strathclyde, CC BY 4.0,
https://doi.org/10.5281/zenodo.5063428 (one CSV per house, watts every
8 seconds). Which column is which appliance: the NILMTK metadata for
REFIT (github.com/nilmtk/nilmtk, dataset_converters/refit/metadata):

- House 2: Appliance2 = Washing Machine, Appliance3 = Dishwasher;
- House 3: Appliance4 = Tumble Dryer, Appliance5 = Dishwasher,
  Appliance6 = Washing Machine.

Only the start of each file is needed (an HTTP range request; on
3 November 2026 the first 50 MB = House 2 from 17-09-2013 to 28-03-2014,
House 3 from 25-09-2013 to 01-12-2013):

    curl -L -r 0-50000000 -o h2.part \\
      'https://zenodo.org/records/5063428/files/CLEAN_House2.csv?download=1'
    curl -L -r 0-50000000 -o h3.part \\
      'https://zenodo.org/records/5063428/files/CLEAN_House3.csv?download=1'
    python3 -I app/tool/refit_shape.py h2.part h3.part

A run: the appliance draws more than 15 W; it ends after 15 minutes
below that. Kept: at least 0.1 kWh and 20 minutes, no gap in the data of
more than 2 minutes. Each run is cut into 8 equal parts (eighths of its
own length, so it fits any program length); the share of the run's kWh
in each part is averaged over the runs, and rounded to 0.01.
"""

from __future__ import annotations

import csv
import sys

ON_W = 15
OFF_GAP_S = 15 * 60
MAX_HOLE_S = 120
MIN_KWH = 0.1
MIN_S = 20 * 60
PARTS = 8

# (file index in argv, column) per appliance.
COLUMNS = {
    "washer": [(0, "Appliance2"), (1, "Appliance6")],
    "dishwasher": [(0, "Appliance3"), (1, "Appliance5")],
    "dryer": [(1, "Appliance4")],
}


def read(path: str, column: str) -> list[tuple[int, float]]:
    out = []
    with open(path, newline="", encoding="utf-8", errors="ignore") as fh:
        for row in csv.DictReader(fh):
            try:
                out.append((int(row["Unix"]), float(row[column])))
            except (TypeError, ValueError, KeyError):
                break  # the cut-off last line of a partial download
    return out


def runs(samples: list[tuple[int, float]]) -> list[list[tuple[int, float]]]:
    found, cur, last_on = [], [], None
    for t, w in samples:
        if cur and t - cur[-1][0] > MAX_HOLE_S:
            cur, last_on = [], None  # a hole in the data: drop the run
        if w > ON_W:
            if not cur:
                cur = [(t, w)]
            else:
                cur.append((t, w))
            last_on = t
        elif cur:
            cur.append((t, w))
            if t - last_on > OFF_GAP_S:
                found.append([s for s in cur if s[0] <= last_on])
                cur, last_on = [], None
    return found


def shape(run: list[tuple[int, float]]) -> list[float] | None:
    t0, t1 = run[0][0], run[-1][0]
    length = t1 - t0
    if length < MIN_S:
        return None
    parts = [0.0] * PARTS
    for (ta, wa), (tb, _) in zip(run, run[1:]):
        i = min(PARTS - 1, int((ta - t0) * PARTS / length))
        parts[i] += wa * (tb - ta) / 3.6e6
    total = sum(parts)
    if total < MIN_KWH:
        return None
    return [p / total for p in parts]


def main(argv: list[str]) -> int:
    for name, cols in COLUMNS.items():
        shapes = []
        for idx, col in cols:
            for r in runs(read(argv[idx], col)):
                s = shape(r)
                if s:
                    shapes.append(s)
        if not shapes:
            print(name, "no runs")
            continue
        mean = [sum(s[i] for s in shapes) / len(shapes) for i in range(PARTS)]
        rounded = [round(m, 2) for m in mean]
        # Make the rounded shares add up to 1 (fix the largest part).
        k = rounded.index(max(rounded))
        rounded[k] = round(rounded[k] + 1 - sum(rounded), 2)
        print(f"{name}: {len(shapes)} runs: {rounded}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
