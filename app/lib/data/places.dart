import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../feedback/error_log.dart';

/// The towns of every country without its own list below: a file next to
/// the code ([worldPlacesAsset], made by tool/world_places.py from Natural
/// Earth), not code, so the app stays smaller. Empty until
/// [loadWorldPlaces] has read it: only the town search needs it.
List<Place> get placesWorld => _placesWorld;
List<Place> _placesWorld = const [];
Future<void>? _loadingWorld;

/// One town per line: name, lat, lon, country code, time zone, plain-letters
/// name and the Japanese and Greek names (split by "|"), tab-separated;
/// empty where there is none. Largest towns first.
const worldPlacesAsset = 'assets/places_world.tsv';

/// Reads [placesWorld] once; later calls wait for the same read. Open
/// points 16 Nov (cycle 2 round 6, open 4): a fault goes to the error log
/// as "places.world", like the villages, and is not thrown on (the list
/// stays empty; the next call tries again).
Future<void> loadWorldPlaces() {
  if (_placesWorld.isNotEmpty) return Future.value();
  return _loadingWorld ??= () async {
    try {
      final data = await debugWorldAssetLoader(worldPlacesAsset);
      // P066-1: decoded and parsed off the UI thread, as the villages are.
      // Their search names too: folding 7000+ towns in the picker held up
      // the first letter typed.
      final (places, keys) = await compute((Uint8List b) {
        final places = parseWorldPlaces(utf8.decode(b));
        return (places, worldTownKeys(places));
      }, data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          debugLabel: 'places.world');
      _placesWorldKeys = keys;
      _placesWorld = places;
    } catch (e) {
      await logError('places.world', e, typeOnly: true);
    } finally {
      _loadingWorld = null;
    }
  }();
}

/// The folded search names of [placesWorld], in the same order; empty
/// when the towns were set by a test ([debugSetPlacesWorld]).
List<List<String>> get placesWorldKeys => _placesWorldKeys;
List<List<String>> _placesWorldKeys = const [];

/// The names a world town is found by, folded ([foldForSearch]): its own,
/// in plain letters, in other languages and its earlier ones ("Bombay",
/// [worldTownAliases]).
List<List<String>> worldTownKeys(List<Place> places) {
  final aliases = <(String, String), List<String>>{};
  for (final (cc, other, name) in worldTownAliases) {
    (aliases[(cc, name)] ??= []).add(foldForSearch(other));
  }
  return [
    for (final p in places)
      [
        foldForSearch(p.name),
        if (p.ascii != null) foldForSearch(p.ascii!),
        for (final n in p.otherNames ?? const <String>[]) foldForSearch(n),
        ...?aliases[(p.cc ?? '', p.name)],
      ],
  ];
}

/// update 4 (a50 #27): whether [loadWorldPlaces] is reading now.
bool get worldPlacesLoading => _loadingWorld != null;

/// How the world towns are read (tests: a file that fails).
@visibleForTesting
Future<ByteData> Function(String) debugWorldAssetLoader = rootBundle.load;

/// The towns in [tsv] (the format of [worldPlacesAsset]).
List<Place> parseWorldPlaces(String tsv) => List.unmodifiable([
      for (final line in const LineSplitter().convert(tsv))
        if (line.isNotEmpty)
          switch (line.split('\t')) {
            [final name, final lat, final lon, final cc, final tz,
                  final ascii, final other] =>
              Place(name, double.parse(lat), double.parse(lon), null, cc, tz,
                  ascii.isEmpty ? null : ascii,
                  other.isEmpty ? null : List.unmodifiable(other.split('|'))),
            _ => throw FormatException('Bad place line', line),
          },
    ]);

/// Sets [placesWorld] without the asset bundle (tests); empty: not read.
@visibleForTesting
void debugSetPlacesWorld(List<Place> places) {
  _placesWorld = places;
  _placesWorldKeys = const [];
}

// PLACES (precision work, 27 Nov 2026): the villages of every other
// country, from GeoNames cities500 (CC BY 4.0), made by
// tool/places_build.py --world. Read per country when a picker of that
// country opens, like the villages of the detailed countries; the towns
// above stay the large towns and come first in a search.

/// One village per line: name, lat, lon (0.01°), country code, time zone,
/// plain-letters name (empty when not needed), province; tab-separated.
/// Some lines have an eighth field: names in the languages of the country
/// joined by "|", only for searching ([worldVillageKeysByCc]).
/// Per country, largest first, small city districts last. In the US,
/// Canada and Australia the name ends in a comma and the state
/// ("Ansonia, CT"; worldRegionOf reads it).
const worldVillagesAsset = 'assets/places_world_villages.tsv';

/// The world villages per country code, with their folded search names
/// (name, plain-letters name) in the same order; a country is there once
/// [loadWorldVillages] has read it.
Map<String, List<Place>> get worldVillagesByCc => _worldVillages;
Map<String, List<Place>> _worldVillages = const {};
Map<String, List<List<String>>> get worldVillageKeysByCc => _worldVillageKeys;
Map<String, List<List<String>>> _worldVillageKeys = const {};
final _loadingWorldVillages = <String, Future<void>>{};

/// Reads the villages of [cc] once (later calls wait for the same read),
/// parsed off the UI thread; only that country is kept. A fault goes to
/// the error log as "places.worldVillages"; the next call tries again.
Future<void> loadWorldVillages(String cc) {
  if (_worldVillages.containsKey(cc)) return Future.value();
  return _loadingWorldVillages[cc] ??= () async {
    try {
      final d = await debugWorldVillageAssetLoader(worldVillagesAsset);
      final v = await compute(
          (Uint8List b) =>
              parseWorldVillages(utf8.decode(countryLines(b, cc)), cc),
          d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
          debugLabel: 'places.worldVillages');
      _worldVillages = {..._worldVillages, cc: v.villages};
      _worldVillageKeys = {..._worldVillageKeys, cc: v.keys};
      _fromAsset.add('w:$cc');
    } catch (e) {
      await logError('places.worldVillages', e, typeOnly: true);
    } finally {
      _loadingWorldVillages.removeWhere((k, _) => k == cc);
    }
  }();
}

/// Whether [loadWorldVillages] is reading [cc] now.
bool worldVillagesLoading(String cc) => _loadingWorldVillages.containsKey(cc);

/// How the world villages are read (tests: a file that fails).
@visibleForTesting
Future<ByteData> Function(String) debugWorldVillageAssetLoader =
    rootBundle.load;

/// Area 26 (performance): whether the fourth tab-separated field of
/// [line] (the country code in both village files) is [cc], without
/// splitting the line. A line with fewer fields is not passed over, so
/// the parser still reports it as bad.
@visibleForTesting
bool countryFieldIs(String line, String cc) {
  var start = 0;
  for (var i = 0; i < 3; i++) {
    final tab = line.indexOf('\t', start);
    if (tab < 0) return true;
    start = tab + 1;
  }
  final end = line.indexOf('\t', start);
  if (end < 0) return true;
  return end - start == cc.length && line.startsWith(cc, start);
}

