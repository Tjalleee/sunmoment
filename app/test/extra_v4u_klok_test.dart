// Group U (ronde 4, 22 December 2026): one clock for "now", the phone's
// own clock only where the phone is meant, and the same rule in one place.
// Found by running the suite with TZ=Pacific/Auckland and
// TZ=America/Los_Angeles: the suite must not depend on the machine's zone.
//
//   cd app && TZ=Pacific/Auckland flutter test test/extra_v4u_klok_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/eclipse.dart' show halfHour;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/phone_move.dart' show phoneMoveFileName;
import 'package:sunmoment/feedback/crash_report.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';

import 'melding_reden_test.dart' as m;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    debugPhoneZone = null;
    usePlaceZone(null);
  });

  group('U1: the phone\'s own clock can be named in a test', () {
    // 26 November 2026, 02:00 UTC: 03:00 in Amsterdam, 18:00 the day
    // before in Los Angeles.
    final at = DateTime.utc(2026, 11, 27, 2);

    test('the night abroad follows the named phone zone', () {
      debugNightAbroadOff = false;
      debugPhoneInPlaceZone = false;
      addTearDown(() {
        debugNightAbroadOff = true;
        debugPhoneInPlaceZone = true;
      });
      debugPhoneZone = 'Europe/Amsterdam';
      expect(phoneNightAbroad(at), isTrue);
      debugPhoneZone = 'America/Los_Angeles';
      expect(phoneNightAbroad(at), isFalse);
    });

    test('in the town\'s zone or not, by the named phone zone', () {
      debugPhoneInPlaceZone = null;
      addTearDown(() => debugPhoneInPlaceZone = true);
      usePlaceZone('America/New_York');
      withClock(Clock.fixed(DateTime.utc(2026, 11, 26, 17)), () {
        debugPhoneZone = 'Europe/Amsterdam';
        expect(phoneInPlaceZone(), isFalse);
        debugPhoneZone = 'America/New_York';
        expect(phoneInPlaceZone(), isTrue);
      });
    });

    test('"Meld toch" keeps its zone through summer and winter time', () {
      debugPhoneZone = 'Europe/Amsterdam';
      withClock(Clock.fixed(DateTime.utc(2026, 12, 22, 12)), () {
        expect(phoneOffsetMin(), 60);
        // Summer time of the same zone still counts as the same phone.
        expect(phoneZoneHasOffset(120), isTrue);
        expect(phoneZoneHasOffset(-300), isFalse);
      });
    });
  });

  group('U2: one rule for the phone\'s date in file names', () {
    test('backup and move file name the same day, the phone\'s own', () {
      // 23:30 UTC on 7 November: the 8th in Amsterdam, the 7th in Los
      // Angeles. Before, each file had its own copy of the rule.
      final utc = DateTime.utc(2026, 11, 7, 23, 30);
      debugPhoneZone = 'Europe/Amsterdam';
      expect(autoBackupFileName(utc), 'sunmoment-backup-2026-11-08.json');
      expect(phoneMoveFileName(utc), 'sunmoment-2026-11-08.json');
      debugPhoneZone = 'America/Los_Angeles';
      expect(autoBackupFileName(utc), 'sunmoment-backup-2026-11-07.json');
      expect(phoneMoveFileName(utc), 'sunmoment-2026-11-07.json');
      expect(phoneDayIso(utc), '2026-11-07');
    });

    test('the town\'s zone does not decide the phone\'s date', () {
      debugPhoneZone = 'Europe/Amsterdam';
      usePlaceZone('Pacific/Auckland');
      expect(phoneDayIso(DateTime.utc(2026, 11, 7, 12)), '2026-11-07');
    });
  });

  group('U3: the eclipse band on half hours of the town\'s clock', () {
    test('Kathmandu (UTC+5:45): 11:55 gives 11:30 and 12:00', () {
      usePlaceZone('Asia/Kathmandu');
      final t = DateTime.utc(2027, 8, 2, 6, 10); // 11:55 in Kathmandu
      final down = halfHour(t, up: false), up = halfHour(t, up: true);
      expect(hhmmOf(placeFields(down)), '11:30');
      expect(hhmmOf(placeFields(up)), '12:00');
      // A time already on the half hour stays.
      expect(halfHour(up, up: true), up);
      expect(halfHour(up, up: false), up);
    });

    test('Amsterdam: as before', () {
      usePlaceZone('Europe/Amsterdam');
      expect(halfHour(DateTime.utc(2027, 8, 2, 8, 7), up: false),
          DateTime.utc(2027, 8, 2, 8));
      expect(halfHour(DateTime.utc(2027, 8, 2, 10, 7), up: true),
          DateTime.utc(2027, 8, 2, 10, 30));
    });
  });

  group('U4: the app\'s clock, not the machine\'s, for "now"', () {
    final pinned = DateTime.utc(2026, 3, 1, 9, 15);

    test('an error line carries the app\'s time', () async {
      await withClock(Clock.fixed(pinned), () async {
        await logError('u4', StateError('x'), typeOnly: true);
      });
      final lines = await recentErrors();
      expect(lines.last, startsWith('2026-03-01T09:15Z u4 '));
    });

    test('the crash card waits 30 days on the app\'s clock', () async {
      await withClock(Clock.fixed(pinned), () async {
        await crashReportAnswered();
        await recordUncaught('u4', StateError('y'), null);
        expect(await crashReportDue(), isFalse);
      });
      await withClock(Clock.fixed(pinned.add(crashOfferEvery)), () async {
        expect(await crashReportDue(), isTrue);
      });
    });

    testWidgets('the notification card judges the last run by the app\'s '
        'clock', (tester) async {
      // A run an hour before the pinned moment is fresh: the card must not
      // call it old because the machine's own date is much later.
      final now = DateTime.utc(2026, 6, 15, 10);
      final run = now.subtract(const Duration(hours: 1));
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: Scaffold(
            body: SingleChildScrollView(
                child: NotificationCheckCard(
                    diagnostics: m.diag(lastRun: run, battery: true),
                    showAllChecks: true)),
          ),
        ));
        expect(find.textContaining(S.checkAchtergrondOudHier(shownLocal(run))),
            findsNothing);
      });
    });
  });
}

String hhmmOf(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
