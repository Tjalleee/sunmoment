#!/usr/bin/env python3
"""Builds the village lists for the detailed countries (DORP, Nov 2026).

Since 20 Nov 2026 the app ships `--all-places` (owner: every village and
hamlet, e.g. Ansen in Drenthe): the per-country dumps XX.zip instead of
cities500, population ignored (~220k places, +2.5 MB compressed).

Stdlib only; run with `python3 -I tool/places_build.py --all-places`.

Sources (both CC BY 4.0, GeoNames, https://www.geonames.org):
  - https://download.geonames.org/export/dump/cities500.zip
    (all places with population > 500 or seats of admin divisions)
  - https://download.geonames.org/export/dump/admin1CodesASCII.txt
  - https://download.geonames.org/export/dump/admin2Codes.txt
  - https://download.geonames.org/export/zip/NL.zip (NL 4-digit postcodes)
Downloads go to the scratchpad (DORP_RAW or the default below), never into
the repo. Outputs (new files only):
  assets/places_villages.tsv  name, lat, lon, cc, admin1 name, region,
                              plain-letters name ('' when equal to name),
                              district (only when a namesake in the same
                              province needs it, else '')
  assets/postcodes_nl.tsv     pc4, lat, lon (0.01 degree), place name
Left out (the country's facts and amounts do not apply there, see the
comment above placesFr in lib/data/places.dart and test/places_test.dart):
  FR admin1 Corsica (own feed-in regime, ZNI);
  GB rows without an admin1 (the sovereign base areas on Cyprus, e.g.
  Dhekelia), i.e. anything outside England, Scotland, Wales, N. Ireland;
  DE Büsingen am Hochrhein (an exclave in Switzerland on the Swiss grid
  and in the Swiss customs area; masterplan P8, review 16 B7).
Kept on purpose: DE Helgoland (German law and grid operator). Overseas
France has its own country codes in GeoNames (RE, GP, ...), so it never
enters. tool/places_build_test.py checks the borders of the output.
The output is the same for the same downloads (a stable sort).
Region (only where the app needs it, see lib/data/places.dart Region):
  BE admin1 BRU/VLG/WAL -> brussels/flanders/wallonia;
  GB admin1 NIR -> northernIreland, other GB -> greatBritain; else ''.
"""
import argparse
import csv
import io
import math
import os
import re
import statistics
import sys
import unicodedata
import urllib.request
import zipfile

DETAILED = ['NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR', 'DK']
DUMP = 'https://download.geonames.org/export/dump/'
ZIP = 'https://download.geonames.org/export/zip/'
RAW = os.environ.get(
    'DORP_RAW',
    '/tmp/sunmoment/'
    'scratchpad/dorp/raw')
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BE_REGION = {'BRU': 'brussels', 'VLG': 'flanders', 'WAL': 'wallonia'}


def fetch(url, local=None):
    os.makedirs(RAW, exist_ok=True)
    path = os.path.join(RAW, local or url.rsplit('/', 1)[1])
    if not os.path.exists(path):
        print('download', url, file=sys.stderr)
        urllib.request.urlretrieve(url, path)
    return path


def zip_text(path, member):
    with zipfile.ZipFile(path) as z:
        return z.read(member).decode('utf-8')


def plain(s):
    return ''.join(c for c in unicodedata.normalize('NFKD', s)
                   if not unicodedata.combining(c))


def region(cc, a1):
    if cc == 'BE':
        return BE_REGION.get(a1, '')
    if cc == 'GB':
        return 'northernIreland' if a1 == 'NIR' else 'greatBritain'
    return ''


# Country boxes (lat min, lat max, lon min, lon max); a dump row outside is a
# GeoNames error or an overseas part (e.g. Zeelandia, Sint Eustatius).
BOXES = {
    'NL': (50.7, 53.7, 3.3, 7.3),
    'BE': (49.4, 51.6, 2.5, 6.5),
    'LU': (49.4, 50.2, 5.7, 6.6),
    'DE': (47.2, 55.1, 5.8, 15.1),
    'AT': (46.3, 49.1, 9.5, 17.2),
    'CH': (45.8, 47.9, 5.9, 10.6),
    'LI': (47.0, 47.3, 9.4, 9.7),
    'FR': (41.3, 51.2, -5.2, 8.3),
    'GB': (49.8, 61.0, -8.7, 2.0),
    'DK': (54.5, 57.9, 8.0, 15.3),
}