/// Only the lines of country [cc] in [tsv], picked out before the text is
/// decoded: the village files hold every country (11 MB each), and turning
/// all of it into a string took most of the time and memory of opening the
/// town search. A line with fewer fields stays in, so the parser still
/// reports it as bad ([countryFieldIs]).
Uint8List countryLines(Uint8List tsv, String cc) {
  final want = ascii.encode(cc);
  final out = BytesBuilder(copy: false);
  final n = tsv.length;
  var line = 0;
  // Where a stretch of lines to keep began (-1: none), so a file sorted
  // by country is copied in one piece.
  var keep = -1;
  while (line < n) {
    var i = line;
    var tabs = 0;
    var field = -1;
    var c = 0;
    while (i < n && (c = tsv[i]) != 0x0a) {
      i++;
      if (c == 0x09 && ++tabs == 3) {
        field = i;
        break;
      }
    }
    final end = field + want.length;
    var match = field < 0;
    if (!match && end < n && tsv[end] == 0x09) {
      match = true;
      for (var k = 0; k < want.length; k++) {
        if (tsv[field + k] != want[k]) {
          match = false;
          break;
        }
      }
    }
    while (i < n && tsv[i] != 0x0a) {
      i++;
    }
    if (match) {
      if (keep < 0) keep = line;
    } else if (keep >= 0) {
      out.add(Uint8List.sublistView(tsv, keep, line));
      keep = -1;
    }
    line = i + 1;
  }
  if (keep >= 0) out.add(Uint8List.sublistView(tsv, keep, n));
  return out.takeBytes();
}

/// The villages of country [cc] in [tsv] (the format of
/// [worldVillagesAsset]), with their folded search names.
({List<Place> villages, List<List<String>> keys}) parseWorldVillages(
    String tsv, String cc) {
  final out = <Place>[];
  final keys = <List<String>>[];
  // One string per province and time zone, not one per village.
  final shared = <String, String>{};
  for (final line in LineSplitter.split(tsv)) {
    if (line.isEmpty) continue;
    // Area 26: the file holds every country; another country's line is
    // passed over before it is split.
    if (!countryFieldIs(line, cc)) continue;
    final parts = line.split('\t');
    if (parts.length != 7 && parts.length != 8) {
      throw FormatException('Bad village line', line);
    }
    final [name, lat, lon, c, tz, ascii, area, ...] = parts;
    if (c != cc) continue;
    out.add(Place(
        name,
        double.parse(lat),
        double.parse(lon),
        null,
        cc,
        shared.putIfAbsent(tz, () => tz),
        ascii.isEmpty ? null : ascii,
        null,
        area.isEmpty ? null : shared.putIfAbsent(area, () => area)));
    keys.add([
      foldForSearch(name),
      if (ascii.isNotEmpty) foldForSearch(ascii),
      if (parts.length == 8)
        for (final n in parts[7].split('|')) foldForSearch(n),
    ]);
  }
  return (villages: List.unmodifiable(out), keys: keys);
}

/// Sets [worldVillagesByCc] without the asset bundle (tests); the search
/// names are folded from the places.
@visibleForTesting
void debugSetWorldVillages(Map<String, List<Place>> villages) {
  _worldVillages = villages;
  _fromAsset.removeWhere((k) => k.startsWith('w:'));
  _worldVillageKeys = {
    for (final e in villages.entries)
      e.key: [
        for (final p in e.value)
          [
            foldForSearch(p.name),
            if (p.ascii != null) foldForSearch(p.ascii!),
          ],
      ],
  };
}

// DORP (14 November 2026): the villages of the ten detailed countries and
// the Dutch 4-digit postcodes, from GeoNames (CC BY 4.0), made by
// tool/places_build.py. Read the first time a picker of such a country
// opens; the country lists below stay the towns shown as tiles.

/// One village per line: name, lat, lon (0.01°), country code (NL, BE, …),
/// province or state, region (a [Region] name or empty), plain-letters
/// name (empty when not needed), and (since update 2) the district, only
/// when a namesake lies in the same province; tab-separated. Some lines
/// have a ninth field: other names joined by "|", only for searching
/// ([villageKeysByCc]). Largest first, city districts last.
const villagesAsset = 'assets/places_villages.tsv';

/// One Dutch postcode per line: 4 digits, lat, lon (0.01°) and (since
/// update 2) the place it belongs to.
const postcodesNlAsset = 'assets/postcodes_nl.tsv';

/// The villages per country code; a country is there once [loadVillages]
/// has read it.
Map<String, List<Place>> get villagesByCc => _villages;
Map<String, List<Place>> _villages = const {};

/// The folded search names ([foldForSearch]: the name, then the plain
/// letters name) of each village in [villagesByCc], in the same order;
/// made on the reading isolate (update 2, audit D80: folding 60,000
/// names on the first key press froze the keyboard). Empty for a country
/// set by [debugSetVillages]: the picker folds them itself then.
Map<String, List<List<String>>> get villageKeysByCc => _villageKeys;
Map<String, List<List<String>>> _villageKeys = const {};

/// The Dutch postcodes (4 digits) and their middle; empty until read.
Map<String, (double, double)> get postcodesNl => _postcodes;
Map<String, (double, double)> _postcodes = const {};

/// The place each Dutch postcode belongs to (GeoNames), where known.
Map<String, String> get postcodeNamesNl => _postcodeNames;
Map<String, String> _postcodeNames = const {};
final _loadingVillages = <String, Future<void>>{};

/// Reads the villages of [cc] (all detailed countries without it) and the
/// Dutch postcodes once; later calls wait for the same read. Masterplan P6
/// (review 16, B3): the two files are read on their own, so a fault in one
/// never loses the other; a fault goes to the error log (diagnosis) and
/// the next call tries that file again. The text is parsed on another
/// isolate ([compute]): the villages file is large, and the picker must
/// not stutter. Update 2 (audit D80): only the country asked for is kept
/// (all ten took some 75 MB), with its search names folded there too.
Future<void> loadVillages([String? cc]) {
  final needVillages =
      cc == null ? _villages.isEmpty : !_villages.containsKey(cc);
  // P067-5 (honderd perspectieven): the Dutch postcodes only for the
  // Netherlands (or all countries), not for every country's picker.
  final needPostcodes = (cc == null || cc == 'NL') && _postcodes.isEmpty;
  if (!needVillages && !needPostcodes) return Future.value();
  final key = cc ?? '*';
  return _loadingVillages[key] ??= () async {
    try {
      await Future.wait([
        if (needVillages)
          _readAsset(villagesAsset, (String t) => parseVillagesFolded(t, cc),
                  'places.villages', cc: cc)
              .then((v) {
            if (v == null) return;
            _villages = {..._villages, ...v.villages};
            _villageKeys = {..._villageKeys, ...v.keys};
            _fromAsset.addAll(v.villages.keys);
          }),
        if (needPostcodes)
          _readAsset(postcodesNlAsset, parsePostcodesNlNamed,
                  'places.postcodes')
              .then((pc) {
            if (pc == null) return;
            _postcodes = pc.at;
            _postcodeNames = pc.names;
          }),
      ]);
    } finally {
      _loadingVillages.removeWhere((k, _) => k == key);
    }
  }();
}

