// Cycle 3, group F (angles 51–60: role-play personas), 16 November 2026:
// internal notes. Each persona walks the
// real app (start, Today over several days, the messages, Settings, the
// purchase, sharing); the groups below hold what failed on the code
// before the fix, and guards for what was already right.
//
// 51: a grandmother who only reads the messages: the last message before
//     the app goes quiet by itself says so, and how to keep them.
// 52: a sceptical engineer with a calculator: every "kWh × price =
//     amount" adds up with the numbers as written.
// 54: a night-shift worker: the quiet hours are "while you sleep", and
//     say honestly that runs on the own sun still come in daylight hours.
// 59: someone who distrusts apps: what the app sends, before the first
//     question.
// The rest (53, 55–58, 60): guards of the walk, see the doc.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_f_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show QuietHours;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart' show FakeWeatherSource;
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings/home_away_group.dart'
    show quietHoursApply;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/why_text.dart';

import 'helpers_settings.dart' show openPart;
import 'nep_meldingen.dart';

const _zone = 'Europe/Amsterdam';

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home, {Locale locale = const Locale('nl', 'NL')}) =>
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: locale,
      home: home,
    );

/// The numbers in a text as written in Dutch ("40,30", "€0,235", "9").
List<double> _numbers(String t) => [
      for (final m in RegExp(r'\d+(?:[.  ]\d{3})*(?:,\d+)?')
          .allMatches(t))
        double.parse(m
            .group(0)!
            .replaceAll(RegExp(r'[.  ]'), '')
            .replaceAll(',', '.')),
    ];

int _decimals(String number) {
  final i = number.indexOf(',');
  return i < 0 ? 0 : number.length - i - 1;
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('51 the grandmother who only reads the messages', () {
    Future<Map<Object?, Object?>?> morningAfter(int untapped) async {
      _fresh();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone(_zone);
      final s = Settings.fromJson({
        'placeName': 'Utrecht',
        'lat': 52.1,
        'lon': 5.1,
        'nudgeRhythm': 'every',
      })
        ..applianceIds = {'wasmachine'};
      // She opened the app once, at the start; then [untapped] messages
      // came and she read them without a tap.
      await SharedPreferencesAsync().setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1, 9).toIso8601String());
      for (var i = 0; i < untapped; i++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, 2 + i), DateTime(2027, 6, 2 + i, 7, 30));
      }
      final now = DateTime(2027, 6, 10, 5, 20);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(2027, 6, 9),
                cloudFactorPerDay: List.filled(10, 1.0))
            .forecast(latitude: s.lat, longitude: s.lon, days: 10);
        final byDay = groupByLocalDay(steps);
        final week = buildWeekOutlook(s, byDay, DateTime(2027, 6, 10));
        await planMessages(s, byDay, now, week,
            lockAtUtc: null, inRoofZone: true);
      });
      return phone.pending[1];
    }

    test('the fifth message without a tap says the app goes quiet after it, '
        'and how to keep the messages', () async {
      final m = await morningAfter(kAutoQuietAfter - 1);
      expect(m, isNotNull);
      expect(m!['body'] as String, endsWith(lastBeforeQuietLine(spring: true)));
      // The act stays first: the title is untouched.
      expect(m['title'] as String, contains(S.applianceName('wasmachine')));
    });

    test('earlier messages carry no such line', () async {
      for (final n in [0, kAutoQuietAfter - 2]) {
        final m = await morningAfter(n);
        expect(m, isNotNull, reason: '$n');
        expect(m!['body'] as String, isNot(contains(S.laatsteVoorStil)),
            reason: '$n');
      }
    });

    test('after the fifth the app is quiet, as before', () async {
      expect(await morningAfter(kAutoQuietAfter), isNull);
    });

    test('the help "De melding komt niet" names the quiet by itself '
        '(nl, en, de)', () {
      for (final (faq, word) in [
        (faqNl, 'vijf'),
        (faqEn, 'five'),
        (faqDe, 'fünf'),
      ]) {
        expect(faq.first.$2.join(' '), contains(word));
      }
    });
  });

  group('52 the engineer with a calculator', () {
    test('every "kWh × price = amount" adds up as written', () {
      final bad = <String>[];
      var n = 0;
      for (var k = 1; k <= 400; k += 7) {
        final kwh = k / 9.7;
        for (final per in [0.0349, 0.1149, 0.2349, 0.2851, 0.3999, 0.0612]) {
          for (final result in [kwh * per, kwh * per * 1.004]) {
            final t = kwhTimes(kwh, 'EUR', per, result);
            n++;
            if (t.contains('≈')) continue;
            final parts = t.split('=');
            final left = _numbers(parts.first);
            final right = parts.last.trim();
            final shown = _numbers(right).single;
            final digits = _decimals(
                RegExp(r'\d+(?:,\d+)?').firstMatch(right)!.group(0)!);
            var half = 0.5;
            for (var i = 0; i < digits; i++) {
              half /= 10;
            }
            final product = left[0] * left[1];
            if ((product - shown).abs() > half + 1e-9) bad.add(t);
          }
        }
      }
      expect(n, greaterThan(300));
      expect(bad, isEmpty, reason: bad.take(5).join('\n'));
    });

    test('the plain sum stays as it was', () {
      final t = kwhTimes(2, 'EUR', 0.31, 0.62);
      expect(t,
          '${whyKwh(2)}\u00A0kWh × ${perKwhText('EUR', 0.31)} = '
          '${amountText('EUR', 0.62)}');
    });
  });

  group('54 the night-shift worker', () {
    Settings home({int from = 22, int to = 7}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        contract: const Contract(
            kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]))
      ..quietHours = true
      ..quietFromHour = from
      ..quietToHour = to;

    test('the title is about sleep, not only the night', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.stilleUrenTitel, isNot(S.stilleUrenAanKort), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
      expect(S.stilleUrenTitel.toLowerCase(), isNot(contains('nacht')));
      expect(S.stilleUrenTitel.toLowerCase(), contains('slaap'));
      useLanguage(AppLanguage.en);
      expect(S.stilleUrenTitel.toLowerCase(), contains('sleep'));
    });

    // Cycle 3, group G (coordinator): the sun plan keeps out of the quiet
    // hours too (invalshoeken_groep_g_test.dart, 54/70), so the line that
    // said it did not ("stilleUrenZonWel") is gone.
    test('daytime quiet hours with panels: the switch is there', () {
      expect(quietHoursApply(home(from: 9, to: 16)), isTrue);
      expect(home(from: 9, to: 16).quietRange, const QuietHours(9, 16));
    });

    testWidgets('Settings shows the switch under daytime quiet hours',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      final s = home(from: 9, to: 16);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      expect(find.text(S.stilleUrenTitel), findsOneWidget);
      expect(find.textContaining(S.stilleUrenUitleg), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('59 the person who distrusts apps', () {
    testWidgets('the welcome screen opens "what the app sends" before any '
        'question', (t) async {
      _fresh();
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      final link = find.byKey(const ValueKey('welkom_privacy'));
      expect(link, findsOneWidget);
      expect(find.descendant(of: link, matching: find.text(S.privacyKopVerstuurt)),
          findsOneWidget);
      await t.ensureVisible(link);
      await t.tap(link);
      await t.pumpAndSettle();
      expect(find.byType(PrivacyScreen), findsOneWidget);
      expect(find.text(S.privacyKopVerstuurt), findsOneWidget);
      expect(t.takeException(), isNull);
      // Back: still the first step, nothing chosen.
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await t.pumpAndSettle();
      expect(find.text(S.welkomTitel), findsOneWidget);
    });
  });
}
