/// The other ways a town's name is typed, and a town with something behind
/// it ("Portland, Oregon", "10115 Berlin"): used by the two searches of
/// the place picker (place_picker.dart).
library;

import '../data/places.dart';

/// Short forms at the start of a word group, with what they stand for.
const _shortForms = {
  'st': ['saint', 'sankt', 'sint', 'sainte'],
  'ste': ['sainte'],
  'saint': ['st'],
  'sankt': ['st'],
  'mt': ['mount'],
  'mount': ['mt'],
  'ft': ['fort'],
  'fort': ['ft'],
};

final _digraph = RegExp('[aou]e');
final _special = RegExp('[äöüøæ]', caseSensitive: false);

/// Other spellings of the folded query [q] that name the same town: the
/// first word's short form written out, or the other way round.
List<String> otherForms(String q) {
  final space = q.indexOf(' ');
  if (space < 0) return const [];
  return [
    for (final w in _shortForms[q.substring(0, space)] ?? const <String>[])
      '$w${q.substring(space)}',
  ];
}

/// [q] without an apostrophe that was left out while typing: "kings lynn"
/// also as "king s lynn", "coeur dalene" as "coeur d alene" (the marks
/// count as a space, [foldForSearch]).
List<String> _apostropheForms(String q) {
  final genitive = q.replaceAllMapped(
      RegExp(r"([a-z]{3,})s(?= |$)"), (m) => '${m[1]} s');
  final elision = q.replaceAllMapped(
      RegExp(r'(^| )([dlo])(?=[aeiouhy][a-z]{2}|b[a-z]{3}|c[a-z]{3})'),
      (m) => '${m[1]}${m[2]} ');
  return {genitive, elision}.where((f) => f != q).toList();
}

/// [typed] without the parts that hold a digit: "10115 Berlin" and
/// "Paris 15e" name a town. With a Dutch postcode its two letters go too.
/// Folded; empty when nothing is left.
String withoutNumbers(String typed) {
  final t = foldForSearch(typed.trim())
      .replaceAll(RegExp(r'(?<= |^)\d{4} [a-z]{2}(?= |$)'), ' ');
  return t.split(' ').where((w) => w.isNotEmpty && !_digit.hasMatch(w)).join(' ');
}

final _digit = RegExp(r'\d');

/// Whether [typed] reads as a postcode, not a town: it starts with a
/// digit ("3701", "10115"), or beside its numbers it has at most the few
/// letters of a code ("SW1A 1AA", "M5V 3L9", "D-10115", "LV-1010"). The
/// town lists have no postcodes (the app asks for a town, never an
/// address).
bool looksLikePostcode(String typed) {
  if (!_digit.hasMatch(typed)) return false;
  if (RegExp(r'^\s*\d').hasMatch(typed)) return true;
  return withoutNumbers(typed).split(' ').every((w) => w.length <= 3);
}

/// The names a place answers to, folded, without what tells it apart
/// ("Portland (Oregon)", "Perth, ON": "portland", "perth").
Iterable<String> _names(Place p) sync* {
  for (final n in [
    p.name,
    ?p.ascii,
    ...?p.otherNames,
    ...?listedOtherNames[p.name],
  ]) {
    yield foldForSearch(n);
    final cut = n.indexOf(RegExp(r'[(,/]'));
    if (cut > 0) yield foldForSearch(n.substring(0, cut));
  }
}

/// Searches [typed] with [direct] (a folded query and how many hits), and
/// where that gives nothing in the ways people also write a town:
///
/// * ä, ö, ü, ø as ae, oe, ue ("Muenchen", "Koebenhavn"): that town first;
/// * "Mt", "Ft", "St" for the full word, or the other way round;
/// * without the apostrophe ("Kings Lynn");
/// * with a postcode or number beside it ("10115 Berlin", "Dublin 4");
/// * with a province, state, country or river behind it, in full or
///   short ("Bergen, Limburg", "Los Angeles CA", "Frankfurt a. M.").
///
/// [areaNames]: a place's province or state, in the words a user may type.
List<Place> searchAllForms(
  String typed,
  int limit,
  List<Place> Function(String q, int limit) direct,
  Iterable<String> Function(Place p) areaNames,
) {
  final q = foldForSearch(typed.trim());
  final hits = _forms(q, limit, direct);
  // Only names that hold it somewhere ("East Los Angeles, CA" for "Los
  // Angeles CA"): the town itself may still follow below, and goes first.
  final starts = [q, ...otherForms(q)];
  if (hits.isNotEmpty && !q.contains(' ') ||
      hits.any((p) => _names(p).any((n) =>
          starts.any((x) => n.startsWith(x) || x.startsWith('$n '))))) {
    return hits;
  }
  return {..._indirect(q, typed, limit, direct, areaNames), ...hits}
      .take(limit)
      .toList();
}

