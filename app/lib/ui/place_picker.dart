import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../config.dart';
import '../data/area_names_gen.dart';
import '../data/countries.dart';
import '../data/places.dart';
import '../data/world_countries.dart';
import '../l10n/strings.dart';
import 'announce.dart';
import 'app_icon.dart';

export '../data/places.dart' show foldForSearch;

/// Flag emoji for an ISO 3166 code; a globe when there is none. Not shown
/// in the UI any more (see [CountryBadge]); kept for the tests.
String flagOf(String? cc) {
  if (cc == null || cc.length != 2) return '🌍';
  return String.fromCharCodes(
      cc.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

/// A small neutral badge with the country code ("NL") in place of a flag:
/// flag emoji are missing on some systems (two "?" boxes on the iOS
/// simulator, 14 November 2026). A globe when there is no country. Hidden
/// from screen readers: the country name is always next to it.
class CountryBadge extends StatelessWidget {
  final String? cc;
  const CountryBadge(this.cc, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final code = cc?.toUpperCase();
    if (code == null || !RegExp(r'^[A-Z]{2}$').hasMatch(code)) {
      return ExcludeSemantics(
          child: AppIcon(Icons.public, color: scheme.onSurfaceVariant));
    }
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outline),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(code,
            maxLines: 1,
            softWrap: false,
            // Grows with large text, up to 1.5x: the code tells places
            // with the same name apart, yet must fit beside the field.
            textScaler:
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
            style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: scheme.onSurfaceVariant)),
      ),
    );
  }
}

/// Country name in the app language, or the code when unknown.
String worldCountryName(String? cc) {
  final names = worldCountryNames[cc];
  if (names == null) {
    // A town kept from one of the detailed countries.
    for (final c in Country.values) {
      if (c != Country.world && c.name.toUpperCase() == cc) {
        return S.countryName(c);
      }
    }
    return cc ?? '';
  }
  return names[appLanguage.value.index];
}

/// Folded search names per world town, made once (7000+ towns: folding
/// them on every key press made typing slow). Empty until [placesWorld]
/// is read ([loadWorldPlaces]).
List<(Place, List<String>)> get _index {
  if (!identical(_indexOf, placesWorld)) {
    _indexOf = placesWorld;
    _indexCache = [
      for (final p in placesWorld)
        (p, [
          foldForSearch(p.name),
          if (p.ascii != null) foldForSearch(p.ascii!),
          for (final n in p.otherNames ?? const <String>[]) foldForSearch(n),
        ]),
    ];
  }
  return _indexCache;
}

List<Place>? _indexOf;
List<(Place, List<String>)> _indexCache = const [];

/// The filter of a [DropdownMenu] of places or countries, without accents:
/// "Zurich" finds "Zürich", "Osterreich" "Österreich".
List<DropdownMenuEntry<T>> foldedFilter<T>(
    List<DropdownMenuEntry<T>> entries, String filter) {
  final q = foldForSearch(filter.trim());
  if (q.isEmpty) return entries;
  return [
    for (final e in entries)
      if (foldForSearch(e.label).contains(q)) e
  ];
}

/// Folded country names (app language and English) per country code.
final Map<(String, int), List<String>> _countryKeys = {};
List<String> _countryKeysOf(String? cc) {
  if (cc == null) return const [];
  final lang = appLanguage.value.index;
  return _countryKeys.putIfAbsent((cc, lang), () {
    final names = worldCountryNames[cc];
    if (names == null) return const [];
    return {foldForSearch(names[lang]), foldForSearch(names[2])}.toList();
  });
}

/// Towns in [placesWorld] whose name (or "name country") starts with
/// [query]; then towns whose name contains it. Largest towns first.
/// With [cc] only that country, and an empty query gives its largest towns.
/// Nothing before [loadWorldPlaces] has finished.
List<Place> searchWorldPlaces(String query, {int limit = 8, String? cc}) {
  final q = foldForSearch(query.trim());
  if (cc != null && q.isEmpty) {
    return [
      for (final (p, _) in _index)
        if (p.cc == cc) p
    ].take(limit).toList();
  }
  // Fixer 10 (r19): in one country one letter is enough, as the list
  // shows it in the picker; in the whole world two.
  if (q.length < (cc == null ? 2 : 1)) return const [];
  final first = <Place>[];
  final later = <Place>[];
  for (final (p, keys) in _index) {
    if (cc != null && p.cc != cc) continue;
    if (keys.any((k) => k.startsWith(q))) {
      first.add(p);
    } else if (q.contains(' ') &&
        keys.any((k) => _countryKeysOf(p.cc).any((c) => '$k $c'.startsWith(q)))) {
      first.add(p);
    } else if (later.length < limit && keys.any((k) => k.contains(q))) {
      later.add(p);
    }
    if (first.length >= limit) break;
  }
  // PLACES (precision work): with a country, its villages after its
  // towns ([worldVillagesByCc], once read), largest first; "name
  // province" finds a village by its province too.
  final villages = cc == null ? null : worldVillagesByCc[cc];
  if (villages == null || first.length >= limit) {
    return [...first, ...later].take(limit).toList();
  }
  final vKeys = worldVillageKeysByCc[cc];
  final vFirst = <Place>[], vLater = <Place>[];
  for (var i = 0; i < villages.length; i++) {
    final p = villages[i];
    final keys = vKeys != null && vKeys.length == villages.length
        ? vKeys[i]
        : [foldForSearch(p.name)];
    if (keys.any((k) => k.startsWith(q))) {
      vFirst.add(p);
    } else if (q.contains(' ') &&
        p.area != null &&
        q.startsWith(keys.first) &&
        '${keys.first} ${foldForSearch(p.area!)}'.startsWith(q)) {
      vFirst.add(p);
    } else if (vLater.length < limit && keys.any((k) => k.contains(q))) {
      vLater.add(p);
    }
    if (first.length + vFirst.length >= limit) break;
  }
  return [...first, ...vFirst, ...later, ...vLater].take(limit).toList();
}

