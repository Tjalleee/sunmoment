// Ronde 6, groep AG (prestaties en batterij): dezelfde vraag aan het net
// tegelijk gaat één keer de deur uit.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';

import 'jaar_simulatie_test.dart' show priceFile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String oldUrl;
  late http.Client Function() oldClient;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
    ensureTzLoaded();
  });
  tearDown(() {
    priceFilesUrl = oldUrl;
    priceHttpClient = oldClient;
  });

  test('AG6: one price file asked twice at once: one request', () async {
    var asked = 0;
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((r) async {
          asked++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return priceFile(r.url);
        });
    final both = await Future.wait([
      fetchDayPrices(PriceZone.nl, '2026-06-10'),
      fetchDayPrices(PriceZone.nl, '2026-06-10'),
      fetchDayPrices(PriceZone.nl, '2026-06-11'),
    ]);
    expect(asked, 2);
    expect(both[0], isNotNull);
    expect(identical(both[0], both[1]), isTrue);
    expect(both[2]!.day, '2026-06-11');
    // Afterwards the stored copy answers (a day's prices do not change).
    await fetchDayPrices(PriceZone.nl, '2026-06-10');
    expect(asked, 2);
  });

  test('AG6: a file not out yet is asked again later (nothing kept)',
      () async {
    var asked = 0;
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((r) async {
          asked++;
          return http.Response('', 404);
        });
    await Future.wait([
      fetchDayPrices(PriceZone.nl, '2026-06-12'),
      fetchDayPrices(PriceZone.nl, '2026-06-12'),
    ]);
    expect(asked, 1);
    await fetchDayPrices(PriceZone.nl, '2026-06-12');
    expect(asked, 2);
  });

  test('AG7: the Danish grid tariff asked twice at once: one request',
      () async {
    var asked = 0;
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((r) async {
          asked++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return priceFile(r.url);
        });
    final both = await Future.wait([
      DkGridStore.refresh('5790000705689'),
      DkGridStore.refresh('5790000705689'),
    ]);
    expect(asked, 1);
    expect(both[0], isNotNull);
    expect(both[1]?.id, both[0]!.id);
    // One after the other still asks each time (a pick in Settings).
    await DkGridStore.refresh('5790000705689');
    expect(asked, 2);
  });
}
