// Panels, but the plan is on the price: a plan without a usable forecast,
// and nothing about the roof's own sun written from the normal day that
// stands in.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, sunny;

Settings _home({bool dynamicPrices = false}) => Settings(
    country: Country.de, placeName: 'Köln', lat: 50.94, lon: 6.96)
  ..contract = const Contract(
      kind: ContractKind.timeOfUse, blocks: [HourBlock(12 * 60, 16 * 60)])
  ..dynamicContract = dynamicPrices
  ..ownTariff = const OwnTariff(price: 0.10, export: 0.40, currency: 'EUR')
  ..morningNotification = true
  ..notifyHour = 7
  ..notifyMinute = 30;

void main() {
  late String? oldUrl;
  late http.Client Function() oldClient;
  setUp(() {
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
  });
  tearDown(() {
    priceFilesUrl = oldUrl ?? '';
    priceHttpClient = oldClient;
  });

  final offline = {
    for (var d = 9; d <= 20; d++) '2028-05-${d.toString().padLeft(2, '0')}',
  };

  test('five days offline, fixed cheap hours: messages and widget go on, the '
      'yield log stays as it was', () async {
    expect(_home().planOnPriceOnly, isTrue);
    final sc = Scenario(_home, sunny, DateTime(2028, 5, 8, 9),
        offline: offline);
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        Future<String> yields() async {
          final log = await YieldLog.load();
          return '${log.expected}|${log.shown}';
        }

        await sc.step(DateTime(2028, 5, 12, 9), open: true);
        expect((await ForecastCache.load())!.isUsable, isFalse);
        final log = await yields();
        sc.phone.pending.clear();
        await sc.step(DateTime(2028, 5, 13, 17, 45), open: true);
        expect(sc.phone.pending, isNotEmpty);
        for (final m in sc.phone.pending.values) {
          expect('${m['title']}'.toLowerCase(), isNot(contains('sonn')));
          expect('${m['title']}'.toLowerCase(), isNot(contains('zonn')));
        }
        final p = await SharedPreferences.getInstance();
        await p.reload();
        expect(p.containsKey('zn_tomorrow_until'), isTrue);
        expect('${p.getString('zn_tomorrow_label')}'.toLowerCase(),
            isNot(contains('sonn')));
        expect(await yields(), log);
        expect(log, isNot(contains('2028-05-13')));
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });

  test('hourly prices that are not known: no plan, as before', () async {
    final sc = Scenario(() => _home(dynamicPrices: true), sunny,
        DateTime(2028, 5, 8, 9),
        offline: offline);
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        sc.phone.pending.clear();
        await sc.step(DateTime(2028, 5, 13, 9), open: true);
        expect(sc.phone.pending, isEmpty);
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });
}
