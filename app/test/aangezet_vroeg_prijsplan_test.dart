// Finding P053-0 (honderd perspectieven, 2026-11): on the price plan, an
// appliance without a timer marked "Aangezet" well before its cheap start
// was switched on now, in a dear hour perhaps. The log keeps the tap's
// time and its money, as the sunny card does since R8 #2.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/aangezet_vroeg_prijsplan_test.dart

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';

/// Cheap from 21:00 to 07:00: a hand start at 21:00 is still awake.
const _evening = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(21 * 60, 7 * 60)],
    prices: {Band.peak: 0.30, Band.offPeak: 0.20},
    currency: 'EUR');

DateTime _at(int h, int m) => placeToUtc(DateTime(2026, 11, 18, h, m));

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('the rule: early without a timer is now, else the planned start', () {
    final plan = _at(23, 0);
    expect(shiftTapStartUtc(TimerKind.none, plan, _at(18, 0)), _at(18, 0));
    // Within 15 minutes of the start: the start.
    expect(shiftTapStartUtc(TimerKind.none, plan, _at(22, 50)), plan);
    // With a timer the planned start stays (the timer was set).
    expect(shiftTapStartUtc(TimerKind.startIn, plan, _at(18, 0)), plan);
  });

  test('a dishwasher without a timer, cheap from 21:00, marked at 18:00 '
      'from the message, logs 18:00 and no money', () async {
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        applianceIds: {'vaatwasser'})
      ..contract = _evening
      ..hasPanels = false
      ..dishwasherTimerKind = TimerKind.none;
    await withClock(Clock.fixed(_at(18, 0)), () async {
      await Access.startTrialIfNeeded();
      // The plan's cheap start saves money; 18:00 is a dear hour.
      expect(s.runSavingOf('vaatwasser', _at(21, 0)), greaterThan(0));
      expect(s.runSavingOf('vaatwasser', _at(18, 0)), 0);
      final out = await logRunFromMessage(s, '2026-11-18', 'vaatwasser');
      expect(out, ActionOutcome.logged);
      final e = (await ShiftLog.load()).entries.single;
      expect(e.startUtc, _at(18, 0));
      expect(e.money, 0);
      expect(e.startMin, 18 * 60);
    });
  });
}
