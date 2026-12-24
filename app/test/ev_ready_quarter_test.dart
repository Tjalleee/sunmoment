import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';

// Review batch 58: the car's ready time on the quarter ([kEvReadyQuarter]).
void main() {
  tearDown(() => evReadyQuarterEnabled = kEvReadyQuarter);

  test('evReadyBy keeps the minute', () {
    final now = DateTime.utc(2026, 12, 4, 20);
    // The ready time is on the place's clock, not in UTC: CI runs this
    // file in Europe/Amsterdam too.
    final at = placeTime(evReadyBy(now, 7, minute: 30));
    expect(at.hour * 60 + at.minute, 7 * 60 + 30);
    expect(placeTime(evReadyBy(now, 7)).minute, 0);
  });

  test('the minute round-trips and is only used with the switch on', () {
    final base =
        Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();
    expect(base.containsKey('evReadyMinute'), isFalse);
    final s = Settings.fromJson({...base, 'evReadyMinute': 45});
    expect(s.evReadyMinute, 45);
    expect(s.toJson()['evReadyMinute'], 45);
    expect(Settings.fromJson({...base, 'evReadyMinute': 20}).evReadyMinute,
        0);
    evReadyQuarterEnabled = false;
    expect(s.evReadyMinuteUsed, 0);
    evReadyQuarterEnabled = true;
    expect(s.evReadyMinuteUsed, 45);
  });

  testWidgets('the menu offers quarters only with the switch on',
      (tester) async {
    int? hour, minute;
    Future<void> pump() => tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: EvChargeFields(
                readyHour: 7,
                kwh: null,
                onReadyHour: (h) => hour = h,
                onReadyMinute: (m) => minute = m,
                onKwh: (_) {}))));
    evReadyQuarterEnabled = false;
    await pump();
    var menu = tester.widget<DropdownMenu<int>>(
        find.byKey(const ValueKey('auto_klaar')));
    expect(menu.dropdownMenuEntries.length, 24);
    evReadyQuarterEnabled = true;
    await pump();
    menu = tester.widget<DropdownMenu<int>>(
        find.byKey(const ValueKey('auto_klaar')));
    expect(menu.dropdownMenuEntries.length, 96);
    menu.onSelected!(7 * 60 + 30);
    expect(hour, 7);
    expect(minute, 30);
  });

  // Review-N1942 (review repo, 18 Dec 2026).
  test('evReadyBy over the spring clock change: 07:00 on the place clock', () {
    usePlaceZone('Europe/Amsterdam');
    addTearDown(() => usePlaceZone(null));
    // Sat 27 Mar 2027 22:00 CET (21:00 UTC); the night to summer time.
    final by = evReadyBy(DateTime.utc(2027, 3, 27, 21), 7);
    expect(by, DateTime.utc(2027, 3, 28, 5)); // 07:00 CEST
    expect(placeTime(by).hour, 7);
    // Autumn: Sat 30 Oct 2027 22:00 CEST (20:00 UTC) → 07:00 CET = 06:00 UTC.
    expect(evReadyBy(DateTime.utc(2027, 10, 30, 20), 7),
        DateTime.utc(2027, 10, 31, 6));
  });
}
