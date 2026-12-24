// The owner's feedback of 7 November 2026: off-grid, no second battery
// question or home-battery hint, and the battery not counted twice; the
// "someone home" info explains the base load with the app's own numbers;
// "bewaar de was" only for 0.2 kWh more (simulatie_0611b_test.dart).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart' show baseLoadKw;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart';

Settings _home({OffGrid? offGrid, BatteryKind battery = BatteryKind.none}) =>
    Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})
      ..offGrid = offGrid
      ..battery = battery;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      home: home,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('off-grid: the battery once', () {
    for (final offGrid in [false, true]) {
      testWidgets(
          'Settings ${offGrid ? 'hide' : 'show'} the battery question '
          '${offGrid ? 'off-grid' : 'on the grid'}', (t) async {
        t.view.physicalSize = const Size(800, 3000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = _home(
            offGrid: offGrid ? const OffGrid() : null,
            battery: BatteryKind.home);
        await t.pumpWidget(_app(SettingsScreen(settings: s)));
        await t.pumpAndSettle();
        await openSettingsGroups(t);
        await t.pumpAndSettle();
        expect(find.text(S.batterijVraag, skipOffstage: false),
            offGrid ? findsNothing : findsOneWidget);
        // The off-grid battery itself stays (its group only off-grid,
        // since 7 November 2026).
        expect(find.byKey(const ValueKey('groep_offgrid')),
            offGrid ? findsOneWidget : findsNothing);
      });
    }

    test('an old home-battery answer changes nothing off-grid', () {
      const og = OffGrid(batteryKwh: 10);
      final none = _home(offGrid: og);
      final home = _home(offGrid: og, battery: BatteryKind.both);
      expect(honestSunPlan(home), honestSunPlan(none));
      expect(home.planContext().sunShares, none.planContext().sunShares);
    });

    testWidgets('Weetjes: no home-battery facts off-grid', (t) async {
      // Tall enough to build every card.
      t.view.physicalSize = const Size(800, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final title = S.weetjes(Country.nl)[4].$1;
      expect(title, contains('thuisbatterij'));
      await t.pumpWidget(_app(const WeetjesScreen(country: Country.nl)));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text(title), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
      await t.pumpWidget(
          _app(const WeetjesScreen(
              key: ValueKey('og'), country: Country.nl, offGrid: true)));
      await t.pumpAndSettle();
      expect(find.text(title, skipOffstage: false), findsNothing);
      // The other facts stay.
      expect(find.text(S.weetjes(Country.nl)[0].$1, skipOffstage: false),
          findsOneWidget);
      // At least one home-battery fact in each of these countries, each
      // marked (27 Nov: Luxembourg has two, the sum and the Klimabonus).
      for (final c in [
        Country.nl, Country.be, Country.de, Country.at, Country.ch,
        Country.li, Country.lu,
      ]) {
        final facts = S.weetjes(c);
        final info = weetjesInfo(c);
        final marked = [
          for (var i = 0; i < info.length; i++)
            if (info[i].homeBattery) facts[i].$1,
        ];
        expect(marked, isNotEmpty, reason: '$c');
        for (final m in marked) {
          expect(m.toLowerCase(), contains('batterij'), reason: '$c');
        }
      }
    });
  });

  group('"someone home": the base load explained', () {
    test('the numbers are the plan\'s', () {
      expect(baseLoadKw(someoneHome: true), 0.4);
      expect(baseLoadKw(someoneHome: false), 0.25);
    });

    test('every language names the fridge-and-router use with 400 and 250 W',
        () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).infoThuis;
        // "400 watt", "400W" in Japanese, "400 de wați" in Romanian.
        expect(t, contains(RegExp('400( |W| de)')), reason: l.name);
        expect(t, contains(RegExp('250( |W| de)')), reason: l.name);
      }
      expect(S.infoThuis, contains('koelkast, router'));
      expect(Strings.of(AppLanguage.en).infoThuis,
          contains('fridge, router'));
    });
  });
}