/// Group N (round 3): the countries whose villages were read from the
/// assets ('NL', and 'w:US' for the world villages), so
/// [releaseVillages] never drops a list a test set.
final _fromAsset = <String>{};

/// Group N (round 3): lets go of the villages read from the assets
/// (ui/place_picker.dart calls it when the app goes to the background or
/// the phone is short of memory, with no picker open). They are only
/// searched there, and stayed in memory for as long as the app ran: some
/// 10 MB for the Netherlands alone, more for each other country looked
/// at. The next picker reads them again (off the UI thread). Not while a
/// read is under way. The large world towns and the Dutch postcodes stay
/// (small).
void releaseVillages() {
  if (_loadingVillages.isNotEmpty || _loadingWorldVillages.isNotEmpty) return;
  if (_fromAsset.isEmpty) return;
  _villages = {
    for (final e in _villages.entries)
      if (!_fromAsset.contains(e.key)) e.key: e.value,
  };
  _villageKeys = {
    for (final e in _villageKeys.entries)
      if (!_fromAsset.contains(e.key)) e.key: e.value,
  };
  _worldVillages = {
    for (final e in _worldVillages.entries)
      if (!_fromAsset.contains('w:${e.key}')) e.key: e.value,
  };
  _worldVillageKeys = {
    for (final e in _worldVillageKeys.entries)
      if (!_fromAsset.contains('w:${e.key}')) e.key: e.value,
  };
  _fromAsset.clear();
}

/// Whether [loadVillages] is reading (the picker then says nothing is
/// found only once it is done).
bool get villagesLoading => _loadingVillages.isNotEmpty;

/// The asset [path] parsed with [parse] off the UI thread, or null (logged
/// as [where]) when it cannot be read or parsed. With [cc] only the lines
/// of that country ([countryLines]).
Future<T?> _readAsset<T>(
    String path, T Function(String) parse, String where,
    {String? cc}) async {
  try {
    final d = await debugVillageAssetLoader(path);
    // P066-1: the bytes go to the other isolate and are decoded there; an
    // 11 MB decode on the UI thread froze the picker's page transition.
    final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    return await compute(
        (Uint8List b) =>
            parse(utf8.decode(cc == null ? b : countryLines(b, cc))),
        bytes,
        debugLabel: where);
  } catch (e) {
    await logError(where, e, typeOnly: true);
    return null;
  }
}

/// How the villages and postcodes are read (tests: a file that fails).
@visibleForTesting
Future<ByteData> Function(String) debugVillageAssetLoader = rootBundle.load;

/// The villages in [tsv] (the format of [villagesAsset]) per country code.
Map<String, List<Place>> parseVillages(String tsv) =>
    parseVillagesFolded(tsv).villages;

/// [parseVillages], only of country [cc] when given, with the folded
/// search names of each village ([villageKeysByCc]).
({Map<String, List<Place>> villages, Map<String, List<List<String>>> keys})
    parseVillagesFolded(String tsv, [String? cc]) {
  final out = <String, List<Place>>{};
  final keys = <String, List<List<String>>>{};
  // One string per province, not one per village.
  final areas = <String, String>{};
  for (final line in LineSplitter.split(tsv)) {
    if (line.isEmpty) continue;
    // Area 26: only [cc]'s lines are split and folded.
    if (cc != null && !countryFieldIs(line, cc)) continue;
    final parts = line.split('\t');
    if (parts.length < 7 || parts.length > 9) {
      throw FormatException('Bad village line', line);
    }
    final [name, lat, lon, c, area, region, ascii, ...] = parts;
    if (cc != null && c != cc) continue;
    final district = parts.length > 7 && parts[7].isNotEmpty ? parts[7] : null;
    (out[c] ??= []).add(Place(
        name,
        double.parse(lat),
        double.parse(lon),
        region.isEmpty ? null : Region.values.byName(region),
        null,
        null,
        ascii.isEmpty ? null : ascii,
        null,
        area.isEmpty ? null : areas.putIfAbsent(area, () => area),
        district));
    (keys[c] ??= []).add([
      foldForSearch(name),
      if (ascii.isNotEmpty) foldForSearch(ascii),
      if (parts.length == 9)
        for (final n in parts[8].split('|')) foldForSearch(n),
    ]);
  }
  return (
    villages: {for (final e in out.entries) e.key: List.unmodifiable(e.value)},
    keys: keys,
  );
}

/// The postcodes in [tsv] (the format of [postcodesNlAsset]).
Map<String, (double, double)> parsePostcodesNl(String tsv) =>
    parsePostcodesNlNamed(tsv).at;

/// [parsePostcodesNl] with the place of each postcode ([postcodeNamesNl]).
({Map<String, (double, double)> at, Map<String, String> names})
    parsePostcodesNlNamed(String tsv) {
  final out = <String, (double, double)>{};
  final names = <String, String>{};
  for (final line in const LineSplitter().convert(tsv)) {
    if (line.isEmpty) continue;
    switch (line.split('\t')) {
      case [final pc, final lat, final lon]:
        out[pc] = (double.parse(lat), double.parse(lon));
      case [final pc, final lat, final lon, final name]:
        out[pc] = (double.parse(lat), double.parse(lon));
        if (name.isNotEmpty) names[pc] = name;
      default:
        throw FormatException('Bad postcode line', line);
    }
  }
  return (at: out, names: names);
}

// Letters that count as another one in a search: Latin and Greek letters
// without their marks (also those of Vietnamese and of the transliterated
// Arabic and Indian names), the Arabic letters people write in more than
// one way, and a few twins. Same position in both; ß, æ, œ and þ are
// handled apart. Vowel points and other loose marks are left out.
const _from =
    'àáâãäåçèéêëìíîïñòóôõöùúûüýÿāăąćĉċčďēĕėęěĝğġģĥĩīĭįĵķĺļľńņňōŏő'
    'ŕŗřśŝşšţťũūŭůűųŵŷźżžơưǎǐǒǔǖǘǚǜǟǡǣǧǩǫǭǯǰǵǹǻǽǿȁȃȅȇȉȋȍȏȑȓȕȗșțȟȧ'
    'ȩȫȭȯȱȳḁḃḅḇḉḋḍḏḑḓḕḗḙḛḝḟḡḣḥḧḩḫḭḯḱḳḵḷḹḻḽḿṁṃṅṇṉṋṍṏṑṓṕṗṙṛṝṟṡṣṥṧṩṫ'
    'ṭṯṱṳṵṷṹṻṽṿẁẃẅẇẉẋẍẏẑẓẕẖẗẘẙẛạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợ'
    'ụủứừửữựỳỵỷỹʹΐάέήίΰϊϋόύώϓϔἀἁἂἃἄἅἆἇἐἑἒἓἔἕἠἡἢἣἤἥἦἧἰἱἲἳἴἵἶἷὀὁὂὃὄ'
    'ὅὐὑὒὓὔὕὖὗὠὡὢὣὤὥὦὧὰάὲέὴήὶίὸόὺύὼώᾀᾁᾂᾃᾄᾅᾆᾇᾐᾑᾒᾓᾔᾕᾖᾗᾠᾡᾢᾣᾤᾥᾦᾧᾰᾱᾲᾳᾴ'
    'ᾶᾷιῂῃῄῆῇῐῑῒΐῖῗῠῡῢΰῤῥῦῧῲῳῴῶῷđøłħıŋŧəǝðƙɓɗƴĸɛɔʉɨأإآٱةىیکؤئھہёヶ'
    'ヵ臺ς';
