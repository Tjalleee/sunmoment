// A line that names an assumption opens the place in Settings where it is
// put right: "Waar rekent de app mee?" and "Waarom?".
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/why_sheet.dart';

Settings _s() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: home,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  test('every line with a way to Settings can be tapped, and no other', () {
    for (final s in [
      _s(),
      _s()..boiler = BoilerKind.values[1],
      _s()..offGrid = const OffGrid(),
      _s()
        ..hasPanels = false
        ..evPhases = 1,
      _s()
        ..plugInSolar = true
        ..panels = 2,
    ]) {
      for (final r in assumptionRows(s)) {
        expect(r.spot != null, r.where != null, reason: r.text);
      }
    }
  });

  testWidgets('every place opens its own group, with its target in view',
      (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final spot in SettingsSpot.values) {
      final s = _s();
      if (spot == SettingsSpot.offGrid) s.offGrid = const OffGrid();
      await t.pumpWidget(_app(SettingsScreen(
          key: UniqueKey(), settings: s, openAt: spot)));
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      final open = find.byWidgetPredicate((w) =>
          w.key is ValueKey &&
          spot.targets.contains((w.key as ValueKey).value));
      expect(open, findsWidgets, reason: spot.name);
      final top = t.getTopLeft(open.last).dy;
      expect(top, inInclusiveRange(0, 800), reason: spot.name);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a tap on "Overdag thuis" opens who is home', (t) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final handle = t.ensureSemantics();
    var changed = 0;
    await t.pumpWidget(_app(
        AssumptionsScreen(settings: _s(), onChanged: () => changed++)));
    final line = find.textContaining('Overdag thuis');
    expect(line, findsOneWidget);
    expect(find.semantics.byLabel(RegExp('Overdag thuis')),
        isSemantics(isButton: true, hasTapAction: true));
    await t.tap(line);
    await t.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('weekrooster')), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(changed, 1);
    handle.dispose();
  });

  testWidgets('"Waarom?" offers "Aanpassen" under an assumption', (t) async {
    final s = _s();
    await t.pumpWidget(_app(Scaffold(
        body: Builder(
            builder: (context) => TextButton(
                onPressed: () => showWhy(
                    context,
                    Why(title: 'Waarom', lines: [
                      const WhyLine('gewoon'),
                      WhyLine('aanname',
                          fix: (settings: s, spot: SettingsSpot.appliances)),
                    ])),
                child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text(S.voorstelAanpassen), findsOneWidget);
    await t.tap(
        find.byKey(const ValueKey('waarom_aanpassen_appliances')));
    await t.pumpAndSettle();
    expect(find.byType(WhySheet), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('groep3')), findsOneWidget);
  });

  testWidgets('the list fits 320 dp with large text', (t) async {
    t.view.physicalSize = const Size(320, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(AssumptionsScreen(settings: _s()), textScale: 2));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
