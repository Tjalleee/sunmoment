// From a month after the trial Today shows one calm line instead of the
// big purchase card; the card itself, with "gratis gebruiken", is one tap
// away.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _line = ValueKey('proef_voorbij_grijs');

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('30 days after the end, and only when it ended', () {
    final start = DateTime.utc(2027, 1, 1, 9);
    final a = Access(trialStartUtc: start, purchased: false);
    final end = a.trialEndUtc!;
    expect(a.trialLongOver(end), isFalse);
    expect(a.trialLongOver(end.add(const Duration(days: 29, hours: 23))),
        isFalse);
    expect(a.trialLongOver(end.add(const Duration(days: 30))), isTrue);
    final late = end.add(const Duration(days: 300));
    expect(Access(trialStartUtc: start, purchased: true).trialLongOver(late),
        isFalse);
    expect(
        Access(trialStartUtc: start, purchased: false, freeOnRequest: true)
            .trialLongOver(late),
        isFalse);
    expect(
        const Access(trialStartUtc: null, purchased: false, appleTrial: true)
            .trialLongOver(late),
        isFalse);
  });

  Future<void> pumpToday(WidgetTester t, int daysSinceStart,
      {double cloud = 1.0, bool panels = true}) async {
    await Access.startTrialIfNeeded(
        nowUtc:
            clock.now().toUtc().subtract(Duration(days: daysSinceStart)));
    t.view.physicalSize = const Size(1080, 5000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final now = roofToday();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'})
          ..hasPanels = panels
          ..contract = panels
              ? null
              : const Contract(
                  kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: [cloud, cloud]),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  final day = DateTime(2027, 3, 10);

  testWidgets('a sunny day a month later: the calm line; one tap to the '
      'whole card with the free way', (t) => atRoofTime(8, 0, date: day,
          () async {
        await pumpToday(t, 21 + 31);
        expect(find.byType(PaywallCard), findsNothing);
        expect(find.byKey(_line), findsOneWidget);
        expect(find.text(S.proefVoorbijTitel), findsOneWidget);
        await t.tap(find.descendant(
            of: find.byKey(_line), matching: find.text(S.volledigTitel)));
        for (var i = 0; i < 12; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(PaywallCard), findsOneWidget);
        expect(find.byKey(const ValueKey('gratis_vragen')), findsOneWidget);
      }));

  testWidgets('within the month: the big card, as before',
      (t) => atRoofTime(8, 0, date: day, () async {
            await pumpToday(t, 21 + 29);
            expect(find.byType(PaywallCard), findsOneWidget);
            expect(find.byKey(_line), findsNothing);
          }));

  testWidgets('without panels: the same calm line, the cheap hours stay',
      (t) => atRoofTime(8, 0, date: day, () async {
            await pumpToday(t, 21 + 31, panels: false);
            expect(find.byType(PaywallCard), findsNothing);
            expect(find.byKey(_line), findsOneWidget);
            expect(find.text(S.proefVoorbijGrijs), findsNothing);
          }));
}
