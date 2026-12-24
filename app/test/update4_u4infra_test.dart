// Update 4 (u4infra): time zones and clocks, weather data, errors and
// empty states, privacy of network calls, feedback (a50 #30 #31 #43 #44
// #47).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show widgetForecastStale;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart' show typicalDaySteps;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';
import 'package:sunmoment/ui/today/banners.dart' show ErrorView;
import 'package:sunmoment/ui/why_text.dart' show forecastUncertainty;

void main() {
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('#30 the end time across a clock change', () {
    final washer = Appliance.washer
        .copyWith(timerKind: TimerKind.endTime, noTimerReach: true);

    test('spring: the time to set on a clock not changed yet', () {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      // Sunday 28 March 2027, 02:00 -> 03:00; set the evening before.
      final run = PlannedRun(
          appliance: washer, startUtc: placeToUtc(DateTime(2027, 3, 28, 6)));
      final i = timerInstruction(run, placeToUtc(DateTime(2027, 3, 27, 21)));
      expect(i.clockShift, const Duration(hours: 1));
      final end = placeFields(i.atUtc!);
      final old = DateTime(2000, 1, 1, end.hour - 1, end.minute);
      expect(endTimeOldClock(i), hhmm(old));
      expect(endTimeClock(i),
          '${clockAt(i.atUtc!)} (klok van de machine nog niet verzet? Dan ${hhmm(old)})');
    });

    test('autumn: an hour later on the old clock', () {
      usePlaceZone('Europe/Amsterdam');
      // Sunday 31 October 2027, 03:00 -> 02:00.
      final run = PlannedRun(
          appliance: washer,
          startUtc: placeToUtc(DateTime(2027, 10, 31, 6)));
      final i =
          timerInstruction(run, placeToUtc(DateTime(2027, 10, 30, 21)));
      expect(i.clockShift, const Duration(hours: -1));
      final end = placeFields(i.atUtc!);
      expect(endTimeOldClock(i),
          hhmm(DateTime(2000, 1, 1, end.hour + 1, end.minute)));
    });

    test('a roof whose clock never changes: no hint, whatever the phone',
        () {
      // Before: with the phone in Amsterdam, 02:30 Tokyo time on the
      // night Amsterdam's clock skips 02:00-03:00 read as 03:30.
      usePlaceZone('Asia/Tokyo');
      final run = PlannedRun(
          appliance: washer,
          startUtc: DateTime.utc(2026, 3, 28, 15, 30));
      final i = timerInstruction(run, DateTime.utc(2026, 3, 28, 10));
      expect(i.clockChangeBefore, isFalse);
      expect(endTimeClock(i), clockAt(i.atUtc!));
    });

    test('every language keeps both times', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.tijdNaKlokwissel('07:52', '06:52');
        expect(t, startsWith('07:52'), reason: '$l');
        expect(t, contains('06:52'), reason: '$l');
      }
    });
  });

  group('#31 weather data', () {
    test('the widget keeps its times as long as the messages do', () {
      // A world pack: run 12Z, fetched 19 h later in the evening; the
      // morning slot is read 13 h after the fetch.
      final run = DateTime.utc(2026, 11, 20, 12);
      final fetched = DateTime.utc(2026, 11, 21, 7);
      final anchor = DateTime.utc(2026, 11, 21, 20);
      expect(widgetForecastStale(fetched, anchor, runUtc: run), isFalse);
      // 30 h after the fetch: too old, as for the messages.
      expect(
          widgetForecastStale(
              fetched, fetched.add(const Duration(hours: 31)),
              runUtc: run),
          isTrue);
      // 48 h after the run: too old, even when fetched late.
      expect(
          widgetForecastStale(run.add(const Duration(hours: 40)),
              run.add(const Duration(hours: 49)),
              runUtc: run),
          isTrue);
    });

    test('the typical day never claims a cloud estimate', () {
      useLanguage(AppLanguage.nl);
      final steps =
          typicalDaySteps(52.1, 5.1, DateTime.utc(2026, 6, 20, 22));
      expect(forecastUncertainty(null, steps), contains(S.schattingBewolking));
      expect(forecastUncertainty(null, steps, typical: true),
          [S.gewoneDagLabel]);
    });
  });

  group('#43 errors and empty states', () {
    testWidgets('the error card does not blame the internet, and offers a '
        'report', (t) async {
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(
          MaterialApp(home: Scaffold(body: ErrorView(onRetry: () {}))));
      expect(find.text(S.instellingenBewaard), findsOneWidget);
      expect(S.instellingenBewaard.toLowerCase(), isNot(contains('internet')));
      expect(find.byKey(const ValueKey('fout_rapport')), findsOneWidget);
    });

    test('no language promises internet in the error card any more', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.instellingenBewaard.toLowerCase(),
            isNot(contains('internet')), reason: '$l');
        expect(S.trekOmlaag, isNotEmpty);
        expect(S.instellingenOnleesbaarTitel, isNotEmpty);
      }
    });

    test('stored settings that cannot be read are told apart from none',
        () async {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      expect(await storedSettingsUnreadable(), isFalse);
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({Settings.storageKey: '{not json'});
      expect(await Settings.load(), isNull);
      expect(await storedSettingsUnreadable(), isTrue);
      // Setting up again keeps one copy of the old text first.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(Settings.corruptBackupKey);
      await keepUnreadableSettings();
      expect(prefs.getString(Settings.corruptBackupKey), '{not json');
    });

    testWidgets('the screen for unreadable settings: three ways on',
        (t) async {
      useLanguage(AppLanguage.nl);
      var retried = 0, again = 0;
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(MaterialApp(
          home: SettingsUnreadableScreen(
              onRetry: () async => retried++, onStartOver: () => again++)));
      expect(find.text(S.instellingenOnleesbaarTitel), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('onleesbaar_opnieuw')));
      await t.pumpAndSettle();
      expect(retried, 1);
      await t.tap(find.byKey(const ValueKey('onleesbaar_instellen')));
      await t.pumpAndSettle();
      expect(again, 1);
      expect(find.byKey(const ValueKey('onleesbaar_rapport')), findsOneWidget);
    });
  });
}
