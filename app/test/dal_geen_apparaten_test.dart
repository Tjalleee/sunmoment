// Without panels and without appliances, on a day/night contract: Today
// says there are no appliances yet, with "Apparaten kiezen", not "no
// cheap moment".
//
//   cd app && TZ=Europe/Amsterdam flutter test test/dal_geen_apparaten_test.dart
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
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show TariffDayCard;

import 'helpers_clock.dart';

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('no panels, cheap hours, no appliances, the car on',
      (t) => atRoofTime(8, 0, () async {
            t.view.physicalSize = const Size(1080, 6000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            final s = Settings(
                country: Country.nl,
                placeName: 'Utrecht',
                lat: 52.1,
                lon: 5.1,
                hasPanels: false,
                applianceIds: <String>{},
                evPhases: 1,
                evKwh: 20)
              ..contract = const Contract(
                  kind: ContractKind.timeOfUse,
                  blocks: [HourBlock(22 * 60, 6 * 60)]);
            final now = roofToday();
            await t.pumpWidget(MaterialApp(
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: const [Locale('nl')],
              locale: const Locale('nl'),
              home: TodayScreen(
                settings: s,
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                    cloudFactorPerDay: List.filled(5, 1.0)),
              ),
            ));
            for (var i = 0; i < 6; i++) {
              await t.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 30)));
              await t.pump(const Duration(milliseconds: 50));
            }
            expect(find.byType(TariffDayCard), findsOneWidget);
            final card = find.byType(TariffDayCard);
            expect(
                find.descendant(
                    of: card,
                    matching:
                        find.byKey(const ValueKey('dal_geen_apparaten'))),
                findsOneWidget);
            expect(
                find.descendant(
                    of: card, matching: find.text(S.apparatenKiezen)),
                findsOneWidget);
            expect(find.text(S.geenGoedkoopMoment), findsNothing);
          }));
}
