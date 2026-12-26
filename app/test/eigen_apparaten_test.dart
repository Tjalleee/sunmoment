// The user's own appliances (17 October 2026).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/theme.dart';
import 'helpers_settings.dart';

Settings base() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

const bread = CustomAppliance(
    id: 'eigen_1', name: 'Broodmachine', watt: 700, minutes: 180);

Future<DayPlan> plan(Settings s) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 6, 15),
          cloudFactorPerDay: const [1.0])
      .forecast(latitude: s.lat, longitude: s.lon, days: 1);
  final sys = s.toPvSystem();
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(sys, steps, s.lat, s.lon),
    appliances: s.toAppliances(),
    someoneHome: s.someoneHome,
    capacityKw: sys.ratedAcKw,
  );
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  test('nothing changes without own appliances', () {
    final s = base();
    expect(s.customAppliances, isEmpty);
    expect(Settings.fromJson({'placeName': 'U', 'lat': 52.1, 'lon': 5.1})
        .customAppliances, isEmpty);
  });

  test('saved, and nonsense is dropped', () {
    final s = base()..customAppliances = [bread];
    final back = Settings.fromJson(s.toJson());
    expect(back.customAppliances.single.name, 'Broodmachine');
    expect(back.customAppliances.single.watt, 700);
    final odd = Settings.fromJson({
      ...base().toJson(),
      'customAppliances': [
        {'id': 'x', 'name': 'a', 'watt': 1, 'minutes': 1},
        {'id': 'eigen_2', 'name': ' ', 'watt': 500, 'minutes': 60},
        {'id': 'eigen_3', 'name': 'Kachel?', 'watt': 9000, 'minutes': 9999},
      ],
    });
    final c = odd.customAppliances.single;
    expect(c.watt, CustomAppliance.maxWatt);
    expect(c.minutes, CustomAppliance.maxMinutes);
    expect(c.mayRunAway, isFalse);
  });

  test('planned after the washer and dishwasher, by its own name', () async {
    final s = base()
      ..customAppliances = [
        const CustomAppliance(
            id: 'eigen_1', name: 'Airco', watt: 3000, minutes: 240)
      ];
    final p = await plan(s);
    // The two machines in the order that gives the most sun; the own one
    // never before them.
    expect(p.runs.map((r) => r.appliance.id).take(2),
        unorderedEquals(['wasmachine', 'vaatwasser']));
    expect(p.runs.last.appliance.id, 'eigen_1');
    expect(p.runs, hasLength(3));
    // The active settings name their own appliances (Settings.load, save,
    // Today); planning alone no longer does (review 5, §8.2).
    s.useOwnNames();
    expect(S.applianceName('eigen_1'), 'Airco');
    final text = buildShareText(
        plan: p,
        nowUtc: DateTime.utc(2027, 6, 15, 4),
        isToday: true,
        lowSunLine: '',
        roofTz: 'UTC');
    expect(text, contains('Airco'));
  });

  test('not while nobody is home, unless allowed', () async {
    final s = base()
      ..someoneHome = false
      ..applianceIds = {}
      ..customAppliances = [bread];
    expect((await plan(s)).runs, isEmpty);
    // update 4 (#14): allowed away, but with a timer: without one
    // nobody is there to switch it on.
    s.customAppliances = [bread.copyWith(mayRunAway: true)];
    expect((await plan(s)).runs, isEmpty);
    s.customAppliances = [
      bread.copyWith(mayRunAway: true, timerKind: TimerKind.startIn)
    ];
    expect((await plan(s)).runs.single.appliance.id, 'eigen_1');
  });

  test('a steady load is heavy for its whole run', () {
    expect(bread.toAppliance().peakDuration, const Duration(minutes: 180));
    expect(bread.copyWith(heavyAtStart: true).toAppliance().peakDuration,
        const Duration(minutes: 15));
  });

  testWidgets('settings: add one from an example, change it, remove it',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    t.view.physicalSize = const Size(1080, 12000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = base();
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: SettingsScreen(settings: s),
    ));
    await openSettingsGroups(t);
    // In view first: the screen is longer than the test window.
    await t.ensureVisible(find.text(S.eigenApparaatToevoegen));
    await t.pumpAndSettle();
    await t.tap(find.text(S.eigenApparaatToevoegen));
    await t.pumpAndSettle();
    // Saving needs a name.
    expect(
        t.widget<FilledButton>(find.widgetWithText(FilledButton, S.opslaan))
            .onPressed,
        isNull);
    await t.tap(find.text(S.voorbeeldEbike));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, S.opslaan));
    await t.pumpAndSettle();
    expect(s.customAppliances.single.name, S.voorbeeldEbike);
    expect(s.customAppliances.single.mayRunAway, isFalse);
    // r4-m5: 4.5 h (Bosch, internal notes).
    expect(find.text(S.eigenSamenvatting(150, 270)), findsOneWidget);
    final saved = await t.runAsync(Settings.load);
    expect(saved!.customAppliances.single.watt, 150);
    // Change the name (its row; the name is also under "how often").
    // The first: its own row (N16, kMachineNotes: a note row below has the
    // name too).
    await t.ensureVisible(
        find.widgetWithText(ListTile, S.voorbeeldEbike).first);
    await t.pump();
    await t.tap(find.widgetWithText(ListTile, S.voorbeeldEbike).first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Fietsaccu');
    await t.tap(find.widgetWithText(FilledButton, S.opslaan));
    await t.pumpAndSettle();
    expect(s.customAppliances.single.name, 'Fietsaccu');
    // Remove it.
    await t.tap(find.widgetWithText(ListTile, 'Fietsaccu').first);
    await t.pumpAndSettle();
    await t.tap(find.text(S.weghalen));
    await t.pumpAndSettle();
    expect(s.customAppliances, isEmpty);
  });
}
