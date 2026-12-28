// EIGEN-PRIJS (21 December 2026, internal notes, onderzoek-
// 2026-12-21/L-leverancier-prijzen.md): the user's own Tibber price with
// a fake HTTP client (no network): the PKCE login, the refresh, reading
// the quarter-hour prices into the planner's DayPrices, the host
// allowlist, and the online list never holding a token. A cloud route
// with the user's own account, test builds only.
import 'dart:convert';
import 'dart:io' show File;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:sunmoment/background/scheduler/flag_messages.dart'
    show priceAlertFor, priceLimitText;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/dk_grid.dart' show kDkkPerEur;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/dk_grid_store.dart' show gridAdderFor;
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/why_text.dart' show moneyBasis, perKwhText;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/own_price.dart';
import 'package:sunmoment/data/tibber_prices.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/open_link.dart';
import 'package:sunmoment/ui/own_price_screen.dart';

final _seen = <http.Request>[];

void _serve(http.Response Function(http.Request) route) {
  debugCloudClient = () => MockClient((rq) async {
        _seen.add(rq);
        return route(rq);
      });
}

http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body), status,
    headers: {'content-type': 'application/json'});

/// Tibber's price page for the Amsterdam day [y]-[m]-[d] (and the next,
/// when [days] is 2): 96 quarters a day, price 0.20 + 0.001 × quarter.
Map<String, Object?> _page(int y, int m, int d,
    {int days = 2, String currency = 'EUR', bool strings = false}) {
  final from = placeDateUtc(y, m, d);
  final to = placeDateUtc(y, m, d + days);
  final items = <Map<String, Object?>>[];
  var i = 0;
  for (var t = from; t.isBefore(to); t = t.add(const Duration(minutes: 15))) {
    final p = 0.2 + 0.001 * (i % 96);
    items.add({
      'time': t.toIso8601String(),
      'consumption': {
        'price': strings ? p.toStringAsFixed(4) : p,
        'vatPercent': 21,
      },
    });
    i++;
  }
  return {
    'currency': currency,
    'query': {
      'effectiveStart': from.toIso8601String(),
      'effectiveEnd': to.toIso8601String(),
      'pageSize': 192,
    },
    'items': items,
  };
}

/// 21 December 2026, 15:00 in Amsterdam.
final _t0 = DateTime.utc(2026, 12, 21, 14);

Settings _home({String? tibber = 'home-1'}) => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, tibberHomeId: tibber)
  ..dynamicContract = true;

