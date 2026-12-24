// AE8 (ronde 8): "Op het moment zelf" hides the morning time in
// Settings. On a price day without a cheap stretch ("Plan voor vandaag":
// the first run is only the least dear moment left) nothing comes at
// that hidden time. With a cheap stretch, or another moment, the price
// message is as it was.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _home(NotifyWhen when) => Settings(
      language: AppLanguage.nl,
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.09,
      lon: 5.12,
      dynamicContract: true,
    )
      ..notifyWhen = when
      ..notifyHour = 7
      ..notifyMinute = 0;

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  PricePlan price(Settings s, {required bool cheap}) {
    final id = s.toAppliances().first.id;
    final start = placeToUtc(DateTime(2027, 1, 16, 13));
    final end = placeToUtc(DateTime(2027, 1, 16, 15));
    return PricePlan(
        runs: [CheapRun([id], start, end)],
        cheapWindow: cheap ? (fromUtc: start, toUtc: end) : null);
  }

  final at = DateTime.utc(2027, 1, 16, 6);

  test('"Op het moment zelf" without a cheap stretch: no message', () {
    final s = _home(NotifyWhen.moment);
    expect(s.notifyWhen, NotifyWhen.moment);
    final p = price(s, cheap: false);
    final plan = pricePlanAsDay(p, s);
    // What it would have been: "Plan voor vandaag" at the hidden time.
    final morning = _home(NotifyWhen.morning);
    expect(priceMorningMessageFor(morning, p, plan, at)!.title,
        S.planVoor(isToday: true));
    expect(priceMorningMessageFor(s, p, plan, at), isNull);
  });

  test('with a cheap stretch the price message stays', () {
    final s = _home(NotifyWhen.moment);
    final p = price(s, cheap: true);
    final msg = priceMorningMessageFor(s, p, pricePlanAsDay(p, s), at);
    expect(msg, isNotNull);
    expect(msg!.title, isNot(S.planVoor(isToday: true)));
  });

  test('other moments keep "Plan voor vandaag"', () {
    for (final w in [NotifyWhen.morning, NotifyWhen.both]) {
      final s = _home(w);
      final p = price(s, cheap: false);
      expect(priceMorningMessageFor(s, p, pricePlanAsDay(p, s), at)?.title,
          S.planVoor(isToday: true),
          reason: '$w');
    }
  });
}