const _to =
    'aaaaaaceeeeiiiinooooouuuuyyaaaccccdeeeeegggghiiiijklllnnnooo'
    'rrrssssttuuuuuuwyzzzouaiouuuuuaaægkooʒjgnaæoaaeeiioorruustha'
    'eooooyabbbcdddddeeeeefghhhhhiikkkllllmmmnnnnoooopprrrrssssst'
    'tttuuuuuvvwwwwwxxyzzzhtwyſaaaaaaaaaaaaeeeeeeeeiioooooooooooo'
    'uuuuuuuyyyyʹιαεηιυιυουωϒϒααααααααεεεεεεηηηηηηηηιιιιιιιιοοοοο'
    'ουυυυυυυυωωωωωωωωααεεηηιιοουυωωααααααααηηηηηηηηωωωωωωωωααααα'
    'ααιηηηηηιιιιιιυυυυρρυυωωωωωdolhinteedkbdykeouiااااهييكويههеケ'
    'カ台σ';
final _letters = <int, int>{
  for (var i = 0; i < _from.length; i++) _from.codeUnitAt(i): _to.codeUnitAt(i),
};

/// Whether [c] is a loose mark a search passes over: accents, Arabic
/// vowel points and stretching, Hebrew points.
bool _looseMark(int c) =>
    (c >= 0x300 && c <= 0x36f) ||
    (c >= 0x64b && c <= 0x65f) ||
    c == 0x640 ||
    c == 0x670 ||
    (c >= 0x591 && c <= 0x5c7 && c != 0x5be);

/// Lower case without accents (here, not in the picker, so the village
/// file is folded on its own isolate: update 2, audit D80), so "sao
/// paulo" finds "São Paulo" and "αθηνα" finds "Αθήνα". Hiragana becomes
/// katakana and the middle dot goes, so "さんぱうろ" and "サンパウロ" find "サン・パウロ" alike.
///
/// update 4 (a50 #27): hyphens, apostrophes, brackets, dots and slashes
/// count as a space (and spaces once), and so do commas, so "Saint
/// Etienne" finds "Saint-Étienne", "paris tx" "Paris, TX" and "Stoke on
/// Trent" "Stoke-on-Trent".
String foldForSearch(String s) {
  final folded = _foldLetters(s);
  if (!folded.contains(_marks)) return folded;
  return folded.replaceAll(_marks, ' ').replaceAll(_spaces, ' ').trim();
}

final _marks = RegExp(r"[-‐–—'’‘‛ʼʻ`´′״׳־()./,،、]");
final _spaces = RegExp(r' {2,}');

String _foldLetters(String s) {
  final out = StringBuffer();
  for (final c in s.toLowerCase().codeUnits) {
    if (c < 0x80) {
      out.writeCharCode(c);
    } else if (c >= 0x3041 && c <= 0x3096) {
      out.writeCharCode(_letters[c + 0x60] ?? c + 0x60);
    } else if (c == 0x30fb || c == 0xff65 || _looseMark(c)) {
      continue;
    } else if (c == 0xdf) {
      out.write('ss');
    } else if (c == 0xe6) {
      out.write('ae');
    } else if (c == 0x153) {
      out.write('oe');
    } else if (c == 0xfe) {
      out.write('th');
    } else {
      out.writeCharCode(_letters[c] ?? c);
    }
  }
  return out.toString();
}

/// Sets [villagesByCc] and [postcodesNl] (with [postcodeNames]) without
/// the asset bundle (tests).
@visibleForTesting
void debugSetVillages(Map<String, List<Place>> villages,
    [Map<String, (double, double)> postcodes = const {},
    Map<String, String> postcodeNames = const {}]) {
  _villages = villages;
  _villageKeys = const {};
  // Set by a test: never let go of by [releaseVillages].
  _fromAsset.removeWhere((k) => !k.startsWith('w:'));
  _postcodes = postcodes;
  _postcodeNames = postcodeNames;
}


/// A coordinate rounded to 0.1° (a cell of roughly 11 x 7 km): all the
/// app keeps of a place, and all that ever leaves the phone (DORP).
double roundToCell(double v) => (v * 10).roundToDouble() / 10;

/// Coarse locations the user can pick from. Deliberately NOT an address:
/// a nearby town or village is precise enough (a Dutch postcode only finds
/// its village and is never stored), because the forecast comes from
/// the nearest weather station anyway. Coordinates are rounded to 0.1°
/// (a cell of roughly 11 x 7 km), the only location data that ever leaves
/// the phone.
class Place {
  final String name;
  final double lat;
  final double lon;

  /// The part of the country with its own energy rules, where that matters
  /// (Belgium's regions, Northern Ireland); null elsewhere.
  final Region? region;

  /// For places outside the countries with their own list: the ISO 3166
  /// country code and the IANA time zone. Null for the other places, where
  /// the country fixes both.
  final String? cc;
  final String? tz;
  /// World towns only: the name in plain letters for searching, when the
  /// real name has letters a search would not fold ("Nam Dinh").
  final String? ascii;

  /// World towns only: the name in Japanese and Greek script where it
  /// differs (Natural Earth NAME_JA, NAME_EL), so "東京" or "Αθήνα" finds
  /// the town. Only for searching; the app shows [name].
  final List<String>? otherNames;

  /// Villages only (DORP): the province or state (GeoNames admin1, e.g.
  /// "Utrecht", "Bavaria"), shown when two villages share a name.
  final String? area;

  /// Villages only (update 2, audit D46): the district (municipality,
  /// Landkreis, département, county), only when a namesake lies in the
  /// same province ("Witteveen": Midden-Drenthe and Westerveld). Search
  /// list only; not kept with the chosen place.
  final String? district;

  const Place(this.name, this.lat, this.lon,
      [this.region,
      this.cc,
      this.tz,
      this.ascii,
      this.otherNames,
      this.area,
      this.district]);
}

/// Parts of a country whose energy rules differ.
enum Region { flanders, wallonia, brussels, greatBritain, northernIreland }

