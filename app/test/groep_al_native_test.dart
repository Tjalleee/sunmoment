// Group AL, native side: source tests, as the other native files have them
// (there is no phone in these tests), and the Dart half of each.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String kotlin(String name) =>
    File('android/app/src/main/kotlin/app/sunmoment/$name.kt')
        .readAsStringSync();

String between(String s, String from, String to) {
  final a = s.indexOf(from);
  expect(a, isNonNegative, reason: from);
  final b = s.indexOf(to, a + from.length);
  expect(b, isNonNegative, reason: to);
  return s.substring(a, b);
}

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final widget =
      File('ios/SunMomentWidget/SunMomentWidget.swift').readAsStringSync();
  final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
  final today = File('lib/ui/today.dart').readAsStringSync();

  test('opened again from the recent apps: the old tap is not done again', () {
    final take = between(kotlin('MainActivity'), 'private fun takeAction',
        'override fun configureFlutterEngine');
    final history = take.indexOf('FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return');
    expect(history, isNonNegative);
    expect(history, lessThan(take.indexOf('pendingAction = action')));
  });

  test('a mouse, a dock or another display does not start the app over', () {
    // Android restarts the activity, and with it Flutter and whatever was
    // being typed, for each kind of change that is not named here.
    final handled = RegExp(r'android:configChanges="([^"]*)"')
        .firstMatch(manifest)!
        .group(1)!
        .split('|');
    expect(handled,
        containsAll(['touchscreen', 'navigation', 'colorMode', 'keyboard']));
    // Bold text is read by Flutter at its start only: that one restarts.
    expect(handled, isNot(contains('fontWeightAdjustment')));
  });

  test('a copy of the day that does not fit puts the earlier one back', () {
    final write = between(kotlin('FolderBackup'), 'private fun write(',
        '/** The text of [name]');
    expect(write.indexOf('val before = read(context, tree, name)'),
        lessThan(write.indexOf('openOutputStream(doc, "wt")')));
    expect(
        RegExp(r'catch \(_: Exception\) \{\s*dropMade\(\)\s*putBack\(\)')
            .hasMatch(write),
        isTrue);
  });

  test("Android's pages for the app link to its own settings, through the "
      "app's own task", () {
    final link = between(
        manifest, 'android:name=".SettingsLinkActivity"', '</activity>');
    expect(link, contains('android.intent.category.NOTIFICATION_PREFERENCES'));
    expect(link, contains('android.intent.action.APPLICATION_PREFERENCES'));
    expect(link, contains('Theme.NoDisplay'));
    final kt = kotlin('SettingsLinkActivity');
    expect(kt, contains('FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP'));
    expect(kt, contains('ShortcutSync.secret(this)'));
    for (final action in ['meldingen', 'instellingen']) {
      expect(kt, contains('"$action"'));
      expect(today, contains("action == '$action'"));
    }
  });

  test('the back gesture shows where it goes on Android 14 and 15 too', () {
    expect(manifest, contains('android:enableOnBackInvokedCallback="true"'));
    expect(File('lib/ui/theme.dart').readAsStringSync(),
        contains('PredictiveBackPageTransitionsBuilder'));
  });

  test('iOS: a tap on the widget opens the day it shows', () {
    expect(widget, contains('c.action = onDay ? "vandaag" : "morgen"'));
    expect(widget, contains('.widgetURL(entry.content.tapURL)'));
    // From a cold start and while the app waits.
    expect(delegate, contains('connectionOptions?.urlContexts'));
    expect(delegate, contains('openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool'));
    // A link any app can open chooses a day and nothing more.
    final day = between(delegate, 'static func dayAction', 'private static');
    final hosts = RegExp(r'"([a-z]+)"')
        .allMatches(between(day, '[', ']'))
        .map((m) => m[1])
        .toList();
    expect(hosts, ['vandaag', 'morgen', 'beste']);
    for (final h in hosts) {
      expect(today, contains("action == '$h'"));
    }
  });

  test('iOS: the line above the Lock Screen clock, and an old plan there '
      'says its age', () {
    final families = between(widget, 'private static var families', 'var body');
    expect(families, contains('f.append(.accessoryInline)'));
    expect(families.indexOf('iOS 16.0'),
        lessThan(families.indexOf('.accessoryInline')));
    expect(widget, contains('c.old && !c.updated.isEmpty ? c.updated : c.lockLine'));
  });

  test('iOS: a Smart Stack turns to the widget when a run is still open', () {
    final entry = between(widget, 'struct SunEntry', 'struct Provider');
    expect(entry, contains('var relevance: TimelineEntryRelevance?'));
    expect(entry, contains('score: open ? 2 : 1'));
  });

  test('iOS: a picked file is measured before it is read', () {
    final pick = between(delegate, 'didPickDocumentsAt', 'WasCancelled');
    expect(pick.indexOf('.fileSizeKey'), isNonNegative);
    expect(pick.indexOf('if size > pickMax'),
        lessThan(pick.indexOf('Data(contentsOf: url)')));
  });
}