/// The code of a detailed country ("NL"), as in the country list.
String codeOf(Country c) => c.name.toUpperCase();

/// The country behind a code from [CountryPicker]: one of the detailed
/// countries, or [Country.world] for all others.
Country countryForCode(String code) {
  for (final c in Country.values) {
    if (c != Country.world && codeOf(c) == code) return c;
  }
  return Country.world;
}

/// The country to suggest once a language is chosen: the phone's own
/// country when that language is spoken there (Nederlands on a Belgian
/// phone: België), else the language's home country. English takes any
/// phone region the app knows.
String suggestedCountryCode(AppLanguage language, String? phoneCc) {
  const spokenIn = {
    AppLanguage.nl: ['NL', 'BE', 'SR'],
    AppLanguage.de: ['DE', 'AT', 'CH', 'LI', 'LU', 'BE'],
    AppLanguage.en: ['GB', 'IE', 'AU', 'NZ', 'US', 'CA', 'ZA', 'IN', 'MT'],
    AppLanguage.fr: ['FR', 'BE', 'CH', 'LU', 'CA', 'MC'],
    AppLanguage.da: ['DK', 'GL', 'FO'],
    AppLanguage.sv: ['SE', 'FI', 'AX'],
    AppLanguage.nb: ['NO', 'SJ'],
    AppLanguage.fi: ['FI'],
    AppLanguage.et: ['EE'],
    AppLanguage.lt: ['LT'],
    AppLanguage.pl: ['PL'],
    AppLanguage.cs: ['CZ'],
    AppLanguage.hu: ['HU'],
    AppLanguage.it: ['IT', 'CH', 'SM', 'VA'],
    AppLanguage.es: [
      'ES', 'MX', 'AR', 'CO', 'CL', 'PE', 'VE', 'EC', 'GT', 'CU', 'BO',
      'DO', 'HN', 'PY', 'SV', 'NI', 'CR', 'PA', 'UY', 'PR', 'GQ', 'US',
    ],
    AppLanguage.pt: ['PT', 'AO', 'MZ', 'CV', 'GW', 'ST', 'TL', 'BR'],
    AppLanguage.ptBR: ['BR'],
    AppLanguage.el: ['GR', 'CY'],
    AppLanguage.ro: ['RO', 'MD'],
    AppLanguage.ja: ['JP'],
    AppLanguage.tr: ['TR', 'CY'],
    // Phone region first; else Saudi Arabia: the app has a savings amount
    // there (world_savings.dart) and it is the largest home-solar market
    // among the Arabic-speaking countries.
    AppLanguage.ar: [
      'SA', 'AE', 'EG', 'MA', 'DZ', 'TN', 'LY', 'SD', 'IQ', 'SY', 'JO',
      'LB', 'PS', 'KW', 'QA', 'BH', 'OM', 'YE', 'MR', 'DJ', 'KM', 'SO',
    ],
    AppLanguage.he: ['IL'],
  };
  final list = spokenIn[language] ?? const ['GB'];
  final cc = phoneCc?.toUpperCase();
  final known = cc != null &&
      (countryForCode(cc) != Country.world || worldCountryNames.containsKey(cc));
  // English is also the language of every place the app has no
  // translation for (an English phone in Thailand): there the phone's own
  // region beats Great Britain.
  return known && (list.contains(cc) || language == AppLanguage.en)
      ? cc
      : list.first;
}

/// Every country in one list, sorted by name in the app language: the ten
/// the app knows in detail and all others. No separate "other country".
class CountryPicker extends StatelessWidget {
  /// The chosen code ("NL", "JP"), or null.
  final String? code;
  final ValueChanged<String> onChanged;
  const CountryPicker({super.key, required this.code, required this.onChanged});

  static List<(String, String)> _entries() {
    final out = <(String, String)>[
      for (final c in Country.values)
        if (c != Country.world) (codeOf(c), S.countryName(c)),
      for (final cc in worldCountryNames.keys)
        (cc, worldCountryName(cc)),
    ];
    out.sort((a, b) => foldForSearch(a.$2).compareTo(foldForSearch(b.$2)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<String>(
      key: ValueKey(('land', appLanguage.value, code)),
      width: double.infinity,
      // At most 60 % of the room the keyboard leaves (as in
      // contract_fields): a phone held sideways keeps the field in view.
      menuHeight: max(160.0, min(360.0,
          (MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom) *
              0.6)),
      enableFilter: true,
      filterCallback: countryFilter,
      requestFocusOnTap: true,
      label: Text(S.land),
      trailingIcon: menuArrow(context),
      selectedTrailingIcon: menuArrow(context, open: true),
      leadingIcon:
          ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48),
              child: Center(widthFactor: 1, child: CountryBadge(code))),
      initialSelection: code,
      dropdownMenuEntries: [
        for (final (cc, name) in _entries())
          DropdownMenuEntry(
              value: cc, label: name, trailingIcon: CountryBadge(cc)),
      ],
      onSelected: (cc) {
        if (cc != null && cc != code) onChanged(cc);
      },
    );
  }
}

/// Round 6 (AD7): the filter of [CountryPicker]: the name in the app
/// language ([foldedFilter]), and also the English name, the code ("US",
/// "GB") and the short forms people type ("USA", "UK", "England",
/// "Holland"): on a first start with an English phone in Utrecht,
/// "Holland" or "Netherlands" found nothing in a Dutch list.
List<DropdownMenuEntry<String>> countryFilter(
    List<DropdownMenuEntry<String>> entries, String filter) {
  final q = foldForSearch(filter.trim());
  if (q.isEmpty) return entries;
  final alias = _countryAliases[q];
  return [
    for (final e in entries)
      if (foldForSearch(e.label).contains(q) ||
          foldForSearch(englishCountryName(e.value)).contains(q) ||
          e.value.toLowerCase() == q ||
          alias == e.value)
        e
  ];
}

