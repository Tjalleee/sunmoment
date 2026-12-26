// 23.8.1, 23.15.1, 23.15.2: screenreader steps through the price strip's
// hours; spoken labels use the language's own colon (S.veld).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart' show openPart;

List<PriceHour> _hours(DateTime start) => [
      for (var i = 0; i < 24; i++)
        PriceHour(
            startUtc: start.add(Duration(hours: i)),
            endUtc: start.add(Duration(hours: i + 1)),
            mean: i * 5.0,
            rank: i < 6 ? PriceRank.cheap : PriceRank.normal),
    ];

Widget _strip(List<PriceHour> h, {bool today = false}) => MaterialApp(
    home: Scaffold(
        body: PriceStrip(
            settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
            hours: h,
            isToday: today,
            onFormulaChanged: () {})));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
    priceStripHourTapEnabled = kPriceStripHourTap;
  });

  testWidgets('increase steps to the next hour, read once', (t) async {
    final sem = t.ensureSemantics();
    priceStripHourTapEnabled = true;
    await t.pumpWidget(_strip(_hours(DateTime.utc(2026, 11, 8, 23))));
    final node = t.getSemantics(find
        .ancestor(
            of: find.byKey(const ValueKey('stroomkaart_tik')),
            matching: find.byType(Semantics))
        .first);
    expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await t.pump();
    // From nothing picked (not today): the first hour.
    expect(t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur'))).data,
        contains('00:00'));
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur'))).data,
        contains('01:00'));
    // The phone reads the new value of the strip itself: a live line under
    // it read every step a second time.
    final live = t.getSemantics(find.byKey(const ValueKey('stroomkaart_uur')));
    expect(live.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
    sem.dispose();
  });

  testWidgets('"Nu" suffix with the Japanese colon', (t) async {
    useLanguage(AppLanguage.ja);
    final now = DateTime.now().toUtc();
    final start = DateTime.utc(now.year, now.month, now.day, now.hour)
        .subtract(const Duration(hours: 2));
    await t.pumpWidget(_strip(_hours(start), today: true));
    final f = find.bySemanticsLabel(RegExp('${S.nuLabel}：'));
    expect(f, findsOneWidget);
    expect(t.getSemantics(f).label, isNot(contains('${S.nuLabel}: ')));
  });

  for (final (lang, colon) in [(AppLanguage.fr, '\u00A0: '), (AppLanguage.ja, '：')]) {
    testWidgets('appliance times a week: ${lang.name} colon', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      useLanguage(lang);
      weekProposalOnTodayEnabled = true;
      addTearDown(() => weekProposalOnTodayEnabled = kWeekProposalOnToday);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine'});
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values)
            Locale(l.languageCode, l.countryCode)
        ],
        locale: Locale(lang.languageCode),
        home: SettingsScreen(settings: s),
      ));
      await t.pumpAndSettle();
      await openPart(t, 'groep3');
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('$colon\\d+×')), findsWidgets);
    });
  }
}
