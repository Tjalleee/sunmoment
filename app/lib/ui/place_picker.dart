import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../config.dart';
import '../data/area_names_gen.dart';
import '../data/countries.dart';
import '../data/places.dart';
import '../data/world_countries.dart';
import '../data/world_savings.dart' show worldRegionOf;
import '../l10n/strings.dart';
import 'icon_scale.dart';
import 'whole_words.dart';
import 'announce.dart';
import 'app_icon.dart';
import 'lazy_menu.dart';
import 'place_query.dart';

export '../data/places.dart' show foldForSearch;
export 'place_query.dart' show isNameOf, looksLikePostcode;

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
    // Folded by the reading isolate; only a test's own towns here.
    final folded = placesWorldKeys;
    final keys = folded.length == placesWorld.length
        ? folded
        : worldTownKeys(placesWorld);
    _indexCache = [
      for (var i = 0; i < keys.length; i++) (placesWorld[i], keys[i]),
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

/// How well a town with the folded names [keys] fits [q]: 0 the name
/// itself, 1 a name that starts with it, 2 a later word that does, 3 a
/// name that contains it, 4 not. A state behind the name ("paris tx")
/// does not make "paris" less exact ([suffixed]), nor does the "city" or
/// "ward" of a Japanese, Chinese or Korean name ("横浜市").
int _fit(List<String> keys, String q, {bool suffixed = false}) {
  var best = 4;
  for (final k in keys) {
    if (k.startsWith(q)) {
      if (k.length == q.length ||
          (suffixed && k.lastIndexOf(' ') == q.length) ||
          (k.length == q.length + 1 && _cityMark.hasMatch(k))) {
        return 0;
      }
      best = 1;
    } else if (best > 2 && k.contains(q)) {
      best = k.contains(' $q') ? 2 : 3;
    }
  }
  return best;
}

/// The folded query [q] without the word for "city" around it, only when
/// [q] itself finds nothing with [search]: a Japanese name with its "city"
/// or "ward" behind it, "Kota Semarang", "Dubai City".
List<Place> _withoutCityWord(
    String q, int limit, List<Place> Function(String, int) search) {
  final bare = q.length > 2 && _cityMark.hasMatch(q)
      ? q.substring(0, q.length - 1)
      : q.replaceFirst(_cityWord, '');
  if (bare == q || bare.length < 2 || search(q, 1).isNotEmpty) return const [];
  return search(bare, limit);
}

/// "City", "ward", "town" or "village" behind a Japanese, Chinese or
/// Korean name.
final _cityMark = RegExp(r'[市区區町村县縣시군구]$');

/// The word for "city" people put with a name: "Kota Semarang", "Ciudad
/// de Bacolod", "Dubai City".
final _cityWord = RegExp(
    r'^(kota|kabupaten|city of|ciudad de|cidade de|dakbayan sa|lungsod ng) | city$');

final _stateBehind = RegExp(r'[(,]');

String _squash(String s) => s.replaceAll(' ', '');

/// Whether [a] and [b] differ by one slip of the finger: one letter
/// more, less or other, or two letters swapped.
bool _oneSlip(String a, String b) {
  if ((a.length - b.length).abs() > 1) return false;
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  if (a.length > b.length) return a.substring(i + 1) == b.substring(i);
  if (a.length < b.length) return a.substring(i) == b.substring(i + 1);
  if (i >= a.length - 1) return true;
  return a.substring(i + 1) == b.substring(i + 1) ||
      (a[i] == b[i + 1] &&
          a[i + 1] == b[i] &&
          a.substring(i + 2) == b.substring(i + 2));
}

/// The last tries for a folded query [q] that [searchAllForms] does not
/// find either: "aa" for one a, the name without spaces ("Kotelnich" for
/// "Kotel'nich"), the name before a region the town does not carry
/// ("kochi kerala"; [areas]: the region's names, empty: not known), and
/// last a name one slip away. [all]: every town of the country with its
/// folded names.
List<Place> _lastTries(String q, int limit,
    Iterable<(Place, List<String>)> all, Iterable<String> Function(Place) areas) {
  if (q.length < 3) return const [];
  final oneA = q.replaceAll('aa', 'a');
  if (oneA != q) {
    final hits = [
      for (final (p, keys) in all)
        if (keys.any((k) => k.startsWith(oneA))) p
    ];
    if (hits.isNotEmpty) return hits.take(limit).toList();
  }
  final sq = _squash(q);
  // Only a name with a space is written anew: this walks every village
  // (77,000 in Germany) for each letter typed after a slip.
  final glued = sq.length != q.length;
  final squashed = [
    for (final (p, keys) in all)
      if (keys.any((k) => k.contains(' ')
          ? k.codeUnitAt(0) == sq.codeUnitAt(0) && _squash(k).startsWith(sq)
          : glued && k.startsWith(sq)))
        p
  ];
  if (squashed.isNotEmpty) return squashed.take(limit).toList();
  final named = _byRegion(q, limit, all, areas);
  if (named.isNotEmpty) return named;
  // One slip: from five letters on, and the first letter is right. A
  // state behind the name ("Springfield (Illinois)") does not count.
  if (q.length < 5) return const [];
  final letter = q.codeUnitAt(0);
  bool near(Place p, String k) {
    if (k.isEmpty || k.codeUnitAt(0) != letter) return false;
    final cut = p.name.indexOf(_stateBehind);
    final bare = cut > 0 && k.length > cut ? k.substring(0, cut).trim() : k;
    return bare.isNotEmpty && _oneSlip(bare, q);
  }

  return [
    for (final (p, keys) in all)
      if (keys.any((k) => near(p, k))) p
  ].take(limit).toList();
}

/// A town by the first words of [q], the rest a region: only exact names,
/// those known to lie in that region first.
List<Place> _byRegion(
    String q,
    int limit,
    Iterable<(Place, List<String>)> all,
    Iterable<String> Function(Place) areas) {
  for (var i = q.lastIndexOf(' '); i > 1; i = q.lastIndexOf(' ', i - 1)) {
    final name = q.substring(0, i), rest = q.substring(i + 1);
    final sure = <Place>[], maybe = <Place>[];
    for (final (p, keys) in all) {
      if (_fit(keys, name, suffixed: p.name.contains(', ')) != 0) continue;
      final known = areas(p);
      if (known.any((a) => foldForSearch(a).startsWith(rest))) sure.add(p);
      if (known.isEmpty) maybe.add(p);
    }
    if (sure.isNotEmpty) return sure.take(limit).toList();
    if (maybe.isNotEmpty) return maybe.take(limit).toList();
  }
  return const [];
}

/// Towns in [placesWorld] whose name (or "name country") starts with
/// [query]; then towns whose name contains it. Largest towns first.
/// With [cc] only that country, and an empty query gives its largest towns.
/// Nothing before [loadWorldPlaces] has finished.
///
/// The other ways to write a town ([searchAllForms]) only within one
/// country: in the whole world too many towns share a name.
List<Place> searchWorldPlaces(String query, {int limit = 8, String? cc}) {
  final q = foldForSearch(query.trim());
  if (cc == null || q.isEmpty) return _searchWorld(q, limit, cc);
  List<Place> search(String q, int n) => _searchWorld(q, n, cc);
  Iterable<String> areas(Place p) => _areasOf(cc, p);
  final cityWord = _withoutCityWord(q, limit, search);
  if (cityWord.isNotEmpty) return cityWord;
  final hits = searchAllForms(query, limit, search, areas);
  if (hits.isNotEmpty) return hits;
  return _lastTries(q, limit, _worldTownsAndVillages(cc), areas);
}

/// The towns of [cc] and then its villages, with their folded names.
Iterable<(Place, List<String>)> _worldTownsAndVillages(String cc) sync* {
  for (final e in _index) {
    if (e.$1.cc == cc) yield e;
  }
  final villages = worldVillagesByCc[cc] ?? const <Place>[];
  final keys = worldVillageKeysByCc[cc];
  for (var i = 0; i < villages.length; i++) {
    yield (
      villages[i],
      keys != null && keys.length == villages.length
          ? keys[i]
          : [foldForSearch(villages[i].name)]
    );
  }
}

/// The region of [p] in country [cc]: its name and its code ("tx");
/// empty when the app does not know it.
List<String> _areasOf(String cc, Place p) {
  final code = worldRegionOf(cc, p.name, p.area)?.substring(3).toLowerCase();
  return [?(p.area ?? (code == null ? null : _areaOfCode(cc, code))), ?code];
}

/// The name of the state [code] ("tx") of [cc], from its villages.
String? _areaOfCode(String cc, String code) {
  if (!identical(_codeAreasOf, worldVillagesByCc)) {
    _codeAreasOf = worldVillagesByCc;
    _codeAreas.clear();
  }
  final names = _codeAreas[cc] ??= {
    for (final v in worldVillagesByCc[cc] ?? const <Place>[])
      if (v.area != null)
        if (worldRegionOf(cc, v.name, v.area) case final r?)
          r.substring(3).toLowerCase(): v.area!,
  };
  return names[code];
}

Map<String, List<Place>>? _codeAreasOf;
final _codeAreas = <String, Map<String, String>>{};

List<Place> _searchWorld(String q, int limit, String? cc) {
  if (cc != null && q.isEmpty) {
    return [
      for (final (p, _) in _index)
        if (p.cc == cc) p
    ].take(limit).toList();
  }
  // Fixer 10 (r19): in one country one letter is enough, as the list
  // shows it in the picker; in the whole world two.
  if (q.length < (cc == null ? 2 : 1)) return const [];
  // Per fit (0 to 3): the towns, and with a country its villages.
  final towns = [for (var i = 0; i < 4; i++) <Place>[]];
  for (final (p, keys) in _index) {
    if (cc != null && p.cc != cc) continue;
    var fit = _fit(keys, q);
    if (fit > 1 &&
        q.contains(' ') &&
        keys.any(
            (k) => _countryKeysOf(p.cc).any((c) => '$k $c'.startsWith(q)))) {
      fit = 1;
    }
    if (fit < 4 && towns[fit].length < limit) towns[fit].add(p);
  }
  // PLACES (precision work): with a country, its villages after its
  // towns ([worldVillagesByCc], once read), largest first; "name
  // province" finds a village by its province too.
  final villages = cc == null ? null : worldVillagesByCc[cc];
  final out = [for (var i = 0; i < 4; i++) <Place>[]];
  if (villages != null) {
    final vKeys = worldVillageKeysByCc[cc];
    final known = vKeys != null && vKeys.length == villages.length;
    for (var i = 0; i < villages.length; i++) {
      final p = villages[i];
      final keys = known ? vKeys[i] : [foldForSearch(p.name)];
      var fit = _fit(keys, q, suffixed: p.name.contains(', '));
      if (fit > 1 &&
          q.contains(' ') &&
          p.area != null &&
          keys.any((k) =>
              q.startsWith(k) &&
              '$k ${foldForSearch(p.area!)}'.startsWith(q))) {
        fit = 1;
      }
      if (fit < 4 && out[fit].length < limit) out[fit].add(p);
      if (out[0].length >= limit) break;
    }
  }
  // The typed name itself first, a few villages of that name before the
  // towns whose name only starts with it ("Hof" before "Hofheim").
  final exact = out[0];
  return [
    ...towns[0],
    ...exact.take(3),
    ...towns[1],
    ...exact.skip(3),
    ...out[1],
    ...towns[2],
    ...out[2],
    ...towns[3],
    ...out[3],
  ].take(limit).toList();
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

  /// The list per language: sorting 250 folded names on every build (each
  /// key typed in the introduction) was work for nothing.
  static final _sorted = <AppLanguage, List<(String, String)>>{};
  static List<(String, String)> _entries() =>
      _sorted[appLanguage.value] ??= _sortedNames();

  static List<(String, String)> _sortedNames() {
    final out = <(String, String)>[
      for (final c in Country.values)
        if (c != Country.world) (codeOf(c), S.countryName(c)),
      for (final cc in worldCountryNames.keys)
        (cc, worldCountryName(cc)),
    ];
    // Each name is folded once, not twice per comparison.
    final keys = {for (final (cc, n) in out) cc: foldForSearch(n)};
    out.sort((a, b) => keys[a.$1]!.compareTo(keys[b.$1]!));
    return out;
  }

  static final _menuRows = <AppLanguage, List<LazyMenuRow>>{};
  static List<LazyMenuRow> _rows() => _menuRows[appLanguage.value] ??= [
        for (final (cc, name) in _entries())
          DropdownMenuEntry(
              value: cc,
              label: name,
              labelWidget: WholeWords(child: Text(name)),
              trailingIcon: CountryBadge(cc)),
      ];

  @override
  Widget build(BuildContext context) {
    return LazyMenu(
      key: ValueKey(('land', appLanguage.value, code)),
      // At most 60 % of the room the keyboard leaves (as in
      // contract_fields): a phone held sideways keeps the field in view.
      menuHeight: max(160.0, min(360.0,
          (MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom) *
              0.6)),
      filter: countryFilter,
      label: Text(S.land),
      leading:
          ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48),
              child: Center(widthFactor: 1, child: CountryBadge(code))),
      selected: code,
      rows: _rows(),
      onSelected: (cc) {
        if (cc != code) onChanged(cc);
      },
    );
  }
}

