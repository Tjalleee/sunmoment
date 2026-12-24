"""Weervergelijking: measured sunlight vs. what the app would have estimated.

Research tool (not part of the app). Standard library only:
    python3 -I app/tool/weer_vergelijk.py [--days 14] [--icon] [--cache DIR]

What it does
  1. Measured global horizontal irradiance (GHI) per hour from DWD 10-minute
     station data (GS_10, J/cm2 per 10 min), opendata.dwd.de, CC BY 4.0.
  2. Bright Sky (api.brightsky.dev, DWD data) hourly records for the same
     place: observed cloud cover -> the app's cloudEstimatedGhi (the same
     formula as app/lib/data/brightsky.dart). For past days Bright Sky gives
     observations, not the forecast of that time, so this is the BEST case
     for the cloud estimate (perfect cloud forecast).
  3. With --icon: today's 00 UTC run of DWD ICON-EU (regular 0.0625 deg) and
     ICON global (icosahedral) from opendata.dwd.de, ASWDIR_S + ASWDIFD_S,
     nearest grid point, against today's measurement. DWD keeps only about
     one day of runs online, so no older forecasts can be compared.
     GRIB2 with CCSDS (template 5.42) is decoded by a small pure-Python AEC
     decoder below (slow: a few minutes per global file).

Day verdict and best window follow app/lib/core/day_plan.dart without a
known capacity (surplus above a 0.4 kW base load; zonnig >= 1.5 kW for at
least an hour, wisselend >= 0.7 kW; window = longest stretch above
min(1.5, 0.6 x max surplus)). Production is a reference roof made here:
5 kWp, 35 deg south, isotropic sky, Erbs split, PR 0.85. That is an
approximation of the app's chain, used the same way for every source.
"""
import argparse
import bz2
import datetime as dt
import io
import json
import math
import os
import struct
import sys
import urllib.request
import zipfile

UA = {'User-Agent': 'weer-vergelijk research script'}
SOLAR = 'https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/10_minutes/solar'
NWP = 'https://opendata.dwd.de/weather/nwp'
STATIONS = [  # DWD id, name, lat, lon (from zehn_min_sd_Beschreibung_Stationen.txt)
    ('03631', 'Norderney', 53.7123, 7.1519),
    ('01303', 'Essen-Bredeney', 51.4041, 6.9677),
    ('15000', 'Aachen-Orsbach', 50.7983, 6.0244),
    ('02667', 'Koeln/Bonn', 50.8645, 7.1575),
    ('03098', 'Luedenscheid', 51.2452, 7.6425),
]
TZ = dt.timedelta(hours=1)  # CET in November (no DST)


def get(url, cache):
    name = os.path.join(cache, url.split('://', 1)[1].replace('/', '_').replace('?', '_').replace('&', '_'))
    if os.path.exists(name):
        return open(name, 'rb').read()
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=180) as r:
        data = r.read()
    with open(name, 'wb') as f:
        f.write(data)
    return data