# Single places left out: (country code, GeoNames name).
# Update 4 (a50 #27): "Archdioces Cologne" is a church district, not a
# place ("Cologne" found only it).
EXCLUDED_PLACES = {('DE', 'Büsingen'), ('DE', 'Büsingen am Hochrhein'),
                   ('DE', 'Archdioces Cologne')}


def excluded(cc, a1name, name=''):
    if (cc, name) in EXCLUDED_PLACES:
        return True
    if cc == 'FR' and a1name == 'Corsica':
        return True
    if cc == 'GB' and a1name not in (
            'England', 'Scotland', 'Wales', 'Northern Ireland'):
        return True
    return False


# Update 2 (audit D46): the order in which namesakes are kept, the best
# first: the most inhabitants, then the feature (capital, seat of a
# province, district, ..., village, hamlet), then the GeoNames id. The
# same downloads always give the same file.
FEATURE_RANK = {'PPLC': 0, 'PPLA': 1, 'PPLA2': 2, 'PPLA3': 3, 'PPLA4': 4,
                'PPLA5': 5, 'PPLG': 6, 'PPL': 7, 'PPLS': 8, 'PPLF': 9,
                'PPLR': 10, 'PPLL': 11}

# Namesakes in one province closer than this are one place (GeoNames often
# has a village twice); farther apart they are two places and both stay,
# each with its district ([district]) when the province alone does not
# tell them apart. Before 21 Nov 2026 only one per province stayed: the
# hamlet Witteveen next to Ansen found the Witteveen 21 km east.
DEDUP_KM = 5.0


def rank(pop, fcode, gid):
    return (-pop, FEATURE_RANK.get(fcode, 12), gid)


def km(lat1, lon1, lat2, lon2):
    dlat = lat1 - lat2
    dlon = (lon1 - lon2) * math.cos(math.radians(lat1))
    return math.hypot(dlat, dlon) * 111.2


def dedup(rows):
    """[rows] (rank, name, lat, lon, cc, area, ...) best first, without a
    namesake in the same country and province within [DEDUP_KM]."""
    kept = {}
    out = []
    for r in sorted(rows, key=lambda r: r[0]):
        lat, lon = float(r[2]), float(r[3])
        near = kept.setdefault((r[1], r[4], r[5]), [])
        if any(km(lat, lon, a, b) < DEDUP_KM for a, b in near):
            continue
        near.append((lat, lon))
        out.append(r)
    return out


_DISTRICT_WORDS = ('Gemeente ', 'Landkreis ', 'Regierungsbezirk ',
                   'Kreisfreie Stadt ', 'Kreis ', 'Politischer Bezirk ',
                   'Bezirk ', 'Provincie ', 'Province de ', 'Province du ',
                   'Province of ', 'Arrondissement de ', 'Arrondissement ')
_DISTRICT_TAILS = (' Municipality', ' Kommune', ' Kreisfreie Stadt')


def district_name(raw):
    """A GeoNames district name without the word for its kind."""
    for w in _DISTRICT_WORDS:
        if raw.startswith(w):
            raw = raw[len(w):]
    for w in _DISTRICT_TAILS:
        if raw.endswith(w):
            raw = raw[:-len(w)]
    return raw.strip()


def listed_towns(path=None):
    """The towns the app lists itself (lib/data/places.dart), per country
    code: [(name, lat, lon)]."""
    path = path or os.path.join(APP, 'lib', 'data', 'places.dart')
    out = {}
    cc = None
    with open(path, encoding='utf-8') as f:
        for line in f:
            m = re.match(r'const places([A-Z][a-z]) = <Place>\[', line)
            if m:
                cc = m.group(1).upper()
                continue
            if line.startswith('];'):
                cc = None
                continue
            m = re.match(r"\s*Place\('((?:[^'\\]|\\.)*)', (-?[\d.]+), "
                         r"(-?[\d.]+)", line)
            if cc and m:
                out.setdefault(cc, []).append(
                    (m.group(1).replace("\\'", "'"), float(m.group(2)),
                     float(m.group(3))))
    return out


def listed_alias(name, alts, cc, lat, lon, listed):
    """The name of a listed town within 10 km that this GeoNames place is
    another name of ("The Hague" -> "Den Haag"), or [name]. The app then
    shows the town once, in its own name."""
    for town, tlat, tlon in listed.get(cc, ()):
        if town != name and town in alts and km(lat, lon, tlat, tlon) < 10:
            return town
    return name


