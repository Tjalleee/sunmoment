import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/error_log.dart';
import 'settings.dart';
import 'shift_log.dart';
import 'sun_log.dart';

/// Update 2 (u2house, audit 100 theme 5, D100): one-time steps for
/// installs that update (from build 68, 1.0.14, on). A fix that only
/// helps new data leaves what an existing install stored as it was; a
/// step here adjusts that once.
///
/// [Settings.runMigrations] does the same for the settings themselves
/// (one number, steps in order). These steps are about the other stored
/// values (logs, marks, keys), and are kept by NAME in [doneKey], so
/// steps added by different changes never depend on each other's order.
///
/// Rules for a step:
/// - it runs once per install, at the app's start, before the first
///   screen reads anything ([runAppMigrations] in main.dart);
/// - it is safe to run again (when it throws it is not marked done and
///   runs again at the next start);
/// - a new install (no settings yet) never runs it: there is nothing old
///   to adjust. All steps are then marked done at once, so a setup made
///   later is never taken for an old install.
///
/// Adding a step: give it a new, never reused name and add it to
/// [appMigrations]. Do not rename or remove a step that shipped.

/// Where the names of the steps done are kept (newer store; wiped by
/// "Alles wissen", after which the next start counts as a new install).
const doneKey = 'app_migrations_v1';

/// One step: its [name] (kept in [doneKey]) and what it does with the
/// settings as loaded at the start.
typedef AppMigration = ({
  String name,
  Future<void> Function(Settings settings) run,
});

/// The steps, in the order they run.
final List<AppMigration> appMigrations = [
  (name: 'first_use_day', run: backfillFirstUseDay),
  (name: 'vn_towns_cc', run: fixVietnamTowns),
];

/// Runs every step of [appMigrations] not done yet, once. [settings]:
/// as loaded at the start (null: a new install, or none readable).
/// [steps]: for tests. Never throws.
Future<void> runAppMigrations(Settings? settings,
    {List<AppMigration>? steps}) async {
  final all = steps ?? appMigrations;
  try {
    final prefs = SharedPreferencesAsync();
    final done = await _done(prefs);
    if (all.every((m) => done.contains(m.name))) return;
    if (settings == null) {
      await _save(prefs, {...done, for (final m in all) m.name});
      return;
    }
    for (final m in all) {
      if (done.contains(m.name)) continue;
      try {
        await m.run(settings);
        done.add(m.name);
        await _save(prefs, done);
      } catch (e) {
        // Not marked done: tried again at the next start.
        await logError('migrate.${m.name}', e, typeOnly: true);
      }
    }
  } catch (e) {
    await logError('migrate', e, typeOnly: true);
  }
}

/// a25fix7 (settings-2): the steps at the app's start. [unreadable]:
/// settings are stored but cannot be read now. That is no new install:
/// nothing is marked done then (the steps run once they load again,
/// ui/home.dart's retry), else every step would be skipped for good.
Future<void> runAppMigrationsAtStart(Settings? settings,
    {required bool unreadable}) async {
  if (settings == null && unreadable) return;
  await runAppMigrations(settings);
}

Future<Set<String>> _done(SharedPreferencesAsync prefs) async {
  final raw = await prefs.getString(doneKey);
  if (raw == null) return <String>{};
  try {
    final j = jsonDecode(raw);
    return {
      if (j is List)
        for (final x in j)
          if (x is String) x
    };
  } catch (_) {
    return <String>{};
  }
}

Future<void> _save(SharedPreferencesAsync prefs, Set<String> done) =>
    prefs.setString(doneKey, jsonEncode(done.toList()..sort()));

/// Where the first day of use is kept (ui/today/ask_cards.dart
/// firstUseDayKey).
const _firstUseDayKey = 'first_use_day_v1';

/// The box state Today keeps (ui/today/card_budget.dart boxKey).
const _boxKey = 'today_box_v1';

/// Far in the past: the first week of use long over (as ask_cards.dart).
@visibleForTesting
const usedBefore = '2000-01-01';

/// Step 'first_use_day' (audit 100 dim. 100): the first day of use came
/// with update 1. Today kept "used before" only when its box had a state,
/// so a free home from 1.0.14 that never had a box card got the update
/// day as its first day: the first-week help, the essence line and the
/// day-gated questions came back for a week. An install with settings was
/// set up before this update: the earliest day it logged a run or changed
/// its contract, or far in the past when nothing says when.
Future<void> backfillFirstUseDay(Settings settings) async {
  final prefs = SharedPreferencesAsync();
  if (await prefs.getString(_firstUseDayKey) != null) return;
  if (await prefs.getString(_boxKey) != null) {
    await prefs.setString(_firstUseDayKey, usedBefore);
    return;
  }
  String? first;
  void see(String? day) {
    if (day == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) return;
    if (first == null || day.compareTo(first!) < 0) first = day;
  }

  try {
    for (final e in (await SunLog.load()).own) {
      see(e.length >= 10 ? e.substring(0, 10) : null);
    }
  } catch (_) {
    // An unreadable log says nothing about the day.
  }
  try {
    for (final e in (await ShiftLog.load()).entries) {
      see(e.day);
    }
  } catch (_) {
    // As above.
  }
  see(settings.contractSince);
  await prefs.setString(_firstUseDayKey, first ?? usedBefore);
}

/// Round 6 (AD1): the towns of north Vietnam that the world town list had
/// filed under Thailand (their clock, Asia/Bangkok, is also Thailand's),
/// as the list names them.
@visibleForTesting
const vietnamTownsFiledAsThai = {
  'Hanoi', 'Haiphong', 'Vinh', 'Thái Nguyên', 'Việt Trì', 'Nam Định',
  'Thái Bình', 'Thanh Hóa', 'Sơn Tây', 'Đồng Hới', 'Hong Gai', 'Hà Tĩnh',
  'Lạng Sơn', 'Cẩm Phả', 'Ninh Bình', 'Hoa Binh', 'Yên Bái', 'Lao Chi',
  'Hai Duong', 'Bắc Giang', 'Cao Bằng', 'Ha Giang', 'Tuyên Quang',
  'Bắc Kạn', 'Sơn La', 'Luan Chau',
};

/// Step 'vn_towns_cc': a home in one of [vietnamTownsFiledAsThai] chosen
/// before the fix has Thailand as its country (Thai tariffs, baht): it
/// gets Vietnam and its clock; a Thai tariff preset that does not exist
/// there is forgotten, as after a move.
Future<void> fixVietnamTowns(Settings settings) async {
  final s = settings;
  if (s.placeCc != 'TH' ||
      !vietnamTownsFiledAsThai.contains(s.placeName) ||
      s.lon < 102.5) {
    return;
  }
  s.placeCc = 'VN';
  s.placeTz = 'Asia/Ho_Chi_Minh';
  s.contract = contractKeptAt(s.contract, s.tariffPlace);
  await s.save();
}