const placesNl = <Place>[
  Place('Alkmaar', 52.6, 4.7),
  Place('Almere', 52.4, 5.2),
  Place('Amersfoort', 52.2, 5.4),
  Place('Amsterdam', 52.4, 4.9),
  Place('Apeldoorn', 52.2, 6.0),
  Place('Arnhem', 52.0, 5.9),
  Place('Assen', 53.0, 6.6),
  Place('Breda', 51.6, 4.8),
  Place('Den Haag', 52.1, 4.3),
  Place('Den Helder', 52.9, 4.8),
  Place('Den Bosch', 51.7, 5.3),
  Place('Dordrecht', 51.8, 4.7),
  Place('Eindhoven', 51.4, 5.5),
  Place('Emmen', 52.8, 7.0),
  Place('Enschede', 52.2, 6.9),
  Place('Goes', 51.5, 3.9),
  Place('Groningen', 53.2, 6.6),
  Place('Haarlem', 52.4, 4.6),
  Place('Heerenveen', 52.9, 5.9),
  Place('Leeuwarden', 53.2, 5.8),
  Place('Leiden', 52.2, 4.5),
  Place('Lelystad', 52.5, 5.5),
  Place('Maastricht', 50.8, 5.7),
  Place('Middelburg', 51.5, 3.6),
  Place('Nijmegen', 51.8, 5.9),
  Place('Roermond', 51.2, 6.0),
  Place('Rotterdam', 51.9, 4.5),
  Place('Terneuzen', 51.3, 3.8),
  Place('Tilburg', 51.6, 5.1),
  Place('Utrecht', 52.1, 5.1),
  Place('Venlo', 51.4, 6.2),
  Place('Zwolle', 52.5, 6.1),
];

const placesBe = <Place>[
  Place('Aalst', 50.9, 4.0, Region.flanders),
  Place('Aarlen / Arlon', 49.7, 5.8, Region.wallonia),
  Place('Antwerpen', 51.2, 4.4, Region.flanders),
  Place('Bastenaken / Bastogne', 50.0, 5.7, Region.wallonia),
  Place('Bergen / Mons', 50.5, 4.0, Region.wallonia),
  Place('Brugge', 51.2, 3.2, Region.flanders),
  Place('Brussel / Bruxelles', 50.8, 4.4, Region.brussels),
  Place('Charleroi', 50.4, 4.4, Region.wallonia),
  Place('Dendermonde', 51.0, 4.1, Region.flanders),
  Place('Doornik / Tournai', 50.6, 3.4, Region.wallonia),
  Place('Eupen', 50.6, 6.0, Region.wallonia),
  Place('Geel', 51.2, 5.0, Region.flanders),
  Place('Genk', 51.0, 5.5, Region.flanders),
  Place('Gent', 51.1, 3.7, Region.flanders),
  Place('Hasselt', 50.9, 5.3, Region.flanders),
  Place('Ieper', 50.9, 2.9, Region.flanders),
  Place('Kortrijk', 50.8, 3.3, Region.flanders),
  Place('Leuven', 50.9, 4.7, Region.flanders),
  Place('Lommel', 51.2, 5.3, Region.flanders),
  Place('Luik / Liège', 50.6, 5.6, Region.wallonia),
  Place('Mechelen', 51.0, 4.5, Region.flanders),
  Place('Namen / Namur', 50.5, 4.9, Region.wallonia),
  Place('Oostende', 51.2, 2.9, Region.flanders),
  Place('Roeselare', 50.9, 3.1, Region.flanders),
  Place('Sint-Niklaas', 51.2, 4.1, Region.flanders),
  Place('Tongeren', 50.8, 5.5, Region.flanders),
  Place('Turnhout', 51.3, 4.9, Region.flanders),
  Place('Waver / Wavre', 50.7, 4.6, Region.wallonia),
];

const placesDe = <Place>[
  Place('Aachen', 50.8, 6.1),
  Place('Aschaffenburg', 50.0, 9.1),
  Place('Augsburg', 48.4, 10.9),
  Place('Bamberg', 49.9, 10.9),
  Place('Bayreuth', 49.9, 11.6),
  Place('Berlin', 52.5, 13.4),
  Place('Bielefeld', 52.0, 8.5),
  Place('Bochum', 51.5, 7.2),
  Place('Bonn', 50.7, 7.1),
  Place('Braunschweig', 52.3, 10.5),
  Place('Bremen', 53.1, 8.8),
  Place('Bremerhaven', 53.5, 8.6),
  Place('Celle', 52.6, 10.1),
  Place('Chemnitz', 50.8, 12.9),
  Place('Cottbus', 51.8, 14.3),
  Place('Darmstadt', 49.9, 8.7),
  Place('Dessau-Roßlau', 51.8, 12.2),
  Place('Dortmund', 51.5, 7.5),
  Place('Dresden', 51.1, 13.7),
  Place('Duisburg', 51.4, 6.8),
  Place('Düsseldorf', 51.2, 6.8),
  Place('Emden', 53.4, 7.2),
  Place('Erfurt', 51.0, 11.0),
  Place('Essen', 51.5, 7.0),
  Place('Flensburg', 54.8, 9.4),
  Place('Frankfurt am Main', 50.1, 8.7),
  Place('Frankfurt (Oder)', 52.3, 14.5),
  Place('Freiburg im Breisgau', 48.0, 7.8),
  Place('Fulda', 50.6, 9.7),
  Place('Garmisch-Partenkirchen', 47.5, 11.1),
  Place('Gera', 50.9, 12.1),
  Place('Gießen', 50.6, 8.7),
  Place('Görlitz', 51.2, 15.0),
  Place('Göttingen', 51.5, 9.9),
  Place('Greifswald', 54.1, 13.4),
  Place('Halle (Saale)', 51.5, 12.0),
  Place('Hamburg', 53.6, 10.0),
  Place('Hannover', 52.4, 9.7),
  Place('Heidelberg', 49.4, 8.7),
  Place('Heilbronn', 49.1, 9.2),
  Place('Hildesheim', 52.2, 10.0),
  Place('Hof', 50.3, 11.9),
  Place('Husum', 54.5, 9.1),
  Place('Ingolstadt', 48.8, 11.4),
  Place('Jena', 50.9, 11.6),
  Place('Kaiserslautern', 49.4, 7.8),
  Place('Karlsruhe', 49.0, 8.4),
  Place('Kassel', 51.3, 9.5),
  Place('Kempten', 47.7, 10.3),
  Place('Kiel', 54.3, 10.1),
  Place('Koblenz', 50.4, 7.6),
  Place('Köln', 50.9, 7.0),
  Place('Konstanz', 47.7, 9.2),
  Place('Krefeld', 51.3, 6.6),
  Place('Landshut', 48.5, 12.2),
  Place('Leipzig', 51.3, 12.4),
  Place('Lübeck', 53.9, 10.7),
  Place('Lüneburg', 53.2, 10.4),
  Place('Magdeburg', 52.1, 11.6),
  Place('Mainz', 50.0, 8.2),
  Place('Mannheim', 49.5, 8.5),
  Place('Mönchengladbach', 51.2, 6.4),
  Place('München', 48.1, 11.6),
  Place('Münster', 52.0, 7.6),
  Place('Neubrandenburg', 53.6, 13.3),
  Place('Neumünster', 54.1, 10.0),
  Place('Nürnberg', 49.5, 11.1),
  Place('Offenburg', 48.5, 7.9),
  Place('Oldenburg', 53.1, 8.2),
  Place('Osnabrück', 52.3, 8.0),
  Place('Paderborn', 51.7, 8.8),
  Place('Passau', 48.6, 13.4),
  Place('Pforzheim', 48.9, 8.7),
  Place('Potsdam', 52.4, 13.1),
  Place('Ravensburg', 47.8, 9.6),
  Place('Regensburg', 49.0, 12.1),
  Place('Rosenheim', 47.9, 12.1),
  Place('Rostock', 54.1, 12.1),
  Place('Saarbrücken', 49.2, 7.0),
  Place('Schwerin', 53.6, 11.4),
  Place('Siegen', 50.9, 8.0),
  Place('Stralsund', 54.3, 13.1),
  Place('Stuttgart', 48.8, 9.2),
  Place('Suhl', 50.6, 10.7),
  Place('Trier', 49.8, 6.6),
  Place('Tübingen', 48.5, 9.1),
  Place('Ulm', 48.4, 10.0),
  Place('Wiesbaden', 50.1, 8.2),
  Place('Wolfsburg', 52.4, 10.8),
  Place('Wuppertal', 51.3, 7.2),
  Place('Würzburg', 49.8, 9.9),
  Place('Zwickau', 50.7, 12.5),
];