Future<void> _tokens({DateTime? expires}) => const DeviceSecrets().write(
    kTibberSecretKey,
    TibberTokens('acc-1', 'ref-1', expires ?? _t0.add(const Duration(hours: 1)))
        .toJson());

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
    usePlaceZone('Europe/Amsterdam');
    debugTibberClientId = 'client-x';
    deviceLinkOn = true;
    _seen.clear();
    debugTibberReset();
  });
  tearDown(() {
    debugCloudClient = null;
    debugTibberClientId = null;
  });

  group('gate', () {
    test('no client id: the feature is off', () {
      debugTibberClientId = '';
      expect(tibberOn, isFalse);
      expect(tibberActive(_home()), isFalse);
    });
    test('release builds without linking: off', () {
      deviceLinkOn = false;
      expect(tibberOn, isFalse);
      deviceLinkOn = true;
      expect(tibberOn, isTrue);
    });
    test('the shipped constant is empty until the owner registers', () {
      expect(kTibberClientId, isEmpty);
    });
    test('Tibber makes hourly prices where there is no zone (NL)', () {
      final s = _home();
      expect(priceZoneFor(s), isNull);
      expect(tibberActive(s), isTrue);
      expect(offersDynamicPrices(s), isTrue);
      expect(hourlySourceCode(s), OwnPriceSource.tibber.zone);
      expect(tomorrowPricesFromHour(s), 13);
      expect(offersDynamicPrices(_home(tibber: null)), isFalse);
    });
    test('the home id travels in settings_v1, never shared', () {
      final j = _home().toJson();
      expect(j['tibberHome'], 'home-1');
      expect(Settings.fromJson(j).tibberHomeId, 'home-1');
      // Tibber's price is all in: the own formula adds nothing.
      final f = _home().allInHere!;
      expect(f.perKwhAt(250, _t0), closeTo(0.25, 1e-12));
    });
  });

  group('PKCE login', () {
    test('the authorize address: S256, the smallest scopes, our redirect',
        () async {
      final login = await tibberStartLogin();
      final u = login.url;
      expect(u.scheme, 'https');
      expect(u.host, kTibberAuthHost);
      expect(u.path, '/connect/authorize');
      final q = u.queryParameters;
      expect(q['response_type'], 'code');
      expect(q['client_id'], 'client-x');
      expect(q['redirect_uri'], kTibberRedirectUri);
      expect(q['scope'],
          'offline_access data-api-homes-read data-api-prices-read');
      expect(q['code_challenge_method'], 'S256');
      expect(q['state'], login.state);
      expect(q.containsKey('client_secret'), isFalse);
      expect(login.verifier.length, inInclusiveRange(43, 128));
      expect(q['code_challenge'], await pkceChallenge(login.verifier));
      expect(q['code_challenge']!.contains('='), isFalse);
    });

    test('the challenge: base64url of SHA-256, no padding (cross-checked '
        'with Python hashlib)', () async {
      expect(await pkceChallenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r7wW1gFWFOEjXk'),
          'bwWFMyPfdG9qreDhH2lmftFx_dFeLDalzcT1gb_j68g');
    });

    test('the code only from our own address with this login\'s state',
        () async {
      final login = await tibberStartLogin();
      expect(
          tibberCodeFrom(
              '$kTibberRedirectUri?code=abc&state=${login.state}', login),
          'abc');
      Matcher fault(TibberFault f) => throwsA(
          isA<TibberException>().having((e) => e.fault, 'fault', f));
      expect(() => tibberCodeFrom('https://evil.example/tibber/?code=a&state=${login.state}', login),
          fault(TibberFault.notOurAddress));
      expect(() => tibberCodeFrom('$kTibberRedirectUri?code=a&state=other', login),
          fault(TibberFault.otherLogin));
      expect(
          () => tibberCodeFrom(
              '$kTibberRedirectUri?error=access_denied&state=${login.state}',
              login),
          fault(TibberFault.denied));
    });

    test('code for tokens: form post, verifier, no secret; tokens only in '
        'the secure store', () async {
      final login = await tibberStartLogin();
      _serve((rq) {
        expect(rq.method, 'POST');
        expect(rq.url.toString(), 'https://thewall.tibber.com/connect/token');
        expect(rq.headers['content-type'],
            startsWith('application/x-www-form-urlencoded'));
        final f = Uri.splitQueryString(rq.body);
        expect(f['grant_type'], 'authorization_code');
        expect(f['code'], 'the-code');
        expect(f['redirect_uri'], kTibberRedirectUri);
        expect(f['client_id'], 'client-x');
        expect(f['code_verifier'], login.verifier);
        expect(f.containsKey('client_secret'), isFalse);
        return _json({
          'access_token': 'acc-secret',
          'refresh_token': 'ref-secret',
          'expires_in': 3600,
          'token_type': 'Bearer',
        });
      });
      await withClock(Clock.fixed(_t0),
          () => tibberFinishLogin(login, 'the-code'));
      final raw = await const DeviceSecrets().read(kTibberSecretKey);
      final t = TibberTokens.fromJson(raw)!;
      expect(t.access, 'acc-secret');
      expect(t.refresh, 'ref-secret');
      expect(t.expiresUtc, _t0.add(const Duration(seconds: 3540)));
      // Nothing of the tokens in settings_v1 or any other stored key.
      final prefs = await SharedPreferencesAsync().getAll();
      expect(jsonEncode(prefs), isNot(contains('secret')));
      // The online list: the service and status, never a token.
      await Future<void>.delayed(Duration.zero);
      final log = await recentNetLog();
      expect(log.single.service, NetService.ownPrice);
      expect(log.single.sent, NetSent.ownAccount);
      expect(jsonEncode([for (final e in log) e.toJson()]),
          isNot(contains('secret')));
    });

    test('a code Tibber refuses: log in again', () async {
      final login = await tibberStartLogin();
      _serve((rq) => _json({'error': 'invalid_grant'}, 400));
      expect(
          () => tibberFinishLogin(login, 'x'),
          throwsA(isA<TibberException>()
              .having((e) => e.fault, 'fault', TibberFault.loginNeeded)));
    });
  });

  group('refresh', () {
    test('an expired access token is refreshed first; the new refresh '
        'token replaces the old', () async {
      await _tokens(expires: _t0.subtract(const Duration(minutes: 1)));
      _serve((rq) {
        if (rq.url.host == kTibberAuthHost) {
          final f = Uri.splitQueryString(rq.body);
          expect(f['grant_type'], 'refresh_token');
          expect(f['refresh_token'], 'ref-1');
          expect(f['client_id'], 'client-x');
          expect(f.containsKey('client_secret'), isFalse);
          return _json({
            'access_token': 'acc-2',
            'refresh_token': 'ref-2',
            'expires_in': 3600,
          });
        }
        expect(rq.headers['authorization'], 'Bearer acc-2');
        return _json({
          'homes': [
            {'id': 'home-1', 'name': 'Thuis'},
          ],
        });
      });
      final homes = await withClock(Clock.fixed(_t0), tibberHomes);
      expect(homes.single.id, 'home-1');
      final t = TibberTokens.fromJson(
          await const DeviceSecrets().read(kTibberSecretKey))!;
      expect(t.refresh, 'ref-2');
    });

    test('a 401 refreshes once and retries; a refresh without a new '
        'refresh token keeps the old one', () async {
      await _tokens();
      var api = 0;
      _serve((rq) {
        if (rq.url.host == kTibberAuthHost) {
          return _json({'access_token': 'acc-2', 'expires_in': 3600});
        }
        api++;
        if (rq.headers['authorization'] == 'Bearer acc-1') {
          return _json({}, 401);
        }
        return _json({'homes': []});
      });
      final homes = await withClock(Clock.fixed(_t0), tibberHomes);
      expect(homes, isEmpty);
      expect(api, 2);
      final t = TibberTokens.fromJson(
          await const DeviceSecrets().read(kTibberSecretKey))!;
      expect(t.access, 'acc-2');
      expect(t.refresh, 'ref-1');
    });

    test('a refused refresh: "log in again", the prices stop asking',
        () async {
      await _tokens(expires: _t0.subtract(const Duration(minutes: 1)));
      _serve((rq) => _json({'error': 'invalid_grant'}, 400));
      await withClock(Clock.fixed(_t0),
          () => tibberDayPrices(_home(), '2026-12-21'));
      expect(await tibberLoginNeeded(), isTrue);
      _seen.clear();
      await withClock(Clock.fixed(_t0.add(const Duration(hours: 5))),
          () => tibberDayPrices(_home(), '2026-12-21'));
      expect(_seen, isEmpty);
    });
  });

  group('prices', () {
    test('quarter hours become the planner\'s DayPrices, per MWh', () async {
      await _tokens();
      _serve((rq) {
        expect(rq.method, 'GET');
        expect(rq.url.host, kTibberApiHost);
        expect(rq.url.path, '/v1/homes/home-1/prices');
        expect(rq.url.queryParameters['since'],
            placeDateUtc(2026, 12, 21).toIso8601String());
        expect(rq.headers['authorization'], 'Bearer acc-1');
        expect(rq.headers['user-agent'], isNotEmpty);
        return _json(_page(2026, 12, 21));
      });
      final s = _home();
      final today = await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(s, '2026-12-21'));
      expect(today, isNotNull);
      expect(today!.zone, OwnPriceSource.tibber.zone);
      expect(today.day, '2026-12-21');
      expect(today.step, const Duration(minutes: 15));
      expect(today.prices.length, 96);
      expect(today.startUtc, DateTime.utc(2026, 12, 20, 23));
      expect(today.prices.first, closeTo(200, 1e-9));
      expect(today.prices[95], closeTo(295, 1e-9));
      // Tomorrow from the same page: no second request.
      final tomorrow = await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(s, '2026-12-22'));
      expect(tomorrow!.prices.length, 96);
      expect(_seen.length, 1);
      // The planner ranks it as any day: 24 hours, cheap at night here.
      final hours = rankHours(today);
      expect(hours.length, 24);
      expect(hours.first.rank, PriceRank.cheap);
      expect(hours.last.rank, PriceRank.expensive);
      expect(hours.first.steps.length, 4);
    });

    test('subsidised and third-party prices; numbers as strings', () {
      final page = parseTibberPrices({
        'currency': 'NOK',
        'items': [
          {
            'time': '2026-12-21T00:00:00+01:00',
            'consumption': {
              'price': '1.50',
              'subsidizedPrice': 1.25,
              'thirdPartyPrice': '0.40',
              'vatPercent': 25,
            },
            'production': {'price': 0.9, 'vatPercent': 0},
          },
        ],
      });
      expect(page.currency, 'NOK');
      expect(page.perKwh.values.single, closeTo(1.65, 1e-12));
      expect(page.perKwh.keys.single,
          DateTime.utc(2026, 12, 20, 23).millisecondsSinceEpoch ~/ 1000);
      expect(parseTibberPrices(_page(2026, 12, 21, strings: true)).perKwh,
          hasLength(192));
    });

    test('broken answers are refused', () {
      for (final bad in <Object?>[
        null,
        {'items': []},
        {'currency': 'EUR', 'items': [{'time': 'x', 'consumption': {'price': 1}}]},
        {'currency': 'EUR', 'items': [{'time': '2026-12-21T00:07:00Z', 'consumption': {'price': 1}}]},
        {'currency': 'EUR', 'items': [{'time': '2026-12-21T00:00:00Z', 'consumption': {'price': 'NaN'}}]},
        {'currency': 'EUR', 'items': [{'time': '2026-12-21T00:00:00Z', 'consumption': {'price': 1e6}}]},
      ]) {
        expect(() => parseTibberPrices(bad), throwsFormatException,
            reason: '$bad');
      }
    });

    test('kept prices: no new request within the day; tomorrow asked from '
        '13:00, at most once per two hours', () async {
      await _tokens(expires: DateTime.utc(2027));
      var days = 1;
      _serve((rq) => _json(_page(2026, 12, 21, days: days)));
      final s = _home();
      final morning = DateTime.utc(2026, 12, 21, 8); // 09:00
      await withClock(
          Clock.fixed(morning), () => tibberDayPrices(s, '2026-12-21'));
      expect(_seen.length, 1);
      // Later the same morning: today is whole, tomorrow not asked yet.
      await withClock(Clock.fixed(morning.add(const Duration(hours: 3))),
          () => tibberDayPrices(s, '2026-12-21'));
      expect(_seen.length, 1);
      // 13:30: tomorrow is missing; asked, still not published.
      final at1330 = DateTime.utc(2026, 12, 21, 12, 30);
      await withClock(
          Clock.fixed(at1330), () => tibberDayPrices(s, '2026-12-22'));
      expect(_seen.length, 2);
      // 14:30: within two hours, nothing sent.
      expect(
          await withClock(Clock.fixed(at1330.add(const Duration(hours: 1))),
              () => tibberDayPrices(s, '2026-12-22')),
          isNull);
      expect(_seen.length, 2);
      // 15:30: asked again, now published.
      days = 2;
      final p = await withClock(
          Clock.fixed(at1330.add(const Duration(hours: 2))),
          () => tibberDayPrices(s, '2026-12-22'));
      expect(_seen.length, 3);
      expect(p!.prices.length, 96);
    });

    test('another currency than the place\'s: no prices', () async {
      await _tokens();
      _serve((rq) => _json(_page(2026, 12, 21, currency: 'SEK')));
      expect(
          await withClock(
              Clock.fixed(_t0), () => tibberDayPrices(_home(), '2026-12-21')),
          isNull);
    });

    test('fetchHourlyDayPrices takes Tibber when linked', () async {
      await _tokens();
      _serve((rq) => _json(_page(2026, 12, 21)));
      final p = await withClock(Clock.fixed(_t0),
          () => fetchHourlyDayPrices(_home(), '2026-12-21'));
      expect(p?.zone, OwnPriceSource.tibber.zone);
    });

    test('unlinking wipes the tokens and the prices', () async {
      await _tokens();
      _serve((rq) => _json(_page(2026, 12, 21)));
      await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(_home(), '2026-12-21'));
      await tibberUnlink();
      expect(await const DeviceSecrets().read(kTibberSecretKey), isNull);
      expect(await SharedPreferencesAsync().getString(kTibberPricesKey),
          isNull);
    });
  });

  group('allowlist', () {
    test('only the two Tibber hosts; the login server only for the token',
        () async {
      expect(kCloudHosts, containsAll([kTibberAuthHost, kTibberApiHost]));
      expect(isCloudHost('api.tibber.com'), isFalse);
      expect(isCloudHost('evil-thewall.tibber.com'), isFalse);
      _serve((rq) => _json({}));
      Future<void> refused(Uri u, {String method = 'GET'}) => expectLater(
          cloudRequest(u, method: method),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
      await refused(Uri.parse('http://data-api.tibber.com/v1/homes'));
      await refused(Uri.parse('https://api.tibber.com/v1-beta/gql'),
          method: 'POST');
      await refused(Uri.parse('https://data-api.tibber.com/v1/homes'),
          method: 'POST');
      await refused(
          Uri.parse('https://thewall.tibber.com/connect/authorize'));
      await refused(Uri.parse('https://thewall.tibber.com/connect/revoke'),
          method: 'POST');
      await refused(Uri.parse('https://data-api.tibber.com:8443/v1/homes'));
      expect(_seen, isEmpty);
    });

    test('no other network client in the Tibber code', () {
      final src = StringBuffer();
      for (final f in ['lib/data/tibber_prices.dart', 'lib/ui/own_price_screen.dart']) {
        src.write(File(f).readAsStringSync());
      }
      final s = src.toString();
      expect(s, isNot(contains('package:http/')));
      expect(s, isNot(contains('HttpClient(')));
      expect(s, contains('cloudRequest('));
      expect(s, contains('NetService.ownPrice'));
    });
  });

  group('"Je eigen stroomprijs"', () {
    testWidgets('Waarom, login with a pasted address, unlink', (t) async {
      String? opened;
      final before = openLinkForTest;
      openLinkForTest = (u) async {
        opened = u;
        return true;
      };
      addTearDown(() => openLinkForTest = before);
      var saved = 0;
      final s = _home(tibber: null);
      await t.pumpWidget(MaterialApp(
          home: OwnPriceScreen(settings: s, save: () async => saved++)));
      await t.pump();
      expect(find.text(S.eigenPrijsWaaromTekst), findsNothing);
      await t.tap(find.byKey(const ValueKey('eigen_prijs_waarom')));
      await t.pump();
      expect(find.text(S.eigenPrijsWaaromTekst), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('eigen_prijs_inloggen')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      final state = Uri.parse(opened!).queryParameters['state']!;
      _serve((rq) {
        if (rq.url.host == kTibberAuthHost) {
          return _json({
            'access_token': 'a',
            'refresh_token': 'r',
            'expires_in': 3600,
          });
        }
        if (rq.url.path == '/v1/homes') {
          return _json({
            'homes': [
              {'id': 'h-9', 'name': 'Thuis'},
            ],
          });
        }
        return _json(_page(2026, 12, 21));
      });
      await t.enterText(find.byKey(const ValueKey('eigen_prijs_adres')),
          '$kTibberRedirectUri?code=c&state=$state');
      await t.ensureVisible(find.byKey(const ValueKey('eigen_prijs_koppel')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('eigen_prijs_koppel')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
      expect(s.tibberHomeId, 'h-9');
      expect(s.dynamicContract, isTrue);
      expect(saved, greaterThan(0));
      expect(find.byKey(const ValueKey('eigen_prijs_gekoppeld')),
          findsOneWidget);
      expect(find.text(S.eigenPrijsBron), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('eigen_prijs_ontkoppel')));
      // D38: asked first; "Niet nu" keeps the link.
      await t.tap(find.byKey(const ValueKey('eigen_prijs_ontkoppel')));
      await t.pumpAndSettle();
      expect(find.text(S.eigenPrijsOntkoppelTitel), findsOneWidget);
      await t.tap(find.text(S.nietNu));
      await t.pumpAndSettle();
      expect(s.tibberHomeId, 'h-9');
      await t.tap(find.byKey(const ValueKey('eigen_prijs_ontkoppel')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('eigen_prijs_ontkoppel_ja')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(s.tibberHomeId, isNull);
      expect(s.dynamicContract, isFalse);
      expect(await t.runAsync(
          () => const DeviceSecrets().read(kTibberSecretKey)), isNull);
    });
  });

  // Verbeteringen D (21 Dec 2026): the own Tibber price.
  group('verbeteringen D', () {
    test('D23: the 25-hour autumn day: a second call fills tomorrow',
        () async {
      await _tokens(expires: DateTime.utc(2027));
      _serve((rq) {
        final since = rq.url.queryParameters['since'];
        if (since == placeDateUtc(2026, 10, 24).toIso8601String()) {
          // A page of at most 48 hours: today 96 + tomorrow 100 quarters
          // do not fit; the last hour of tomorrow is left out.
          final p = _page(2026, 10, 24);
          p['items'] = (p['items']! as List).take(192).toList();
          return _json(p);
        }
        expect(since, placeDateUtc(2026, 10, 25).toIso8601String());
        return _json(_page(2026, 10, 25, days: 1));
      });
      // Saturday 24 October 2026, 14:00 in Amsterdam (summer time).
      final at = DateTime.utc(2026, 10, 24, 12);
      final p = await withClock(
          Clock.fixed(at), () => tibberDayPrices(_home(), '2026-10-25'));
      expect(_seen, hasLength(2));
      expect(p, isNotNull);
      expect(p!.prices, hasLength(100)); // 25 hours
      // Whole now: no third call.
      await withClock(Clock.fixed(at.add(const Duration(hours: 3))),
          () => tibberDayPrices(_home(), '2026-10-25'));
      expect(_seen, hasLength(2));
    });

    test('D24: today missing: tried again after 15 minutes, not 2 hours',
        () async {
      await _tokens(expires: DateTime.utc(2027));
      var fail = true;
      _serve((rq) => fail ? _json({}, 500) : _json(_page(2026, 12, 22)));
      final s = _home();
      // 00:05 in Amsterdam on 22 December: the fetch fails.
      final at = DateTime.utc(2026, 12, 21, 23, 5);
      expect(
          await withClock(
              Clock.fixed(at), () => tibberDayPrices(s, '2026-12-22')),
          isNull);
      expect(_seen, hasLength(1));
      fail = false;
      // 00:15: within the gap.
      await withClock(Clock.fixed(at.add(const Duration(minutes: 10))),
          () => tibberDayPrices(s, '2026-12-22'));
      expect(_seen, hasLength(1));
      // 00:25: asked again.
      final p = await withClock(Clock.fixed(at.add(const Duration(minutes: 20))),
          () => tibberDayPrices(s, '2026-12-22'));
      expect(_seen, hasLength(2));
      expect(p!.prices, hasLength(96));
    });

    test('D25: one missing quarter in the day is filled; a longer gap stays',
        () async {
      await _tokens(expires: DateTime.utc(2027));
      final ten = placeDateUtc(2026, 12, 21, 10);
      _serve((rq) {
        final p = _page(2026, 12, 21);
        p['items'] = [
          for (final it in p['items']! as List)
            if (DateTime.parse((it as Map)['time'] as String) != ten) it,
        ];
        return _json(p);
      });
      final d = await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(_home(), '2026-12-21'));
      expect(d!.prices, hasLength(96));
      // 10:00 is quarter 40: it carries 09:45's price.
      expect(d.prices[40], d.prices[39]);
      // Five quarters (more than an hour) stay a gap.
      final k0 = placeDateUtc(2026, 12, 21).millisecondsSinceEpoch ~/ 1000;
      final perKwh = {
        for (var i = 0; i < 96; i++)
          if (i < 40 || i > 44) k0 + i * 900: 0.2,
      };
      expect(ownPriceFillGaps(perKwh, 2026, 12, 21), hasLength(91));
      perKwh.remove(k0 + 50 * 900);
      expect(ownPriceFillGaps(perKwh, 2026, 12, 21), hasLength(91));
    });

    test('D32: DKK at the fixed peg, back to kroner in the formula; other '
        'currencies give no own price', () async {
      usePlaceZone('Europe/Copenhagen');
      await _tokens(expires: DateTime.utc(2027));
      _serve((rq) => _json(_page(2026, 12, 21, currency: 'DKK')));
      final dk = Settings(
          country: Country.dk,
          placeName: 'København',
          lat: 55.68,
          lon: 12.57,
          tibberHomeId: 'home-1')
        ..dynamicContract = true;
      expect(dk.currency, 'DKK');
      final p = await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(dk, '2026-12-21'));
      expect(p!.prices.first, closeTo(200 / kDkkPerEur, 1e-9));
      final f = dk.allInHere!;
      expect(f.currency, 'DKK');
      expect(f.perKwhAt(p.prices.first, p.startUtc), closeTo(0.2, 1e-9));
      // No grid tariff on top of the own price (D31).
      expect(gridAdderFor(dk), isNull);

      debugTibberReset();
      await tibberUnlink();
      await _tokens(expires: DateTime.utc(2027));
      _serve((rq) => _json(_page(2026, 12, 21, currency: 'NOK')));
      final no = Settings(
          country: Country.world,
          placeCc: 'NO',
          placeName: 'Oslo',
          lat: 59.9,
          lon: 10.7,
          tibberHomeId: 'home-1')
        ..dynamicContract = true;
      expect(no.currency, 'NOK');
      // 27 December 2026: kroner stay kroner, with limits in kroner
      // (data/own_price.dart, kOwnPriceScale).
      final nok = await withClock(
          Clock.fixed(_t0), () => tibberDayPrices(no, '2026-12-21'));
      expect(nok!.zone, 'TIBBER-NOK');
      expect(nok.prices.first, closeTo(200, 1e-9));
      expect(rankHours(nok).first.spreadScale, 10);
      expect(no.allInHere!.currency, 'NOK');
      expect(no.allInHere!.perKwhAt(nok.prices.first, nok.startUtc),
          closeTo(0.2, 1e-9));

      // A currency the planner has no limits for: no own price.
      debugTibberReset();
      await tibberUnlink();
      await _tokens(expires: DateTime.utc(2027));
      _serve((rq) => _json(_page(2026, 12, 21, currency: 'XAF')));
      expect(
          await withClock(
              Clock.fixed(_t0), () => tibberDayPrices(no, '2026-12-21')),
          isNull);
      final st = await tibberKeptStatus(no);
      expect(st.currency, 'XAF');
      expect(tibberStatusText(st, no, _t0), S.eigenPrijsMuntNiet('XAF'));
    });

    test('D26, D30: with Tibber, paid per hour for what goes back only '
        'where a zone gives the exchange price', () {
      final nl = _home()
        ..hasPanels = true
        ..exportHourly = true;
      expect(priceZoneFor(nl), isNull);
      expect(nl.exportHourlyAsked, isFalse);
      expect(nl.exportHourlyHere, isFalse);
      // "eigen prijs min de beursprijs" is never said for a sum not made.
      final c = SavingsChoice.gap(
          const SavingsGap(0.12, 0.12, 'EUR'), own: true);
      expect(moneyBasis(c, nl).map((l) => l.text),
          isNot(contains(S.somUurTerug(perKwhText('EUR', 0.12)))));

      usePlaceZone('Europe/Berlin');
      final de = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          tibberHomeId: 'home-1',
          dynamicContract: true,
          exportHourly: true);
      expect(de.exportHourlyHere, isTrue);
      final f = de.allInHere!;
      // Own price 0.30 all in every hour; the zone's exchange price 0.10.
      DayPrices day(double v, String zone) => DayPrices(
          zone: zone,
          day: '2026-12-21',
          startUtc: placeDateUtc(2026, 12, 21),
          step: const Duration(minutes: 15),
          prices: List.filled(96, v));
      final own = rankHours(day(300, OwnPriceSource.tibber.zone));
      final zone = rankHours(day(100, 'DE'));
      expect(hourlyGapOf(own, f, exchangeHours: zone), closeTo(0.20, 1e-9));
      // Without the exchange hours it would be about 0: the old mistake.
      expect(hourlyGapOf(own, f), closeTo(0, 1e-9));
      expect(hourlyGapOf(own, f, exchangeHours: const []), isNull);
    });

    test('D27: below zero with Tibber is the own price, without the repeat',
        () {
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: placeDateUtc(2026, 12, 21, h),
              endUtc: placeDateUtc(2026, 12, 21, h + 1),
              mean: h >= 12 && h < 14 ? -20 : 200,
              rank: PriceRank.normal),
      ];
      final advice = priceAdvice(
          hours: hours,
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: const [],
          day: DateTime(2026, 12, 21),
          nowUtc: placeDateUtc(2026, 12, 21, 8),
          isToday: true,
          someoneHome: true);
      final f = _home().allInHere;
      final own = PriceAdviceCard.lines(advice,
          isToday: true,
          nowUtc: placeDateUtc(2026, 12, 21, 8),
          allIn: f,
          hours: hours,
          own: true);
      expect(own.first, S.prijsEigenNegatief('12:00', '14:00', isToday: true));
      expect(own.first, isNot(contains('beursprijs')));
      final now = PriceAdviceCard.lines(advice,
          isToday: true,
          nowUtc: placeDateUtc(2026, 12, 21, 12, 30),
          allIn: f,
          hours: hours,
          own: true);
      expect(now.first, S.prijsEigenNegatiefNu('14:00'));
    });

    test('D28: the low-price message with Tibber names the own price', () {
      final before = priceAlertEnabled;
      addTearDown(() => priceAlertEnabled = before);
      priceAlertEnabled = true;
      final s = _home()
        ..priceAlert = true
        ..contract = const Contract(kind: ContractKind.dynamic);
      final day = DateTime(2026, 12, 22);
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: placeDateUtc(2026, 12, 22, h),
              endUtc: placeDateUtc(2026, 12, 22, h + 1),
              mean: h >= 12 && h < 14 ? -10 : 250,
              rank: PriceRank.normal),
      ];
      final m = priceAlertFor(s, day,
          nowUtc: placeDateUtc(2026, 12, 22, 8),
          lockAtUtc: null,
          hours: hours)!;
      expect(m.title, S.prijsMeldingGrensTitel('12:00–14:00'));
      expect(m.body, S.prijsMeldingGrensTekst(priceLimitText('EUR', 0)));
    });

    test('D35: how far the kept prices go, in words', () {
      final s = _home();
      final now = placeDateUtc(2026, 12, 21, 15);
      String text(DateTime? until, [String cur = 'EUR']) =>
          tibberStatusText((untilUtc: until, currency: cur), s, now);
      expect(text(placeDateUtc(2026, 12, 22)), S.eigenPrijsBekendVandaag);
      expect(text(placeDateUtc(2026, 12, 23)), S.eigenPrijsBekendMorgen);
      expect(text(placeDateUtc(2026, 12, 21, 18)),
          S.eigenPrijsBekendTot(S.vandaagTijd('18:00')));
      expect(text(placeDateUtc(2026, 12, 22, 6)),
          S.eigenPrijsBekendTot(S.morgenTijd('06:00')));
      expect(text(null), S.eigenPrijsGeenPrijzen);
      expect(text(placeDateUtc(2026, 12, 23), 'DKK'),
          S.eigenPrijsMuntAnders('DKK', 'EUR'));
    });

    test('D36: each login failure in its own words', () {
      expect(tibberFaultText(const TibberException(TibberFault.notOurAddress)),
          S.eigenPrijsVerkeerdAdres);
      expect(tibberFaultText(const TibberException(TibberFault.denied)),
          S.eigenPrijsGeweigerd);
      expect(tibberFaultText(const TibberException(TibberFault.unreachable)),
          S.eigenPrijsNietBereikbaar);
      expect(tibberFaultText(const TibberException(TibberFault.otherLogin)),
          S.eigenPrijsFout);
      expect(tibberFaultText(const TibberException(TibberFault.loginNeeded)),
          S.eigenPrijsFout);
      expect(S.eigenPrijsWaaromTekst, contains('Tibber-account'));
    });

    testWidgets('D33: login gone: Settings and Today say "log in again"',
        (t) async {
      // A home is chosen, but no tokens are kept (a restore).
      final s = _home();
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Column(children: [
        TibberSourceText(settings: s),
        TibberLoginLine(settings: s, onBack: () {}),
      ]))));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text(S.eigenPrijsOpnieuw), findsNWidgets(2));
      expect(find.text(S.eigenPrijsBron), findsNothing);
    });

    testWidgets('D33: a working login: the source, and no line on Today',
        (t) async {
      await t.runAsync(() => _tokens(expires: DateTime.utc(2027)));
      final s = _home();
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Column(children: [
        TibberSourceText(settings: s),
        TibberLoginLine(settings: s, onBack: () {}),
      ]))));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text(S.eigenPrijsBron), findsOneWidget);
      expect(find.text(S.eigenPrijsOpnieuw), findsNothing);
    });

    testWidgets('D36, D37, D42: a wrong paste keeps the login; the paste '
        'button links; several homes to pick from', (t) async {
      String? opened;
      final before = openLinkForTest;
      openLinkForTest = (u) async {
        opened = u;
        return true;
      };
      addTearDown(() => openLinkForTest = before);
      String? clip;
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') return {'text': clip};
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final s = _home(tibber: null);
      await t.pumpWidget(MaterialApp(
          home: OwnPriceScreen(settings: s, save: () async {})));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('eigen_prijs_inloggen')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      final state = Uri.parse(opened!).queryParameters['state']!;
      await t.enterText(find.byKey(const ValueKey('eigen_prijs_adres')),
          'https://example.org/somewhere');
      await t.tap(find.byKey(const ValueKey('eigen_prijs_koppel')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text(S.eigenPrijsVerkeerdAdres), findsOneWidget);
      expect(find.byKey(const ValueKey('eigen_prijs_adres')), findsOneWidget);
      _serve((rq) {
        if (rq.url.host == kTibberAuthHost) {
          return _json(
              {'access_token': 'a', 'refresh_token': 'r', 'expires_in': 3600});
        }
        if (rq.url.path == '/v1/homes') {
          return _json({
            'homes': [
              {'id': 'h-1', 'name': 'Thuis'},
              {'id': 'h-2', 'name': 'Zomerhuis'},
            ],
          });
        }
        return _json(_page(2026, 12, 21));
      });
      clip = '$kTibberRedirectUri?code=c&state=$state';
      await t.tap(find.byKey(const ValueKey('eigen_prijs_plak')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
      expect(find.byKey(const ValueKey('eigen_prijs_huis_h-1')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('eigen_prijs_huis_h-2')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
      expect(s.tibberHomeId, 'h-2');
    });
  });
}