# ---------------------------------------------------------------- sun / app math
def zenith_deg(t, lat, lon):
    """NOAA solar position (good to well under a degree)."""
    jd = t.timestamp() / 86400 + 2440587.5
    jc = (jd - 2451545) / 36525
    l0 = (280.46646 + jc * (36000.76983 + jc * 0.0003032)) % 360
    m = 357.52911 + jc * (35999.05029 - 0.0001537 * jc)
    e = 0.016708634 - jc * (0.000042037 + 0.0000001267 * jc)
    c = (math.sin(math.radians(m)) * (1.914602 - jc * (0.004817 + 0.000014 * jc))
         + math.sin(math.radians(2 * m)) * (0.019993 - 0.000101 * jc)
         + math.sin(math.radians(3 * m)) * 0.000289)
    om = 125.04 - 1934.136 * jc
    lam = l0 + c - 0.00569 - 0.00478 * math.sin(math.radians(om))
    eps0 = 23 + (26 + (21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60) / 60
    eps = eps0 + 0.00256 * math.cos(math.radians(om))
    decl = math.asin(math.sin(math.radians(eps)) * math.sin(math.radians(lam)))
    y = math.tan(math.radians(eps / 2)) ** 2
    eot = 4 * math.degrees(y * math.sin(2 * math.radians(l0)) - 2 * e * math.sin(math.radians(m))
                           + 4 * e * y * math.sin(math.radians(m)) * math.cos(2 * math.radians(l0))
                           - 0.5 * y * y * math.sin(4 * math.radians(l0))
                           - 1.25 * e * e * math.sin(2 * math.radians(m)))
    minutes = t.hour * 60 + t.minute + t.second / 60
    ha = (minutes + eot + 4 * lon) / 4 - 180
    cz = (math.sin(math.radians(lat)) * math.sin(decl)
          + math.cos(math.radians(lat)) * math.cos(decl) * math.cos(math.radians(ha)))
    az = math.degrees(math.atan2(math.sin(math.radians(ha)),
                                 math.cos(math.radians(ha)) * math.sin(math.radians(lat))
                                 - math.tan(decl) * math.cos(math.radians(lat)))) + 180
    return math.degrees(math.acos(max(-1, min(1, cz)))), az % 360


def cloud_estimated_ghi(zen, cloud_pct):
    """Copy of cloudEstimatedGhi in app/lib/data/brightsky.dart."""
    cz = math.cos(math.radians(zen))
    if cz <= 0.01:
        return 0.0
    clear = 1098 * cz * math.exp(-0.059 / cz)
    n = min(1.0, max(0.0, cloud_pct / 100))
    return clear * (1 - 0.75 * n ** 3.4)


def ac_kw(ghi, t_mid, lat, lon, kwp=5.0, tilt=35.0, az_panel=180.0):
    zen, az = zenith_deg(t_mid, lat, lon)
    cz = math.cos(math.radians(zen))
    if ghi <= 0 or cz <= 0.01:
        return 0.0
    doy = t_mid.timetuple().tm_yday
    g0 = 1361 * (1 + 0.033 * math.cos(2 * math.pi * doy / 365)) * cz
    kt = min(1.0, ghi / g0)
    fd = (1 - 0.09 * kt if kt <= 0.22 else
          0.9511 - 0.1604 * kt + 4.388 * kt ** 2 - 16.638 * kt ** 3 + 12.336 * kt ** 4 if kt <= 0.8 else 0.165)
    dhi = ghi * fd
    dni = (ghi - dhi) / cz
    ct = (cz * math.cos(math.radians(tilt)) + math.sin(math.radians(zen)) * math.sin(math.radians(tilt))
          * math.cos(math.radians(az - az_panel)))
    poa = max(0, dni * ct) + dhi * (1 + math.cos(math.radians(tilt))) / 2 + ghi * 0.2 * (1 - math.cos(math.radians(tilt))) / 2
    return kwp * 0.85 * poa / 1000


def plan(hours, lat, lon):
    """hours: list of (start_utc, ghi). Returns (verdict, window (start, end) local hours or None)."""
    sur = [max(0.0, ac_kw(g, t + dt.timedelta(minutes=30), lat, lon) - 0.4) for t, g in hours]
    if sum(1 for s in sur if s >= 1.5) >= 1:
        verdict = 'zonnig'
    elif sum(1 for s in sur if s >= 0.7) >= 1:
        verdict = 'wisselend'
    else:
        verdict = 'grijs'
    mx = max(sur) if sur else 0
    if mx <= 0:
        return verdict, None
    th = min(1.5, 0.6 * mx)
    best, cur = (0, -1, 0.0), None
    for i, s in enumerate(sur + [-1]):
        if s >= th:
            cur = (cur[0] + 1, cur[1], cur[2] + s) if cur else (1, i, s)
        elif cur:
            if cur[0] > best[0] or (cur[0] == best[0] and cur[2] > best[2]):
                best = cur
            cur = None
    st = hours[best[1]][0] + TZ
    return verdict, (st.hour, st.hour + best[0])


# ---------------------------------------------------------------- data sources
def measured(sid, cache, today=False):
    """{hour_start_utc: W/m2} from 10-minute GS_10 (J/cm2), stamps = end of interval."""
    url = (f'{SOLAR}/now/10minutenwerte_SOLAR_{sid}_now.zip' if today
           else f'{SOLAR}/recent/10minutenwerte_SOLAR_{sid}_akt.zip')
    z = zipfile.ZipFile(io.BytesIO(get(url, cache)))
    name = [n for n in z.namelist() if n.startswith('produkt')][0]
    sums, counts = {}, {}
    for line in z.read(name).decode('latin1').splitlines()[1:]:
        p = [x.strip() for x in line.split(';')]
        if len(p) < 5:
            continue
        t = dt.datetime.strptime(p[1], '%Y%m%d%H%M').replace(tzinfo=dt.timezone.utc)
        gs = float(p[4])
        h = (t - dt.timedelta(minutes=10)).replace(minute=0)
        counts[h] = counts.get(h, 0) + 1
        if gs < 0:  # -999 = missing
            sums[h] = None
            continue
        if sums.get(h, 0.0) is not None:
            sums[h] = sums.get(h, 0.0) + gs
    return {h: s * 1e4 / 3600 for h, s in sums.items() if s is not None and counts[h] == 6}


def brightsky(lat, lon, day, cache):
    url = (f'https://api.brightsky.dev/weather?lat={lat}&lon={lon}'
           f'&date={day.isoformat()}T00:00:00%2B01:00&last_date={(day + dt.timedelta(days=1)).isoformat()}T01:00:00%2B01:00')
    out = {}
    for r in json.loads(get(url, cache))['weather']:
        ts = dt.datetime.fromisoformat(r['timestamp']).astimezone(dt.timezone.utc) - dt.timedelta(hours=1)
        out[ts] = r
    return out


# ---------------------------------------------------------------- GRIB2 + CCSDS
class Bits:
    def __init__(self, data):
        self.d, self.p, self.acc, self.n = data, 0, 0, 0

    def get(self, k):
        while self.n < k:
            self.acc = (self.acc << 8) | (self.d[self.p] if self.p < len(self.d) else 0)
            self.p += 1
            self.n += 8
        self.n -= k
        v = (self.acc >> self.n) & ((1 << k) - 1)
        self.acc &= (1 << self.n) - 1
        return v

    def fs(self):
        z = 0
        while self.get(1) == 0:
            z += 1
        return z

    def align(self):
        self.n -= self.n % 8
        self.acc &= (1 << self.n) - 1


def aec_decode(data, count, nbits, flags, bs, rsi):
    """CCSDS 121.0-B (libaec) decoder for unsigned data, flags as in GRIB2 5.42."""
    pp, pad = flags & 8, flags & 32
    id_len = 5 if nbits > 16 else 4 if nbits > 8 else 3 if nbits > 4 else 2
    maxid = (1 << id_len) - 1
    xmax = (1 << nbits) - 1
    b = Bits(data)
    out = []
    raw = []
    while len(out) < count:
        raw.clear()
        blocks = 0
        nblocks = rsi
        while blocks < nblocks and len(raw) + len(out) < count:
            ref = 1 if (pp and blocks == 0) else 0
            i = b.get(id_len)
            if i == 0:
                if b.get(1) == 0:  # zero blocks
                    if ref:
                        raw.append(b.get(nbits))
                    z = b.fs() + 1
                    if z == 5:  # rest of segment (64 blocks) or of RSI
                        z = min(64 - blocks % 64, nblocks - blocks)
                    elif z > 5:
                        z -= 1
                    raw.extend([0] * (z * bs - ref))
                    blocks += z
                    continue
                if ref:  # second extension
                    raw.append(b.get(nbits))
                k = ref
                while k < bs:
                    m = b.fs()
                    s = int((math.isqrt(8 * m + 1) - 1) // 2)
                    d1 = m - s * (s + 1) // 2
                    if k % 2 == 0:
                        raw.append(s - d1)
                        k += 1
                    raw.append(d1)
                    k += 1
            elif i == maxid:  # uncompressed
                raw.extend(b.get(nbits) for _ in range(bs))
            else:
                k = i - 1
                if ref:
                    raw.append(b.get(nbits))
                n = bs - ref
                hi = [b.fs() for _ in range(n)]
                if k:
                    raw.extend((h << k) | b.get(k) for h in hi)
                else:
                    raw.extend(hi)
            blocks += 1
        if pad:
            b.align()
        if pp:
            last = raw[0]
            vals = [last]
            for d in raw[1:]:
                th = min(last, xmax - last)
                if d <= 2 * th:
                    last = last - ((d + 1) >> 1) if d & 1 else last + (d >> 1)
                elif th == last:
                    last = d
                else:
                    last = xmax - d
                vals.append(last)
            out.extend(vals)
        else:
            out.extend(raw)
    return out[:count]


def grib_values(blob):
    b = bz2.decompress(blob)
    p = 16
    sec5 = None
    while b[p:p + 4] != b'7777':
        ln, n = struct.unpack('>IB', b[p:p + 5])
        if n == 5:
            sec5 = b[p:p + ln]
        if n == 6 and b[p + 5] != 255:
            raise SystemExit('bitmap not supported')
        if n == 7:
            data = b[p + 5:p + ln]
        p += ln
    npts, tmpl = struct.unpack('>IH', sec5[5:11])
    if tmpl != 42:
        raise SystemExit(f'packing template {tmpl} not supported')
    r = struct.unpack('>f', sec5[11:15])[0]
    e, d = struct.unpack('>HH', sec5[15:19])
    e = -(e & 0x7fff) if e & 0x8000 else e
    d = -(d & 0x7fff) if d & 0x8000 else d
    nbits, flags, bs = sec5[19], sec5[21], sec5[22]
    rsi = struct.unpack('>H', sec5[23:25])[0]
    if nbits == 0:
        return [r / 10 ** d] * npts
    x = aec_decode(data, npts, nbits, flags, bs, rsi)
    return [(r + v * 2.0 ** e) / 10 ** d for v in x]


def icon_points(model, run, step, var, idx, cache):
    if model == 'eu':
        url = f'{NWP}/icon-eu/grib/00/{var.lower()}/icon-eu_europe_regular-lat-lon_single-level_{run}_{step:03d}_{var}.grib2.bz2'
    else:
        url = f'{NWP}/icon/grib/00/{var.lower()}/icon_global_icosahedral_single-level_{run}_{step:03d}_{var}.grib2.bz2'
    v = grib_values(get(url, cache))
    return [v[i] for i in idx]


def icon_hourly(model, run, idx, cache, steps):
    """{hour_start_utc: [ghi per station]} from 'mean since start' fields."""
    t0 = dt.datetime.strptime(run, '%Y%m%d%H').replace(tzinfo=dt.timezone.utc)
    tot = {}
    for var in ('ASWDIR_S', 'ASWDIFD_S'):
        prev = None
        for s in steps:
            cur = icon_points(model, run, s, var, idx, cache)
            if prev is not None:
                ps, pv = prev
                for k in range(len(idx)):
                    h = t0 + dt.timedelta(hours=s - 1)
                    tot.setdefault(h, [0.0] * len(idx))
                    tot[h][k] += max(0.0, s * cur[k] - ps * pv[k])
            prev = (s, cur)
            print(f'  {model} {var} +{s}h', file=sys.stderr)
    return tot


def icon_indices(model, cache, run):
    if model == 'eu':  # regular grid 23.5..70.5 N, -23.5..62.5 E, 0.0625 deg
        out = []
        for _, _, lat, lon in STATIONS:
            i = round((lat - 29.5) / 0.0625)
            j = round((lon + 23.5) / 0.0625)
            out.append(i * 1377 + j)
        return out
    base = f'{NWP}/icon/grib/00'
    clat = grib_values(get(f'{base}/clat/icon_global_icosahedral_time-invariant_{run}_CLAT.grib2.bz2', cache))
    clon = grib_values(get(f'{base}/clon/icon_global_icosahedral_time-invariant_{run}_CLON.grib2.bz2', cache))
    out = []
    for _, _, lat, lon in STATIONS:
        best, bi = 1e9, -1
        for i in range(len(clat)):
            dl = clat[i] - lat
            if -0.2 < dl < 0.2:
                dd = dl * dl + ((clon[i] - lon) * math.cos(math.radians(lat))) ** 2
                if dd < best:
                    best, bi = dd, i
        out.append(bi)
    return out


# ---------------------------------------------------------------- report
def daylight_hours(day):
    start = dt.datetime(day.year, day.month, day.day, tzinfo=dt.timezone.utc) - TZ
    return [start + dt.timedelta(hours=h) for h in range(24)]


def kwh(hours, series):
    return sum(series.get(h, 0.0) for h in hours) / 1000


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--days', type=int, default=14)
    ap.add_argument('--end', default='2026-11-13', help='last full day (local)')
    ap.add_argument('--icon', action='store_true', help='also ICON-EU vs ICON global for --icon-day')
    ap.add_argument('--icon-day', default='2026-11-14')
    ap.add_argument('--cache', default=os.path.join(os.environ.get('TMPDIR', '/tmp'), 'weer_vergelijk'))
    ap.add_argument('--json', help='write all rows here')
    a = ap.parse_args()
    os.makedirs(a.cache, exist_ok=True)
    end = dt.date.fromisoformat(a.end)
    days = [end - dt.timedelta(days=k) for k in range(a.days - 1, -1, -1)]
    rows = []
    for sid, name, lat, lon in STATIONS:
        meas = measured(sid, a.cache)
        for day in days:
            hrs = daylight_hours(day)
            if any(h not in meas for h in hrs):
                continue
            bs = brightsky(lat, lon, day, a.cache)
            est = {}
            for h in hrs:
                r = bs.get(h)
                if r is None or r.get('cloud_cover') is None:
                    est = None
                    break
                zen, _ = zenith_deg(h + dt.timedelta(minutes=30), lat, lon)
                est[h] = cloud_estimated_ghi(zen, r['cloud_cover'])
            row = {'station': name, 'day': day.isoformat(), 'meas_kwh': kwh(hrs, meas),
                   'meas_plan': plan([(h, meas[h]) for h in hrs], lat, lon)}
            if est:
                row['cloud_kwh'] = kwh(hrs, est)
                row['cloud_plan'] = plan([(h, est[h]) for h in hrs], lat, lon)
            bss = {h: bs[h]['solar'] * 1000 for h in hrs if h in bs and bs[h].get('solar') is not None}
            if len(bss) == 24:
                row['bs_solar_kwh'] = kwh(hrs, bss)
            rows.append(row)
    icon_rows = []
    if a.icon:
        day = dt.date.fromisoformat(a.icon_day)
        run = day.strftime('%Y%m%d') + '00'
        hrs = daylight_hours(day)
        steps = list(range(5, 18))  # covers 05..17 UTC, all daylight in November
        res = {}
        for model in ('eu', 'global'):
            idx = icon_indices(model, a.cache, run)
            res[model] = icon_hourly(model, run, idx, a.cache, steps)
        for k, (sid, name, lat, lon) in enumerate(STATIONS):
            meas = measured(sid, a.cache, today=True)
            if any(h not in meas for h in hrs[6:18]):
                continue
            r = {'station': name, 'day': day.isoformat(), 'meas_kwh': kwh(hrs, meas),
                 'meas_plan': plan([(h, meas.get(h, 0.0)) for h in hrs], lat, lon),
                 'meas_hourly': [round(meas.get(h, 0.0)) for h in hrs]}
            bs = brightsky(lat, lon, day, a.cache)
            est = {h: cloud_estimated_ghi(zenith_deg(h + dt.timedelta(minutes=30), lat, lon)[0],
                                          bs[h]['cloud_cover']) for h in hrs
                   if h in bs and bs[h].get('cloud_cover') is not None}
            if len(est) == 24:
                r['cloud_kwh'] = kwh(hrs, est)
                r['cloud_plan'] = plan([(h, est[h]) for h in hrs], lat, lon)
            for model in ('eu', 'global'):
                ser = {h: v[k] for h, v in res[model].items()}
                r[model + '_kwh'] = kwh(hrs, ser)
                r[model + '_plan'] = plan([(h, ser.get(h, 0.0)) for h in hrs], lat, lon)
                r[model + '_hourly'] = [round(ser.get(h, 0.0)) for h in hrs]
            icon_rows.append(r)
    out = {'retro': rows, 'icon': icon_rows}
    if a.json:
        with open(a.json, 'w') as f:
            json.dump(out, f, indent=1)
    summarize(rows, icon_rows)


def summarize(rows, icon_rows):
    def stats(pairs):
        if not pairs:
            return 'n=0'
        err = [p - m for m, p in pairs]
        mae = sum(abs(e) for e in err) / len(err)
        bias = sum(err) / len(err)
        mm = sum(m for m, _ in pairs) / len(pairs)
        return f'n={len(pairs)} MAE={mae:.3f} bias={bias:+.3f} kWh/m2 (mean measured {mm:.3f}, rel MAE {mae / mm:.0%})'

    def agree(rs, key):
        rs = [r for r in rs if key in r]
        v = sum(1 for r in rs if r[key][0] == r['meas_plan'][0])
        # The window only matters on a day the measurement calls not grey.
        sun = [r for r in rs if r['meas_plan'][0] != 'grijs']
        w = sum(1 for r in sun if r[key][0] != 'grijs' and r[key][1]
                and abs(r[key][1][0] - r['meas_plan'][1][0]) <= 1
                and abs(r[key][1][1] - r['meas_plan'][1][1]) <= 1)
        return (f'verdict same {v}/{len(rs)}; on non-grey days a window with start and end '
                f'within 1 h {w}/{len(sun)}')

    print('== Retrospective, cloudEstimatedGhi from OBSERVED cloud cover ==')
    print('cloud estimate:', stats([(r['meas_kwh'], r['cloud_kwh']) for r in rows if 'cloud_kwh' in r]))
    print('  ', agree(rows, 'cloud_plan'))
    print('Bright Sky solar (past = observation) vs DWD 10-min:',
          stats([(r['meas_kwh'], r['bs_solar_kwh']) for r in rows if 'bs_solar_kwh' in r]))
    conf = {}
    for r in rows:
        if 'cloud_plan' in r:
            k = (r['meas_plan'][0], r['cloud_plan'][0])
            conf[k] = conf.get(k, 0) + 1
    print('verdict (measured -> cloud estimate):', dict(sorted(conf.items())))
    for r in rows:
        print(f"  {r['station']:15s} {r['day']} meas {r['meas_kwh']:.2f} {r['meas_plan']}  "
              f"cloud {r.get('cloud_kwh', float('nan')):.2f} {r.get('cloud_plan')}")
    if icon_rows:
        print('== ICON 00 UTC run, same day ==')
        for m in ('eu', 'global', 'cloud'):
            print(m, stats([(r['meas_kwh'], r[m + '_kwh']) for r in icon_rows if m + '_kwh' in r]),
                  agree(icon_rows, m + '_plan'))
        for r in icon_rows:
            print(f"  {r['station']:15s} meas {r['meas_kwh']:.2f} {r['meas_plan']} eu {r['eu_kwh']:.2f} {r['eu_plan']} "
                  f"global {r['global_kwh']:.2f} {r['global_plan']} cloud {r.get('cloud_kwh', 0):.2f} {r.get('cloud_plan')}")


if __name__ == '__main__':
    main()
