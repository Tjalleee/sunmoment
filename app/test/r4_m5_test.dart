// Review 4 (8 November 2026), build round r4-m5: own-appliance presets
// with a source (#45), the off-grid generator, the level in volt for
// lead-acid, "Toevoegen aan agenda" per run and the runs as CSV (#50), the
// tip jar behind its flag (#49) and our own weather files first in the ten
// detailed countries behind its flag (#38).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r4_m5_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/tip_jar.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/run_calendar.dart';
import 'package:sunmoment/ui/tip_jar_row.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'off_grid_model_test.dart' show sunDay, day, at, kwhOf;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _settings({OffGrid? offGrid}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..offGrid = offGrid;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _openToday(WidgetTester t, Settings s,
    {List<double> clouds = const [1.0, 1.0]}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final now = roofToday(s.tzName);
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(now.year, now.month, now.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

/// The calls on the system channel, answered with [answer].
List<MethodCall> _mockSystem({Object? Function(MethodCall c)? answer}) {
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('app.sunmoment/system'),
          (c) async {
    calls.add(c);
    if (c.method != 'addToCalendar' && c.method != 'shareFile') return null;
    return answer?.call(c) ?? true;
  });
  addTearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('app.sunmoment/system'), null));
  return calls;
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
  });
  tearDown(() => usePlaceZone(null));

  group('#45 presets', () {
    testWidgets('pool pump, e-bike and dehumidifier fill the form',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: ''), isNew: true)));
      await t.pumpAndSettle();
      for (final (name, watt, minutes) in [
        (S.voorbeeldZwembadpomp, 1000, 480),
        (S.voorbeeldEbike, 150, 270),
        (S.voorbeeldOntvochtiger, 250, 360),
      ]) {
        await t.tap(find.widgetWithText(ActionChip, name));
        await t.pumpAndSettle();
        expect(find.text(S.watt(watt)), findsWidgets, reason: name);
        expect(find.text(S.duurKort(minutes)), findsWidgets, reason: name);
        // Within the form's limits.
        expect(watt, inInclusiveRange(CustomAppliance.minWatt,
            CustomAppliance.maxWatt));
        expect(minutes, lessThanOrEqualTo(CustomAppliance.maxMinutes));
      }
    });
  });

  group('#50a the generator', () {
    setUp(() => usePlaceZone('Europe/Oslo'));

    test('adds its kWh at the day\'s lowest point', () {
      // A grey day: 1 kWh of sun, 3 kWh use, a small battery.
      const og = OffGrid(batteryKwh: 5, baseKwhPerDay: 3);
      final inputs = [sunDay(0, 1), sunDay(1, 1)];
      final without = offGridOutlook(og, inputs,
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      final withGen = offGridOutlook(
          og.withGenerator(day(0), const GeneratorRun(2, 1.5), today: day(0)),
          inputs,
          nowUtc: at(0, 0, 5),
          kwhOf: kwhOf);
      expect(without.days[0].generatorKwh, 0);
      expect(withGen.days[0].generatorKwh, closeTo(3, 1e-9));
      // The battery ends higher (never above full), the next day too.
      expect(withGen.days[0].endKwh, greaterThan(without.days[0].endKwh));
      expect(withGen.days[0].shortKwh,
          lessThanOrEqualTo(without.days[0].shortKwh));
      expect(withGen.days[1].generatorKwh, 0);
      expect(withGen.days[0].endKwh, lessThanOrEqualTo(og.usableKwh));
    });

    test('today: counted only from now on', () {
      const og = OffGrid(batteryKwh: 5, baseKwhPerDay: 3);
      final inputs = [sunDay(0, 1)];
      final g = og.withGenerator(day(0), const GeneratorRun(1, 1),
          today: day(0));
      // 23:30: the hour going on still counts (impl3-12), so it fits.
      final late =
          offGridOutlook(g, inputs, nowUtc: at(0, 23, 30), kwhOf: kwhOf);
      expect(late.days[0].generatorKwh, 1);
      final early =
          offGridOutlook(g, inputs, nowUtc: at(0, 6), kwhOf: kwhOf);
      expect(early.days[0].generatorKwh, 1);
    });

    test('stored, read back, old days dropped, removed', () {
      final og = const OffGrid(batteryKwh: 5)
          .withGenerator(day(0), const GeneratorRun(2, 1.5), today: day(0))
          .withGenerator(day(1), const GeneratorRun(1, 2), today: day(0));
      final back = OffGrid.fromJson(og.toJson())!;
      expect(back.generatorKwhOn(day(0)), 3);
      expect(back.generatorKwhOn(day(1)), 2);
      expect(back.generatorKw, 2);
      // The day after: yesterday's run stays one more day (u2plan, D30: a
      // reading from before it still counts it overnight), then it goes.
      final next = back.withGenerator(day(2), null, today: day(1));
      expect(next.generator.keys, [isoDay(day(0)), isoDay(day(1))]);
      expect(
          next.withGenerator(day(1), null, today: day(2)).generator, isEmpty);
      // Broken entries are skipped.
      final broken = OffGrid.fromJson({
        'batteryKwh': 5,
        'generator': {
          'x': {'h': 1, 'kw': 1},
          '2026-06-10': {'h': -1, 'kw': 1},
          '2026-06-11': {'h': 'a'},
          '2026-06-12': {'h': 2, 'kw': 1},
        },
      })!;
      expect(broken.generator.keys, ['2026-06-12']);
    });

    testWidgets('Today: the button, the line and "Zo rekenen we"',
        (t) => atRoofTime(9, 40, () async {
              final s = _settings(
                  offGrid: const OffGrid(batteryKwh: 10, baseKwhPerDay: 1.5));
              // A grey day: the line shows what the generator changes
              // (u2plan), and on a clear day the sun fills the battery
              // anyway, at some dates of the year and not at others (it
              // failed from 30 November on). Grey, it changes the day on
              // any date.
              await _openToday(t, s, clouds: const [0.2, 0.2, 0.2]);
              expect(find.byKey(const ValueKey('offgrid_generator_regel')),
                  findsNothing);
              await t.ensureVisible(
                  find.byKey(const ValueKey('offgrid_generator')));
              await t.tap(find.byKey(const ValueKey('offgrid_generator')));
              await t.pumpAndSettle();
              expect(find.byKey(const ValueKey('offgrid_generator_zin')),
                  findsOneWidget);
              await t.tap(
                  find.byKey(const ValueKey('offgrid_generator_opslaan')));
              await _settle(t);
              expect(s.offGrid!.generatorKwhOn(roofToday()), 3);
              expect(find.byKey(const ValueKey('offgrid_generator_regel')),
                  findsOneWidget);
            }));
  });

  group('#50b lead-acid in volt', () {
    test('Trojan\'s table, 12/24/48 V, between rows and outside', () {
      expect(leadAcidPct(12.73, 12), 100);
      expect(leadAcidPct(13.2, 12), 100);
      expect(leadAcidPct(12.10, 12), 50);
      expect(leadAcidPct(24.20, 24), 50);
      expect(leadAcidPct(48.40, 48), 50);
      expect(leadAcidPct(12.30, 12), 65);
      expect(leadAcidPct(11.0, 12), 0);
      expect(leadAcidPct(11.508, 12), 10);
      for (final v in OffGrid.systemVolts) {
        for (var p = 10; p <= 100; p += 5) {
          expect(leadAcidPct(leadAcidVolt(p, v), v), p, reason: '$v V $p%');
        }
      }
    });

    test('the system voltage is kept', () {
      final og = const OffGrid(chem: BatteryChem.leadAcid)
          .copyWith(systemVolt: 24);
      expect(OffGrid.fromJson(og.toJson())!.systemVolt, 24);
      expect(OffGrid.fromJson({'systemVolt': 36})!.systemVolt, isNull);
      expect(og.withLevel(50, DateTime.utc(2026)).systemVolt, 24);
    });

    testWidgets('Today: the level in volt for a lead-acid battery',
        (t) => atRoofTime(9, 40, () async {
              final s = _settings(
                  offGrid: const OffGrid(
                      batteryKwh: 10, chem: BatteryChem.leadAcid));
              await _openToday(t, s, clouds: const [1, 1, 1]);
              await t.ensureVisible(find.byKey(const ValueKey('offgrid_stand')));
              await t.tap(find.byKey(const ValueKey('offgrid_stand')));
              await t.pumpAndSettle();
              await t.tap(find.text(S.ogInVolt));
              await t.pumpAndSettle();
              expect(find.text(S.ogVoltUitleg), findsOneWidget);
              await t.tap(find.text('24 V'));
              await t.pumpAndSettle();
              await t.tap(find.byKey(const ValueKey('offgrid_stand_opslaan')));
              await _settle(t);
              expect(s.offGrid!.systemVolt, 24);
              expect(s.offGrid!.levelPct, isNotNull);
            }));

    testWidgets('lithium: percent only', (t) => atRoofTime(9, 40, () async {
          final s = _settings(offGrid: const OffGrid(batteryKwh: 10));
          await _openToday(t, s, clouds: const [1, 1, 1]);
          await t.ensureVisible(find.byKey(const ValueKey('offgrid_stand')));
          await t.tap(find.byKey(const ValueKey('offgrid_stand')));
          await t.pumpAndSettle();
          expect(find.text(S.ogInVolt), findsNothing);
        }));
  });

  group('#50c the calendar', () {
    test('an .ics file with one event in UTC, text escaped', () {
      final ics = runIcs(
          uid: 'wasmachine-1',
          startUtc: DateTime.utc(2026, 11, 9, 10, 30),
          endUtc: DateTime.utc(2026, 11, 9, 12, 40),
          title: 'Wasmachine, aan; nu',
          note: 'SunMoment',
          nowUtc: DateTime.utc(2026, 11, 9, 8));
      expect(ics, startsWith('BEGIN:VCALENDAR\r\n'));
      expect(ics, contains('DTSTART:20261109T103000Z\r\n'));
      expect(ics, contains('DTEND:20261109T124000Z\r\n'));
      expect(ics, contains(r'SUMMARY:Wasmachine\, aan\; nu'));
      expect(ics, contains('END:VEVENT\r\nEND:VCALENDAR\r\n'));
      expect(runIcsName('eigen_1', DateTime(2026, 11, 9)),
          'sunmoment-eigen-1-2026-11-09.ics');
    });

    testWidgets('the ⋯ menu: Android opens the calendar app',
        (t) => atRoofTime(8, 0, () async {
              final calls = _mockSystem();
              await _openToday(t, _settings());
              await t.tap(find.byKey(const ValueKey('keuzes_wasmachine')));
              await t.pumpAndSettle();
              await t.tap(find.byKey(const ValueKey('agenda_wasmachine')));
              await _settle(t);
              final c = calls.lastWhere((c) => c.method == 'addToCalendar');
              final args = c.arguments as Map;
              expect(args['title'], S.agendaTitel(S.wasmachine));
              expect(args['endMs'] as int, greaterThan(args['beginMs'] as int));
              expect(calls.any((c) => c.method == 'shareFile'), isFalse);
            }));

    testWidgets('no calendar app (or iOS): an .ics file to share',
        (t) => atRoofTime(8, 0, () async {
              final calls = _mockSystem(
                  answer: (c) => c.method == 'addToCalendar' ? false : true);
              await _openToday(t, _settings());
              await t.tap(find.byKey(const ValueKey('keuzes_wasmachine')));
              await t.pumpAndSettle();
              await t.tap(find.byKey(const ValueKey('agenda_wasmachine')));
              await _settle(t);
              final c = calls.lastWhere((c) => c.method == 'shareFile');
              final args = c.arguments as Map;
              expect(args['mime'], 'text/calendar');
              expect(args['name'] as String, endsWith('.ics'));
              expect(args['text'] as String, contains('BEGIN:VEVENT'));
            }));
  });

  group('#50d the runs as CSV', () {
    test('sun and cheap runs, one line each, sorted, escaped', () {
      final s = _settings()
        ..customAppliances = [
          const CustomAppliance(
              id: 'eigen_1', name: 'Pomp, groot', watt: 1000, minutes: 60),
        ];
      final sun = SunLog(['2026-11-02|wasmachine', '2026-11-01|eigen_1',
        '2026-11-03|vaatwasser'], null, null, null, null, null, null,
          {'2026-11-02|wasmachine': 0.4});
      final shift = ShiftLog([
        const ShiftEntry('2026-11-03', 'vaatwasser', 0.9,
            money: 0.12, currency: 'EUR'),
        const ShiftEntry('2026-11-04', 'wasmachine', 0.65),
        const ShiftEntry('2026-11-04', 'tip:lijn', 1.0),
      ]);
      final csv = runsCsv(
          settings: s,
          sun: sun,
          shift: shift,
          nameOf: (id) => id == 'eigen_1' ? 'Pomp, groot' : id);
      final lines = csv.trimRight().split('\r\n');
      // Group J (94): a byte order mark first, for Excel.
      // GROUP-X (angle 239): a last column with the start; empty when
      // the log has none.
      expect(lines.first,
          '\uFEFFdate,appliance,kwh,saved,saved_unit,source,start');
      expect(lines.sublist(1), [
        '2026-11-01,"Pomp, groot",1.00,1.00,kWh,sun,',
        '2026-11-02,wasmachine,0.65,0.40,kWh,sun,',
        '2026-11-03,vaatwasser,0.90,0.12,EUR,cheap,',
        '2026-11-04,wasmachine,0.65,,,cheap,',
      ]);
      expect(runsCsvFileName(DateTime.utc(2026, 11, 9)),
          'sunmoment-runs-2026-11-09.csv');
    });
  });

  group('#49 the tip jar', () {
    // free1 (owner, 23 November 2026): on now; the row hides itself
    // without tips from the store (update7_free_test.dart).
    test('on since 23 November 2026; two consumables since 28 November', () {
      expect(kTipJar, isTrue);
      expect(tipProductIds, hasLength(2));
    });

    testWidgets('nothing shown while off', (t) async {
      await t.pumpWidget(
          _app(const Scaffold(body: TipJarRow(enabled: false))));
      await t.pump();
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.text(S.fooiUitleg), findsNothing);
    });
  });

  group('#38 own weather files first', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('on (10 December 2026): our files first in the ten countries; '
        'off: Bright Sky first', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(kOwnWeatherFirst, isTrue);
      expect(stationsFirst(), isFalse);
      final now = weatherSourceFor(detailedCountry: true);
      expect((now as FallbackWeatherSource).first, isA<WorldTileSource>());
      expect(now.second, isA<BrightSkyWeatherSource>());
      final off = weatherSourceFor(detailedCountry: true, ownFirst: false);
      expect((off as FallbackWeatherSource).first,
          isA<BrightSkyWeatherSource>());
      expect(stationsFirst(ownFirst: false), isTrue);
      // The rest of the world as before.
      final world = weatherSourceFor(detailedCountry: false, ownFirst: true);
      expect((world as FallbackWeatherSource).first, isA<WorldTileSource>());
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.voorbeeldZwembadpomp,
        s.ogGeneratorZin('2 h', '1,5'),
        s.ogGenerator('3'),
        s.ogVoltUitleg,
        s.inAgenda,
        s.agendaTitel('X'),
        s.csvKnop,
        s.fooiKnop('€ 1,99'),
      ]) {
        expect(text.trim(), isNotEmpty, reason: l.name);
      }
      expect(s.ogGeneratorZin('2 h', '1,5'), allOf(contains('2 h'), contains('1,5')),
          reason: l.name);
      expect(s.agendaTitel('X'), contains('X'), reason: l.name);
    }
  });
}
