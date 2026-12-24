// Afgewezen-B (review repo, herbeoordeling 18 Dec 2026): a SunSpec
// inverter that says St = 7 FAULT (model_101.json) shows one line on
// Today: "Je omvormer meldt een storing …". No code is explained.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/live_line.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  final now = DateTime.utc(2026, 6, 1, 11);

  group('SunSpec St', () {
    test('7 is FAULT, others are not, missing is unknown', () {
      expect(kSunSpecStFault, 7);
      LiveReading r(int? st) => SunSpecReader.toReading(
          SunSpecValues()
            ..inverterW = 0
            ..inverterState = st,
          now,
          'SMA');
      expect(r(7).inverterFault, isTrue);
      expect(r(4).inverterFault, isFalse);
      expect(r(8).inverterFault, isFalse);
      expect(r(null).inverterFault, isNull);
    });

    test('a fault alone is not an empty reading', () {
      expect(LiveReading(at: now, source: 'SMA', inverterFault: true).isEmpty,
          isFalse);
      expect(LiveReading(at: now, source: 'SMA', inverterFault: false).isEmpty,
          isTrue);
    });
  });

  group('merge', () {
    test('any FAULT wins; false only when one runs', () {
      final meter = LiveReading(at: now, source: 'HomeWizard', gridW: 300);
      final ok = LiveReading(
          at: now, source: 'SMA', pvW: 1000, inverterFault: false);
      final bad = LiveReading(
          at: now, source: 'SolarEdge', pvW: 0, inverterFault: true);
      expect(LiveService.merge([meter, ok, bad]).inverterFault, isTrue);
      expect(LiveService.merge([meter, ok]).inverterFault, isFalse);
      expect(LiveService.merge([meter, meter]).inverterFault, isNull);
    });
  });

  group('Today', () {
    testWidgets('fresh FAULT: the line, without "minder dan verwacht"',
        (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LiveLine(service: svc, expectedKw: (_) => 3.0))));
      svc.reading.value = LiveReading(
          at: clock.now().toUtc(),
          source: 'SMA',
          pvW: 0,
          inverterFault: true);
      await t.pump();
      expect(find.text(S.liveOmvormerStoring), findsOneWidget);
      expect(find.byKey(const ValueKey('live_minder_zon')), findsNothing);
      expect(S.liveOmvormerStoring, contains('installateur'));
    });

    testWidgets('a stale FAULT is not shown', (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(
          MaterialApp(home: Scaffold(body: LiveLine(service: svc))));
      svc.reading.value = LiveReading(
          at: clock.now().toUtc().subtract(const Duration(minutes: 5)),
          source: 'SMA',
          inverterFault: true);
      await t.pump();
      expect(find.text(S.liveOmvormerStoring), findsNothing);
    });

    test('every language has the sentence', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.liveOmvormerStoring.trim(), isNotEmpty, reason: '$l');
      }
    });
  });
}
