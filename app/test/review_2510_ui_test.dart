// Screen fixes from the critical review of 25 October 2026.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';

Widget _wrap(Widget home, AppLanguage l, {double textScale = 1}) =>
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
      locale: Locale(l.languageCode, l.countryCode),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('a new own appliance never gets the id of a removed one', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final first = s.newCustomApplianceId();
    s.customAppliances.add(CustomAppliance(id: first, name: 'E-bike'));
    s.customAppliances.clear(); // removed
    final second = s.newCustomApplianceId();
    expect(second, isNot(first));
    // And the counter survives a restart.
    final back = Settings.fromJson(s.toJson());
    expect(back.newCustomApplianceId(), isNot(second));
    // Settings from before the counter: above the ids in use.
    final old = s.toJson()..remove('lastCustomApplianceNo');
    final legacy = Settings.fromJson(old)
      ..customAppliances.add(const CustomAppliance(id: 'eigen_4', name: 'x'));
    expect(legacy.newCustomApplianceId(), 'eigen_5');
    // Someone from before the counter removes their highest one.
    final older = Settings.fromJson(s.toJson()..remove('lastCustomApplianceNo'))
      ..customAppliances.addAll(const [
        CustomAppliance(id: 'eigen_1', name: 'a'),
        CustomAppliance(id: 'eigen_2', name: 'b'),
      ]);
    older.lastCustomApplianceNo = 0;
    older.retireCustomApplianceId('eigen_2');
    older.customAppliances.removeLast();
    expect(older.newCustomApplianceId(), 'eigen_3');
  });

  for (final l in AppLanguage.values) {
    testWidgets('setup buttons fit with large text (${l.name})', (t) async {
      t.view.physicalSize = const Size(360 * 3, 800 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      useLanguage(l);
      await t.pumpWidget(
          _wrap(OnboardingScreen(onFinished: (_) {}), l, textScale: 2.0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('own appliance buttons fit with large text (${l.name})',
        (t) async {
      t.view.physicalSize = const Size(360 * 3, 1600 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      useLanguage(l);
      await t.pumpWidget(_wrap(
          const CustomApplianceScreen(
              appliance: CustomAppliance(id: 'eigen_1', name: 'Airco'),
              isNew: false),
          l,
          textScale: 2.0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('back with changes in the own-appliance form asks first',
      (t) async {
    useLanguage(AppLanguage.nl);
    Object? result = 'not popped';
    await t.pumpWidget(_wrap(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<Object?>(
                    context,
                    MaterialPageRoute<Object?>(
                        builder: (_) => const CustomApplianceScreen(
                            appliance:
                                CustomAppliance(id: 'eigen_1', name: ''),
                            isNew: true)));
              },
              child: const Text('open'),
            ),
          ),
        ),
        AppLanguage.nl));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    // Unchanged: back just leaves.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(result, isNull);

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Pomp');
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text(S.wijzigingenBewaren), findsOneWidget);
    await t.tap(find.text(S.opslaan).last);
    await t.pumpAndSettle();
    expect(result, isA<CustomAppliance>());
    expect((result as CustomAppliance).name, 'Pomp');
  });
}
