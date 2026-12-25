// The notification check (feedback/diagnostics.dart): a background run or
// a weather forecast dated after "now" counts as fresh only within a
// small slack. A moment far ahead (the clock was wrong that night, or was
// set back since) is not "recent".
//
//   cd app && flutter test test/diagnose_klok_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';

final _now = DateTime.utc(2026, 12, 25, 12);

Diagnostics _diag({DateTime? run, DateTime? forecast}) => Diagnostics(
  app: const SystemInfo(
    versionName: '1',
    versionCode: 1,
    android: '15',
    sdk: 35,
    device: 'Google Pixel 8',
  ),
  settings: Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    language: AppLanguage.nl,
    country: Country.nl,
  ),
  notificationsAllowed: true,
  morningChannelOn: true,
  batteryUnrestricted: true,
  morningScheduled: true,
  lastForecastUtc: forecast,
  lastBackgroundRunUtc: run,
  unlocked: true,
);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  test('fresh: younger than the limit, and at most a little ahead', () {
    expect(freshAt(null, _now), isFalse);
    expect(freshAt(_now.subtract(const Duration(hours: 35)), _now), isTrue);
    expect(freshAt(_now.subtract(const Duration(hours: 36)), _now), isFalse);
    // A clock corrected by a few minutes.
    expect(freshAt(_now.add(const Duration(minutes: 5)), _now), isTrue);
    expect(freshAt(_now.add(clockSlack), _now), isTrue);
    expect(
      freshAt(_now.add(clockSlack + const Duration(minutes: 1)), _now),
      isFalse,
    );
    expect(freshAt(_now.add(const Duration(days: 365)), _now), isFalse);
  });

  test('a run dated a year ahead is not shown as a recent run', () {
    final ahead = _now.add(const Duration(days: 365));
    final lines = notificationCheck(_diag(run: ahead), nowUtc: _now);
    expect(lines.last.ok, isFalse);
    expect(lines.last.text, S.checkAchtergrondOudHier(shownLocal(ahead)));
    // A run of an hour ago stays fine.
    final ago = _now.subtract(const Duration(hours: 1));
    final fine = notificationCheck(_diag(run: ago), nowUtc: _now);
    expect(fine.last.ok, isTrue);
    expect(fine.last.text, S.checkAchtergrond(shownLocal(ago)));
  });

  test('the one problem named first sees that run too', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final ahead = _now.add(const Duration(days: 365));
    final p = notificationProblem(_diag(run: ahead), nowUtc: _now);
    expect(p?.text, S.checkAchtergrondOudHier(shownLocal(ahead)));
    expect(
      notificationProblem(
        _diag(run: _now.subtract(const Duration(hours: 1))),
        nowUtc: _now,
      ),
      isNull,
    );
  });

  test('a weather forecast dated far ahead is not fresh either', () {
    final run = _now.subtract(const Duration(hours: 1));
    final bad = notificationChecklist(
      _diag(run: run, forecast: _now.add(const Duration(days: 30))),
      nowUtc: _now,
    );
    expect(bad.last.ok, isFalse);
    final good = notificationChecklist(
      _diag(run: run, forecast: _now.subtract(const Duration(hours: 2))),
      nowUtc: _now,
    );
    expect(good.last.ok, isTrue);
  });
}
