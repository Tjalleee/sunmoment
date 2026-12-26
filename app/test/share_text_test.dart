import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

const washer = Appliance(
  id: 'wasmachine',
  peakKw: 2,
  programDuration: Duration(minutes: 112),
  peakDuration: Duration(minutes: 12),
  timerKind: TimerKind.readyIn,
);
const dishes = Appliance(
  id: 'vaatwasser',
  peakKw: 2,
  programDuration: Duration(minutes: 150),
  peakDuration: Duration(minutes: 23),
  timerKind: TimerKind.startIn,
);

// 10 April 2027, CEST (UTC+2): window 11:00–16:00 local.
final plan = DayPlan(
  verdict: DayVerdict.zonnig,
  windowStartUtc: DateTime.utc(2027, 4, 10, 9),
  windowEndUtc: DateTime.utc(2027, 4, 10, 14),
  maxSurplusKw: 3,
  runs: [
    PlannedRun(appliance: washer, startUtc: DateTime.utc(2027, 4, 10, 9)),
    PlannedRun(appliance: dishes, startUtc: DateTime.utc(2027, 4, 10, 10)),
  ],
);

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  setUp(() {
    dayShareEnabled = true;
  });
  tearDown(() {
    dayShareEnabled = false;
  });
  // Times are formatted in the roof's zone, so these tests pass on any
  // machine clock (also a UTC build server).
  setUpAll(tzdata.initializeTimeZones);
  tearDown(() => useLanguage(AppLanguage.nl));

  test('clock times only, no relative timer, no kWh', () {
    final t = buildShareText(
      plan: plan,
      nowUtc: DateTime.utc(2027, 4, 10, 5, 30),
      isToday: true,
      lowSunLine: '',
      roofTz: 'Europe/Amsterdam',
    );
    expect(t, startsWith('Vandaag zonnig, beste moment 11:00–16:00.'));
    // A ready-in timer rounds up: 13:00 minus the 112-minute program.
    expect(t, contains('Wasmachine: start 11:10, klaar rond 13:00.'));
    expect(t, contains('Vaatwasser: start 12:00, klaar rond 14:30.'));
    expect(t, isNot(contains('klaar over')));
    expect(t, isNot(contains('kWh')));
    expect(t, endsWith(S.deelVoet));
  });

  test('late in the window: "now" for the first run, the next keeps its '
      'own time', () {
    final t = buildShareText(
      plan: plan,
      nowUtc: DateTime.utc(2027, 4, 10, 10, 15),
      isToday: true,
      lowSunLine: '',
      roofTz: 'Europe/Amsterdam',
    );
    expect(t, contains('Wasmachine: zet hem nu aan, klaar rond'));
    // a25fix1 (appliances-1): started now, not by the shortest timer.
    expect(t, contains('Wasmachine: zet hem nu aan, klaar rond 14:05.'));
    // Review 14 #1: the washer, 75 minutes past its planned start and long
    // past its heating, counts as started on time; the dishwasher keeps
    // its own (passed) time instead of moving an hour every hour.
    expect(t, contains('Vaatwasser: zet hem nu aan, klaar rond 14:45.'));
  });

  test('runs that cannot finish in the sun are left out', () {
    final t = buildShareText(
      plan: plan,
      nowUtc: DateTime.utc(2027, 4, 10, 13, 0),
      isToday: true,
      lowSunLine: '',
      roofTz: 'Europe/Amsterdam',
    );
    expect(t, isNot(contains('Vaatwasser')));
  });

  test('tomorrow, in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = buildShareText(
        plan: plan,
        nowUtc: DateTime.utc(2027, 4, 9, 19),
        isToday: false,
        lowSunLine: '',
        roofTz: 'Europe/Amsterdam',
      );
      expect(t, isNot(contains('null')));
      expect(
          t,
          contains(switch (l) {
            AppLanguage.nl => 'Morgen zonnig',
            AppLanguage.de => 'Morgen sonnig',
            AppLanguage.en => 'Sunny tomorrow',
            // Checked for the three languages above; the rest only for
            // completeness (no 'null').
            _ => '',
          }));
    }
  });

  test('a grey day shares the advice line', () {
    final grey = DayPlan(
      verdict: DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: const [],
    );
    final t = buildShareText(
      plan: grey,
      nowUtc: DateTime.utc(2027, 4, 10, 6),
      isToday: true,
      lowSunLine: 'Bewaar de was tot donderdag.',
      roofTz: 'Europe/Amsterdam',
    );
    expect(t, startsWith(S.geenGoedMoment(isToday: true)));
    expect(t, contains('Bewaar de was tot donderdag.'));
  });

  testWidgets('the share button hands over the plan (copied without a '
      'share sheet)', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    final now = roofToday();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day)),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    // Tomorrow always has something to share.
    await tester.tap(find.text(S.morgen).first);
    await settle();
    await tester.tap(find.byTooltip(S.deelKnop));
    await settle();
    // Under its date: "Morgen" may be read the next day.
    final next = DateTime(now.year, now.month, now.day + 1);
    expect(copied, startsWith('${S.datumMetDag(next)}\nMorgen '));
    expect(copied, contains(S.deelVoet));
    expect(find.text(S.feedbackGekopieerd), findsOneWidget);
  });
}