/// Short forms of a country's name that are no part of its name in any
/// list ([countryFilter]), folded.
const _countryAliases = {
  'usa': 'US',
  'uk': 'GB',
  'england': 'GB',
  'scotland': 'GB',
  'wales': 'GB',
  'northern ireland': 'GB',
  'holland': 'NL',
};

/// The English name of the country with code [cc] (as the country list
/// shows it in English).
String englishCountryName(String cc) {
  for (final c in Country.values) {
    if (c != Country.world && codeOf(c) == cc) {
      return Strings.of(AppLanguage.en).countryName(c);
    }
  }
  return worldCountryNames[cc]?[AppLanguage.en.index] ?? cc;
}

/// The arrow of a [DropdownMenu], with a name for screen readers: Flutter's
/// own arrow button has none (accessibility check, 28 October 2026).
Widget menuArrow(BuildContext context, {bool open = false}) {
  final m = MaterialLocalizations.of(context);
  return AppIcon(open ? Icons.arrow_drop_up : Icons.arrow_drop_down,
      semanticLabel: open ? m.closeButtonTooltip : m.showMenuTooltip);
}

/// A town in one of the countries outside the ten detailed ones, chosen
/// with [CountryPicker]: [PlacePicker] for [Country.world].
class WorldPlacePicker extends PlacePicker {
  const WorldPlacePicker(
      {super.key,
      required super.selected,
      super.countryCode,
      required super.onSelected,
      super.privacyLine = false})
      : super(country: Country.world);
}

/// Whether [typed] reads as a postcode, not a town: it starts with a
/// digit ("3701", "3701 AB", "10115", "SW1A" does not). The town lists
/// have no postcodes (the app asks for a town, never an address).
bool looksLikePostcode(String typed) =>
    RegExp(r'^\s*\d').hasMatch(typed);

/// The towns of [country]'s own list that match [query]: names that start
/// with it first, then names that contain it; without accents. Nothing
/// for an empty query. DORP: after the towns of the list its villages
/// ([villagesByCc], once [loadVillages] has read them), largest first;
/// a village with the name of a listed town is left out, unless it lies
/// in another province (masterplan P7).
List<Place> searchCountryPlaces(Country country, String query,
    {int limit = 8}) {
  final q0 = foldForSearch(query.trim());
  if (q0.isEmpty) return const [];
  // update 4 (a50 #27): "St Gallen", "St Etienne": the short form of
  // Saint, Sankt and Sint finds the full name too.
  final qs = [
    q0,
    if (q0.startsWith('st '))
      for (final w in const ['saint', 'sankt', 'sint', 'sainte'])
        '$w${q0.substring(2)}',
  ];
  bool starts(String k) => qs.any(k.startsWith);
  bool has(String k) => qs.any(k.contains);
  final first = <Place>[], later = <Place>[];
  for (final p in country.places) {
    // update 4 (a50 #27): also by the other names of a listed town
    // ("Munich", "Bruges", "The Hague").
    final keys = [
      foldForSearch(p.name),
      for (final n in listedOtherNames[p.name] ?? const <String>[])
        foldForSearch(n),
    ];
    if (keys.any((k) => starts(k) || qs.any((x) => k.contains(' $x')))) {
      first.add(p);
    } else if (keys.any(has)) {
      later.add(p);
    }
  }
  final index = _villageIndex(country);
  // A village with exactly the typed name before longer names that start
  // with it ("Hof" in another state before "Hofheim").
  final vExact = <Place>[], vFirst = <Place>[], vLater = <Place>[];
  for (final (p, keys) in index.villages) {
    if (vExact.length >= limit) break;
    if (qs.any(keys.contains)) {
      vExact.add(p);
    } else if (vFirst.length < limit && keys.any(starts)) {
      vFirst.add(p);
    } else if (vLater.length < limit && keys.any(has)) {
      vLater.add(p);
    }
  }
  return [...first, ...vExact, ...vFirst, ...later, ...vLater]
      .take(limit)
      .toList();
}

/// The folded names of a country's villages (made once per country), the
/// names that occur more than once in it, and the province of a listed
/// town that shares its name with a village elsewhere ([listedArea]).
typedef _Villages = ({
  List<(Place, List<String>)> villages,
  Set<String> twice,
  Map<String, String> listedArea,
});