def own_name(place, lat, lon, names):
    """The village list's name of the postcode's [place] at [lat], [lon]:
    the nearest within 10 km of [names] ([(names, lat, lon, own)]) whose
    main name is [place], else whose other names hold it; else [place]."""
    best = None
    for alts, a, b, own in names:
        if place not in alts:
            continue
        d = km(lat, lon, a, b)
        if d >= 10:
            continue
        key = (alts[0] != place, d)
        if best is None or key < best[0]:
            best = (key, own)
    return best[1] if best else place


def postcode_places(rows, names=()):
    """NL.zip [rows] -> {pc4: (lat, lon, place)}. Per postcode only the
    rows of the best accuracy (GeoNames column 12; 'antwoordnummer' and
    business rows elsewhere have less), then the place most of them
    name, at the middle of those rows (update 2, audit D46: the last row
    won, so 3523 Utrecht lay on Goeree). A postcode whose middle lies more
    than 40 km from its six nearest numbers (their median) is
    left out: no answer is better than a wrong town (1234 Loosdrecht
    has one row only, in Lemiers)."""
    by = {}
    for c in rows:
        pc, lat, lon = c[1].strip(), c[9], c[10]
        if len(pc) == 4 and pc.isdigit() and lat and lon:
            acc = int(c[11]) if c[11].strip().isdigit() else 0
            by.setdefault(pc, []).append(
                (acc, c[2].strip(), float(lat), float(lon)))
    out = {}
    for pc, rs in by.items():
        best = max(r[0] for r in rs)
        rs = [r for r in rs if r[0] == best]
        count = {}
        for r in rs:
            count[r[1]] = count.get(r[1], 0) + 1
        place = min(count, key=lambda n: (-count[n], n))
        mine = [r for r in rs if r[1] == place]
        lat = sum(r[2] for r in mine) / len(mine)
        lon = sum(r[3] for r in mine) / len(mine)
        out[pc] = (lat, lon, own_name(place, lat, lon, names))
    for pc in list(out):
        lat, lon, _ = out[pc]
        near = [out[k] for k in sorted(
            (k for k in out if k != pc),
            key=lambda k: (abs(int(k) - int(pc)), k))[:6]]
        mlat = statistics.median(v[0] for v in near)
        mlon = statistics.median(v[1] for v in near)
        if km(lat, lon, mlat, mlon) > 40:
            del out[pc]
    return out


# ------------------------------------------------------------------ world
# PLACES (precision work, 27 Nov 2026): the villages of every other
# country (internal notes, step 1). Until
# then the world had only the 7,110 Natural Earth towns of
# assets/places_world.tsv (tool/world_places.py), which stays as it is.
#   python3 -I tool/places_build.py --world [--world-list cities500]
# Source: GeoNames citiesNNN.zip (CC BY 4.0, https://www.geonames.org):
# every populated place with at least NNN inhabitants or the seat of an
# admin division. Output (a new file): assets/places_world_villages.tsv
#   name, lat, lon (0.01 degree), cc, IANA time zone, plain-letters name
#   ('' when not needed), province (GeoNames admin1 name or '')
# Rules (each keeps an app lookup by name right):
#   - only countries the app knows (lib/data/world_countries.dart), not
#     the ten detailed ones;
#   - left out: city districts and historical, abandoned, destroyed or
#     religious places (as above), and STLMT (Israeli settlements; a
#     political choice for the owner, see the research doc);
#   - US, CA, AU: the name gets ", <state>" ("Ansonia, CT"): the savings
#     differ per state, and lib/data/world_savings.dart worldRegionOf reads
#     the state from that suffix. A place without a known state is left
#     out (a wrong state would give a wrong amount);
#   - a village within WORLD_TOWN_KM of a world town of the same name (or
#     one of its other names) is that town: left out (the towns are
#     rounded to 0.1 degree, and Natural Earth's middle of a city is not
#     GeoNames': Toronto lay 5.7 km apart);
#   - a village farther away with exactly a world town's name is renamed
#     "Name (Province)", else left out: the app looks some things up by
#     'cc|name' (regions, Nordic price zones), which must stay the town's;
#   - the time zone is GeoNames' own when it belongs to the country (IANA
#     zone.tab), else that of the nearest world town of the country;
#   - a village more than WORLD_MAX_KM from every world town of its
#     country is left out (a GeoNames slip, or a part far overseas whose
#     rules the app does not know).
WORLD_SKIP_CODES = ('PPLX', 'PPLH', 'PPLQ', 'PPLW', 'PPLCH', 'STLMT')
WORLD_MAX_KM = 1500.0
WORLD_TOWN_KM = 20.0
STATE_SUFFIX = ('US', 'CA', 'AU')


