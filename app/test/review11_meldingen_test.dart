// Review 11 (December 2026): the morning message on the price when the
// sun is no use today, "Vandaag niet (alle)" on iOS, and the house name
// isolated in a right-to-left title.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'kern_2610_test.dart' as k;

DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2027, 6, day, h, m);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('11.6.1: a grey day with cheap hours', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('with a day/night contract: a message on the price', () async {
      await k.setUpNotifications();
      final s = k.settings()
        ..country = Country.nl
        ..contract =
            const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
      expect(s.tariffSchedule, isNotNull);
      await k.plan(s, d(15, 17, 50), clouds: List.filled(10, 0.0));
      expect(k.scheduled(1), hasLength(1));
    });

    test('without a price contract: no message, as before', () async {
      await k.setUpNotifications();
      await k.plan(k.settings(), d(15, 17, 50), clouds: List.filled(10, 0.0));
      expect(k.scheduled(1), isEmpty);
    });
  });

  group('11.8.1: iOS "Vandaag niet"', () {
    String skipLabel(String id) => darwinCategory(id)!
        .actions
        .singleWhere((a) => a.identifier == skipActionId)
        .title;

    test('more runs: (alle)', () {
      expect(skipLabel('sm|wasmachine:t|vaatwasser:a|!n'), S.vandaagNietAlle);
    });

    test('one run, also with "Ongedaan maken"', () {
      expect(skipLabel('sm|wasmachine:t|!n'), S.vandaagNiet);
      expect(skipLabel('sm|wasmachine:t|!n|vaatwasser:u'), S.vandaagNiet);
    });
  });

  group('11.20.1: the house name in a right-to-left title', () {
    test('a Latin name is isolated, an Arabic one stays as typed', () {
      useLanguage(AppLanguage.ar);
      expect(S.titelMetHuis('العنوان', 'Huis 2'),
          contains('\u2068Huis 2\u2069'));
      expect(S.titelMetHuis('العنوان', 'بيت'), endsWith(' · بيت'));
      useLanguage(AppLanguage.he);
      expect(S.titelMetHuis('כותרת', 'Huis 2'),
          contains('\u2068Huis 2\u2069'));
    });
  });
}