_Villages _villageIndex(Country country) {
  if (!identical(_villagesOf, villagesByCc)) {
    _villagesOf = villagesByCc;
    _villageCache.clear();
  }
  return _villageCache[country] ??= () {
    final cc = codeOf(country);
    final all = villagesByCc[cc] ?? const <Place>[];
    // Update 2 (audit D80): the search names come folded from the reading
    // isolate ([villageKeysByCc]); only test data is folded here.
    final folded = villageKeysByCc[cc];
    final keysOf = folded != null && folded.length == all.length
        ? folded
        : [
            for (final p in all)
              [foldForSearch(p.name), if (p.ascii != null) foldForSearch(p.ascii!)]
          ];
    // update 4 (a50 #27): a town with two names ("Bergen / Mons") by
    // each of them too, so its twin "Mons" is the town itself.
    final listed = {
      for (final p in country.places) ...{
        for (final part in p.name.split('/'))
          if (part.trim().isNotEmpty) foldForSearch(part.trim()): p,
        foldForSearch(p.name): p,
      },
    };
    // The villages per folded name, only for names of listed towns (their
    // twin is looked up by name, not by walking all 60,000 villages).
    final byListedName = <String, List<int>>{};
    for (var i = 0; i < all.length; i++) {
      final k = keysOf[i].first;
      if (listed.containsKey(k)) (byListedName[k] ??= []).add(i);
    }
    // Masterplan P7 (review 16, B5): a village with the name of a listed
    // town is the town itself when it lies close by (GeoNames has the
    // town too); farther away and in another province it is another
    // place, and it shows, with its province under it (and the town's
    // under the town). A listed town has no province: it takes the one
    // of its twin close by, else of the nearest village.
    const nearKm = 20.0;
    final listedArea = <String, String>{};
    String areaOf(Place town, String k) {
      String? twin;
      var bestTwin = double.infinity;
      for (final i in byListedName[k] ?? const <int>[]) {
        final v = all[i];
        if (v.area == null || v.area!.isEmpty) continue;
        final d = _km(town.lat, town.lon, v.lat, v.lon);
        if (d < nearKm && d < bestTwin) {
          bestTwin = d;
          twin = v.area;
        }
      }
      if (twin != null) return twin;
      String? area;
      var best = double.infinity;
      for (final v in all) {
        if (v.area == null || v.area!.isEmpty) continue;
        final d = _km(town.lat, town.lon, v.lat, v.lon);
        if (d < best) {
          best = d;
          area = v.area;
        }
      }
      return area ?? '';
    }

    final seen = <String>{}, twice = <String>{};
    final villages = <(Place, List<String>)>[];
    for (var i = 0; i < all.length; i++) {
      final p = all[i];
      final keys = keysOf[i];
      final k = keys.first;
      final town = listed[k];
      if (town != null) {
        final townArea = listedArea[k] ??= areaOf(town, k);
        if (townArea.isEmpty ||
            p.area == null ||
            p.area == townArea ||
            _km(town.lat, town.lon, p.lat, p.lon) < nearKm) {
          continue;
        }
        twice.add(k);
      }
      if (!seen.add(k)) twice.add(k);
      villages.add((p, keys));
    }
    listedArea.removeWhere((k, a) => a.isEmpty || !twice.contains(k));
    return (villages: villages, twice: twice, listedArea: listedArea);
  }();
}

/// About the distance in km between two places (flat: good enough for
/// places within one country).
double _km(double lat1, double lon1, double lat2, double lon2) {
  final dLat = lat1 - lat2;
  final dLon = (lon1 - lon2) * cos(lat1 * pi / 180);
  return sqrt(dLat * dLat + dLon * dLon) * 111.2;
}

Map<String, List<Place>>? _villagesOf;
final _villageCache = <Country, _Villages>{};

/// Group N (round 3): the villages (some 10 MB for the Netherlands alone,
/// more for each other country looked at) are only searched in this
/// picker, but stayed in memory for as long as the app ran. When the app
/// goes to the background, or the phone is short of memory, and no picker
/// is open, they and their folded index go ([releaseVillages]); the next
/// picker reads them again, off the UI thread.
class _VillageMemory with WidgetsBindingObserver {
  _VillageMemory._();
  static _VillageMemory? _watching;
  static int _open = 0;

  static void opened() {
    _open++;
    if (_watching == null) {
      _watching = _VillageMemory._();
      WidgetsBinding.instance.addObserver(_watching!);
    }
  }

  static void closed() => _open--;

  static void _release() {
    if (_open > 0) return;
    releaseVillages();
    _villageCache.clear();
    _villagesOf = null;
  }

  @override
  void didHaveMemoryPressure() => _release();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _release();
  }
}

/// The line under a village whose name occurs more than once in its
/// country ("Bergen": Noord-Holland, Lower Saxony, …), or under a listed
/// town that shares its name with a village in another province; null
/// otherwise.
String? villageAreaLine(Country country, Place p) {
  final index = _villageIndex(country);
  final k = foldForSearch(p.name);
  final area = p.area ?? index.listedArea[k];
  if (area == null) return null;
  if (!index.twice.contains(k)) return null;
  // Update 2 (audit D46): namesakes in one province ("Witteveen" twice in
  // Drenthe) also show their district.
  return p.district == null
      ? areaName(area)
      : '${p.district}, ${areaName(area)}';
}

