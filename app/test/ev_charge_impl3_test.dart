import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show carSettingsPath;
import 'package:sunmoment/ui/today/flex_card.dart'
    show evPlugInTooSmall, evRestLineText;

// The car's charging advice: losses in the slow current, the voltage of
// the advised current, the ready time within the hour, a gap in the
// prices, Arabic digits, and the texts.

/// Hourly slots from [from] (place clock) for [hours] hours: cheap (10)
/// in the hours [cheap] gives true for, else 100. [skip]: an hour left out.
List<PriceHour> _slots(DateTime from, int hours,
    {required bool Function(int h) cheap, int? skip}) {
  final start = placeToUtc(from);
  return [
    for (var i = 0; i < hours; i++)
      if (i != skip)
        PriceHour(
            startUtc: start.add(Duration(hours: i)),
            endUtc: start.add(Duration(hours: i + 1)),
            mean: cheap((from.hour + i) % 24) ? 10 : 100,
            rank: cheap((from.hour + i) % 24)
                ? PriceRank.cheap
                : PriceRank.normal),
  ];
}

bool _night(int h) => h >= 22 || h < 6;

void main() {
  tearDown(() {
    gridVoltsByCountryEnabled = kGridVoltsByCountry;
    useLanguage(AppLanguage.nl);
  });

  test('the slow current fills the car, losses included (40 kWh, 8 h)', () {
    final now = DateTime(2026, 12, 10, 20);
    final r = evSlowCharge(
        slots: _slots(now, 14, cheap: _night),
        nowUtc: placeToUtc(now),
        readyByUtc: evReadyBy(placeToUtc(now), 7),
        kwh: 40,
        phases: 3,
        maxAmps: 16)!;
    final hours = r.window.toUtc.difference(r.window.fromUtc);
    expect(hours, const Duration(hours: 8));
    expect(evKwhIn(hours, evChargeKw(3, r.amps)), greaterThanOrEqualTo(40));
  });

  test('US, 1 phase: the current is counted at its own voltage', () {
    gridVoltsByCountryEnabled = true;
    final now = DateTime(2026, 12, 10, 20);
    final r = evSlowCharge(
        slots: _slots(now, 14, cheap: _night),
        nowUtc: placeToUtc(now),
        readyByUtc: evReadyBy(placeToUtc(now), 7),
        kwh: 10,
        phases: 1,
        maxAmps: 32,
        cc: 'US')!;
    final hours = r.window.toUtc.difference(r.window.fromUtc);
    expect(evKwhIn(hours, evChargeKw(1, r.amps, cc: 'US')),
        greaterThanOrEqualTo(10));
    // Counted at 240 V it would be 7 A; at 120 V that is too little.
    expect(r.amps, greaterThan(7));
  });

  test('ready time within the hour stays today and is too short', () {
    final now = placeToUtc(DateTime(2026, 12, 10, 6, 20));
    final by = evReadyBy(now, 7);
    expect(by, placeToUtc(DateTime(2026, 12, 10, 7)));
    final a = evCheapAdvice(
        slots: _slots(DateTime(2026, 12, 10, 5), 6, cheap: (h) => h == 8),
        nowUtc: now,
        readyByUtc: by,
        need: const Duration(hours: 3))!;
    expect(a.tooShort, isTrue);
    final late = placeToUtc(DateTime(2026, 12, 10, 6, 50));
    expect(evReadyBy(late, 7), placeToUtc(DateTime(2026, 12, 11, 7)));
  });

  test('a gap in the prices: no window across it', () {
    final from = DateTime(2026, 12, 10, 20);
    final now = placeToUtc(from);
    final slots = _slots(from, 14, cheap: (h) => h >= 1 && h < 4, skip: 6);
    final by = evReadyBy(now, 7);
    expect(
        evCheapAdvice(
            slots: slots,
            nowUtc: now,
            readyByUtc: by,
            need: const Duration(hours: 2)),
        isNull);
    expect(evNoAdviceReason(slots: slots, nowUtc: now, readyByUtc: by),
        EvNoAdvice.gap);
  });

  test('the kWh field reads Arabic digits', () {
    expect(evKwhFromText('٤٠'), 40);
  });

  test('autoAdvies: no plain space between a number and A or kWh', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = S.autoAdvies('22:00', '06:00', 8, '12');
      expect(RegExp(r'\d[\u2069]? (A|kWh)').hasMatch(t), isFalse,
          reason: '$l: $t');
    }
  });

  test('too short on the sun card: also how much fits', () {
    final from = DateTime(2026, 12, 10, 5);
    final line = evRestLineText(40,
        slots: _slots(from, 6, cheap: (h) => h == 8),
        nowUtc: placeToUtc(DateTime(2026, 12, 10, 6, 20)),
        readyHour: 7,
        chargeKw: 11);
    expect(line, contains(S.autoTeKortPast('6', carSettingsPath())));
  });

  test('too short: what fits is rounded down, never up to what is needed',
      () {
    final from = DateTime(2026, 12, 10, 5);
    final slots = _slots(from, 6, cheap: (h) => h == 8);
    final now = placeToUtc(DateTime(2026, 12, 10, 6, 20));
    // 40 minutes at 29.4 kW: 19.6 kWh before losses; whatever the
    // losses, the line shows the whole number below.
    final line = evRestLineText(20,
        slots: slots, nowUtc: now, readyHour: 7, chargeKw: 29.4);
    final fits = evKwhIn(const Duration(minutes: 40), 29.4);
    expect(line, contains(S.autoTeKortPast('${fits.floor()}', carSettingsPath())));
  });

  test('a balcony set of 800 W is too small for the car', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..evPhases = 1
      ..plugInSolar = true
      ..plugInWatts = 800;
    expect(evPlugInTooSmall(s), isTrue);
    s.plugInSolar = false;
    expect(evPlugInTooSmall(s), isFalse);
  });

  testWidgets('own kWh chip has a spoken label', (tester) async {
    evKwhFreeInputEnabled = true;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: EvChargeFields(
                readyHour: 7,
                kwh: 37,
                onReadyHour: (_) {},
                onKwh: (_) {}))));
    expect(find.bySemanticsLabel(RegExp(S.kwhSpoken(37))), findsOneWidget);
    handle.dispose();
    evKwhFreeInputEnabled = kEvKwhFreeInput;
  });

  // Review-N1939 (review repo, 18 Dec 2026).
  test('a doubled price hour: no window, said as a gap, nothing counted twice',
      () {
    final from = DateTime(2026, 12, 10, 20);
    final now = placeToUtc(from);
    final base = _slots(from, 14, cheap: (h) => h >= 1 && h < 4);
    final slots = [...base, base[6]]; // the same hour twice
    final by = evReadyBy(now, 7);
    expect(
        evCheapAdvice(
            slots: slots,
            nowUtc: now,
            readyByUtc: by,
            need: const Duration(hours: 2)),
        isNull);
    expect(evNoAdviceReason(slots: slots, nowUtc: now, readyByUtc: by),
        EvNoAdvice.gap);
  });
}
