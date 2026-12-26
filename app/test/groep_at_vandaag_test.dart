// The Today screen: a battery line once, and the car on hourly prices in
// the early morning.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart' show planDay;
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

class _Weather implements WeatherSource {
  final List<WeatherStep> steps;
  _Weather(this.steps);
  @override
  String get attribution => 'Test';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      steps;
}

List<WeatherStep> _weather(DateTime d0,
        {required bool sunny, double grey = 15}) => [
      for (var d = -1; d < 8; d++)
        for (var h = 0; h < 24; h++)
          () {
            final up = h >= 7 && h < 19;
            final g = up ? (sunny ? 850.0 - (h - 13).abs() * 110 : grey) : 0.0;
            return WeatherStep(
                startUtc: placeDateUtc(d0.year, d0.month, d0.day + d, h),
                duration: const Duration(hours: 1),
                ghi: g,
                dni: sunny ? g * .8 : 0,
                dhi: sunny ? g * .3 : g,
                temperatureC: 12,
                windMs: 2);
          }()
    ];

Future<List<String>> _texts(WidgetTester t, Settings s, DateTime day,
    int hour, {required bool sunny, double grey = 15}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 14000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final now = placeDateUtc(day.year, day.month, day.day, hour, 10);
  priceHttpClient = () => MockClient((req) async {
        final m = RegExp(r'(\d{4})-(\d\d)-(\d\d)\.json$')
            .firstMatch(req.url.path);
        if (m == null) return http.Response('', 404);
        final d =
            DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
        if (d.isAfter(day) && hour < 13) return http.Response('', 404);
        return http.Response(
            jsonEncode({
              'v': 1,
              'zone': 'DK1',
              'day': isoDay(d),
              'start': placeDateUtc(d.year, d.month, d.day).toIso8601String(),
              'step': 60,
              'p': [
                for (var h = 0; h < 24; h++)
                  h < 9 ? 100.0 : (h < 16 ? 40.0 : 160.0)
              ],
            }),
            200);
      });
  late List<String> out;
  await withClock(Clock.fixed(now), () async {
    await Access.startTrialIfNeeded(nowUtc: now);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
            settings: s, weather: _Weather(_weather(day, sunny: sunny, grey: grey)))));
    for (var i = 0; i < 12; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    final more = find.text('Meer details');
    if (more.evaluate().isNotEmpty) {
      await t.tap(more.first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }
    out = [
      for (final x in t.widgetList<Text>(find.byType(Text)))
        x.data ?? x.textSpan?.toPlainText() ?? ''
    ];
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  return out;
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    priceFilesUrl = 'https://cdn.example';
  });
  tearDown(() => usePlaceZone('Europe/Amsterdam'));

  testWidgets('nobody home in the sun: the battery line stands there once',
      (t) async {
    usePlaceZone('Europe/Amsterdam');
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, someoneHome: false)
      // Only with someone at home, so nothing in the plan.
      ..applianceIds = {'wasdroger'}
      ..dryerMayRunAway = false
      ..panels = 14
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10
      ..timersConfirmed = true;
    final texts =
        await _texts(t, s, DateTime(2027, 5, 12), 8, sunny: true);
    final battery = texts.where((x) => x.startsWith('Je batterij is rond'));
    expect(battery, hasLength(1), reason: texts.join('\n'));
  });

  testWidgets('an hour before the car is full: on tomorrow\'s prices',
      (t) async {
    usePlaceZone('Europe/Copenhagen');
    final s = Settings(placeName: 'Aarhus', lat: 56.15, lon: 10.2)
      ..placeCc = 'DK'
      ..country = Country.dk
      ..dynamicContract = true
      ..evPhases = 1
      ..evReadyHour = 7
      ..timersConfirmed = true;
    final texts =
        await _texts(t, s, DateTime(2027, 12, 8), 6, sunny: false);
    expect(texts, contains(S.autoPrijzenNogNiet), reason: texts.join('\n'));
    expect(texts, isNot(contains(S.autoNiet)));
  });

  testWidgets('too little sun but cheap hours: those hours are the head',
      (t) async {
    usePlaceZone('Europe/Copenhagen');
    final s = Settings(placeName: 'Aarhus', lat: 56.15, lon: 10.2)
      ..placeCc = 'DK'
      ..country = Country.dk
      ..dynamicContract = true
      ..panels = 1
      ..applianceIds = {'wasmachine', 'vaatwasser'}
      ..timersConfirmed = true;
    final day = DateTime(2027, 10, 8);
    final plan = planDay(s, groupByLocalDay(_weather(day, sunny: false, grey: 400)), day).plan;
    expect(plan.tooLittleSun, isTrue, reason: '${plan.verdict} ${plan.windowStartUtc} ${plan.maxSurplusKw} ${plan.runs}');
    final texts = await _texts(t, s, day, 8, sunny: false, grey: 400);
    expect(texts.where((x) => x.startsWith('Vandaag goedkoop: 09:00')),
        isNotEmpty,
        reason: texts.join('\n'));
    expect(texts, isNot(contains(S.teWeinigZon(isToday: true))));
  });

  testWidgets('started by hand tomorrow: a reminder for that start',
      (t) async {
    usePlaceZone('Europe/Copenhagen');
    final s = Settings(placeName: 'Aarhus', lat: 56.15, lon: 10.2)
      ..placeCc = 'DK'
      ..country = Country.dk
      ..dynamicContract = true
      ..hasPanels = false
      ..applianceIds = {'wasmachine'}
      ..washerTimerKind = TimerKind.none
      ..timersConfirmed = true;
    final texts =
        await _texts(t, s, DateTime(2027, 10, 8), 21, sunny: false);
    expect(texts.where((x) => x.toLowerCase().contains('start morgen rond')), isNotEmpty,
        reason: texts.join('\n'));
    expect(texts.where((x) => x.startsWith('Herinner me morgen om')),
        isNotEmpty,
        reason: texts.join('\n'));
  });
}
