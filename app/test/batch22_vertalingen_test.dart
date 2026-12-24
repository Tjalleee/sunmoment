// Batch 22: the battery without panels, the Dutch amount with a balcony
// set, the year in "laatst gezien", the retry under missing prices and
// the place names in the housemate card.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

Settings _home() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'wasdroger'});

void main() {
  // 22.12.1, after the merge: a home battery without panels is still
  // asked (7.12.2: it charges from the grid), so it still counts.
  test('22.12.1: no panels, the home battery stays; back with panels', () {
    final s = _home()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    final before = s.homeBatterySpec;
    expect(before, isNotNull);
    s.hasPanels = false;
    expect(s.homeBatterySpec, before);
    expect(s.homeBatteryKwh, 10);
    s.hasPanels = true;
    expect(s.homeBatterySpec, before);
  });

  test('22.17.1: no Dutch roof amount with a balcony set', () {
    final lang = appLanguage.value;
    addTearDown(() => useLanguage(lang));
    useLanguage(AppLanguage.values.firstWhere((l) => l.languageCode == 'nl'));
    withClock(Clock.fixed(DateTime.utc(2026, 11, 3, 9)), () {
      expect(Country.nl.hasSavingsModel, isTrue);
      expect(S.besparingDelen(Country.nl, plugIn: true), isNull);
      final feit = S.besparingFeit(Country.nl, plugIn: true);
      expect(feit, isNot(contains('70')));
      expect(feit, isNot(contains('370')));
      expect(S.besparingFeit(Country.nl), S.besparingModel);
      expect(S.besparingDelen(Country.nl), isNotNull);
    });
  });

  test('22.16.1: another year shows its year', () {
    withClock(Clock.fixed(placeToUtc(DateTime(2027, 1, 5, 12))), () {
      final old = DateTime(2025, 12, 1, 9, 30);
      expect(sinceLabel(old), contains('2025'));
      final dec = DateTime(2026, 12, 16, 9, 30);
      expect(sinceLabel(dec), contains('2026'));
    });
    withClock(Clock.fixed(placeToUtc(DateTime(2026, 6, 20, 12))), () {
      expect(sinceLabel(DateTime(2026, 6, 10, 9, 30)), isNot(contains('2026')));
    });
  });

  test('22.15.1: place names isolated, the arrow outside', () {
    final ar = housemateChangeParts({
      'placeName': ['Utrecht', 'Zeist']
    }, rtl: true).single;
    expect(ar, contains('\u2068Utrecht\u2069 ← \u2068Zeist\u2069'));
    final nl = housemateChangeParts({
      'placeName': ['תל אביב', 'Zeist']
    }).single;
    expect(nl, contains('\u2068תל אביב\u2069 → \u2068Zeist\u2069'));
  });

  testWidgets('22.5.1: today\'s prices missing: "Opnieuw" fetches again',
      (t) async {
    var tries = 0;
    final s = Settings(
        country: Country.dk,
        placeName: 'København',
        lat: 55.7,
        lon: 12.6,
        hasPanels: false,
        contract: const Contract(kind: ContractKind.dynamic),
        timerMaxAheadHours: 24,
        timersConfirmed: true)
      ..dynamicContract = true;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: TariffDayCard(
              settings: s,
              day: DateTime(2026, 11, 3),
              isToday: true,
              onOpenPrices: () {},
              onRetryPrices: () => tries++),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('uurprijzen_nog_niet')), findsOneWidget);
    final retry = find.byKey(const ValueKey('uurprijzen_opnieuw'));
    expect(retry, findsOneWidget);
    await t.tap(retry);
    expect(tries, 1);
  });
}
