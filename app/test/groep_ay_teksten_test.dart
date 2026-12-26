// What a text promises, asks or names is true for the home that reads it.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/ev_charge.dart'
    show evAmpChoices, lowerAmpsThan;
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/morning_why.dart' show NotificationFix;
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart'
    show carBoilerTitle;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/top10_cards.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _home({bool panels = true, Contract? contract, Country? country}) =>
    Settings(
        country: country ?? Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        applianceIds: {'wasmachine', 'vaatwasser'},
        contract: contract);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Diagnostics _diag(Settings s, {bool unlocked = true}) => Diagnostics(
      app: const SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: 'Google Pixel 8'),
      settings: s,
      notificationsAllowed: true,
      morningChannelOn: true,
      batteryUnrestricted: true,
      morningScheduled: true,
      lastForecastUtc: DateTime.utc(2027, 5, 4, 11),
      lastBackgroundRunUtc: DateTime.utc(2027, 5, 4, 11),
      unlocked: unlocked,
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(1200, 60000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  test('the group a reset names is one this home has', () {
    final off = _home()..offGrid = const OffGrid();
    expect(resetGroupName('evKwh', settings: off), isNull);
    expect(resetGroupName('heatPumpKw', settings: off), isNull);
    expect(resetGroupName('allIn', settings: off), isNull);
    expect(resetGroupName('allIn', settings: _home()), S.stroomEnPrijs);
    final cheap = _home(panels: false, contract: _night);
    expect(resetGroupName('evKwh', settings: cheap), carBoilerTitle(cheap));
  });

  testWidgets('the trial card says where the change was made', (t) async {
    Future<void> show(Settings s) => t.pumpWidget(_app(Scaffold(
        body: TrialStartedCard(key: UniqueKey(), settings: s, onClose: () {}))));
    await show(_home());
    expect(find.textContaining(S.grpPlaatsPanelen), findsOneWidget);
    await show(_home(panels: false, contract: _night));
    expect(find.textContaining(S.grpPlaatsPanelen), findsNothing);
    expect(find.textContaining(S.stroomEnPrijs), findsOneWidget);
  });

  test('a problem with messages comes with the way to solve it', () {
    final now = DateTime.utc(2027, 5, 4, 12);
    final locked =
        notificationProblem(_diag(_home(country: Country.de), unlocked: false),
            nowUtc: now);
    expect(locked?.text, S.meldingenVolledig);
    expect(locked?.fix, NotificationFix.full);
    final off = _home(country: Country.de)
      ..morningNotification = false
      ..eveningNotification = false;
    final p = notificationProblem(_diag(off), nowUtc: now);
    expect(p?.text, S.checkGeplandUit);
    expect(p?.fix, NotificationFix.messages);
  });

  test('messages that never come are not called switched off', () {
    // No panels, one price: no message has a use, and Settings has no
    // switch for it.
    final s = _home(panels: false)
      ..morningNotification = false
      ..eveningNotification = false;
    expect(
        notificationProblem(_diag(s), nowUtc: DateTime.utc(2027, 5, 4, 12))
            ?.text,
        S.meldingenGeenTijd);
  });

  testWidgets('after the trial the messages lead to the purchase', (t) async {
    tall(t);
    await SharedPreferencesAsync()
        .setString('access_trial_start_utc', '2026-01-01T00:00:00.000Z');
    final s = _home();
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await settle(t);
    final open = find.byKey(const ValueKey('meldingen_volledig_open'));
    expect(open, findsOneWidget);
    await t.tap(open);
    await settle(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('hourly prices the app cannot show are not "one price"',
      (t) async {
    tall(t);
    Future<void> show(Contract? c) async {
      await t.pumpWidget(_app(SettingsScreen(
          key: UniqueKey(), settings: _home(panels: false, contract: c))));
      await settle(t);
    }

    await show(const Contract(kind: ContractKind.dynamic));
    expect(find.text(S.gratisVoorJouUurGeen), findsOneWidget);
    await show(null);
    expect(find.text(S.gratisVoorJouUurGeen), findsNothing);
    expect(find.text(S.gratisVoorJou(Access.trialDays)), findsOneWidget);
  });

  testWidgets('the purchase list names the boiler in the cheap hours',
      (t) async {
    tall(t);
    final s = _home(panels: false, contract: _night);
    final name = S.autoBoilerTitel(car: false, boiler: true);
    Future<void> show() async {
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: PaywallCard(
                  key: UniqueKey(), settings: s, onUnlocked: () {})))));
      await settle(t);
    }

    await show();
    expect(find.textContaining(name), findsNothing);
    s.boiler = BoilerKind.electric;
    await show();
    expect(find.textContaining(name), findsOneWidget);
  });

  test('the sunniest moment is promised only where it stays free', () {
    expect(sunStaysFree(_home(panels: false, contract: _night)), isFalse);
    expect(sunStaysFree(_home(country: Country.de)), isTrue);
    expect(sunStaysFree(_home()..offGrid = const OffGrid()), isTrue);
  });

  test('a sentence about other countries only where it helps', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.autoFaseUitleg(), isNot(contains('Canad')), reason: l.name);
      expect(s.autoFaseUitleg(), isNotEmpty, reason: l.name);
      // The Sunday message comes before the week it is about.
      expect(s.weekTitel(3), isNotEmpty);
    }
    expect(Strings.of(AppLanguage.en).autoFaseUitleg(noordAmerika: true),
        contains('Canad'));
    expect(Strings.of(AppLanguage.nl).weekTitel(3),
        isNot(contains('deze week')));
  });

  test('a lower charging current is advised only where there is one', () {
    final choices = evAmpChoices('NL');
    expect(lowerAmpsThan(choices.reduce((a, b) => a < b ? a : b), 'NL'),
        isFalse);
    expect(lowerAmpsThan(16, 'NL'), isTrue);
  });

  test('the price hints promise no amount of their own', () {
    // The savings also need the feed-in price.
    for (final l in AppLanguage.values) {
      for (final x in [
        Strings.of(l).prijsAndereOok,
        Strings.of(l).tariefBandLeeg,
      ]) {
        expect(RegExp(r'[.。]').allMatches(x).length, 1, reason: '${l.name}: $x');
      }
    }
  });
}
