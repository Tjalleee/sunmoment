// UURPRIJS THUIS (27 December 2026): Today with the prices of a box at home:
// asked when it opens, and a new plan by itself when the box is slow.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/home_prices.dart';
import 'package:sunmoment/data/own_price.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/home_price_page.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

import 'acties_2710_test.dart' as acties;

void main() {
  final eight = acties.at(8, 0);
  setUp(() {
    resetForecastFetch();
    deviceLinkOn = true;
    debugHomePricesReset();
  });
  tearDown(debugHomePricesReset);

  Future<Settings> home() async {
    final s = acties.settings()
      ..devices = DevicesConfig.empty.withDevice(DeviceConfig(
          protocol: DeviceProtocol.evcc,
          host: '192.168.1.20',
          label: 'evcc',
          addedAt: '2027-10-01'))
      ..homePriceFrom = 'evcc'
      ..dynamicContract = true;
    await s.save();
    await Access.startTrialIfNeeded();
    return s;
  }

  HomePricePage page(int days) {
    final n = placeTime(eight);
    return HomePricePage(currency: 'EUR', perKwh: {
      for (var d = 0; d < days; d++)
        for (var t = ownPriceDay(n.year, n.month, n.day + d).$1;
            t < ownPriceDay(n.year, n.month, n.day + d).$2;
            t += 900)
          t: 0.2 + (t ~/ 3600 % 24) / 100,
    });
  }

  WeatherSource sky() => FakeWeatherSource(
      firstDayUtc: DateTime.utc(eight.year, eight.month, eight.day),
      cloudFactorPerDay: List.filled(3, 1.0));

  test('the first load waits for the box and plans with its prices', () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      final s = await home();
      var asked = 0;
      debugHomePriceRead = (_) async {
        asked++;
        return page(1);
      };
      final c = TodayController(settings: s, weather: sky())..start();
      final loaded = await c.future;
      expect(asked, 1);
      expect(loaded.prices[0], hasLength(24));
      expect(loaded.prices[1], isEmpty);
      c.dispose();
    });
  });

  test('today kept and a slow box: shown at once, a new plan when it answers',
      () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      final s = await home();
      await homePriceKeep(OwnPriceSource.evcc,
          (answer: HomePriceAnswer.unreachable, page: page(1)));
      // Long enough ago to ask again.
      await withClock(Clock.fixed(eight.subtract(const Duration(hours: 2))),
          () async {
        await homePriceKeep(OwnPriceSource.evcc,
            (answer: HomePriceAnswer.unreachable, page: null));
      });
      debugHomePriceRead = (_) async {
        await Future<void>.delayed(kHomePricesWait * 3);
        return page(2);
      };
      final c = TodayController(settings: s, weather: sky());
      c.start();
      final first = await c.future;
      expect(first.prices[0], hasLength(24));
      expect(first.prices[1], isEmpty);
      var last = first;
      for (var i = 0; i < 60 && last.prices[1].isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        last = await c.future;
      }
      expect(last.prices[1], hasLength(24));
      c.dispose();
    });
  });
}
