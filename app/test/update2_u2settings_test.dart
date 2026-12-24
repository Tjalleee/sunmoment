// Update 2, agent u2settings: Settings, the setup and their edges after the
// 100-researcher audit (internal notes: D7
// Settings part, D8, D9, D37, D38, D54, D60, D88 parts, D89 and lows).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart' show freshTrialFor;
import 'package:sunmoment/ui/settings/place_group.dart' show turnToHemisphere;
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show priceUnitOf;
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';

import 'helpers_settings.dart';

Widget _app(Widget home, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale:
          Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

/// São Paulo with panels, on Brazil's old net-metering scheme (GD I).
Settings _saoPaulo({bool legacy = true}) => Settings(
    country: Country.world,
    placeName: 'São Paulo',
    placeCc: 'BR',
    lat: -23.5,
    lon: -46.6,
    legacyNetting: legacy);

/// Utrecht with an own tariff where exporting pays as much as buying:
/// the time does not matter for the bill ([Settings.timingQuiet]).
Settings _timingQuiet() => _utrecht()
  ..ownTariff = const OwnTariff(price: 0.25, export: 0.25, currency: 'EUR')
  ..morningNotification = true;

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('D54 the old netting scheme as own netting', () {
    test('GD I: quiet timing and no trial days', () {
      expect(legacySchemeFor(Country.world, 'BR', null), isNotNull);
      final s = _saoPaulo();
      expect(s.legacyNettingOn, isTrue);
      expect(s.timingQuiet, isTrue);
      expect(s.nettingFreeOn(DateTime(2026, 11, 20)), isTrue);
      final no = _saoPaulo(legacy: false);
      expect(no.timingQuiet, isFalse);
      expect(no.nettingFreeOn(DateTime(2026, 11, 20)), isFalse);
    });

    test('only where the place has such a scheme, and with panels', () {
      final se = Settings(
          country: Country.world,
          placeName: 'Stockholm',
          placeCc: 'SE',
          lat: 59.3,
          lon: 18.1,
          legacyNetting: true);
      expect(se.legacyNettingOn, isFalse);
      expect(se.timingQuiet, isFalse);
      final noPanels = _saoPaulo()..hasPanels = false;
      expect(noPanels.legacyNettingOn, isFalse);
    });
  });

  group('D7 Settings and the scheduler read one rule', () {
    test('timing quiet: no daily message is on', () {
      final s = _timingQuiet();
      expect(s.timingQuiet, isTrue);
      expect(dailyMessagesSilent(s), isTrue);
      expect(messagesOn(s), isFalse);
      // No "Meldingen staan uit · Zet aan" that promises a message.
      phoneBlocksMessages.value = false;
      expect(messagesOffLineDue(s), isFalse);
      // Without the quiet: as before.
      final normal = _utrecht()..morningNotification = true;
      expect(dailyMessagesSilent(normal), isFalse);
      expect(messagesOn(normal), isTrue);
    });

    testWidgets('no switch, time or Sunday message that never comes',
        (t) async {
      weekMessageEnabled = true;
      addTearDown(() => weekMessageEnabled = kWeekMessage);
      replanAfterSettings = () async {};
      t.view.physicalSize = const Size(1080, 30000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _timingQuiet()..weekMessage = false;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openSettingsGroups(t);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('week_melding')), findsNothing);
      expect(find.byKey(const ValueKey('meldingen_aan')), findsNothing);
      expect(find.byKey(const ValueKey('meldingen_geen_tijd')),
          findsOneWidget);
      expect(find.text(S.tijdOchtendmelding), findsNothing);
    });
  });

  group('D9 the phone blocks: ask first, then its settings', () {
    late List<String> calls;
    setUp(() {
      calls = [];
      openAppSettingsPage = () async {
        calls.add('app');
        return true;
      };
      openDailyChannelPage = () async {
        calls.add('channel');
        return true;
      };
      readMessagesAllowed = () async => false;
      readDailyChannelOn = () async => null;
    });
    tearDown(() {
      readMessagesAllowed = () async => null;
      readDailyChannelOn = () async => null;
      phoneBlocksMessages.value = false;
      dailyChannelOff = false;
    });

    test('iOS never asked: the question, no dead end', () async {
      await checkPhoneBlocksMessages();
      expect(phoneBlocksMessages.value, isTrue);
      askMessagePermission = () async {
        calls.add('ask');
        // Allowed: the phone answers yes from now on.
        readMessagesAllowed = () async => true;
        return true;
      };
      await unblockMessages();
      expect(calls, ['ask']);
      expect(phoneBlocksMessages.value, isFalse);
    });

    test('refused: then the app settings', () async {
      await checkPhoneBlocksMessages();
      askMessagePermission = () async {
        calls.add('ask');
        return false;
      };
      await unblockMessages();
      expect(calls, ['ask', 'app']);
    });

    test('the daily channel off is blocked, with its own page', () async {
      readMessagesAllowed = () async => true;
      readDailyChannelOn = () async => false;
      await checkPhoneBlocksMessages();
      expect(phoneBlocksMessages.value, isTrue);
      expect(dailyChannelOff, isTrue);
      final s = _utrecht()
        ..morningNotification = false
        ..eveningNotification = true;
      expect(messagesOffLineDue(s), isTrue);
      await unblockMessages();
      expect(calls, ['channel']);
      readDailyChannelOn = () async => true;
      await checkPhoneBlocksMessages();
      expect(phoneBlocksMessages.value, isFalse);
    });
  });

  group('D8 every way out of Settings plans again', () {
    testWidgets('a change, then leaving: once; no change: never',
        (t) async {
      var runs = 0;
      replanAfterSettings = () async => runs++;
      t.view.physicalSize = const Size(1080, 30000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht()..morningNotification = true;
      final before = settingsReplanned.value;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.pumpWidget(_app(const SizedBox()));
      await t.pumpAndSettle();
      expect(runs, 0);
      expect(settingsReplanned.value, before);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      // A pause chosen here (as the pause sheet stores it).
      s.quietUntil = '2026-11-30';
      await t.pumpWidget(_app(const SizedBox()));
      await t.pumpAndSettle();
      expect(runs, 1);
      expect(settingsReplanned.value, before + 1);
    });

    testWidgets('Home pressed while in Settings', (t) async {
      var runs = 0;
      replanAfterSettings = () async => runs++;
      final s = _utrecht()..morningNotification = true;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      s.quietUntil = '2026-11-30';
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await t.pump();
      expect(runs, 1);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(_app(const SizedBox()));
      await t.pumpAndSettle();
      // Planned already: leaving does not plan the same again.
      expect(runs, 1);
    });

    test('iOS button words follow the language', () {
      const ids = ['sm|wasmachine:t|!n'];
      useLanguage(AppLanguage.nl);
      final nl = darwinCategoryWords(ids);
      useLanguage(AppLanguage.en);
      final en = darwinCategoryWords(ids);
      expect(nl, isNot(en));
      expect(en, contains(S.vandaagNiet));
    });
  });

  group('D37, D88 no fresh trial promised', () {
    test('only with nothing bought and no trial started', () {
      expect(freshTrialFor(null), isTrue);
      expect(
          freshTrialFor(const Access(trialStartUtc: null, purchased: false)),
          isTrue);
      expect(
          freshTrialFor(Access(
              trialStartUtc: DateTime.utc(2026, 9, 1), purchased: false)),
          isFalse);
      expect(freshTrialFor(const Access(trialStartUtc: null, purchased: true)),
          isFalse);
    });
  });

  group('D38 the undo bar of Settings', () {
    testWidgets('goes after ten seconds, and with Settings', (t) async {
      late BuildContext ctx;
      await t.pumpWidget(_app(Scaffold(body: Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }))));
      var undone = 0;
      SnackBar bar() => SnackBar(
          duration: const Duration(seconds: 10),
          persist: false,
          content: const Text('Gewijzigd'),
          action: SnackBarAction(label: 'Ongedaan', onPressed: () => undone++));
      showSettingsUndo(ScaffoldMessenger.of(ctx), bar());
      await t.pumpAndSettle();
      expect(find.text('Gewijzigd'), findsOneWidget);
      await t.pump(const Duration(seconds: 11));
      await t.pumpAndSettle();
      expect(find.text('Gewijzigd'), findsNothing);
      showSettingsUndo(ScaffoldMessenger.of(ctx), bar());
      await t.pumpAndSettle();
      hideSettingsUndo();
      await t.pumpAndSettle();
      expect(find.text('Gewijzigd'), findsNothing);
      expect(undone, 0);
    });
  });

  group('D60 the balcony set and the hemisphere', () {
    test('roof parts turn along with a move across the equator', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Perth',
          placeCc: 'GB',
          lat: 56.4,
          lon: -3.4);
      s.addPlugInPart();
      expect(s.hasRoofParts, isTrue);
      expect(s.roofParts!.every((p) => p.azimuthDeg == 180), isTrue);
      expect(turnToHemisphere(s, toSouth: true), isTrue);
      expect(s.roofParts!.every((p) => p.azimuthDeg == 0), isTrue);
      // A part set to the east stays east.
      s.roofParts = [s.roofParts!.first.copyWith(azimuthDeg: 90)];
      expect(turnToHemisphere(s, toSouth: true), isFalse);
      expect(s.roofParts!.first.azimuthDeg, 90);
    });

    test('the simple roof still turns; same half: nothing', () {
      final s = _utrecht();
      expect(turnToHemisphere(s, toSouth: false), isFalse);
      expect(turnToHemisphere(s, toSouth: true), isTrue);
      expect(s.azimuthDeg, 0);
    });
  });

  group('D88 the wording and the second buttons', () {
    test('en/de: the last away and pause day counts', () {
      final d = DateTime(2026, 11, 26);
      useLanguage(AppLanguage.en);
      // update 4 (u4texts, a50 #39): British "up to and including".
      expect(S.wegVandaag(S.datumMetDag(d), offGrid: false),
          contains('up to and including'));
      expect(S.pauzeCheck(S.datumMetDag(d)), contains('up to and including'));
      useLanguage(AppLanguage.de);
      expect(S.wegVandaag(S.datumMetDag(d), offGrid: false),
          contains('einschließlich'));
      expect(S.pauzeCheck(S.datumMetDag(d)), contains('einschließlich'));
    });

    testWidgets('a tonal button is quiet in the dark', (t) async {
      late BuildContext ctx;
      await t.pumpWidget(_app(
          Scaffold(body: Builder(builder: (c) {
            ctx = c;
            return Column(children: [
              FilledButton(
                  key: const ValueKey('hoofd'),
                  onPressed: () {},
                  child: const Text('a')),
              FilledButton.tonal(
                  key: const ValueKey('tweede'),
                  style: tonalButtonStyle(c),
                  onPressed: () {},
                  child: const Text('b')),
            ]);
          })),
          mode: ThemeMode.dark));
      Color bg(String key) {
        final m = t.widget<Material>(find.descendant(
            of: find.byKey(ValueKey(key)), matching: find.byType(Material)));
        return m.color!;
      }

      final scheme = Theme.of(ctx).colorScheme;
      expect(bg('hoofd'), kDarkButton);
      expect(bg('tweede'), scheme.secondaryContainer);
      expect(bg('tweede'), isNot(bg('hoofd')));
    });
  });

  group('D89 a move: the yield and the money', () {
    test('a yearly yield counts only near the place it was entered', () {
      final s = _utrecht()..yearlyKwh = 4000;
      expect(s.yearlyKwhForThesePanels, isTrue);
      // A corrected town nearby: still counts.
      s.lat = 52.4;
      s.lon = 4.9;
      expect(s.yearlyKwhForThesePanels, isTrue);
      // Sevilla: not; the model's own year counts.
      s.lat = 37.4;
      s.lon = -6.0;
      expect(s.yearlyKwhForThesePanels, isFalse);
      expect(s.yearlyKwhForThisPlace, isFalse);
      expect(s.yearlyFactor(), 1.0);
      // Kept through a save; a yield entered here counts again.
      final back = Settings.fromJson(s.toJson());
      expect(back.yearlyKwhForThisPlace, isFalse);
      back.yearlyKwh = 7000;
      expect(back.yearlyKwhForThesePanels, isTrue);
    });

    test('stored before this: the place as read (a migration)', () {
      final j = (_utrecht()..yearlyKwh = 4000).toJson()..remove('yearlyKwhAt');
      final s = Settings.fromJson(j);
      expect(s.yearlyKwhAt, [52.1, 5.1]);
      expect(s.yearlyKwhForThesePanels, isTrue);
      expect(settingsKeyInfo.containsKey('yearlyKwhAt'), isTrue);
      expect(settingsKeyInfo.containsKey('frozenWorth'), isTrue);
    });

    test('the years before a move keep their worth and currency', () {
      final today = DateTime(2026, 11, 20);
      final s = _utrecht();
      final nl = sunWorthRows(s, {2026: 100}, today).single;
      s.frozenWorth = freezeSunWorth(s, today);
      expect(s.frozenWorth[2026]?.currency, nl.currency);
      expect(s.frozenWorth[2026]?.perKwh, nl.perKwh);
      // Moved to the United Kingdom.
      s.country = Country.world;
      s.placeCc = 'GB';
      final after = sunWorthRows(s, {2026: 100}, DateTime(2027, 2, 1));
      expect(after.single.currency, nl.currency);
      expect(after.single.perKwh, nl.perKwh);
      // Kept through a save.
      final back = Settings.fromJson(s.toJson());
      expect(back.frozenWorth[2026]?.currency, nl.currency);
      expect(back.frozenWorth[2026]?.perKwh, nl.perKwh);
    });
  });

  group('lows', () {
    test('CHF: one unit in every price field, as the amounts', () {
      expect(priceUnitOf('CHF'), 'CHF');
      expect(priceUnitOf('EUR'), '€');
      expect(priceUnitOf('AUD'), 'AUD');
    });

    test('the date offered for the pause is the end of "1 week"', () {
      final today = DateTime(2026, 11, 20);
      expect(Settings.pauseLastDay(today, 7), DateTime(2026, 11, 26));
    });
  });
}
