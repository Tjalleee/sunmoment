import 'dart:io';
import 'dart:io' as export_io;

// The terms of use in Settings → Help, and the line about the right of
// withdrawal on the purchase card (internal notes, H4/H5;
// 1 November 2026).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'helpers_settings.dart';

const _site = 'https://example.github.io/sunmoment-privacy/';

class _PricedShop implements Shop {
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

Widget _wrap(Widget home, AppLanguage lang) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(lang.languageCode, lang.countryCode),
      home: home,
    );

void main() {
  tearDown(() {
    useLanguage(AppLanguage.nl);
    privacySiteUrl = privacyUrl;
  });

  group('the address of the terms', () {
    tearDown(() => privacySiteUrl = privacyUrl);

    test('next to the start page of the privacy site', () {
      privacySiteUrl = _site;
      expect(termsUrl(dutch: false), '${_site}terms.html');
      expect(termsUrl(dutch: true), '${_site}voorwaarden.html');
      // The French page is a draft: no link before it is online.
      expect(termsUrl(dutch: false, french: true),
          '$_site${kFrenchLegalOnline ? 'conditions' : 'terms'}.html');
    });

    test('the same folder with or without a slash or index.html', () {
      for (final site in [
        'https://example.github.io/sunmoment-privacy',
        'https://example.github.io/sunmoment-privacy/index.html',
      ]) {
        privacySiteUrl = site;
        expect(termsUrl(dutch: false), '${_site}terms.html', reason: site);
      }
      privacySiteUrl = 'https://privacy.example';
      expect(termsUrl(dutch: true), 'https://privacy.example/voorwaarden.html');
    });

    test('no privacy site: no address', () {
      privacySiteUrl = '';
      expect(termsUrl(dutch: false), isEmpty);
    });

    test('the privacy statement opens on the page of the app language',
        () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      privacySiteUrl = _site;
      expect(privacyPageUrl(AppLanguage.nl.siteCode), '${_site}nl.html');
      expect(privacyPageUrl(AppLanguage.ptBR.siteCode), '${_site}pt-BR.html');
      expect(privacyPageUrl(AppLanguage.pt.siteCode), '${_site}pt.html');
      // Every language has its own page on the site (tool/privacy_site.py).
      for (final l in AppLanguage.values) {
        expect(File('../docs/privacy-site/${l.siteCode}.md').existsSync(),
            isTrue,
            reason: l.siteCode);
      }
      privacySiteUrl = '';
      expect(privacyPageUrl('nl'), isEmpty);
    });

    test('every language has a label', () {
      for (final l in AppLanguage.values) {
        expect(Strings.of(l).voorwaarden.trim(), isNotEmpty, reason: l.name);
      }
    });
  });

  group('Settings → Help', () {
    late List<String> opened;

    Future<void> pumpSettings(WidgetTester t, AppLanguage lang) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      useLanguage(lang);
      // R3-I: round 3 of review 6 made Settings longer (de: past 12 000 dp).
      t.view.physicalSize = const Size(1080, 60000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      opened = [];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('app.sunmoment/system'), (call) async {
        if (call.method == 'openUrl') {
          opened.add((call.arguments as Map)['url'] as String);
        }
        return true;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null));
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          panels: 12,
          yearlyKwh: 4000,
          language: lang);
      await t.pumpWidget(_wrap(SettingsScreen(settings: s), lang));
      await t.pump();
      await openSettingsGroups(t);
    }

    testWidgets('hidden without a privacy site, like the privacy statement',
        (t) async {
      privacySiteUrl = '';
      await pumpSettings(t, AppLanguage.nl);
      expect(find.text(S.privacyBronnen), findsOneWidget);
      expect(find.byKey(const ValueKey('voorwaarden')), findsNothing);
      expect(find.byKey(const ValueKey('toegankelijkheid')), findsNothing);
    });

    for (final (lang, url) in [
      (AppLanguage.nl, 'https://sunmoment.nl/toegankelijkheid/'),
      (AppLanguage.de, 'https://sunmoment.earth/en/accessibility/'),
    ]) {
      testWidgets('P074-2 ${lang.name}: the accessibility statement',
          (t) async {
        privacySiteUrl = _site;
        await pumpSettings(t, lang);
        final tile = find.byKey(const ValueKey('toegankelijkheid'));
        await t.scrollUntilVisible(tile, 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.text(S.toegankelijkheid), findsOneWidget);
        await t.tap(tile);
        await t.pump();
        expect(opened, [url]);
      });
    }

    for (final (lang, page) in [
      (AppLanguage.nl, 'voorwaarden.html'),
      (AppLanguage.en, 'terms.html'),
      (AppLanguage.de, 'terms.html'),
      (AppLanguage.fr, kFrenchLegalOnline ? 'conditions.html' : 'terms.html'),
      (AppLanguage.ar, 'terms.html'),
    ]) {
      testWidgets('${lang.name}: opens $page', (t) async {
        privacySiteUrl = _site;
        await pumpSettings(t, lang);
        final tile = find.byKey(const ValueKey('voorwaarden'));
        expect(tile, findsOneWidget);
        expect(
            find.descendant(of: tile, matching: find.text(S.voorwaarden)),
            findsOneWidget);
        await t.tap(tile);
        await t.pump();
        expect(opened, ['$_site$page']);
      });
    }
  });

  group('the purchase card', () {
    // Owner, 13 November 2026: the right of withdrawal stays; the card
    // says "money back within 14 days" instead of the waiver.
    test('the line about money back in every language', () {
      final en = Strings.of(AppLanguage.en).koopGeldTerug;
      expect(en, contains('money back within 14 days'));
      expect(Strings.of(AppLanguage.nl).koopGeldTerug,
          contains('Binnen 14 dagen krijg je je geld terug'));
      for (final l in AppLanguage.values) {
        final line = Strings.of(l).koopGeldTerug;
        expect(line, contains('14'), reason: l.name);
        if (l != AppLanguage.en) expect(line, isNot(en), reason: l.name);
      }
    });

    for (final lang in AppLanguage.values) {
      testWidgets('${lang.name}: above the buy button', (t) async {
        final before = shop;
        shop = _PricedShop();
        addTearDown(() => shop = before);
        useLanguage(lang);
        t.view.physicalSize = const Size(1080, 3000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(_wrap(
            Scaffold(
                body: ListView(children: [PaywallCard(onUnlocked: () {})])),
            lang));
        await t.pump();
        await t.pump();
        final line = find.byKey(const ValueKey('koop_herroeping'));
        expect(line, findsOneWidget);
        expect(t.widget<Text>(line).data, moneyBackLine());
        expect(t.widget<Text>(line).data,
            startsWith(Strings.of(lang).koopGeldTerug));
        final button = find.widgetWithText(FilledButton, S.koopKnop('€ 2,99'));
        expect(button, findsOneWidget);
        expect(t.getRect(line).bottom, lessThan(t.getRect(button).top));
        expect(t.takeException(), isNull);
      });
    }
  });
}
