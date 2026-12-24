// Tester kHouses (30 November 2026): more than one house tried to break.
// Backlog L12: every key the app stores is either a house key (it moves
// with its house, data/profiles.dart houseKeys) or app-wide with its
// reason here; a new key in neither list fails this test. Then switching
// back and forth between five houses, removing one, the move file with
// 1, 2 and 5 houses on a phone with one and with more houses, the
// household link per house, and the house's name in titles.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/houses_stress_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart' show withHouseName;
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/move_and_shade.dart' show openPhoneMoveFile;
import 'package:sunmoment/ui/settings_screen.dart' show leaveHouseMessages;
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/settings/houses_group.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/theme.dart';

/// L12: the keys that stay with the app, not with a house, and why. A key
/// the app stores that is neither here nor in [houseKeys] fails the test.
const _appWide = <String, String>{
  // The purchase and the trial: the person's, never per house.
  'access_apple_trial_v1': 'purchase and trial',
  'access_paid_v1': 'purchase and trial',
  'access_trial_from_free_v1': 'purchase and trial',
  'access_trial_pending_v1': 'purchase and trial',
  'access_trial_started_notice_v1': 'purchase and trial',
  'access_trial_tried_v1': 'purchase and trial',
  'access_usable_days_v1': 'purchase and trial',
  'access_usable_since_v1': 'purchase and trial',
  'access_v2': 'purchase and trial',
  'free_on_request_v1': 'purchase and trial',
  'free_ask_v1': 'purchase and trial',
  'refund_notice_v1': 'purchase and trial',
  'trial_result_v1': 'the trial\'s result, with the trial',
  'trial_soon_notice_v1': 'purchase and trial',
  'device_trial_notice_seen_v1': 'purchase and trial',
  'device_own_notice_seen_v1': 'the hint before linking, per phone',
  // The app itself.
  'app_migrations_v1': 'the app\'s own migrations',
  'whats_new_seen_v1': 'the app version seen',
  'first_use_day_v1': 'the person\'s first day with the app',
  'clock_style_v1': 'look (app-wide field)',
  'simple_view_v1': 'look (app-wide field)',
  'high_contrast_v1': 'look (app-wide field)',
  'rule_revocations_v1': 'the rule book, for every house',
  'typical_year_v1': 'cache keyed by its own inputs (roof, place)',
  'price_history_v1': 'per price zone in the value itself',
  'registered_for_v1': 'the background tasks of this phone',
  'pipeline_ran_v1': 'the background run of this phone',
  'pipeline_tried_v1': 'the background run of this phone',
  'rule_revocations_checked_v1': 'the app\'s rule list, not a house\'s',
  'brand_off_v1': 'the app\'s list of brands switched off, for every house',
  'brand_off_checked_v1': 'the app\'s brand list, not a house\'s',
  'price_quality_v1': 'the price estimate\'s quality file, the same for '
      'every house (per zone in the value itself)',
  'battery_advice_closed_v1': 'the battery setting of this phone (card)',
  'last_background_run': 'the background run of this phone',
  'opened_at_v1': 'when the person opened the app',
  'today_box_v1': 'one card a day for the person',
  'hints_v1': 'hints the person saw',
  'hint_of_day_v1': 'hints the person saw',
  'tips_v1': 'what the person does with tips (in the move file)',
  // Messages: the notifications are app-wide (appWideFields), so is their
  // bookkeeping; the pipeline plans them again for the house in use.
  'morning_at_v1': 'messages',
  'morning_sent_v1': 'messages',
  'morning_why_v1': 'messages',
  'evening_at_v1': 'messages',
  'evening_sent_v1': 'messages',
  'message_until_v1': 'messages',
  'weekly_for_v1': 'messages',
  'month_for_v1': 'messages',
  'start_nudge_args_v1': 'messages',
  'start_nudge_at_v1': 'messages',
  'nudge_at_v1': 'messages',
  'nudge_days_v1': 'messages',
  'steady_sun_v1': 'messages',
  'steady_quiet_days_v1': 'messages',
  'auto_quiet_v1': 'messages',
  'ahead_set_v1': 'messages',
  'start_ahead_v1': 'messages',
  'cheap_now_at_v1': 'messages',
  'price_alert_v1': 'messages',
  'sun_back_msg_v1': 'messages',
  'timer_reminder_v1': 'messages',
  'avond_channel_removed_v1': 'messages (Android channel)',
  'ios_categories_v1': 'messages (iOS categories)',
  // The household link: one link for the app, bound to one house
  // (Household.houseId); it only syncs while that house is in use, and
  // the household screen offers nothing of it in another house.
  'household_v1': 'household link (bound to its house)',
  'household_share_settings_v1': 'the household choice of this phone',
  'household_share_measure_v1': 'the household choice of this phone',
  'household_leave_v1': 'household link',
  'household_relink_v1': 'household link',
  'household_shared_settings_v1': 'household link (offered only in its house)',
  'household_settings_changed_v1': 'household link',
  'household_settings_what_v1': 'household link',
  'household_settings_mate_keys_v1': 'household link',
  'household_settings_by_them_v1': 'household link',
  'household_ask_closed_v1': 'the person closed "Woon je niet alleen?"',
  'sync_last_put_v1': 'household link',
  'sync_mate_at_v1': 'household link',
  'sync_moved_by_v1': 'household link',
  'sync_other_names_v1': 'household link',
  'sync_own_keys_v1': 'household link (used only while its house syncs)',
  'sync_phone_name_v1': 'this phone\'s name for the housemates',
  'sync_tag_v1': 'this install\'s tag',
  // The houses themselves.
  'houses_v1': 'the list of houses',
  'houses_switching_v1': 'a switch half-way',
  // Backup and move file: of the whole phone (every house is in it).
  'auto_backup_v1': 'backup of the whole phone',
  'auto_backup_request_v1': 'backup of the whole phone (background step)',
  'auto_backup_answer_v1': 'backup of the whole phone (background step)',
  'backup_secrets_v1': 'the key for the encrypted device keys in the '
      'move file (secure storage)',
  'phone_move_incoming_v1': 'a move file half-way',
  'phone_move_todo_v1': 'after a move',
  'phone_move_was_linked_v1': 'after a move',
  'phone_move_keys_v1': 'after a move: its device keys, until asked',
  // Logs and feedback of the app.
  'error_log_v1': 'the app\'s error log',
  'error_counts_v1': 'the app\'s error log',
  'crash_report_due_v1': 'crash report',
  'crash_report_offered_v1': 'crash report',
  'review_after_earned_v1': 'the rating ask',
  'review_asked_v1': 'the rating ask',
  'settings_corrupt_backup': 'a broken copy kept once, never read back',
  'settings_last_corrupt_backup': 'a broken copy kept once, never read back',
  'shift_log_corrupt_backup': 'a broken copy kept once, never read back',
  'sun_log_corrupt_backup': 'a broken copy kept once, never read back',
  'yield_log_corrupt_backup': 'a broken copy kept once, never read back',
  'measure_bins_corrupt_backup': 'a broken copy kept once, never read back',
  'measure_days_corrupt_backup': 'a broken copy kept once, never read back',
  'measure_mates_corrupt_backup': 'a broken copy kept once, never read back',
  // Grafieken (21 Dec 2026): what the linked devices measured, read only
  // while Today is open; the housemates' from the household link. One
  // history for the phone (kHouses is off for 1.0).
  'measure_bins_v1': 'the charts\' measurements of this phone',
  'measure_days_v1': 'the charts\' measurements of this phone',
  'measure_mates_v1': 'household link',
  // Cards and notices the person closed. Those tied to a date (the end of
  // a contract or of net metering) keep that date: another house with
  // another date still gets its own card.
  'first_week_card_closed_v1': 'card closed by the person',
  'month_card_closed_v1': 'card closed by the person',
  'morning_missed_closed_v1': 'card closed by the person',
  'winter_card_seen_v1': 'card closed by the person',
  'price_invite_closed_v1': 'card closed by the person',
  'price_invite_day_v1': 'card closed by the person',
  'tariff_invite_closed_v1': 'card closed by the person',
  'tariff_invite_day_v1': 'card closed by the person',
  'yesterday_ask_shown_v1': 'card closed by the person',
  'yield_link_off_v1': 'card closed by the person',
  'yield_link_shown_v1': 'card closed by the person',
  'widget_pin_hint_dismissed': 'card closed by the person',
  'timers_answered_day_v1': 'one question card a day',
  'sun_back_v1': 'the day a line was shown (calm Today)',
  'record_day_v1': 'the day a line was shown (calm Today)',
  'contract_end_seen_v1': 'keyed by the contract\'s end date',
  'netting_soon_seen_v1': 'keyed by the end date of net metering',
  'salderen_gestopt_gezien_v1': 'keyed by the end date of net metering',
  'de_negatief_gezien_v1': 'keyed by the German delivery day',
  // The home-screen widget and the Android side ('zn_…', [_widget]) are
  // drawn from the house in use and written again by every plan (the app
  // starts over after a switch), or are the app's look.
};

