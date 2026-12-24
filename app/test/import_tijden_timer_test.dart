import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/solar_position.dart' show sunDownAfter;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/timer_question_card.dart';

void main() {
  group('own appliances from stored JSON', () {
    Map<String, dynamic> own(String id, Object? watt, Object? minutes) => {
          'id': '${CustomAppliance.idPrefix}$id',
          'name': 'Machine $id',
          'watt': watt,
          'minutes': minutes,
        };

    test('a broken entry drops only itself', () {
      final j = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12).toJson()
        ..['customAppliances'] = [
          own('1', 2000, 60),
          own('2', 2000, double.infinity),
          own('3', 'x', 60),
        ];
      final s = Settings.fromJson(j);
      expect(s.customAppliances.map((c) => c.id),
          ['${CustomAppliance.idPrefix}1']);
    });

    test('broken optional numbers fall back to their defaults', () {
      final c = CustomAppliance.fromJson({
        ...own('1', 2000, 60),
        'heavyMinutes': double.nan,
        'maxAheadHours': 'acht',
      })!;
      expect(c.heavyMinutes, 15);
      expect(c.maxAheadHours, 12);
    });
  });

  group('sunDownAfter', () {
    test('polar night: no sunset time from noon', () {
      // Tromsø, 15 December, 12:00 local time (11:00 UTC).
      expect(sunDownAfter(DateTime.utc(2026, 12, 15, 11), 69.65, 18.96),
          isNull);
    });
    test('an ordinary day still gives a time after noon', () {
      final from = DateTime.utc(2026, 12, 15, 11);
      final down = sunDownAfter(from, 52.37, 4.90);
      expect(down, isNotNull);
      expect(down!.isAfter(from), isTrue);
    });
    test('polar summer still gives null', () {
      expect(sunDownAfter(DateTime.utc(2026, 6, 21, 10), 69.65, 18.96),
          isNull);
    });
  });

  testWidgets('a double tap on the plan button saves once',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    s.applianceIds
      ..clear()
      ..add('wasmachine');
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TimerQuestionCard(settings: s, onChanged: () => calls++),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('timer_wasmachine_readyIn')));
    await tester.pump();
    final button = find.byKey(const ValueKey('timers_opslaan'));
    // Two taps in the same frame, before the first save is done.
    final press = tester.widget<FilledButton>(button).onPressed!;
    press();
    press();
    await tester.pumpAndSettle();
    expect(calls, 1);
  });
}
