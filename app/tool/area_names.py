"""Generates lib/data/area_names_gen.dart: the provinces, states and
regions of the ten detailed countries (GeoNames admin1, English, as in
assets/places_villages.tsv) in every app language (A-44 T1, cluster
theta, 29 Nov 2026).

Input: the CLDR subdivision names, Unicode License v3, one file per
language, downloaded into one folder (first argument):
  https://raw.githubusercontent.com/unicode-org/cldr/main/common/subdivisions/<lang>.xml
  <lang>: en and every CLDR locale in CLDR_OF below.
The hand-made table in lib/ui/place_picker.dart (review 16 B1: Dutch,
German, French, Danish) still comes first; this file fills the other
languages and the gaps. A name CLDR does not have stays English.

Second source (tester, 30 Nov 2026): CLDR takes nearly all these names
from Wikidata as "provisional". A name is only kept when it is also the
title of the area's Wikipedia article in that language (Wikipedia's own
qualifier in brackets left out, letter case ignored):
tool/area_names_wikipedia.json, the Wikipedia titles of each area's
Wikidata item (sitelinks, CC0), fetched on 30 November 2026 with this
query on https://query.wikidata.org/ (one VALUES row per ISO 3166-2 code
of AREAS, e.g. "NL-ZH"):
  SELECT ?code ?item ?lang ?text WHERE {
    VALUES ?code { ... }
    ?item wdt:P300 ?code .
    ?art schema:about ?item ; schema:name ?text ; schema:isPartOf ?site .
    ?site wikibase:wikiGroup "wikipedia" .
    BIND(LANG(?text) AS ?lang) }
("nb" reads the "no" Wikipedia, "ptBR" the "pt" one.) A CLDR name that
is not that title is left out: the app shows the English name there, as
before. That drops wrong ones ("Hasse" for Hesse, a Greek "Κάντον οφ
Ζυρίχη", Portuguese "Norte-Passo de Calais-Picardia"), and also names
that were only another fair form ("Argovia" where Wikipedia says "Cantón
de Argovia").

Run from app/:  python3 -I tool/area_names.py <folder>
"""
import json
import os
import re
import sys
import unicodedata

# Same order as AppLanguage in lib/l10n/language.dart.
LANGS = ['nl', 'de', 'en', 'fr', 'da', 'sv', 'nb', 'fi', 'et', 'lt', 'pl',
         'cs', 'hu', 'it', 'es', 'pt', 'el', 'ro', 'ja', 'ptBR', 'tr', 'ar',
         'he']
# The CLDR file of an app language, where it differs. CLDR "nb" is empty
# and inherits from "no"; "pt-PT" only overrides three names of "pt" with
# "inherit", so both Portuguese languages read "pt".
CLDR_OF = {'nb': 'no', 'ptBR': 'pt'}

