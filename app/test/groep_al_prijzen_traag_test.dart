// A slow network does not hold up the plan while today's price file, or the
// grid company's tariff, is on the phone already.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_al_prijzen_traag_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

const _base = 'https://example.test';
const _day = '2026-12-08';
const _url = '$_base/prijs/v1/DE/$_day.json';
const _radius = '5790000705689';

String _file(num price) => jsonEncode({
      'v': 1,
      'zone': 'DE',
      'day': _day,
      'start': '2026-12-07T23:00:00Z',
      'step': 60,
      'unit': 'EUR/MWh',
      'p': List.filled(24, price),
      'src': 'test',
    });

void main() {
  test('an old copy of the day after a moment; the answer renews it',
      () async {
    final store = PriceFileStore.memory();
    await store.write(_url, _file(80));
    final gate = Completer<http.Response>();
    final watch = Stopwatch()..start();
    final p = await fetchDayPrices(PriceZone.de, _day,
        client: MockClient((_) => gate.future),
        store: store,
        baseUrl: _base,
        nowUtc: DateTime.now().toUtc().add(const Duration(hours: 7)));
    expect(p!.prices.first, 80);
    expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
    gate.complete(http.Response(_file(90), 200));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((await store.read(_url))!['body'], _file(90));
  });

  test('a file taken off meanwhile still removes the copy', () async {
    final store = PriceFileStore.memory();
    await store.write(_url, _file(80));
    final gate = Completer<http.Response>();
    await fetchDayPrices(PriceZone.de, _day,
        client: MockClient((_) => gate.future),
        store: store,
        baseUrl: _base,
        nowUtc: DateTime.now().toUtc().add(const Duration(hours: 7)));
    gate.complete(http.Response('', 404));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await store.read(_url), isNull);
  });

  test('without a copy the answer is waited for', () async {
    final p = await fetchDayPrices(PriceZone.de, _day,
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          return http.Response(_file(70), 200);
        }),
        store: PriceFileStore.memory(),
        baseUrl: _base);
    expect(p!.prices.first, 70);
  });

  test('the kept grid tariff: not longer than the wait, only when given',
      () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final urlWas = priceFilesUrl, clientWas = priceHttpClient;
    addTearDown(() {
      priceFilesUrl = urlWas;
      priceHttpClient = clientWas;
    });
    priceFilesUrl = _base;
    final body = utf8.encode(
        File('test/fixtures/prijs_net_${_radius}_2026-11-03.json')
            .readAsStringSync());
    var answer = Future.value(http.Response.bytes(body, 200));
    priceHttpClient = () => MockClient((_) => answer);
    final s = Settings(
        country: Country.dk,
        language: AppLanguage.nl,
        placeName: 'København',
        lat: 55.68,
        lon: 12.57,
        dkGridId: _radius,
        dkGridName: 'Radius Elnet A/S',
        timersConfirmed: true);
    final start = DateTime.utc(2026, 11, 3, 6);
    const wait = Duration(milliseconds: 50);
    await withClock(Clock.fixed(start),
        () => DkGridStore.refreshFor(s, wait: wait));
    // Fetching the first one is waited for or comes in by itself.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final first = s.dkGridTariff;
    expect(first, isNotNull);

    final gate = Completer<http.Response>();
    answer = gate.future;
    final watch = Stopwatch()..start();
    await withClock(Clock.fixed(start.add(const Duration(hours: 13))),
        () => DkGridStore.refreshFor(s, wait: wait));
    expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
    expect(s.dkGridTariff, same(first));
    gate.complete(http.Response.bytes(body, 200));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(s.dkGridTariff, isNot(same(first)), reason: 'set when it comes');
  });
}
