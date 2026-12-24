// Step 4 of the honderd perspectieven findings (29 November 2026): the
// small fixes in core, background and data, each with its finding id.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/morning_why.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

void main() {
  late String? oldUrl;
  late http.Client Function() oldClient;
  setUp(() {
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
  });
  tearDown(() {
    priceFilesUrl = oldUrl ?? '';
    priceHttpClient = oldClient;
  });

  test('P046-2: "De avond ervoor" only: the day of an evening message is '
      'not "the morning message is off"', () async {
    Settings evening() => nlSun()
      ..timerMaxAheadHours = 24
      ..nudgeRhythm = NudgeRhythm.every
      ..notifyWhen = NotifyWhen.evening;
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(evening, sunny, start);
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        await sc.day(DateTime(2028, 5, 8));
        await sc.day(DateTime(2028, 5, 9));
        final eveningDays = {
          for (final s in sc.phone.shown)
            if (s.payload?.kind == MessagePayload.evening)
              isoDay(DateTime(placeTime(s.postedUtc).year,
                  placeTime(s.postedUtc).month, placeTime(s.postedUtc).day + 1)),
        };
        expect(eveningDays, isNotEmpty);
        final log = await MorningWhyLog.load();
        for (final d in eveningDays) {
          expect(log[d]?.why, MorningWhy.planned, reason: d);
        }
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });

  test('P045-2: a setting of the move file that could not be read is said '
      'once on Today, as at a safe start', () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await nlSun().save();
    final j = jsonDecode(await buildPhoneMoveFile(note: 'n'))
        as Map<String, dynamic>;
    (j['settings'] as Map<String, dynamic>)['eveningHour'] = 'laat';
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await applyPhoneMove(readPhoneMoveFile(jsonEncode(j)));
    expect((await Settings.load())!.placeName, 'Utrecht');
    expect(await Settings.resetField(), 'eveningHour');
  });

  test('P067-5: the Dutch postcodes are read for the Netherlands only',
      () async {
    final asked = <String>[];
    final before = debugVillageAssetLoader;
    debugVillageAssetLoader = (path) async {
      asked.add(path);
      return ByteData(0);
    };
    addTearDown(() {
      debugVillageAssetLoader = before;
      debugSetVillages(const {});
    });
    debugSetVillages(const {});
    await loadVillages('DE');
    expect(asked, isNot(contains(postcodesNlAsset)));
    await loadVillages('NL');
    expect(asked, contains(postcodesNlAsset));
  });
}
