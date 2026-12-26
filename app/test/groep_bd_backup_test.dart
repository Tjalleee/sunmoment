// The automatic backup and a log that breaks: the last file with the runs
// stays in the folder.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart' show debugPhoneZone;
import 'package:sunmoment/data/auto_backup.dart';

import 'auto_backup_test.dart' show FakeFolder;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFolder folder;
  final day1 = DateTime.utc(2026, 11, 23, 10);
  Future<T> day<T>(int n, Future<T> Function() f) =>
      withClock(Clock.fixed(day1.add(Duration(days: n))), f);

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({
      'settings_v1': jsonEncode({'lat': 52.09, 'lon': 5.12, 'placeName': 'U'}),
    });
    debugPhoneZone = 'Europe/Amsterdam';
    AutoBackup.folder = folder = FakeFolder();
    await SharedPreferencesAsync()
        .setString('sun_log_v2', '{"own":["2026-11-20|washer"]}');
    await day(0, () => AutoBackup.turnOn(folder.toPick!));
  });
  tearDown(AutoBackup.resetForTest);
  tearDown(() => debugPhoneZone = null);

  const good = 'sunmoment-backup-2026-11-23.json';

  for (final (what, key) in [
    ('the runs', 'sun_log_v2'),
    ('the generation', 'yield_log_v1'),
    ('the moved kWh', 'shift_log_v1'),
  ]) {
    test('$what break: weeks of new backups never delete the last good one',
        () async {
      expect(folder.files[good], contains('2026-11-20|washer'));
      await SharedPreferencesAsync().setString(key, '{"own":["2026-1');
      for (var week = 1; week <= 6; week++) {
        expect(await day(7 * week, AutoBackup.run), AutoBackupRun.written);
      }
      expect(folder.files.keys, contains(good));
      expect(folder.files, hasLength(lessThanOrEqualTo(3)));
      final s = await AutoBackup.load();
      expect(s.keepLogFile, good);
      expect(s.keepFile, isNull);
    });
  }

  test('off and on again still knows it, and its day is not written over',
      () async {
    await SharedPreferencesAsync().setString('sun_log_v2', 'nonsense');
    await day(0, () => AutoBackup.run(force: true));
    expect(folder.files[good], contains('2026-11-20|washer'));
    await AutoBackup.turnOff();
    await day(1, () => AutoBackup.turnOn(folder.toPick!));
    for (var week = 1; week <= 4; week++) {
      await day(7 * week, AutoBackup.run);
    }
    expect(folder.files[good], contains('2026-11-20|washer'));
  });

  test('healthy logs: no extra file is kept', () async {
    for (var i = 1; i <= 4; i++) {
      await SharedPreferencesAsync().setString(
          'sun_log_v2', '{"own":["2026-11-2$i|washer"]}');
      await day(7 * i, AutoBackup.run);
    }
    expect((await AutoBackup.load()).keepLogFile, isNull);
    expect(folder.files, hasLength(2));
  });
}
