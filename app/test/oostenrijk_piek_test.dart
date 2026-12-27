// Austria's charge on the month's highest quarter-hour starts on another
// day in Carinthia (with Klagenfurt), in Salzburg and in the Kleinwalsertal
// than elsewhere.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show peakChargeNote;

Settings _home(String name, {String? area, double lon = 13}) => Settings(
    placeName: name,
    lat: 47,
    lon: lon,
    country: Country.at,
    placeArea: area);

/// The capacity rule in [s] at noon on [day] ("2027-07-01"), or null.
String? _peak(Settings s, String day) => withClock(
    Clock.fixed(DateTime.parse('${day}T10:00:00Z')),
    () => s.peakChargeRule?.meta.id);

void main() {
  setUp(() => useLanguage(AppLanguage.de));

  final carinthia = {
    for (final n in ['Klagenfurt', 'Villach', 'Wolfsberg']) n: _home(n),
    'Viktring': _home('Viktring', area: 'Carinthia'),
    'Ebenthal': _home('Ebenthal', area: 'Carinthia'),
  };
  final salzburg = {
    for (final n in ['Salzburg', 'Zell am See']) n: _home(n),
    'Hallein': _home('Hallein', area: 'Salzburg'),
  };
  final elsewhere = {
    for (final n in ['Wien', 'Graz', 'Lienz', 'Bad Ischl']) n: _home(n),
    'Wolfsberg (Styria)': _home('Wolfsberg', area: 'Styria'),
    'Ebenthal (Lower Austria)': _home('Ebenthal', area: 'Lower Austria'),
    'Bregenz': _home('Bregenz', lon: 9.7),
    'Mittelberg (Bludenz)':
        _home('Mittelberg', area: 'Vorarlberg', lon: 9.9),
    'Hirschegg (Styria)': _home('Hirschegg', area: 'Styria', lon: 15),
    'Schröcken': _home('Schröcken', area: 'Vorarlberg', lon: 10.1),
  };
  final kleinwalsertal = {
    for (final n in [
      'Hirschegg', 'Höfle', 'Mittelberg', 'Riezlern', 'Schwende', 'Westegg', //
    ])
      n: _home(n, area: 'Vorarlberg', lon: 10.2),
    'Baad': _home('Baad', area: 'Vorarlberg', lon: 10.1),
  };

  test('Carinthia and Klagenfurt: from 1 July 2027', () {
    carinthia.forEach((name, s) {
      expect(_peak(s, '2027-06-30'), isNull, reason: name);
      expect(_peak(s, '2027-07-01'), 'capacity-at-2', reason: name);
      expect(_peak(s, '2028-07-01'), 'capacity-at-2', reason: name);
    });
  });

  test('Salzburg: from 1 October 2027', () {
    salzburg.forEach((name, s) {
      expect(_peak(s, '2027-07-01'), isNull, reason: name);
      expect(_peak(s, '2027-09-30'), isNull, reason: name);
      expect(_peak(s, '2027-10-01'), 'capacity-at-5', reason: name);
      expect(_peak(s, '2028-07-01'), 'capacity-at-5', reason: name);
    });
  });

  test('the rest of Austria: from 1 January 2028', () {
    elsewhere.forEach((name, s) {
      expect(_peak(s, '2027-07-01'), isNull, reason: name);
      expect(_peak(s, '2027-10-01'), isNull, reason: name);
      expect(_peak(s, '2027-12-31'), isNull, reason: name);
      expect(_peak(s, '2028-01-01'), 'capacity-at', reason: name);
    });
  });

  test('the Kleinwalsertal: from 1 July 2028', () {
    kleinwalsertal.forEach((name, s) {
      expect(_peak(s, '2028-01-01'), isNull, reason: name);
      expect(_peak(s, '2028-06-30'), isNull, reason: name);
      expect(_peak(s, '2028-07-01'), 'capacity-at-kwt', reason: name);
    });
  });

  test('the plan says "one after another" for the highest peak', () {
    withClock(Clock.fixed(DateTime.utc(2027, 7, 1, 10)), () {
      final s = carinthia['Klagenfurt']!;
      expect(s.oneMachineAtATime, isTrue);
      expect(peakChargeNote(s), S.piekNotitie);
      expect(Country.at.hasPeakChargeIn(null, adm: s.ruleAdm), isTrue);
    });
  });

  test('the rules screen lists one start day, the one of the state', () {
    final now = DateTime.utc(2026, 12, 26, 12);
    List<String> ids(Settings s) => [
          for (final e in rulesFor(s.rulePlaces, s.tariffPlace, now: now))
            if (e.kind == RuleKind.capacity) e.meta.id,
        ];
    expect(ids(carinthia['Klagenfurt']!), ['capacity-at-2']);
    expect(ids(carinthia['Viktring']!), ['capacity-at-2']);
    expect(ids(salzburg['Salzburg']!), ['capacity-at-5']);
    expect(ids(elsewhere['Wien']!), ['capacity-at']);
    expect(ids(kleinwalsertal['Riezlern']!), ['capacity-at-kwt']);
    // The other Austrian rules stay.
    Set<String> rest(Settings s) => {
          for (final e in rulesFor(s.rulePlaces, s.tariffPlace, now: now))
            if (e.kind != RuleKind.capacity) e.meta.id,
        };
    expect(rest(carinthia['Klagenfurt']!), rest(elsewhere['Wien']!));
  });

  test('every listed Austrian town has the state of the place list', () {
    final villages = [
      for (final line in File('assets/places_villages.tsv').readAsLinesSync())
        if (line.split('\t') case [final n, final la, final lo, 'AT', final a, ...])
          (n, double.parse(la), double.parse(lo), a),
    ];
    for (final p in placesAt) {
      final near = [
        for (final (n, la, lo, a) in villages)
          if (n == p.name &&
              (la - p.lat).abs() < 0.11 &&
              (lo - p.lon).abs() < 0.11)
            a,
      ];
      expect(near, isNotEmpty, reason: p.name);
      expect(austrianState(p.name, null, p.lon),
          austrianState(p.name, near.first, p.lon),
          reason: p.name);
    }
    final states = {for (final v in villages) v.$4};
    expect(states, containsAll(['Carinthia', 'Salzburg', 'Vorarlberg']));
    // Each village of the Kleinwalsertal once, all in the valley.
    final valley = [
      for (final (n, la, lo, a) in villages)
        if (austrianState(n, a, lo) == 'AT-KWT') (n, la, lo),
    ];
    expect({for (final v in valley) v.$1}, kleinwalsertal.keys.toSet());
    expect(valley, hasLength(kleinwalsertal.length));
    for (final (n, la, lo) in valley) {
      expect(la, inInclusiveRange(47.3, 47.4), reason: n);
      expect(lo, inInclusiveRange(10.1, 10.22), reason: n);
    }
  });

  test('other countries keep their own state code or none', () {
    final s = Settings(
        placeName: 'Salzburg', lat: 52, lon: 5, country: Country.nl);
    expect(s.ruleAdm, isNull);
    expect(ruleWhere(Country.at), 'AT');
  });
}