/// Review 16 B1: a province or state in the language of the interface.
/// GeoNames gives them in English (also the key: DK price zone); this
/// small table gives the Dutch, German and French names (and the Danish
/// regions in Danish, the Swiss cantons in Italian too, P024-7: Ticino);
/// every other language falls back to English.
const _areaNames = <String, Map<String, String>>{
  'Carinthia': {'nl': 'Karinthië', 'de': 'Kärnten', 'fr': 'Carinthie'},
  'Lower Austria': {'nl': 'Neder-Oostenrijk', 'de': 'Niederösterreich', 'fr': 'Basse-Autriche'},
  'Upper Austria': {'nl': 'Opper-Oostenrijk', 'de': 'Oberösterreich', 'fr': 'Haute-Autriche'},
  'Styria': {'nl': 'Stiermarken', 'de': 'Steiermark', 'fr': 'Styrie'},
  'Tyrol': {'nl': 'Tirol', 'de': 'Tirol'},
  'Vienna': {'nl': 'Wenen', 'de': 'Wien', 'fr': 'Vienne'},
  'Salzburg': {'fr': 'Salzbourg'},
  'Brussels Capital': {'nl': 'Brussels Hoofdstedelijk Gewest', 'de': 'Region Brüssel-Hauptstadt', 'fr': 'Région de Bruxelles-Capitale'},
  'Flanders': {'nl': 'Vlaanderen', 'de': 'Flandern', 'fr': 'Flandre'},
  'Wallonia': {'nl': 'Wallonië', 'de': 'Wallonien', 'fr': 'Wallonie'},
  'Aargau': {'fr': 'Argovie', 'it': 'Argovia'},
  'Appenzell Ausserrhoden': {'fr': 'Appenzell Rhodes-Extérieures', 'it': 'Appenzello Esterno'},
  'Appenzell Innerrhoden': {'fr': 'Appenzell Rhodes-Intérieures', 'it': 'Appenzello Interno'},
  'Basel-City': {'nl': 'Basel-Stadt', 'de': 'Basel-Stadt', 'fr': 'Bâle-Ville', 'it': 'Basilea Città'},
  'Basel-Landschaft': {'fr': 'Bâle-Campagne', 'it': 'Basilea Campagna'},
  'Bern': {'fr': 'Berne', 'it': 'Berna'},
  'Fribourg': {'de': 'Freiburg', 'it': 'Friburgo'},
  'Geneva': {'nl': 'Genève', 'de': 'Genf', 'fr': 'Genève', 'it': 'Ginevra'},
  'Glarus': {'fr': 'Glaris', 'it': 'Glarona'},
  'Grisons': {'nl': 'Graubünden', 'de': 'Graubünden', 'fr': 'Grisons', 'it': 'Grigioni'},
  'Lucerne': {'nl': 'Luzern', 'de': 'Luzern', 'fr': 'Lucerne', 'it': 'Lucerna'},
  'Neuchâtel': {'de': 'Neuenburg'},
  'Nidwalden': {'fr': 'Nidwald', 'it': 'Nidvaldo'},
  'Obwalden': {'fr': 'Obwald', 'it': 'Obvaldo'},
  'Saint Gallen': {'nl': 'Sankt Gallen', 'de': 'St. Gallen', 'fr': 'Saint-Gall', 'it': 'San Gallo'},
  'Schaffhausen': {'fr': 'Schaffhouse', 'it': 'Sciaffusa'},
  'Schwyz': {'fr': 'Schwytz', 'it': 'Svitto'},
  'Solothurn': {'fr': 'Soleure', 'it': 'Soletta'},
  'Thurgau': {'fr': 'Thurgovie', 'it': 'Turgovia'},
  'Ticino': {'de': 'Tessin', 'fr': 'Tessin'},
  'Valais': {'nl': 'Wallis', 'de': 'Wallis', 'fr': 'Valais', 'it': 'Vallese'},
  'Vaud': {'de': 'Waadt'},
  'Zug': {'fr': 'Zoug', 'it': 'Zugo'},
  'Zurich': {'nl': 'Zürich', 'de': 'Zürich', 'fr': 'Zurich', 'it': 'Zurigo'},
  'Baden-Wurttemberg': {'nl': 'Baden-Württemberg', 'de': 'Baden-Württemberg', 'fr': 'Bade-Wurtemberg', 'en': 'Baden-Württemberg'},
  'Bavaria': {'nl': 'Beieren', 'de': 'Bayern', 'fr': 'Bavière'},
  'Brandenburg': {'fr': 'Brandebourg'},
  'Bremen': {'fr': 'Brême'},
  'Hamburg': {'fr': 'Hambourg'},
  'Hesse': {'nl': 'Hessen', 'de': 'Hessen'},
  'Lower Saxony': {'nl': 'Nedersaksen', 'de': 'Niedersachsen', 'fr': 'Basse-Saxe'},
  'Mecklenburg-Vorpommern': {'nl': 'Mecklenburg-Voor-Pommeren', 'fr': 'Mecklembourg-Poméranie-Occidentale'},
  'North Rhine-Westphalia': {'nl': 'Noordrijn-Westfalen', 'de': 'Nordrhein-Westfalen', 'fr': 'Rhénanie-du-Nord-Westphalie'},
  'Rheinland-Pfalz': {'nl': 'Rijnland-Palts', 'fr': 'Rhénanie-Palatinat', 'en': 'Rhineland-Palatinate'},
  'Saarland': {'fr': 'Sarre'},
  'Saxony': {'nl': 'Saksen', 'de': 'Sachsen', 'fr': 'Saxe'},
  'Saxony-Anhalt': {'nl': 'Saksen-Anhalt', 'de': 'Sachsen-Anhalt', 'fr': 'Saxe-Anhalt'},
  'Schleswig-Holstein': {'nl': 'Sleeswijk-Holstein'},
  'State of Berlin': {'nl': 'Berlijn', 'de': 'Berlin', 'fr': 'Berlin', 'en': 'Berlin'},
  'Thuringia': {'nl': 'Thüringen', 'de': 'Thüringen', 'fr': 'Thuringe'},
  'Capital Region': {'nl': 'Hovedstaden', 'de': 'Hovedstaden', 'fr': 'Hovedstaden', 'da': 'Region Hovedstaden'},
  'Central Jutland': {'nl': 'Midden-Jutland', 'de': 'Midtjylland', 'fr': 'Jutland-Central', 'da': 'Region Midtjylland'},
  'North Denmark': {'nl': 'Noord-Jutland', 'de': 'Nordjylland', 'fr': 'Jutland-du-Nord', 'da': 'Region Nordjylland'},
  'South Denmark': {'nl': 'Zuid-Denemarken', 'de': 'Syddanmark', 'fr': 'Danemark-du-Sud', 'da': 'Region Syddanmark'},
  'Zealand': {'nl': 'Seeland', 'de': 'Sjælland', 'fr': 'Seeland', 'da': 'Region Sjælland'},
  'Brittany': {'nl': 'Bretagne', 'de': 'Bretagne', 'fr': 'Bretagne'},
  'New Aquitaine': {'nl': 'Nouvelle-Aquitaine', 'de': 'Nouvelle-Aquitaine', 'fr': 'Nouvelle-Aquitaine', 'en': 'Nouvelle-Aquitaine'},
  'Normandy': {'nl': 'Normandië', 'de': 'Normandie', 'fr': 'Normandie'},
  'England': {'nl': 'Engeland', 'fr': 'Angleterre'},
  'Northern Ireland': {'nl': 'Noord-Ierland', 'de': 'Nordirland', 'fr': 'Irlande du Nord'},
  'Scotland': {'nl': 'Schotland', 'de': 'Schottland', 'fr': 'Écosse'},
  'Wales': {'fr': 'pays de Galles'},
  'Luxembourg': {'nl': 'Luxemburg', 'de': 'Luxemburg'},
  'North Brabant': {'nl': 'Noord-Brabant', 'de': 'Nordbrabant', 'fr': 'Brabant-Septentrional'},
  'North Holland': {'nl': 'Noord-Holland', 'de': 'Nordholland', 'fr': 'Hollande-Septentrionale'},
  'South Holland': {'nl': 'Zuid-Holland', 'de': 'Südholland', 'fr': 'Hollande-Méridionale'},
  'Friesland': {'fr': 'Frise'},
  'Gelderland': {'fr': 'Gueldre'},
  'Groningen': {'fr': 'Groningue'},
  'Limburg': {'fr': 'Limbourg'},
  'Zeeland': {'fr': 'Zélande'},
};

