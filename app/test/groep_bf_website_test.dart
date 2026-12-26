// The website's calculators and yield figures against the app: the same
// input must give the same answer (app/tool/website_build_test.py reads the
// same cases for the site's script).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/season_normal.dart';
import 'package:sunmoment/data/clear_share_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cases =
      jsonDecode(File('test/fixtures/site_sums.json').readAsStringSync())
          as Map<String, dynamic>;

  test('delay timer: the app sets what the website says', () {
    final day = DateTime.utc(2026, 6, 15);
    for (final c in (cases['timer'] as List).cast<Map<String, dynamic>>()) {
      final now = day.add(Duration(minutes: c['now'] as int));
      final run = Duration(minutes: c['run'] as int);
      final start = day.add(Duration(minutes: c['finish'] as int)).subtract(run);
      for (final (kind, key) in [
        (TimerKind.readyIn, 'readyIn'),
        (TimerKind.startIn, 'startIn')
      ]) {
        final a = Appliance.washer.copyWith(
            timerKind: kind,
            programDuration: run,
            timerStep: Duration(minutes: c['step'] as int));
        final i =
            timerInstruction(PlannedRun(appliance: a, startUtc: start), now);
        expect(i.startNow ? 0 : i.delay!.inMinutes, c[key], reason: '$key $c');
      }
    }
  });

  test('car: the app charges as long as the website says', () {
    for (final c in (cases['car'] as List).cast<Map<String, dynamic>>()) {
      final kwh = evKwhFromKm('${c['km']}', '${c['per100']}');
      expect(kwh, c['kwh'], reason: '$c');
      expect(
          evChargeTime(kwh!.toDouble(), (c['kw'] as num).toDouble()).inMinutes,
          c['minutes'],
          reason: '$c');
    }
  });

  test('yields per town on the website come from the model of the app',
      () async {
    await loadClearShares();
    final towns = (jsonDecode(
            File('../website/content/yields.json').readAsStringSync())
        as Map<String, dynamic>)['towns'] as Map<String, dynamic>;
    expect(towns, isNotEmpty);
    towns.forEach((key, t) {
      final lat = (t['lat'] as num).toDouble();
      final system = PvSystem(planes: [
        RoofPlane(azimuthDeg: lat < 0 ? 0 : 180, tiltDeg: 35, kwp: 4)
      ]);
      final months =
          typicalMonthKwh(system, lat, (t['lon'] as num).toDouble());
      expect(months[5] / modelMonthDays(6), closeTo(t['june'] as num, .1),
          reason: key);
      expect(months[11] / modelMonthDays(12), closeTo(t['december'] as num, .1),
          reason: key);
    });
  });
}