/// Round 6 (AD7): the filter of [CountryPicker]: the name in the app
/// language ([foldedFilter]), and also the English name, the code ("US",
/// "GB") and the short forms people type ("USA", "UK", "England",
/// "Holland"): on a first start with an English phone in Utrecht,
/// "Holland" or "Netherlands" found nothing in a Dutch list.
///
/// A code or short form comes first ("US" is the United States, not
/// Australia), and a name no other rule finds is looked up in every
/// language of the app: "Schweiz" or "Polska" typed on a Dutch phone.
List<DropdownMenuEntry<String>> countryFilter(
    List<DropdownMenuEntry<String>> entries, String filter) {
  final q = foldForSearch(filter.trim());
  if (q.isEmpty) return entries;
  final alias = _countryAliases[q];
  bool same(DropdownMenuEntry<String> e) =>
      e.value.toLowerCase() == q || alias == e.value;
  final out = [
    for (final e in entries)
      if (same(e)) e,
    for (final e in entries)
      if (!same(e) &&
          (foldForSearch(e.label).contains(q) ||
              foldForSearch(englishCountryName(e.value)).contains(q)))
        e
  ];
  if (out.isNotEmpty || q.length < 2) return out;
  return [
    for (final e in entries)
      if (_countryNamesEverywhere(e.value).any((n) => n.startsWith(q))) e
  ];
}

