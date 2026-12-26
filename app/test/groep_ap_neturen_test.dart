// Germany, § 14a EnWG Modul 3: the hours of the grid companies from their
// own price sheets for 2027 (app/regels/tariffs.json, "grid_fee"). The user
// picks the company next to a fixed price; nothing is picked by itself and
// it is never a contract of its own. Sources are in the rules.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';

final _winter = DateTime(2027, 1, 13, 12), _summer = DateTime(2027, 7, 14, 12);

T _on<T>(DateTime day, T Function() body) => withClock(
    Clock.fixed(DateTime.utc(day.year, day.month, day.day, 11)), body);

Settings _home(
        {String town = 'Berlin',
        Country country = Country.de,
        double lat = 52.5,
        double lon = 13.4}) =>
    Settings(
        placeName: town,
        country: country,
        lat: lat,
        lon: lon,
        hasPanels: true,
        contract: Contract(kind: ContractKind.single));

/// The day as "00 o, 06 m, …": o cheap, m normal, p expensive.
String _day(String id, DateTime day) {
  final t = gridFeePresets.firstWhere((t) => t.id == id);
  final out = <String>[];
  Band? last;
  for (var q = 0; q < 96; q++) {
    final b = t.bandAt(DateTime(day.year, day.month, day.day, 0, q * 15), false);
    if (b == last) continue;
    last = b;
    final m = q * 15 % 60;
    out.add('${'${q ~/ 4}'.padLeft(2, '0')}${m == 0 ? '' : ':$m'} ${b.name[0]}');
  }
  return out.join(', ');
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('the hours as the price sheets give them', () {
    expect(_day('de_m3_berlin', _winter),
        '00 o, 06 m, 17:15 p, 20:15 m, 22 o');
    expect(_day('de_m3_netzebw', _summer), '00 m, 10 o, 14 m, 17 p, 22 m');
    expect(_day('de_m3_ewe', _winter), '00 o, 05 m, 16:30 p, 20:30 m, 23 o');
    expect(_day('de_m3_gelsenwasser', _summer),
        '00 m, 06:45 p, 07:45 m, 09:45 o, 17:15 m, 19:30 p, 22:30 m');
  });

  test('only in the quarters the company names', () {
    expect(_day('de_m3_duesseldorf', DateTime(2027, 3, 31)),
        '00 m, 02 o, 05 m, 17 p, 20 m');
    expect(_day('de_m3_duesseldorf', DateTime(2027, 4, 1)), '00 m');
    expect(_day('de_m3_duesseldorf', DateTime(2027, 9, 30)), '00 m');
    expect(_day('de_m3_duesseldorf', DateTime(2027, 10, 1)),
        '00 m, 02 o, 05 m, 17 p, 20 m');
    expect(_day('de_m3_westfalen_weser', _winter), '00 m');
    expect(_day('de_m3_westfalen_weser', _summer),
        '00 m, 11 o, 16 m, 17 p, 21 m');
  });

  test('hours from a preliminary sheet are read again once the final one is '
      'due', () {
    final rules = (jsonDecode(File('regels/tariffs.json').readAsStringSync())
        as Map<String, dynamic>)['rules'] as List;
    for (final r in rules.cast<Map<String, dynamic>>()) {
      if (r['grid_fee'] != true) continue;
      if (!'${r['note']}'.contains('check the final one')) continue;
      expect('${r['review_by']}'.compareTo('2027-01-31'), lessThanOrEqualTo(0),
          reason: '${r['id']}');
    }
  });

  test('each has cheap, normal and dear hours, and only in 2027', () {
    final fees = tariffRules.where((r) => r.gridFee).toList();
    expect(fees.length, greaterThan(80));
    for (final r in fees) {
      expect(r.listed, isFalse, reason: r.id);
      expect(r.where.every((w) => w.cc == 'DE' && !w.auto), isTrue,
          reason: r.id);
      expect([_winter, _summer, DateTime(2027, 4, 14)].any((d) {
        final s = _day(r.id, d);
        return ['o', 'm', 'p'].every((b) => s.contains(' $b'));
      }), isTrue, reason: r.id);
      expect(r.meta.validFrom, '2027-01-01', reason: r.id);
      expect(r.meta.validUntil, '2027-12-31', reason: r.id);
    }
    expect(gridFeesFor(_home().tariffPlace, now: DateTime(2026, 11, 1)),
        isEmpty);
    expect(gridFeesFor(_home().tariffPlace, now: DateTime(2028)), isEmpty);
  });

  test('never a contract of its own, and nothing picked by itself', () {
    final s = _home();
    expect(presetsFor(s.tariffPlace, now: _winter).where((t) => t.id.startsWith('de_m3')),
        isEmpty);
    expect(s.gridFee, isNull);
    expect(s.tariffSchedule, isNull);
  });

  test("the town's own company first", () {
    expect(gridFeesFor(_home().tariffPlace, now: _winter).first.id,
        'de_m3_berlin');
    expect(
        gridFeesFor(_home(town: 'Kiel', lat: 54.32, lon: 10.14).tariffPlace,
                now: _winter)
            .first
            .id,
        'de_m3_kiel');
    expect(
        gridFeesFor(_home(town: 'Utrecht', country: Country.nl).tariffPlace,
            now: _winter),
        isEmpty);
  });

  test('picked: its hours count, before typed ones', () => _on(_winter, () {
    final s = _home()
      ..gridCheapBlocks = const [HourBlock(12 * 60, 13 * 60)]
      ..gridFeeId = 'de_m3_berlin';
    final t = s.tariffSchedule!;
    expect(t.bandAt(DateTime(2027, 1, 13, 3)), Band.offPeak);
    expect(t.bandAt(DateTime(2027, 1, 13, 12)), Band.mid);
    expect(t.bandAt(DateTime(2027, 1, 13, 18)), Band.peak);
    expect(gridHoursSummary(s), 'Stromnetz Berlin');
  }));

  test('a quarter with one fee all day: one price, no schedule', () {
    final s = _home(town: 'Düsseldorf')..gridFeeId = 'de_m3_duesseldorf';
    expect(_on(_winter, () => s.tariffSchedule), isNotNull);
    expect(_on(_summer, () => s.gridFee), isNotNull);
    expect(_on(_summer, () => s.tariffSchedule), isNull);
  });

  test('stored, read back and forgotten in another country', () {
    final s = _home()..gridFeeId = 'de_m3_berlin';
    expect(Settings.fromJson(s.toJson()).gridFeeId, 'de_m3_berlin');
    expect(_home().toJson().containsKey('gridFeeId'), isFalse);
    expect(Settings.fromJson(s.toJson()..['gridFeeId'] = 3).gridFeeId, isNull);
    s.forgetCountryContract();
    expect(s.gridFeeId, isNull);
    // A rule that is gone: as if nothing was picked.
    expect((_home()..gridFeeId = 'de_m3_gone').gridFee, isNull);
  });

  testWidgets('pick the company in the settings',
      (tester) => _on(_winter, () async {
    final s = _home();
    var saved = 0;
    await tester.pumpWidget(MaterialApp(
        home: GridHoursScreen(settings: s, save: () async => saved++)));
    await tester.tap(find.byKey(const ValueKey('net_modul3')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('net_modul3_zoek')), 'dussel');
    await tester.pump();
    expect(find.byKey(const ValueKey('net_modul3_de_m3_berlin')), findsNothing);
    await tester
        .tap(find.byKey(const ValueKey('net_modul3_de_m3_duesseldorf')));
    await tester.pumpAndSettle();
    expect(s.gridFeeId, 'de_m3_duesseldorf');
    expect(saved, 1);
    expect(find.text('Netzgesellschaft Düsseldorf'), findsOneWidget);
    expect(find.textContaining('02:00'), findsNWidgets(2),
        reason: 'the first and the last quarter');
    expect(find.text(S.netUrenToevoegen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('net_modul3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('net_modul3_weet_niet')));
    await tester.pumpAndSettle();
    expect(s.gridFeeId, isNull);
    expect(find.text(S.netUrenToevoegen), findsOneWidget);
  }));

  test('the hours of a night are one stretch', () {
    final fee = gridFeePresets.firstWhere((t) => t.id == 'de_m3_berlin');
    final lines = _on(_winter, () => gridFeeLines(fee));
    expect(lines, hasLength(2));
    expect(lines.first, contains(rangeText('22:00', '06:00')));
    expect(lines.first, isNot(contains('24:00')));
  });
}
