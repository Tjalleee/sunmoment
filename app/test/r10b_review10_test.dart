// Review 10 (internal notes, 14 November 2026; R10B):
// bugs #1-#5 first, then the head decided once (#12/#13), the live service
// (#8/#9), the plainer sentences (#6/#7/#11/#14), the settings' migration
// number (#18) and the Monday look back (#24).
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart' show outlookWindow;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/headline.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/today_model.dart';
import 'package:sunmoment/ui/today/live_line.dart';

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(DateTime day, Future<T> Function() body, {int hour = 9}) =>
    withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, hour))),
        body);

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, DateTime day,
    {required List<double> clouds}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

DayOutlook _day(int i, DayVerdict v, double kwh, {DateTime? base}) {
  final b = base ?? _nov3;
  final d = DateTime(b.year, b.month, b.day + i);
  final usable = v != DayVerdict.weinigZon || kwh > 0;
  return DayOutlook(
      day: d,
      index: i,
      hasForecast: true,
      verdict: v,
      blockKwh: kwh,
      washKwh: kwh,
      fromUtc: usable ? placeToUtc(DateTime(d.year, d.month, d.day, 11)) : null,
      toUtc: usable ? placeToUtc(DateTime(d.year, d.month, d.day, 13)) : null);
}

class _Fixed implements DeviceReader {
  _Fixed(this.f);
  final Future<LiveReading> Function() f;
  int reads = 0;
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) {
    reads++;
    return f();
  }
}

