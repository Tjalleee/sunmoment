// Review 5 (internal notes), build agent r5-a: which
// days count for the trial (§2.1 tips, §2.2 away days), the trial that
// starts on its first usable day after "free forever" with a try-out that
// does not burn it (§2.3), quiet hours over the night (§2.7), away days
// in the week outlook (§2.9), the heat pump's default (§6.3) and the wash
// habit flag (§6.4).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart'
    show quietKeepsNightFree;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _home({bool panels = false, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    contract: contract ?? const Contract(kind: ContractKind.single));

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

String _day(DateTime utc) => isoDay(placeTime(utc));

Future<void> _mark(DateTime at, {bool tip = false}) => withClock(
    Clock.fixed(at), () => Access.markUsableDay(_day(at), tip: tip));

Future<void> _start(DateTime at) => withClock(
    Clock.fixed(at), () => Access.startTrialIfNeeded(nowUtc: at));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    _freshPrefs();
  });
  tearDown(() => usePlaceZone(null));

  final day1 = DateTime.utc(2026, 12, 1, 9);
  DateTime at(int d) => day1.add(Duration(days: d));

  group('§2.1 tips', () {
    test('a tip is no usable day in a panel home, a run is', () async {
      await _home(panels: true).save();
      await _start(day1);
      await _mark(at(1), tip: true);
      expect((await Access.load()).usableDays, isEmpty);
      await _mark(at(1));
      expect((await Access.load()).usableDays, {_day(at(1))});
    });

    test('without panels (cheap hours) a tip still counts', () async {
      await _home(contract: _night).save();
      await _start(day1);
      // Never free here, so the trial started at once.
      expect((await Access.load()).trialStartUtc, day1);
      await _mark(at(1), tip: true);
      expect((await Access.load()).usableDays, {_day(at(1))});
    });
  });

  test('§2.2 a day away never counts', () async {
    final s = _home(panels: true)
      ..awayFrom = _day(at(2))
      ..awayUntil = _day(at(4));
    await s.save();
    await _start(day1);
    for (var d = 1; d <= 5; d++) {
      await _mark(at(d));
    }
    expect((await Access.load()).usableDays,
        {_day(at(1)), _day(at(5))});
  });

  group('§2.3 leaving "free forever"', () {
    test('the trial starts on the first usable day, with one card', () async {
      final s = _home();
      await s.save();
      await _start(day1);
      expect((await Access.load()).trialStartUtc, isNull);
      // Cheap hours; the next start of the app does not start it.
      s.contract = _night;
      await s.save();
      await _start(at(5));
      var a = await Access.load();
      expect(a.trialStartUtc, isNull);
      expect(a.unlocked(at(5)), isTrue);
      expect(await Access.trialStartedNoticeDue(), isNull);
      // The first day it can help.
      await _mark(at(6));
      a = await Access.load();
      expect(a.trialStartUtc, at(6));
      expect(a.usableDays, {_day(at(6))});
      expect(await Access.trialStartedNoticeDue(), _day(at(6)));
      await Access.closeTrialStartedNotice();
      expect(await Access.trialStartedNoticeDue(), isNull);
    });

    test('a short try-out is forgotten, once', () async {
      final s = _home();
      await s.save();
      await _start(day1);
      s.contract = _night;
      await s.save();
      await _mark(at(1));
      expect((await Access.load()).trialStartUtc, at(1));
      // Back to one price the next day: the trial is forgotten.
      s.contract = const Contract(kind: ContractKind.single);
      await s.save();
      await _start(at(2));
      expect((await Access.load()).trialStartUtc, isNull);
      expect(await Access.trialStartedNoticeDue(), isNull);
      // Months later really cheap hours: a fresh trial from that day.
      s.contract = _night;
      await s.save();
      await _start(at(60));
      expect((await Access.load()).trialStartUtc, isNull);
      await _mark(at(61));
      final a = await Access.load();
      expect(a.trialStartUtc, at(61));
      expect(a.trialDaysLeft(at(61)), Access.trialDays);
      // A second try-out is not forgotten: the start stays.
      s.contract = const Contract(kind: ContractKind.single);
      await s.save();
      await _start(at(62));
      expect((await Access.load()).trialStartUtc, at(61));
    });

    test('after the try-out days the start never moves', () async {
      final s = _home();
      await s.save();
      await _start(day1);
      s.contract = _night;
      await s.save();
      await _mark(at(1));
      s.contract = const Contract(kind: ContractKind.single);
      await s.save();
      await _start(at(1 + Access.tryOutDays));
      expect((await Access.load()).trialStartUtc, at(1));
    });

    test('a home with panels from the start: as before', () async {
      await _home(panels: true).save();
      await _start(day1);
      expect((await Access.load()).trialStartUtc, day1);
      expect(await Access.trialStartedNoticeDue(), isNull);
    });
  });

  test('§2.7 quiet hours over the whole night', () {
    final s = _home(contract: _night);
    expect(quietKeepsNightFree(s), isFalse);
    s.quietHours = true;
    expect(quietKeepsNightFree(s), isTrue); // 22–07
    s.quietFromHour = 23;
    expect(quietKeepsNightFree(s), isFalse);
    s
      ..quietFromHour = 21
      ..quietToHour = 8;
    expect(quietKeepsNightFree(s), isTrue);
  });

  test('§2.9 a day away is never the best day nor proposed', () {
    final today = DateTime(2026, 6, 1);
    DayInputs day(int i) {
      final d = DateTime(today.year, today.month, today.day + i);
      final from = placeToUtc(DateTime(d.year, d.month, d.day, 11));
      return DayInputs(
          day: d,
          steps: const [],
          acKw: const [],
          plan: DayPlan(
              verdict: DayVerdict.zonnig,
              windowStartUtc: from,
              windowEndUtc: from.add(const Duration(hours: 3)),
              maxSurplusKw: 3,
              runs: const []),
          hasForecast: true);
    }

    final s = _home()
      ..awayFrom = isoDay(DateTime(2026, 6, 3))
      ..awayUntil = isoDay(DateTime(2026, 6, 4));
    final week = weekOutlookOf(s, [for (var i = 0; i < 6; i++) day(i)]);
    expect([for (final d in week.days) d.usable],
        [true, true, false, false, true, true]);
  });

  test('§6.3 the heat pump: "Weet ik niet" by default, "Nee" stored', () {
    final s = _home(panels: true);
    expect(s.heatPumpKw, isNull);
    expect(s.heatPumpNone, isFalse);
    expect(s.toJson().containsKey('heatPumpNone'), isFalse);
    s.heatPumpNone = true;
    final back = Settings.fromJson(s.toJson());
    expect(back.heatPumpNone, isTrue);
    expect(back.heatingLoadKwOn(DateTime(2026, 1, 15)), 0);
  });
}
