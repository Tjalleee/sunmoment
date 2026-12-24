// The credits that the source check of 20 December 2026 found missing
// (internal notes, BL-03, BL-04, BL-07). The
// wording NASA asks for is on https://eclipse.gsfc.nasa.gov/SEpubs/copyright.html
// (read 20 December 2026).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final main = File('lib/main.dart').readAsStringSync().replaceAll("'\n        '", '');
  test('BL-03: the NASA credit for the eclipse predictions', () {
    expect(main, contains('Eclipse predictions courtesy of Fred Espenak, NASA/Goddard Space Flight Center, from eclipse.gsfc.nasa.gov.'));
  });
  test('BL-04: the Energinet dataset for the price zone of a grid company', () {
    expect(main, contains('ConsumptionGridAreaHour'));
  });
  test('BL-07: CLDR also for currencies and region names', () {
    expect(main, contains('Country names, currency codes and region names from the Unicode'));
  });
}
