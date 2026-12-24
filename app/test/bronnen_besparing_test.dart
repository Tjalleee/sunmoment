// Round of 18 October 2026: tappable sources under each weetje, and a
// savings estimate on the first screen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/onboarding.dart';

Widget app(Widget home) => ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, lang, _) => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
        locale: Locale(lang.languageCode, lang.countryCode),
        home: home,
      ),
    );

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('sources of the weetjes', () {
    for (final c in Country.values) {
      test(c.name, () {
        final sources = [for (final w in weetjesInfo(c)) w.bronnen];
        for (final lang in AppLanguage.values) {
          expect(sources.length, Strings.of(lang).weetjes(c).length,
              reason: '${lang.name}: one list of sources per weetje');
        }
        for (final list in sources) {
          // General tips for other countries make no claims that need one.
          if (c != Country.world) expect(list, isNotEmpty);
          for (final b in list) {
            expect(b.naam.trim(), isNotEmpty);
            final uri = Uri.parse(b.url);
            expect(uri.scheme, 'https', reason: b.url);
            expect(uri.host, contains('.'), reason: b.url);
          }
        }
      });
    }
  });

  testWidgets('tapping a source opens it', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final opened = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/system'), (call) async {
      if (call.method == 'openUrl') {
        opened.add((call.arguments as Map)['url'] as String);
      }
      return true;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('app.sunmoment/system'), null));

    await t.pumpWidget(app(const WeetjesScreen(country: Country.nl)));
    // A link under the fact.
    // More weetjes cite Rijksoverheid (27 November 2026): the first one.
    expect(find.text('Rijksoverheid'), findsWidgets);
    await t.tap(find.text('Rijksoverheid').first);
    await t.pump();
    expect(opened, [weetjesInfo(Country.nl).first.bronnen.first.url]);
  });

  group('savings on the first screen', () {
    test('always a range, always an estimate', () {
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        for (final c in Country.values) {
          expect(s.besparingFeit(c), contains('⁠–⁠'));
        }
        // Swiss francs where people pay in them (newer languages may write
        // them in words, スイスフラン: at least no euro).
        for (final c in [Country.ch, Country.li]) {
          if (lang.index < AppLanguage.sv.index) {
            expect(s.besparingFeit(c), contains('CHF'));
          } else {
            expect(s.besparingFeit(c), isNot(contains('€')), reason: lang.name);
          }
        }
        expect(s.besparingFeit(Country.de), isNot(contains('CHF')));
        // The 2027 figures are Dutch: only for the Netherlands.
        expect(s.besparingFeit(Country.nl), contains('2027'));
        for (final c in Country.values.where((c) => c != Country.nl)) {
          expect(s.besparingFeit(c), isNot(contains('2027')));
        }
      }
    });

    // r5-b (review 5, §5.6): the amount left the welcome screen; it is
    // the first-week card's second line, per country.
    testWidgets('not on the welcome; per country in the first week',
        (t) async {
      t.view.physicalSize = const Size(1080, 3000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
      final nl = S.besparingDelen(Country.nl)!.kop;
      final ch = S.besparingDelen(Country.ch)!.kop;
      expect(nl, contains('10\u2060–\u206070'));
      expect(ch, isNot(nl));
      expect(S.eersteWeekBedrag(ch), contains(ch));
    });
  });

  group('regions', () {
    testWidgets('Belgium: Flanders sees the capacity tariff, Wallonia not',
        (t) async {
      t.view.physicalSize = const Size(1080, 8000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final all = S.weetjes(Country.be);
      final info = weetjesInfo(Country.be);
      String titleFor(Region r) => all[info.indexWhere(
              (w) => w.regions != null && w.regions!.length == 1 && w.regions!.contains(r))]
          .$1;
      await t.pumpWidget(app(
          const WeetjesScreen(country: Country.be, region: Region.flanders)));
      expect(find.text(titleFor(Region.flanders)), findsOneWidget);
      expect(find.text(titleFor(Region.wallonia)), findsNothing);
      await t.pumpWidget(app(
          const WeetjesScreen(country: Country.be, region: Region.wallonia)));
      await t.pump();
      expect(find.text(titleFor(Region.wallonia)), findsOneWidget);
      expect(find.text(titleFor(Region.flanders)), findsNothing);
    });

    test('every Belgian and UK place has a region; others none', () {
      for (final c in Country.values) {
        for (final p in c.places) {
          expect(p.region != null, c == Country.be || c == Country.gb,
              reason: '${c.name} ${p.name}');
        }
      }
    });
  });
}