/// [area] (GeoNames admin1, English) as the interface language writes it.
/// A-44 T1 ([kAreaNamesAllLanguages]): after the table above, the CLDR
/// name ([cldrAreaNames]), so the other languages get theirs too.
String areaName(String area) {
  final lang = appLanguage.value.name;
  final own = _areaNames[area]?[lang];
  if (own != null) return own;
  if (!areaNamesAllLanguagesEnabled) return area;
  return cldrAreaNames[area]?[lang] ?? area;
}

/// The 4 digits of a Dutch postcode typed in full or in part ("3701",
/// "3701 AB", "3701ab"); null for anything else.
///
/// update 4 (a50 #27): also with one letter typed so far ("3701 A") and
/// with a house number after it ("3701 AB 12"): no "not found" meanwhile.
String? nlPostcodeOf(String typed) =>
    RegExp(r'^\s*([1-9]\d{3})\s*[a-zA-Z]{0,2}(\s+\d+\s*[a-zA-Z]?(-\d+)?)?\s*$')
        .firstMatch(typed)
        ?.group(1);

/// DORP: the place of a Dutch postcode ([postcodesNl], 4 digits): its
/// middle, named after the place it belongs to ([postcodeNamesNl]; update
/// 2, audit D46: the nearest point was often a hamlet or the next
/// municipality, "7964" gave Benderse, not Ansen): the listed town or
/// village of that name close by, else a listed town within its rounding
/// (6 km; GeoNames writes 's-Gravenhage for Den Haag), else that name
/// itself; without a name the nearest town or village. The province is
/// the place's own, else that of the nearest village. The postcode itself
/// is not kept. Null when the postcode is not known (or the list not read
/// yet).
Place? nlPostcodePlace(String typed) {
  final pc = nlPostcodeOf(typed);
  final at = pc == null ? null : postcodesNl[pc];
  if (at == null) return null;
  final (lat, lon) = at;
  final named = postcodeNamesNl[pc];
  final k = named == null ? null : foldForSearch(named);
  final kx = cos(lat * pi / 180);
  double dist(Place p) {
    final dx = (p.lon - lon) * kx, dy = p.lat - lat;
    return dx * dx + dy * dy;
  }

  // In degrees squared (about 111 km to the degree).
  const sameKm = 15.0, townKm = 6.0;
  const sameD = sameKm * sameKm / (111.2 * 111.2);
  const townD = townKm * townKm / (111.2 * 111.2);
  Place? best, own, town;
  String? area;
  var bestD = double.infinity,
      areaD = double.infinity,
      ownD = sameD,
      townDBest = townD;
  for (final p in Country.nl.places) {
    final d = dist(p);
    if (k != null && d < ownD && foldForSearch(p.name) == k) {
      ownD = d;
      own = p;
    }
    if (d < townDBest) {
      townDBest = d;
      town = p;
    }
    if (d < bestD) {
      bestD = d;
      best = p;
    }
  }
  // A listed town of that name wins over its GeoNames twin.
  final ownIsTown = own != null;
  final nl = villagesByCc['NL'] ?? const <Place>[];
  final nlKeys = villageKeysByCc['NL'];
  String keyOf(int i) => nlKeys != null && nlKeys.length == nl.length
      ? nlKeys[i].first
      : foldForSearch(nl[i].name);
  for (var i = 0; i < nl.length; i++) {
    final p = nl[i];
    final d = dist(p);
    if (d < bestD) {
      bestD = d;
      best = p;
    }
    // Review 16 A5: a listed town has no province; take the province of
    // the nearest village (never the word "Nederland").
    if (p.area != null && p.area!.isNotEmpty && d < areaD) {
      areaD = d;
      area = p.area;
    }
    if (!ownIsTown && k != null && d < ownD && keyOf(i) == k) {
      ownD = d;
      own = p;
    }
  }
  final pick =
      own ?? town ?? (named != null ? Place(named, lat, lon) : best);
  if (pick == null) return null;
  return Place(pick.name, lat, lon, pick.region, null, null, null, null,
      pick.area ?? area);
}

/// Five large towns to offer as tiles before anything is typed: of a
/// detailed country its [Country.largeTowns]; elsewhere the largest towns
/// of [cc] in the town list (largest first). Empty when not known (yet).
List<Place> largeTownsOf(Country country, String? cc) {
  if (country != Country.world) return country.largeTowns;
  if (cc == null) return const [];
  return searchWorldPlaces('', cc: cc, limit: 5);
}

/// The one place picker (review 6, §2.5; it was a drop-down of hundreds
/// of towns in the ten detailed countries and a search field elsewhere):
/// a round search field "Typ je plaats", the hits below it, and before
/// anything is typed five large towns as tiles. Used by the introduction
/// and by Settings.
///
/// [country] with its own town list, or [Country.world] with
/// [countryCode] (null: the whole world). [privacyLine]: the small line
/// with a lock, "Geen GPS: je kiest zelf een plaats". [notFound]: what to
/// say when nothing matches (default [Strings.geenPlaatsGevonden]).
class PlacePicker extends StatefulWidget {
  final Country country;
  final Place? selected;

  /// [Country.world] only: the country to search in; null searches the
  /// whole world.
  final String? countryCode;
  final ValueChanged<Place> onSelected;
  final bool privacyLine;
  final Widget? notFound;

