// Persona audit F3 (6 December 2026): § 14a EnWG Modul 3 (facts.json
// de-14a-time-variable-grid). The grid operator's cheap hours for a heat
// pump, wallbox or home battery differ per grid area (audit_bronnen §8:
// no central list), so there are no default hours: the user types them,
// next to a fixed price, without choosing a time-of-use contract. The
// other hours stay "normal", never "expensive".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show PriceRank;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';

Settings _home(
        {Country country = Country.de,
        ContractKind kind = ContractKind.single}) =>
    Settings(
        placeName: country == Country.de ? 'Frankfurt am Main' : 'Utrecht',
        country: country,
        lat: 50.1,
        lon: 8.7,
        hasPanels: true,
        contract: Contract(kind: kind));

const _night = [HourBlock(0, 6 * 60)];

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('offered in Germany with a fixed price, not elsewhere', () {
    expect(_home().gridHoursOffered, isTrue);
    expect(_home(kind: ContractKind.unknown).gridHoursOffered, isTrue);
    expect(_home(country: Country.nl).gridHoursOffered, isFalse);
    expect(_home(kind: ContractKind.timeOfUse).gridHoursOffered, isFalse,
        reason: 'own hours are already there');
    expect((_home(kind: ContractKind.dynamic)..dynamicContract = true)
            .gridHoursOffered,
        isFalse);
  });

  test('no default hours: without typed hours no schedule', () {
    expect(_home().gridCheapBlocks, isEmpty);
    expect(_home().tariffSchedule, isNull);
  });

  test('typed hours: cheap inside, normal outside (never expensive)', () {
    final s = _home()..gridCheapBlocks = _night;
    final t = s.tariffSchedule!;
    expect(t.bandAt(DateTime(2026, 12, 7, 3)), Band.offPeak);
    expect(t.bandAt(DateTime(2026, 12, 7, 18)), Band.mid);
    final q = tariffQuarters(t, DateTime(2026, 12, 7));
    expect(q.first.rank, PriceRank.cheap);
    expect(q.where((h) => h.rank == PriceRank.expensive), isEmpty);
  });

  test('not used in the Netherlands, nor next to own time-of-use hours', () {
    expect((_home(country: Country.nl)..gridCheapBlocks = _night)
        .tariffSchedule,
        isNull);
    final tou = _home(kind: ContractKind.timeOfUse)..gridCheapBlocks = _night;
    expect(tou.tariffSchedule, isNull, reason: 'no own blocks typed there');
  });

  test('stored and read back; bad blocks dropped', () {
    final s = _home()..gridCheapBlocks = _night;
    final j = s.toJson();
    expect(Settings.fromJson(j).gridCheapBlocks, _night);
    j['gridCheapBlocks'] = [
      {'from': 5, 'to': 5},
      'x'
    ];
    expect(Settings.fromJson(j).gridCheapBlocks, isEmpty);
    expect(_home().toJson().containsKey('gridCheapBlocks'), isFalse);
  });

  test('the texts in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.netUrenTitel, contains('14a'), reason: l.name);
      expect(S.netUrenUitleg, isNotEmpty, reason: l.name);
      expect(S.netUrenToevoegen, isNotEmpty, reason: l.name);
      expect(S.netUrenGeen, isNotEmpty, reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  testWidgets('the screen lists the typed hours and removes one', (t) async {
    final s = _home()..gridCheapBlocks = _night;
    var saved = 0;
    expect(gridHoursSummary(_home()), S.netUrenGeen);
    await t.pumpWidget(MaterialApp(
        home: GridHoursScreen(settings: s, save: () async => saved++)));
    expect(find.byKey(const ValueKey('net_uren_0')), findsOneWidget);
    expect(find.text(gridHoursSummary(s)), findsOneWidget);
    await t.tap(find.byType(IconButton));
    await t.pump();
    expect(s.gridCheapBlocks, isEmpty);
    expect(saved, 1);
    expect(find.byKey(const ValueKey('net_uren_toevoegen')), findsOneWidget);
  });

  testWidgets('each block\'s remove button names its hours', (t) async {
    final s = _home()..gridCheapBlocks = _night;
    await t.pumpWidget(MaterialApp(
        home: GridHoursScreen(settings: s, save: () async {})));
    final b = t.widget<IconButton>(find.byType(IconButton));
    expect(b.tooltip, '${S.weghalen}: ${gridHoursSummary(s)}');
  });

  // Group AP (round 7): with large text the dial, no longer the fields to
  // type in (their fixed height cut off "OK" from 130 % text).
  testWidgets('the two pickers say when cheap starts and ends; the dial with large text',
      (t) async {
    final s = _home();
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: GridHoursScreen(settings: s, save: () async {}))));
    // Below the grid company, once that row is there.
    await t.scrollUntilVisible(
        find.byKey(const ValueKey('net_uren_toevoegen')), 100);
    await t.ensureVisible(find.byKey(const ValueKey('net_uren_toevoegen')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('net_uren_toevoegen')));
    await t.pumpAndSettle();
    expect(find.text(S.goedkoopVan), findsOneWidget);
    expect(t.widget<TimePickerDialog>(find.byType(TimePickerDialog))
        .initialEntryMode, TimePickerEntryMode.dial);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text(S.goedkoopTot), findsOneWidget);
  });
}
