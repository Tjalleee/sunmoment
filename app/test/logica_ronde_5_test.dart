// Logica-ronde 5 (16 November 2026): adversarial, property-based tests of
// the pure core (internal notes). Random, extreme
// and broken inputs; the invariants: never an error the screen did not
// expect, never advice for a time already past, the plan stays within its
// day, the trial never goes backwards. Fixed seeds, so a failure repeats.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_ronde_5_test.dart
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/data/regelboek_gen.dart' show savingsRules;
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/core/weather_source.dart' show FakeWeatherSource;
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_plan.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/l10n/strings.dart';

const _zone = 'Europe/Amsterdam';

/// Random JSON values: numbers at the edges, wrong kinds, nesting.
Object? _junk(Random r, [int depth = 0]) {
  switch (r.nextInt(depth > 2 ? 8 : 11)) {
    case 0:
      return null;
    case 1:
      return r.nextBool();
    case 2:
      return [0, -1, 1, 1 << 40, -(1 << 40), 7, 23, 24, 59, 60, 99][
          r.nextInt(11)];
    case 3:
      return [0.5, -0.0, 1e308, -1e308, 1e-300, 3.7, -273.2, 90.1][
          r.nextInt(8)];
    case 4:
      return ['', 'x', '2026-11-16', '2026-13-45', 'NaN', '1e999', '☀',
        '2026-11-16T10:00:00Z', 'zz_zz'][r.nextInt(9)];
    case 5:
    case 6:
    case 7:
      return r.nextInt(1000) - 500;
    case 8:
      return [for (var i = 0; i < r.nextInt(5); i++) _junk(r, depth + 1)];
    case 9:
    case 10:
      return {
        for (var i = 0; i < r.nextInt(5); i++)
          ['a', 'b', 'id', 'kwh', 'pct', 'until', 'from', 'v', 'u'][
              r.nextInt(9)]: _junk(r, depth + 1)
      };
  }
  return null;
}

/// A clear day at [lat], [lon], hour by hour, on the town's clock.
List<WeatherStep> _clearDay(DateTime day, double lat, double lon,
    {double factor = 1}) {
  final start = placeToUtc(day);
  final end = placeToUtc(DateTime(day.year, day.month, day.day + 1));
  return [
    for (var t = start; t.isBefore(end); t = t.add(const Duration(hours: 1)))
      () {
        final sun =
            solarPosition(t.add(const Duration(minutes: 30)), lat, lon);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi =
            cosZ <= 0.01 ? 0.0 : factor * 1098 * cosZ * exp(-0.059 / cosZ);
        final sp = erbsSplit(ghi, sun.zenithDeg);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: sp.dni,
            dhi: sp.dhi,
            temperatureC: 12,
            windMs: 3);
      }(),
  ];
}

WeatherStep _with(WeatherStep s, {double? ghi, DateTime? at}) => WeatherStep(
    startUtc: at ?? s.startUtc,
    duration: s.duration,
    ghi: ghi ?? s.ghi,
    dni: ghi ?? s.dni,
    dhi: ghi ?? s.dhi,
    temperatureC: s.temperatureC,
    windMs: s.windMs);

int lastMode = -1;

/// One way to break a clear day.
List<WeatherStep> _broken(Random r, List<WeatherStep> day) {
  final s = [...day];
  final mode = r.nextInt(8);
  lastMode = mode;
  switch (mode) {
    case 0: // shuffled
      s.shuffle(r);
    case 1: // every hour twice
      return [for (final x in s) ...[x, x]];
    case 2: // reversed
      return s.reversed.toList();
    case 3: // NaN and infinite sunlight here and there
      for (var i = 0; i < s.length; i++) {
        if (r.nextInt(3) == 0) {
          s[i] = _with(s[i],
              ghi: [double.nan, double.infinity, -5.0, 1e9][r.nextInt(4)]);
        }
      }
    case 4: // a gap in the middle
      s.removeRange(s.length ~/ 3, s.length ~/ 2);
    case 5: // only one hour
      return s.isEmpty ? s : [s[s.length ~/ 2]];
    case 6: // a duplicated stretch around noon, out of order
      final noon = s.sublist(s.length ~/ 2 - 2, s.length ~/ 2 + 2);
      s.insertAll(s.length ~/ 2 + 3, noon);
    case 7: // empty
      return const [];
  }
  return s;
}

