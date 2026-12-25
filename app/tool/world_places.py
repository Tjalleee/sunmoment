"""Generates the world place list and country names for SunMoment.

  assets/places_world.tsv       places with country code and time zone
  lib/data/world_countries.dart country names in every app language
  lib/data/world_regions.dart   state/province of the towns in US, CA, AU,
                                IN, AE, MY, BR

Inputs (download into one folder, pass it as the first argument):
  ne_10m_populated_places.geojson  Natural Earth, public domain
    https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_populated_places.geojson
  terr_<lang>.json                 CLDR territory names, Unicode License v3
    https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json/cldr-localenames-full/main/<lang>/territories.json
    (<lang> as in CLDR_OF below: pt-PT for Portugal, pt for Brazil)

Search names: NAMEASCII (plain letters) and the Japanese and Greek names
(NAME_JA, NAME_EL), each only where it differs from the name. Korean,
Chinese and Russian (NAME_KO, NAME_ZH, NAME_RU) are left out: the app has
no such language, and each would add about 100 kB.

Time zones: Natural Earth's TIMEZONE field is often wrong (Lagos had
Europe/Athens, Prague America/Chicago). Each place gets a zone from the IANA
zone.tab of its own country: Natural Earth's zone when it belongs to that
country (old names such as Asia/Harbin mapped to the current one), otherwise
the country's zone whose main city is nearest.
Better: with the optional package timezonefinder installed (polygons from
timezone-boundary-builder, ODbL), each place gets the zone of the polygon it
lies in, when that zone belongs to its country. Otherwise the rule above.

Run from app/:  python3 -I tool/world_places.py <folder> [zoneinfo dir]
Afterwards run tool/places_build.py --world: it adds the towns' names in
the languages of their country (GeoNames) and the villages.
"""
import collections
import unicodedata
import json
import math
import os
import sys
from zoneinfo import available_timezones

# Countries with their own, hand-made list in places.dart.
# Natural Earth areas without an ISO code (ADM0_A3 -> ISO 3166 / CLDR).
NO_ISO = {'KOS': 'XK', 'SOL': 'SO', 'CYN': 'CY'}
zones_cc = {}
TZ_COUNTRY = {}

DETAILED = {'NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR', 'DK'}

