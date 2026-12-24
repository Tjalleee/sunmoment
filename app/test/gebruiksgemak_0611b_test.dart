// Usability review of 6 November 2026, second round
// (internal notes): the cheap-hours log keeps
// the real start, the honest "too little sun" line outside the app too,
// one advice off-grid, pairing by QR code, the panels' details folded,
// what kWh is, the sun bars' key, and the morning message in Today's words.
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr/qr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/pair_qr.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today.dart';

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(
        placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

Settings _noPanels() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
    timerMaxAheadHours: 24,
    timersConfirmed: true)
  ..applianceIds = {'wasmachine', 'vaatwasser'};

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

DayOutlook _day(int i,
        {DayVerdict v = DayVerdict.weinigZon,
        double kwh = 0,
        bool forecast = true,
        DateTime? from,
        DateTime? to}) =>
    DayOutlook(
        day: DateTime(_nov3.year, _nov3.month, _nov3.day + i),
        index: i,
        hasForecast: forecast,
        verdict: v,
        blockKwh: kwh,
        fromUtc: from,
        toUtc: to);

BudgetDay _budget(int i, {bool tight = false}) => BudgetDay(
    day: DateTime(_nov3.year, _nov3.month, _nov3.day + i),
    pvKwh: 1,
    baseKwh: 1,
    loadKwh: 0,
    startKwh: 4,
    endKwh: tight ? 0.5 : 4,
    minKwh: tight ? 0.5 : 4,
    spillKwh: 0,
    shortKwh: 0,
    spareKwh: 0,
    tight: tight);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('1. the cheap-hours log keeps the start', () {
    test('the moment itself, and the old minutes still read', () {
      final start = DateTime.fromMillisecondsSinceEpoch(
          placeToUtc(DateTime(2026, 11, 4, 0, 30)).millisecondsSinceEpoch,
          isUtc: true);
      final e = ShiftEntry('2026-11-03', 'wasmachine', 0.65,
          startMin: 30, startUtc: start);
      final back = ShiftEntry.fromJson(jsonDecode(jsonEncode(e.toJson())))!;
      expect(back.startUtc, start);
      expect(back.startAt, start);
      // An entry from 3 to 6 November: only the minutes, on its own day
      // (a night run after midnight then reads a day early).
      final old = ShiftEntry.fromJson(
          {'d': '2026-11-03', 'id': 'wasmachine', 'kwh': 0.65, 's': 30})!;
      expect(old.startAt!.millisecondsSinceEpoch,
          placeToUtc(DateTime(2026, 11, 3, 0, 30)).millisecondsSinceEpoch);
      expect(start.difference(old.startAt!), const Duration(hours: 24));
      // None at all: started, time unknown.
      final none = ShiftEntry.fromJson(
          {'d': '2026-11-03', 'id': 'wasmachine', 'kwh': 0.65})!;
      expect(none.startAt, isNull);
      final log = ShiftLog([e, none, const ShiftEntry('2026-11-03', 'tip:eco', 0.16)]);
      expect(log.startedOn('2026-11-03'), {'wasmachine': null});
      expect(ShiftLog([e]).startedOn('2026-11-03'), {'wasmachine': start});
      expect(ShiftLog([e]).startedOn('2026-11-03', ['vaatwasser']), isEmpty);
    });

    test('the dryer waits for a washing machine marked in the cheap hours',
        () {
      // Every quarter of the day equally cheap: the dryer goes as soon as
      // it may.
      final from = placeToUtc(DateTime(2026, 11, 3));
      final hours = [
        for (var q = 0; q < 96; q++)
          PriceHour(
              startUtc: from.add(Duration(minutes: 15 * q)),
              endUtc: from.add(Duration(minutes: 15 * q + 15)),
              mean: 1,
              rank: PriceRank.cheap),
      ];
      final s = _noPanels()..applianceIds = {'wasmachine', 'wasdroger'};
      final apps = s.toAppliances();
      final now = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      final washer = placeToUtc(DateTime(2026, 11, 3, 12, 0));
      List<CheapRun> plan(Map<String, DateTime?> started) => priceAdvice(
              hours: hours,
              plan: const DayPlan(
                  verdict: DayVerdict.weinigZon,
                  windowStartUtc: null,
                  windowEndUtc: null,
                  maxSurplusKw: 0,
                  runs: []),
              appliances: apps,
              day: _nov3,
              nowUtc: now,
              isToday: true,
              someoneHome: true,
              started: started)
          .cheapest;
      DateTime dryerOf(List<CheapRun> runs) => runs
          .firstWhere((r) => r.applianceIds.contains('wasdroger'))
          .startUtc;
      final w = apps.firstWhere((a) => a.id == 'wasmachine');
      final withTime = plan({'wasmachine': washer});
      expect(dryerOf(withTime).isBefore(washer.add(w.programDuration)),
          isFalse);
      expect(withTime.any((r) => r.applianceIds.contains('wasmachine')),
          isFalse);
      // Without the time (the old log) the dryer did not wait.
      expect(dryerOf(plan({'wasmachine': null})).isBefore(washer), isTrue);
    });

    test('"Past je contract": a night run counts at its real moment', () {
      final s = _noPanels()
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            preset: 'nl_dubbel',
            prices: {Band.peak: 0.30, Band.offPeak: 0.20},
            price: 0.25,
            currency: 'EUR')
        ..ownTariff = null;
      final log = ShiftLog([
        for (var d = 5; d <= 7; d++)
          ShiftEntry('2026-10-0$d', 'wasmachine', 0.65,
              startUtc: placeToUtc(DateTime(2026, 10, d + 1, 0, 30))),
      ]);
      final c = contractCheck(s, log, _nov3);
      expect(c, isNotNull);
      expect(c!.runs, 3);
      expect(c.own, closeTo(3 * 0.65 * 0.20, 0.02));
    });

    testWidgets('Today keeps a run marked "Timer gezet" where it was',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      final s = _noPanels();
      Future<void> today() => t.pumpWidget(_app(TodayScreen(
            key: UniqueKey(),
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc:
                    DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
          )));
      await _at(9, 40, () async {
        await today();
        await _settle(t);
        await t.tap(find.descendant(
            of: find.byKey(const ValueKey('goedkoop_wasmachine')),
            // Review 6, §4.1 (R6-D1): a filled button now.
            matching: find.byType(FilledButton)));
        await _settle(t);
        final log = await ShiftLog.load();
        final start = log.entries.single.startUtc!;
        // Review 6, §4.7 (R3-D): in the cheap night, and done just before
        // getting up (it was 23:00, the laundry wet until the morning).
        expect(placeTime(start).hour,
            anyOf(greaterThanOrEqualTo(21), lessThan(7)));
        // Calm, at the start it was given, with the way back.
        final done = find.byKey(const ValueKey('goedkoop_gedaan_wasmachine'));
        expect(done, findsOneWidget);
        expect(t.widget<Text>(done).data,
            S.timerGezetRond(clockAt(round5(start))));
        expect(find.text(S.ongedaanMaken), findsOneWidget);
      });
      // Later, Today opened again: the same, not planned anew.
      await _at(14, 10, () async {
        await today();
        await _settle(t);
        final start = (await ShiftLog.load()).entries.single.startUtc!;
        expect(
            t
                .widget<Text>(
                    find.byKey(const ValueKey('goedkoop_gedaan_wasmachine')))
                .data,
            S.timerGezetRond(clockAt(round5(start))));
        await t.tap(find.text(S.ongedaanMaken));
        await _settle(t);
        expect(find.byKey(const ValueKey('goedkoop_gedaan_wasmachine')),
            findsNothing);
        expect((await ShiftLog.load()).entries, isEmpty);
      });
    });
  });

  group('2. too little sun outside the app', () {
    final week = WeekOutlook(days: [
      _day(0),
      _day(1, forecast: false),
    ], floorKwh: 1);

    test('the widget and the first-week message say the honest line', () {
      final now = placeToUtc(DateTime(2026, 11, 3, 8));
      expect(widgetLowSunLine(week, 0, now, tooLittle: true),
          S.teWeinigZonKort);
      expect(widgetLowSunLine(week, 0, now), isNull);
      expect(greyMorningBody(week, 0, now, tooLittle: true),
          S.teWeinigZon(isToday: true));
      expect(greyMorningBody(week, 0, now), S.bewaarDeWas);
    });

    test('a later day worth waiting for still goes first', () {
      final w = WeekOutlook(days: [
        _day(0),
        _day(1),
        _day(2,
            v: DayVerdict.zonnig,
            kwh: 3,
            from: placeToUtc(DateTime(2026, 11, 5, 10)),
            to: placeToUtc(DateTime(2026, 11, 5, 14))),
      ], floorKwh: 1);
      final now = placeToUtc(DateTime(2026, 11, 3, 8));
      expect(widgetLowSunLine(w, 0, now, tooLittle: true),
          S.widgetBewaarVoor(DateTime.thursday, onzeker: true));
    });

    test('every language has the short line', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.teWeinigZonKort.trim(), isNotEmpty, reason: l.name);
        expect(s.teWeinigZonKort.length,
            lessThan(s.teWeinigZon(isToday: true).length),
            reason: l.name);
      }
    });
  });

  group('3. off-grid: one advice', () {
    final setup = const OffGrid();
    // Late: on the town's clock set by setUp, not the phone's.
    late final waitThursday = WeekOutlook(days: [
      _day(0),
      _day(1),
      _day(2,
          v: DayVerdict.zonnig,
          kwh: 3,
          from: placeToUtc(DateTime(2026, 11, 5, 10)),
          to: placeToUtc(DateTime(2026, 11, 5, 14))),
    ], floorKwh: 1);
    late final now = placeToUtc(DateTime(2026, 11, 3, 8));

    test('tight before the day to wait for: do it sooner', () {
      final o = OffGridOutlook(setup, [_budget(0), _budget(1, tight: true)],
          nowKwh: 3, estimated: false);
      final advice = waitThursday.lowSunAdvice(0, now);
      expect(advice.kind, LowSun.waitFor);
      expect(batteryBeforeWaiting(o, advice), DateTime(2026, 11, 4));
      // Tight tomorrow: no day before it to point to, so only that it
      // gets tight (UX review 3, idea 6: no "sooner" without a when).
      // R8 #13: tomorrow is "morgen", not its weekday.
      expect(widgetLowSunLine(waitThursday, 0, now, offGrid: o),
          S.ogKrapMorgen(washToday: false));
      expect(greyMorningBody(waitThursday, 0, now, offGrid: o),
          S.ogKrapMorgen(washToday: false));
    });

    test('tight only after that day, or today itself: no change', () {
      final later = OffGridOutlook(
          setup, [_budget(0), _budget(1), _budget(2), _budget(3, tight: true)],
          nowKwh: 3, estimated: false);
      expect(
          batteryBeforeWaiting(later, waitThursday.lowSunAdvice(0, now)),
          isNull);
      final todayTight = OffGridOutlook(
          setup, [_budget(0, tight: true), _budget(1, tight: true)],
          nowKwh: 1, estimated: false);
      expect(
          batteryBeforeWaiting(todayTight, waitThursday.lowSunAdvice(0, now)),
          isNull);
      expect(batteryBeforeWaiting(null, waitThursday.lowSunAdvice(0, now)),
          isNull);
    });
  });

  group('4. pairing by QR code', () {
    test('a code drawn here is read back from a camera-like frame', () {
      const code = 'SM1-0123456789abcdef0123456789abcdef.'
          'BwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwc';
      final image = QrImage(QrCode(
          payload: QrPayload.fromString(code),
          errorCorrectLevel: QrErrorCorrectLevel.medium));
      // 6 pixels per module, a quiet zone of 4 modules, padded rows (as a
      // camera's Y plane with a row stride).
      const px = 6, quiet = 4;
      final n = image.moduleCount;
      final side = (n + 2 * quiet) * px;
      final stride = side + 16;
      final bytes = Uint8List(stride * side)..fillRange(0, stride * side, 255);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          if (!image.isDark(y, x)) continue;
          for (var dy = 0; dy < px; dy++) {
            final row = ((y + quiet) * px + dy) * stride;
            for (var dx = 0; dx < px; dx++) {
              bytes[row + (x + quiet) * px + dx] = 20;
            }
          }
        }
      }
      expect(decodeQr(LumaFrame(bytes, side, side, stride)), code);
      // A frame without a code: nothing.
      expect(
          decodeQr(LumaFrame(Uint8List(100 * 100), 100, 100, 100)), isNull);
    });

    testWidgets('the code as a QR code, and "Scan de code" to enter one',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final prefs = <String, Object>{
        'household_v1': jsonEncode({
          'id': '0123456789abcdef0123456789abcdef',
          'key': base64.encode(List.filled(32, 7)),
          'device': 'fedcba9876543210fedcba9876543210',
          'last': clock.now().toUtc().toIso8601String(),
          'others': 0,
        }),
      };
      _freshPrefs(prefs);
      await t.pumpWidget(_app(const HouseholdScreen()));
      await _settle(t);
      expect(find.byKey(const ValueKey('koppel_qr')), findsOneWidget);
      expect(find.text(S.huisQrUitleg), findsOneWidget);
      // The code itself stays, to copy or share.
      final h = await Household.load();
      expect(find.text(h!.pairingCode), findsOneWidget);
      await t.tap(find.text(S.huisHebCode));
      await _settle(t);
      expect(find.byKey(const ValueKey('huis_scan')), findsOneWidget);
      // R3-I (review 6, round 3): the code's field next to the phone's
      // name ('telefoon_naam').
      expect(find.byKey(const ValueKey('telefoon_naam')), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
    });
  });

  group('7. the morning message in Today\'s words', () {
    test('"Zet de timer op …. Klaar rond …"', () {
      final washer =
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 10)
              .toAppliances()
              .firstWhere((a) => a.id == 'wasmachine');
      final start = placeToUtc(DateTime(2026, 11, 3, 11));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: start,
          windowEndUtc: placeToUtc(DateTime(2026, 11, 3, 15)),
          maxSurplusKw: 2,
          runs: [PlannedRun(appliance: washer, startUtc: start)]);
      final now = placeToUtc(DateTime(2026, 11, 3, 7));
      final msg = buildMorningMessage(plan, now)!;
      final v = runViews(plan, now).first;
      expect(
          '${msg.title}. ${msg.body}',
          startsWith('Wasmachine: '
              '${smallAfterColon(S.zetTimerOp(S.uren(v.instr.delay!)))}. '
              '${S.klaarRondZin(clockAt(v.readyUtc))}'));
      expect(msg.body, isNot(contains('klaar over')));
    });

    test('every language puts name, act and time in', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final x = s.ochtendRegel('NAAM', 'DOEN', 'DAARNA');
        expect(x, allOf(contains('NAAM'), contains('DOEN'), contains('DAARNA')),
            reason: l.name);
        expect(s.ochtendRegel('NAAM', 'DOEN', '').trim(),
            isNot(endsWith(' ')), reason: l.name);
        expect(s.kwhUitleg('0,65'), contains('0,65'), reason: l.name);
        for (final x in [
          s.huisQrUitleg, s.huisQrLabel, s.huisScan, s.huisScanUitleg,
          s.huisGeenCamera, s.kwhWatIs, s.zonBalkUitleg,
        ]) {
          expect(x.trim(), isNotEmpty, reason: l.name);
        }
      }
    });
  });

  group('5, 6. settings and kWh', () {
    testWidgets('without panels the home question does not speak of the sun',
        (t) async {
      for (final sun in [true, false]) {
        await t.pumpWidget(_app(Scaffold(
            body: SomeoneHomeField(
                someoneHome: true, withSun: sun, onChanged: (_) {}))));
        expect(find.text(S.thuisVraag), findsOneWidget);
        expect(find.text(S.thuisAntwoord(true)),
            sun ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('Today without panels: what kWh is, after a tap', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await _at(9, 40, () async {
        await t.pumpWidget(_app(TodayScreen(
          key: UniqueKey(),
          settings: _noPanels(),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
        )));
        await _settle(t);
        expect(find.byKey(const ValueKey('tarief_figuur')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('kwh_info')));
        await _settle(t);
        expect(find.text(S.kwhUitleg('0,65')), findsOneWidget);
      });
    });
  });
}
