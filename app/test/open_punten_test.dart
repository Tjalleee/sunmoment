// Open-points round (16 Nov 2026): backlog "bouwen nu" items, the
// competitor checks and the small open points of cycle 2 rounds 6/7.
// See internal notes.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';

void main() {
  group('H1 CSV: a field cannot become a spreadsheet formula', () {
    test('=, +, -, @, tab and CR at the start get an apostrophe', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine'});
      const names = {
        'a': '=HYPERLINK("x","y")',
        'b': '+1+2',
        'c': '-3',
        'd': '@SUM(A1)',
        'e': '\tpomp',
        'f': 'Pomp = groot',
      };
      final shift = ShiftLog([
        for (final id in names.keys) ShiftEntry('2026-11-03', id, 1.0),
      ]);
      final csv = runsCsv(
          settings: s,
          sun: SunLog(const [], null, null, null, null, null, null),
          shift: shift,
          nameOf: (id) => names[id] ?? id);
      final lines = csv.trimRight().split('\r\n').sublist(1);
      // GROUP-X (angle 239): the last column is the start (none here).
      expect(lines, [
        '2026-11-03,"\'=HYPERLINK(""x"",""y"")",1.00,,,cheap,',
        "2026-11-03,'+1+2,1.00,,,cheap,",
        "2026-11-03,'-3,1.00,,,cheap,",
        "2026-11-03,'@SUM(A1),1.00,,,cheap,",
        "2026-11-03,'\tpomp,1.00,,,cheap,",
        // Only the first character counts: a name with "=" later is fine.
        '2026-11-03,Pomp = groot,1.00,,,cheap,',
      ]);
    });
  });

  group('the file picker says when a picked file cannot be used', () {
    const channel = MethodChannel('app.sunmoment/system');
    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    Future<void> pick(WidgetTester t, Object? Function() answer) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (c) async {
        if (c.method == 'pickTextFile') return answer();
        return null;
      });
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () =>
                          openPhoneMoveFile(context, onDone: (_) {}),
                      child: const Text('open'))))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    testWidgets('too big, unreadable or not text: one calm line',
        (t) async {
      await pick(t, () => throw PlatformException(code: 'unreadable'));
      expect(find.text(S.verhuisFoutOnleesbaar), findsOneWidget);
    });

    testWidgets('cancelled: nothing to say', (t) async {
      await pick(t, () => null);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('read, but not a SunMoment file: the old line', (t) async {
      await pick(t, () => 'hello');
      expect(find.text(S.verhuisFoutGeenBestand), findsOneWidget);
    });

    test('every language has the line', () {
      for (final l in AppLanguage.values) {
        final text = Strings.of(l).verhuisFoutOnleesbaar;
        expect(text.trim(), isNotEmpty, reason: l.name);
        if (l != AppLanguage.en) {
          expect(text, isNot(Strings.of(AppLanguage.en).verhuisFoutOnleesbaar),
              reason: l.name);
        }
      }
    });
  });

  test('world places: a read fault is logged, not thrown, and tried again',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final old = debugWorldAssetLoader;
    addTearDown(() {
      debugWorldAssetLoader = old;
      debugSetPlacesWorld(const []);
    });
    debugSetPlacesWorld(const []);
    var fail = true;
    debugWorldAssetLoader = (path) async {
      if (fail) throw const FormatException('broken');
      return ByteData.sublistView(File(path).readAsBytesSync());
    };
    await loadWorldPlaces();
    expect(placesWorld, isEmpty);
    expect((await recentErrors()).any((l) => l.contains('places.world')),
        isTrue);
    fail = false;
    await loadWorldPlaces();
    expect(placesWorld, isNotEmpty, reason: 'read again');
  });

  // kernflow open question: the Danish grid tariff (17–21 h) and the
  // hourly price the app shows. See the doc for the whole trace.
  group('Denmark: the grid tariff in the hourly price', () {
    setUp(() => usePlaceZone('Europe/Copenhagen'));
    tearDown(() => usePlaceZone(null));
    DayPrices day() => DayPrices(
        zone: 'DK1',
        day: '2026-11-16',
        startUtc: placeToUtc(DateTime(2026, 11, 16)),
        step: const Duration(hours: 1),
        prices: [for (var h = 0; h < 24; h++) 100.0]);

    test('no grid company: 17–21 is dear, the cost is the exchange price',
        () {
      final hours = rankHours(day());
      for (final h in hours) {
        final at = placeTime(h.startUtc).hour;
        expect(h.tariffPeak, at >= 17 && at < 21, reason: '$at');
        expect(h.costValue, isNull);
        expect(h.cost, 100.0);
      }
      expect(hours.where((h) => h.rank == PriceRank.expensive), hasLength(4));
    });

    test('a grid company: its tariff of each hour is in the cost', () {
      final hours = rankHours(day(),
          gridEurMwh: (u) => placeTime(u).hour >= 17 && placeTime(u).hour < 21
              ? 80.0
              : 20.0);
      for (final h in hours) {
        final at = placeTime(h.startUtc).hour;
        expect(h.tariffPeak, isFalse);
        expect(h.cost, at >= 17 && at < 21 ? 180.0 : 120.0, reason: '$at');
      }
    });
  });
}
