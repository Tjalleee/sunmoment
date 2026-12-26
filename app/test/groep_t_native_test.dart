// The native side of what shows while the app is closed: source tests, as
// the other native files have them (there is no phone in these tests).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String kotlin(String name) =>
    File('android/app/src/main/kotlin/app/sunmoment/$name.kt')
        .readAsStringSync();

String between(String s, String from, String to) {
  final a = s.indexOf(from);
  expect(a, isNonNegative, reason: from);
  return s.substring(a, s.indexOf(to, a + from.length));
}

void main() {
  test('a page the phone refuses to open counts as not there: the next way '
      'is tried', () {
    final start = between(kotlin('SystemChannel'),
        'private fun start(', 'private fun appInfo');
    expect(start, contains('catch (e: ActivityNotFoundException)'));
    expect(start, contains('catch (e: SecurityException)'));
  });

  test('a changed clock redraws the widget before the Dart run, not for a '
      'correction of a few seconds', () {
    final receive = between(kotlin('ClockChangeReceiver'),
        'override fun onReceive', 'private fun enqueueRun');
    final redraw = receive.indexOf('SunMomentWidgetProvider.refreshAll',
        receive.indexOf('clockJumped(context)'));
    expect(redraw, isNonNegative);
    expect(redraw, lessThan(receive.indexOf('DELAY_SECONDS)', redraw)));
  });

  test('a back-up file that could not be filled is not left behind; one that '
      'was there already is never deleted', () {
    final write = between(kotlin('FolderBackup'), 'private fun write(',
        'private fun read(');
    expect(write, contains(')?.also { made = it } ?: return "failed"'));
    expect('dropMade()'.allMatches(write).length, 5);
    // Only the create branch notes the file.
    expect('made = it'.allMatches(write).length, 1);
  });
}
