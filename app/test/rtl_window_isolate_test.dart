import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';

// A window of plain digits in a Hebrew sentence: the bidi algorithm treats
// the digits as right to left around the dash ("14:30–10:30") unless the
// whole window is isolated left to right (share text, roof-zone window).
void main() {
  tearDown(() => useRtlText(false));
  test('plain window isolated in a right-to-left language', () {
    useRtlText(true);
    expect(rangeText('10:30', '14:30'), '\u206610:30–14:30\u2069');
  });
  test('left-to-right language unchanged', () {
    expect(rangeText('10:30', '14:30'), '10:30–14:30');
  });
}