void main() {
  // c5pkg8: the old behaviour with every brand (the store list is narrower).
  setUp(() {
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    deviceLinkWarningsEnabled = false;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  group('bug #1: the tab Morgen names the day, not "morgen"', () {
    testWidgets('tab 1, the day to wait for is index 2: "Wacht tot donderdag"',
        (t) async {
      await _at(_nov3, () async {
        await _today(t, _utrecht(), _nov3,
            clouds: const [0.1, 0.1, 1.0, 0.1, 0.1, 0.1, 0.1]);
        await t.tap(find.text(S.morgen).first);
        await _settle(t, 6);
        // 5 November 2026 is a Thursday.
        final right = S.wachtTot(DateTime.thursday, isTomorrow: false);
        final wrong = S.wachtTot(DateTime.thursday, isTomorrow: true);
        expect(right, isNot(wrong));
        expect(find.textContaining(right, findRichText: true), findsWidgets);
        expect(find.textContaining(wrong, findRichText: true), findsNothing);
      });
    });

    test('the model: "morgen" counts from the day it is read', () {
      final week = WeekOutlook(days: [
        _day(0, DayVerdict.weinigZon, 0),
        _day(1, DayVerdict.weinigZon, 0),
        _day(2, DayVerdict.zonnig, 3),
      ], floorKwh: 1);
      final h = greyHeadline(week, 1, placeToUtc(DateTime(2026, 11, 3, 8)));
      expect(h.kind, HeadKind.waitFor);
      expect(h.day!.index, 2);
      expect(h.isTomorrowFor(0), isFalse, reason: 'read today');
      expect(h.isTomorrowFor(1), isTrue, reason: 'a message read on day 1');
    });
  });

  group('bug #2: "Batterij vol" only while the sun gives more', () {
    final now = DateTime.utc(2026, 11, 3, 12);
    test('taking from the grid with a full battery: its charge, no "zon"',
        () {
      final r = LiveReading(
          at: now, source: 'x', gridW: 400, batterySocPct: 98);
      final text = liveLineText(r, now)!;
      expect(text, contains(S.liveVanNet(S.decimal(0.4, digits: 1))));
      expect(text, contains(S.liveBatterij(98)));
      expect(text, isNot(contains(S.liveBatterijVol)));
    });
    test('feeding in with a full battery: "Batterij vol" stays', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: -900, batterySocPct: 98);
      expect(liveLineText(r, now), contains(S.liveBatterijVol));
    });
    test('panels only (no meter) under 100 W: its charge', () {
      final r =
          LiveReading(at: now, source: 'x', pvW: 50, batterySocPct: 97);
      expect(liveLineText(r, now), S.liveBatterij(97));
    });
  });

  testWidgets('bug #3: saving a device keeps the battery for "vol om …"',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    DeviceReader fake(DeviceConfig d) => _Fixed(() async => LiveReading(
        at: clock.now().toUtc(), source: 'Fronius', gridW: -1800));
    final live = LiveService(readers: fake, inForeground: () => true);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    final kwh = s.homeBatterySpec!.capacityKwh;
    live.batteryKwh = kwh;
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
          s: s,
          edit: (change) => change(),
          discover: () async => const [],
          reader: fake,
          live: live),
    ));
    await t.pump();
    Future<void> tapKey(String key) async {
      final f = find.byKey(ValueKey(key));
      await t.scrollUntilVisible(f, 100,
          scrollable: find.byType(Scrollable).first);
      // RES-KOPPEL-2: a longer brand list; built is not yet on screen.
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
    }

    await tapKey('merk_fronius_solar_api');
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.20');
    await t.pump();
    await tapKey('koppel_test');
    await t.pumpAndSettle();
    await tapKey('koppel_bewaar');
    await t.pumpAndSettle();
    expect(s.devices.usable, hasLength(1));
    expect(live.batteryKwh, kwh, reason: 'not wiped by start()');
    live.stop();
  });

  group('bug #4: no "goed moment" under a head that waits', () {
    final now = DateTime.utc(2026, 11, 3, 12);
    final r = LiveReading(at: now, source: 'x', gridW: -1800);
    test('the short line, in every language', () {
      expect(liveLineText(r, now), S.liveOver('1,8'));
      expect(liveLineText(r, now, advise: false), S.liveOverKort('1,8'));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.liveOverKort('1,8'), contains('1,8'), reason: l.name);
        expect(s.liveOverKort('1,8').length,
            lessThan(s.liveOver('1,8').length),
            reason: l.name);
      }
    });
    testWidgets('the day card: an act that starts later', (t) async {
      final svc = LiveService(readers: (_) => null);
      await withClock(Clock.fixed(now), () async {
        svc.reading.value = r;
        await t.pumpWidget(_app(Scaffold(
            body: Column(children: [
          LiveLine(service: svc, advise: false),
          LiveLine(key: const ValueKey('b'), service: svc),
        ]))));
        expect(find.text(S.liveOverKort('1,8')), findsOneWidget);
        expect(find.text(S.liveOver('1,8')), findsOneWidget);
      });
    });
  });

  testWidgets('#6: the head and its clock time are read as one sentence',
      (t) async {
    final handle = t.ensureSemantics();
    const act = HeroAct(
        applianceId: 'wasmachine',
        act: 'zet de timer op 2 uur',
        after: 'Hij start zelf rond 12:00.',
        later: true);
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2026, 11, 3, 10),
        windowEndUtc: DateTime.utc(2026, 11, 3, 14),
        maxSurplusKw: 3,
        runs: const []);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: DayHero(
                data: DayData(_nov3, const [], const [], plan, null),
                act: act)))));
    final head = keepNumberWithUnit(
        S.ochtendRegel(S.applianceName('wasmachine'), act.act, ''));
    expect(find.bySemanticsLabel('$head ${act.after}'), findsOneWidget);
    // Read once, not twice.
    expect(find.bySemanticsLabel(act.after), findsNothing);
    handle.dispose();
  });

  test('#7: a late start in words: helemaal, grotendeels, deels; no %', () {
    expect(S.nuNogZon(100),
        'Zet je hem nu aan, dan draait hij helemaal op zon.');
    expect(S.nuNogZon(70), contains('grotendeels'));
    expect(S.nuNogZon(30), contains('deels'));
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final three = {s.nuNogZon(95), s.nuNogZon(70), s.nuNogZon(30)};
      expect(three, hasLength(3), reason: l.name);
      for (final x in three) {
        expect(x, isNot(contains('%')), reason: l.name);
      }
    }
  });

  group('#8/#9: the live service', () {
    test('a device that does not answer sits out; the other goes on',
        () async {
      final good = _Fixed(() async =>
          LiveReading(at: clock.now().toUtc(), source: 'HW', gridW: -500));
      final dead = _Fixed(() async =>
          throw const DeviceException(DeviceFault.unreachable));
      DeviceConfig dev(String host, DeviceProtocol p) => DeviceConfig(
          protocol: p, host: host, label: host, addedAt: '2026-11-01');
      final a = dev('192.168.1.2', DeviceProtocol.homewizardV1);
      final b = dev('192.168.1.3', DeviceProtocol.froniusSolarApi);
      final svc = LiveService(
          readers: (d) => d.host == a.host ? good : dead,
          inForeground: () => true);
      final at = DateTime.utc(2026, 11, 3, 11, 4);
      await withClock(Clock.fixed(at), () async {
        svc.start(DevicesConfig([a, b]));
        await svc.pollOnce();
        expect(svc.reading.value?.gridW, -500);
        expect(svc.lastSeen[a.linkKey], at, reason: 'the app clock (#9)');
        expect(dead.reads, 1);
        await svc.pollOnce(); // the dead one sits out one round
        expect(good.reads, greaterThanOrEqualTo(2));
        expect(dead.reads, 1);
        await svc.pollOnce(); // and is tried again
        expect(dead.reads, 2);
        await svc.pollOnce();
        await svc.pollOnce(); // then two rounds out
        expect(dead.reads, 2);
        svc.stop();
      });
    });

    test('devices are read at the same time', () async {
      final slow = Completer<LiveReading>();
      final r1 = _Fixed(() => slow.future);
      final r2 = _Fixed(() async =>
          LiveReading(at: clock.now().toUtc(), source: 'HW', gridW: -500));
      DeviceConfig dev(String host) => DeviceConfig(
          protocol: DeviceProtocol.homewizardV1,
          host: host,
          label: host,
          addedAt: '2026-11-01');
      final svc = LiveService(
          readers: (d) => d.host.endsWith('2') ? r1 : r2,
          inForeground: () => true);
      svc.start(DevicesConfig([dev('192.168.1.2'), dev('192.168.1.3')]));
      await Future<void>.delayed(Duration.zero);
      expect(r1.reads, 1);
      expect(r2.reads, 1, reason: 'not waiting for the first device');
      slow.completeError(const DeviceException(DeviceFault.unreachable));
      await Future<void>.delayed(Duration.zero);
      svc.stop();
    });
  });

  test('#11: hourly prices in two sentences, no "komen er niet"', () {
    expect(S.contractUurGeen,
        'Uurprijzen voor jouw plek kan de app niet tonen. '
        'Kijk daarvoor in de app van je leverancier.');
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).contractUurGeen;
      expect(RegExp(r'[.。]').allMatches(t).length, lessThanOrEqualTo(2),
          reason: l.name);
    }
  });

  test('#14: the weather source has its name', () {
    expect(S.weerKort, 'Weer: Duitse weerdienst (DWD)');
  });

  test('#23: the head never breaks "2 / uur"', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final head = keepNumberWithUnit(s.ochtendRegel(
          s.applianceName('wasmachine'),
          s.zetTimerOp(s.uren(const Duration(hours: 3))),
          ''));
      expect(head, isNot(matches(RegExp(r'\d '))), reason: l.name);
    }
    expect(keepNumberWithUnit('op 2 uur'), 'op 2\u00A0uur');
  });

  group('#12/#13: one head for Today, the widget and the message', () {
    // 20 fixed weeks: every day a verdict from a fixed pattern, the head
    // of day 0 and day 1 compared over the three surfaces.
    const vs = [
      DayVerdict.weinigZon,
      DayVerdict.wisselend,
      DayVerdict.zonnig,
    ];
    for (var n = 0; n < 20; n++) {
      test('week $n', () {
        final base = DateTime(2026, 11, 2 + n);
        final days = [
          for (var i = 0; i < 7; i++)
            () {
              final v = i == 0 ? DayVerdict.weinigZon : vs[(n * 7 + i * 3) % 3];
              final kwh = switch (v) {
                DayVerdict.weinigZon => (n + i) % 4 == 0 ? 0.8 : 0.0,
                DayVerdict.wisselend => 1.5 + ((n + i) % 3) * 0.4,
                _ => 3.0 + (n % 2),
              };
              return _day(i, v, kwh, base: base);
            }(),
        ];
        final week = WeekOutlook(days: days, floorKwh: 1);
        final nowUtc = placeToUtc(base.add(const Duration(hours: 7)));
        for (final tooLittle in [false, true]) {
          for (final index in [0, 1]) {
            final h = greyHeadline(week, index, nowUtc, tooLittle: tooLittle);
            final widget =
                widgetLowSunLine(week, index, nowUtc, tooLittle: tooLittle);
            final message =
                greyMorningBody(week, index, nowUtc, tooLittle: tooLittle);
            final why = 'week $n, day $index, tooLittle $tooLittle, $h';
            switch (h.kind) {
              case HeadKind.waitFor:
                expect(widget, S.widgetBewaarVoor(h.day!.day.weekday),
                    reason: why);
                expect(
                    message,
                    S.bewaarVoor(
                        weekday: h.day!.day.weekday,
                        isTomorrow: h.isTomorrowFor(index),
                        venster: outlookWindow(h.day!),
                        onzeker: h.day!.uncertain),
                    reason: why);
              case HeadKind.tooLittle:
                expect(widget, S.teWeinigZonKort, reason: why);
                expect(message, S.teWeinigZon(isToday: true), reason: why);
              case HeadKind.bestChance:
                expect(widget, S.widgetBesteKans(outlookWindow(h.day!)),
                    reason: why);
                expect(message, S.besteKans(outlookWindow(h.day!),
                    isToday: true), reason: why);
              case HeadKind.generic:
                expect(widget, isNull, reason: why);
                expect(message, S.bewaarDeWas, reason: why);
              case HeadKind.batteryTight:
                fail('no battery here: $why');
            }
            // The decision is the week's own advice.
            final advice = week.lowSunAdvice(index, nowUtc);
            if (!tooLittle) {
              expect(h.kind.name, advice.kind.name, reason: why);
              expect(h.day?.index, advice.day?.index, reason: why);
            }
          }
        }
      });
    }
  });

  group('#18: migrations run once, by number', () {
    test('an old setup: the step runs once, the old keys stay', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..morningNotification = true
        ..startNudge = true;
      final old = s.toJson()..remove('schema');
      final back = Settings.fromJson(old);
      expect(back.settingsSchema, 0);
      expect(back.runMigrations(), isTrue);
      expect(back.settingsSchema, Settings.kSettingsSchema);
      expect(back.runMigrations(), isFalse, reason: 'once');
      final j = back.toJson();
      expect(j['schema'], Settings.kSettingsSchema);
      for (final k in ['startNudge', 'cheapNow', 'morningNotification']) {
        expect(j.containsKey(k) || old.containsKey(k) == j.containsKey(k),
            isTrue, reason: k);
      }
    });
    test('a new setup needs no step', () {
      expect(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).runMigrations(),
          isFalse);
    });
    test('load stores the step reached', () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final old = s.toJson()..remove('schema');
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(old)});
      final loaded = (await Settings.load())!;
      expect(loaded.settingsSchema, Settings.kSettingsSchema);
      final prefs = await SharedPreferences.getInstance();
      // c5pkg2: the newest step ([Settings.kSettingsSchema]).
      expect(prefs.getString('settings_v1'),
          contains('"schema":${Settings.kSettingsSchema}'));
    });
  });

  group('#24: on a Monday, last week in "Meer details"', () {
    final monday = DateTime(2026, 11, 9);
    Future<void> show(WidgetTester t, List<String> log) async {
      await SunLog(log).save();
      await _today(t, _utrecht(), monday,
          clouds: const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
      final more = find.byKey(const ValueKey('meer_details'));
      await t.ensureVisible(more);
      await t.tap(more);
      await t.pumpAndSettle();
    }

    testWidgets('two runs last week', (t) async {
      await _at(monday, () async {
        await show(t, ['2026-11-03|wasmachine', '2026-11-05|vaatwasser']);
        expect(find.textContaining(S.vorigeWeekOpZon(2)), findsOneWidget);
      });
    });
    testWidgets('nothing logged: nothing said', (t) async {
      await _at(monday, () async {
        await show(t, const []);
        expect(find.textContaining('Vorige week'), findsNothing);
      });
    });
    testWidgets('not on a Tuesday', (t) async {
      await _at(_nov3, () async {
        await SunLog(['2026-10-27|wasmachine']).save();
        await _today(t, _utrecht(), _nov3,
            clouds: const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
        final more = find.byKey(const ValueKey('meer_details'));
        await t.ensureVisible(more);
        await t.tap(more);
        await t.pumpAndSettle();
        expect(find.textContaining('Vorige week'), findsNothing);
      });
    });
  });
}