/// The folded names of country [cc] in every language of the app.
final _allNames = <String, Set<String>>{};
Set<String> _countryNamesEverywhere(String cc) => _allNames[cc] ??= {
      for (final n in worldCountryNames[cc] ?? const <String>[])
        foldForSearch(n),
      for (final c in Country.values)
        if (c != Country.world && codeOf(c) == cc)
          for (final l in AppLanguage.values)
            foldForSearch(Strings.of(l).countryName(c)),
    };

/// Short forms and everyday names of a country that are no part of its
/// name in any list ([countryFilter]), folded.
const _countryAliases = {
  'usa': 'US',
  'u s': 'US',
  'u s a': 'US',
  'america': 'US',
  'amerika': 'US',
  'uk': 'GB',
  'u k': 'GB',
  'britain': 'GB',
  'great britain': 'GB',
  'groot brittannie': 'GB',
  'grossbritannien': 'GB',
  'grande bretagne': 'GB',
  'gran bretana': 'GB',
  'gran bretagna': 'GB',
  'england': 'GB',
  'engeland': 'GB',
  'angleterre': 'GB',
  'inglaterra': 'GB',
  'inghilterra': 'GB',
  'scotland': 'GB',
  'schotland': 'GB',
  'schottland': 'GB',
  'ecosse': 'GB',
  'wales': 'GB',
  'northern ireland': 'GB',
  'holland': 'NL',
  'eire': 'IE',
  'uae': 'AE',
  'u a e': 'AE',
  'czech republic': 'CZ',
  'ivory coast': 'CI',
  'turkey': 'TR',
  'palestine': 'PS',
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

/// The towns of [country]'s own list that match [query]: names that start
/// with it first, then names that contain it; without accents. Nothing
/// for an empty query. DORP: after the towns of the list its villages
/// ([villagesByCc], once [loadVillages] has read them), largest first;
/// a village with the name of a listed town is left out, unless it lies
/// in another province (masterplan P7).
List<Place> searchCountryPlaces(Country country, String query,
    {int limit = 8}) {
  final q = foldForSearch(query.trim());
  if (q.isEmpty) return const [];
  List<Place> search(String q, int n) => _searchCountry(country, q, n);
  Iterable<String> areas(Place p) =>
      switch (p.area ?? listedAreaOf(country, p)) {
        final a? => {a, areaName(a)},
        null => const [],
      };
  final cityWord = _withoutCityWord(q, limit, search);
  if (cityWord.isNotEmpty) return cityWord;
  final hits = searchAllForms(query, limit, search, areas);
  if (hits.isNotEmpty) return hits;
  return _lastTries(
      q,
      limit,
      [
        for (final p in country.places)
          (
            p,
            [
              foldForSearch(p.name),
              for (final n in listedOtherNames[p.name] ?? const <String>[])
                foldForSearch(n),
            ]
          ),
        ..._villageIndex(country).villages,
      ],
      areas);
}

/// The province of a listed town that shares its name with a village
/// elsewhere, or null.
String? listedAreaOf(Country country, Place p) =>
    _villageIndex(country).listedArea[foldForSearch(p.name)];

List<Place> _searchCountry(Country country, String q0, int limit) {
  // update 4 (a50 #27): "St Gallen", "St Etienne": the short form of
  // Saint, Sankt and Sint finds the full name too.
  final qs = [q0, ...otherForms(q0)];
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

/// The name of [p] in the list for what was [typed]. A world town found
/// by its name in another language shows that name too ("Napoli": "Naples
/// (Napoli)"), so the user sees it is the town that was meant.
String foundTownName(Place p, String typed) {
  final q = foldForSearch(typed);
  bool fits(String name) => foldForSearch(name).startsWith(q);
  if (q.isEmpty || fits(p.name) || (p.ascii != null && fits(p.ascii!))) {
    return p.name;
  }
  final other = p.otherNames?.where(fits).firstOrNull;
  return other == null ? p.name : '${p.name} (\u2068$other\u2069)';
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

/// Towns named exactly [typed] in another country than the one searched
/// in ([country], or [cc] of the world list), with their country's code:
/// for a second home abroad typed under the phone's own country. The
/// large ones only (each country's own list, the world's towns).
List<(String, Place)> placesElsewhere(String typed,
    {required Country country, String? cc, int limit = 3}) {
  if (foldForSearch(typed.trim()).length < 3) return const [];
  return [
    for (final c in Country.values)
      if (c != Country.world && c != country)
        for (final p in c.places)
          if (isNameOf(typed, p)) (codeOf(c), p),
    if (placesWorld.isNotEmpty)
      for (final p in searchWorldPlaces(typed, limit: 30))
        if (p.cc != null && p.cc != cc && isNameOf(typed, p)) (p.cc!, p),
  ].take(limit).toList();
}

/// The town typed in a [PlacePicker], for the screen around it.
class PlacePickerTyped {
  _PlacePickerState? _picker;

  /// Whether another town than the chosen one is being typed.
  bool get open => _picker?._typedOpen ?? false;

  /// Whether the list below the field has towns for that text.
  bool get listed => open && (_picker?._hits().isNotEmpty ?? false);

  /// Takes the one town the text can be, as the keyboard's search key
  /// does. False when a typed text is still open.
  bool settle() {
    final p = _picker;
    if (p == null || !p._typedOpen) return true;
    p._submit();
    return !p._typedOpen;
  }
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
  /// Lets the screen settle a town typed but not tapped.
  final PlacePickerTyped? typed;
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

  /// A town of another country picked: offered under the hits when one has
  /// exactly the typed name and no hit has ([placesElsewhere]). Null: not offered.
  final void Function(String code, Place place)? onElsewhere;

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
      this.focusNode,
      this.typed,
      this.onElsewhere});

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  late final _ctrl = TextEditingController(text: widget.selected?.name ?? '');
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  // No town chosen (in this country) yet: the large towns at once.
  late bool _searching = _noneHere;
  bool get _world => widget.country == Country.world;

  /// Typed in the Netherlands and still a (part of a) Dutch postcode: that
  /// one can be searched.
  bool get _dutchPostcode =>
      widget.country == Country.nl && RegExp(r'^\s*\d').hasMatch(_ctrl.text);
  String? get _cc => widget.countryCode;

  /// A text in the field that is not (yet) a chosen town.
  bool get _typedOpen =>
      _searching &&
      _ctrl.text.trim().isNotEmpty &&
      _ctrl.text != widget.selected?.name;

  /// The keyboard's search key: one town left, or the first is the
  /// only one of that name ([isNameOf]): that is the choice. Else the list
  /// stays, with the keyboard gone to show it.
  void _submit() {
    final typed = foldForSearch(_ctrl.text.trim());
    if (!_searching || typed.isEmpty) return;
    final hits = _hits();
    if (hits.isEmpty) return;
    bool only(bool Function(Place) exact) =>
        exact(hits.first) && !hits.skip(1).any(exact);
    // Not the one town that only has the letters somewhere inside ("Graz"
    // in Germany: Sigrazhofen).
    bool inside(Place p) {
      final name = ' ${foldForSearch(p.name)}';
      return name.contains(typed) && !name.contains(' $typed');
    }

    if (hits.length == 1 && !inside(hits.first) ||
        only((p) => foldForSearch(p.name) == typed) ||
        only((p) => isNameOf(_ctrl.text, p))) {
      _pick(hits.first);
    }
  }

  /// The towns for the text now in the field.
  List<Place> _hits() {
    final postcode =
        widget.country == Country.nl ? nlPostcodePlace(_ctrl.text) : null;
    return postcode != null
        ? [postcode]
        : _world
            ? searchWorldPlaces(_ctrl.text, cc: _cc)
            : searchCountryPlaces(widget.country, _ctrl.text);
  }

  /// Batch UI (P013-1): how many places the list shows now, and a short
  /// wait after the last key before a screen reader hears that number
  /// (the list itself is below the field, out of its focus).
  int _shownCount = 0;
  Timer? _countTimer;

  /// With the keyboard up the field stood just above it, and the towns
  /// found behind it: from the first letter the field goes to the top of
  /// the screen. Once per visit to the field, so a scroll by hand stays.
  bool _raised = false;

  void _hitsInView() {
    // From the view: inside a scaffold the media query has no keyboard.
    if (_raised || View.of(context).viewInsets.bottom <= 0) return;
    _raised = true;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || Scrollable.maybeOf(context) == null) return;
      Scrollable.ensureVisible(context,
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          alignment: 0.02);
    });
  }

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
    widget.typed?._picker = this;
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
      _raised = false;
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
    widget.typed?._picker = this;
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
    if (widget.typed?._picker == this) widget.typed!._picker = null;
    _countTimer?.cancel();
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  // DORP: only the 0.1° cell is passed on (villages and postcodes come
  // at 0.01°), so nothing finer is kept or sent.
  static Place _cell(Place p) => Place(p.name, roundToCell(p.lat),
      roundToCell(p.lon), p.region, p.cc, p.tz, p.ascii, p.otherNames, p.area);

  void _pick(Place picked) {
    final p = _cell(picked);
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
        : _hits();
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
            // Large letters: on two lines and in whole words, not cut. Its
            // room only while it shows: a field with a place in it stood
            // twice as high as its one line.
            maintainHintSize: false,
            hint: WholeWords(
                child: Text(S.plaatsTypHint,
                    style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant))),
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
            _hitsInView();
            // Not in this country: perhaps abroad ([placesElsewhere]).
            if (widget.onElsewhere != null &&
                placesWorld.isEmpty &&
                !worldPlacesLoading &&
                !_hits().any((p) => isNameOf(_ctrl.text, p))) {
              unawaited(loadWorldPlaces().then((_) {
                if (mounted) setState(() {});
              }, onError: (Object _) {}));
            }
          },
          onSubmitted: (_) => _submit(),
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
              !(looksLikePostcode(_ctrl.text) && !_dutchPostcode))
            Padding(
              key: const ValueKey('plaats_laden'),
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
              child: LinearProgressIndicator(semanticsLabel: S.winkelBezig),
            )
          else if (results.isEmpty) ...[
            // Batch UI (P013-1): "Geen plaats gevonden" is said as it
            // appears.
            Semantics(
              liveRegion: true,
              child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              // R5-B (user test): a postcode gives nothing: say why, and
              // what to type instead.
              child: looksLikePostcode(_ctrl.text) && !_dutchPostcode
                  ? Text(S.plaatsGeenPostcode,
                      key: const ValueKey('plaats_geen_postcode'))
                  // update 4 (a50 #27): Corsica is not in the app; the
                  // nearest bigger town would be one on the mainland.
                  : widget.country == Country.fr && looksCorsican(_ctrl.text)
                      ? Text(S.plaatsCorsica,
                          key: const ValueKey('plaats_corsica'))
                      : widget.notFound ?? Text(S.geenPlaatsGevonden),
            )),
          ] else
            TextFieldTapRegion(child: Card(
              margin: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  for (final p in results)
                    ListTile(
                      leading: CountryBadge(
                          _world ? p.cc : codeOf(widget.country)),
                      title: Text(foundTownName(p, _ctrl.text)),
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
        // A town of exactly this name abroad, where this country has none.
        if (widget.onElsewhere case final pick?)
          if (showList &&
              !reading &&
              !results.any((p) => isNameOf(_ctrl.text, p)))
              for (final (i, (code, p)) in placesElsewhere(_ctrl.text,
                  country: widget.country, cc: _cc).indexed)
                TextFieldTapRegion(
                  child: ListTile(
                    key: ValueKey('plaats_elders_$i'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    leading: CountryBadge(code),
                    title: Text(p.name),
                    subtitle: Text(worldCountryName(code)),
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      announce(context, S.plaatsGekozen(p.name));
                      pick(code, _cell(p));
                    },
                  ),
                ),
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
                LineIcon(
                    AppIcon(Icons.lock_outline,
                        size: scaledIconSize(context, 16),
                        color: theme.colorScheme.onSurfaceVariant),
                    theme.textTheme.bodyMedium),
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
