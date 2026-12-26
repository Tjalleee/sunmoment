// Every way to a setting that a text names exists for the home that reads
// it: Settings is drawn for each kind of home, and each part of the path
// must stand there, in the group the path names.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/settings_screen.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _nl({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    contract: contract);

/// The homes a text can be about.
final _homes = <String, Settings Function()>{
  'panels': _nl,
  'panels, car, boiler, battery': () => _nl()
    ..evPhases = 1
    ..boiler = BoilerKind.electric
    ..battery = BatteryKind.home,
  'panels, cheap hours': () => _nl(contract: _night),
  'balcony set': () => _nl()..plugInSolar = true,
  'no panels, one price': () => _nl(panels: false),
  'no panels, cheap hours': () => _nl(panels: false, contract: _night)
    ..evPhases = 3
    ..boiler = BoilerKind.electric,
  'no panels, hourly prices': () => _nl(panels: false)..dynamicContract = true,
  'off-grid': () => _nl()..offGrid = const OffGrid(),
};

/// The texts below [root], per main group of Settings.
Future<Map<String, Set<String>>> _settings(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1200, 60000);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: SettingsScreen(settings: s, openPanelDetails: true)));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
  Set<String> textsIn(Finder f) => {
        for (final e in find
            .descendant(of: f, matching: find.byType(RichText))
            .evaluate())
          (e.widget as RichText).text.toPlainText().replaceAll('\u2060', '')
      };
  return {
    for (var i = 1; i <= 7; i++)
      if (find.byKey(ValueKey('hoofd$i')).evaluate().isNotEmpty)
        switch (i) {
          1 => S.grpPlaatsPanelen,
          2 => S.stroomEnPrijs,
          3 => S.grpApparaten,
          4 => S.grpMeldingenThuis,
          5 => S.grpApp,
          6 => S.volledigTitel,
          _ => S.grpHulp,
        }: textsIn(find.byKey(ValueKey('hoofd$i'))),
  };
}

/// Why [path] ("Plaats en panelen → Panelen en batterij") leads nowhere in
/// [groups], or null.
String? _missing(String path, Map<String, Set<String>> groups) {
  var parts = path.split(RegExp(' [→←] '));
  if (parts.first == S.instellingen) parts = parts.sublist(1);
  final group = groups[parts.first];
  if (group == null) return 'no group "${parts.first}" for "$path"';
  for (final p in parts) {
    if (!group.contains(p)) return '"$p" is not in "${parts.first}" ($path)';
  }
  return null;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  for (final lang in [AppLanguage.nl, AppLanguage.en, AppLanguage.ar]) {
    for (final home in _homes.entries) {
      testWidgets('${lang.name}, ${home.key}: every named place is there',
          (t) async {
        useLanguage(lang);
        final s = home.value();
        final groups = await _settings(t, s);
        final wrong = <String>{};
        void check(String? path) {
          final m = path == null ? null : _missing(path, groups);
          if (m != null) wrong.add(m);
        }

        // "Waar rekent de app mee?" and "Waarom?".
        for (final r in assumptionRows(s)) {
          check(r.where);
        }
        // The safe start names the part of every setting it can reset.
        for (final k in settingsKeyInfo.keys) {
          final path = resetGroupPath(k, settings: s);
          // Rows that this home has no part for name none.
          if (path == null) continue;
          final group = settingsKeyInfo[k]!.group;
          // The home's own kind decides whether the part is there at all.
          if (group == ResetGroup.offGrid && s.offGrid == null) continue;
          check(path);
        }
        // Texts any home can meet.
        check(settingsPath(S.grpPlaatsPanelen, S.grpPlaats)); // ogWeerVoor
        check(settingsPath(S.grpMeldingenThuis, S.grpThuisWeg));
        check(settingsPath(S.grpHulp, S.privacyBronnen)); // nieuwJuridisch
        check(S.volledigTitel); // gratisVragenUitleg2
        check(settingsPath(S.grpApp, S.jeGegevens)); // verhuisNotitie
        if (s.evPhases > 0 && s.offGrid == null) check(carSettingsPath(s));
        if (s.hasPanels) {
          check(settingsPath(
              S.grpPlaatsPanelen, settingsPath(S.grpDak, S.meerDetails)));
        }
        expect(wrong, isEmpty);
      });
    }
  }
}