/// Every 'zn_…' key: the widget's texts and the Android side's copies.
bool _widget(String key) => key.startsWith('zn_');

/// Names in the scan that are no stored key (protocol names).
const _notKeys = {'homewizard_v1', 'homewizard_v2'};

/// Every stored key the app's code names: a versioned name ('…_v1'), a
/// broken copy ('…_corrupt_backup'), a widget key ('zn_…') and the two
/// named ones without a version.
Set<String> _keysInCode() {
  final re = RegExp(r"'([a-z][a-z0-9_]*(?:_v[0-9]+|_corrupt_backup)|zn_[a-z_]+"
      r"|last_background_run|widget_pin_hint_dismissed)'");
  final out = <String>{};
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    if (f.path.contains('${Platform.pathSeparator}l10n${Platform.pathSeparator}')) {
      continue;
    }
    for (final m in re.allMatches(f.readAsStringSync())) {
      out.add(m.group(1)!);
    }
  }
  // Review-N3188 (19 Dec 2026): also a key constant with capitals, which the
  // pattern above does not see (smart_plug.dart 'smartPlugHosts').
  final named = RegExp(
      r'''(?:const|final)\s+(?:String\s+)?_?\w*[kK]ey\w*\s*=\s*'([a-z][a-zA-Z0-9_]*[A-Z][a-zA-Z0-9_]*)'\s*;''');
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    for (final m in named.allMatches(f.readAsStringSync())) {
      out.add(m.group(1)!);
    }
  }
  return out..removeAll(_notKeys);
}

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

Settings _at(String place, double lat, double lon) => Settings(
    placeName: place,
    lat: lat,
    lon: lon,
    applianceIds: {'wasmachine', 'vaatwasser'});

const _places = [
  ('Utrecht', 52.1, 5.1),
  ('Texel', 53.05, 4.8),
  ('Faro', 37.0, -7.9),
  ('Oslo', 59.9, 10.75),
  ('Wien', 48.2, 16.37),
];

Future<String?> _async(String key) => SharedPreferencesAsync().getString(key);