# Territories with their own ISO code that Natural Earth leaves out or files
# under a detailed country (Bonaire under NL, Jersey under GB, Monaco's zone
# under FR), so the place list had no town for them (check of 1 November
# 2026). Their main town by hand: (cc, name, lat, lon, IANA zone).
EXTRA = [
    ('AI', 'The Valley', 18.2, -63.1, 'America/Anguilla'),
    ('BL', 'Gustavia', 17.9, -62.9, 'America/St_Barthelemy'),
    ('BQ', 'Kralendijk', 12.2, -68.3, 'America/Kralendijk'),
    ('BQ', 'Oranjestad (Sint Eustatius)', 17.5, -63.0, 'America/Kralendijk'),
    ('BQ', 'The Bottom', 17.6, -63.2, 'America/Kralendijk'),
    ('CC', 'West Island', -12.2, 96.8, 'Indian/Cocos'),
    ('CX', 'Flying Fish Cove', -10.4, 105.7, 'Indian/Christmas'),
    ('GG', 'Saint Peter Port', 49.5, -2.5, 'Europe/Guernsey'),
    ('JE', 'Saint Helier', 49.2, -2.1, 'Europe/Jersey'),
    ('MC', 'Monaco', 43.7, 7.4, 'Europe/Monaco'),
    ('MF', 'Marigot', 18.1, -63.1, 'America/Marigot'),
    ('MS', 'Brades', 16.8, -62.2, 'America/Montserrat'),
    ('NF', 'Kingston (Norfolk Island)', -29.1, 168.0, 'Pacific/Norfolk'),
    ('NR', 'Yaren', -0.5, 166.9, 'Pacific/Nauru'),
    ('PM', 'Saint-Pierre', 46.8, -56.2, 'America/Miquelon'),
    ('PN', 'Adamstown', -25.1, -130.1, 'Pacific/Pitcairn'),
    ('SH', 'Jamestown', -15.9, -5.7, 'Atlantic/St_Helena'),
    ('SX', 'Philipsburg', 18.0, -63.0, 'America/Lower_Princes'),
    ('VG', 'Road Town', 18.4, -64.6, 'America/Tortola'),
    ('WF', 'Mata-Utu', -13.3, -176.2, 'Pacific/Wallis'),
]
# Same order as AppLanguage in lib/l10n/language.dart.
LANGS = ['nl', 'de', 'en', 'fr', 'da', 'sv', 'nb', 'fi', 'et', 'lt', 'pl', 'cs', 'hu', 'it', 'es', 'pt', 'el', 'ro', 'ja', 'ptBR', 'tr', 'ar', 'he']
# The CLDR locale of an app language, where it differs: CLDR "pt" is the
# Portuguese of Brazil, "pt-PT" that of Portugal.
CLDR_OF = {'pt': 'pt-PT', 'ptBR': 'pt'}
# Natural Earth fields with other-script names for searching.
SCRIPT_NAMES = ['NAME_JA', 'NAME_EL']
# Round 6 (AD2): the name in the town's own language, where the app speaks
# it and Natural Earth has it, so "Praha", "Warszawa", "Milano", "Lisboa"
# or "الرياض" find their town (the list's names are English: "Prague").
# Arabic and Hebrew script for those countries; Latin-script names only
# for the countries below (Latin America's NAME_ES has vandalised entries).
# NAMEPAR (the local form) where the language has no field of its own.
LOCAL_NAME_FIELDS = {
    **{cc: 'NAME_AR' for cc in ['SA', 'AE', 'EG', 'MA', 'DZ', 'TN', 'LY',
                                'SD', 'IQ', 'SY', 'JO', 'LB', 'PS', 'KW',
                                'QA', 'BH', 'OM', 'YE']},
    'IL': 'NAME_HE', 'IT': 'NAME_IT', 'SM': 'NAME_IT', 'VA': 'NAME_IT',
    'PL': 'NAME_PL', 'PT': 'NAME_PT', 'BR': 'NAME_PT', 'ES': 'NAME_ES',
    'TR': 'NAME_TR', 'HU': 'NAME_HU', 'SE': 'NAME_SV',
    'CZ': 'NAMEPAR', 'RO': 'NAMEPAR', 'MD': 'NAMEPAR',
}


def english_name(props):
    """Round 6 (AD14): the English name (NAME_EN, from Wikidata) as a
    search name: Natural Earth's NAME has typos and old spellings
    ("Shenyeng", "Banghazi", "Irbil"), so "Shenyang", "Benghazi" or "Erbil"
    found nothing. Only letters and the usual marks (one entry had a
    playing-card sign)."""
    n = clean(props.get('NAME_EN'))
    ok = n and all(c.isalpha() or c in " -'’ʻ‘.()" or unicodedata.category(c) == 'Mn'
                   for c in n)
    return n if ok else ''


def local_name(cc, props):
    """The town's name in its own language ([LOCAL_NAME_FIELDS]), or ''."""
    field = LOCAL_NAME_FIELDS.get(cc)
    n = clean(props.get(field)) if field else ''
    # One name only: no lists ("a|b") or other towns ("x, y").
    return '' if not n or any(c in n for c in '|,;') else n


def clean(s):
    """Without invisible direction marks and outer spaces."""
    return (s or '').replace('\u200e', '').replace('\u200f', '').strip()


