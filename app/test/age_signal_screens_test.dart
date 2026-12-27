// The store's age signal on the screens (lib/data/age_signal.dart): with
// the switch off nothing changes; on, the line about 16 stands above the
// buttons to link housemates in every language, and "under 13" hides
// linking and mail to us, never the rest or the way to unlink.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/age_signal.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/crash_report.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings/help_group.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/household_ask.dart';

import 'huishouden_test.dart' show Phone;

Widget _app(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 300));
  }
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final line = find.byKey(const ValueKey('huis_onder_16'));
  final start = find.byKey(const ValueKey('huis_beginnen'));

  setUp(() {
    resetSyncThrottle();
    useLanguage(AppLanguage.nl);
    AgeSignal.debugReset();
    ageSignalEnabled = true;
    Phone(_home()).use();
  });
  tearDown(() {
    AgeSignal.debugReset();
    ageSignalEnabled = kAgeSignal;
    useLanguage(AppLanguage.nl);
  });

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(500, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('switch off: no line, and a kept value hides nothing',
      (t) async {
    ageSignalEnabled = false;
    AgeSignal.debugUnderThirteen = true;
    await t.pumpWidget(_app(const HouseholdScreen()));
    await _settle(t);
    expect(line, findsNothing);
    expect(find.text(S.huisStart), findsOneWidget);
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    expect(line, findsNothing);
  });

  testWidgets('switch on: the line in every language, above the buttons',
      (t) async {
    final seen = <String>{};
    for (final l in AppLanguage.values) {
      useLanguage(l);
      await t.pumpWidget(_app(HouseholdScreen(key: ValueKey(l))));
      await _settle(t);
      expect(line, findsOneWidget, reason: l.name);
      expect(S.huisOnder16, contains('16'), reason: l.name);
      expect(t.getTopLeft(line).dy,
          lessThan(t.getTopLeft(find.text(S.huisStart)).dy));
      seen.add(S.huisOnder16);
    }
    expect(seen.length, greaterThanOrEqualTo(23));
  });

  testWidgets('switch on: also above the code field', (t) async {
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    expect(line, findsOneWidget);
  });

  testWidgets('under 13: no way to link; it goes while the screen is open',
      (t) async {
    await t.pumpWidget(_app(const HouseholdScreen()));
    await _settle(t);
    expect(start, findsOneWidget);
    AgeSignal.debugUnderThirteen = true;
    await t.pump();
    expect(start, findsNothing);
    expect(find.text(S.huisStart), findsNothing);
    expect(find.text(S.huisHebCode), findsNothing);
  });

  testWidgets('under 13 and linked already: no code, but a way to unlink',
      (t) async {
    tall(t);
    await t.runAsync(
        Household.create().withSync(DateTime.utc(2026, 6, 1), 1).save);
    AgeSignal.debugUnderThirteen = true;
    await t.pumpWidget(_app(const HouseholdScreen(showCode: true)));
    await _settle(t);
    expect(find.byKey(const ValueKey('huis_nog_een_telefoon')), findsNothing);
    expect(find.text(S.huisNieuweCode), findsNothing);
    expect(find.text(S.huisOntkoppelen), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('under 13: the question on Today does not come', (t) async {
    debugHouseholdAskOff = false;
    addTearDown(() => debugHouseholdAskOff = true);
    Future<bool?> due() => t.runAsync(
        () => HouseholdAskCard.due(ownRuns: 3, linked: false));
    expect(await due(), isTrue);
    AgeSignal.debugUnderThirteen = true;
    expect(await due(), isFalse);
    await t.pumpWidget(_app(HouseholdAskCard(onChanged: () {})));
    expect(find.text(S.huisgenootVraag), findsNothing);
  });

  testWidgets('under 13: the start offers no housemate, the old phone stays',
      (t) async {
    tall(t);
    AgeSignal.debugUnderThirteen = true;
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('al_elders')));
    await _settle(t);
    expect(find.byKey(const ValueKey('verhuis_start')), findsOneWidget);
    expect(find.byKey(const ValueKey('huisgenoot_start')), findsNothing);
  });

  testWidgets('under 13: no feedback by mail; the rest of Help stays',
      (t) async {
    tall(t);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: Column(children: [
      HelpGroup(s: _home()),
      CrashReportCard(onClose: () {}),
      LanguagePicker(value: AppLanguage.pl, onChanged: (_) {}),
    ])))));
    await t.pump();
    final row = find.byKey(const ValueKey('bericht_rij'));
    final crash = find.byKey(const ValueKey('crash_rapport'));
    final note = find.byKey(const ValueKey('taal_niet_nagekeken'));
    final noteTap = find.ancestor(of: note, matching: find.byType(InkWell));
    expect(row, findsOneWidget);
    expect(crash, findsOneWidget);
    expect(noteTap, findsOneWidget);
    AgeSignal.debugUnderThirteen = true;
    await t.pump();
    expect(row, findsNothing);
    expect(crash, findsNothing);
    expect(note, findsOneWidget);
    expect(noteTap, findsNothing);
    expect(find.byKey(const ValueKey('hulp_melding_rij')), findsOneWidget);
    expect(find.byKey(const ValueKey('beveiliging')), findsOneWidget);
  });
}
