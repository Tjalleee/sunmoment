import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';

void main() {
  test('a yield ten times too large or small for the panels is flagged', () {
    expect(yearlyKwhLooksOff(3500, 3.5), isFalse);
    expect(yearlyKwhLooksOff(35000, 3.5), isTrue);
    expect(yearlyKwhLooksOff(350, 3.5), isFalse);
    expect(yearlyKwhLooksOff(300, 4), isTrue);
    expect(yearlyKwhLooksOff(3500, null), isFalse);
    expect(yearlyKwhLooksOff(null, 3.5), isFalse);
  });

  test('a shared file with a non-IANA placeTz reads as no zone', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final j = s.toJson()..['placeTz'] = '../../etc';
    expect(Settings.fromJson(j).placeTz, isNull);
    j['placeTz'] = 42;
    expect(Settings.fromJson(j).placeTz, isNull);
    j['placeTz'] = 'America/Argentina/Buenos_Aires';
    expect(Settings.fromJson(j).placeTz, 'America/Argentina/Buenos_Aires');
  });

  testWidgets('a slope between the chips shows as its own chosen chip',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RoofTypeChips(tiltDeg: 22, onChanged: (_) {}))));
    final chip = t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, Strings.degrees(22)));
    expect(chip.selected, isTrue);
  });
}