Settings _home(Random r) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: [1, 4, 12, 40, 200][r.nextInt(5)])
  ..someoneHome = r.nextBool()
  ..applianceIds = {
    'wasmachine',
    if (r.nextBool()) 'vaatwasser',
    if (r.nextBool()) 'wasdroger',
  };

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(_zone);
  });

  group('A1 the day plan with broken weather', () {
    test('never throws; window and runs stay within the day', () {
      final r = Random(51);
      for (var k = 0; k < 400; k++) {
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final s = _home(r);
        final clear = _clearDay(day, s.lat, s.lon,
            factor: [0.2, 0.6, 1.0][r.nextInt(3)]);
        final steps = _broken(r, clear);
        final dayStart = placeToUtc(day);
        final dayEnd = placeToUtc(DateTime(day.year, day.month, day.day + 1));
        late DayInputs p;
        withClock(Clock.fixed(placeToUtc(DateTime(day.year, day.month,
            day.day, 6))), () {
          p = planDay(s, {day: steps}, day);
        });
        final plan = p.plan;
        final why = 'case $k (mode $lastMode), ${day.toIso8601String()}';
        if (plan.windowStartUtc != null) {
          expect(plan.windowStartUtc!.isBefore(plan.windowEndUtc!), isTrue,
              reason: why);
          expect(plan.windowStartUtc!.isBefore(dayStart), isFalse,
              reason: why);
          expect(plan.windowEndUtc!.isAfter(dayEnd), isFalse, reason: why);
        }
        for (final run in plan.runs) {
          expect(run.startUtc.isBefore(dayStart), isFalse, reason: why);
          expect(run.startUtc.isBefore(dayEnd), isTrue, reason: why);
        }
        expect(plan.maxSurplusKw.isFinite, isTrue, reason: why);
      }
    });
  });

  group('A7 the sun plan at any moment: never a time already past', () {
    test('every run still to follow says now or a time to come', () {
      final r = Random(59);
      var checked = 0;
      for (var k = 0; k < 250; k++) {
        final day = DateTime(2027, 3 + r.nextInt(7), 1 + r.nextInt(28));
        const kinds = TimerKind.values;
        final s = _home(r)
          ..washerTimerKind = kinds[r.nextInt(kinds.length)]
          ..dishwasherTimerKind = kinds[r.nextInt(kinds.length)]
          ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
        final steps = _clearDay(day, s.lat, s.lon);
        final now = placeToUtc(day).add(Duration(minutes: r.nextInt(36 * 60)));
        withClock(Clock.fixed(now), () {
          final plan = planDay(s, {day: steps}, day).plan;
          final started = <String, DateTime?>{
            for (final run in plan.runs)
              if (r.nextInt(5) == 0) run.appliance.id: null,
          };
          for (final late in staggeredRuns(plan, now, started: started)) {
            if (late.over || started.containsKey(late.run.appliance.id)) {
              continue;
            }
            final i = timerInstruction(late.run, now);
            final why = 'case $k ${late.run.appliance.id} at $now: '
                '${i.kind} ${i.delay} ${i.atUtc} now=${i.startNow}';
            if (i.delay != null) {
              expect(i.delay!.isNegative, isFalse, reason: why);
            }
            if (i.atUtc != null && !i.startNow) {
              expect(i.atUtc!.isBefore(now), isFalse, reason: why);
            }
            expect(readyAtUtc(late.run, i, now).isAfter(now), isTrue,
                reason: why);
            checked++;
          }
        });
      }
      expect(checked, greaterThan(100));
    });
  });

  group('A8 money only with a source, also after a clock jump', () {
    setUp(() => debugIgnoreShelfLife = false);
    tearDown(() => debugIgnoreShelfLife = true);

    test('years after the last check no country or state has an amount; '
        'what the user entered still counts', () {
      final later = DateTime(2032, 6, 1);
      final where = {for (final r in savingsRules) r.where};
      for (final c in Country.values) {
        for (final region in [null, ...Region.values]) {
          for (final w in c == Country.world ? where : {null}) {
            final cc = w?.substring(0, 2);
            final adm = w != null && w.length > 2 ? w : null;
            final why = '$c $region $w';
            expect(
                savingsGapFor(c, cc, now: later, region: region, adm: adm),
                isNull,
                reason: why);
            expect(
                chooseSavings(c, cc, region: region, adm: adm, now: later)
                    .gap,
                isNull,
                reason: why);
          }
        }
      }
      final own = chooseSavings(Country.nl, null,
          own: const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR'),
          now: later);
      expect(own.own, isTrue);
      expect(own.gap?.low, closeTo(0.25, 1e-9));
    });

    test('no kWh, or kWh that are not a number: no amount', () {
      final c = chooseSavings(Country.nl, null,
          own: const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR'),
          now: DateTime(2027, 6, 1));
      for (final kwh in [0.0, -1.0, double.nan, double.negativeInfinity]) {
        expect(worthOf(c, kwh), isNull, reason: '$kwh');
      }
    });
  });

  group('A9 the list of withdrawn rules: signed junk changes nothing', () {
    late SimpleKeyPair keys;
    late String pub;
    setUp(() async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      ruleRevocationsEnabled = true;
      keys = await Ed25519().newKeyPair();
      pub = base64.encode((await keys.extractPublicKey()).bytes);
      debugSetRevokedRuleIds(const {'plug-dk'}, seq: 5);
    });
    tearDown(() {
      ruleRevocationsEnabled = kRuleRevocations;
      debugSetRevokedRuleIds(const {}, seq: -1);
    });

    test('never throws; a broken but signed file keeps the list', () async {
      final r = Random(60);
      for (var k = 0; k < 150; k++) {
        final Object? content = switch (r.nextInt(5)) {
          0 => _junk(r),
          1 => {'seq': _junk(r), 'revoked': _junk(r)},
          2 => {'seq': 9, 'revoked': [for (var i = 0; i < 501; i++) 'x$i']},
          3 => {'seq': 9, 'revoked': ['ok', _junk(r)]},
          _ => {'seq': 9, 'revoked': 'plug-dk'},
        };
        final bytes = r.nextInt(8) == 0
            ? [for (var i = 0; i < 30; i++) r.nextInt(256)]
            : utf8.encode(jsonEncode(content));
        final sig = await Ed25519().sign(bytes, keyPair: keys);
        final body = r.nextInt(6) == 0
            ? '{"payload": 1}'
            : jsonEncode({
                'payload': base64.encode(bytes),
                'sig': base64.encode(sig.bytes)
              });
        await refreshRuleRevocations(
          minInterval: Duration.zero,
            client: MockClient((_) async => http.Response(body, 200)),
            url: 'https://example.invalid/r.json',
            publicKey: pub);
        expect(revokedRuleIds, {'plug-dk'}, reason: 'case $k: $content');
      }
    });
  });

  group('A10 stored settings that are broken', () {
    test('Settings.load never throws, whatever the stored text', () async {
      final r = Random(61);
      final good = jsonEncode((Settings(
              placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12))
          .toJson());
      for (var k = 0; k < 120; k++) {
        final raw = switch (r.nextInt(4)) {
          0 => good.substring(0, r.nextInt(good.length)),
          1 => jsonEncode(_junk(r)),
          2 => good.replaceFirst('"lat":52.1', '"lat":${_junk(r) is num ? _junk(r) : 'null'}'),
          _ => String.fromCharCodes(
              [for (var i = 0; i < r.nextInt(30); i++) 32 + r.nextInt(400)]),
        };
        SharedPreferences.setMockInitialValues({'settings_v1': raw});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final s = await Settings.load();
        if (s != null) expect(s.lat.abs() <= 90, isTrue, reason: raw);
      }
    });
  });

  group('B1 timer not known yet: one start time on Today', () {
    testWidgets('the row says the start the head says, not one of a '
        'guessed timer', (t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      // Just set up: the timer question is not answered yet.
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, timersConfirmed: false)
        ..applianceIds = {'wasmachine', 'vaatwasser'};
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 4, 14, 8, 10))), () async {
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: TodayScreen(
            key: UniqueKey(),
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2027, 4, 14),
                cloudFactorPerDay: const [1.0, 1.0, 1.0]),
          ),
        ));
        for (var i = 0; i < 10; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
      });
      final head = RegExp(r'rond (\d\d:\d\d)\s+starten');
      final times = [
        for (final e in find.byType(Text).evaluate())
          if (head.firstMatch((e.widget as Text).data ?? '') case final m?)
            m.group(1)!
      ];
      expect(times, isNotEmpty);
      // The washing machine's row: the head's time, as the morning
      // message says it (core/day_sentence.dart).
      // update 4 (u4today, a50 #49): in the hand wording of the head.
      expect(find.text(S.laatRondStarten(times.first)), findsOneWidget);
    });
  });

  group('B2 a first-time user, in Dutch, Arabic (right to left) and German',
      () {
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Widget app(Widget home) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: [
            for (final l in AppLanguage.values)
              Locale(l.languageCode, l.countryCode)
          ],
          locale: Locale(
              appLanguage.value.languageCode, appLanguage.value.countryCode),
          home: home,
        );

    for (final (lang, locale, town) in [
      (AppLanguage.nl, const Locale('nl', 'NL'), 'Utrecht'),
      (AppLanguage.ar, const Locale('ar', 'NL'), 'Utrecht'),
      (AppLanguage.de, const Locale('de', 'DE'), 'Kassel'),
    ]) {
      testWidgets('$lang: set up, Today, "Waarom?", Settings, the purchase '
          'card: one next step each, back always works', (t) async {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(lang);
        addTearDown(() => useLanguage(AppLanguage.nl));
        t.platformDispatcher.localeTestValue = locale;
        addTearDown(t.platformDispatcher.clearLocaleTestValue);
        t.view.physicalSize = const Size(1080, 4000);
        t.view.devicePixelRatio = 2.6;
        addTearDown(t.view.reset);
        String? stored;
        ShiftLog.read = () async => stored;
        ShiftLog.write = (v) async => stored = v;
        final at = placeToUtc(DateTime(2027, 4, 14, 8, 10));
        Settings? done;
        await withClock(Clock.fixed(at), () async {
          await t.pumpWidget(
              app(OnboardingScreen(onFinished: (s) => done = s)));
          await t.pumpAndSettle();
          // Step 1: one main button, no "back" yet.
          expect(find.byType(FilledButton), findsOneWidget);
          expect(find.text(S.terug), findsNothing);
          await t.tap(find.byKey(const ValueKey('panelen_ja')));
          await t.pumpAndSettle();
          await t.tap(find.text(S.verder));
          await t.pumpAndSettle();
          // Step 2: the phone's back goes one step back, not out.
          expect(find.text(S.terug), findsOneWidget);
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(find.text(S.panelenVraag), findsOneWidget);
          await t.tap(find.text(S.verder));
          await t.pumpAndSettle();
          await t.tap(find.byType(TextField).first);
          await t.pumpAndSettle();
          await t.enterText(find.byType(TextField).first, town);
          await t.pumpAndSettle();
          await t.tap(find.text(town).last);
          await t.pumpAndSettle();
          // The last step: one wide button to the plan.
          expect(find.byType(FilledButton), findsOneWidget);
          expect(find.text(S.zonderMelding), findsOneWidget);
          await t.tap(find.text(S.zonderMelding));
          for (var i = 0; i < 10; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
        });
        final s = done!;
        expect(t.takeException(), isNull);

        // The first Today.
        t.view.physicalSize = const Size(1080, 6000);
        await withClock(Clock.fixed(at), () async {
          await t.pumpWidget(app(TodayScreen(
            key: UniqueKey(),
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2027, 4, 14),
                cloudFactorPerDay: const [1.0, 1.0, 1.0]),
          )));
          await settle(t);
          // The head names a clock time (the timer is not known yet); the
          // washing machine's row says the same time.
          final washer = S.applianceName('wasmachine');
          final head = [
            for (final e in find.byType(Text).evaluate())
              if ((e.widget as Text).data case final String d
                  when d.startsWith('$washer:'))
                d
          ];
          expect(head, isNotEmpty);
          final time = RegExp(r'\d\d:\d\d').firstMatch(head.first)!.group(0)!;
          // update 4 (u4today, a50 #49): in the hand wording.
          expect(find.text(S.laatRondStarten(time)), findsOneWidget);

          // "Waarom?" opens a sheet; the phone's back closes it.
          final why = planWhyButtons();
          expect(why, findsWidgets);
          await t.ensureVisible(why.first);
          await t.tap(why.first);
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
          await t.binding.handlePopRoute();
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const ValueKey('waarom_blad')), findsNothing);

          // Settings from the gear, and back.
          await t.tap(find.byTooltip(S.instellingen));
          await settle(t);
          expect(find.byType(SettingsScreen), findsOneWidget);
          expect(find.byType(BackButton), findsOneWidget);
          await t.tap(find.byType(BackButton));
          await settle(t);
          await t.pump(const Duration(seconds: 1));
          expect(find.byType(SettingsScreen), findsNothing);
          expect(find.byType(TodayScreen), findsOneWidget);
        });
        expect(t.takeException(), isNull);

        // The purchase card after the trial: what stays free, how to get
        // the money back, buy and restore.
        await t.pumpWidget(app(Scaffold(
            body: SingleChildScrollView(
                child: PaywallCard(onUnlocked: () {}, settings: s)))));
        await settle(t);
        expect(find.text(S.koopGratis), findsOneWidget);
        expect(find.text(moneyBackLine()), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('Denmark: "Balkonset" says at once that a plug-in set may '
        'not go into a socket there (round 4, open 3)', (t) async {
      for (final (lang, locale, town, warns) in [
        (AppLanguage.da, const Locale('da', 'DK'), 'Aarhus', true),
        (AppLanguage.nl, const Locale('nl', 'NL'), 'Utrecht', false),
      ]) {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(lang);
        t.platformDispatcher.localeTestValue = locale;
        t.view.physicalSize = const Size(1080, 4000);
        t.view.devicePixelRatio = 2.6;
        await t.pumpWidget(app(OnboardingScreen(
            key: UniqueKey(), onFinished: (_) {})));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('panelen_ja')));
        await t.pumpAndSettle();
        await t.tap(find.text(S.verder));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField).first, town);
        await t.pumpAndSettle();
        await t.tap(find.text(town).last);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('plek_alleen_vast')), findsNothing);
        await t.tap(find.byKey(const ValueKey('plek_plugInOnly')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('plek_alleen_vast')),
            warns ? findsOneWidget : findsNothing,
            reason: '$lang');
        if (warns) expect(find.text(S.stekkerAlleenVast), findsOneWidget);
        // Both have a known rule: no "rules unknown" line.
        expect(find.byKey(const ValueKey('plek_regels_onbekend')), findsNothing);
      }
      t.platformDispatcher.clearLocaleTestValue();
      t.view.reset();
      useLanguage(AppLanguage.nl);
    });
  });

  group('A2 hourly prices: broken files and advice never in the past', () {
    test('DayPrices.parse: only a FormatException for anything broken', () {
      final r = Random(52);
      for (var k = 0; k < 3000; k++) {
        final body = r.nextInt(5) == 0
            ? String.fromCharCodes(
                [for (var i = 0; i < r.nextInt(40); i++) r.nextInt(300)])
            : jsonEncode({
                'v': r.nextInt(4) == 0 ? _junk(r) : 1,
                'zone': r.nextInt(4) == 0 ? _junk(r) : 'DE-LU',
                'day': r.nextInt(4) == 0 ? _junk(r) : '2027-03-10',
                'start':
                    r.nextInt(4) == 0 ? _junk(r) : '2027-03-09T23:00:00Z',
                'step': r.nextInt(4) == 0 ? _junk(r) : 60,
                'p': r.nextInt(3) == 0
                    ? _junk(r)
                    : [
                        for (var i = 0; i < 20 + r.nextInt(8); i++)
                          r.nextInt(6) == 0 ? _junk(r) : r.nextInt(300) - 50
                      ],
              });
        try {
          final p = DayPrices.parse(body);
          for (final v in p.prices) {
            expect(v.isFinite, isTrue);
          }
        } on FormatException {
          // Expected for a broken file.
        }
      }
    });

    test('the cheapest moment is never before now', () {
      final r = Random(53);
      for (var k = 0; k < 300; k++) {
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final start = placeToUtc(day);
        final n = 23 + r.nextInt(3);
        final prices = DayPrices(
            zone: 'DE-LU',
            day: isoDay(day),
            startUtc: start,
            step: const Duration(hours: 1),
            prices: [
              for (var i = 0; i < n; i++)
                switch (r.nextInt(6)) {
                  0 => -500.0,
                  1 => 4000.0,
                  _ => (r.nextInt(400) - 100).toDouble(),
                }
            ]);
        final hours = rankHours(prices);
        final now = start.add(Duration(minutes: r.nextInt(26 * 60)));
        final s = _home(r);
        final advice = priceAdvice(
          hours: hours,
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: s.toAppliances(),
          day: day,
          nowUtc: now,
          isToday: true,
          someoneHome: s.someoneHome,
        );
        for (final c in advice.cheapest) {
          // A start within the current quarter is "now".
          expect(
              c.startUtc.isBefore(now.subtract(const Duration(minutes: 15))),
              isFalse,
              reason: 'case $k: ${c.startUtc} before $now');
        }
      }
    });
  });

  group('A3 world weather packs and Bright Sky: only "no weather"', () {
    test('a broken pack never gives another error', () {
      final r = Random(54);
      for (var k = 0; k < 2000; k++) {
        final cells = r.nextInt(4) == 0
            ? _junk(r)
            : {
                for (var i = 0; i < r.nextInt(4); i++)
                  [
                    '284_370',
                    '285_371',
                    'x_y',
                    '1',
                    '',
                    '284_370_1',
                  ][r.nextInt(6)]: r.nextInt(3) == 0
                      ? _junk(r)
                      : {
                          'b': _junk(r),
                          'd': _junk(r),
                          't': _junk(r),
                        },
              };
        final body = r.nextInt(6) == 0
            ? '{"v":2,'
            : jsonEncode({
                'v': r.nextInt(3) == 0 ? _junk(r) : 2,
                'res': r.nextInt(3) == 0 ? _junk(r) : 4,
                'run': _junk(r),
                'first': _junk(r),
                'cells': cells,
              });
        try {
          parseWorldPack(body, 52.1, 5.1,
              nowUtc: DateTime.utc(2026, 11, 16, 12));
        } on WeatherUnavailable {
          // The source has no weather: the next one or the cache.
        } catch (e) {
          fail('case $k: ${e.runtimeType} for $body');
        }
      }
    });

    test('Bright Sky: broken answers give "no weather", never another error',
        () {
      final r = Random(55);
      for (var k = 0; k < 2000; k++) {
        final body = jsonEncode({
          'weather': r.nextInt(4) == 0
              ? _junk(r)
              : [
                  for (var i = 0; i < r.nextInt(5); i++)
                    r.nextInt(4) == 0
                        ? _junk(r)
                        : {
                            'timestamp': r.nextInt(3) == 0
                                ? _junk(r)
                                : '2026-11-16T1$i:00:00+00:00',
                            'solar': r.nextBool() ? _junk(r) : 0.2,
                            'cloud_cover': _junk(r),
                            'temperature': _junk(r),
                            'wind_speed': _junk(r),
                          }
                ],
        });
        try {
          final steps = parseBrightSky(body, 52.1, 5.1);
          for (final s in steps) {
            expect(s.ghi.isFinite, isTrue);
          }
        } on WeatherUnavailable {
          // fine
        } catch (e) {
          fail('case $k: ${e.runtimeType} for $body');
        }
      }
    });
  });

  group('A4 device answers: only a DeviceException', () {
    test('every reader with junk', () {
      final r = Random(56);
      final at = DateTime.utc(2026, 11, 16, 12);
      final parsers = <String, LiveReadingParse>{
        'homewizard v1': (j) => HomeWizardV1Reader.parse(j, at),
        'homewizard v2': (j) => HomeWizardV2Reader.parse(j, at),
        'fronius': (j) => FroniusSolarApiReader.parse(j, at),
        'shelly': (j) => ShellyEmReader.parse(j, 'total_act_power', at),
        'opendtu': (j) => OpenDtuReader.parse(j, at),
        'apsystems': (j) => ApsystemsEz1Reader.parse(j, at),
        'marstek': (j) => MarstekUdpReader.parse(j, at),
        'zendure': (j) => ZendureLocalReader.parse(j, at),
      };
      for (var k = 0; k < 3000; k++) {
        final j = <String, Object?>{
          for (final key in [
            'active_power_w', 'power_w', 'Body', 'Data', 'Site', 'P_Grid',
            'P_PV', 'P_Akku', 'SOC', 'total', 'Power', 'v', 'u',
            'total_act_power', 'data', 'p1', 'p2', 'result', 'pv_power',
            'ongrid_power', 'bat_power', 'bat_soc', 'properties',
            'outputHomePower', 'solarInputPower', 'electricLevel',
            'packInputPower', 'outputPackPower', 'gridInputPower',
          ])
            if (r.nextInt(3) == 0) key: _junk(r),
        };
        for (final e in parsers.entries) {
          try {
            final reading = e.value(j);
            for (final w in [
              reading.gridW,
              reading.pvW,
              reading.batteryW,
              reading.batterySocPct
            ]) {
              expect(w == null || w.isFinite, isTrue, reason: e.key);
            }
          } on DeviceException {
            // "Unknown answer": the screen says so.
          } catch (err) {
            fail('${e.key}, case $k: ${err.runtimeType} for $j');
          }
        }
      }
    });
  });

  group('A5 settings from a broken or foreign file', () {
    test('fromJson either reads or throws; read values stay in range', () {
      final r = Random(57);
      final base = (Settings(
              placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12)
            ..applianceIds = {'wasmachine'})
          .toJson();
      for (var k = 0; k < 3000; k++) {
        final j = Map<String, dynamic>.of(jsonDecode(jsonEncode(base)) as Map<String, dynamic>);
        final keys = j.keys.toList()
          ..addAll(['notifyHour', 'notifyMinute', 'eveningHour', 'lon']);
        for (var i = 0; i < 1 + r.nextInt(3); i++) {
          j[keys[r.nextInt(keys.length)]] = _junk(r);
        }
        Settings s;
        try {
          s = Settings.fromJson(j);
        } catch (_) {
          continue; // Settings.load: the safe start drops that field.
        }
        expect(s.notifyHour, inInclusiveRange(0, 23), reason: '$j');
        expect(s.notifyMinute, inInclusiveRange(0, 59), reason: '$j');
        expect(s.lon.isFinite && s.lon.abs() <= 180, isTrue, reason: '$j');
      }
    });
  });

  group('A6 the trial never goes backwards', () {
    test('days left only go down; once over, it stays over', () {
      final r = Random(58);
      for (var k = 0; k < 150; k++) {
        var now = DateTime.utc(2026, 1 + r.nextInt(12), 1 + r.nextInt(28),
            r.nextInt(24), r.nextInt(60));
        var st = nextAccess(const AccessState.empty(),
            AppStart(isoDay(placeTime(now))),
            nowUtc: now, nothingToLock: false);
        var left = 1 << 30;
        var over = false;
        for (var step = 0; step < 220; step++) {
          now = now.add(Duration(minutes: 30 + r.nextInt(12 * 60)));
          if (r.nextInt(3) == 0) {
            st = nextAccess(st, UsableDay(isoDay(placeTime(now))),
                nowUtc: now, nothingToLock: false);
          }
          if (r.nextInt(10) == 0) {
            st = nextAccess(st, AppStart(isoDay(placeTime(now))),
                nowUtc: now, nothingToLock: false);
          }
          final a = Access.fromState(st);
          final l = a.trialDaysLeft(now);
          expect(l, lessThanOrEqualTo(left), reason: 'case $k step $step');
          left = l;
          if (over) {
            expect(a.inTrial(now), isFalse, reason: 'case $k step $step');
          }
          over = !a.inTrial(now);
        }
        expect(over, isTrue, reason: 'case $k: the cap ends every trial');
      }
    });

    test('a first start on a phone whose clock is far behind does not '
        'end the trial once the clock is right', () {
      // A phone that lost its time (a flat battery) reads 1 January 2000
      // until the network sets it.
      final wrong = DateTime.utc(2000, 1, 1, 0, 5);
      var st = nextAccess(const AccessState.empty(),
          AppStart(isoDay(placeTime(wrong))),
          nowUtc: wrong, nothingToLock: false);
      final right = DateTime.utc(2026, 11, 16, 9);
      st = nextAccess(st, AppStart(isoDay(placeTime(right))),
          nowUtc: right, nothingToLock: false);
      final a = Access.fromState(st);
      expect(a.inTrial(right), isTrue);
      expect(a.trialDaysLeft(right), Access.trialDays);
    });
  });
}

typedef LiveReadingParse = LiveReading Function(Map<String, Object?> json);
