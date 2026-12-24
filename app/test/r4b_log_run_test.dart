// Review 6, §21.6 (R4-B): one `logRun` for "Aangezet" on the card, under
// the app icon, in a message and on the widget (data/run_log.dart). Every
// source must leave the same behind: the run in the log with its start
// and what it saves, the lifetime count, and the run off the widget.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r4b_log_run_test.dart
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/price_notices.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/data/run_log.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

import 'acties_2710_test.dart' as acties;

/// What a source leaves behind, as one comparable value.
Future<Map<String, Object?>> _left(String id) async {
  final sun = await SunLog.load();
  final shift = await ShiftLog.load();
  final p = await SharedPreferences.getInstance();
  await p.reload();
  final e = shift.has('2027-10-27', id)
      ? shift.entries.firstWhere((e) => e.id == id)
      : null;
  return {
    'sun': sun.isLogged(acties.today, id),
    'start': sun.shownStart(acties.today, id),
    'saved': sun.saved['2027-10-27|$id'],
    'battery': sun.battery['2027-10-27|$id'],
    'runs': sun.lifetimeRuns,
    'kwh': sun.lifetimeKwh,
    'tapAt': sun.tapOf(acties.today, id)?.utc,
    'shift': e == null ? null : [e.kwh, e.money, e.currency, e.startUtc],
    'widget': p.getStringList('zn_done'),
    'widgetFlat': p.getString('zn_done_flat'),
  };
}

/// Storage in which one key cannot be written (§21.8).
base class _OneKeyFails extends InMemorySharedPreferencesAsync {
  final String failing;
  _OneKeyFails(this.failing) : super.empty();

  @override
  Future<bool> setBool(
      String key, bool value, SharedPreferencesOptions options) {
    if (key == failing) throw StateError('disk 12345 full at /data/user');
    return super.setBool(key, value, options);
  }
}