const placesAt = <Place>[
  Place('Amstetten', 48.1, 14.9),
  Place('Bad Ischl', 47.7, 13.6),
  Place('Baden', 48.0, 16.2),
  Place('Braunau am Inn', 48.3, 13.0),
  Place('Bregenz', 47.5, 9.7),
  Place('Dornbirn', 47.4, 9.7),
  Place('Eisenstadt', 47.8, 16.5),
  Place('Feldkirch', 47.2, 9.6),
  Place('Graz', 47.1, 15.4),
  Place('Innsbruck', 47.3, 11.4),
  Place('Klagenfurt', 46.6, 14.3),
  Place('Krems an der Donau', 48.4, 15.6),
  Place('Kufstein', 47.6, 12.2),
  Place('Leoben', 47.4, 15.1),
  Place('Lienz', 46.8, 12.8),
  Place('Linz', 48.3, 14.3),
  Place('Salzburg', 47.8, 13.0),
  Place('St. Pölten', 48.2, 15.6),
  Place('Steyr', 48.0, 14.4),
  Place('Villach', 46.6, 13.8),
  Place('Wels', 48.2, 14.0),
  Place('Wien', 48.2, 16.4),
  Place('Wiener Neustadt', 47.8, 16.2),
  Place('Wolfsberg', 46.8, 14.8),
  Place('Zell am See', 47.3, 12.8),
  Place('Zwettl', 48.6, 15.2),
];

const placesCh = <Place>[
  Place('Aarau', 47.4, 8.0),
  Place('Altdorf', 46.9, 8.6),
  Place('Appenzell', 47.3, 9.4),
  Place('Baden', 47.5, 8.3),
  Place('Basel', 47.6, 7.6),
  Place('Bellinzona', 46.2, 9.0),
  Place('Bern', 46.9, 7.4),
  Place('Biel/Bienne', 47.1, 7.2),
  Place('Brig', 46.3, 8.0),
  Place('Chur', 46.9, 9.5),
  Place('Davos', 46.8, 9.8),
  Place('Frauenfeld', 47.6, 8.9),
  Place('Fribourg', 46.8, 7.2),
  Place('Genève', 46.2, 6.1),
  Place('Glarus', 47.0, 9.1),
  Place('Herisau', 47.4, 9.3),
  Place('Interlaken', 46.7, 7.9),
  Place('Lausanne', 46.5, 6.6),
  Place('Liestal', 47.5, 7.7),
  Place('Lugano', 46.0, 9.0),
  Place('Luzern', 47.1, 8.3),
  Place('Neuchâtel', 47.0, 6.9),
  Place('Olten', 47.4, 7.9),
  Place('Rapperswil-Jona', 47.2, 8.8),
  Place('Sarnen', 46.9, 8.2),
  Place('Schaffhausen', 47.7, 8.6),
  Place('Schwyz', 47.0, 8.7),
  Place('Sion', 46.2, 7.4),
  Place('Solothurn', 47.2, 7.5),
  Place('St. Gallen', 47.4, 9.4),
  Place('Stans', 47.0, 8.4),
  Place('Thun', 46.8, 7.6),
  Place('Wil', 47.5, 9.0),
  Place('Winterthur', 47.5, 8.7),
  Place('Zug', 47.2, 8.5),
  Place('Zürich', 47.4, 8.5),
];

const placesLi = <Place>[
  Place('Balzers', 47.1, 9.5),
  Place('Eschen', 47.2, 9.5),
  Place('Mauren', 47.2, 9.5),
  Place('Schaan', 47.2, 9.5),
  Place('Triesen', 47.1, 9.5),
  Place('Triesenberg', 47.1, 9.5),
  Place('Vaduz', 47.1, 9.5),
];

const placesLu = <Place>[
  Place('Clervaux', 50.1, 6.0),
  Place('Diekirch', 49.9, 6.2),
  Place('Differdange', 49.5, 5.9),
  Place('Dudelange', 49.5, 6.1),
  Place('Echternach', 49.8, 6.4),
  Place('Esch-sur-Alzette', 49.5, 6.0),
  Place('Ettelbruck', 49.8, 6.1),
  Place('Grevenmacher', 49.7, 6.4),
  Place('Luxembourg', 49.6, 6.1),
  Place('Mersch', 49.7, 6.1),
  Place('Mondorf-les-Bains', 49.5, 6.3),
  Place('Remich', 49.5, 6.4),
  Place('Steinfort', 49.7, 5.9),
  Place('Vianden', 49.9, 6.2),
  Place('Wiltz', 50.0, 5.9),
];

