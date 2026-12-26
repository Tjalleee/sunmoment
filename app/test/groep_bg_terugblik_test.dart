// A look back at the changes since the last release: American grammar, a
// tariff picked before it was split, typed grid hours before a picked grid
// fee begins, and the wait of a new outage.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_bg_terugblik_test.dart
import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/american_words.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'acties_2710_test.dart' as acties;

class _Line implements WeatherSource {
  bool online = true;
  int asked = 0;
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    asked++;
    if (!online) throw const SocketException('offline');
    return _sunny.forecast(latitude: latitude, longitude: longitude, days: 6);
  }
}

final _sunny = FakeWeatherSource(
    firstDayUtc: DateTime.utc(2027, 10, 26),
    cloudFactorPerDay: List.filled(6, 1.0));

void main() {
  test('American: "an outlet", never "a outlet"', () {
    expect(american('Plug it into a socket. A socket, the socket.'),
        'Plug it into an outlet. An outlet, the outlet.');
    final wrong = RegExp(r'\b[Aa] (outlet)|\b[Aa]n (line|vacation|program|'
        r'license|neighbor|color|favor|gray|canceled|kilometer|ZIP|stove|'
        r'dryer|marked)');
    for (final f in ['lib/l10n/strings_en.dart', 'lib/ui/faq_data.dart']) {
      for (final l in File(f).readAsLinesSync()) {
        expect(american(l), isNot(matches(wrong)));
      }
    }
  });

  test('Unitil in Massachusetts, picked before it had a rule of its own: '
      'the hours stay after the update', () {
    usePlaceZone('America/New_York');
    addTearDown(() => usePlaceZone(null));
    final old = Settings(
        country: Country.world,
        placeName: 'Boston',
        placeCc: 'US',
        placeAdm: 'US-MA',
        lat: 42.36,
        lon: -71.06,
        contract: const Contract(
            kind: ContractKind.timeOfUse, preset: 'us_unitil_tou'));
    withClock(Clock.fixed(DateTime.utc(2027, 1, 13, 15)), () {
      final j = old.toJson();
      expect(old.placeAdm, 'US-MA');
      final s = Settings.fromJson(j);
      expect(s.tariffSchedule?.preset?.id, 'us_unitil_ma');
    });
  });

  group('a grid fee picked before it begins', () {
    setUp(() {
      usePlaceZone('Europe/Berlin');
      useLanguage(AppLanguage.nl);
    });
    tearDown(() => usePlaceZone(null));
    Settings home() => Settings(
        placeName: 'Berlin',
        country: Country.de,
        lat: 52.5,
        lon: 13.4,
        hasPanels: true,
        contract: Contract(kind: ContractKind.single))
      ..gridCheapBlocks = const [HourBlock(12 * 60, 13 * 60)]
      ..gridFeeId = 'de_m3_berlin';
    T on<T>(DateTime wall, T Function() body) =>
        withClock(Clock.fixed(placeToUtc(wall)), body);

    test('the typed hours count until then', () {
      on(DateTime(2026, 12, 26, 9), () {
        final t = home().tariffSchedule;
        expect(t, isNotNull);
        expect(t!.bandAt(DateTime(2026, 12, 26, 12)), Band.offPeak);
        expect(t.bandAt(DateTime(2026, 12, 26, 3)), Band.mid);
      });
      // The plan of New Year's Day, made the day before, is on the new fee.
      on(DateTime(2026, 12, 31, 20), () {
        final t = home().tariffSchedule!;
        expect(t.bandAt(DateTime(2027, 1, 1, 3)), Band.offPeak);
        expect(t.bandAt(DateTime(2027, 1, 1, 12)), Band.mid);
      });
    });

    testWidgets('and stay on the screen', (t) async {
      await on(DateTime(2026, 12, 26, 9), () async {
        await t.pumpWidget(MaterialApp(
            home: GridHoursScreen(settings: home(), save: () async {})));
        expect(find.byKey(const ValueKey('net_uren_vanaf')), findsOneWidget);
        expect(find.byKey(const ValueKey('net_uren_0')), findsOneWidget);
      });
      await on(DateTime(2027, 1, 13, 9), () async {
        await t.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: GridHoursScreen(settings: home(), save: () async {})));
        expect(find.byKey(const ValueKey('net_uren_0')), findsNothing);
      });
    });
  });

  testWidgets('a second outage: again after a minute, not a quarter',
      (t) async {
    var now = acties.at(9, 0);
    await withClock(Clock(() => now), () async {
      await acties.setUpPhone();
      resetForecastFetch();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = acties.settings();
      final line = _Line()..online = false;
      await t.runAsync(() async {
        await s.save();
        await Access.startTrialIfNeeded();
        await ForecastCache(
                fetchedUtc: now.subtract(const Duration(hours: 5)),
                lat: s.lat,
                lon: s.lon,
                steps: await _sunny.forecast(
                    latitude: s.lat, longitude: s.lon, days: 6))
            .save();
      });
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(settings: s, weather: line),
      ));
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      Future<void> minutes(int n) async {
        for (var i = 0; i < n; i++) {
          now = now.add(const Duration(minutes: 1));
          await t.pump(const Duration(minutes: 1));
          await settle();
        }
      }

      Future<void> pull() async {
        await t
            .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
            .onRefresh();
      }

      await settle();
      await minutes(17);
      // The user pulls once the network is back.
      line.online = true;
      unawaited(pull());
      await settle();
      expect(find.textContaining('Geen verbinding'), findsNothing);
      await minutes(5);
      // Half an hour later the network is gone again.
      line.online = false;
      unawaited(pull());
      await settle();
      expect(find.textContaining('Geen verbinding'), findsOneWidget);
      final asked = line.asked;
      await minutes(3);
      expect(line.asked, greaterThan(asked));
      await t.pumpWidget(const SizedBox());
    });
  });
}
