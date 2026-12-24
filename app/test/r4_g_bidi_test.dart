// r4-g (review 4): clock times with an Arabic AM/PM mark inside a
// right-to-left sentence. Before, the price card's "أرخص وقت: 10:00 ص–11:50 ص"
// came out as "ص–11:50 ص 10:00": the digits after a right-to-left mark
// counted as Arabic numbers. Now every such time is isolated left to right
// (hhmm), and so is a whole window (windowText), as on the day's card.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The left edge of the character at [index] of [text] in an RTL line.
double _leftOf(String text, int index) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: const TextStyle(fontSize: 20)),
    textDirection: TextDirection.rtl,
  )..layout();
  final boxes = painter.getBoxesForSelection(
      TextSelection(baseOffset: index, extentOffset: index + 1));
  painter.dispose();
  return boxes.first.left;
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useClockStyle(const ClockStyle.h24());
  });

  test('a time with an Arabic mark is isolated; Latin marks and 24 h not', () {
    final at = DateTime(2026, 11, 3, 10);
    useClockStyle(const ClockStyle.h12(am: 'ص', pm: 'م'));
    expect(hhmm(at), '\u206610:00\u00A0ص\u2069');
    useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
    expect(hhmm(at), '10:00\u00A0AM');
    useClockStyle(const ClockStyle.h24());
    expect(hhmm(at), '10:00');
    expect(windowText(placeToUtc(at), placeToUtc(DateTime(2026, 11, 3, 11))),
        '10:00–11:00');
  });

  test('ar price card: start left of end, each mark right of its time', () {
    useClockStyle(const ClockStyle.h12(am: 'ص', pm: 'م'));
    final w = windowText(placeToUtc(DateTime(2026, 11, 3, 10)),
        placeToUtc(DateTime(2026, 11, 3, 13, 50)));
    final text = Strings.of(AppLanguage.ar)
        .prijsGoedkoopst('غسالة الملابس', w, nacht: false);
    final ten = text.indexOf('10:00');
    final am = text.indexOf('ص', ten);
    final dash = text.indexOf('–');
    final end = text.indexOf('1:50');
    final pm = text.indexOf('م', end);
    final xs = [for (final i in [ten, am, dash, end, pm]) _leftOf(text, i)];
    // "10:00 ص – 1:50 م", read from the left, as on the day's card.
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]),
          reason: 'position $i in ${xs.join(', ')}');
    }
  });

  test('ar expensive hours: the same order', () {
    useClockStyle(const ClockStyle.h12(am: 'ص', pm: 'م'));
    final text = Strings.of(AppLanguage.ar).prijsDuur(
        windowText(placeToUtc(DateTime(2026, 11, 3, 17)),
            placeToUtc(DateTime(2026, 11, 3, 21))),
        isToday: true);
    final five = text.indexOf('5:00');
    final dash = text.indexOf('–');
    final nine = text.indexOf('9:00');
    final xs = [for (final i in [five, dash, nine]) _leftOf(text, i)];
    expect(xs[1], greaterThan(xs[0]));
    expect(xs[2], greaterThan(xs[1]));
  });
}
