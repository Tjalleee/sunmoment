// Today tries again by itself while it says there is no connection, less
// and less often, and shows the new forecast without a tap.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_al_verbinding_test.dart
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

import 'acties_2710_test.dart' as acties;

class _Line implements WeatherSource {
  bool online = false;
  int asked = 0;
  final inner = FakeWeatherSource(
      firstDayUtc: DateTime.utc(2027, 10, 26),
      cloudFactorPerDay: List.filled(6, 1.0));
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    asked++;
    if (!online) throw const SocketException('offline');
    return inner.forecast(latitude: latitude, longitude: longitude, days: 6);
  }
}

void main() {
  test('the wait grows from 1 to 15 minutes', () {
    expect([for (var i = 0; i < 6; i++) offlineRetryWait(i).inMinutes],
        [1, 2, 4, 8, 15, 15]);
    expect(offlineRetryWait(-1).inMinutes, 1);
  });

  testWidgets('back online: the forecast comes without a tap', (t) async {
    var now = acties.at(9, 0);
    await withClock(Clock(() => now), () async {
      await acties.setUpPhone();
      resetForecastFetch();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = acties.settings();
      final line = _Line();
      await t.runAsync(() async {
        await s.save();
        await Access.startTrialIfNeeded();
        await ForecastCache(
                fetchedUtc: now.subtract(const Duration(hours: 5)),
                lat: s.lat,
                lon: s.lon,
                steps: await line.inner
                    .forecast(latitude: s.lat, longitude: s.lon, days: 6))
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

      Future<void> minute() async {
        now = now.add(const Duration(minutes: 1));
        await t.pump(const Duration(minutes: 1));
        await settle();
      }

      await settle();
      expect(find.textContaining('Geen verbinding'), findsOneWidget);
      expect(line.asked, 1);
      // Tries after 1, then 2, then 4 minutes: three in seven minutes.
      for (var i = 0; i < 8; i++) {
        await minute();
      }
      expect(line.asked, inInclusiveRange(3, 4));
      line.online = true;
      for (var i = 0; i < 9; i++) {
        await minute();
      }
      expect(find.textContaining('Geen verbinding'), findsNothing);
      // Online again: no more tries within the half hour.
      final asked = line.asked;
      for (var i = 0; i < 5; i++) {
        await minute();
      }
      expect(line.asked, asked);
      await t.pumpWidget(const SizedBox());
    });
  });
}
