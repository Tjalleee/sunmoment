#!/usr/bin/env python3
"""Downloads the PVGIS typical years (TMY) that tool/clear_share.dart fits
the share of clear hours from. Step 1 of 2; step 2 is the Dart script.

Source: PVGIS 5.3, European Commission, Joint Research Centre,
https://re.jrc.ec.europa.eu/api/v5_3/tmy (hourly typical year from
PVGIS-SARAH3 or PVGIS-ERA5 radiation, ERA5 temperature and wind). Use of
PVGIS data: Commission Decision 2011/833/EU (reuse with acknowledgement).
The API allows 30 calls a second per address; this script stays far below
(at most --rate calls a second, default 3, a few at a time).

Points (the same list the Dart script reads, see `targets`):
  - every town of assets/places_world.tsv and lib/data/places.dart, at its
    own coordinates (0.1°; duplicates fetched once);
  - every land point of the two grids in lib/core/clear_share_table.dart
    (the fallback for coordinates that are not a town).
A town that PVGIS calls "over the sea" (small islands, coasts, and all
land beyond its datasets, e.g. Svalbard and northern Greenland) is tried
again 0.1° to the north, south, east and west; when all fail, the error is
kept and the town has no own value (the app then uses the grids).

A typical year is made of months from different years and can hold more
or less sun than the place gets on average (Hechi, China: 13% less light
than PVGIS's own 2005-2023 mean). So for every point with a typical year
the script also fetches PVGIS's long-term monthly irradiation on a
horizontal plane (`PVcalc`, angle 0, 2005-2023 mean, H(i)_m), at the same
coordinates as the typical year; the Dart script scales each month of the
typical year to it.

Cache: one gzip file per point, `<lat>_<lon>.csv.gz`, holding PVGIS's own
header lines (location, elevation, irradiance time offset, months) and the
columns time(UTC), T2m, G(h), Gb(n), Gd(h), WS10m; next to it
`<lat>_<lon>.mon.json` with the 12 monthly sums (kWh/m²) and PVGIS's
radiation database; a failure is kept as `<lat>_<lon>.err`. Nothing is
fetched twice.

Run from app/:
  python3 -I tool/clear_share_fetch.py <cache dir> [--rate 3] [--workers 4]
  python3 -I tool/clear_share_fetch.py <cache dir> --status
"""
import concurrent.futures
import gzip
import json
import os
import re
import sys
import threading
import time
import urllib.error
import urllib.request

API = 'https://re.jrc.ec.europa.eu/api/v5_3/tmy'
MONTHLY = 'https://re.jrc.ec.europa.eu/api/v5_3/PVcalc'
KEEP = ['time(UTC)', 'T2m', 'G(h)', 'Gb(n)', 'Gd(h)', 'WS10m']
HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)


def key(lat, lon):
    return f'{lat:.1f}_{lon:.1f}'


def targets():
    """[(lat, lon, is_town)], towns first, each coordinate once."""
    seen, out = set(), []

    def add(lat, lon, town):
        k = key(lat, lon)
        if k not in seen:
            seen.add(k)
            out.append((round(lat, 1), round(lon, 1), town))

    with open(os.path.join(APP, 'assets/places_world.tsv'), encoding='utf-8') as f:
        for line in f:
            if line.strip():
                p = line.split('\t')
                add(float(p[1]), float(p[2]), True)
    src = open(os.path.join(APP, 'lib/data/places.dart'), encoding='utf-8').read()
    for m in re.finditer(r"Place\(\s*'(?:[^'\\]|\\.)*',\s*(-?[\d.]+),\s*(-?[\d.]+)", src):
        add(float(m.group(1)), float(m.group(2)), True)
    table = open(os.path.join(APP, 'lib/core/clear_share_table.dart'),
                 encoding='utf-8').read()
    for name, lat0, lon0, step in (('clearShareEurope', 35, -12, 1),
                                   ('clearShareWorld', -55, -180, 5)):
        body = table.split(f'const {name} = <String>[')[1].split('];')[0]
        for r, row in enumerate(re.findall(r"'([^']*)'", body)):
            for c, cell in enumerate(row.split(' ')):
                if cell != '-':
                    add(lat0 + r * step, lon0 + c * step, False)
    return out


class Rate:
    def __init__(self, per_s):
        self.gap, self.next, self.lock = 1.0 / per_s, 0.0, threading.Lock()

    def wait(self):
        with self.lock:
            now = time.monotonic()
            t = max(now, self.next)
            self.next = t + self.gap
        time.sleep(max(0.0, t - now))


def get(lat, lon, rate, url=None):
    url = url or f'{API}?lat={lat:.1f}&lon={lon:.1f}&usehorizon=0&outputformat=csv'
    for attempt in range(6):
        rate.wait()
        try:
            with urllib.request.urlopen(url, timeout=120) as r:
                return 200, r.read().decode('utf-8')
        except urllib.error.HTTPError as e:
            body = e.read().decode('utf-8', 'replace')
            if e.code in (429, 500, 502, 503, 504):
                time.sleep(5 * (attempt + 1))
                continue
            return e.code, body
        except (urllib.error.URLError, TimeoutError, ConnectionError, OSError):
            time.sleep(5 * (attempt + 1))
    return 0, 'no answer'


