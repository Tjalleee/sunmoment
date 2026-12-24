// Review-001, Review-N1431/N1445 (review repository, 18 December 2026): while
// the pairing code (it holds the household key) or its QR is on screen,
// the screen asks Android for FLAG_SECURE (no screenshot, recording or
// recent-apps thumbnail); as soon as the code is closed or the screen
// goes, it allows them again.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';

import 'huishouden_test.dart' show Phone;

const _channel = MethodChannel('app.sunmoment/system');

/// Every `secureScreen` call, in order.
List<bool> _secureCalls() {
  final calls = <bool>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'secureScreen') {
      calls.add((call.arguments as Map)['on'] as bool);
      return true;
    }
    return null;
  });
  addTearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, null));
  return calls;
}

Widget _app() => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: const HouseholdScreen(),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    resetSyncThrottle();
    useLanguage(AppLanguage.nl);
  });

  testWidgets('linked: secure only while "Nog een telefoon koppelen" is open',
      (t) async {
    final calls = _secureCalls();
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.runAsync(() => Household.create()
        .withSync(DateTime.utc(2026, 6, 1), 1)
        .save());
    await t.pumpWidget(_app());
    await _settle(t);
    // The code is closed: nothing asked.
    expect(find.text(S.huisCodeUitleg), findsNothing);
    expect(calls, isEmpty);

    final row = find.byKey(const ValueKey('huis_nog_een_telefoon'));
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    expect(find.text(S.huisCodeUitleg), findsOneWidget);
    expect(calls, [true]);

    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    expect(calls, [true, false]);
  });

  testWidgets('not linked yet: the code shows, and leaving the screen frees it',
      (t) async {
    final calls = _secureCalls();
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.runAsync(() => Household.create().save());
    await t.pumpWidget(_app());
    await _settle(t);
    expect(find.text(S.huisCodeUitleg), findsOneWidget);
    expect(calls, [true]);

    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(calls, [true, false]);
  });

  testWidgets('a screen pushed on top frees it; coming back secures again',
      (t) async {
    final calls = _secureCalls();
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.runAsync(() => Household.create().save());
    await t.pumpWidget(_app());
    await _settle(t);
    expect(calls, [true]);

    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('other'))));
    await t.pumpAndSettle();
    expect(calls, [true, false]);

    nav.pop();
    await t.pumpAndSettle();
    expect(calls, [true, false, true]);
  });
}