def fold_name(s):
    return plain(s).lower().strip()


def gc_km(lat1, lon1, lat2, lon2):
    """Great-circle distance (km); [km] above is flat and only for short
    distances."""
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dl = math.radians(lon2 - lon1)
    c = (math.sin(p1) * math.sin(p2) +
         math.cos(p1) * math.cos(p2) * math.cos(dl))
    return 6371.0 * math.acos(max(-1.0, min(1.0, c)))


def world_towns(path=None):
    """assets/places_world.tsv -> [(name, lat, lon, cc, tz, ascii,
    other names)]."""
    path = path or os.path.join(APP, 'assets', 'places_world.tsv')
    out = []
    with open(path, encoding='utf-8') as f:
        for line in f:
            if not line.strip():
                continue
            name, lat, lon, cc, tz, ascii_, other = (
                line.rstrip('\n').split('\t'))
            out.append((name, float(lat), float(lon), cc, tz, ascii_,
                        other.split('|') if other else []))
    return out


def world_country_codes(path=None):
    path = path or os.path.join(APP, 'lib', 'data', 'world_countries.dart')
    with open(path, encoding='utf-8') as f:
        return set(re.findall(r"^  '([A-Z]{2})': \[", f.read(), re.M))


def world_region_codes(path=None):
    """The region codes the app knows ('US-CA', 'AU-NSW', ...)."""
    path = path or os.path.join(APP, 'lib', 'data', 'world_regions.dart')
    with open(path, encoding='utf-8') as f:
        return set(re.findall(r"^  '([A-Z]{2}-[A-Z]{2,3})': \[", f.read(),
                              re.M))