/// A phone with [n] houses ("Huis 1" … "Huis n"), each with its own place
/// ([_places]), one run on its own day and per-house notes; house 1 in
/// use at the end.
Future<void> _houses(int n) async {
  final (p0, a0, o0) = _places[0];
  await _at(p0, a0, o0).save();
  await (await SunLog.load()).logDone(DateTime(2026, 11, 1), 'wasmachine');
  await SharedPreferencesAsync().setString('prices_seen_v1', 'fp-1');
  for (var i = 1; i < n; i++) {
    await Houses.addHouse(
        currentName: i == 1 ? 'Huis 1' : (await Houses.load()).active!.name,
        newName: 'Huis ${i + 1}');
    final (p, a, o) = _places[i];
    final s = (await Settings.load())!
      ..placeName = p
      ..lat = a
      ..lon = o;
    await s.save();
    await (await SunLog.load()).logDone(DateTime(2026, 11, 1 + i), 'vaatwasser');
    await SharedPreferencesAsync().setString('prices_seen_v1', 'fp-${i + 1}');
  }
  if (n > 1) await Houses.switchTo('1');
}

/// What house [name] holds, read by switching to it.
Future<(String, List<String>, String?)> _look(String name) async {
  final h = (await Houses.load()).list.firstWhere((x) => x.name == name);
  await Houses.switchTo(h.id);
  return (
    (await Settings.load())!.placeName,
    (await SunLog.load()).own,
    await _async('prices_seen_v1'),
  );
}

const _url = 'https://sync.example.dev';

class _Server {
  final seen = <String>[];
  late final client = MockClient((r) async {
    seen.add('${r.method} ${r.url.path}');
    if (r.method == 'GET') {
      return http.Response(jsonEncode({'devices': {}}), 200);
    }
    return http.Response('', 204);
  });
}

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    if (!File(p).existsSync()) return;
    loader.addFont(
        Future.value(ByteData.view(File(p).readAsBytesSync().buffer)));
  }
  await loader.load();
}

