// What a housemate without the app gets with an invite, and what a home
// without panels reads about sharing.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show siteHomeUrl;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/share_text.dart' show withDate;
import 'package:sunmoment/ui/theme.dart';

import 'huishouden_sync_test.dart' show FakeServer, Phone, sync;

Settings _home({required bool panels}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    resetSyncThrottle();
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the invite says where to get the app and what to tap first, in every '
      'language, with the code last on its own line', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final site = siteHomeUrl(l.name);
      final text = s.uitnodigingBericht('SM2-x', appSite: site);
      expect(text, contains(s.uitnodigingNieuweApp), reason: l.name);
      // The button of the welcome screen, by its own words.
      expect(s.uitnodigingNieuweApp, contains(s.alElders), reason: l.name);
      expect(text.split('\n').last, 'SM2-x', reason: l.name);
      expect(text.split('\n'), contains(site), reason: l.name);
      // And still the way for who has the app already.
      expect(text, contains(s.huisHebCode), reason: l.name);
      expect(text, isNot(contains('\n\n\n')), reason: l.name);
    }
  });

  test('the code is found in the whole message', () async {
    final code = (await InviteCode.create()).text;
    expect(
        InviteCode.parse(S.uitnodigingBericht('\u2066$code\u2069',
                appSite: siteHomeUrl('nl')))
            ?.text,
        code);
  });

  test('the texts of a home on the price name the buttons as they are', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.huisAlleenZonPrijs, contains(s.alGedaan), reason: l.name);
      expect(s.huisAlleenZonPrijs, contains(s.vandaagNiet), reason: l.name);
    }
  });

  testWidgets('the household screen speaks of runs on solar power only in a '
      'home with panels', (t) async {
    t.view.physicalSize = const Size(1200, 6000);
    addTearDown(t.view.reset);
    final server = FakeServer();
    for (final panels in [true, false]) {
      await t.runAsync(() async {
        Phone(_home(panels: panels)).use();
        await _home(panels: panels).save();
        await startHousehold();
        await sync(server);
      });
      await t.pumpWidget(MaterialApp(
          key: ValueKey(panels),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          theme: buildTheme(Brightness.light),
          home: const HouseholdScreen()));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(S.huisUitleg), panels ? findsOneWidget : findsNothing);
      expect(find.text(S.huisUitlegPrijs),
          panels ? findsNothing : findsOneWidget);
      expect(find.text(S.huisAlleenZonPrijs),
          panels ? findsNothing : findsOneWidget);
      await t.pumpWidget(const SizedBox());
    }
  });

  test('"Woon je niet alleen?" counts the runs in the cheap hours too', () {
    final src = File('lib/ui/today.dart').readAsStringSync();
    final at = src.indexOf('HouseholdAskCard.due(');
    expect(src.substring(at, at + 300), contains('marks.shift?.entries'));
  });

  test('a shared plan names its date, so "Morgen" read the next morning is '
      'not taken for the day after', () {
    expect(withDate('Morgen zonnig', DateTime(2026, 12, 26)),
        'za 26 dec.\nMorgen zonnig');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(withDate('x', DateTime(2026, 12, 26)), contains('26'),
          reason: l.name);
    }
    final src = File('lib/ui/today.dart').readAsStringSync();
    expect(src, contains('withDate(text, loaded.days[tab].day)'));
  });
}
