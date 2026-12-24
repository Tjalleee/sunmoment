// Round 6, group AD (the first day): the world town list and the country
// picker as a new user meets them.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('world towns', () {
    setUpAll(() async {
      debugWorldAssetLoader =
          (path) async => ByteData.sublistView(File(path).readAsBytesSync());
      debugSetPlacesWorld(const []);
      await loadWorldPlaces();
    });

    List<String> names(String q, String cc) =>
        [for (final p in searchWorldPlaces(q, cc: cc)) p.name];

    test('AD1: Hanoi and the north of Vietnam are in Vietnam', () {
      final hanoi = placesWorld.firstWhere((p) => p.name == 'Hanoi');
      expect(hanoi.cc, 'VN');
      expect(hanoi.tz, 'Asia/Ho_Chi_Minh');
      expect(names('', 'VN'), contains('Hanoi'));
      expect(names('Hanoi', 'TH'), isEmpty);
      // Thai towns near the border stay Thai.
      expect(placesWorld.firstWhere((p) => p.name == 'Udon Thani').cc, 'TH');
      for (final n in vietnamTownsFiledAsThai) {
        expect(placesWorld.firstWhere((p) => p.name == n).cc, 'VN', reason: n);
      }
    });

    test('AD2: a town is found by its name in the local language', () {
      expect(names('Praha', 'CZ'), contains('Prague'));
      expect(names('Warszawa', 'PL'), contains('Warsaw'));
      expect(names('Milano', 'IT'), contains('Milan'));
      expect(names('Lisboa', 'PT'), contains('Lisbon'));
      expect(names('Bucuresti', 'RO'), contains('Bucharest'));
      expect(names('الرياض', 'SA'), contains('Riyadh'));
    });

    test('AD13: Plzeň, not "Pizen"', () {
      expect(names('Plzen', 'CZ'), contains('Plzeň'));
      expect(placesWorld.any((p) => p.name == 'Pizen'), isFalse);
    });

    test('AD14: the usual English spelling finds an odd one', () {
      expect(names('Shenyang', 'CN'), contains('Shenyeng'));
      expect(names('Benghazi', 'LY'), contains('Banghazi'));
      expect(names('Erbil', 'IQ'), contains('Irbil'));
    });
  });

  group('AD7: the country picker', () {
    final entries = [
      for (final cc in ['NL', 'GB', 'US', 'DE', 'AU'])
        DropdownMenuEntry<String>(value: cc, label: 'x$cc'),
    ];
    List<String> hit(String q) =>
        [for (final e in countryFilter(entries, q)) e.value];

    test('short forms and the code', () {
      expect(hit('USA'), ['US']);
      expect(hit('uk'), ['GB']);
      expect(hit('England'), ['GB']);
      expect(hit('Holland'), ['NL']);
      expect(hit('de'), contains('DE'));
      expect(hit(''), hasLength(5));
    });

    test('the English name in another language list', () {
      expect(hit('Netherlands'), ['NL']);
      expect(hit('Australia'), ['AU']);
    });
  });

  group('AD1: a home chosen before the fix', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('Hanoi stored as Thailand becomes Vietnam', () async {
      final s = Settings(placeName: 'Hanoi', lat: 21.0, lon: 105.8)
        ..placeCc = 'TH'
        ..placeTz = 'Asia/Bangkok';
      await fixVietnamTowns(s);
      expect(s.placeCc, 'VN');
      expect(s.placeTz, 'Asia/Ho_Chi_Minh');
    });

    test('a Thai town stays as it is', () async {
      final s = Settings(placeName: 'Udon Thani', lat: 17.4, lon: 102.8)
        ..placeCc = 'TH'
        ..placeTz = 'Asia/Bangkok';
      await fixVietnamTowns(s);
      expect(s.placeCc, 'TH');
      expect(s.placeTz, 'Asia/Bangkok');
    });
  });
}
