// "Iedereen bespaart", part 2 (3 November 2026): the fire-safety line
// with the timer clause, the own habit as yardstick, Denmark's grid tariff
// per grid company (DataHub mirror), the kWh of a run spread over it
// (REFIT), "Past je contract bij je?" and the "Nu goedkoop" message.
import 'dart:convert';
import 'dart:io';

import 'helpers_settings.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/run_shape.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';

DateTime _d(int y, int m, int d, [int h = 0, int min = 0]) =>
    DateTime(y, m, d, h, min);

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

/// Radius Elnet's household tariff as the mirror wrote it (real data,
/// DatahubPricelist, 3 November 2026).
GridTariff _radius() =>
    GridTariff.parse(_fixture('prijs_net_5790000705689_2026-11-03.json'));

/// Elinord: one price all day.
GridTariff _elinord() =>
    GridTariff.parse(_fixture('prijs_net_5790001095277_2026-11-03.json'));

const _dubbel = Contract(
    kind: ContractKind.timeOfUse,
    preset: 'nl_dubbel',
    prices: {Band.peak: 0.30, Band.offPeak: 0.20},
    currency: 'EUR');

Settings _nl(Contract? c, {bool panels = false}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    contract: c,
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Settings _dk({String? grid, GridTariff? tariff, Contract? c}) => Settings(
    country: Country.dk,
    placeName: 'København',
    lat: 55.68,
    lon: 12.57,
    hasPanels: false,
    contract: c,
    dkGridId: grid,
    dkGridName: grid == null ? null : 'Radius Elnet A/S',
    dkGridTariff: tariff,
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    priceHttpClient = http.Client.new;
  });

  group('fire safety (legal review)', () {
    test('the timer clause, one short paragraph, in every language', () {
      useLanguage(AppLanguage.nl);
      expect(S.brandveilig,
          'Voor de veiligheid: laat apparaten liever niet draaien als je '
          'slaapt of niet thuis bent. '
          'Gebruik de timer alleen als dat voor jouw apparaat veilig is. '
          'Zorg voor een werkende rookmelder.');
      useLanguage(AppLanguage.en);
      expect(S.brandveilig,
          contains('Only use the timer if that is safe for your appliance.'));
      final en = S.brandveilig;
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.brandveilig, isNot(contains('\n')), reason: l.name);
        if (l != AppLanguage.en) {
          expect(S.brandveilig, isNot(en), reason: l.name);
        }
        // Three sentences: home, the timer, the smoke alarm.
        expect(S.brandveilig.length, greaterThan(60), reason: l.name);
      }
    });
  });

  group('own habit as yardstick', () {
    test('evening: compared with 17:00–22:00 instead of 07:00–22:00', () {
      final t = const TariffSchedule(
          blocks: [HourBlock(21 * 60, 7 * 60)],
          ownPrices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      final day = _d(2026, 11, 3);
      // 07–22: 14 peak hours, 1 cheap hour (21–22).
      expect(normalPrice(t, day), closeTo((14 * 0.30 + 0.20) / 15, 1e-9));
      // 17–22: 4 peak hours, 1 cheap hour.
      expect(normalPrice(t, day, habit: WashHabit.evening),
          closeTo((4 * 0.30 + 0.20) / 5, 1e-9));
      expect(normalPrice(t, day, habit: WashHabit.morning), closeTo(0.30, 1e-9));
      final at23 = placeToUtc(_d(2026, 11, 3, 23));
      expect(runSaving(t, at23, 1, habit: WashHabit.evening),
          closeTo(0.28 - 0.20, 1e-9));
    });

    test('stored only when chosen; the default stays 07:00–22:00', () {
      final s = _nl(_dubbel);
      expect(s.toJson().containsKey('habit'), isFalse);
      expect(Settings.fromJson(s.toJson()).habit, isNull);
      s.habit = WashHabit.afternoon;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      // Core batch (P053-2): the habit is off for 1.0; neither written
      // nor read, so an old file keeps the fair comparison.
      expect(back.habit, isNull);
      expect(s.toJson().containsKey('habit'), isFalse);
      expect(
          Settings.fromJson({...s.toJson(), 'habit': 'afternoon'}).habit,
          isNull);
      // An unknown value from a later version: the default.
      expect(Settings.fromJson({...s.toJson(), 'habit': 'night'}).habit, isNull);
    });

    test('the run saving of Settings follows the habit', () {
      final s = _nl(_dubbel);
      final at23 = placeToUtc(_d(2026, 11, 3, 23));
      final normal = s.runSavingOf('wasmachine', at23)!;
      s.habit = WashHabit.evening;
      // 17–22 on a weekday is all peak too (dal from 23:00): the same.
      expect(s.runSavingOf('wasmachine', at23), closeTo(normal, 1e-9));
      s.contract = const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(21 * 60, 7 * 60)],
          prices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      s.habit = null;
      final wide = s.runSavingOf('wasmachine', at23)!;
      s.habit = WashHabit.evening;
      expect(s.runSavingOf('wasmachine', at23)!, lessThan(wide));
    });

    testWidgets('the overview explains the yardstick', (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        await t.runAsync(() async {
          final log = await ShiftLog.load();
          await log.add(const ShiftEntry('2026-11-03', 'wasmachine', 0.65));
        });
        final s = _nl(_dubbel)..habit = WashHabit.evening;
        await t.pumpWidget(
            _app(SavingsScreen(settings: s, log: SunLog([], null, 0))));
        await _settle(t);
        expect(find.text(S.goedkoopUitlegGewoonte('17:00–22:00')),
            findsOneWidget);
        expect(find.textContaining('gewoonte'), findsWidgets);
        s.habit = null;
        await t.pumpWidget(_app(SavingsScreen(
            key: UniqueKey(), settings: s, log: SunLog([], null, 0))));
        await _settle(t);
        expect(find.text(S.goedkoopUitleg), findsOneWidget);
      });
    });
  });

  group('Denmark: grid tariff per grid company', () {
    setUp(() => usePlaceZone('Europe/Copenhagen'));

    test('the mirrored file: Radius, 24 hours from the source', () {
      final r = _radius();
      expect(r.id, '5790000705689');
      expect(r.name, 'Radius Elnet A/S');
      expect(r.priceAt(_d(2026, 11, 3, 3)), closeTo(0.1062, 1e-9));
      expect(r.priceAt(_d(2026, 11, 3, 18)), closeTo(0.9556, 1e-9));
      // The tariff of 2027 is another period.
      expect(r.priceAt(_d(2027, 1, 1, 18)), closeTo(1.0434, 1e-9));
      // Outside the file: unknown.
      expect(r.dayPrices(_d(2026, 11, 2)), isNull);
      expect(r.dayPrices(_d(2027, 2, 1)), isNull);
    });

    test('bands from the company: night cheap, 17–21 dear, a flat one flat',
        () {
      final t = TariffSchedule(grid: _radius(), currency: 'DKK');
      expect(t.isDkGrid, isTrue);
      expect(t.bandAt(_d(2026, 11, 3, 2)), Band.offPeak);
      expect(t.bandAt(_d(2026, 11, 3, 12)), Band.mid);
      expect(t.bandAt(_d(2026, 11, 3, 18)), Band.peak);
      // A day outside the file: the common rule, as "Weet ik niet".
      expect(t.bandAt(_d(2027, 3, 1, 18)), Band.peak);
      expect(t.bandAt(_d(2027, 3, 1, 2)), Band.offPeak);
      final flat = planTariffDay(
          TariffSchedule(grid: _elinord(), currency: 'DKK'), _d(2026, 11, 3),
          nowUtc: placeToUtc(_d(2026, 11, 3, 8)),
          appliances: _dk().toAppliances(),
          someoneHome: true);
      expect(flat.flat, isTrue);
    });

    test('Settings: the company only counts in Denmark, "Weet ik niet" = 17–21',
        () {
      final none = _dk();
      expect(none.tariffSchedule!.preset?.id, 'dk_net');
      expect(none.tariffSchedule!.grid, isNull);
      final picked = _dk(grid: '5790000705689', tariff: _radius());
      expect(picked.tariffSchedule!.grid?.id, '5790000705689');
      // A kept file of another company does not count.
      final other = _dk(grid: '5790001095277', tariff: _radius());
      expect(other.tariffSchedule!.grid, isNull);
      // Own cheap hours are what the user pays: no grid company then.
      final own = _dk(
          grid: '5790000705689',
          tariff: _radius(),
          c: const Contract(
              kind: ContractKind.timeOfUse, blocks: [HourBlock(0, 360)]));
      expect(own.tariffSchedule!.grid, isNull);
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(picked.toJson())) as Map<String, dynamic>);
      expect(back.dkGridId, '5790000705689');
      expect(back.dkGridName, 'Radius Elnet A/S');
      expect(back.dkGridTariff, isNull); // the file is kept apart
      expect(_dk().toJson().containsKey('dkGrid'), isFalse);
    });

    // Fixer 64 (review 170): with the 25 % moms the household pays on it.
    test('money from the grid tariff only (DKK, with VAT)', () {
      final s = _dk(grid: '5790000705689', tariff: _radius());
      final at2 = placeToUtc(_d(2026, 11, 3, 2));
      final saved = s.runSavingOf('wasmachine', at2)!;
      // Against the mean tariff of 07–22 on that day; positive.
      expect(saved, greaterThan(0));
      final normal = normalPrice(s.tariffSchedule!, _d(2026, 11, 3))!;
      expect(saved, closeTo(0.65 * (normal - 0.1062 * kDkVatFactor), 1e-6));
      // Without a company: no amount (as before).
      expect(_dk().runSavingOf('wasmachine', at2), isNull);
    });

    test('rank = exchange price + grid tariff; 17–21 not forced then', () {
      final p = DayPrices.parse(_fixture('prijs_DK1_2026-11-01.json'));
      final plain = rankHours(p);
      // A flat tariff on that day: the order is the exchange price's.
      final flat = GridTariff('x', 'Flat', [
        GridPeriod('2026-11-01', '2026-11-02', List.filled(24, 0.2)),
      ]);
      double? adder(DateTime u) {
        final v = flat.priceAt(placeTime(u));
        return v == null ? null : dkkPerKwhInEurMwh(v);
      }

      final withFlat = rankHours(p, gridEurMwh: adder);
      expect(withFlat.length, plain.length);
      for (var i = 0; i < plain.length; i++) {
        // The exchange price stays what it was (negative warnings).
        expect(withFlat[i].mean, plain[i].mean);
        expect(withFlat[i].cost,
            closeTo(plain[i].mean + 0.2 * 1000 / kDkkPerEur, 1e-6));
      }
      // Without a company 17–21 is always dear; with the flat tariff the
      // exchange price alone decides.
      final h18 = plain.indexWhere((h) => placeTime(h.startUtc).hour == 18);
      expect(plain[h18].rank, PriceRank.expensive);
      final byPrice = rankHours(p, gridEurMwh: (_) => 0);
      expect(withFlat[h18].rank, byPrice[h18].rank);
      // Radius's dear evening makes 17–21 expensive by itself.
      final radius = GridTariff('r', 'Radius', [
        GridPeriod('2026-11-01', '2026-11-02',
            _radius().dayPrices(_d(2026, 11, 3))!),
      ]);
      final withRadius = rankHours(p,
          gridEurMwh: (u) => dkkPerKwhInEurMwh(radius.priceAt(placeTime(u))!));
      for (final h in withRadius) {
        final hour = placeTime(h.startUtc).hour;
        if (hour >= 17 && hour < 21) expect(h.rank, PriceRank.expensive);
      }
      // A day the file does not cover: the 17–21 rule again.
      final none = rankHours(p, gridEurMwh: (_) => null);
      expect(none[h18].rank, PriceRank.expensive);
    });

    test('the store: list, file, "only if changed", offline copy', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      priceFilesUrl = 'https://cdn.example';
      var asks = 0;
      String? sentEtag;
      priceHttpClient = () => MockClient((r) async {
            asks++;
            if (r.url.path == '/prijs/v1/net/index.json') {
              return http.Response.bytes(
                  utf8.encode(_fixture('prijs_net_index_2026-11-03.json')), 200);
            }
            if (r.url.path == '/prijs/v1/net/5790000705689.json') {
              sentEtag = r.headers['If-None-Match'];
              if (sentEtag == '"a"') return http.Response('', 304);
              return http.Response.bytes(
                  utf8.encode(
                      _fixture('prijs_net_5790000705689_2026-11-03.json')),
                  200,
                  headers: {'etag': '"a"'});
            }
            return http.Response('', 404);
          });
      final list = await DkGridStore.fetchIndex();
      expect(list!.map((c) => c.name),
          containsAll(['Radius Elnet A/S', 'N1 A/S', 'Hurup Elværk Net A/S']));
      final t1 = await DkGridStore.refresh('5790000705689');
      expect(t1!.name, 'Radius Elnet A/S');
      final t2 = await DkGridStore.refresh('5790000705689');
      expect(sentEtag, '"a"');
      expect(t2!.priceAt(_d(2026, 11, 3, 18)), closeTo(0.9556, 1e-9));
      expect((await DkGridStore.load())!.id, '5790000705689');
      // Offline: the kept copy.
      priceHttpClient =
          () => MockClient((_) async => throw const SocketException('x'));
      expect((await DkGridStore.refresh('5790000705689'))!.id,
          '5790000705689');
      // Another company offline: nothing (not Radius's prices).
      expect(await DkGridStore.refresh('5790001095277'), isNull);
      expect(asks, 3);
      // Settings.load picks the kept file up.
      final s = _dk(grid: '5790000705689');
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(s.toJson())});
      final loaded = await Settings.load();
      expect(loaded!.dkGridFor?.id, '5790000705689');
    });

    testWidgets('Settings: pick the grid company from a searchable list',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((r) async {
            final name = r.url.path.endsWith('index.json')
                ? 'prijs_net_index_2026-11-03.json'
                : 'prijs_net_5790000705689_2026-11-03.json';
            return http.Response.bytes(utf8.encode(_fixture(name)), 200);
          });
      final s = _dk();
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep_contract');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('netbedrijf')));
      expect(find.descendant(
              of: find.byKey(const ValueKey('netbedrijf')),
              matching: find.text(S.tariefWeetNiet)),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('netbedrijf')));
      await _settle(t);
      expect(find.byType(GridCompanyScreen), findsOneWidget);
      expect(find.text('N1 A/S'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('netbedrijf_zoek')), 'rad');
      await t.pump();
      expect(find.text('N1 A/S'), findsNothing);
      await t.tap(find.text('Radius Elnet A/S'));
      await _settle(t);
      expect(s.dkGridId, '5790000705689');
      expect(s.dkGridName, 'Radius Elnet A/S');
      expect(s.dkGridTariff?.id, '5790000705689');
      expect(s.tariffSchedule!.grid, isNotNull);
      // Back to "Weet ik niet".
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('netbedrijf')));
      await t.tap(find.byKey(const ValueKey('netbedrijf')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('netbedrijf_weet_niet')));
      await _settle(t);
      expect(s.dkGridId, isNull);
      expect(s.tariffSchedule!.preset?.id, 'dk_net');
      expect(t.takeException(), isNull);
    });

    testWidgets('the list does not load: say so, try again', (t) async {
      _freshPrefs();
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((_) async => http.Response('', 500));
      await t.pumpWidget(_app(const GridCompanyScreen()));
      // 23.5.1: the loading circle has a name.
      expect(
          find.byWidgetPredicate((w) =>
              w is CircularProgressIndicator &&
              w.semanticsLabel == S.winkelBezig),
          findsOneWidget);
      await _settle(t);
      expect(find.byKey(const ValueKey('netbedrijf_fout')), findsOneWidget);
      expect(find.byKey(const ValueKey('netbedrijf_weet_niet')), findsOneWidget);
      // 23.5.1: the error is said as it appears.
      expect(
          find.ancestor(
              of: find.byKey(const ValueKey('netbedrijf_fout')),
              matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.liveRegion == true)),
          findsOneWidget);
      expect(find.text(S.opnieuw), findsOneWidget);
    });

    // Fixer 66 (review 169): opened by itself after a move, the list
    // says why and does not mark "Weet ik niet" as picked.
    testWidgets('after a move: the reason, no check on "Weet ik niet"',
        (t) async {
      _freshPrefs();
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((_) async => http.Response('', 500));
      AppIcon checkIn(String key) => t.widget<AppIcon>(find.descendant(
          of: find.byKey(ValueKey(key)), matching: find.byType(AppIcon)));
      await t.pumpWidget(_app(const GridCompanyScreen()));
      await _settle(t);
      expect(find.textContaining(S.netbedrijfVerhuisd), findsNothing);
      expect(checkIn('netbedrijf_weet_niet').icon, Icons.check);
      await t.pumpWidget(_app(const GridCompanyScreen(moved: true)));
      await _settle(t);
      expect(find.textContaining(S.netbedrijfVerhuisd), findsOneWidget);
      expect(find.textContaining(S.netbedrijfHint), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('netbedrijf_weet_niet')),
              matching: find.byType(AppIcon)),
          findsNothing);
    });

    test('no mirror or not Denmark: no picker', () {
      priceFilesUrl = '';
      expect(DkGridStore.offered(_dk()), isFalse);
      priceFilesUrl = 'https://cdn.example';
      expect(DkGridStore.offered(_dk()), isTrue);
      expect(DkGridStore.offered(_nl(null)), isFalse);
    });
  });

  group('kWh over the run (REFIT)', () {
    test('shapes add up to 1 and lean the right way', () {
      for (final e in kRunShapes.entries) {
        expect(e.value.length, 8, reason: e.key);
        expect(e.value.fold(0.0, (a, b) => a + b), closeTo(1, 1e-9),
            reason: e.key);
      }
      final w = kRunShapes['wasmachine']!;
      // Heating early on: most in the first three eighths.
      expect(w[0] + w[1] + w[2], greaterThan(0.75));
      final dr = kRunShapes['wasdroger']!;
      expect(dr.first, greaterThan(dr.last));
    });

    test('pieces cut at the quarter hours, shares kept', () {
      final start = DateTime.utc(2026, 11, 3, 10, 5);
      final pieces =
          runPieces('wasmachine', start, const Duration(minutes: 120));
      expect(pieces.fold(0.0, (a, p) => a + p.share), closeTo(1, 1e-9));
      for (final p in pieces) {
        expect(p.toUtc.isAfter(p.fromUtc), isTrue);
        // No piece crosses a quarter hour.
        final q = p.fromUtc.minute ~/ 15;
        final last = p.toUtc.subtract(const Duration(seconds: 1));
        expect(last.minute ~/ 15, q);
      }
      expect(pieces.first.fromUtc, start);
      expect(pieces.last.toUtc, start.add(const Duration(minutes: 120)));
      // update 4 (u4plan, #14): own appliances spread evenly over the
      // run (before: everything in the start quarter).
      final own = runPieces('eigen_1', start, const Duration(minutes: 60));
      expect(own.fold(0.0, (a, p) => a + p.share), closeTo(1, 1e-9));
      expect(own.first.share, lessThan(1));
    });

    test('a run over the end of the cheap night pays partly peak', () {
      final t = const TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)],
          ownPrices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      // Starts 06:00, 2 hours: the first half in the night (most kWh).
      final at6 = placeToUtc(_d(2026, 11, 3, 6));
      final washer = runSaving(t, at6, 1,
          applianceId: 'wasmachine', length: const Duration(hours: 2))!;
      final dish = runSaving(t, at6, 1,
          applianceId: 'vaatwasser', length: const Duration(hours: 2))!;
      final startOnly = runSaving(t, at6, 1)!;
      expect(startOnly, closeTo(0.10, 1e-9));
      // The washer heats early (in the night): 0.12+0.43+0.28+0.05 cheap.
      expect(washer, closeTo(0.88 * 0.10, 1e-9));
      // The dishwasher uses more later: less saved.
      expect(dish, lessThan(washer));
      expect(dish, closeTo((0.08 + 0.22 + 0.06 + 0.03) * 0.10, 1e-9));
    });
  });

  group('"Past je contract bij je?"', () {
    Future<ShiftLog> logWith(List<ShiftEntry> es) async {
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      return withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        final log = await ShiftLog.load();
        for (final e in es) {
          await log.add(e);
        }
        return log;
      });
    }

    final night = [
      for (var d = 2; d <= 8; d += 3)
        ShiftEntry('2026-10-0$d', 'wasmachine', 0.65, startMin: 23 * 60),
      const ShiftEntry('2026-10-12', 'vaatwasser', 0.9, startMin: 23 * 60),
    ];

    test('night runs: the contract suits, for these appliances', () async {
      final log = await logWith(night);
      final s = _nl(_dubbel.copyWith(price: 0.27));
      final c = contractCheck(s, log, _d(2026, 11, 3))!;
      expect(c.runs, 4);
      expect(c.single, closeTo((3 * 0.65 + 0.9) * 0.27, 1e-9));
      // All in the night (dal), the washer's whole run too.
      expect(c.own, closeTo((3 * 0.65 + 0.9) * 0.20, 1e-9));
      expect(c.singleCheaper, isFalse);
    });

    test('day runs: one price would have been cheaper', () async {
      final log = await logWith([
        for (var d = 13; d <= 16; d++)
          ShiftEntry('2026-10-$d', 'wasmachine', 0.65, startMin: 10 * 60),
      ]);
      final c = contractCheck(_nl(_dubbel.copyWith(price: 0.27)), log,
          _d(2026, 11, 3))!;
      expect(c.own, closeTo(4 * 0.65 * 0.30, 1e-9));
      expect(c.singleCheaper, isTrue);
    });

    test('about the same: no verdict on a tiny difference', () {
      const c = ContractCheck(4, 1.0, 1.0004, 'EUR', kwh: 3);
      expect(c.aboutEqual, isTrue);
      expect(c.singleCheaper, isFalse);
      const d = ContractCheck(4, 1.1, 1.0, 'EUR', kwh: 3);
      expect(d.aboutEqual, isFalse);
      expect(d.singleCheaper, isTrue);
    });

    test('fewer runs: counted for the hint, the switch day kept', () async {
      final few = await logWith(night.take(2).toList());
      final s = _nl(_dubbel.copyWith(price: 0.27));
      expect(contractCheck(s, few, _d(2026, 11, 3)), isNull);
      expect(contractCheck(s, few, _d(2026, 11, 3), minRuns: 0)!.runs, 2);
      expect(contractCheck(s, few, _d(2026, 11, 3))?.since, isNull);
      s.contractSince = '2026-10-04';
      final c = contractCheck(s, few, _d(2026, 11, 3), minRuns: 0)!;
      expect(c.since, DateTime(2026, 10, 4));
      expect(c.runs, 1);
      // A switch after that month: nothing to count.
      s.contractSince = '2026-11-02';
      expect(contractCheck(s, few, _d(2026, 11, 3), minRuns: 0), isNull);
    });

    test('an old run keeps the length logged with it', () async {
      // Started 06:00 with a 60-minute program logged: all in the night,
      // whatever length the settings hold now.
      final log = await logWith([
        for (var d = 13; d <= 15; d++)
          ShiftEntry('2026-10-$d', 'wasmachine', 0.65,
              startMin: 6 * 60, minutes: 60),
      ]);
      final c = contractCheck(_nl(_dubbel.copyWith(price: 0.27)), log,
          _d(2026, 11, 3))!;
      expect(c.own, closeTo(3 * 0.65 * 0.20, 1e-9));
      final e = ShiftEntry.fromJson(
          const ShiftEntry('2026-10-13', 'wasmachine', 0.65, minutes: 60)
              .toJson())!;
      expect(e.minutes, 60);
      expect(
          ShiftEntry.fromJson({'d': '2026-10-13', 'id': 'x', 'kwh': 1, 'n': 0})!
              .minutes,
          isNull);
    });

    test('only with the prices, enough runs, a time contract', () async {
      final log = await logWith(night);
      final today = _d(2026, 11, 3);
      // No price to compare with.
      expect(contractCheck(_nl(_dubbel), log, today), isNull);
      // A run in an hour without a price (here: the peak).
      final day = await logWith([
        ...night,
        const ShiftEntry('2026-10-20', 'wasmachine', 0.65, startMin: 600),
      ]);
      expect(
          contractCheck(
              _nl(const Contract(
                  kind: ContractKind.timeOfUse,
                  preset: 'nl_dubbel',
                  prices: {Band.offPeak: 0.20},
                  price: 0.27,
                  currency: 'EUR')),
              day,
              today),
          isNull);
      // One price: nothing to check.
      expect(
          contractCheck(
              _nl(const Contract(
                  kind: ContractKind.single, price: 0.27, currency: 'EUR')),
              log,
              today),
          isNull);
      // Last month only: in December, October's runs do not count.
      expect(contractCheck(_nl(_dubbel.copyWith(price: 0.27)), log,
          _d(2026, 12, 2)), isNull);
      // Too few runs.
      final few = await logWith(night.take(2).toList());
      expect(contractCheck(_nl(_dubbel.copyWith(price: 0.27)), few, today),
          isNull);
      // Old entries without a start time and tips do not count.
      final old = await logWith([
        for (var d = 2; d <= 5; d++)
          ShiftEntry('2026-10-0$d', 'wasmachine', 0.65),
        const ShiftEntry('2026-10-06', 'tip:eco', 0.16, startMin: 600),
      ]);
      expect(contractCheck(_nl(_dubbel.copyWith(price: 0.27)), old, today),
          isNull);
    });

    test('the compare price does not leak into a period price', () {
      // Spain has a mid period; the one price is only there to compare.
      final s = Settings(
          country: Country.world,
          placeCc: 'ES',
          placeName: 'Madrid',
          lat: 40.4,
          lon: -3.7,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              preset: 'es_20td',
              prices: {Band.offPeak: 0.10, Band.peak: 0.30},
              price: 0.20,
              currency: 'EUR'));
      usePlaceZone('Europe/Madrid');
      expect(s.tariffSchedule!.priceAt(_d(2026, 11, 3, 9)), isNull);
    });

    test('a start time is stored with the run', () {
      const e = ShiftEntry('2026-11-03', 'wasmachine', 0.65, startMin: 1380);
      expect(ShiftEntry.fromJson(e.toJson())!.startMin, 1380);
      expect(ShiftEntry.fromJson({'d': '2026-11-03', 'id': 'x', 'kwh': 1})!
          .startMin, isNull);
      expect(ShiftEntry.fromJson(
              {'d': '2026-11-03', 'id': 'x', 'kwh': 1, 's': 5000})!
          .startMin, isNull);
    });

    testWidgets('in the overview, with its scope', (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      late ShiftLog log;
      await t.runAsync(() async => log = await logWith(night));
      await withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        await t.pumpWidget(_app(SavingsScreen(
            settings: _nl(_dubbel.copyWith(price: 0.27)),
            log: SunLog([], null, 0))));
        await _settle(t);
        expect(find.byKey(const ValueKey('contract_check')), findsOneWidget);
        expect(find.text(S.contractCheckTitel), findsOneWidget);
        expect(find.text(S.contractCheckPast), findsOneWidget);
        expect(find.text(S.contractCheckScope), findsOneWidget);
        // Fixer 47 (review 122): the lean towards the own contract is on
        // the card itself, under the verdict "past".
        expect(find.byKey(const ValueKey('contract_check_gunstig')),
            findsOneWidget);
        // 3 × 0,65 + 0,9 = 2,85 kWh: × 0,20 and × 0,27.
        expect(find.text(S.contractCheckTekst(4, '€\u00A00,57', '€\u00A00,77')),
            findsOneWidget);
        // No car: no line about the car.
        expect(find.byKey(const ValueKey('contract_check_auto')), findsNothing);
        // Fixer 39: a car without its kWh, or a charger that picks its
        // own hours, is still not in the sum: the line is there.
        for (final car in [
          _nl(_dubbel.copyWith(price: 0.27))..evPhases = 1,
          _nl(_dubbel.copyWith(price: 0.27))..evSelf = true,
        ]) {
          await t.pumpWidget(_app(SavingsScreen(
              key: UniqueKey(), settings: car, log: SunLog([], null, 0))));
          await _settle(t);
          expect(find.byKey(const ValueKey('contract_check_auto')),
              findsOneWidget);
        }
        // Without the compare price: no card.
        await t.pumpWidget(_app(SavingsScreen(
            key: UniqueKey(), settings: _nl(_dubbel), log: SunLog([], null, 0))));
        await _settle(t);
        expect(find.byKey(const ValueKey('contract_check')), findsNothing);
      });
      expect(log.entries.length, 4);
    });

    testWidgets('Settings: the field to compare with', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      final s = _nl(_dubbel);
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      await t.ensureVisible(
          find.byKey(const ValueKey('prijs_een_vergelijk')));
      // The long question stands above the field, whole (a label was
      // cut off: UX review 3).
      expect(
          t.widget<Text>(
              find.byKey(const ValueKey('prijs_een_vergelijk_vraag'))).data,
          S.prijsEenVergelijk);
      await t.enterText(
          find.byKey(const ValueKey('prijs_een_vergelijk')), '0,27');
      await t.pumpAndSettle();
      expect(s.contract!.price, 0.27);
      expect(s.contract!.prices, {Band.peak: 0.30, Band.offPeak: 0.20});
    });
  });

  group('"Nu goedkoop"', () {
    // Own cheap hours 13:00–15:00 on a weekday, someone home.
    final midday = _nl(const Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(13 * 60, 15 * 60)],
        currency: 'EUR'))
      ..cheapNowNotification = true;
    final day = _d(2026, 11, 3);

    test('when the cheap stretch begins, with the appliances', () {
      final m = cheapNowFor(midday, day,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9)), lockAtUtc: null)!;
      expect(placeTime(m.atUtc), _d(2026, 11, 3, 13));
      expect(placeTime(m.untilUtc), _d(2026, 11, 3, 15));
      expect(m.title, S.nuGoedkoopTitel);
      expect(m.body, contains(S.wasmachine));
      expect(m.body, contains('15:00'));
    });

    test('not when started, paused, after the trial, or too late', () {
      final now = placeToUtc(_d(2026, 11, 3, 9));
      expect(
          cheapNowFor(midday, day,
              nowUtc: now,
              lockAtUtc: null,
              started: {'wasmachine': null, 'vaatwasser': null}),
          isNull);
      final paused = Settings.fromJson(midday.toJson())
        ..quietUntil = '2026-11-04';
      expect(cheapNowFor(paused, day, nowUtc: now, lockAtUtc: null), isNull);
      expect(
          cheapNowFor(midday, day,
              nowUtc: now, lockAtUtc: placeToUtc(_d(2026, 11, 3, 12))),
          isNull);
      // Once the stretch has begun: no message about the past.
      expect(
          cheapNowFor(midday, day,
              nowUtc: placeToUtc(_d(2026, 11, 3, 13, 30)), lockAtUtc: null),
          isNull);
    });

    test('a cheap night is for the morning message, not this one', () {
      final s = _nl(_dubbel)..cheapNowNotification = true;
      expect(
          cheapNowFor(s, day,
              nowUtc: placeToUtc(_d(2026, 11, 3, 9)), lockAtUtc: null),
          isNull);
      // One price: never.
      final one = _nl(const Contract(kind: ContractKind.single))
        ..cheapNowNotification = true;
      expect(
          cheapNowFor(one, day,
              nowUtc: placeToUtc(_d(2026, 11, 3, 9)), lockAtUtc: null),
          isNull);
    });

    test('off by default, stored only when on', () {
      final s = _nl(_dubbel);
      expect(s.cheapNowNotification, isFalse);
      expect(s.toJson().containsKey('cheapNow'), isFalse);
      s.cheapNowNotification = true;
      expect(Settings.fromJson(s.toJson()).cheapNowNotification, isTrue);
    });

    testWidgets('Settings: the switch, only where the time matters',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      final s = _nl(_dubbel);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      // Kernflow B4 (§4): without panels "Nu goedkoop" is the choice
      // "Op het moment zelf" of the one message.
      expect(find.byKey(const ValueKey('nu_goedkoop')), findsNothing);
      final sw = find.byKey(const ValueKey('wanneer_moment'));
      expect(sw, findsOneWidget);
      expect(s.cheapNowNotification, isFalse);
      await t.ensureVisible(sw);
      await t.tap(sw);
      await _settle(t);
      expect(s.cheapNowNotification, isTrue);
      expect(s.notifyWhen, NotifyWhen.moment);
      final one = _nl(const Contract(kind: ContractKind.single));
      await t.pumpWidget(_app(SettingsScreen(key: UniqueKey(), settings: one)));
      await t.pumpAndSettle();
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('nu_goedkoop')), findsNothing);
      expect(find.byKey(const ValueKey('wanneer_moment')), findsNothing);
    });
  });

  group('every language', () {
    test('the new texts exist and differ from English', () {
      useLanguage(AppLanguage.en);
      final en = [ S.netbedrijfVraag, S.contractCheckTitel,
        S.contractCheckScope, S.nuGoedkoopTitel, S.nuGoedkoopUitleg,
      ];
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final all = [
          S.goedkoopUitlegGewoonte('17:00–22:00'),
          S.planScheeltGewoonte('€1'), S.netbedrijfVraag, S.netbedrijfHint,
          S.netbedrijfZoek, S.netbedrijfNietGeladen, S.contractCheckTitel,
          S.contractCheckTekst(4, '€1', '€2'), S.contractCheckPast,
          S.contractCheckNiet, S.contractCheckScope, S.prijsEenVergelijk,
          S.nuGoedkoopSchakelaar, S.nuGoedkoopUitleg, S.nuGoedkoopTitel,
          S.nuGoedkoopTekst('A', '15:00'),
        ];
        for (final s in all) {
          expect(s.trim(), isNotEmpty, reason: l.name);
        }
        expect(S.goedkoopUitlegGewoonte('17:00–22:00'), contains('17:00–22:00'));
        expect(S.contractCheckTekst(4, '€1', '€2'), allOf(contains('4'),
            contains('€1'), contains('€2')));
        expect(S.nuGoedkoopTekst('A', '15:00'), contains('15:00'));
        if (l != AppLanguage.en) {
          final mine = [ S.netbedrijfVraag, S.contractCheckTitel,
            S.contractCheckScope, S.nuGoedkoopTitel, S.nuGoedkoopUitleg,
          ];
          for (var i = 0; i < en.length; i++) {
            expect(mine[i], isNot(en[i]), reason: '${l.name} $i');
          }
        }
      }
    });
  });
}
