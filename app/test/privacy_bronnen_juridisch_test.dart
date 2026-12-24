// Privacy & bronnen, "Wat deed de app online?" and the legal texts
// (review round 2, area 18).
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/german_proxy.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/net_log_screen.dart';

Settings _home(Country c) => Settings(
    placeName: c == Country.at ? 'Wien' : 'Utrecht',
    country: c,
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    contract: Contract(kind: ContractKind.dynamic));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
    priceFilesUrl = weatherTilesUrl;
    germanPriceProxyEnabled = kGermanPriceProxy;
    germanPriceProxyNeighboursEnabled = kGermanPriceProxyNeighbours;
    energinetPricesEnabled = true;
  });

  test('the terms no longer let Family Sharing accounts use the app', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final p in [
      '../docs/juridisch/voorwaarden-en.md',
      '../docs/juridisch/voorwaarden-nl.md',
      '../docs/privacy-site/terms.md',
      '../docs/privacy-site/voorwaarden.md',
    ]) {
      final t = File(p).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
      expect(t, isNot(contains('Family Sharing may also use it')), reason: p);
      expect(t, isNot(contains('mogen de app ook gebruiken')), reason: p);
      expect(
          t,
          anyOf(contains("Apple's Family Sharing is off."),
              contains('Delen met gezin van Apple staat uit.')),
          reason: p);
    }
  });

  // 24 December 2026: the German price file is Energinet's price, which
  // the app no longer uses ([kEnerginetPrices] off). It was: "the privacy
  // points name the German price file where it is fetched".
  test('the privacy points no longer name the German price file', () {
    energinetPricesEnabled = kEnerginetPrices;
    priceFilesUrl = 'https://example.test';
    germanPriceProxyEnabled = true;
    germanPriceProxyNeighboursEnabled = true;
    expect(kEnerginetPrices, isFalse);
    for (final c in [Country.nl, Country.be, Country.at]) {
      expect(germanProxyApplies(_home(c)), isFalse, reason: c.name);
    }
    expect(deNegativeApplies(_home(Country.de)), isFalse);
    final points = S.privacyPuntenVerstuurt.join(' ');
    expect(points, contains('prijsbestand van je prijszone'));
    expect(points, isNot(contains('Duitse prijsbestand')));
    expect(points, isNot(contains('onder nul')));
    expect(S.privacyTekst, isNot(contains('Duitse bestand')));
    expect(S.privacyTekst, isNot(contains('onder nul')));
    useLanguage(AppLanguage.en);
    expect(S.privacyPuntenVerstuurt.join(' '),
        isNot(contains('German price file')));
    expect(S.privacyTekst, isNot(contains('German file')));
    expect(S.privacyTekst, isNot(contains('below zero')));
    expect(S.privacyTekst, contains('NEM region'));
  });

  test('a Dutch balcony set gets no roof amount', () {
    final s = S;
    final roof = s.besparingDelen(Country.nl);
    expect(roof?.extra, contains('370'));
    final balcony = s.besparingDelen(Country.nl, plugIn: true);
    if (balcony != null) {
      expect('${balcony.kop} ${balcony.uitleg} ${balcony.extra}',
          isNot(contains('370')));
    }
    expect(s.besparingFeit(Country.nl, plugIn: true), isNot(contains('370')));
    expect(s.besparingFeit(Country.nl), contains('370'));
  });

  testWidgets('a log line from another year shows its year', (t) async {
    final now = placeNow();
    await t.runAsync(() async {
      await addNetLog(NetLogEntry(
          timeUtc: DateTime.utc(now.year - 1, 3, 5, 9),
          service: NetService.prices,
          sent: NetSent.priceZone,
          status: 200));
      await addNetLog(NetLogEntry(
          timeUtc: DateTime.utc(now.year, now.month, now.day, 1),
          service: NetService.prices,
          sent: NetSent.priceZone,
          status: 200));
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: const NetLogScreen(),
    ));
    await t.pumpAndSettle();
    final lines = t
        .widgetList<Text>(find.descendant(
            of: find.byKey(const ValueKey('online_regel')),
            matching: find.byType(Text)))
        .map((w) => w.data ?? '')
        .where((l) => l.contains('\u2066'))
        .toList();
    expect(lines, hasLength(2));
    expect(lines.where((l) => l.contains('${now.year - 1}')), hasLength(1));
    expect(lines.where((l) => l.contains('${now.year}')), isEmpty);
  });
}