List<Place> _indirect(
  String q,
  String typed,
  int limit,
  List<Place> Function(String q, int limit) direct,
  Iterable<String> Function(Place p) areaNames,
) {
  for (final f in _apostropheForms(q)) {
    final h = _forms(f, limit, direct);
    if (h.isNotEmpty) return h;
  }
  final words = withoutNumbers(typed);
  if (words != q && words.length > 2) {
    final h = _forms(words, limit, direct);
    if (h.isNotEmpty) return h;
  }
  return _qualified(words, limit, direct, areaNames);
}

List<Place> _forms(
    String q, int limit, List<Place> Function(String, int) direct) {
  final out = <Place>[];
  void add(Iterable<Place> more) {
    for (final p in more) {
      if (out.length < limit && !out.contains(p)) out.add(p);
    }
  }

  if (_digraph.hasMatch(q)) {
    final plain = q.replaceAllMapped(_digraph, (m) => m[0]![0]);
    // Only towns that really have such a letter: "Goes" is no "Gös".
    add(direct(plain, 60).where((p) =>
        _special.hasMatch(p.name) && _names(p).any((n) => n == plain)));
  }
  final others = [for (final f in otherForms(q)) (f, direct(f, limit))];
  // A listed town (without a province of its own) before the villages:
  // "Saint Louis" is first of all St. Louis.
  for (final (f, hits) in others) {
    add(hits.where((p) =>
        p.area == null && _names(p).any((n) => n.startsWith(f))));
  }
  add(direct(q, limit));
  for (final (_, hits) in others) {
    add(hits);
  }
  return out;
}

/// Whether [typed] is a full name of [p], also as "Koeln" or "St Gallen"
/// is ([p]'s own list name, or without the province behind it).
bool isNameOf(String typed, Place p) {
  final q = foldForSearch(typed.trim());
  final ways = {
    q,
    ...otherForms(q),
    if (_special.hasMatch(p.name))
      q.replaceAllMapped(_digraph, (m) => m[0]![0]),
  };
  return _names(p).any(ways.contains);
}

/// "Town and what follows it": the last words dropped one by one until a
/// town of that name is left. Those whose name or province goes with the
/// dropped words come alone; without one, every town of that name.
List<Place> _qualified(
  String words,
  int limit,
  List<Place> Function(String, int) direct,
  Iterable<String> Function(Place) areaNames,
) {
  // "a/d", "ad", "aan de": three ways to write the same.
  final all = words.replaceAll(RegExp(r'(?<= )ad(?= )'), 'a d').split(' ');
  for (var n = all.length - 1; n > 0; n--) {
    final base = all.take(n).join(' ');
    if (base.length < 3) return const [];
    final rest = all.sublist(n);
    final exact = <Place>[], fits = <Place>[];
    for (final p in _forms(base, 400, direct)) {
      final names = _names(p).toList();
      final same = names.contains(base);
      if (!same && !names.any((k) => k.startsWith('$base '))) continue;
      if (same) exact.add(p);
      if (names.any((k) =>
              k.startsWith(base) && _inOrder(rest, k.substring(base.length))) ||
          same && areaNames(p).any((a) => _isArea(rest, foldForSearch(a)))) {
        fits.add(p);
      }
    }
    if (fits.isNotEmpty) {
      // "San Diego, CA": the city itself has no state in the list; it comes
      // before the longer names that have one.
      if (!fits.any(exact.contains)) {
        fits.insertAll(0, exact.where((p) => p.area == null));
      }
      return fits.take(limit).toList();
    }
    if (exact.isNotEmpty) return exact.take(limit).toList();
  }
  return const [];
}

/// Whether each of [typed] starts a word of [name], in that order.
bool _inOrder(List<String> typed, String name) {
  final words = name.split(' ').where((w) => w.isNotEmpty).iterator;
  for (final t in typed) {
    do {
      if (!words.moveNext()) return false;
    } while (!words.current.startsWith(t));
  }
  return true;
}

/// Whether [typed] names [area]: its beginning, or its first letters
/// ("nh": Noord-Holland), or its code ("tx").
bool _isArea(List<String> typed, String area) {
  final t = typed.join(' ');
  if (t == area) return true;
  if (t.length > 2 && area.startsWith(t)) return true;
  final initials =
      area.split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).join();
  return t.length > 1 && initials == t;
}
