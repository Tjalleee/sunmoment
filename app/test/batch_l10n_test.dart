// Batch l10n of the hundred perspectives (internal notes
// honderd-perspectieven-2026-11/batch-l10n.json): P002-2, P007-1, P007-3,
// P029-3 and P043-1.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/flex_card.dart';

Settings _home({Contract? contract, bool dynamicContract = false}) =>
    Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      country: Country.nl,
      contract: contract,
      dynamicContract: dynamicContract,
    );

int _longestSentence(String text) => text
    .split(RegExp(r'(?<=[.!?:;])\s+'))
    .map((s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length)
    .fold(0, max);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('P007-3: the boiler in low-sun weeks follows the contract', () {
    test('fixed cheap hours: those hours', () {
      final s = _home(
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      expect(s.tariffSchedule, isNotNull);
      expect(boilerTimeFor(s), BoilerTime.cheapHours);
    });

    test('one price all day: the hour does not change the bill', () {
      final s = _home(contract: const Contract(kind: ContractKind.single));
      expect(boilerTimeFor(s), BoilerTime.onePrice);
    });

    test('unknown contract or hourly prices: the night, as before', () {
      expect(boilerTimeFor(_home()), BoilerTime.night);
      expect(
          boilerTimeFor(_home(
              contract: const Contract(kind: ContractKind.unknown))),
          BoilerTime.night);
      expect(
          boilerTimeFor(_home(
              contract: const Contract(kind: ContractKind.dynamic),
              dynamicContract: true)),
          BoilerTime.night);
    });

    test('Dutch texts no longer name the night outside the night case', () {
      useLanguage(AppLanguage.nl);
      for (final t in [
        S.boilerKlokSeizoenDal,
        S.boilerKlokSeizoenEenPrijs,
        S.boilerVoetDal,
        S.boilerVoetEenPrijs,
      ]) {
        expect(t, isNot(contains('nacht')), reason: t);
        expect(t, startsWith(t.contains('°C') ? 'Te weinig' : 'Boiler:'));
      }
      expect(S.boilerVoetDal, contains('60'));
      expect(S.boilerVoetEenPrijs, contains('60'));
    });
  });

  group('every language has the new texts, in its own words', () {
    for (final l in AppLanguage.values) {
      test(l.name, () {
        useLanguage(l);
        final en = Strings.of(AppLanguage.en);
        final texts = {
          'proefEenRegelZon': (S.proefEenRegelZon(21), en.proefEenRegelZon(21)),
          'welkomAuto': (S.welkomAuto, en.welkomAuto),
          'boilerKlokSeizoenDal':
              (S.boilerKlokSeizoenDal, en.boilerKlokSeizoenDal),
          'boilerKlokSeizoenEenPrijs':
              (S.boilerKlokSeizoenEenPrijs, en.boilerKlokSeizoenEenPrijs),
          'boilerVoetDal': (S.boilerVoetDal, en.boilerVoetDal),
          'boilerVoetEenPrijs': (S.boilerVoetEenPrijs, en.boilerVoetEenPrijs),
          'anderBalkonVraag': (S.anderBalkonVraag, en.anderBalkonVraag),
          'anderBalkonJa': (S.anderBalkonJa, en.anderBalkonJa),
          'anderDakUitleg': (
            S.anderDakUitleg('Zwolle', balkon: false),
            en.anderDakUitleg('Zwolle', balkon: false)
          ),
          'anderDakUitleg balkon': (
            S.anderDakUitleg('Zwolle', balkon: true),
            en.anderDakUitleg('Zwolle', balkon: true)
          ),
          'geenAankoop': (S.geenAankoop, en.geenAankoop),
          'boilerBalkonDal': (S.boilerBalkonDal, en.boilerBalkonDal),
          'boilerBalkonEenPrijs':
              (S.boilerBalkonEenPrijs, en.boilerBalkonEenPrijs),
          'boilerBalkonNacht': (S.boilerBalkonNacht, en.boilerBalkonNacht),
          'warmtepompBoilerVoet':
              (S.warmtepompBoilerVoet, en.warmtepompBoilerVoet),
        };
        for (final e in texts.entries) {
          final (own, english) = e.value;
          expect(own.trim(), isNotEmpty, reason: e.key);
          expect(own, isNot(contains(r'$')), reason: e.key);
          if (l != AppLanguage.en) {
            expect(own, isNot(english), reason: '${l.name} ${e.key}');
          }
        }
        expect(S.proefEenRegelZon(21), contains('21'));
        expect(S.anderDakUitleg('Zwolle', balkon: false), contains('Zwolle'));
        expect(S.anderDakUitleg('Zwolle', balkon: true), contains('Zwolle'));
        expect(S.anderDakUitleg('Zwolle', balkon: true),
            isNot(S.anderDakUitleg('Zwolle', balkon: false)));
        // 6.9.2: the hours field shows the unit of [duurKort].
        expect(S.uurEenheid.trim(), isNotEmpty);
        expect(S.duurKort(60), contains(S.uurEenheid));
        // P043-1: the Android message names the way out: the Play Store.
        expect(S.geenAankoop, contains('Google'));
        expect(S.geenAankoop, contains('Play'));
      });
    }
  });

  test('Dutch: the new texts stay B1 (no sentence over 20 words)', () {
    useLanguage(AppLanguage.nl);
    final lines = {
      'proefEenRegelZon': S.proefEenRegelZon(21),
      'welkomAuto': S.welkomAuto,
      'boilerKlokSeizoenDal': S.boilerKlokSeizoenDal,
      'boilerKlokSeizoenEenPrijs': S.boilerKlokSeizoenEenPrijs,
      'boilerVoetDal': S.boilerVoetDal,
      'boilerVoetEenPrijs': S.boilerVoetEenPrijs,
      'anderDakUitleg': S.anderDakUitleg('Zwolle', balkon: false),
      'anderDakUitleg balkon': S.anderDakUitleg('Zwolle', balkon: true),
      'geenAankoop': S.geenAankoop,
      'boilerBalkonDal': S.boilerBalkonDal,
      'boilerBalkonEenPrijs': S.boilerBalkonEenPrijs,
      'boilerBalkonNacht': S.boilerBalkonNacht,
      'warmtepompBoilerVoet': S.warmtepompBoilerVoet,
    };
    final long = [
      for (final e in lines.entries)
        if (_longestSentence(e.value) > 20)
          '${e.key}: ${_longestSentence(e.value)} words'
    ];
    expect(long, isEmpty, reason: long.join('\n'));
  });

  test('P002-2: the Android line with panels says what stays free', () {
    useLanguage(AppLanguage.nl);
    expect(S.proefEenRegelZon(21), contains('zonnigste moment'));
    expect(S.proefEenRegelZon(21), contains('één keer'));
  });
}
