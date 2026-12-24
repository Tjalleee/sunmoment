// The money since the start values each kWh at what it was worth in the
// year it was saved (review 7 November 2026): in the Netherlands with
// feed-in costs a kWh of 2026 saved only those costs, and stays worth
// that after 1 January 2027; new kWh count the whole gap. The total must
// not jump when the year turns, nor show "terugverdiend" early.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/why_text.dart';

/// €0,25 to buy, €0,06 back, €0,12 feed-in costs: €0,12 per kWh while it
/// nets (2026), €0,31 after.
const _withCost =
    OwnTariff(price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
const _de = OwnTariff(price: 0.35, export: 0.08, currency: 'EUR');

Settings _nl() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    ownTariff: _withCost);

Settings _germany({OwnTariff? own}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: own);

final _nov3 = DateTime(2026, 11, 3);
final _dec30 = DateTime(2026, 12, 30);
final _jan5 = DateTime(2027, 1, 5);

Future<T> _at<T>(DateTime day, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

double _kwhOf(String id) => 2.0;

/// Logs a run of [id] on [day] that saved [saved] kWh, with the clock on
/// that day.
Future<SunLog> _run(DateTime day, String id, double saved) => _at(day, () async {
      final log = await SunLog.load();
      await log.logDone(day, id, kwhOf: _kwhOf, savedKwh: saved);
      return log;
    });

double? _since(Settings s, SunLog log, DateTime day) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    () => savedSinceStart(
        settings: s, sun: log, shift: ShiftLog([]), today: day));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() => usePlaceZone(null));

  test('NL with feed-in costs: 2026 kWh keep their 2026 value in 2027',
      () async {
    await _run(_nov3, 'wasmachine', 5);
    final log = await _run(DateTime(2026, 11, 4), 'vaatwasser', 5);
    expect(log.savedByYear, {2026: 10.0});
    final s = _nl();
    expect(_since(s, log, _nov3), closeTo(10 * 0.12, 1e-9));
    // The year turns: the same 10 kWh, the same money (not 10 × €0,31).
    expect(_since(s, log, _jan5), closeTo(10 * 0.12, 1e-9));

    // A new run in 2027 counts the whole gap.
    final later = await _run(_jan5, 'wasmachine', 2);
    expect(later.savedByYear, {2026: 10.0, 2027: 2.0});
    expect(_since(s, later, _jan5), closeTo(10 * 0.12 + 2 * 0.31, 1e-9));

    // Kept across a save and a load.
    final again = await _at(_jan5, SunLog.load);
    expect(again.savedByYear, {2026: 10.0, 2027: 2.0});
    expect(_since(s, again, _jan5), closeTo(10 * 0.12 + 2 * 0.31, 1e-9));
  });

  test('NL: the year change does not show "terugverdiend" early', () async {
    final log = await _run(_nov3, 'wasmachine', 10);
    const price = 2.0;
    bool reached(DateTime day) {
      final v = _since(_nl(), log, day);
      return v != null && v >= price;
    }

    expect(reached(_nov3), isFalse); // €1,20
    // Before the fix 10 kWh × €0,31 = €3,10 from 1 January 2027.
    expect(reached(_jan5), isFalse);
    expect(await earnedBackShowsToday('2027-01-05', reached: reached(_jan5)),
        isFalse);
    // The money still grows with new kWh: 3 more at €0,31 → €2,13.
    final more = await _run(_jan5, 'vaatwasser', 3);
    expect(_since(_nl(), more, _jan5), closeTo(1.2 + 0.93, 1e-9));
  });

  test('an older log without years: its kWh count as 2026, not jump',
      () async {
    // 20 kWh counted before the years were kept.
    final old = SunLog([
      for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
    ], null, 20.0);
    expect(old.savedByYear, isEmpty);
    expect(old.lifetimeSavedByYear(_kwhOf, todayYear: 2027), {2026: 20.0});
    expect(_since(_nl(), old, _nov3), closeTo(20 * 0.12, 1e-9));
    expect(_since(_nl(), old, _jan5), closeTo(20 * 0.12, 1e-9));

    // Then a run in 2027: the old 20 stay 2026, the new one 2027.
    await _at(_jan5, () => old.save());
    final log = await _run(_jan5, 'wasmachine', 1);
    expect(log.lifetimeSavedByYear(_kwhOf, todayYear: 2027),
        {2026: 20.0, 2027: 1.0});
    expect(_since(_nl(), log, _jan5), closeTo(20 * 0.12 + 0.31, 1e-9));
  });

  test('undo takes the kWh out of their year', () async {
    await _run(_nov3, 'wasmachine', 4);
    final log = await _run(_jan5, 'vaatwasser', 3);
    await _at(_jan5, () => log.unlogDone(_nov3, 'wasmachine', kwhOf: _kwhOf));
    expect(log.savedByYear, {2027: 3.0});
    expect(log.lifetimeSaved, closeTo(3, 1e-9));
    expect(_since(_nl(), log, _jan5), closeTo(3 * 0.31, 1e-9));
  });

  test('measured over the turn of the year: each run at its year', () async {
    await _run(_dec30, 'wasmachine', 5);
    final log = await _run(_jan5, 'vaatwasser', 2);
    final m = withClock(
        Clock.fixed(placeToUtc(DateTime(2027, 1, 5, 9, 40))),
        () => measuredBetween(
            settings: _nl(),
            sun: log,
            shift: ShiftLog([]),
            fromDay: '2026-12-01',
            toDay: '2027-01-05',
            today: _jan5));
    expect(m.sunSavedKwh, closeTo(7, 1e-9));
    expect(m.money, closeTo(5 * 0.12 + 2 * 0.31, 1e-9));
  });

  test('a country without an end of netting: the same as before', () async {
    await _run(_nov3, 'wasmachine', 5);
    final log = await _run(_jan5, 'vaatwasser', 3);
    // Own tariff: 8 kWh × €0,27, whatever the year.
    final own = _germany(own: _de);
    expect(_since(own, log, _jan5), closeTo(8 * 0.27, 1e-9));
    // The country's cautious range: 8 kWh × its low end, as before.
    final range = _germany();
    final low = range.savingsAt(_jan5).gap!.low;
    expect(_since(range, log, _jan5), closeTo(8 * low, 1e-9));
    expect(worthNow(range.savingsAt(_jan5), 8, _jan5), closeTo(8 * low, 1e-9));
    // An older log without years: unchanged too.
    final old = SunLog(['2026-10-10|wasmachine'], null, 6.0);
    expect(_since(own, old, _jan5), closeTo(6 * 0.27, 1e-9));
  });

  group('screens', () {
    // 10 kWh saved in 2026 (€0,12 each), 2 in 2027 (€0,31 each).
    SunLog twoYears() => SunLog(
        ['2026-11-03|wasmachine', '2027-01-05|vaatwasser'],
        null,
        4.0,
        null,
        null,
        2,
        null,
        null,
        12.0,
        {2026: 10.0, 2027: 2.0});

    test('"Zo rekenen we" adds up to the realized total, per year', () {
      withClock(Clock.fixed(placeToUtc(DateTime(2027, 1, 5, 9, 40))), () {
        final why = totalSavingWhy(
            settings: _nl(),
            currency: 'EUR',
            sunSavedKwh: 12,
            cheapMoney: 0,
            sunByYear: {2026: 10, 2027: 2},
            total: 'totaal');
        final texts = [for (final l in why.lines) l.text];
        expect(texts,
            contains(S.somInJaar(2026, ltrPart(kwhTimes(10, 'EUR', 0.12, 1.2)))));
        expect(texts,
            contains(S.somInJaar(2027, ltrPart(kwhTimes(2, 'EUR', 0.31, 0.62)))));
        expect(texts, contains(S.somOpZon(ltrPart(amountText('EUR', 1.82)))));
        // One year: the one sum, as before.
        final one = totalSavingWhy(
            settings: _nl(),
            currency: 'EUR',
            sunSavedKwh: 2,
            cheapMoney: 0,
            sunByYear: {2027: 2},
            total: 'totaal');
        expect([for (final l in one.lines) l.text],
            contains(S.somOpZon(ltrPart(kwhTimes(2, 'EUR', 0.31, 0.62)))));
        expect(one.lines.any((l) => l.text.startsWith('In 2026')), isFalse);
      });
    });

    testWidgets('overview since the start in 2027: each year at its value',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await _at(_jan5, () async {
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: [
              for (final l in AppLanguage.values)
                Locale(l.languageCode, l.countryCode)
            ],
            locale: Locale(appLanguage.value.languageCode,
                appLanguage.value.countryCode),
            home: SavingsScreen(settings: _nl(), log: twoYears())));
        await t.pumpAndSettle();
        final begin = find.byKey(const ValueKey('overzicht_begin'));
        // €1,20 + €0,62, not 12 × €0,31 = €3,72.
        expect(
            find.descendant(
                of: begin,
                matching: find.textContaining(
                    S.eigenTarief(S.maandBespaard('€\u00A01,82')))),
            findsOneWidget);
        expect(find.descendant(of: begin, matching: find.textContaining('3,72')),
            findsNothing);
        expect(t.takeException(), isNull);
      });
    });
  });
}