const placesGb = <Place>[
  Place('Aberdeen', 57.1, -2.1, Region.greatBritain),
  Place('Aberystwyth', 52.4, -4.1, Region.greatBritain),
  Place('Armagh', 54.3, -6.7, Region.northernIreland),
  Place('Ballymena', 54.9, -6.3, Region.northernIreland),
  Place('Bangor', 54.7, -5.7, Region.northernIreland),
  Place('Bath', 51.4, -2.4, Region.greatBritain),
  Place('Belfast', 54.6, -5.9, Region.northernIreland),
  Place('Birmingham', 52.5, -1.9, Region.greatBritain),
  Place('Blackpool', 53.8, -3.0, Region.greatBritain),
  Place('Bournemouth', 50.7, -1.9, Region.greatBritain),
  Place('Brighton', 50.8, -0.1, Region.greatBritain),
  Place('Bristol', 51.5, -2.6, Region.greatBritain),
  Place('Cambridge', 52.2, 0.1, Region.greatBritain),
  Place('Canterbury', 51.3, 1.1, Region.greatBritain),
  Place('Cardiff', 51.5, -3.2, Region.greatBritain),
  Place('Carlisle', 54.9, -2.9, Region.greatBritain),
  Place('Chelmsford', 51.7, 0.5, Region.greatBritain),
  Place('Coleraine', 55.1, -6.7, Region.northernIreland),
  Place('Derby', 52.9, -1.5, Region.greatBritain),
  Place('Derry', 55.0, -7.3, Region.northernIreland),
  Place('Dumfries', 55.1, -3.6, Region.greatBritain),
  Place('Dundee', 56.5, -3.0, Region.greatBritain),
  Place('Edinburgh', 56.0, -3.2, Region.greatBritain),
  Place('Enniskillen', 54.3, -7.6, Region.northernIreland),
  Place('Exeter', 50.7, -3.5, Region.greatBritain),
  Place('Fort William', 56.8, -5.1, Region.greatBritain),
  Place('Glasgow', 55.9, -4.3, Region.greatBritain),
  Place('Gloucester', 51.9, -2.2, Region.greatBritain),
  Place('Hull', 53.7, -0.3, Region.greatBritain),
  Place('Inverness', 57.5, -4.2, Region.greatBritain),
  Place('Ipswich', 52.1, 1.2, Region.greatBritain),
  Place('Kirkwall', 59.0, -3.0, Region.greatBritain),
  Place('Lancaster', 54.0, -2.8, Region.greatBritain),
  Place('Leeds', 53.8, -1.5, Region.greatBritain),
  Place('Leicester', 52.6, -1.1, Region.greatBritain),
  Place('Lerwick', 60.1, -1.1, Region.greatBritain),
  Place('Lincoln', 53.2, -0.5, Region.greatBritain),
  Place('Lisburn', 54.5, -6.0, Region.northernIreland),
  Place('Liverpool', 53.4, -3.0, Region.greatBritain),
  Place('London', 51.5, -0.1, Region.greatBritain),
  Place('Manchester', 53.5, -2.2, Region.greatBritain),
  Place('Middlesbrough', 54.6, -1.2, Region.greatBritain),
  Place('Milton Keynes', 52.0, -0.8, Region.greatBritain),
  Place('Newcastle', 55.0, -1.6, Region.greatBritain),
  Place('Norwich', 52.6, 1.3, Region.greatBritain),
  Place('Nottingham', 53.0, -1.2, Region.greatBritain),
  Place('Omagh', 54.6, -7.3, Region.northernIreland),
  Place('Oxford', 51.8, -1.3, Region.greatBritain),
  Place('Penzance', 50.1, -5.5, Region.greatBritain),
  Place('Perth', 56.4, -3.4, Region.greatBritain),
  Place('Plymouth', 50.4, -4.1, Region.greatBritain),
  Place('Portsmouth', 50.8, -1.1, Region.greatBritain),
  Place('Reading', 51.5, -1.0, Region.greatBritain),
  Place('Sheffield', 53.4, -1.5, Region.greatBritain),
  Place('Shrewsbury', 52.7, -2.8, Region.greatBritain),
  Place('Southampton', 50.9, -1.4, Region.greatBritain),
  Place('Stirling', 56.1, -3.9, Region.greatBritain),
  Place('Stoke-on-Trent', 53.0, -2.2, Region.greatBritain),
  Place('Stornoway', 58.2, -6.4, Region.greatBritain),
  Place('Swansea', 51.6, -3.9, Region.greatBritain),
  Place('Truro', 50.3, -5.1, Region.greatBritain),
  Place('Wrexham', 53.0, -3.0, Region.greatBritain),
  Place('York', 54.0, -1.1, Region.greatBritain),
];

// Corsica (Ajaccio, Bastia) is left out: it has its own feed-in regime
// (ZNI), so the French facts and amounts do not apply there.

/// update 4 (a50 #27): the larger Corsican towns (folded,
/// [foldForSearch]). Typed in France with no hit, the picker says Corsica
/// is not in the app yet, not "pick the nearest bigger town" (that would
/// be one on the mainland, with the mainland's rules).
const corsicaTowns = [
  'ajaccio', 'bastia', 'porto vecchio', 'corte', 'calvi', 'propriano',
  'bonifacio', 'sartene', 'l ile rousse', 'ile rousse', 'biguglia',
  'borgo', 'lucciana', 'furiani', 'ghisonaccia', 'saint florent',
  'cervione', 'aleria', 'porticcio', 'afa', 'alata', 'zonza',
  'corse', 'corsica', 'haute corse', 'corse du sud',
];

/// Whether [typed] (as typed) looks like a Corsican town: the start of
/// one of [corsicaTowns], three letters at least.
bool looksCorsican(String typed) {
  final q = foldForSearch(typed.trim());
  if (q.length < 3) return false;
  return corsicaTowns.any((n) => n.startsWith(q) || q.startsWith('$n '));
}

/// update 4 (a50 #27): other names of listed towns, for the search only
/// (the app shows the listed name): the English, French or German name
/// a user of the app in that language types.
const listedOtherNames = <String, List<String>>{
  'Den Haag': ['The Hague', "'s-Gravenhage", 'La Haye'],
  'Den Bosch': ["'s-Hertogenbosch", 'Bois-le-Duc'],
  'Antwerpen': ['Antwerp', 'Anvers'],
  'Gent': ['Ghent', 'Gand'],
  'Brugge': ['Bruges'],
  'Leuven': ['Louvain'],
  'Mechelen': ['Malines'],
  'Kortrijk': ['Courtrai'],
  // Names in the other languages of the country (GeoNames, CC BY 4.0).
  'Aalst': ['Alost'],
  'Dendermonde': ['Termonde'],
  'Ieper': ['Ypres', 'Ypern'],
  'Oostende': ['Ostende', 'Ostend'],
  'Roeselare': ['Roulers'],
  'Sint-Niklaas': ['Saint-Nicolas'],
  'Tongeren': ['Tongres'],
  'Leeuwarden': ['Ljouwert'],
  'Heerenveen': ['It Hearrenfean'],
  'Hull': ['Kingston upon Hull'],
  'Cardiff': ['Caerdydd'],
  'Swansea': ['Abertawe'],
  'Wrexham': ['Wrecsam'],
  'Inverness': ['Inbhir Nis'],
  'Stornoway': ['Steòrnabhagh'],
  'Glasgow': ['Glaschu'],
  'Edinburgh': ['Dùn Èideann'],
  'Brussel / Bruxelles': ['Brussels', 'Brüssel'],
  'Luik / Liège': ['Lüttich'],
  'München': ['Munich'],
  'Köln': ['Cologne'],
  'Nürnberg': ['Nuremberg'],
  'Hannover': ['Hanover'],
  'Braunschweig': ['Brunswick'],
  'Wien': ['Vienna', 'Vienne'],
  // P024-6 (open findings, 30 Nov 2026): the names in the other Swiss
  // languages (en.wikipedia.org, Names of European cities in different
  // languages, read 30 November 2026).
  'Genève': ['Geneva', 'Genf', 'Ginevra'],
  'Basel': ['Basle', 'Bâle', 'Basilea'],
  'Luzern': ['Lucerne', 'Lucerna'],
  'Bern': ['Berne', 'Berna'],
  'Zürich': ['Zurich', 'Zurigo'],
  'Fribourg': ['Freiburg im Üechtland', 'Friborgo', 'Friburgo'],
  'Neuchâtel': ['Neuenburg'],
  'Biel/Bienne': ['Biel', 'Bienne', 'Bienna'],
  'St. Gallen': ['Sankt Gallen', 'Saint-Gall', 'San Gallo'],
  'Solothurn': ['Soleure', 'Soletta'],
  'Schaffhausen': ['Schaffhouse', 'Sciaffusa'],
  'Chur': ['Coire', 'Coira'],
  'Bellinzona': ['Bellinzone'],
  'Brig': ['Brigue', 'Briga'],
  'Davos': ['Tavau'],
  'Glarus': ['Glaris', 'Glarona', 'Glaruna'],
  'Lausanne': ['Losanna'],
  'Schwyz': ['Schwytz', 'Svitto'],
  'Thun': ['Thoune'],
  'Winterthur': ['Winterthour'],
  'Zug': ['Zoug', 'Zugo'],
  'Luxembourg': ['Luxemburg', 'Lëtzebuerg'],
  // P026-3: the German and Luxembourgish names of the listed towns
  // (de.wikipedia.org, Liste der Gemeinden in Luxemburg; lb.wikipedia.org,
  // Lëscht vun de Gemengen zu Lëtzebuerg, read 27 November 2026).
  'Clervaux': ['Clerf', 'Clierf'],
  'Diekirch': ['Dikrech'],
  'Differdange': ['Differdingen', 'Deifferdeng'],
  'Dudelange': ['Düdelingen', 'Diddeleng'],
  'Echternach': ['Iechternach'],
  'Esch-sur-Alzette': ['Esch an der Alzette', 'Esch-Uelzecht'],
  'Ettelbruck': ['Ettelbrück', 'Ettelbréck'],
  'Grevenmacher': ['Gréiwemaacher'],
  'Mersch': ['Miersch'],
  'Mondorf-les-Bains': ['Bad Mondorf', 'Munneref'],
  'Remich': ['Réimech'],
  'Steinfort': ['Stengefort'],
  'Vianden': ['Veianen'],
  'Wiltz': ['Wolz'],
  'København': ['Copenhagen', 'Kopenhagen', 'Copenhague'],
};

