// update 4 (u4texts): accessibility, right-to-left, numbers and texts
// from the 50-researcher audit (a50 #36-#42).
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/extras.dart' show yesterdayCompareLine;
import 'package:sunmoment/ui/why_text.dart' show perKwhText, kwhTimes;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: Scaffold(body: home),
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('#36 stepper: a slow press still makes one step', () {
    for (final ms in [300, 550, 650, 740]) {
      testWidgets('$ms ms', (t) async {
        var n = 0;
        await t.pumpWidget(_app(StatefulBuilder(
            builder: (context, setState) => ValueStepper(
                text: '$n',
                minusTip: '−1',
                plusTip: '+1',
                onMinus: () => setState(() => n--),
                onPlus: () => setState(() => n++)))));
        final g = await t.startGesture(t.getCenter(find.byTooltip('+1')));
        await t.pump(Duration(milliseconds: ms));
        await g.up();
        await t.pump(const Duration(seconds: 2));
        // Before: 0 steps between 0.5 and 0.75 s (the tooltip took it).
        // Held longer, the repeat may add steps.
        if (ms < 600) {
          expect(n, 1);
        } else {
          expect(n, greaterThanOrEqualTo(1));
        }
      });
    }
  });

  testWidgets('#36 the first load is announced to a screen reader',
      (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const LoadingView()));
    expect(find.bySemanticsLabel(S.vandaagLaden), findsOneWidget);
    h.dispose();
  });

  group('#36 price strip: "now" has its own place', () {
    List<PriceHour> day() {
      final start = DateTime.utc(2026, 11, 8, 23); // 00:00 in Amsterdam
      return [
        for (var i = 0; i < 24; i++)
          PriceHour(
              startUtc: start.add(Duration(hours: i)),
              endUtc: start.add(Duration(hours: i + 1)),
              mean: 10.0 * i,
              rank: PriceRank.normal),
      ];
    }

    Settings home() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        contract: const Contract(kind: ContractKind.dynamic),
        dynamicContract: true);

    for (final (lang, hour) in [
      (AppLanguage.fr, 10),
      (AppLanguage.de, 11),
      (AppLanguage.fr, 23),
    ]) {
      testWidgets('${lang.name} at $hour:20', (t) async {
        useLanguage(lang);
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await withClock(
            Clock.fixed(DateTime.utc(2026, 11, 9, hour - 1, 20)), () async {
          await t.pumpWidget(_app(SingleChildScrollView(
              child: PriceStrip(
                  settings: home(),
                  hours: day(),
                  isToday: true,
                  onFormulaChanged: () {}))));
        });
        final now = t.getRect(find.text(S.nuLabel));
        expect(now.right, lessThanOrEqualTo(360.5));
        for (final label in ['0', '6', '12', '18']) {
          for (final e in find.text(label).evaluate()) {
            final r = t.getRect(find.byWidget(e.widget));
            expect(r.overlaps(now), isFalse, reason: '$label over "now"');
          }
        }
        expect(t.takeException(), isNull);
      });
    }
  });

  group('#37 right to left', () {
    test('a step tip keeps its sign at the number', () {
      useLanguage(AppLanguage.ar);
      final tip = stepTip('−${S.duurKort(15)}');
      expect(tip, startsWith('\u2066−'));
      expect(tip, endsWith('\u2069'));
      // A compass name or a sentence stays as it is.
      expect(stepTip('abc 1'), 'abc 1');
      useLanguage(AppLanguage.nl);
      expect(stepTip('−15 min'), '−15 min');
    });

    test('"empty = 3 kW" keeps the number left of the unit', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        expect(Strings.of(l).leegIsAanname('3 kW'), contains('\u20663 kW\u2069'),
            reason: l.name);
      }
    });
  });

  group('#42 numbers', () {
    test('no trailing zero in a price per kWh', () {
      expect(perKwhText('EUR', 0.07), isNot(contains('0,070')));
      expect(perKwhText('EUR', 0.07), contains('0,07'));
      expect(perKwhText('EUR', 0.045), contains('0,045'));
      expect(perKwhText('EUR', 0.23), contains('0,23'));
      // The sum still adds up.
      expect(kwhTimes(1.5, 'EUR', 0.07, 0.105), isNot(contains('0,070')));
    });

    test('yesterday\'s expectation as the day line wrote it', () {
      final line = yesterdayCompareLine(expected: 16.3)!;
      expect(line, contains('16'));
      expect(line, isNot(contains('16,3')));
      expect(yesterdayCompareLine(expected: 9.97)!, isNot(contains('10,0')));
    });

    test('a percent never breaks from its number', () {
      // Languages that write "25 %" use a no-break space everywhere.
      final dir = Directory('lib/l10n');
      for (final f in dir.listSync().whereType<File>()) {
        if (!f.path.contains('strings_')) continue;
        // Code comments may write "30 %"; the texts may not.
        final text = f
            .readAsLinesSync()
            .where((l) => !l.trimLeft().startsWith('//'))
            .join('\n');
        expect(RegExp(r'[0-9}] %').hasMatch(text), isFalse, reason: f.path);
      }
    });
  });

  group('#38-#41 texts', () {
    test('the grey-day line names no laundry (et, fi)', () {
      expect(Strings.of(AppLanguage.et).bewaarDeWas, isNot(contains('pesu')));
      expect(Strings.of(AppLanguage.fi).bewaarDeWas, isNot(contains('pyykki')));
    });

    test('Dutch follows the word list', () {
      final nl = Strings.of(AppLanguage.nl);
      expect(nl.statusTimerNu, 'Zet nu de timer');
      expect(nl.voerOpbrengstIn, isNot(contains('invoeren')));
      expect(nl.frSeizoenUren, isNot(contains('daluren')));
      expect(nl.regelFeestdagen, isNot(contains('daltarief')));
      expect(nl.avondTeVer('Wasmachine'), isNot(contains('—')));
    });

    test('English: unlock, export, no "through" for dates', () {
      final en = Strings.of(AppLanguage.en);
      expect(en.pauzeTot('Mon 3 Nov'), isNot(contains('through')));
      expect(en.wegVanTot('a', 'b'), isNot(contains('through')));
      expect(en.koppelNieuwLabel, isNot(contains('Trial')));
      expect(en.controleNet, isNot(contains('fed back')));
    });

    test('the refund line puts the 14 days on the purchase', () {
      for (final l in [
        AppLanguage.es,
        AppLanguage.fr,
        AppLanguage.pt,
        AppLanguage.ptBR,
        AppLanguage.ro,
        AppLanguage.it,
        AppLanguage.pl,
      ]) {
        expect(Strings.of(l).koopGeldTerug, contains('14'), reason: l.name);
      }
      expect(Strings.of(AppLanguage.es).koopGeldTerug, contains('compra'));
      expect(Strings.of(AppLanguage.pl).koopGeldTerug, contains('zakupu'));
    });

    test('a loading line in every language', () {
      for (final l in AppLanguage.values) {
        expect(Strings.of(l).vandaagLaden, isNotEmpty, reason: l.name);
      }
    });
  });
}
