// Review 21, second round (area "Uitleg Waarom?, FAQ, regelboek en
// aannames"): the assumption rows per appliance and for a battery without
// panels, the rule book with rules too old to show, a link that does not
// open, and the FAQ's iPhone refund without a term.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/review21_uitleg2_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/sun_gain.dart' show kOrdinaryFromHour, kOrdinaryUntilHour, kWasherRunKwh;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/open_link.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/why_text.dart' show hourText;

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
  });

  group('21.6.1 / 21.18.1 dryer kWh', () {
    test('a row with a dryer, as the planner counts it', () {
      final s = _home()
        ..applianceIds = {Appliance.washer.id, Appliance.dryer.id};
      final kwh = S.decimal(s.planContext().runKwh(Appliance.dryer.id),
          digits: 2);
      final row =
          assumptionRows(s).firstWhere((r) => r.text == S.kwhDroger(kwh));
      expect(row.own, isFalse);
      expect(row.where, S.grpApparaten);
      s.dryerRunKwh = 2.4;
      expect(
          assumptionRows(s)
              .firstWhere(
                  (r) => r.text == S.kwhDroger(S.decimal(2.4, digits: 2)))
              .own,
          isTrue);
    });
    test('no row without a dryer', () {
      final s = _home()..applianceIds = {Appliance.washer.id};
      expect(assumptionRows(s).any((r) => r.text.contains('droger')),
          isFalse);
    });
  });

  test('21.12.1 / 21.18.2 no kWh per wash without a washing machine', () {
    final s = _home()..applianceIds = {Appliance.dishwasher.id};
    final wash = S.kwhUitleg(S.decimal(kWasherRunKwh, digits: 2));
    expect(assumptionRows(s).any((r) => r.text == wash), isFalse);
    s.applianceIds = {Appliance.washer.id};
    expect(assumptionRows(s).any((r) => r.text == wash), isTrue);
  });

  test('21.12.2 the battery saving line also without panels', () {
    final s = _home()
      ..hasPanels = false
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    expect(s.estimateBattery, isNotNull);
    final rows = assumptionRows(s).map((r) => r.text).toList();
    expect(
        rows,
        contains(S.accuBesparing(
            hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour))));
    expect(rows, isNot(contains(S.zonVergelijk)));
    final panels = _home();
    expect(assumptionRows(panels).map((r) => r.text),
        contains(S.zonVergelijk));
  });

  testWidgets('21.16.1 rules too old to show are no "no rules"', (t) async {
    debugIgnoreShelfLife = false;
    addTearDown(() => debugIgnoreShelfLife = true);
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = Settings(
        placeName: 'Luxembourg', lat: 49.61, lon: 6.13, country: Country.lu);
    await withClock(Clock.fixed(DateTime.utc(2045, 6, 1, 11)), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: RulesScreen(settings: s),
      ));
      await t.pumpAndSettle();
    });
    expect(find.text(S.regelsVerouderd), findsOneWidget);
    expect(find.text(S.regelsGeen), findsNothing);
  });

  testWidgets('21.5.1 a link that does not open goes to the clipboard',
      (t) async {
    final copied = <String>[];
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    final before = openLinkForTest;
    openLinkForTest = (_) async => false;
    addTearDown(() => openLinkForTest = before);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
            builder: (context) => TextButton(
                onPressed: () => openOrCopy(context, 'https://example.org/a'),
                child: const Text('bron'))),
      ),
    ));
    await t.tap(find.text('bron'));
    await t.pump();
    expect(copied, ['https://example.org/a']);
    expect(find.text(S.linkNietOpen), findsOneWidget);
  });

  test('21.7.1 the FAQ names no term for iPhone, in any language', () {
    final today = DateTime(2026, 12, 11);
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final l = faqFor(lang, today: today, country: Country.nl);
      final cost = l
          .expand((q) => q.$2)
          .firstWhere((a) => a.contains('reportaproblem'));
      final at = cost.indexOf('reportaproblem');
      final dot = cost.lastIndexOf('. ', at);
      final ja = cost.lastIndexOf('。', at);
      final ios = cost.substring((dot > ja ? dot : ja) + 1);
      expect(ios, isNot(contains('14')), reason: lang.name);
    }
  });
}
