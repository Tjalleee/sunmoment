// Cycle 3, group Z (angles 251–260: operations and owner life), 17
// November 2026: internal notes. Read with
// the launch switches as config.dart has them (decision G1).
//
// 259: the terms promise "Bij een belangrijke wijziging laten we het je
//      weten in de app" (section 12) and nothing in the app could. Behind
//      kLegalChangeNotice (off): the card "Wat is er nieuw" starts with
//      one line that the terms or the privacy statement changed and where
//      they are; off: the card is exactly as it was. The line in all 23
//      languages names the path with the app's own words for it.
// 259: the promise is still in both terms texts, and the history of the
//      legal texts (internal notes) covers the three
//      documents. The checks themselves are in Python
//      (app/tool/juridisch_versie_test.py), as are those of the other
//      tools of this group (maandcheck, versie_check, release_notes,
//      vertaal_blad, antwoorden).
// 254: the version list (app/versies.txt) ends at or after the last build
//      the upgrade test knows, and kWhatsNewVersion is at most one
//      version above it (set before the build it is for).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_z_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/whats_new.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

Settings _panels() =>
    Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});

Settings _onePrice() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.single));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    legalChangeNoticeEnabled = kLegalChangeNotice;
    debugWhatsNewBuildName = null;
    useLanguage(AppLanguage.nl);
  });

  group('259: an important legal change is told in the app (behind a flag)',
      () {
    test('the switch is on for the release of 23 December 2026 (terms 1.11 and the privacy statement, both important); off changes nothing', () {
      expect(kLegalChangeNotice, isTrue);
      legalChangeNoticeEnabled = false;
      for (final s in [_panels(), _onePrice()]) {
        final items = whatsNewItems(s);
        expect(items.length, inInclusiveRange(2, 3));
        expect(items.map((i) => i.text), isNot(contains(S.nieuwJuridisch)));
      }
    });

    test('on: the first line, with and without panels, without a button',
        () {
      for (final s in [_panels(), _onePrice()]) {
        legalChangeNoticeEnabled = false;
        final before = whatsNewItems(s);
        legalChangeNoticeEnabled = true;
        final items = whatsNewItems(s);
        expect(items.first.text, S.nieuwJuridisch);
        expect(items.first.go, WhatsNewGo.none);
        // The news of the version itself stays, in the same order.
        expect(items.skip(1).map((i) => i.text).toList(),
            before.map((i) => i.text).toList());
        expect(items.skip(1).map((i) => i.go).toList(),
            before.map((i) => i.go).toList());
      }
    });

    test('23 languages: one calm line with the path in the app\'s own words',
        () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final text = S.nieuwJuridisch;
        final arrow = l.isRtl ? '←' : '→';
        expect(
            text,
            contains(
                // update 4 (u4settings, a50 #25): with the group the user
                // sees in the closed list; since 28 Nov 2026 help is that
                // group itself.
                '${S.instellingen} $arrow ${S.grpHulp} $arrow '
                '${S.privacyBronnen}'),
            reason: l.name);
        expect(text, isNot(contains(l.isRtl ? '→' : '←')), reason: l.name);
        expect(text, isNot(contains('!')), reason: l.name);
        expect(text, isNot(contains(r'$')), reason: l.name);
        // Two short sentences: fits the card at 200 % text size.
        expect(text.length, lessThan(190), reason: l.name);
        seen.add(text);
      }
      // Every language its own text (Portugal and Brazil share the
      // sentence, not the words of the path).
      expect(seen.length, AppLanguage.values.length);
      useLanguage(AppLanguage.nl);
      expect(S.nieuwJuridisch,
          'De voorwaarden of de privacyverklaring zijn veranderd. Ze staan bij Instellingen → Hulp en info → Privacy en bronnen.');
    });

    testWidgets('the card shows the line only with the switch on', (t) async {
      debugWhatsNewBuildName = kWhatsNewVersion;
      // The switch off first (the release itself may have it on).
      legalChangeNoticeEnabled = false;
      final s = _panels();
      // The first news line of the version for panels.
      final news = whatsNewItems(s).first.text;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(child: WhatsNewCard(settings: s)))));
      await t.pumpAndSettle();
      expect(find.text(news), findsOneWidget);
      expect(find.text(S.nieuwJuridisch), findsNothing);

      legalChangeNoticeEnabled = true;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: WhatsNewCard(key: const ValueKey('aan'), settings: s)))));
      await t.pumpAndSettle();
      expect(find.text(S.nieuwJuridisch), findsOneWidget);
      // Above the news of the version.
      expect(t.getTopLeft(find.text(S.nieuwJuridisch)).dy,
          lessThan(t.getTopLeft(find.text(news)).dy));
      expect(t.takeException(), isNull);
      // "Begrepen" closes it once, as before.
      await t.tap(find.text(S.begrepen));
      await t.pumpAndSettle();
      expect(find.text(S.nieuwJuridisch), findsNothing);
      expect(await whatsNewDue(), isFalse);
    });

    test('a new installation never sees it (it reads the new text anyway)',
        () async {
      legalChangeNoticeEnabled = true;
      debugWhatsNewBuildName = kWhatsNewVersion;
      await markWhatsNewSeen();
      expect(await whatsNewDue(), isFalse);
    });

    test('the promise is in the terms, and the history covers them', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      expect(File('../docs/juridisch/voorwaarden-nl.md').readAsStringSync(),
          contains('Bij een belangrijke wijziging laten we het je weten in de app.'));
      expect(
          File('../docs/juridisch/voorwaarden-en.md')
              .readAsStringSync()
              .replaceAll(RegExp(r'\s+'), ' '),
          contains('in the app'));
      final ledger = jsonDecode(
              File('../docs/juridisch/versies.json').readAsStringSync())
          as Map<String, dynamic>;
      expect(ledger.keys.toSet(), {'privacy', 'voorwaarden', 'verwijderen'});
      for (final entries in ledger.values) {
        final last = (entries as List).last as Map<String, dynamic>;
        expect(last['date'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
        expect((last['what'] as String).length, greaterThan(10));
        expect(last['important'], isA<bool>());
      }
      // An important change and the switch belong together: while nothing
      // recorded since the last released build (app/versies.txt) is
      // important, the switch is off. A later small change on the same day
      // does not cancel the notice an earlier important one still needs.
      final released = File('versies.txt')
          .readAsLinesSync()
          .map((l) => l.split('#').first.trim())
          .where((l) => l.isNotEmpty)
          .map((l) => l.split(RegExp(r'\s+')).last)
          .reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
      final important = ledger.values.any((e) => (e as List).any((x) =>
          (x as Map)['important'] == true &&
          (x['date'] as String).compareTo(released) >= 0));
      // The card only shows in the build named by kWhatsNewVersion. While
      // that is the last released version, the switch still describes that
      // build; the next version has to decide again.
      final releasedVersion = File('versies.txt')
          .readAsLinesSync()
          .map((l) => l.split('#').first.trim())
          .where((l) => l.isNotEmpty)
          .map((l) => l.split(RegExp(r'\s+'))[2])
          .last;
      if (!important && kWhatsNewVersion != releasedVersion) {
        expect(kLegalChangeNotice, isFalse);
      }
    });
  });

  group('254: the versions agree', () {
    test('versies.txt knows the last build and kWhatsNewVersion is not above',
        () {
      final rows = File('versies.txt')
          .readAsLinesSync()
          .map((l) => l.split('#').first.trim())
          .where((l) => l.isNotEmpty)
          .map((l) => l.split(RegExp(r'\s+')))
          .toList();
      expect(rows, isNotEmpty);
      for (final r in rows) {
        expect(r.length, 4, reason: '$r');
        expect(['android', 'ios'], contains(r[0]));
      }
      final android = rows.where((r) => r[0] == 'android').toList();
      // The builds test/upgrade_builds_test.dart upgrades from end at 64.
      expect(int.parse(android.last[1]), greaterThanOrEqualTo(64));
      List<int> v(String s) => s.split('.').map(int.parse).toList();
      int cmp(List<int> a, List<int> b) {
        for (var i = 0; i < 3; i++) {
          if (a[i] != b[i]) return a[i].compareTo(b[i]);
        }
        return 0;
      }

      // The card is set before the build it is for (internal notes,
      // "Wat is er nieuw"): kWhatsNewVersion is the last build's version
      // or the next one, never further ahead.
      final last = v(android.last[2]);
      final next = [last[0], last[1], last[2] + 1];
      expect(cmp(v(kWhatsNewVersion), next), lessThanOrEqualTo(0));
    });
  });
}
