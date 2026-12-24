// Group W (round 5): "Je besparing" simulated. Random logs over New Year,
// summer time and a leap day, in six currencies; every amount the week,
// the month and "Sinds je begon" show is compared with an independent
// sum: each run's saved kWh times what a kWh was worth in its year.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show trivialMoney;

typedef _Case = ({
  String name,
  Settings Function() settings,
  String tz,
  String cur,
  // What a kWh used on the own sun is worth in a year (independent of
  // the app: the rule book's low end, or price − export + costs).
  double? Function(int year) worth,
});

final _cases = <_Case>[
  (
    name: 'DE estimate',
    settings: () => Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7),
    tz: 'Europe/Berlin',
    cur: 'EUR',
    worth: (y) => 0.20,
  ),
  (
    name: 'DE own tariff',
    settings: () => Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        ownTariff:
            const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR')),
    tz: 'Europe/Berlin',
    cur: 'EUR',
    worth: (y) => 0.27,
  ),
  (
    name: 'DK estimate',
    settings: () => Settings(
        country: Country.dk, placeName: 'Aarhus', lat: 56.15, lon: 10.2),
    tz: 'Europe/Copenhagen',
    cur: 'DKK',
    // The researched amount holds until the end of 2027.
    worth: (y) => y <= 2027 ? 0.30 : null,
  ),
  (
    name: 'GB estimate',
    settings: () => Settings(
        country: Country.gb, placeName: 'London', lat: 51.5, lon: -0.1),
    tz: 'Europe/London',
    cur: 'GBP',
    worth: (y) => y <= 2026 ? 0.11 : 0.18,
  ),
  (
    name: 'CH estimate',
    settings: () => Settings(
        country: Country.ch, placeName: 'Zürich', lat: 47.4, lon: 8.5),
    tz: 'Europe/Zurich',
    cur: 'CHF',
    worth: (y) => 0.15,
  ),
  (
    name: 'SE estimate',
    settings: () => Settings(
        country: Country.world,
        placeName: 'Stockholm',
        lat: 59.3,
        lon: 18.1,
        placeCc: 'SE',
        placeTz: 'Europe/Stockholm'),
    tz: 'Europe/Stockholm',
    cur: 'SEK',
    worth: (y) => 0.55,
  ),
  (
    name: 'NL own tariff with feed-in costs',
    settings: () => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        ownTariff: const OwnTariff(
            price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR')),
    tz: 'Europe/Amsterdam',
    cur: 'EUR',
    // Netting until the end of 2026: the feed-in costs alone; then all.
    worth: (y) => y <= 2026 ? 0.12 : 0.31,
  ),
];

/// New Year (a week over two years), summer time ending and starting,
/// a leap day.
final _days = [
  DateTime(2026, 12, 3),
  DateTime(2027, 1, 2),
  DateTime(2026, 10, 26),
  DateTime(2027, 3, 29),
  DateTime(2028, 2, 29),
];

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    useRegion(Country.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  for (final c in _cases) {
    for (final day in _days) {
      testWidgets('${c.name} on ${_iso(day)}', (t) async {
        t.view.physicalSize = const Size(500, 6000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        usePlaceZone(c.tz);
        final r = Random(day.millisecondsSinceEpoch ~/ 86400000 + c.name.length);
        // Runs on 50 random days of the last 60 (each day once per
        // appliance), with their own saved and used kWh.
        final own = <String>[];
        final saved = <String, double>{};
        final byYear = <int, double>{};
        for (var i = 0; i < 60; i++) {
          final d = DateTime(day.year, day.month, day.day - i);
          for (final id in ['wasmachine', 'vaatwasser']) {
            if (r.nextDouble() < 0.4) continue;
            final e = '${_iso(d)}|$id';
            own.add(e);
            final v = (r.nextDouble() * 1.2 * 100).round() / 100;
            saved[e] = v;
            byYear[d.year] = (byYear[d.year] ?? 0) + v;
          }
        }
        final total = saved.values.fold<double>(0, (a, v) => a + v);
        final log = SunLog(own, null, total * 2, null, null, own.length, null,
            saved, total, byYear);
        for (final e in own) {
          log.used[e] = saved[e]! * 2;
        }
        final s = c.settings();
        double expected(bool Function(DateTime d) keep) {
          var sum = 0.0;
          for (final e in own) {
            final d = DateTime.parse(e.split('|').first);
            if (!keep(d)) continue;
            sum += saved[e]! * (c.worth(d.year) ?? 0);
          }
          return sum;
        }

        final today = DateTime(day.year, day.month, day.day);
        final monday = weekStartOf(today);
        final week = expected((d) =>
            !d.isBefore(monday) && d.isBefore(monday.add(const Duration(days: 8))) &&
            !d.isAfter(today));
        final month =
            expected((d) => d.year == today.year && d.month == today.month);
        final life = expected((_) => true);

        await withClock(
            Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
            () async {
          await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('nl')],
            locale: const Locale('nl'),
            home: SavingsScreen(settings: s, log: log),
          ));
          await t.pumpAndSettle();
          String texts(String key) => [
                for (final w in t.widgetList<Text>(find.descendant(
                    of: find.byKey(ValueKey(key)),
                    matching: find.byType(Text))))
                  w.data ?? ''
              ].join(' | ');
          for (final (key, amount) in [
            ('overzicht_week', week),
            ('overzicht_maand', month),
            ('overzicht_begin', life),
          ]) {
            if (find.byKey(ValueKey(key)).evaluate().isEmpty) continue;
            // A hair either way: a sum that ends on half a cent rounds
            // as the floating point of either order of adding gives it.
            final lo = moneyText(c.cur, amount - 1e-7);
            final hi = moneyText(c.cur, amount + 1e-7);
            final shown = texts(key);
            if (lo == null && hi == null) continue;
            // A few cents' worth is not said ([trivialMoney]).
            if (trivialMoney(c.cur, amount)) {
              expect(shown, isNot(contains(S.maandBespaard(lo ?? '\u0000'))));
              continue;
            }
            expect(
                shown.contains(S.maandBespaard(lo ?? '\u0000')) ||
                    shown.contains(S.maandBespaard(hi ?? '\u0000')),
                isTrue,
                reason: '${c.name} $key on ${_iso(day)}: expected $lo in "$shown"');
          }
        });
        expect(t.takeException(), isNull);
      });
    }
  }
}
