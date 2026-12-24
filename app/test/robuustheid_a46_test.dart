// A-46 O1 (cluster theta, 29 Nov 2026; review 6 §19.9 and §19.10): a
// request that takes too long is really aborted, and a big Bright Sky
// answer is read on another core with the same result.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/net_log.dart';

/// A client that never answers; notes whether the request could be
/// aborted and whether it was.
class _Silent extends http.BaseClient {
  bool abortable = false, aborted = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final answer = Completer<http.StreamedResponse>();
    if (request case http.Abortable(:final abortTrigger?)) {
      abortable = true;
      abortTrigger.whenComplete(() {
        aborted = true;
        answer.completeError(http.RequestAbortedException(request.url));
      });
    }
    return answer.future;
  }
}

void main() {
  group('getWithTimeout', () {
    test('a request that does not answer is aborted at the time-out',
        () async {
      final client = _Silent();
      await expectLater(
          getWithTimeout(client, Uri.https('example.org', '/x'),
              headers: {'User-Agent': 'test'},
              timeout: const Duration(milliseconds: 50)),
          throwsA(isA<TimeoutException>()));
      expect(client.abortable, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(client.aborted, isTrue);
    });

    test('an answer in time comes back whole, with the headers sent',
        () async {
      String? agent;
      final client = MockClient((req) async {
        agent = req.headers['User-Agent'];
        return http.Response('hello', 200, headers: {'date': 'x'});
      });
      final res = await getWithTimeout(client, Uri.https('example.org', '/x'),
          headers: {'User-Agent': 'test'},
          timeout: const Duration(seconds: 5));
      expect(res.statusCode, 200);
      expect(res.body, 'hello');
      expect(res.headers['date'], 'x');
      expect(agent, 'test');
    });

    test('Bright Sky that does not answer ends in a TimeoutException',
        () async {
      final client = _Silent();
      await expectLater(
          BrightSkyWeatherSource(
                  client: client, timeout: const Duration(milliseconds: 50))
              .forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<TimeoutException>()));
      await Future<void>.delayed(Duration.zero);
      expect(client.aborted, isTrue);
    });
  });

  group('parseBrightSkyInBackground', () {
    final body = File('test/fixtures/brightsky_sample.json').readAsStringSync();

    test('on another core: the same steps as here', () async {
      final here = parseBrightSky(body, 52.1, 5.1);
      final there =
          await parseBrightSkyInBackground(body, 52.1, 5.1, force: true);
      expect(there.length, here.length);
      for (var i = 0; i < here.length; i++) {
        expect(there[i].startUtc, here[i].startUtc);
        expect(there[i].ghi, here[i].ghi);
        expect(there[i].dni, here[i].dni);
        expect(there[i].temperatureC, here[i].temperatureC);
        expect(there[i].windMs, here[i].windMs);
        expect(there[i].estimated, here[i].estimated);
      }
    });

    test('on another core: the same error for an unreadable answer',
        () async {
      await expectLater(
          parseBrightSkyInBackground('{"weather": 3}', 52.1, 5.1,
              force: true),
          throwsA(isA<WeatherUnavailable>()));
    });
  });
}