def q(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


def _coord(s):
    """ISO 6709 +DDMM or +DDDMM(SS) to degrees."""
    sign = -1 if s[0] == '-' else 1
    s = s[1:]
    deg_len = 2 if len(s) in (4, 6) else 3
    d, m, sec = int(s[:deg_len]), int(s[deg_len:deg_len + 2]), int(s[deg_len + 2:] or 0)
    return sign * (d + m / 60 + sec / 3600)


def load_zones(zoneinfo):
    """Country code -> [(zone, lat, lon)] from zone.tab."""
    zones = collections.defaultdict(list)
    for line in open(f'{zoneinfo}/zone.tab'):
        if line.startswith('#'):
            continue
        cc, co, tz = line.rstrip('\n').split('\t')[:3]
        i = max(co.rfind('+'), co.rfind('-'))
        zones[cc].append((tz, _coord(co[:i]), _coord(co[i:])))
    return zones


def shared_zone_countries(zoneinfo, _cache={}):
    """Zone -> every country code that keeps its clock, from zone1970.tab
    (zone.tab names one country per zone)."""
    if zoneinfo not in _cache:
        out = {}
        try:
            for line in open(f'{zoneinfo}/zone1970.tab'):
                if line.startswith('#'):
                    continue
                parts = line.rstrip('\n').split('\t')
                out[parts[2]] = set(parts[0].split(','))
        except OSError:
            pass
        _cache[zoneinfo] = out
    return _cache[zoneinfo]


try:
    from timezonefinder import TimezoneFinder
    _TF = TimezoneFinder()
except ImportError:  # the rough rule below still works
    _TF = None


def pick_zone(cc, ne_tz, lat, lon, zones, zoneinfo, _bytes={}):
    own = zones.get(cc)
    if not own:
        # No zone of its own in zone.tab (Kosovo uses Belgrade's clock):
        # the time zone polygon it lies in.
        if _TF is not None:
            return _TF.timezone_at(lat=lat, lng=lon)
        return None
    names = [z for z, _, _ in own]
    if _TF is not None:
        poly = _TF.timezone_at(lat=lat, lng=lon)
        if poly in names:
            return poly
    if ne_tz in names:
        return ne_tz
    def data(z):
        if z not in _bytes:
            try:
                _bytes[z] = open(os.path.join(zoneinfo, z), 'rb').read()
            except OSError:
                _bytes[z] = None
        return _bytes[z]
    if ne_tz and data(ne_tz):
        same = [z for z in names if data(z) == data(ne_tz)]
        if len(same) == 1:
            return same[0]
    def dist(z):
        _, zl, zo = z
        dlon = (zo - lon + 540) % 360 - 180  # across the date line too
        x = math.radians(dlon) * math.cos(math.radians((zl + lat) / 2))
        return math.hypot(x, math.radians(zl - lat))
    return min(own, key=dist)[0]


# States, provinces and territories (Natural Earth ADM1NAME -> ISO 3166-2)
# for the countries where the savings per kWh differ per region. Written
# to lib/data/world_regions.dart, apart from the place list itself.
REGIONS = {
    'US': {
        'Alabama': 'AL', 'Alaska': 'AK', 'Arizona': 'AZ', 'Arkansas': 'AR',
        'California': 'CA', 'Colorado': 'CO', 'Connecticut': 'CT',
        'Delaware': 'DE', 'District of Columbia': 'DC', 'Florida': 'FL',
        'Georgia': 'GA', 'Hawaii': 'HI', 'Idaho': 'ID', 'Illinois': 'IL',
        'Indiana': 'IN', 'Iowa': 'IA', 'Kansas': 'KS', 'Kentucky': 'KY',
        'Louisiana': 'LA', 'Maine': 'ME', 'Maryland': 'MD',
        'Massachusetts': 'MA', 'Michigan': 'MI', 'Minnesota': 'MN',
        'Mississippi': 'MS', 'Missouri': 'MO', 'Montana': 'MT',
        'Nebraska': 'NE', 'Nevada': 'NV', 'New Hampshire': 'NH',
        'New Jersey': 'NJ', 'New Mexico': 'NM', 'New York': 'NY',
        'North Carolina': 'NC', 'North Dakota': 'ND', 'Ohio': 'OH',
        'Oklahoma': 'OK', 'Oregon': 'OR', 'Pennsylvania': 'PA',
        'Rhode Island': 'RI', 'South Carolina': 'SC', 'South Dakota': 'SD',
        'Tennessee': 'TN', 'Texas': 'TX', 'Utah': 'UT', 'Vermont': 'VT',
        'Virginia': 'VA', 'Washington': 'WA', 'West Virginia': 'WV',
        'Wisconsin': 'WI', 'Wyoming': 'WY',
    },
    'CA': {
        'Alberta': 'AB', 'British Columbia': 'BC', 'Manitoba': 'MB',
        'New Brunswick': 'NB', 'Newfoundland and Labrador': 'NL',
        'Northwest Territories': 'NT', 'Nova Scotia': 'NS', 'Nunavut': 'NU',
        'Ontario': 'ON', 'Prince Edward Island': 'PE', 'Québec': 'QC',
        'Saskatchewan': 'SK', 'Yukon': 'YT',
    },
    'AU': {
        'Australian Capital Territory': 'ACT', 'New South Wales': 'NSW',
        'Northern Territory': 'NT', 'Queensland': 'QLD',
        'South Australia': 'SA', 'Tasmania': 'TAS', 'Victoria': 'VIC',
        'Western Australia': 'WA',
    },
    # Rule book, 29 November 2026 (internal notes
    # india.md and deelgebieden.md): India, the United Arab Emirates and
    # Malaysia, whose rules differ per state or emirate. Codes checked
    # against the ISO 3166-2 lists on 29 November 2026 (since the ISO change
    # of 23 November 2023: Odisha IN-OD, Chhattisgarh IN-CG, Telangana
    # IN-TS, Uttarakhand IN-UK). Natural Earth's older names (Orissa,
    # Uttaranchal) map to the current codes.
    'IN': {
        'Andaman and Nicobar': 'AN', 'Andhra Pradesh': 'AP',
        'Arunachal Pradesh': 'AR', 'Assam': 'AS', 'Bihar': 'BR',
        'Chandigarh': 'CH', 'Chhattisgarh': 'CG',
        # Dadra and Nagar Haveli and Daman and Diu (one territory since 2020).
        'Dadra and Nagar Haveli': 'DH', 'Delhi': 'DL', 'Goa': 'GA',
        'Gujarat': 'GJ', 'Haryana': 'HR', 'Himachal Pradesh': 'HP',
        'Jammu and Kashmir': 'JK', 'Jharkhand': 'JH', 'Karnataka': 'KA',
        'Kerala': 'KL', 'Ladakh': 'LA', 'Lakshadweep': 'LD',
        'Madhya Pradesh': 'MP', 'Maharashtra': 'MH', 'Manipur': 'MN',
        'Meghalaya': 'ML', 'Mizoram': 'MZ', 'Nagaland': 'NL', 'Orissa': 'OD',
        'Puducherry': 'PY', 'Punjab': 'PB', 'Rajasthan': 'RJ', 'Sikkim': 'SK',
        'Tamil Nadu': 'TN', 'Telangana': 'TS', 'Tripura': 'TR',
        'Uttar Pradesh': 'UP', 'Uttaranchal': 'UK', 'West Bengal': 'WB',
    },
    # Natural Earth has no town in Ajman: AE-AJ only once one is listed.
    'AE': {
        'Abu Dhabi': 'AZ', 'Dubay': 'DU', 'Sharjah': 'SH', 'Ajman': 'AJ',
        'Umm Al Qaywayn': 'UQ', 'Ras Al Khaymah': 'RK', 'Fujayrah': 'FU',
    },
    'MY': {
        'Johor': '01', 'Kedah': '02', 'Kelantan': '03', 'Melaka': '04',
        'Negeri Sembilan': '05', 'Pahang': '06', 'Pulau Pinang': '07',
        'Perak': '08', 'Perlis': '09', 'Selangor': '10', 'Trengganu': '11',
        'Sabah': '12', 'Sarawak': '13', 'Kuala Lumpur': '14', 'Labuan': '15',
        'Putrajaya': '16',
    },
    # Rule book, 25 December 2026: the hours of Brazil's Tarifa Branca
    # differ per distributor, so per state (ISO 3166-2). Natural Earth cuts
    # some names short at the accent ("Goi", "Maranh", "Rondinia"); its
    # four towns under "Par" are all in Pará (checked against the nearest
    # GeoNames villages).
    'BR': {
        'Acre': 'AC', 'Alagoas': 'AL', 'Amapá': 'AP', 'Amapi': 'AP',
        'Amazonas': 'AM', 'Bahia': 'BA', 'Ceará': 'CE',
        'Distrito Federal': 'DF', 'Espírito Santo': 'ES', 'Goiás': 'GO',
        'Goi': 'GO', 'Maranhão': 'MA', 'Maranh': 'MA', 'Mato Grosso': 'MT',
        'Mato Grosso do Sul': 'MS', 'Minas Gerais': 'MG', 'Pará': 'PA',
        'Par': 'PA', 'Paraíba': 'PB', 'Paraná': 'PR', 'Pernambuco': 'PE',
        'Piauí': 'PI', 'Rio de Janeiro': 'RJ', 'Rio Grande do Norte': 'RN',
        'Rio Grande do Sul': 'RS', 'Rondônia': 'RO', 'Rondinia': 'RO',
        'Roraima': 'RR', 'Santa Catarina': 'SC', 'São Paulo': 'SP',
        'Sergipe': 'SE', 'Tocantins': 'TO',
    },
}


# update 4 (a50 #29): Natural Earth slips, checked against the town's
# time zone and a map: (country, name) -> the right ADM1NAME or zone.
ADM_FIX = {
    ('AU', 'Queanbeyan'): 'New South Wales',
    ('AU', 'Echuca'): 'Victoria',
    ('AU', 'Goondiwindi'): 'Queensland',
    ('CA', 'Fort Smith'): 'Northwest Territories',
    # Rule book, 29 November 2026: checked against Natural Earth's own
    # admin-1 polygons (ne_10m_admin_1_states_provinces, point in polygon).
    # Natural Earth files the towns of Gujarat under "Dadra and Nagar
    # Haveli", and Kuala Lumpur and Putrajaya (federal territories) under
    # Selangor.
    ('IN', 'Ahmedabad'): 'Gujarat',
    ('IN', 'Surat'): 'Gujarat',
    ('IN', 'Vadodara'): 'Gujarat',
    ('IN', 'Rajkot'): 'Gujarat',
    ('IN', 'Bhavnagar'): 'Gujarat',
    ('IN', 'Gandhinagar'): 'Gujarat',
    ('IN', 'Porbandar'): 'Gujarat',
    ('IN', 'Bhuj'): 'Gujarat',
    ('IN', 'Navsari'): 'Gujarat',
    ('MY', 'Kuala Lumpur'): 'Kuala Lumpur',
    ('MY', 'Putrajaya'): 'Putrajaya',
}
TZ_FIX = {
    ('AU', 'Kaltukatjara'): 'Australia/Darwin',
}
# 25 December 2026: Natural Earth slips in where a town lies, checked
# against GeoNames (the same name and country, 26 to 150 km away):
# (country, name) -> (country, lat, lon, zone or None to keep it).
PLACE_FIX = {
    ('AR', 'Yacuíba'): ('BO', -22.0, -63.7, 'America/La_Paz'),
    ('MW', 'Mbamba Bay'): ('TZ', -11.3, 34.8, 'Africa/Dar_es_Salaam'),
    ('CL', '28 de Noviembre'): ('AR', -51.6, -72.2,
                                'America/Argentina/Rio_Gallegos'),
    ('NO', 'Bærum'): ('NO', 59.9, 10.5, None),
    ('AZ', 'Agdam'): ('AZ', 40.0, 46.9, None),
    ('CN', 'Maoming'): ('CN', 21.7, 110.9, None),
    ('CN', 'Hebi'): ('CN', 35.7, 114.3, None),
    ('CN', 'Shizuishan'): ('CN', 39.0, 106.4, None),
    ('ID', 'Langsa'): ('ID', 4.5, 98.0, None),
    ('SL', 'Koidu'): ('SL', 8.6, -11.0, None),
    ('MN', 'Darkhan'): ('MN', 49.5, 105.9, None),
    ('MZ', 'Mocuba'): ('MZ', -16.8, 37.0, None),
    ('AF', 'Bamian'): ('AF', 34.8, 67.8, None),
    ('RU', 'Kogalym'): ('RU', 62.3, 74.5, None),
    ('MZ', 'Moatize'): ('MZ', -16.1, 33.7, None),
    ('MN', 'Altai'): ('MN', 46.4, 96.3, None),
    ('ID', 'Timika'): ('ID', -4.6, 136.7, None),
    ('CN', 'Jyekundo'): ('CN', 33.0, 97.0, None),
    ('MX', 'Papasquiaro'): ('MX', 25.0, -105.4, None),
    ('AF', 'Zareh Sharan'): ('AF', 33.1, 68.8, None),
    ('AU', 'Derby'): ('AU', -17.3, 123.6, None),
    ('PE', 'Nauta'): ('PE', -4.5, -73.6, None),
    ('MW', 'Machinga'): ('MW', -15.2, 35.3, None),
    ('BR', 'Juina'): ('BR', -11.4, -58.8, None),
    ('AU', 'Wyndham'): ('AU', -15.5, 128.1, None),
    ('AR', 'Las Plumas'): ('AR', -43.7, -67.3, None),
    ('EH', 'Bir Lehlou'): ('EH', 26.3, -9.6, None),
    ('AO', 'Luiana'): ('AO', -17.5, 22.7, None),
    ('CN', 'Dulan'): ('CN', 36.4, 98.0, None),
    ('MX', 'Sierra Mojada'): ('MX', 27.3, -103.7, 'America/Monterrey'),
    ('MR', 'Magta Lajar'): ('MR', 17.5, -13.1, None),
    ('BR', 'Uruará'): ('BR', -3.7, -53.7, None),
}
# Core batch (P064-1): a misspelt name in Natural Earth: (country, name)
# -> (the town's own name, its ASCII form). Vänersborg has one n.
NAME_FIX = {
    ('SE', 'Vannersborg'): ('Vänersborg', 'Vanersborg'),
    # Round 6 (AD13): Natural Earth's NAME is a typo ("Pizen"); its
    # NAME_EN and NAMEALT have Plzeň.
    ('CZ', 'Pizen'): ('Plzeň', 'Plzen'),
}


def write_regions(out):
    """lib/data/world_regions.dart: region code -> town names."""
    by = collections.defaultdict(list)
    for r in out:
        code = REGIONS.get(r['cc'], {}).get(r['adm'])
        if code:
            by[f"{r['cc']}-{code}"].append(r['name'])
        elif r['cc'] in REGIONS:
            print('no region for', r['cc'], r['name'], repr(r['adm']))
    L = [
        "// Generated by tool/world_places.py from Natural Earth",
        "// ne_10m_populated_places (ADM1NAME; public domain).",
        "",
        "/// The state, province or territory (ISO 3166-2) of the towns in",
        "/// placesWorld, for the countries where the savings per kWh or the",
        "/// cheap hours differ per region (US, CA, AU, IN, AE, MY, BR). Names",
        "/// exactly as in placesWorld.",
        "const worldPlaceRegions = <String, List<String>>{",
    ]
    for code in sorted(by):
        L.append(f"  '{code}': [")
        line = '   '
        for n in by[code]:
            item = f" {q(n)},"
            if len(line) + len(item) > 78:
                L.append(line)
                line = '   '
            line += item
        L.append(line)
        L.append("  ],")
    L.append("};")
    open('lib/data/world_regions.dart', 'w').write('\n'.join(L) + '\n')


def main(folder, zoneinfo='/usr/share/zoneinfo'):
    d = json.load(open(f'{folder}/ne_10m_populated_places.geojson'))
    valid = available_timezones()
    zones = load_zones(zoneinfo)
    global zones_cc, TZ_COUNTRY
    zones_cc = zones
    TZ_COUNTRY = collections.defaultdict(set)
    for c, zs in zones.items():
        for z, _, _ in zs:
            TZ_COUNTRY[z].add(c)
    fixed = 0
    rows = []
    for f in d['features']:
        p = f['properties']
        cc, tz = p.get('ISO_A2'), p.get('TIMEZONE')
        # Natural Earth has no ISO code for a few areas.
        cc = NO_ISO.get(p.get('ADM0_A3'), cc)
        # Territories filed under their parent (Niue under New Zealand):
        # the time zone polygon tells the real place.
        if _TF is not None and cc not in DETAILED:
            poly = _TF.timezone_at(lat=p['LATITUDE'], lng=p['LONGITUDE'])
            own = TZ_COUNTRY.get(poly)
            # Not when the polygon's zone is shared with the town's own
            # country (zone1970.tab: Asia/Bangkok is also north Vietnam's
            # clock; Hanoi was filed under Thailand, round 6 AD1).
            if own and cc in zones_cc and poly not in [z for z, _, _ in zones_cc[cc]] and len(own) == 1 \
                    and cc not in shared_zone_countries(zoneinfo).get(poly, ()):
                cc = next(iter(own))
        if not cc or len(cc) != 2 or cc in DETAILED:
            continue
        lat, lon = p['LATITUDE'], p['LONGITUDE']
        new = pick_zone(cc, tz if tz in valid else None, lat, lon, zones, zoneinfo)
        if not new or new not in valid:
            continue
        fixed += new != tz
        tz = new
        # Some names carry invisible direction marks.
        name = clean(p.get('NAME'))
        if not name:
            continue
        other = []
        for n in [clean(p.get(field)) for field in SCRIPT_NAMES] + [local_name(cc, p), english_name(p)]:
            if n and n.lower() != name.lower() and n not in other:
                other.append(n)
        name, ascii_fix = NAME_FIX.get((cc, name), (name, None))
        rows.append(dict(name=name, cc=cc, tz=TZ_FIX.get((cc, name), tz),
                         lat=round(p['LATITUDE'], 1), lon=round(p['LONGITUDE'], 1),
                         pop=p.get('POP_MAX') or 0,
                         adm=ADM_FIX.get((cc, name),
                                         (p.get('ADM1NAME') or '').strip()),
                         ascii=ascii_fix or (p.get('NAMEASCII') or '').strip(),
                         other=other))
        move = PLACE_FIX.get((cc, name))
        if move:
            rows[-1].update(cc=move[0], lat=move[1], lon=move[2],
                            tz=move[3] or rows[-1]['tz'])
    from_ne = {r['cc'] for r in rows}
    for cc, name, lat, lon, tz in EXTRA:
        if cc in from_ne:
            continue  # Natural Earth has it now
        rows.append(dict(name=name, cc=cc, tz=tz, lat=lat, lon=lon, pop=0,
                         adm='', ascii='', other=[]))
    # Same name twice in one country: add the province or state.
    count = collections.Counter((r['cc'], r['name']) for r in rows)
    for r in rows:
        if count[(r['cc'], r['name'])] > 1 and r['adm'] and r['adm'] != r['name']:
            r['name'] = f"{r['name']} ({r['adm']})"
    seen, out = set(), []
    for r in sorted(rows, key=lambda r: -r['pop']):
        key = (r['cc'], r['name'])
        if key not in seen:
            seen.add(key)
            out.append(r)

    # A file, not Dart code: read when the town picker first opens
    # (lib/data/places.dart, worldPlacesAsset), so the app stays smaller.
    # Natural Earth ne_10m_populated_places (public domain,
    # https://www.naturalearthdata.com/). Coordinates rounded to 0.1°.
    # Largest places first. Countries with their own list (NL, BE, DE, AT,
    # CH, LI, LU, GB, FR, DK) are left out. One place per line, tab-separated:
    # name, lat, lon, cc, tz, ascii, other names joined by "|"; empty where
    # there is none.
    lines = []
    for r in out:
        # A plain-letters search name when the real name has other letters
        # ("Nam Định" is found with "nam dinh").
        ascii_name = ''
        a = r['ascii']
        if a and a.isascii() and a.lower() != r['name'].lower() and not r['name'].startswith(a + ' ('):
            ascii_name = a
        # Japanese and Greek names ("東京", "Αθήνα") for searching.
        other = [n for n in r['other'] if n.lower() != a.lower()]
        fields = [r['name'], str(r['lat']), str(r['lon']), r['cc'], r['tz'],
                  ascii_name, '|'.join(other)]
        for f in fields:
            assert '\t' not in f and '\n' not in f, f
        for n in [r['name'], ascii_name] + other:
            assert '|' not in n, n
        lines.append('\t'.join(fields))
    with open('assets/places_world.tsv', 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    write_regions(out)

    names = {}
    for l in LANGS:
        c = CLDR_OF.get(l, l)
        names[l] = json.load(open(f'{folder}/terr_{c}.json'))['main'][c]['localeDisplayNames']['territories']
    ccs = sorted({r['cc'] for r in out})
    L = [
        "// Generated by tool/world_places.py. Country names from the Unicode CLDR",
        "// (Unicode License v3, https://github.com/unicode-org/cldr-json).", "",
        "/// ISO 3166 code -> country name per language, in AppLanguage order.",
        "const worldCountryNames = <String, List<String>>{",
    ]
    for c in ccs:
        L.append(f"  '{c}': [{', '.join(q(names[l].get(c, c)) for l in LANGS)}],")
    L.append("};")
    open('lib/data/world_countries.dart', 'w').write('\n'.join(L) + '\n')
    print(len(out), 'places,', len(ccs), 'countries,', fixed, 'zones corrected')


if __name__ == '__main__':
    main(*sys.argv[1:3])
