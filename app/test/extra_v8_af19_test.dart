// AF19 (ronde 8): a fresh live charge of a linked home battery is the
// start level (BatteryStart.level) of the estimate on Today. Fresh: the
// same bound as the advice to charge from the grid (LiveReading.freshAt,
// kLiveFreshFor). Without a fresh value: as before (the level the user
// gave, else yesterday's estimate or empty).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/why_text.dart';

List<WeatherStep> _steps(DateTime day) => [
      for (var h = 0; h < 24; h++)
        WeatherStep(
            startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 2),
    ];

void main() {
  final today = DateTime(2026, 6, 10);
  late DateTime now;
  setUp(() {
    useLanguage(AppLanguage.nl);
    now = placeToUtc(DateTime(2026, 6, 10, 12));
  });
  tearDown(() => liveHomeBatteryReading = () => null);

  Settings home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    ..battery = BatteryKind.home
    ..homeBatteryKwh = 10
    ..homeBatteryLevelPct = 20
    ..homeBatteryLevelAtUtc = now.subtract(const Duration(hours: 1));

  test('liveBatteryLevel: fresh with a charge only', () {
    const b = Battery(capacityKwh: 10, usablePct: 90);
    final fresh = LiveReading(at: now, source: 'evcc', batterySocPct: 63.4);
    expect(liveBatteryLevel(b, fresh, now),
        (kwh: b.usableAt(63), atUtc: now));
    // Older than kLiveFreshFor: not fresh, as for the grid-charge advice.
    final old = LiveReading(
        at: now.subtract(kLiveFreshFor + const Duration(seconds: 1)),
        source: 'evcc',
        batterySocPct: 63);
    expect(old.freshAt(now), isFalse);
    expect(liveBatteryLevel(b, old, now), isNull);
    expect(liveBatteryLevel(b, LiveReading(at: now, source: 'x', gridW: 300),
        now), isNull);
    expect(liveBatteryLevel(b, null, now), isNull);
  });

  test('planDays: a fresh live charge is today\'s start level', () {
    withClock(Clock.fixed(now), () {
      final s = home();
      final b = s.homeBatterySpec!;
      liveHomeBatteryReading =
          () => LiveReading(at: now, source: 'evcc', batterySocPct: 70);
      final d = planDays(s, {today: _steps(today)}, today).first.plan.battery!;
      expect(d.startFrom, BatteryStart.level);
      expect(d.levelToday!.kwh, b.usableAt(70));
      expect(d.levelToday!.atUtc, now);
      expect(d.levelMeasured, isTrue);
      // The why sheet says it was measured, not given.
      final lines = [for (final l in batteryWhy(d).lines) l.text];
      expect(
          lines,
          contains(S.accuWhyGemetenOm(clockAt(now),
              S.decimalShort(b.usableAt(70).clamp(0, b.usableKwh)))));
      expect(lines.any((l) => l.startsWith('Om ${clockAt(now)} gaf je de')),
          isFalse);
    });
  });

  test('no fresh live charge: the level the user gave, as before', () {
    withClock(Clock.fixed(now), () {
      final s = home();
      final b = s.homeBatterySpec!;
      for (final r in [
        null,
        LiveReading(
            at: now.subtract(const Duration(minutes: 5)),
            source: 'evcc',
            batterySocPct: 70),
        LiveReading(at: now, source: 'evcc', gridW: 200),
      ]) {
        liveHomeBatteryReading = () => r;
        final d =
            planDays(s, {today: _steps(today)}, today).first.plan.battery!;
        expect(d.levelToday!.kwh, b.usableAt(20), reason: '$r');
        expect(d.levelMeasured, isFalse);
      }
    });
  });

  test('planDaysInBackground takes the live charge along and keeps the hook',
      () async {
    final s = home();
    final b = s.homeBatterySpec!;
    final live = LiveReading(at: now, source: 'evcc', batterySocPct: 70);
    LiveReading? hook() => live;
    liveHomeBatteryReading = hook;
    final days = await withClock(Clock.fixed(now),
        () => planDaysInBackground(s, {today: _steps(today)}, today));
    expect(days.first.plan.battery!.levelToday!.kwh, b.usableAt(70));
    expect(identical(liveHomeBatteryReading, hook), isTrue);
  });
}
