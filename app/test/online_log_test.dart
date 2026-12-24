// "Wat deed de app online?" (top10-a): what a log line says, and the
// links on Privacy & bronnen.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/net_log_screen.dart';

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

NetLogEntry _e(int? status) => NetLogEntry(
    timeUtc: DateTime.utc(2026, 12, 11, 9),
    service: NetService.prices,
    sent: NetSent.priceZone,
    status: status);

/// Answers with [chunks] and no Content-Length.
class _Streaming extends http.BaseClient {
  final List<List<int>> chunks;
  _Streaming(this.chunks);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.fromIterable(chunks), 200);
}

Widget _app(Widget child, {Locale locale = const Locale('nl')}) =>
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('ar')],
      locale: locale,
      home: child,
    );

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('3xx other than 304 is not "Gelukt"; no HTTP code shown', () {
    expect(_e(200).ok, isTrue);
    expect(NetLogScreenTexts.result(_e(200)), S.onlineGelukt);
    expect(_e(304).ok, isTrue);
    expect(NetLogScreenTexts.result(_e(304)), S.onlineNietNieuw);
    for (final c in [301, 302, 404, 500]) {
      expect(_e(c).ok, isFalse, reason: '$c');
      expect(NetLogScreenTexts.result(_e(c)), S.onlineMislukt);
    }
    expect(NetLogScreenTexts.result(_e(null)), S.onlineMislukt);
    expect(S.onlineMislukt, 'Niet gelukt');
    expect(S.onlineUitleg, contains('Niet gelukt'));
  });

  test('an answer that grows too big while streaming is logged as failed',
      () async {
    final max = netMaxBytes(NetService.ruleList);
    final client = NetLogClient(
        _Streaming([List.filled(max, 0), List.filled(10, 0)]),
        NetService.ruleList,
        NetSent.nothing);
    await expectLater(client.get(Uri.parse('https://example.org/x')),
        throwsA(isA<http.ClientException>()));
    await pumpEventQueue();
    final log = await recentNetLog();
    expect(log, hasLength(1));
    expect(log.single.status, isNull);
  });

  test('a normal streamed answer is logged once, with its status', () async {
    final client = NetLogClient(
        _Streaming([
          [1, 2, 3]
        ]),
        NetService.ruleList,
        NetSent.nothing);
    final res = await client.get(Uri.parse('https://example.org/x'));
    expect(res.statusCode, 200);
    await pumpEventQueue();
    final log = await recentNetLog();
    expect(log, hasLength(1));
    expect(log.single.status, 200);
  });

  testWidgets('Arabic: the clock is kept left to right', (t) async {
    useLanguage(AppLanguage.ar);
    await t.runAsync(() => addNetLog(_e(500)));
    await t.pumpWidget(_app(const NetLogScreen(), locale: const Locale('ar')));
    await t.pumpAndSettle();
    final text = t
        .widgetList<Text>(find.descendant(
            of: find.byKey(const ValueKey('online_regel')),
            matching: find.byType(Text)))
        .map((w) => w.data ?? '')
        .join('\n');
    expect(text, matches(RegExp('\u2066[0-9:]+\u2069')));
    expect(text, isNot(contains('HTTP')));
  });

  testWidgets('Privacy & bronnen: links say they open the browser; '
      'Bronnen is a heading', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const PrivacyScreen(languageCode: 'nl')));
    await t.pumpAndSettle();
    final lic = find.byKey(const ValueKey('weerdata_licentie'));
    await t.scrollUntilVisible(lic, 200);
    await t.pumpAndSettle();
    final hint = t
        .widget<Semantics>(find
            .ancestor(of: lic, matching: find.byType(Semantics))
            .first)
        .properties
        .hintOverrides
        ?.onTapHint;
    expect(hint, S.opentInBrowser);
    final kop = find.byKey(const ValueKey('bronnen_kop'));
    await t.scrollUntilVisible(kop, -100);
    await t.pumpAndSettle();
    expect(t.widget<Semantics>(kop).properties.header, isTrue);
    expect(t.widget<Semantics>(kop).child, isA<Text>());
    h.dispose();
  });

  test('E10: a device read every minute keeps the weather lines', () async {
    final t0 = DateTime.utc(2026, 12, 11, 8);
    for (var i = 0; i < 5; i++) {
      await addNetLog(NetLogEntry(
          timeUtc: t0.add(Duration(minutes: i)),
          service: NetService.weatherFiles,
          sent: NetSent.bigArea,
          status: 200));
    }
    for (var i = 0; i < 60; i++) {
      await addNetLog(NetLogEntry(
          timeUtc: t0.add(Duration(minutes: 10 + i)),
          service: NetService.deviceCloud,
          sent: NetSent.deviceKey,
          status: 200));
    }
    final log = await recentNetLog();
    expect(log.where((e) => e.service == NetService.weatherFiles),
        hasLength(5));
    final cloud = log.where((e) => e.service == NetService.deviceCloud);
    expect(cloud, hasLength(netLogFrequentMax));
    // The newest are kept.
    expect(cloud.first.timeUtc, t0.add(const Duration(minutes: 69)));
  });

  testWidgets('E11/E12: a cloud-only device: only the internet line',
      (t) async {
    await t.pumpWidget(_app(
        const NetLogScreen(hasDevice: false, hasCloudDevice: true)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('online_via_internet')), findsOneWidget);
    expect(find.byKey(const ValueKey('online_thuisnetwerk')), findsNothing);
  });

  testWidgets('E11/E12: a device in the home network: only that line',
      (t) async {
    await t.pumpWidget(_app(const NetLogScreen(hasDevice: true)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('online_thuisnetwerk')), findsOneWidget);
    expect(find.byKey(const ValueKey('online_via_internet')), findsNothing);
  });

  testWidgets('E13: "Lijst wissen" empties the list', (t) async {
    await t.runAsync(() => addNetLog(_e(200)));
    await t.pumpWidget(_app(const NetLogScreen(hasDevice: false)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('online_regel')), findsOneWidget);
    expect(find.byTooltip(S.onlineWissen), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('online_wissen')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump();
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('online_regel')), findsNothing);
    expect(find.byKey(const ValueKey('online_leeg')), findsOneWidget);
    expect(await t.runAsync(recentNetLog), isEmpty);
  });
}