# GeoNames admin1 name -> ISO 3166-2 code as CLDR writes it. Most were
# matched on the English name; the rest by hand (marked).
AREAS = {
    'Burgenland': 'at1', 'Carinthia': 'at2', 'Lower Austria': 'at3',
    'Upper Austria': 'at4', 'Salzburg': 'at5', 'Styria': 'at6',
    'Tyrol': 'at7', 'Vorarlberg': 'at8', 'Vienna': 'at9',
    'Brussels Capital': 'bebru',  # by hand
    'Flanders': 'bevlg', 'Wallonia': 'bewal',
    'Aargau': 'chag', 'Appenzell Ausserrhoden': 'char',
    'Appenzell Innerrhoden': 'chai', 'Basel-City': 'chbs',  # by hand
    'Basel-Landschaft': 'chbl', 'Bern': 'chbe', 'Fribourg': 'chfr',
    'Geneva': 'chge', 'Glarus': 'chgl', 'Grisons': 'chgr',  # by hand
    'Jura': 'chju', 'Lucerne': 'chlu', 'Neuchâtel': 'chne',
    'Nidwalden': 'chnw', 'Obwalden': 'chow',
    'Saint Gallen': 'chsg',  # by hand
    'Schaffhausen': 'chsh', 'Schwyz': 'chsz', 'Solothurn': 'chso',
    'Thurgau': 'chtg', 'Ticino': 'chti', 'Uri': 'chur', 'Valais': 'chvs',
    'Vaud': 'chvd', 'Zug': 'chzg', 'Zurich': 'chzh',
    'Baden-Wurttemberg': 'debw', 'Bavaria': 'deby', 'Brandenburg': 'debb',
    'Bremen': 'dehb', 'Hamburg': 'dehh', 'Hesse': 'dehe',
    'Lower Saxony': 'deni', 'Mecklenburg-Vorpommern': 'demv',
    'North Rhine-Westphalia': 'denw',
    'Rheinland-Pfalz': 'derp',  # by hand
    'Saarland': 'desl', 'Saxony': 'desn', 'Saxony-Anhalt': 'dest',
    'Schleswig-Holstein': 'desh',
    'State of Berlin': 'debe',  # by hand
    'Thuringia': 'deth',
    'North Denmark': 'dk81', 'Central Jutland': 'dk82',  # by hand
    'South Denmark': 'dk83',  # by hand
    'Capital Region': 'dk84', 'Zealand': 'dk85',
    'Auvergne-Rhône-Alpes': 'frara',
    'Bourgogne-Franche-Comté': 'frbfc',  # by hand
    'Brittany': 'frbre', 'Centre-Val de Loire': 'frcvl',
    'Grand Est': 'frges', 'Hauts-de-France': 'frhdf',
    'New Aquitaine': 'frnaq', 'Normandy': 'frnor',  # by hand
    'Occitanie': 'frocc', 'Pays de la Loire': 'frpdl',
    "Provence-Alpes-Côte d'Azur": 'frpac', 'Île-de-France': 'fridf',
    'England': 'gbeng', 'Northern Ireland': 'gbnir', 'Scotland': 'gbsct',
    'Wales': 'gbwls',
    'Balzers': 'li01', 'Eschen': 'li02', 'Gamprin': 'li03', 'Mauren': 'li04',
    'Planken': 'li05', 'Ruggell': 'li06', 'Schaan': 'li07',
    'Schellenberg': 'li08', 'Triesen': 'li09', 'Triesenberg': 'li10',
    'Vaduz': 'li11',
    'Capellen': 'luca', 'Clervaux': 'lucl', 'Diekirch': 'ludi',
    'Echternach': 'luec', 'Esch-sur-Alzette': 'lues', 'Grevenmacher': 'lugr',
    'Luxembourg': 'lulu', 'Mersch': 'lume', 'Redange': 'lurd',
    'Remich': 'lurm', 'Vianden': 'luvd', 'Wiltz': 'luwi',
    'Drenthe': 'nldr', 'Flevoland': 'nlfl', 'Friesland': 'nlfr',
    'Gelderland': 'nlge', 'Groningen': 'nlgr', 'Limburg': 'nlli',
    'North Brabant': 'nlnb', 'North Holland': 'nlnh', 'Overijssel': 'nlov',
    'South Holland': 'nlzh', 'Utrecht': 'nlut', 'Zeeland': 'nlze',
}


def load(folder, lang):
    path = os.path.join(folder, f'{lang}.xml')
    text = open(path, encoding='utf-8').read()
    out = {}
    for code, draft, name in re.findall(
            r'<subdivision type="([a-z0-9]+)"(?: draft="([a-z]+)")?>([^<]+)'
            r'</subdivision>', text):
        if '↑' in name:
            continue  # "inherit": the parent's name
        # Nearly all subdivision names are "provisional" in CLDR (taken
        # in from Wikidata); "unconfirmed" ones are left out.
        if draft == 'unconfirmed':
            continue
        # CLDR marks some names with a superscript digit ("Île-de-France²")
        # to tell them apart in its own tables; not part of the name.
        out[code] = re.sub(r'[²³¹⁰-⁹]+$', '',
                           name).strip()
    return out