/// Earlier and local names of towns in [placesWorld] and its villages that
/// the lists do not have: country code, that name, the listed name
/// (en.wikipedia.org, the article of each town, read 25 December 2026).
const worldTownAliases = <(String, String, String)>[
  ('IN', 'Bombay', 'Mumbai'),
  ('IN', 'Bangalore', 'Bengaluru'),
  ('IN', 'Calcutta', 'Kolkata'),
  ('IN', 'Madras', 'Chennai'),
  ('IN', 'Cochin', 'Kochi'),
  ('IN', 'Baroda', 'Vadodara'),
  ('IN', 'Poona', 'Pune'),
  ('VN', 'Saigon', 'Ho Chi Minh City'),
  ('RS', 'Beograd', 'Belgrade'),
  ('MX', 'Ciudad de México', 'Mexico City'),
  ('ZA', 'Kaapstad', 'Cape Town'),
  ('MA', 'Marrakech', 'Marrakesh'),
  ('MA', 'Tanger', 'Tangier'),
  ('CY', 'Lefkosia', 'Nicosia'),
  ('FI', 'Åbo', 'Turku'),
  ('FI', 'Tammerfors', 'Tampere'),
  ('FI', 'Esbo', 'Espoo'),
  ('FI', 'Vanda', 'Vantaa'),
];

const placesFr = <Place>[
  Place('Amiens', 49.9, 2.3),
  Place('Annecy', 45.9, 6.1),
  Place('Avignon', 43.9, 4.8),
  Place('Bayonne', 43.5, -1.5),
  Place('Besançon', 47.2, 6.0),
  Place('Bordeaux', 44.8, -0.6),
  Place('Bourges', 47.1, 2.4),
  Place('Brest', 48.4, -4.5),
  Place('Caen', 49.2, -0.4),
  Place('Chambéry', 45.6, 5.9),
  Place('Clermont-Ferrand', 45.8, 3.1),
  Place('Dijon', 47.3, 5.0),
  Place('Gap', 44.6, 6.1),
  Place('Grenoble', 45.2, 5.7),
  Place('La Rochelle', 46.2, -1.2),
  Place('Le Havre', 49.5, 0.1),
  Place('Le Mans', 48.0, 0.2),
  Place('Lille', 50.6, 3.1),
  Place('Limoges', 45.8, 1.3),
  Place('Lyon', 45.8, 4.8),
  Place('Marseille', 43.3, 5.4),
  Place('Metz', 49.1, 6.2),
  Place('Montpellier', 43.6, 3.9),
  Place('Mulhouse', 47.8, 7.3),
  Place('Nancy', 48.7, 6.2),
  Place('Nantes', 47.2, -1.6),
  Place('Nice', 43.7, 7.3),
  Place('Nîmes', 43.8, 4.4),
  Place('Orléans', 47.9, 1.9),
  Place('Paris', 48.9, 2.3),
  Place('Pau', 43.3, -0.4),
  Place('Perpignan', 42.7, 2.9),
  Place('Poitiers', 46.6, 0.3),
  Place('Quimper', 48.0, -4.1),
  Place('Reims', 49.3, 4.0),
  Place('Rennes', 48.1, -1.7),
  Place('Rodez', 44.4, 2.6),
  Place('Rouen', 49.4, 1.1),
  Place('Saint-Étienne', 45.4, 4.4),
  Place('Strasbourg', 48.6, 7.8),
  Place('Toulon', 43.1, 5.9),
  Place('Toulouse', 43.6, 1.4),
  Place('Tours', 47.4, 0.7),
  Place('Troyes', 48.3, 4.1),
  Place('Valence', 44.9, 4.9),
];

const placesDk = <Place>[
  Place('Aabenraa', 55.0, 9.4),
  Place('Aalborg', 57.0, 9.9),
  Place('Aarhus', 56.1, 10.2),
  Place('Esbjerg', 55.5, 8.4),
  Place('Fredericia', 55.5, 9.8),
  Place('Frederikshavn', 57.5, 10.6),
  Place('Grenaa', 56.4, 10.9),
  Place('Haderslev', 55.2, 9.5),
  Place('Helsingør', 56.0, 12.6),
  Place('Herning', 56.1, 9.0),
  Place('Hillerød', 56.0, 12.3),
  Place('Hjørring', 57.5, 9.9),
  Place('Holbæk', 55.7, 11.7),
  Place('Holstebro', 56.4, 8.6),
  Place('Horsens', 55.9, 9.8),
  Place('Kalundborg', 55.7, 11.1),
  Place('Kolding', 55.5, 9.5),
  Place('København', 55.7, 12.6),
  Place('Køge', 55.5, 12.2),
  Place('Nyborg', 55.3, 10.8),
  Place('Nykøbing Falster', 54.8, 11.9),
  Place('Næstved', 55.2, 11.8),
  Place('Odense', 55.4, 10.4),
  Place('Randers', 56.5, 10.1),
  Place('Roskilde', 55.6, 12.1),
  Place('Rønne', 55.1, 14.7),
  Place('Silkeborg', 56.2, 9.6),
  Place('Skagen', 57.7, 10.6),
  Place('Skive', 56.5, 9.1),
  Place('Slagelse', 55.4, 11.3),
  Place('Svendborg', 55.0, 10.6),
  Place('Sønderborg', 54.9, 9.8),
  Place('Thisted', 57.0, 8.7),
  Place('Tønder', 55.0, 8.8),
  Place('Varde', 55.6, 8.5),
  Place('Vejle', 55.7, 9.6),
  Place('Viborg', 56.5, 9.4),
];
