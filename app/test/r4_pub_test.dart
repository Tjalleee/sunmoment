// r4-pub (review 4, #57): the maths is public (MIT, Gala Apps). Every
// "Waarom?" / "Zo rekenen we" sheet and the promise "Elk getal heeft een
// som" link to the public repository, through the open-URL channel.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/why_sheet.dart';

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      locale: const Locale('nl'),
      home: Scaffold(body: child),
    );

const _system = MethodChannel('app.sunmoment/system');

List<String> _catchOpened(WidgetTester t) {
  final opened = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_system,
      (call) async {
    if (call.method == 'openUrl') {
      opened.add((call.arguments as Map)['url'] as String);
    }
    return true;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(_system, null));
  return opened;
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the repository is the public one, over https', () {
    final uri = Uri.parse(rekenregelsUrl);
    expect(uri.scheme, 'https');
    expect(uri.host, 'github.com');
    expect(uri.path, endsWith('/sunmoment/tree/main/app/lib/core'));
  });

  test('every language names it, in its own words', () {
    final seen = <String>{};
    for (final lang in AppLanguage.values) {
      final text = Strings.of(lang).rekenregelsOpenbaar;
      expect(text.trim(), isNotEmpty, reason: lang.name);
      expect(text, isNot(contains('http')), reason: lang.name);
      seen.add(text);
    }
    // pt and pt-BR may share it; the others differ.
    expect(seen.length, greaterThanOrEqualTo(AppLanguage.values.length - 1));
    expect(Strings.of(AppLanguage.nl).rekenregelsOpenbaar,
        'De rekenregels zijn openbaar');
  });

  for (final sources in [const <String>[], const ['Bright Sky (DWD)']]) {
    testWidgets(
        'the Why sheet links to the maths (${sources.length} sources)',
        (t) async {
      final opened = _catchOpened(t);
      await t.pumpWidget(_app(WhySheet(
          why: Why(
              title: S.zoRekenenWe,
              lines: const [WhyLine.sum('0,65 kWh × €0,31 = €0,20')],
              sources: sources,
              // A-23 (kRekenregelsScoped, on since 30 Nov 2026): the link
              // only under a sheet whose maths is in the public package.
              inPackage: true))));
      final link = find.byKey(const ValueKey('rekenregels_openbaar'));
      expect(link, findsOneWidget);
      expect(find.text(S.rekenregelsOpenbaar), findsOneWidget);
      await t.ensureVisible(link);
      await t.tap(link);
      await t.pump();
      expect(opened, [rekenregelsUrl]);
    });
  }

  testWidgets('"Elk getal heeft een som" names and opens it', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final opened = _catchOpened(t);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      locale: const Locale('nl'),
      home: const PrivacyScreen(languageCode: 'nl', country: Country.nl),
    ));
    await t.pumpAndSettle();
    final som = find.byKey(const ValueKey('belofte_som'));
    await t.scrollUntilVisible(som, 200,
        scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(find.text('${S.belofteSomCheck}\n${S.rekenregelsOpenbaar}'),
        findsOneWidget);
    await t.tap(som);
    await t.pump();
    expect(opened, [rekenregelsUrl]);
  });
}
