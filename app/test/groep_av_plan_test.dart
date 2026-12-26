// A German home with a grid fee per time of day (§ 14a, Modul 3): what the
// plan, the widget, the messages and Today say for companies with very
// different hours, and around the days the fee begins or a quarter ends.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/hints.dart';

Settings _home(String fee) => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.single),
    timerMaxAheadHours: 24,
    timersConfirmed: true)
  ..gridFeeId = fee;

T _at<T>(DateTime wall, T Function() body) =>
    withClock(Clock.fixed(placeToUtc(wall)), body);

({PricePlan plan, String? widget, String? message}) _see(
        String fee, DateTime wall) =>
    _at(wall, () {
      final s = _home(fee);
      final now = placeToUtc(wall);
      final day = DateTime(wall.year, wall.month, wall.day);
      final p = pricePlan(s, day, nowUtc: now, isToday: true)!;
      return (
        plan: p,
        widget: priceWidgetDay(p, s, day, isToday: true, nowUtc: now)
            ?.titleOnDay,
        message: p.runs.isEmpty
            ? null
            : priceMorningMessageFor(s, p, pricePlanAsDay(p, s), now)?.title,
      );
    });

TouPreset _fee(String id) => gridFeePresets.firstWhere((t) => t.id == id);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, String fee, DateTime wall) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('de')],
      home: TodayScreen(
          key: UniqueKey(),
          settings: _home(fee),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day)))));
  await _settle(t);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.de);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    noticeShowing.value = false;
  });
  tearDown(() => usePlaceZone(null));

  group('the cheap hours name the plan', () {
    test('a short night that cannot hold both runs', () {
      // Düsseldorf: cheap 02:00–05:00; the dishwasher begins at 01:00.
      for (final h in [8, 20]) {
        final d = _see('de_m3_duesseldorf', DateTime(2027, 1, 13, h));
        expect(placeTime(d.plan.runs.first.startUtc).hour, 1);
        expect(d.widget, 'Heute Nacht günstig: 02:00–05:00');
        expect(d.message, d.widget);
      }
    });

    test('a night whose first run begins before midnight', () {
      // Bruchsal: cheap 00:00–02:00; not "Heute günstig: 00:00–02:00".
      final d = _see('de_m3_bruchsal', DateTime(2027, 2, 10, 20));
      expect(placeTime(d.plan.runs.first.startUtc).hour, 22);
      expect(d.widget, 'Heute Nacht günstig: 00:00–02:00');
      expect(d.message, d.widget);
    });

    test('midday and a long night as before', () {
      expect(_see('de_m3_netzebw', DateTime(2027, 1, 13, 8)).widget,
          'Heute günstig: 10:00–14:00');
      expect(_see('de_m3_brandenburg', DateTime(2027, 1, 13, 20)).widget,
          'Heute Nacht günstig: 23:45–06:45');
    });

    test('a quarter of an hour names nothing', () {
      // The last evening of a quarter: cheap from 23:45 to midnight only.
      final d = _see('de_m3_brandenburg', DateTime(2027, 3, 31, 20));
      expect(d.plan.cheapWindow, isNull);
    });
  });

  group('the first and the last days', () {
    test('New Year’s Eve plans in the first cheap night', () {
      final before = _see('de_m3_brandenburg', DateTime(2026, 12, 30, 20));
      expect(before.plan.flat, isTrue);
      final eve = _see('de_m3_brandenburg', DateTime(2026, 12, 31, 20));
      expect(eve.plan.flat, isFalse);
      expect(eve.widget, 'Heute Nacht günstig: 00:00–06:45');
      expect(
          eve.plan.runs.every((r) =>
              !r.startUtc.isBefore(placeToUtc(DateTime(2027, 1, 1)))),
          isTrue);
    });

    test('the evening before a quarter with a cheap night', () {
      final d = _see('de_m3_duesseldorf', DateTime(2027, 9, 30, 20));
      expect(d.widget, 'Heute Nacht günstig: 02:00–05:00');
    });

    test('the evening before a cheap midday stays flat', () {
      expect(_see('de_m3_netzebw', DateTime(2026, 12, 31, 20)).plan.flat,
          isTrue);
      expect(_see('de_m3_odr', DateTime(2027, 3, 31, 20)).plan.flat, isTrue);
    });

    test('no hours outside the dates of the fee', () {
      final t = _fee('de_m3_netzebw');
      for (var h = 0; h < 24; h++) {
        expect(t.bandAt(DateTime.utc(2026, 12, 31, h), false), Band.mid);
        expect(t.bandAt(DateTime.utc(2028, 1, 1, h), false), Band.mid);
      }
      expect(t.bandAt(DateTime.utc(2027, 1, 1, 12), false), Band.offPeak);
      expect(t.bandAt(DateTime.utc(2027, 12, 31, 12), false), Band.offPeak);
    });

    test('from which day the fee differs', () {
      expect(gridFeeVariesFrom(_fee('de_m3_netzebw'), DateTime(2026, 12, 25)),
          DateTime(2027));
      expect(gridFeeVariesFrom(_fee('de_m3_netzebw'), DateTime(2027, 5, 1)),
          isNull);
      expect(gridFeeVariesFrom(_fee('de_m3_odr'), DateTime(2027, 2, 1)),
          DateTime(2027, 4));
      expect(
          gridFeeVariesFrom(_fee('de_m3_duesseldorf'), DateTime(2027, 4, 1)),
          DateTime(2027, 10));
      // After its last quarter with hours: nothing known yet.
      expect(gridFeeVariesFrom(_fee('de_m3_odr'), DateTime(2027, 10, 1)),
          isNull);
    });
  });

  testWidgets('Today says from which day the hours count', (t) async {
    final wall = DateTime(2027, 7, 14, 8);
    await withClock(Clock.fixed(placeToUtc(wall)), () async {
      await _today(t, 'de_m3_duesseldorf', wall);
      expect(find.text(S.eenPrijs), findsOneWidget);
      expect(find.text(S.netUrenVanafDag(S.datumKort(DateTime(2027, 10)))),
          findsOneWidget);
    });
  });

  testWidgets('"Warum dieser Zeitpunkt?" names the cheap part', (t) async {
    final wall = DateTime(2027, 1, 13, 20);
    await withClock(Clock.fixed(placeToUtc(wall)), () async {
      await _today(t, 'de_m3_duesseldorf', wall);
      expect(find.text(S.prijsVannachtTitel('02:00–05:00')), findsOneWidget);
      await t.tap(find.byTooltip(S.waarom).first, warnIfMissed: false);
      await _settle(t);
      expect(find.textContaining(S.waaromDeelsGoedkoop('02:00–05:00')),
          findsOneWidget);
    });
  });
}