void main() {
  tearDown(() => usePlaceZone(null));

  // Review 6, §21.8 (R4-B): a `catch` around a storage write is no longer
  // silent: the place and the kind of error go to the error log and its
  // counts; never the message.
  test('a failed write says where, with the type only', () async {
    await acties.setUpPhone();
    SharedPreferencesAsyncPlatform.instance =
        _OneKeyFails(hourlyNoPricesSeenKey);
    // Still never throws.
    await closeHourlyNoPrices();
    await closeHourlyNoPrices();
    final counts = await errorCounts();
    expect(counts.keys, ['keep.seen']);
    expect(counts['keep.seen']!.n, 2);
    final log = await recentErrors();
    expect(log, hasLength(2));
    for (final line in log) {
      expect(line, endsWith(' keep.seen StateError'));
      expect(line, isNot(contains('disk')));
      expect(line, isNot(contains('12345')));
    }
  });

  // One moment for every source (taken once: the town's zone, which a
  // first run may load, must not move it).
  final start = acties.at(11, 30);
  final eight = acties.at(8, 0);
  double kwhOf(String id) => 0.9;

  test('a run on the sun: every source leaves the same behind', () async {
    final left = <RunSource, Map<String, Object?>>{};
    for (final source in RunSource.values) {
      await withClock(Clock.fixed(eight), () async {
        await acties.setUpPhone();
        final done = await logRun(acties.today, 'wasmachine', source,
            shownStartUtc: start,
            kwhOf: kwhOf,
            savedKwh: 0.6,
            batteryKwh: 0.2);
        expect(done.total, 1, reason: '$source');
        expect(done.shiftLog, isNull);
        expect(done.milestone, isFalse);
        // The widget is not waited for in the app.
        // Group J (96): the widget marks go one at a time; a moment for them.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        left[source] = await _left('wasmachine');
        // Only how it was tapped differs.
        expect((await SunLog.load()).tapOf(acties.today, 'wasmachine')?.via,
            source.background ? TapVia.melding : TapVia.app);
      });
    }
    final card = left[RunSource.card]!;
    expect(card['sun'], isTrue);
    expect(card['start'], start);
    expect(card['saved'], 0.6);
    expect(card['battery'], 0.2);
    expect(card['runs'], 1);
    expect(card['kwh'], 0.9);
    expect(card['shift'], isNull);
    expect(card['widget'], ['2027-10-27|wasmachine']);
    expect(card['widgetFlat'], '2027-10-27|wasmachine');
    for (final source in RunSource.values) {
      expect(left[source], card, reason: '$source');
    }
  });

  test('a run in the cheap hours: every source leaves the same behind',
      () async {
    final left = <RunSource, Map<String, Object?>>{};
    for (final source in RunSource.values) {
      await withClock(Clock.fixed(eight), () async {
        await acties.setUpPhone();
        final done = await logRun(acties.today, 'vaatwasser', source,
            shift: ShiftEntry('2027-10-27', 'vaatwasser', 1.1,
                money: 0.12, currency: 'EUR', startUtc: start));
        expect(done.total, 0);
        expect(done.shiftLog!.has('2027-10-27', 'vaatwasser'), isTrue);
        // Group J (96): the widget marks go one at a time; a moment for them.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        left[source] = await _left('vaatwasser');
      });
    }
    final card = left[RunSource.card]!;
    expect(card['sun'], isFalse);
    expect(card['runs'], isNull);
    expect(card['shift'], [1.1, 0.12, 'EUR', start]);
    expect(card['widget'], ['2027-10-27|vaatwasser']);
    for (final source in RunSource.values) {
      expect(left[source], card, reason: '$source');
    }
  });

  test('"Ongedaan maken": every source takes all of it back', () async {
    for (final source in RunSource.values) {
      for (final shift in [false, true]) {
        await withClock(Clock.fixed(eight), () async {
          await acties.setUpPhone();
          await logRun(acties.today, 'wasmachine', source,
              shownStartUtc: start,
              kwhOf: kwhOf,
              savedKwh: 0.6,
              shift: shift
                  ? ShiftEntry('2027-10-27', 'wasmachine', 0.9,
                      startUtc: start)
                  : null);
          // Group J (96): the widget marks go one at a time; a moment for them.
        await Future<void>.delayed(const Duration(milliseconds: 20));
          final undone = await unlogRun(acties.today, 'wasmachine', source,
              kwhOf: kwhOf, shift: shift);
          // Group J (96): the widget marks go one at a time; a moment for them.
        await Future<void>.delayed(const Duration(milliseconds: 20));
          expect(undone.total, 0);
          final l = await _left('wasmachine');
          expect(l['sun'], isFalse, reason: '$source $shift');
          expect(l['shift'], isNull);
          expect(l['saved'], isNull);
          expect(l['widget'], isEmpty);
          if (!shift) {
            expect(l['runs'], 0);
            expect(l['kwh'], 0.0);
          }
        });
      }
    }
  });

  test('the fifth and the twenty-fifth run are the happy moments', () {
    expect(const LogResult(total: 5).milestone, isTrue);
    expect(const LogResult(total: 10).milestone, isTrue);
    expect(const LogResult(total: 7).milestone, isFalse);
    expect(const LogResult().milestone, isFalse);
  });

  // Step 2: loading, refreshing and the tab without a screen.
  test('TodayController loads and picks the tab without widgets', () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await s.save();
      await Access.startTrialIfNeeded();
      final c = TodayController(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 10, 26),
              cloudFactorPerDay: List.filled(5, 1.0)));
      var changes = 0;
      c.addListener(() => changes++);
      c.start();
      // The first load does not ask for a new build: the screen waits
      // for [TodayController.future].
      expect(changes, 0);
      final loaded = await c.future;
      expect(loaded.days, hasLength(2));
      expect(loaded.days.first.day, acties.today);
      expect(loaded.forecast.typical, isFalse);
      expect(c.tab, 0);
      expect(c.tabFor(loaded, utcNow()), 0);

      // A tap on "Morgen": told once, and the choice holds for this data.
      c.chooseTab(1);
      expect(changes, 1);
      expect(c.tab, 1);
      expect(c.tabFor(loaded, utcNow()), 1);

      // A new plan from the forecast already here keeps the tab when
      // asked to, and is not the same object.
      c.recompute(keepTab: true);
      expect(changes, 2);
      final again = await c.future;
      expect(identical(again, loaded), isFalse);
      expect(again.keepTab, isTrue);
      final view = c.viewOf(again, heroAct: (_, _, {help = false}) => null);
      expect(view.day.day, again.days[1].day);
      expect(view.unlocked, isTrue);
      expect(c.forecastAt, again.forecast.fetchedUtc);

      c.refresh();
      expect(changes, 3);
      await c.future;

      // After the screen is gone nothing is told any more (a forecast
      // that comes late must not throw).
      c.dispose();
      c.recompute();
      expect(changes, 3);
    });
  });
}
