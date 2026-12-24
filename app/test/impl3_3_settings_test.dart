// impl3-3: place, roof and number-field fixes in Instellingen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/settings/place_group.dart';

void main() {
  test('a gable roof as parts turns both sides across the equator', () {
    final s = Settings(
        country: Country.world,
        placeName: 'Perth',
        placeCc: 'GB',
        lat: 56.4,
        lon: -3.4);
    s.roofParts = const [
      RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 10),
      RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 4),
    ];
    expect(turnToHemisphere(s, toSouth: true), isTrue);
    expect(s.roofParts!.map((p) => p.azimuthDeg), [0, 180]);
  });

  test('"Ja, ander dak" drops the old address fuse limit', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..powerLimitKw = 3;
    startRoofOver(s);
    expect(s.powerLimitKw, isNull);
  });

  test('an iPhone left quote folds away like an apostrophe', () {
    expect(foldForSearch('‘s-Her'), foldForSearch("'s-Her"));
  });

  testWidgets('DetailNumberField follows a value changed elsewhere',
      (t) async {
    double? v = 5;
    late StateSetter set;
    await t.pumpWidget(MaterialApp(
        home: Material(
            child: StatefulBuilder(builder: (c, ss) {
      set = ss;
      return DetailNumberField(
          label: 'x', helper: '', suffix: 'kW', value: v, min: 0, max: 100, onChanged: (n) => v = n);
    }))));
    expect(find.text('5'), findsOneWidget);
    set(() => v = null);
    await t.pump();
    expect(find.text('5'), findsNothing);
  });
}