# French regions merged in 2016 (and Centre renamed in 2015): some CLDR
# languages still have the old, provisional names. Checked by hand on 29
# November 2026; a name for these codes is kept only when it has one of
# these words (in any script it is written in).
FR_NEW = {
    'frcvl': ['Loire', 'Loira', 'Loary', 'لوار', 'הלואר'],
}
FR_OLD = re.compile(r'Alsace-|Picardie|Limousin|Languedoc')
# Single names found wrong by hand (29 Nov 2026): (code, language).
# Finnish "Mullerthal" is a landscape, not the canton of Echternach.
WRONG = {('luec', 'fi')}


def tidy(code, name):
    """[name] without Wikipedia leftovers, or None when it cannot be used."""
    if ':' in name:
        return None  # "Category:..." (a Wikipedia page, not a name)
    # "Genebra (cantão)", "Limburg, Hollanda": the qualifier is not shown
    # elsewhere either (the country is on the screen already).
    name = re.sub(r'\s*\([^)]*\)$', '', name)
    name = name.split(',')[0].strip()
    if code in FR_NEW and not any(w in name for w in FR_NEW[code]):
        return None
    if code.startswith('fr') and FR_OLD.search(name):
        return None
    return name or None


def same(a, b):
    """Whether [a] and [b] are one name: Unicode NFC, one apostrophe and
    geresh, Wikipedia's qualifier in brackets left out, case ignored."""
    def norm(x):
        x = unicodedata.normalize('NFC', x)
        x = x.replace('\u2019', "'").replace('\u05f3', "'").replace('\u00a0', ' ')
        x = re.sub(r'\s*\([^)]*\)$', '', x)
        return x.strip().casefold()
    return norm(a) == norm(b)


def q(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


def build(folder, villages_tsv, wikipedia):
    seen = set()
    for line in open(villages_tsv, encoding='utf-8'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) > 4 and parts[4]:
            seen.add(parts[4])
    missing = sorted(seen - set(AREAS))
    if missing:
        raise SystemExit(f'areas without a CLDR code: {missing}')
    names = {lang: load(folder, CLDR_OF.get(lang, lang))
             for lang in LANGS if lang != 'en'}
    titles = json.load(open(wikipedia, encoding='utf-8'))
    rows = []
    for area in sorted(seen):
        code = AREAS[area]
        per = {}
        for lang in LANGS:
            if lang == 'en':
                continue
            n = names[lang].get(code)
            n = tidy(code, n) if n and (code, lang) not in WRONG else None
            wiki = titles.get(code, {}).get('titles', {}).get(lang, [])
            if n and not any(same(n, t) for t in wiki):
                n = None  # no second source: the English name stays
            if n and n != area:
                per[lang] = n
        if per:
            rows.append((area, code, per))
    return rows


def write(rows, out):
    lines = [
        '// Generated by tool/area_names.py (A-44 T1, 29 Nov 2026). Do not edit.',
        '// Province, state and region names from the Unicode CLDR',
        '// subdivisions (Unicode License v3, https://cldr.unicode.org/), each',
        '// one also the title of its Wikipedia article in that language',
        '// (tool/area_names_wikipedia.json, 30 Nov 2026).',
        '',
        '/// GeoNames admin1 name (English) -> its name per app language',
        '/// (AppLanguage.name), only where CLDR writes it otherwise.',
        'const cldrAreaNames = <String, Map<String, String>>{',
    ]
    for area, code, per in rows:
        body = ', '.join(f'{q(k)}: {q(v)}' for k, v in per.items())
        lines.append(f'  // {code}')
        lines.append(f'  {q(area)}: {{{body}}},')
    lines.append('};')
    open(out, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    app = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    rows = build(sys.argv[1], os.path.join(app, 'assets', 'places_villages.tsv'),
                 os.path.join(app, 'tool', 'area_names_wikipedia.json'))
    write(rows, os.path.join(app, 'lib', 'data', 'area_names_gen.dart'))
    print(len(rows), 'areas')
