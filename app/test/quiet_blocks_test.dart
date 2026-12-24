import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  tearDown(() {
    quietHalfHoursEnabled = kQuietHalfHours;
    secondQuietBlockEnabled = kSecondQuietBlock;
    ownAwakeHoursEnabled = kOwnAwakeHours;
    setAwakeHours(7, 22);
  });

  test('switches: half hours off, second block on', () {
    expect(kQuietHalfHours, isFalse);
    expect(kSecondQuietBlock, isTrue);
  });

  test('half hours: stored and read back, used only when on', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..rhythm = HomeRhythm(
          quietHours: true,
          quietFromHour: 22,
          quietFromMinute: 30,
          quietToHour: 6,
          quietToMinute: 30);
    final back = Settings.fromJson(s.toJson());
    expect(back.quietFromMinute, 30);
    expect(back.quietToMinute, 30);
    quietHalfHoursEnabled = false;
    expect(back.quietRange, const QuietHours(22, 6));
    quietHalfHoursEnabled = true;
    final q = back.quietRange!;
    expect(q.containsWall(DateTime(2026, 1, 1, 22, 15)), isFalse);
    expect(q.containsWall(DateTime(2026, 1, 1, 22, 30)), isTrue);
    expect(q.containsWall(DateTime(2026, 1, 1, 6, 45)), isFalse);
  });

  test('older settings are written as before', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..rhythm = HomeRhythm(quietHours: true, quietFromHour: 23);
    final j = s.toJson();
    expect(j['quietHours'], {'on': true, 'from': 23, 'to': 7});
    expect(j.containsKey('quietHours2'), isFalse);
    expect(j.containsKey('awakeHours'), isFalse);
  });

  test('second block: midday rest beside the night, only when on', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)..rhythm = HomeRhythm(quietHours: true, quiet2: true);
    final back = Settings.fromJson(s.toJson());
    final noon = DateTime(2026, 1, 1, 14);
    secondQuietBlockEnabled = false;
    expect(back.quietRange!.containsWall(noon), isFalse);
    secondQuietBlockEnabled = true;
    expect(back.quietRange!.containsWall(noon), isTrue);
    expect(back.quietRange!.containsWall(DateTime(2026, 1, 1, 23)), isTrue);
    expect(back.quietRange!.containsWall(DateTime(2026, 1, 1, 12)), isFalse);
    final only = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)..rhythm = HomeRhythm(quiet2: true);
    expect(only.quietRange!.containsWall(noon), isTrue);
    expect(only.quietRange!.containsWall(DateTime(2026, 1, 1, 23)), isFalse);
  });

  test('own awake hours: stored, read back and handed on', () {
    ownAwakeHoursEnabled = true;
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)..setAwake(12, 24);
    expect(kAwakeUntilHour, 24);
    setAwakeHours(7, 22);
    final back = Settings.fromJson(s.toJson());
    expect(back.awakeFromHour, 12);
    expect(back.awakeUntilHour, 24);
    expect(kAwakeFromHour, 12);
    back.setAwake(20, 24);
    expect(back.awakeFromHour, 12);
  });
}