def reduce(text):
    lines = text.splitlines()
    head, i = [], 0
    while not lines[i].startswith('time(UTC)'):
        head.append(lines[i])
        i += 1
    cols = lines[i].split(',')
    idx = [cols.index(c) for c in KEEP]
    out = head + [','.join(KEEP)]
    for line in lines[i + 1:]:
        if not line or not line[0].isdigit():
            break
        p = line.split(',')
        out.append(','.join(p[j] for j in idx))
    if len(out) - len(head) - 1 != 8760:
        raise ValueError(f'{len(out) - len(head) - 1} hours')
    return '\n'.join(out) + '\n'


def fetch_one(cache, lat, lon, town, rate):
    k = key(lat, lon)
    ok, err = os.path.join(cache, k + '.csv.gz'), os.path.join(cache, k + '.err')
    if os.path.exists(ok) or os.path.exists(err):
        return 'cached'
    tries = [(lat, lon)]
    if town:
        tries += [(lat + 0.1, lon), (lat - 0.1, lon), (lat, lon + 0.1), (lat, lon - 0.1)]
    last = None
    for la, lo in tries:
        if abs(la) > 90:
            continue
        code, body = get(la, lo, rate)
        if code == 200:
            data = gzip.compress(reduce(body).encode('utf-8'), 9)
            with open(ok + '.part', 'wb') as f:
                f.write(data)
            os.replace(ok + '.part', ok)
            return 'ok' if (la, lo) == (lat, lon) else 'moved'
        last = (code, body[:300])
        if code == 0 or 'sea' not in body.lower():
            break
    if last[0] == 0:
        return 'failed'  # network: try again on the next run
    with open(err, 'w', encoding='utf-8') as f:
        json.dump({'status': last[0], 'body': last[1]}, f)
    return 'error'


def fetch_monthly(cache, lat, lon, rate):
    """The long-term monthly horizontal irradiation next to a typical year."""
    k = key(lat, lon)
    tmy, out = os.path.join(cache, k + '.csv.gz'), os.path.join(cache, k + '.mon.json')
    if not os.path.exists(tmy) or os.path.exists(out):
        return 'cached'
    head = gzip.decompress(open(tmy, 'rb').read()).decode('utf-8').splitlines()[:2]
    la, lo = (float(h.split(':')[1]) for h in head)  # where the year is from
    url = (f'{MONTHLY}?lat={la:.3f}&lon={lo:.3f}&peakpower=1&loss=14&angle=0'
           f'&aspect=0&usehorizon=0&outputformat=json')
    code, body = get(la, lo, rate, url)
    if code != 200:
        return 'failed'
    j = json.loads(body)
    months = j['outputs']['monthly']['fixed']
    data = {'lat': la, 'lon': lo,
            'radiation_db': j['inputs']['meteo_data']['radiation_db'],
            'H_m': [m['H(i)_m'] for m in sorted(months, key=lambda m: m['month'])]}
    if len(data['H_m']) != 12:
        return 'failed'
    with open(out + '.part', 'w', encoding='utf-8') as f:
        json.dump(data, f)
    os.replace(out + '.part', out)
    return 'monthly'


def main(argv):
    if not argv or argv[0].startswith('-'):
        print(__doc__)
        return 2
    cache = argv[0]
    opts = dict(zip(argv[1::2], argv[2::2]))
    os.makedirs(cache, exist_ok=True)
    pts = targets()
    if '--status' in argv:
        have = sum(os.path.exists(os.path.join(cache, key(a, b) + '.csv.gz')) for a, b, _ in pts)
        errs = sum(os.path.exists(os.path.join(cache, key(a, b) + '.err')) for a, b, _ in pts)
        mon = sum(os.path.exists(os.path.join(cache, key(a, b) + '.mon.json')) for a, b, _ in pts)
        print(f'{len(pts)} points: {have} typical years ({mon} with monthly '
              f'means), {errs} errors, {len(pts) - have - errs} to fetch')
        return 0
    rate = Rate(float(opts.get('--rate', 3)))
    counts = {}
    def both(a, b, t):
        r = fetch_one(cache, a, b, t, rate)
        m = fetch_monthly(cache, a, b, rate)
        return r if m == 'cached' else m if r == 'cached' else f'{r}+{m}'

    with concurrent.futures.ThreadPoolExecutor(int(opts.get('--workers', 4))) as ex:
        futs = [ex.submit(both, a, b, t) for a, b, t in pts]
        for n, fu in enumerate(concurrent.futures.as_completed(futs), 1):
            r = fu.result()
            counts[r] = counts.get(r, 0) + 1
            if n % 200 == 0:
                print(n, counts, flush=True)
    print(counts)
    return 0 if not any('failed' in c for c in counts) else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
