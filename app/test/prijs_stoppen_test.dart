// Stoppen (23-12-2026): a price file taken off the mirror (a stopped
// source) is let go by the app: a 404 or 410 removes the stored copy, and a
// copy is used without asking only for kPriceCopyFresh. Offline, on a
// time-out and on a server error the copy still stands in.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/data/day_prices.dart';

const _base = 'https://example.test';
const _day = '2026-12-08';
const _deUrl = '$_base/prijs/v1/DE/$_day.json';

String _deFile() => jsonEncode({
  'v': 1,
  'zone': 'DE',
  'day': _day,
  'start': '2026-12-07T23:00:00Z',
  'step': 60,
  'unit': 'EUR/MWh',
  'p': List.filled(24, 80),
  'src': 'test',
});

void main() {
  late PriceFileStore store;
  late DateTime now;
  var asked = 0;

  setUp(() async {
    store = PriceFileStore.memory();
    await store.write(_deUrl, _deFile());
    now = DateTime.now().toUtc();
    asked = 0;
  });

  Future<DayPrices?> fetch(http.Client client, Duration after) =>
      fetchDayPrices(
        PriceZone.de,
        _day,
        client: client,
        store: store,
        baseUrl: _base,
        timeout: const Duration(milliseconds: 200),
        nowUtc: now.add(after),
      );

  MockClient answering(int status) => MockClient((req) async {
    asked++;
    return http.Response('', status);
  });

  test('the file is where the test expects it', () {
    expect('$_base/${PriceZone.de.filePath(_day)}', _deUrl);
  });

  for (final status in [404, 410]) {
    test('$status removes the copy and returns null', () async {
      final p = await fetch(answering(status), const Duration(hours: 7));
      expect(asked, 1);
      expect(p, isNull);
      expect(await store.read(_deUrl), isNull);
      // Offline afterwards: no copy comes back.
      final offline = MockClient((_) async {
        asked++;
        throw http.ClientException('offline');
      });
      expect(await fetch(offline, const Duration(hours: 8)), isNull);
    });
  }

  for (final status in [500, 502, 503]) {
    test('$status keeps the copy', () async {
      final p = await fetch(answering(status), const Duration(hours: 7));
      expect(asked, 1);
      expect(p, isNotNull);
      expect(p!.prices, everyElement(80));
      expect(await store.read(_deUrl), isNotNull);
    });
  }

  test('a network error keeps the copy', () async {
    final client = MockClient((_) async {
      asked++;
      throw http.ClientException('Failed host lookup');
    });
    final p = await fetch(client, const Duration(hours: 7));
    expect(asked, 1);
    expect(p, isNotNull);
    expect(await store.read(_deUrl), isNotNull);
  });

  test('a time-out keeps the copy', () async {
    final client = MockClient((_) async {
      asked++;
      await Future<void>.delayed(const Duration(seconds: 2));
      return http.Response(_deFile(), 200);
    });
    final p = await fetch(client, const Duration(hours: 7));
    expect(asked, 1);
    expect(p, isNotNull);
    expect(await store.read(_deUrl), isNotNull);
  });

  test('a copy younger than 6 h is used without a request', () async {
    final client = answering(404);
    final p = await fetch(client, const Duration(hours: 5, minutes: 59));
    expect(asked, 0);
    expect(p, isNotNull);
    expect(await store.read(_deUrl), isNotNull);
  });

  test('a copy older than 6 h triggers a request (a plain GET)', () async {
    final client = MockClient((req) async {
      asked++;
      expect(req.method, 'GET');
      expect(
        req.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('if-none-match')),
      );
      return http.Response(_deFile(), 200);
    });
    final p = await fetch(client, const Duration(hours: 6, minutes: 1));
    expect(asked, 1);
    expect(p, isNotNull);
    // Stored again with a new fetch time: fresh for another 6 h.
    final again = await fetchDayPrices(
      PriceZone.de,
      _day,
      client: client,
      store: store,
      baseUrl: _base,
    );
    expect(again, isNotNull);
    expect(asked, 1);
  });

  test('a copy without a fetch time is asked again', () async {
    final noTime = PriceFileStore(
      () async => jsonEncode([
        {'url': _deUrl, 'body': _deFile()},
      ]),
      (_) async {},
    );
    expect(await noTime.read(_deUrl), isNotNull);
    final client = answering(503);
    final p = await fetchDayPrices(
      PriceZone.de,
      _day,
      client: client,
      store: noTime,
      baseUrl: _base,
    );
    expect(asked, 1);
    expect(p, isNotNull);
  });

  test('remove forgets only that file', () async {
    const other = '$_base/prijs/v1/NL/$_day.json';
    await store.write(other, '{}');
    await store.remove(_deUrl);
    expect(await store.read(_deUrl), isNull);
    expect(await store.read(other), isNotNull);
    // Removing what is not there changes nothing.
    await store.remove(_deUrl);
    expect(await store.read(other), isNotNull);
  });

  test('a NEM copy keeps its 60-minute interval', () async {
    const nemUrl = '$_base/prijs/v1/NSW1/$_day.json';
    await store.write(
      nemUrl,
      jsonEncode({
        'v': 1,
        'zone': 'NSW1',
        'day': _day,
        'start': '2026-12-07T14:00:00Z',
        'step': 30,
        'unit': 'AUD/MWh',
        'p': List.filled(48, 8),
        'src': 'test',
      }),
    );
    final client = answering(503);
    Future<DayPrices?> nem(Duration after) => fetchDayPrices(
      PriceZone.nsw1,
      _day,
      client: client,
      store: store,
      baseUrl: _base,
      nowUtc: now.add(after),
    );
    expect(await nem(const Duration(minutes: 59)), isNotNull);
    expect(asked, 0);
    // Younger than kPriceCopyFresh, older than kNemCopyFresh: asked.
    expect(await nem(const Duration(hours: 2)), isNotNull);
    expect(asked, 1);
  });

  test('NEM and NZ keep their own shorter interval', () {
    expect(kNemCopyFresh, const Duration(minutes: 60));
    expect(kPriceCopyFresh, const Duration(hours: 6));
    expect(PriceZone.nsw1.market.remade, isTrue);
    expect(PriceZone.nzni.market.remade, isTrue);
    expect(PriceZone.de.market.remade, isFalse);
  });
}