/// The fonts of the screenshots (as test/area_names_stress_test.dart).
Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent.parent.parent.parent.parent.parent.path;
  final m = '$root/bin/cache/artifacts/material_fonts';
  await _font('Roboto', ['$m/Roboto-Regular.ttf', '$m/Roboto-Medium.ttf']);
  await _font('MaterialIcons', ['$m/MaterialIcons-Regular.otf']);
  await _font('DejaVuSans', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']);
  await _font('IPAGothic', ['/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf']);
  // The app's icons (ui/app_icon.dart), as test/goldens/golden_test.dart.
  final config = File('.dart_tool/package_config.json');
  final package = (jsonDecode(config.readAsStringSync())['packages'] as List)
      .firstWhere((p) => p['name'] == 'material_symbols_icons');
  final dir = config.absolute.uri.resolve('${package['rootUri']}/');
  await _font('packages/material_symbols_icons/MaterialSymbolsOutlined', [
    File.fromUri(dir.resolve('lib/fonts/MaterialSymbolsOutlined.ttf')).path,
  ]);
  await _font('monospace',
      ['/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf']);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    housesEnabled = true;
    useLanguage(AppLanguage.nl);
    resetSyncThrottle();
    _emptyPhone();
  });
  tearDown(() => housesEnabled = kHouses);

  group('L12: every stored key has its place', () {
    test('a house key or app-wide with a reason, never both', () {
      final house = {for (final k in houseKeys) k.key};
      final found = _keysInCode();
      expect(found.length, greaterThan(100), reason: 'the scan works');
      final loose = [
        for (final k in found)
          if (!house.contains(k) && !_appWide.containsKey(k) && !_widget(k))
            k,
      ]..sort();
      expect(loose, isEmpty,
          reason: 'put each in houseKeys (data/profiles.dart) or in '
              '_appWide here, with its reason');
      expect(house.intersection(_appWide.keys.toSet()), isEmpty);
      expect(house.where(_widget), isEmpty);
      expect(found.where(_widget).length, greaterThan(10));
      // The list here names no key the app no longer has.
      final gone = [
        for (final k in _appWide.keys)
          if (!found.contains(k)) k,
      ];
      expect(gone, isEmpty);
      for (final k in houseKeys) {
        expect(found, contains(k.key), reason: '${k.key} is used');
      }
    });

    test('house keys are unique and the settings come first', () {
      final keys = [for (final k in houseKeys) k.key];
      expect(keys.toSet().length, keys.length);
      expect(keys.first, 'settings_v1');
    });
  });

  group('switching between five houses', () {
    test('every house keeps its own, the app-wide fields follow', () async {
      await _houses(5);
      // A walk through the houses in a mixed order, twice.
      final order = ['Huis 3', 'Huis 5', 'Huis 1', 'Huis 4', 'Huis 2'];
      for (var round = 0; round < 2; round++) {
        for (final name in order) {
          final i = int.parse(name.split(' ').last) - 1;
          final (place, own, seen) = await _look(name);
          expect(place, _places[i].$1, reason: name);
          expect(own.length, 1, reason: name);
          expect(own.single, endsWith(i == 0 ? 'wasmachine' : 'vaatwasser'));
          expect(seen, 'fp-${i + 1}', reason: '$name: prices_seen per house');
        }
      }
      // An app-wide field set in one house is there in every house.
      await Houses.switchTo('4');
      final s = (await Settings.load())!
        ..morningNotification = false
        ..language = AppLanguage.de;
      await s.save();
      for (final id in ['2', '5', '1']) {
        await Houses.switchTo(id);
        final t = (await Settings.load())!;
        expect(t.morningNotification, isFalse, reason: id);
        expect(t.language, AppLanguage.de, reason: id);
      }
      // Nothing half-way is left behind, and only the other four houses
      // have a copy.
      expect(await _async(Houses.switchingKey), isNull);
      final hs = await Houses.load();
      for (final h in hs.list) {
        final copy = await _async(Houses.copyKey(h.id));
        expect(copy == null, h.id == hs.activeId, reason: h.id);
      }
    });

    test('the settings of before a take-over stay with their house',
        () async {
      await _houses(2);
      // In house 1: a take-over happened; its settings of before are
      // offered back for 24 hours.
      await SettingsBefore.store(_at('Utrecht-oud', 52.0, 5.0).toJson());
      expect((await SettingsBefore.load())?.placeName, 'Utrecht-oud');
      await Houses.switchTo('2');
      expect(await SettingsBefore.load(), isNull,
          reason: 'never offered in another house');
      await Houses.switchTo('1');
      expect((await SettingsBefore.load())?.placeName, 'Utrecht-oud');
    });

    test('a switch to the house in use or to no house changes nothing',
        () async {
      await _houses(2);
      final before = await Houses.load();
      expect((await Houses.switchTo('1')).activeId, '1');
      expect(() => Houses.switchTo('9'), throwsArgumentError);
      expect((await Houses.load()).activeId, before.activeId);
      expect((await Settings.load())!.placeName, 'Utrecht');
    });
  });

  group('removing a house', () {
    test('its copy goes, the others stay, the id is never given again',
        () async {
      await _houses(3);
      expect(() => Houses.remove('1'), throwsArgumentError);
      await Houses.remove('2');
      final hs = await Houses.load();
      expect([for (final h in hs.list) h.id], ['1', '3']);
      expect(await _async(Houses.copyKey('2')), isNull);
      expect((await _look('Huis 3')).$1, 'Faro');
      final added =
          await Houses.addHouse(currentName: 'Huis 3', newName: 'Nieuw');
      expect(added.active!.id, '4', reason: 'not the id of the removed one');
      // Remove the newest too: the next is 5, not 4 again.
      await Houses.switchTo('1');
      await Houses.remove('4');
      final again =
          await Houses.addHouse(currentName: 'Huis 1', newName: 'Nog een');
      expect(again.active!.id, '5');
    });

    test('a removed house\'s link never moves to a new house', () async {
      await _houses(2);
      // The link was made in house 2, then house 2 is removed.
      await Houses.switchTo('2');
      await startHousehold();
      expect((await Household.load())!.houseId, '2');
      await Houses.switchTo('1');
      await Houses.remove('2');
      // A new house: it must not share its place with those housemates.
      await Houses.addHouse(currentName: 'Huis 1', newName: 'Werkplaats');
      final server = _Server();
      final r =
          await syncHousehold(client: server.client, url: _url, force: true);
      expect(r!.status, SyncStatus.otherHouse);
      expect(server.seen, isEmpty);
    });
  });

  group('the move file with 1, 2 and 5 houses', () {
    for (final n in [1, 2, 5]) {
      test('$n house(s): read on a phone with one house, all come back',
          () async {
        await _houses(n);
        final text = await buildPhoneMoveFile(note: 'n');
        final file = jsonDecode(text) as Map;
        expect(file.containsKey('houses'), n > 1);
        // No cache of any house is in the file.
        for (final k in phoneMoveHouseNotCarried) {
          expect(text.contains('"$k"'), isFalse, reason: k);
        }
        _emptyPhone();
        await _at('Groningen', 53.2, 6.6).save();
        await applyPhoneMove(readPhoneMoveFile(text));
        expect((await Settings.load())!.placeName, 'Utrecht');
        final hs = await Houses.load();
        expect(hs.list.length, n == 1 ? 0 : n);
        for (var i = 1; i < n; i++) {
          final (place, own, seen) = await _look('Huis ${i + 1}');
          expect(place, _places[i].$1);
          expect(own.single, endsWith('vaatwasser'));
          // Left out of the file, as for the house in use.
          expect(seen, isNull);
        }
        if (n > 1) {
          final (place, own, _) = await _look('Huis 1');
          expect(place, 'Utrecht');
          expect(own.single, endsWith('wasmachine'));
        }
        // And written out again: the same houses.
        final again = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
        expect(again.houses.length, n - 1);
      });
    }

    test('5 houses read on a phone with 2: only the house in use',
        () async {
      await _houses(5);
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _at('Zwolle', 52.5, 6.1).save();
      await Houses.addHouse(currentName: 'Hier', newName: 'Daar');
      final s = (await Settings.load())!..placeName = 'Daarstad';
      await s.save();
      await applyPhoneMove(readPhoneMoveFile(text));
      final hs = await Houses.load();
      expect([for (final h in hs.list) h.name], ['Hier', 'Daar']);
      expect((await Settings.load())!.placeName, 'Utrecht',
          reason: 'the house in use ("Daar") got the file\'s house in use');
      expect((await _look('Hier')).$1, 'Zwolle', reason: 'untouched');
    });

    test('added houses never take the id of a link on that phone',
        () async {
      // The receiving phone: a link made in house 2, house 2 removed.
      await _houses(2);
      await Houses.switchTo('2');
      await startHousehold();
      await Houses.switchTo('1');
      await Houses.remove('2');
      final ids = await Houses.freeIds(3);
      expect(ids, ['3', '4', '5']);
    });

    test('garbage in the houses section: the rest of the file reads',
        () async {
      await _houses(2);
      final j = jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map;
      for (final bad in [
        null,
        42,
        'x',
        [],
        {'inUse': 7, 'others': 'no'},
        {
          'inUse': 'A',
          'others': [
            {'name': '', 'values': {}},
            {'name': 'X', 'values': 'no'},
            {'name': 'Y' * 500, 'values': {'settings_v1': ['s', '{']}},
          ],
        },
      ]) {
        final k = Map.of(j)..['houses'] = bad;
        final d = readPhoneMoveFile(jsonEncode(k));
        expect(d.settings.placeName, 'Utrecht', reason: '$bad');
        for (final h in d.houses) {
          expect(h.name.length, lessThanOrEqualTo(Houses.maxName));
        }
      }
    });
  });

  // 17.1.1, 17.17.1: before "Bestand openen", the question says what
  // happens with the houses.
  group('the question before reading a file in names the houses', () {
    const channel = MethodChannel('app.sunmoment/system');
    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    /// The question for a file with [fileHouses] on a phone with
    /// [phoneHouses]; its text.
    Future<String> question(
        WidgetTester t, int fileHouses, int phoneHouses) async {
      late String text;
      await t.runAsync(() async {
        await _houses(fileHouses);
        text = await buildPhoneMoveFile(note: 'n');
        _emptyPhone();
        if (phoneHouses > 1) {
          await _houses(phoneHouses);
        } else {
          await _at('Groningen', 53.2, 6.6).save();
        }
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (c) async {
        if (c.method == 'pickTextFile') return text;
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
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(S.verhuisVervangVraag), findsOneWidget);
      final body = find.textContaining(S.verhuisVervangUitleg(null)
          .substring(0, 10));
      return t.widget<Text>(body.last).data!;
    }

    testWidgets('one house here, two in the file: the other comes along',
        (t) async {
      final q = await question(t, 2, 1);
      expect(q, contains(S.verhuisHuizenErbij('Huis 2')));
      expect(q, isNot(contains(S.verhuisAlleenHuis('Groningen'))));
    });

    testWidgets('two houses here: only the house in use, the file\'s other '
        'houses not', (t) async {
      final q = await question(t, 2, 2);
      expect(q, contains(S.verhuisAlleenHuis('Huis 1')));
      expect(q, contains(S.verhuisHuizenNietMee('Huis 2')));
    });

    testWidgets('two houses here, one in the file: no line on the file\'s '
        'houses', (t) async {
      final q = await question(t, 1, 2);
      expect(q, contains(S.verhuisAlleenHuis('Huis 1')));
      expect(q, isNot(contains(S.verhuisHuizenNietMee(''))));
    });

    testWidgets('one house here and in the file: no line on houses',
        (t) async {
      final q = await question(t, 1, 1);
      expect(q, isNot(contains(S.verhuisHuizenErbij(''))));
      expect(q, isNot(contains('Huis')));
    });

    // Review 17.5.2: two taps, two questions, two times "yes": the file
    // is written once, behind a wait that cannot be tapped away.
    testWidgets('one move at a time', (t) async {
      late String text;
      await t.runAsync(() async {
        await _houses(1);
        text = await buildPhoneMoveFile(note: 'n');
        _emptyPhone();
        await _at('Groningen', 53.2, 6.6).save();
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (c) async {
        if (c.method == 'pickTextFile') return text;
        return null;
      });
      var done = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () =>
                          openPhoneMoveFile(context, onDone: (_) => done++),
                      child: const Text('open'))))));
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      final ctx = t.element(find.text('open'));
      unawaited(openPhoneMoveFile(ctx, onDone: (_) => done++));
      unawaited(openPhoneMoveFile(ctx, onDone: (_) => done++));
      await wait();
      final yes = find.byKey(const ValueKey('verhuis_ja'));
      expect(yes, findsNWidgets(2));
      await t.tap(yes.last);
      await t.tap(yes.first, warnIfMissed: false);
      await wait();
      expect(done, 1);
      expect(find.byKey(const ValueKey('verhuis_bezig')), findsNothing);
    });
  });

  // 17.17.2: a file without the other houses says so.
  test('the other houses could not be put in the file: said', () async {
    await _houses(2);
    final before = phoneMoveHousesPart;
    addTearDown(() => phoneMoveHousesPart = before);
    phoneMoveHousesPart = () async => throw StateError('copy');
    var missing = false;
    final text = await buildPhoneMoveFile(
        note: 'n', onHousesMissing: () => missing = true);
    expect(missing, isTrue);
    expect((jsonDecode(text) as Map).containsKey('houses'), isFalse);
    phoneMoveHousesPart = before;
    missing = false;
    await buildPhoneMoveFile(note: 'n', onHousesMissing: () => missing = true);
    expect(missing, isFalse);
  });

  // 17.8.1: the menu of each house has its own label, with the name.
  testWidgets('the menu of each house is named after it', (t) async {
    late Houses hs;
    await t.runAsync(() async {
      await _houses(2);
      hs = await Houses.load();
    });
    SettingsAccordion.debugAllOpen = true;
    addTearDown(() => SettingsAccordion.debugAllOpen = false);
    final handle = t.ensureSemantics();
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      HousesGroup(
          houses: hs,
          beforeSwitch: () async {},
          onSwitched: () async {},
          onChanged: (_) {}),
    ]))));
    for (var i = 0; i < 4; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    for (final name in ['Huis 1', 'Huis 2']) {
      // The screen reader reads the tooltip of the button's own node.
      final menu = find.byTooltip(S.huisOpties(name));
      expect(menu, findsOneWidget, reason: name);
      expect(t.getSemantics(menu).tooltip, S.huisOpties(name), reason: name);
    }
    handle.dispose();
  });

  group('names in titles and messages', () {
    test('the house in use, after every switch and rename', () async {
      await _houses(5);
      for (final id in ['3', '5', '1']) {
        await Houses.switchTo(id);
        final name = (await Houses.load()).active!.name;
        expect(await withHouseName('Zon'), S.titelMetHuis('Zon', name));
      }
      await Houses.rename('1', 'Thuis');
      expect(await withHouseName('Zon'), S.titelMetHuis('Zon', 'Thuis'));
      // Down to one house: no name any more.
      for (final id in ['2', '3', '4', '5']) {
        await Houses.remove(id);
      }
      expect(await withHouseName('Zon'), 'Zon');
      // And never with the switch off.
      housesEnabled = false;
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      expect(await withHouseName('Zon'), 'Zon');
    });

    test('a name of any length or script, in every language', () async {
      for (final name in ['🏡🏡🏡', 'בית', 'بيت', '別荘', 'A' * 200, ' ']) {
        _emptyPhone();
        await _at('Utrecht', 52.1, 5.1).save();
        await Houses.addHouse(currentName: 'Thuis', newName: name);
        final kept = (await Houses.load()).active!.name;
        expect(kept.length, lessThanOrEqualTo(Houses.maxName));
        for (final l in AppLanguage.values) {
          useLanguage(l);
          expect(S.titelMetHuis('Zon', kept), contains(kept), reason: l.name);
          expect(S.huisAppBreed.trim(), isNotEmpty, reason: l.name);
        }
        useLanguage(AppLanguage.nl);
      }
    });
  });

  group('the household screen in another house', () {
    testWidgets('no "Instellingen overnemen" and no undo there', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await _houses(2);
        await startHousehold();
        await SharedSettingsStore.save({
          '0123': sharedDataOf(sharedSettingsOf(_at('Amersfoort', 52.2, 5.4)))!,
        });
        await SettingsBefore.store(_at('Utrecht-oud', 52.0, 5.0).toJson());
      });
      Future<void> open() async {
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: HouseholdScreen(onSettingsTaken: (_) {}),
        ));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      // In the house of the link: both there.
      await open();
      expect(find.byKey(const ValueKey('instellingen_0123')), findsOneWidget);
      expect(find.byKey(const ValueKey('vorige_instellingen_terug')),
          findsOneWidget);
      await t.pumpWidget(const SizedBox());
      // In the other house: neither.
      await t.runAsync(() => Houses.switchTo('2'));
      await open();
      expect(find.byKey(const ValueKey('instellingen_0123')), findsNothing);
      expect(find.byKey(const ValueKey('vorige_instellingen_terug')),
          findsNothing);
      // And it says which house the link belongs to.
      expect(find.byKey(const ValueKey('huis_koppeling_huis')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  // Tester kHouses, round 2 (30 Nov 2026): the three things that kept
  // the houses off, and the screens to look at.
  group('round 2: a removed house\'s link says what to do', () {
    Future<void> openScreen(WidgetTester t) async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: HouseholdScreen(onSettingsTaken: (_) {}),
      ));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('at once, not the generic "another house"', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await _houses(3);
        await Houses.switchTo('2');
        await startHousehold();
        await Houses.switchTo('1');
        await Houses.remove('2');
      });
      await openScreen(t);
      final line = find.byKey(const ValueKey('huis_probleem'));
      expect(line, findsOneWidget);
      expect((t.widget(line) as Text).data, S.huisKoppelingHuisWeg);
      expect(find.text(S.huisAnderHuisAan), findsNothing);
      // No house to name: not "Deze koppeling hoort bij …".
      expect(find.byKey(const ValueKey('huis_koppeling_huis')), findsNothing);
      // "Ontkoppelen" is there, as the sentence says.
      expect(find.text(S.huisOntkoppelen), findsWidgets);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('in the house of the link or another house: not said',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await _houses(2);
        await startHousehold();
      });
      await openScreen(t);
      expect(find.byKey(const ValueKey('huis_probleem')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(() => Houses.switchTo('2'));
      await openScreen(t);
      expect(find.byKey(const ValueKey('huis_probleem')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    test('the sentence in every language names the button', () {
      useLanguage(AppLanguage.en);
      final en = S.huisKoppelingHuisWeg;
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final s = S.huisKoppelingHuisWeg;
        expect(s.trim(), isNotEmpty, reason: l.name);
        expect(s, contains(S.huisOntkoppelen), reason: l.name);
        expect(s, isNot(contains(r'$')), reason: l.name);
        expect(s, isNot(S.huisAnderHuisAan), reason: l.name);
        if (l != AppLanguage.en) expect(s, isNot(en), reason: l.name);
      }
    });
  });

  group('round 2: the widget names the house', () {
    WidgetDay day() => WidgetDay(
        titleBefore: 'Morgen zonnig: 10:00–15:00',
        titleOnDay: 'Vandaag zonnig: 10:00–15:00',
        line: '',
        window: '10:00–15:00',
        labelBefore: 'Morgen zonnig',
        labelOnDay: 'Vandaag zonnig',
        runs: const [WidgetRun('wasmachine', 'Wasmachine 10:00', '10:00')],
        dayStartUtc: DateTime.utc(2026, 11, 30, 23),
        untilUtc: DateTime.utc(2026, 12, 1, 23));
    WidgetDay grey() => WidgetDay(
        titleBefore: 'Morgen weinig zon',
        titleOnDay: 'Vandaag weinig zon',
        line: 'Bewaar de was',
        dayStartUtc: DateTime.utc(2026, 11, 30, 23),
        untilUtc: DateTime.utc(2026, 12, 1, 23));
    Future<Map<String, String?>> save(WidgetDay d) async {
      await saveWidgetDays(
          today: d, tomorrow: null, nowLocal: DateTime(2026, 11, 30, 20));
      final p = await SharedPreferences.getInstance();
      return {
        for (final k in [
          'label',
          'label_on_day',
          'head',
          'head_on_day',
          'title',
          'title_on_day',
        ])
          k: p.getString('zn_today_$k'),
      };
    }

    test('two houses: the label (or the title) carries the name', () async {
      await _houses(2);
      await Houses.rename('1', 'Thuis');
      var z = await save(day());
      expect(z['label'], S.titelMetHuis('Morgen zonnig', 'Thuis'));
      expect(z['label_on_day'], S.titelMetHuis('Vandaag zonnig', 'Thuis'));
      expect(z['head'], '10:00–15:00', reason: 'the window stays alone');
      expect(z['title_on_day'], contains('Thuis'));
      z = await save(grey());
      expect(z['label'], '');
      expect(z['head'], S.titelMetHuis('Morgen weinig zon', 'Thuis'));
      expect(z['head_on_day'], S.titelMetHuis('Vandaag weinig zon', 'Thuis'));
      // After a switch the next plan names the other house.
      await Houses.switchTo('2');
      z = await save(day());
      expect(z['label_on_day'], S.titelMetHuis('Vandaag zonnig', 'Huis 2'));
    });

    test('one house, or the houses off: no name', () async {
      await _houses(1);
      var z = await save(day());
      expect(z['label'], 'Morgen zonnig');
      expect(z['head'], '10:00–15:00');
      await _houses(2);
      housesEnabled = false;
      z = await save(day());
      expect(z['label'], 'Morgen zonnig');
      expect(z['head_on_day'], '10:00–15:00');
      z = await save(grey());
      expect(z['head'], 'Morgen weinig zon');
    });

    test('an unreadable list of houses: no name, no error', () async {
      await _houses(2);
      await SharedPreferencesAsync().setString(Houses.listKey, '{kapot');
      final z = await save(day());
      expect(z['label'], 'Morgen zonnig');
    });
  });

  group('round 2: a switch of house clears the old house\'s messages', () {
    test('the widget asks to open the app; no buttons of the old house',
        () async {
      await _houses(2);
      await saveWidgetDays(
          today: WidgetDay(
              titleBefore: 'Morgen zonnig',
              titleOnDay: 'Vandaag zonnig',
              line: 'Wasmachine 10:00',
              dayStartUtc: DateTime.utc(2026, 11, 30, 23),
              untilUtc: DateTime.utc(2026, 12, 1, 23)),
          tomorrow: null,
          nowLocal: DateTime(2026, 11, 30, 20));
      final p = await SharedPreferences.getInstance();
      expect(p.getString('zn_today_until'), isNotNull);
      await Houses.switchTo('2');
      // No notification plugin in a test: that part fails quietly.
      await leaveHouseMessages();
      expect(p.getString('zn_today_until'), isNull);
      expect(p.getString('zn_stale'), S.widgetOud);
      expect(p.getString(widgetActionsKey), '[]');
    });

    test('both ways of changing house go through it', () {
      final src = File('lib/ui/settings_screen.dart').readAsStringSync();
      final restart = src.substring(src.indexOf('Future<void> restartInHouse'));
      expect(restart.substring(0, restart.indexOf('final next')),
          contains('await leaveHouseMessages();'));
      final fields = File('lib/ui/settings/houses_group.dart').readAsStringSync() +
          File('lib/ui/settings/move_group.dart').readAsStringSync();
      expect(fields, contains('onSwitched'));
      expect(RegExp('onSwitched: restartInHouse').allMatches(src).length, 2);
    });
  });

  group('round 2: the privacy text says what the file holds', () {
    // The sentences that said only the house in use goes into the file.
    const wrong = [
      'Alleen het huis dat je nu gebruikt, gaat mee',
      'Only the house you are using now goes into',
      'Nur das Haus, das du gerade nutzt, geht in die Datei',
      'Kun det hus, du bruger nu, kommer med',
      'Seule la maison que vous utilisez',
      'いま使っている家だけです',
    ];
    test('in all 23 languages, as phone_move.dart does it', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final texts = <String, String>{
        'privacy-zonnu': File('../docs/privacy-zonnu.md').readAsStringSync(),
        for (final f in Directory('../docs/privacy').listSync())
          if (f is File && f.path.endsWith('.md'))
            f.path: f.readAsStringSync(),
      };
      expect(texts.length, 19, reason: '5 in one file, 18 on their own');
      for (final MapEntry(key: name, value: t) in texts.entries) {
        for (final w in wrong) {
          expect(t, isNot(contains(w)), reason: name);
        }
      }
      final nl = texts['privacy-zonnu']!;
      expect(nl, contains('In het bestand voor een nieuwe telefoon staan al '
          'je huizen'));
      expect(nl, contains('The file for a new phone holds all your houses'));
    });

    test('and the file really holds every house, without caches', () async {
      await _houses(3);
      await SharedPreferencesAsync().setString('forecast_cache_v1', 'x');
      final j = jsonDecode(await buildPhoneMoveFile(note: 'n'))
          as Map<String, dynamic>;
      final others = (j['houses'] as Map)['others'] as List;
      expect(others.length, 2);
      for (final o in others) {
        final values = (o as Map)['values'] as Map;
        expect(values.keys, contains('settings_v1'));
        for (final k in values.keys) {
          expect(phoneMoveHouseCarried, contains(k));
          expect(phoneMoveHouseNotCarried, isNot(contains(k)));
        }
      }
    });
  });

  group('round 2: the houses screens on a 360-dp phone', () {
    setUpAll(_fonts);
    final shots = Platform.environment['SHOTS'];
    const long = 'Vakantiehuis aan de Noordzee bij De Koog';

    Future<void> shoot(WidgetTester t, GlobalKey key, String name) async {
      expect(t.takeException(), isNull, reason: name);
      if (shots == null) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Widget app(AppLanguage l, double scale, GlobalKey key, Widget home) =>
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light,
                fontFamilyFallback: const ['DejaVuSans', 'IPAGothic']),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: [Locale(l.name)],
            locale: Locale(l.name),
            builder: (c, child) => MediaQuery(
                data: MediaQuery.of(c)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: home,
          ),
        );

    for (final l in [
      AppLanguage.nl,
      AppLanguage.en,
      AppLanguage.de,
      AppLanguage.ar,
      AppLanguage.ja,
    ]) {
      for (final scale in [1.0, 2.0]) {
        final tag = '${l.name}_${scale.toStringAsFixed(0)}x';
        testWidgets('$tag: Huizen, adding, the link', (t) async {
          useLanguage(l);
          t.view.physicalSize = const Size(1080, 2400);
          t.view.devicePixelRatio = 3;
          addTearDown(t.view.reset);
          final key = GlobalKey();
          SettingsAccordion.debugAllOpen = true;
          addTearDown(() => SettingsAccordion.debugAllOpen = false);
          // 1. The group "Huizen" open, three houses, one with a long name.
          late Houses hs;
          await t.runAsync(() async {
            await _at('Utrecht', 52.1, 5.1).save();
            await Houses.addHouse(
                currentName: S.huisNaamThuis, newName: S.huisNaamVakantie);
            await Houses.addHouse(
                currentName: S.huisNaamVakantie, newName: long);
            await Houses.switchTo('1');
            hs = await Houses.load();
          });
          await t.pumpWidget(app(
              l,
              scale,
              key,
              Scaffold(
                appBar: AppBar(title: const HouseTitle()),
                body: ListView(padding: const EdgeInsets.all(16), children: [
                  HousesGroup(
                      houses: hs,
                      beforeSwitch: () async {},
                      onSwitched: () async {},
                      onChanged: (_) {}),
                ]),
              )));
          await settle(t);
          expect(find.byKey(const ValueKey('huis_3')), findsOneWidget);
          // The house's name, whole: with the app's name when both fit.
          final title = t.widget<Text>(find.byKey(const ValueKey('huis_titel')));
          expect(title.data, anyOf(S.titelMetHuis(S.appName, S.huisNaamThuis),
              S.huisNaamThuis));
          expect(title.semanticsLabel,
              S.titelMetHuis(S.appName, S.huisNaamThuis));
          if (scale == 1.0) {
            expect(title.data, S.titelMetHuis(S.appName, S.huisNaamThuis));
          }
          await shoot(t, key, '${tag}_huizen');
          // 2. The menu of another house: rename and remove.
          await t.tap(find.descendant(
              of: find.byKey(const ValueKey('huis_3')),
              matching: find.byType(PopupMenuButton<int>)));
          await settle(t);
          expect(find.text(S.huisVerwijderen), findsOneWidget);
          await shoot(t, key, '${tag}_huis_menu');
          await t.tap(find.text(S.huisVerwijderen));
          await settle(t);
          expect(find.byKey(const ValueKey('huis_weg_ok')), findsOneWidget);
          await shoot(t, key, '${tag}_huis_weg');
          await t.pumpWidget(const SizedBox());

          // 3. One house: "Een tweede huis toevoegen" and its dialog.
          _emptyPhone();
          late Houses one;
          await t.runAsync(() async {
            await _at('Utrecht', 52.1, 5.1).save();
            one = await Houses.load();
          });
          await t.pumpWidget(app(
              l,
              scale,
              key,
              Scaffold(
                appBar: AppBar(title: const HouseTitle()),
                body: ListView(padding: const EdgeInsets.all(16), children: [
                  AddHouseTile(
                      houses: one,
                      beforeSwitch: () async {},
                      onSwitched: () async {}),
                ]),
              )));
          await settle(t);
          expect(find.text(S.appName), findsOneWidget, reason: 'no house');
          await shoot(t, key, '${tag}_toevoegen');
          await t.tap(find.byKey(const ValueKey('huis_toevoegen')));
          await settle(t);
          expect(find.byKey(const ValueKey('huis_toevoegen_ok')),
              findsOneWidget);
          await shoot(t, key, '${tag}_toevoegen_dialoog');
          await t.pumpWidget(const SizedBox());

          // 4. Huisgenoten with the link of a removed house.
          _emptyPhone();
          await t.runAsync(() async {
            await _houses(3);
            await Houses.switchTo('2');
            await startHousehold();
            await Houses.switchTo('1');
            await Houses.remove('2');
          });
          await t.pumpWidget(
              app(l, scale, key, HouseholdScreen(onSettingsTaken: (_) {})));
          await settle(t);
          final line = find.byKey(const ValueKey('huis_probleem'));
          expect(line, findsOneWidget);
          await t.ensureVisible(line);
          await settle(t);
          await shoot(t, key, '${tag}_koppeling_weg');
          await t.pumpWidget(const SizedBox());
          useLanguage(AppLanguage.nl);
        });
      }
    }
  });
}