def zone_tab(path='/usr/share/zoneinfo/zone.tab'):
    """Country code -> its IANA zones."""
    out = {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            if line.startswith('#') or not line.strip():
                continue
            cc, _, tz = line.rstrip('\n').split('\t')[:3]
            out.setdefault(cc, set()).add(tz)
    return out


def state_code(cc, a1, a1name, region_codes, names_by_cc):
    """The app's code of a US, CA or AU state ('CT'), or None."""
    if cc == 'US':
        return a1 if 'US-' + a1 in region_codes else None
    code = names_by_cc.get(cc, {}).get(fold_name(a1name))
    return code if code and cc + '-' + code in region_codes else None


def world_villages(lines, admin1, towns, countries, region_codes, zones,
                   names_by_cc, valid_tz):
    """GeoNames rows ([lines], tab-separated) -> the output lines of
    assets/places_world_villages.tsv, and a count of what was left out
    and why. [towns]: world_towns(); [names_by_cc]: per country the folded
    admin1 name -> state code (world_places.REGIONS)."""
    by_cc = {}
    town_names = {}
    for t in towns:
        by_cc.setdefault(t[3], []).append(t)
        town_names.setdefault(t[3], set()).add(t[0])
    why = {}

    def skip(reason):
        why[reason] = why.get(reason, 0) + 1

    rows = []
    for line in lines:
        c = line.split('\t')
        if len(c) < 18 or c[6] != 'P':
            continue
        gid, name, ascii_, cc, a1 = (int(c[0]), c[1].strip(), c[2], c[8],
                                     c[10])
        if cc in DETAILED or cc not in countries:
            skip('country')
            continue
        if c[7] in WORLD_SKIP_CODES:
            skip('feature ' + c[7])
            continue
        if not name or '\t' in name or '|' in name:
            skip('name')
            continue
        lat, lon = float(c[4]), float(c[5])
        own = by_cc.get(cc)
        if not own:
            skip('no world town')
            continue
        near = min(own, key=lambda t: gc_km(lat, lon, t[1], t[2]))
        if gc_km(lat, lon, near[1], near[2]) > WORLD_MAX_KM:
            skip('far')
            continue
        # The same place as a world town (its name or another name).
        alts = {fold_name(name), fold_name(ascii_)} | {
            fold_name(a) for a in c[3].split(',') if a}
        if any(km(lat, lon, t[1], t[2]) < WORLD_TOWN_KM and (
                fold_name(t[0]) in alts or fold_name(t[5]) in alts or
                any(fold_name(o) in alts for o in t[6]))
               for t in own):
            skip('world town')
            continue
        a1name = admin1.get(cc + '.' + a1, '')
        if cc in STATE_SUFFIX:
            code = state_code(cc, a1, a1name, region_codes, names_by_cc)
            if code is None:
                skip('no state')
                continue
            name = '%s, %s' % (name, code)
        if name in town_names[cc]:
            if not a1name or a1name == name:
                skip('town name')
                continue
            name = '%s (%s)' % (name, a1name)
            if name in town_names[cc]:
                skip('town name')
                continue
        tz = c[17]
        if tz not in valid_tz or (cc in zones and tz not in zones[cc]):
            tz = near[4]
        alt = ascii_ if (ascii_ and ascii_.isascii() and
                         ascii_ != plain(c[1])) else ''
        rows.append((rank(int(c[14] or 0), c[7], gid), name,
                     '%.2f' % lat, '%.2f' % lon, cc, a1name, tz, alt))
    kept = dedup(rows)
    if len(rows) > len(kept):
        why['namesake within 5 km'] = len(rows) - len(kept)
    out = ['\t'.join((r[1], r[2], r[3], r[4], r[6], r[7], r[5]))
           for r in sorted(kept, key=lambda r: (r[4], r[0]))]
    return out, why


def build_world(args):
    import zoneinfo
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import world_places  # noqa: E402 (REGIONS: state names -> codes)
    admin1 = {}
    with open(fetch(DUMP + 'admin1CodesASCII.txt'), encoding='utf-8') as f:
        for line in f:
            code, name, *_ = line.rstrip('\n').split('\t')
            admin1[code] = name
    names_by_cc = {
        cc: {fold_name(n): code for n, code in m.items()}
        for cc, m in world_places.REGIONS.items()}
    lst = args.world_list
    lines = zip_text(fetch(DUMP + lst + '.zip'), lst + '.txt').splitlines()
    out, why = world_villages(
        lines, admin1, world_towns(), world_country_codes(),
        world_region_codes(), zone_tab(), names_by_cc,
        zoneinfo.available_timezones())
    path = os.path.join(args.out_dir, 'places_world_villages.tsv')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out) + '\n')
    counts = {}
    for line in out:
        cc = line.split('\t')[3]
        counts[cc] = counts.get(cc, 0) + 1
    print('world villages', len(out), 'in', len(counts), 'countries,',
          os.path.getsize(path), 'bytes; left out:',
          dict(sorted(why.items())))
    print('largest', sorted(counts.items(), key=lambda e: -e[1])[:8])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--min-pop', type=int, default=1000,
                    help='threshold for the large countries')
    ap.add_argument('--min-pop-small', type=int, default=500,
                    help='threshold for NL, BE, LU, LI, DK (every village)')
    ap.add_argument('--all-places', action='store_true',
                    help='every populated place of the per-country dumps '
                         '(hamlets included, population ignored)')
    ap.add_argument('--out-dir', default=os.path.join(APP, 'assets'))
    ap.add_argument('--world', action='store_true',
                    help='only assets/places_world_villages.tsv: the '
                         'villages of every other country')
    ap.add_argument('--world-list', default='cities500',
                    help='the GeoNames list for --world (cities500, '
                         'cities1000, cities5000, cities15000)')
    args = ap.parse_args()
    if args.world:
        build_world(args)
        return

    admin1 = {}
    with open(fetch(DUMP + 'admin1CodesASCII.txt'), encoding='utf-8') as f:
        for line in f:
            code, name, *_ = line.rstrip('\n').split('\t')
            admin1[code] = name
    admin2 = {}
    with open(fetch(DUMP + 'admin2Codes.txt'), encoding='utf-8') as f:
        for line in f:
            code, name, *_ = line.rstrip('\n').split('\t')
            admin2[code] = district_name(name)
    listed = listed_towns()

    rows = []
    if args.all_places:
        lines = []
        for cc in DETAILED:
            lines += zip_text(fetch(DUMP + cc + '.zip', cc + '.dump.zip'),
                              cc + '.txt').splitlines()
    else:
        lines = zip_text(fetch(DUMP + 'cities500.zip'),
                         'cities500.txt').splitlines()
    # Germany's admin2 is the Regierungsbezirk (a handful per state); its
    # districts (Landkreis, kreisfreie Stadt) are admin3, named by the
    # ADM3 rows of the dump itself.
    admin3 = {}
    for line in lines:
        c = line.split('\t')
        if c[6] == 'A' and c[7] == 'ADM3' and c[8] == 'DE':
            admin3['%s.%s.%s.%s' % (c[8], c[10], c[11], c[12])] = (
                district_name(c[1]))
    # NL postcode names: the name the village list uses for that place
    # (with the app's own town names, see [listed_alias]).
    nl_names = []
    for line in lines:
        c = line.split('\t')
        if c[6] != 'P' or c[8] != 'NL':
            continue
        lat, lon = float(c[4]), float(c[5])
        alts = c[3].split(',') if c[3] else []
        own = listed_alias(c[1], alts, 'NL', lat, lon, listed)
        nl_names.append(([c[1]] + alts, lat, lon, own))
    for line in lines:
        c = line.split('\t')
        gid, name, ascii_, lat, lon, fclass, cc, a1, a2, a3, pop = (
            int(c[0]), c[1], c[2], c[4], c[5], c[6], c[8], c[10], c[11],
            c[12], int(c[14] or 0))
        if cc not in DETAILED or fclass != 'P':
            continue
        small = cc in ('NL', 'BE', 'LU', 'LI', 'DK')
        if (not args.all_places and
                pop < (args.min_pop_small if small else args.min_pop)):
            continue
        # PPLX are city districts ("Utrecht-Oost"): not a town of their own.
        # PPLH/PPLQ/PPLW/PPLCH: historical, abandoned, destroyed, religious
        # centre: nobody lives there now.
        if c[7] in ('PPLX', 'PPLH', 'PPLQ', 'PPLW', 'PPLCH'):
            continue
        if excluded(cc, admin1.get(cc + '.' + a1, ''), name):
            continue
        a, b, lo, hi = BOXES[cc]
        if not (a <= float(lat) <= b and lo <= float(lon) <= hi):
            continue
        own = listed_alias(name, c[3].split(','), cc, float(lat),
                           float(lon), listed)
        if own != name:
            name, ascii_ = own, ''
        alt = ascii_ if ascii_ and ascii_ != plain(name) else ''
        district = (admin3.get('%s.%s.%s.%s' % (cc, a1, a2, a3))
                    if cc == 'DE' else None) or admin2.get(
                        '%s.%s.%s' % (cc, a1, a2), '')
        rows.append((rank(pop, c[7], gid), name, '%.2f' % float(lat),
                     '%.2f' % float(lon), cc,
                     admin1.get(cc + '.' + a1, ''), region(cc, a1), alt,
                     district))
    kept = dedup(rows)
    # The district only where the province alone does not tell namesakes
    # apart (the file stays small).
    per_area = {}
    for r in kept:
        per_area[(r[1], r[4], r[5])] = per_area.get((r[1], r[4], r[5]), 0) + 1
    out = []
    for r in sorted(kept, key=lambda r: r[0]):
        district = r[8] if per_area[(r[1], r[4], r[5])] > 1 else ''
        out.append('\t'.join(r[1:8] + (district,)))
    vpath = os.path.join(args.out_dir, 'places_villages.tsv')
    with open(vpath, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out) + '\n')

    text = zip_text(fetch(ZIP + 'NL.zip'), 'NL.txt')
    pcs = postcode_places(csv.reader(io.StringIO(text), delimiter='\t'),
                          nl_names)
    ppath = os.path.join(args.out_dir, 'postcodes_nl.tsv')
    with open(ppath, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join('%s\t%.2f\t%.2f\t%s' % (k, *pcs[k])
                          for k in sorted(pcs)) + '\n')

    counts = {}
    for line in out:
        cc = line.split('\t')[3]
        counts[cc] = counts.get(cc, 0) + 1
    print('villages', len(out), dict(sorted(counts.items())),
          os.path.getsize(vpath), 'bytes')
    print('postcodes', len(pcs), os.path.getsize(ppath), 'bytes')


if __name__ == '__main__':
    main()