  /// R5-B (user test: the hint stood twice): a standing hint under the
  /// field ("Staat jouw dorp er niet bij? …"). Hidden while [notFound]
  /// (or the line about postcodes) says the same.
  final Widget? help;

  /// Review 7, fix 6: the screen around it can put the cursor in the
  /// search field ("Kies eerst je plaats").
  final FocusNode? focusNode;
  const PlacePicker(
      {super.key,
      required this.country,
      required this.selected,
      this.countryCode,
      required this.onSelected,
      this.privacyLine = true,
      this.notFound,
      this.help,
      this.focusNode});

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  late final _ctrl = TextEditingController(text: widget.selected?.name ?? '');
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  // No town chosen (in this country) yet: the large towns at once.
  late bool _searching = _noneHere;
  bool get _world => widget.country == Country.world;
  String? get _cc => widget.countryCode;

  /// Batch UI (P013-1): how many places the list shows now, and a short
  /// wait after the last key before a screen reader hears that number
  /// (the list itself is below the field, out of its focus).
  int _shownCount = 0;
  Timer? _countTimer;

  void _sayCountSoon() {
    _countTimer?.cancel();
    _countTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted || !_searching || _shownCount == 0) return;
      announce(context, S.plaatsenGevonden(_shownCount));
    });
  }

  /// Nothing chosen that belongs to the country asked for.
  bool get _noneHere => _world
      ? widget.countryCode != null && widget.selected?.cc != widget.countryCode
      : widget.selected == null;

  @override
  void initState() {
    super.initState();
    _VillageMemory.opened();
    _focus.addListener(_onFocus);
    // The town list is read the first time a picker opens.
    if (_world && placesWorld.isEmpty) {
      loadWorldPlaces().then((_) {
        if (mounted) setState(() {});
      });
    }
    _loadVillages();
    _loadWorldVillages();
  }

  /// PLACES (precision work): the villages of the world country [_cc],
  /// read once (again when the country changes, or when a read failed and
  /// the field gets focus).
  void _loadWorldVillages() {
    final cc = _cc;
    if (!_world || cc == null) return;
    if (worldVillagesByCc.containsKey(cc) || worldVillagesLoading(cc)) return;
    loadWorldVillages(cc).then((_) {
      if (mounted) setState(() {});
    }, onError: (Object _) {});
  }

  /// DORP: the villages of this detailed country, read once (update 2,
  /// audit D80: only this country; read again when the country changes,
  /// or when a read failed and the field gets focus).
  void _loadVillages() {
    if (_world) return;
    final cc = codeOf(widget.country);
    if (villagesByCc.containsKey(cc) &&
        (widget.country != Country.nl || postcodesNl.isNotEmpty)) {
      return;
    }
    loadVillages(cc).then((_) {
      if (mounted) setState(() {});
    }, onError: (Object _) {});
  }

  /// A search left without picking a town: show the chosen town again
  /// (after a moment, so a tap on a result still counts).
  void _onFocus() {
    if (_focus.hasFocus) {
      // The hint shows.
      setState(() {});
      if (!villagesLoading) _loadVillages();
      _loadWorldVillages();
      // update 4 (a50 #27): a town list that failed to read is tried
      // again.
      if (_world && placesWorld.isEmpty && !worldPlacesLoading) {
        loadWorldPlaces().then((_) {
          if (mounted) setState(() {});
        });
      }
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted || _focus.hasFocus || !_searching) return;
      if (widget.selected == null) return;
      setState(() {
        _searching = _noneHere;
        _ctrl.text = _noneHere ? '' : widget.selected?.name ?? '';
      });
    });
  }

  @override
  void didUpdateWidget(PlacePicker old) {
    super.didUpdateWidget(old);
    if (widget.countryCode != old.countryCode) _loadWorldVillages();
    if ((widget.countryCode != old.countryCode ||
            widget.country != old.country) &&
        _noneHere) {
      _searching = true;
      _ctrl.clear();
      if (widget.country != old.country) _loadVillages();
    } else if (!_searching && !_focus.hasFocus) {
      // Also after a choice the screen did not take (a question answered
      // with no): the town that stays.
      final name = widget.selected?.name ?? '';
      if (_ctrl.text != name) _ctrl.text = name;
    }
  }

  @override
  void dispose() {
    _VillageMemory.closed();
    _countTimer?.cancel();
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _pick(Place picked) {
    // DORP: only the 0.1° cell is passed on (villages and postcodes come
    // at 0.01°), so nothing finer is kept or sent.
    final p = Place(picked.name, roundToCell(picked.lat),
        roundToCell(picked.lon), picked.region, picked.cc, picked.tz,
        picked.ascii, picked.otherNames, picked.area);
    FocusScope.of(context).unfocus();
    _countTimer?.cancel();
    setState(() {
      _searching = false;
      _ctrl.text = p.name;
    });
    // Batch UI (P013-1): the list goes and the focus with it: say which
    // place was chosen.
    announce(context, S.plaatsGekozen(p.name));
    widget.onSelected(p);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final typed = foldForSearch(_ctrl.text.trim());
    // DORP: in the Netherlands a postcode finds its place.
    final postcode = widget.country == Country.nl && _searching
        ? nlPostcodePlace(_ctrl.text)
        : null;
    final results = !_searching || typed.isEmpty
        ? const <Place>[]
        : postcode != null
            ? [postcode]
            : _world
                ? searchWorldPlaces(_ctrl.text, cc: _cc)
                : searchCountryPlaces(widget.country, _ctrl.text);
    // Still reading the town list: no "no town found" yet. In one country
    // one letter is enough; in the whole world two.
    // update 4 (a50 #27): the world's town list not read yet: the bar
    // below while it is read, "no place found" when the read failed (a
    // tap in the field tries again), never an empty field.
    final showList = _searching &&
        typed.isNotEmpty &&
        (!_world ||
            placesWorld.isEmpty ||
            _cc != null ||
            typed.length >= 2);
    // Update 2 (audit dims 39/65, low): the villages are still being
    // read: a bar, not "no place found" ("Ansen" typed at once on a slow
    // phone).
    final reading = _world
        ? placesWorld.isEmpty && worldPlacesLoading ||
            // PLACES: the country's villages are still being read.
            _cc != null && worldVillagesLoading(_cc!)
        : villagesLoading &&
            !villagesByCc.containsKey(codeOf(widget.country));
    _shownCount = showList ? results.length : 0;
    // Nothing typed: five large towns to tap.
    final tiles = _searching && typed.isEmpty
        ? largeTownsOf(widget.country, _cc)
        : const <Place>[];
    final badgeCc = _world ? selected?.cc : codeOf(widget.country);
    const round = BorderRadius.all(Radius.circular(28));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ctrl,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          // Place names: no autocorrect (it may turn a place name into
          // another word), and a capital at the start of each word.
          autocorrect: false,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: S.typJePlaats,
            hintText: S.plaatsTypHint,
            border: const OutlineInputBorder(borderRadius: round),
            enabledBorder: OutlineInputBorder(
                borderRadius: round,
                borderSide: BorderSide(color: theme.colorScheme.outline)),
            focusedBorder: OutlineInputBorder(
                borderRadius: round,
                borderSide:
                    BorderSide(color: theme.colorScheme.primary, width: 2)),
            prefixIcon: SizedBox(
              width: 48,
              child: Center(
                  child: _searching || selected == null
                      ? const AppIcon(Icons.search)
                      : CountryBadge(badgeCc)),
            ),
            helperText: _world && !_searching && selected != null
                ? worldCountryName(selected.cc)
                : null,
            // A typed name can be cleared in one tap; the same as deleting
            // it with the keyboard (the search starts again).
            suffixIcon: _ctrl.text.isEmpty
                ? null
                : IconButton(
                    key: const ValueKey('plaats_wis'),
                    tooltip: S.tariefWissen,
                    icon: const AppIcon(Icons.close),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() => _searching = true);
                      _sayCountSoon();
                      _focus.requestFocus();
                    },
                  ),
          ),
          onTap: () {
            if (!_searching) {
              _ctrl.selection =
                  TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
            }
          },
          onChanged: (_) {
            setState(() => _searching = true);
            _sayCountSoon();
          },
        ),
        // GROUP-Y (angle 243): the towns to tap belong to the field: a
        // touch on them is no touch "next to it" (on iOS that closes the
        // keyboard, and the search would end under a slow finger).
        if (tiles.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextFieldTapRegion(child: Wrap(
              key: const ValueKey('plaats_tegels'),
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in tiles)
                  OutlinedButton(
                    key: ValueKey('plaats_tegel_${p.name}'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 48)),
                    onPressed: () => _pick(p),
                    child: Text(p.name),
                  ),
              ],
            )),
          ),
        // Round 6 (AD15): a world country's towns are read the first time
        // the picker opens: the bar while they are, instead of an empty
        // space where the five towns appear a moment later.
        if (_searching &&
            typed.isEmpty &&
            _world &&
            _cc != null &&
            placesWorld.isEmpty &&
            worldPlacesLoading)
          Padding(
            key: const ValueKey('plaats_tegels_laden'),
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
            child: LinearProgressIndicator(semanticsLabel: S.winkelBezig),
          ),
        if (showList)
          if (results.isEmpty &&
              reading &&
              !(looksLikePostcode(_ctrl.text) &&
                  widget.country != Country.nl))
            Padding(
              key: const ValueKey('plaats_laden'),
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
              child: LinearProgressIndicator(semanticsLabel: S.winkelBezig),
            )
          else if (results.isEmpty)
            // Batch UI (P013-1): "Geen plaats gevonden" is said as it
            // appears.
            Semantics(
              liveRegion: true,
              child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              // R5-B (user test): a postcode gives nothing: say why, and
              // what to type instead.
              child: looksLikePostcode(_ctrl.text) &&
                      widget.country != Country.nl
                  ? Text(S.plaatsGeenPostcode,
                      key: const ValueKey('plaats_geen_postcode'))
                  // update 4 (a50 #27): Corsica is not in the app; the
                  // nearest bigger town would be one on the mainland.
                  : widget.country == Country.fr && looksCorsican(_ctrl.text)
                      ? Text(S.plaatsCorsica,
                          key: const ValueKey('plaats_corsica'))
                      : widget.notFound ?? Text(S.geenPlaatsGevonden),
            ))
          else
            TextFieldTapRegion(child: Card(
              margin: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  for (final p in results)
                    ListTile(
                      leading: CountryBadge(
                          _world ? p.cc : codeOf(widget.country)),
                      title: Text(p.name),
                      // The country is clear once it was chosen.
                      subtitle: _world && widget.countryCode == null
                          ? Text(worldCountryName(p.cc))
                          : postcode != null
                              // "3701 · Utrecht": the postcode found it.
                              ? Text(p.area == null
                                  ? nlPostcodeOf(_ctrl.text)!
                                  : '${nlPostcodeOf(_ctrl.text)} · '
                                      '${areaName(p.area!)}')
                              : !_world
                                  ? switch (
                                      villageAreaLine(widget.country, p)) {
                                      final a? => Text(a),
                                      null => null,
                                    }
                                  // PLACES: a world village's province
                                  // tells namesakes apart.
                                  : p.area == null
                                      ? null
                                      : Text(p.area!),
                      onTap: () => _pick(p),
                    ),
                ],
              ),
            )),
        if (widget.help != null && !(showList && results.isEmpty))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: widget.help,
          ),
        if (widget.privacyLine)
          Padding(
            key: const ValueKey('plaats_geen_gps'),
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AppIcon(Icons.lock_outline,
                      size: 16, color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(S.geenGpsRegel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
