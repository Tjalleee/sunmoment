// FLAG (14 November 2026): flag emoji showed as two "?" boxes on the iOS
// simulator. The place picker shows a country-code badge instead; no
// rendered text may contain regional-indicator code points.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'helpers_icon.dart';

bool _hasRegional(String s) =>
    s.runes.any((r) => r >= 0x1F1E6 && r <= 0x1F1FF);

void _expectNoFlags(WidgetTester t) {
  final texts = <String>[
    for (final w in t.widgetList<Text>(find.byType(Text)))
      w.data ?? w.textSpan?.toPlainText() ?? '',
    for (final w in t.widgetList<RichText>(find.byType(RichText)))
      w.text.toPlainText(),
    for (final w in t.widgetList<EditableText>(find.byType(EditableText)))
      w.controller.text,
  ];
  for (final s in texts) {
    expect(_hasRegional(s), isFalse, reason: 'flag emoji in "$s"');
  }
}

Widget _app(Widget child) => MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  testWidgets('town field and result list: badge, no flag emoji', (t) async {
    Place? picked;
    await t.pumpWidget(_app(StatefulBuilder(
        builder: (c, set) => PlacePicker(
            country: Country.nl,
            selected: picked,
            onSelected: (p) => set(() => picked = p)))));
    await t.pumpAndSettle();
    _expectNoFlags(t);
    await t.enterText(find.byType(TextField), 'zwo');
    await t.pumpAndSettle();
    // The result row leads with the badge.
    expect(find.widgetWithText(CountryBadge, 'NL'), findsWidgets);
    _expectNoFlags(t);
    await t.tap(find.text('Zwolle'));
    await t.pumpAndSettle();
    expect(picked?.name, 'Zwolle');
    // The chosen town's prefix in the field is the badge.
    expect(find.widgetWithText(CountryBadge, 'NL'), findsOneWidget);
    _expectNoFlags(t);
  });

  testWidgets('world picker and country list: badge, no flag emoji',
      (t) async {
    await t.pumpWidget(_app(Column(children: [
      CountryPicker(code: 'JP', onChanged: (_) {}),
      WorldPlacePicker(selected: null, countryCode: 'JP', onSelected: (_) {}),
    ])));
    await t.pumpAndSettle();
    expect(find.widgetWithText(CountryBadge, 'JP'), findsWidgets);
    await t.enterText(find.byType(TextField).last, 'tok');
    await t.pumpAndSettle();
    _expectNoFlags(t);
    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    _expectNoFlags(t);
  });

  testWidgets('no country: a globe, hidden from screen readers', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(const CountryBadge(null)));
    expect(findIcon(Icons.public), findsOneWidget);
    await t.pumpWidget(_app(const CountryBadge('nl')));
    expect(find.text('NL'), findsOneWidget);
    expect(find.bySemanticsLabel('NL'), findsNothing);
    h.dispose();
  });

  testWidgets('closed Settings screen: place summary without flag',
      (t) async {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Amsterdam', lat: 52.37, lon: 4.9);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    expect(find.textContaining('Amsterdam'), findsWidgets);
    _expectNoFlags(t);
  });

  testWidgets('onboarding: badge, no flag emoji', (t) async {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    _expectNoFlags(t);
  });
}
