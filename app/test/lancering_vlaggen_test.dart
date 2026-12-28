// LAUNCH-FLAGS (16 November 2026, internal notes):
// every flag feature is tested and improved so it can be on at the
// official launch. Which switches are on, and the repairs made on the
// way (each test failed before its repair).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';

import 'onboarding_test.dart' show app;

void main() {
  test('the launch set of switches', () {
    // On at the launch (reasons: lancering-vlaggen-2026-11.md).
    for (final on in [
      kWeekMessage,
      kRecordDay,
      kPriceAlert,
      kMonthMessage,
      kNewLook,
      kDeviceRefind,
      kBatteryPair,
      kHuaweiBatteryCheck,
      kEveningBattery,
      kRunOngoing,
      kWhenShortcut,
      kPhoneRegion,
      kDayShare,
      kBatteryAsk,
      kFacts,
      kDryerLabelKwh,
      kSolsticeLine,
      // GROUP-X (angle 231): a repair, on.
      kAnswerFade,
      // V6: "Regels in jouw land", every rule with its source.
      kRulesScreen,
      // The yield card on Today: on since 24 November 2026 (owner).
      kYesterdayOnToday,
      // More than one house: on since 30 November 2026 (tester).
      kHouses,
      // Own weather first in the ten countries: on since 10 December 2026
      // (owner, after the weather comparison).
      kOwnWeatherFirst,
      // Release 1.0.33 (owner, 23 December 2026): linking for everyone,
      // safe pairing, the encrypted backup of links, the notice of changed
      // terms and the Japanese prices (JEPX: showing allowed in writing).
      kDeviceLinkForAll,
      kSafePairForAll,
      kBackupSecretsForAll,
      kLegalChangeNotice,
      kJepxPrices,
      // New Zealand's price forecast: on since 27 December 2026.
      kNzPrices,
    ]) {
      expect(on, isTrue);
    }
    // Off: outside setup, real-device tests or a decision against.
    for (final off in [
      kTipCard,
      kSkyCardNoPanels,
      kRuleRevocations,
      kMeasuredSavings,
      kWeekProposalOnToday,
      kPriceCardWithPanels,
      // Dutch prices: built ahead, off until a written licence.
      kNlPrices,
      // Ontario: built 22 December 2026, off until IESO answers about
      // the zonal price (internal notes, item 14b).
      kIesoPrices,
      // Poland: built 27 December 2026, off until PSE confirms that its
      // rule for reuse covers the API.
      kPlPrices,
      // Our own estimate of the Dutch price: off until the owner decides.
      kPriceEstimate,
    ]) {
      expect(off, isFalse);
    }
  });

  group('phone region (kPhoneRegion)', () {
    const channel = MethodChannel('app.sunmoment/system');

    Future<String> countryLine(WidgetTester t, String? region,
        {Duration offset = const Duration(hours: 1)}) async {
      t.view.physicalSize = const Size(1080, 3600);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      final before = debugClockOffset;
      debugClockOffset = offset;
      addTearDown(() => debugClockOffset = before);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (c) async => c.method == 'phoneRegion' ? region : null);
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      phoneRegionEnabled = true;
      addTearDown(() => phoneRegionEnabled = kPhoneRegion);
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      final line = find.byKey(const ValueKey('taal_land_regel'));
      return [
        for (final w in t.widgetList<Text>(
            find.descendant(of: line, matching: find.byType(Text))))
          w.data ?? w.textSpan?.toPlainText() ?? ''
      ].join(' ');
    }

    testWidgets('a Belgian SIM with a Dutch phone: Belgium', (t) async {
      expect(await countryLine(t, 'BE'), contains(S.countryName(Country.be)));
    });

    testWidgets('a far-away SIM on a European clock: no guess', (t) async {
      // A US SIM in Utrecht (review 15 A3 for the language's region).
      final line = await countryLine(t, 'US');
      expect(line, contains(S.countryName(Country.nl)));
    });

    testWidgets('no answer (iOS without region, a tablet): as before',
        (t) async {
      expect(await countryLine(t, null), contains(S.countryName(Country.nl)));
    });
  });

  test('facts (kFacts): "Salderen stopt op 1 januari 2027" ends that day', () {
    useLanguage(AppLanguage.nl);
    final first = weetjesInfo(Country.nl).first;
    expect(S.weetjes(Country.nl).first.$1, contains('2027'));
    expect(first.shownOn('2026-12-31'), isTrue);
    expect(first.shownOn('2027-01-01'), isFalse);
  });

  test('iOS quick action "Wanneer?" has its own symbol, not the check mark',
      () {
    // kWhenShortcut: AppDelegate.swift picks the icon by id; without its
    // own case "vraag" showed the check mark of "Wasmachine aangezet".
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(swift, contains('case "vraag": symbol = "questionmark.circle"'));
  });
}
