// r4-d: a paused or away day is never a missed morning, not on the
// missed-morning card (top10_cards.dart) and not in "Melding komt niet?"
// (feedback/diagnostics.dart, morning_why.dart).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Settings _utrecht() => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      language: AppLanguage.nl,
      country: Country.nl,
    );

Diagnostics _diag(Settings s, Map<String, MorningRecord> days) => Diagnostics(
      app: const SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: 'samsung SM-S911B'),
      settings: s,
      notificationsAllowed: true,
      morningChannelOn: true,
      batteryUnrestricted: false,
      morningScheduled: true,
      lastForecastUtc: null,
      lastBackgroundRunUtc: clock.now().toUtc(),
      unlocked: true,
      morningDays: days,
      morningPendingDay: null,
    );

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  final now = DateTime(2026, 11, 8, 10);
  String d(int i) => isoDay(DateTime(2026, 11, 8 + i));
  // A record four days ago, then nothing: three days without a run.
  final records = <String, MorningRecord>{
    d(-4): (why: MorningWhy.planned, at: DateTime(2026, 11, 4, 7, 30)),
  };

  test('without a pause or away period, the days count as missed', () {
    final s = _utrecht();
    expect(missedMorningDays(records, now, quietOn: s.quietOn), 3);
  });

  test('away days are not missed', () {
    final s = _utrecht()
      ..awayFrom = d(-3)
      ..awayUntil = d(-2);
    expect(missedMorningDays(records, now, quietOn: s.quietOn), 1);
    final notes = [
      for (final l in dayLines(records, now, quietOn: s.quietOn)) l.note
    ];
    expect(notes, [DayNote.quiet, DayNote.quiet, DayNote.notRun]);
  });

  test('paused days are not missed, also a held-back message', () {
    final s = _utrecht()..quietUntil = d(-1);
    expect(missedMorningDays(records, now, quietOn: s.quietOn), 0);
    // A planned message Android still holds on a paused day.
    final held = {
      d(-1): (why: MorningWhy.planned, at: DateTime(2026, 11, 7, 7, 30)),
    };
    expect(
        missedMorningDays(held, now, pendingDay: d(-1), quietOn: s.quietOn),
        0);
    expect(missedMorningDays(held, now, pendingDay: d(-1)), 1);
  });

  test('"Melding komt niet?" does not blame the battery for away days', () {
    // The battery text alone (kForceStopHint, on since 5 December 2026,
    // adds the forced stop; its own test covers that).
    forceStopHintEnabled = false;
    addTearDown(() => forceStopHintEnabled = kForceStopHint);
    // The phone's own zone, so "another time zone" never comes first.
    usePlaceZone(null);
    final today = placeNow();
    String t(int i) => isoDay(DateTime(today.year, today.month, today.day + i));
    final days = <String, MorningRecord>{
      t(-4): (why: MorningWhy.planned, at: null),
    };
    final nowUtc = clock.now().toUtc();
    // Without an away period: days without a run point at the battery.
    expect(notificationProblem(_diag(_utrecht(), days), nowUtc: nowUtc)!.text,
        S.checkBatterij(false));
    // Away from three days ago up to yesterday: nothing is wrong.
    final away = _utrecht()
      ..awayFrom = t(-3)
      ..awayUntil = t(-1);
    expect(notificationProblem(_diag(away, days), nowUtc: nowUtc), isNull);
  });

  test('with kForceStopHint, the battery check also names a forced stop',
      () {
    usePlaceZone(null);
    final today = placeNow();
    final days = <String, MorningRecord>{
      isoDay(DateTime(today.year, today.month, today.day - 4)):
          (why: MorningWhy.planned, at: null),
    };
    final nowUtc = clock.now().toUtc();
    addTearDown(() => forceStopHintEnabled = kForceStopHint);
    forceStopHintEnabled = true;
    expect(notificationProblem(_diag(_utrecht(), days), nowUtc: nowUtc)!.text,
        S.checkBatterijOfStop);
    forceStopHintEnabled = false;
    expect(notificationProblem(_diag(_utrecht(), days), nowUtc: nowUtc)!.text,
        S.checkBatterij(false));
  });
}
