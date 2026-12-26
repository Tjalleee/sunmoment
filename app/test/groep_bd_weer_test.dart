// Weather answers that are only half there, late or from another day: a
// good forecast of before is not lost to them.
import 'dart:io' show HttpDate;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

class _Answers implements WeatherSource {
  Future<List<WeatherStep>> Function() answer;
  int asked = 0;
  _Answers(this.answer);
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) {
    asked++;
    return answer();
  }
}

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'washer'},
    timersConfirmed: true);

Future<List<WeatherStep>> _whole() =>
    FakeWeatherSource(firstDayUtc: DateTime.utc(2027, 6, 15))
        .forecast(latitude: 52.1, longitude: 5.1, days: 4);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetForecastFetch();
    debugResetPhoneClock();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    debugForecastSource = null;
    debugResetPhoneClock();
    usePlaceZone(null);
  });

  final morning = DateTime.utc(2027, 6, 15, 7);
  final today = DateTime(2027, 6, 15), tomorrow = DateTime(2027, 6, 16);
  bool covers(List<WeatherStep> s, DateTime d) =>
      coversDaylight(groupByLocalDay(s)[d] ?? const [], d);

  group('half an answer does not replace a whole forecast', () {
    late _Answers src;
    Future<FetchedForecast> fetchAt(Duration later) {
      resetForecastFetch(); // as the background isolate: only what is kept
      return withClock(
          Clock.fixed(morning.add(later)), () => fetchForecast(_utrecht()));
    }

    setUp(() async {
      debugForecastSource = (_) => src;
      src = _Answers(_whole);
      final first = await fetchAt(Duration.zero);
      expect(covers(first.steps, tomorrow), isTrue);
    });

    test('it ends tonight: tomorrow stays, as old as it is', () async {
      src.answer = () async => [
            for (final s in await _whole())
              if (s.startUtc.isBefore(DateTime.utc(2027, 6, 15, 20))) s
          ];
      final f = await fetchAt(const Duration(hours: 2));
      expect(covers(f.steps, today), isTrue);
      expect(covers(f.steps, tomorrow), isTrue);
      expect(f.fetchedUtc, morning, reason: 'not passed off as new');
      expect(f.staleSinceUtc, isNull);
      final kept = await withClock(
          Clock.fixed(morning.add(const Duration(hours: 2))),
          ForecastCache.load);
      expect(covers(kept!.steps, tomorrow), isTrue);
      expect(kept.fetchedUtc, morning);
      // Each hour once.
      expect({for (final s in f.steps) s.startUtc}, hasLength(f.steps.length));
    });

    test('a hole around noon, a day and a half later: marked as old',
        () async {
      src.answer = () async => [
            for (final s in await _whole())
              if (s.startUtc.day != 16 || s.startUtc.hour < 9 ||
                  s.startUtc.hour > 14)
                s
          ];
      final f = await fetchAt(const Duration(hours: 24));
      expect(covers(f.steps, tomorrow), isTrue);
      expect(f.staleSinceUtc, isNull);
      final late = await fetchAt(const Duration(hours: 31));
      // 14:00 on the 16th: the hole is still ahead, the kept one is old.
      expect(late.staleSinceUtc, morning);
    });

    test('an empty answer: the kept forecast', () async {
      src.answer = () async => [];
      final f = await fetchAt(const Duration(hours: 2));
      expect(covers(f.steps, today), isTrue);
      expect(f.fetchedUtc, morning);
    });

    test('a kept one of more than three days is not used', () async {
      src.answer = () async => [];
      final f = await fetchAt(const Duration(hours: 73));
      expect(f.steps, isEmpty);
    });

    test('a whole answer is new', () async {
      final f = await fetchAt(const Duration(hours: 2));
      expect(f.fetchedUtc, morning.add(const Duration(hours: 2)));
    });
  });

  testWidgets('the clock note goes once the clock was set right', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    var wrongBy = const Duration(hours: 2);
    var now = morning.subtract(wrongBy);
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    void state(AppLifecycleState s) =>
        t.binding.handleAppLifecycleStateChanged(s);
    await withClock(Clock(() => now), () async {
      await Access.startTrialIfNeeded();
      final src = _Answers(() {
        notePhoneClock(HttpDate.format(now.add(wrongBy)), now);
        return _whole();
      });
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(settings: _utrecht(), weather: src)));
      await settle();
      expect(find.text(S.telefoonKlokFout), findsOneWidget);
      // To the phone's settings; the time is set right (some minutes on).
      state(AppLifecycleState.inactive);
      now = morning.subtract(const Duration(hours: 2, minutes: -12));
      wrongBy = Duration.zero;
      state(AppLifecycleState.resumed);
      await settle();
      expect(find.text(S.telefoonKlokFout), findsNothing);
      final asked = src.asked;
      // A right clock: coming back asks nothing extra.
      state(AppLifecycleState.inactive);
      state(AppLifecycleState.resumed);
      await settle();
      expect(src.asked, asked);
      await t.pumpWidget(const SizedBox());
    });
  });
}
