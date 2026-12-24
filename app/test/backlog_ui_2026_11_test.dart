// BACKLOG-UI agent (16 November 2026, internal notes).
// Behind kNewLook (off for 1.0): one icon family (Material Symbols
// Outlined), a price tag instead of the euro sign, Today without panels
// and with one price filled with the ways on the app already has, crisper
// clouds on the light sky (review 6, §16.7) and a light tap felt on
// "Timer gezet", "Ongedaan maken", the day button and the steppers
// (review 6, §17.5). With the switch off nothing changes.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/savings_screen.dart' show ContractCompareScreen;
import 'package:sunmoment/ui/setup_fields.dart'
    show HeatPumpFields, ValueStepper;
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/one_price_ways.dart';
import 'package:sunmoment/ui/today/run_button.dart';

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: ListView(children: [child])),
        ),
      ),
    );

Settings _onePrice({Country country = Country.nl}) {
  final p = country.defaultPlace;
  return Settings(
    language: AppLanguage.nl,
    country: country,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
  )
    ..hasPanels = false
    ..contract = Contract(kind: ContractKind.single);
}

/// Every `Icons.<name>` written in lib/ (the source, not comments).
Set<String> _iconNamesInLib() {
  final names = <String>{};
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    for (final line in f.readAsLinesSync()) {
      if (line.trimLeft().startsWith('//')) continue;
      for (final m in RegExp(r'\bIcons\.(\w+)').allMatches(line)) {
        names.add(m.group(1)!);
      }
    }
  }
  return names;
}

void main() {
  // LAUNCH-FLAGS: the new look is on at the launch; these tests compare
  // both looks, so each starts from "off" and switches it on itself.
  setUp(() => newLookEnabled = false);
  tearDown(() => newLookEnabled = kNewLook);

  group('one icon family', () {
    test('every Material icon the app uses has its Symbol', () {
      final mapped = RegExp(r'^\s+Icons\.(\w+):', multiLine: true)
          .allMatches(File('lib/ui/app_icon.dart').readAsStringSync())
          .map((m) => m.group(1)!)
          .toSet();
      final used = _iconNamesInLib();
      expect(used.difference(mapped), isEmpty,
          reason: 'add these to symbolFor in lib/ui/app_icon.dart');
      // Every entry is a glyph of Material Symbols Outlined.
      for (final (icon, fill) in symbolFor.values) {
        expect(icon.fontFamily, 'MaterialSymbolsOutlined');
        expect(fill, anyOf(0, 1));
      }
    });

    test('no screen draws an Icon of its own: all go through AppIcon', () {
      final raw = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        // app_icon.dart draws the Icon; the theme's back and close
        // buttons are Symbols already.
        if (f.path.endsWith('app_icon.dart') || f.path.endsWith('theme.dart')) {
          continue;
        }
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].trimLeft().startsWith('//')) continue;
          if (RegExp(r'(?<![\w])Icon\(').hasMatch(lines[i])) {
            raw.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(raw, isEmpty);
    });

    test('filled only where the fill is the information', () {
      newLookEnabled = true;
      expect(appIconData(Icons.check_circle), (Symbols.check_circle, 1.0));
      expect(appIconData(Icons.check_circle_outline),
          (Symbols.check_circle, 0.0));
      expect(appIconData(Icons.radio_button_checked).$2, 1);
      expect(appIconData(Icons.battery_full).$2, 1);
      // Core batch (P014-0): "genoeg" is a battery that is not full, not
      // the same glyph as "stroom over" in another colour.
      expect(appIconData(Icons.battery_5_bar), (Symbols.battery_5_bar, 1.0));
      expect(appIconData(Icons.battery_5_bar).$1,
          isNot(appIconData(Icons.battery_full).$1));
      // The sun and the cloud: outlined, as everywhere else (esthetiek
      // §1.3: wb_sunny and wb_sunny_outlined were mixed).
      expect(appIconData(Icons.wb_sunny), appIconData(Icons.wb_sunny_outlined));
      expect(appIconData(Icons.cloud), appIconData(Icons.cloud_outlined));
      // An appliance is a Symbol already: drawn as given.
      expect(appIconData(Symbols.dishwasher), (Symbols.dishwasher, null));
    });

    testWidgets('without the switch the icon is exactly the one given',
        (tester) async {
      await tester.pumpWidget(_app(const AppIcon(Icons.euro_outlined)));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.euro_outlined);
      expect(icon.fill, isNull);
    });

    testWidgets('size, colour and screen-reader name are kept',
        (tester) async {
      newLookEnabled = true;
      await tester.pumpWidget(_app(const AppIcon(Icons.info_outline,
          size: 18, color: Colors.red, semanticLabel: 'Info')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Symbols.info);
      expect(icon.size, 18);
      expect(icon.color, Colors.red);
      expect(icon.semanticLabel, 'Info');
    });

    testWidgets('the back button follows the family', (tester) async {
      newLookEnabled = true;
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(body: BackButton()),
      ));
      expect(find.byIcon(Symbols.arrow_back), findsOneWidget);
    });
  });

  group('a price icon for every currency', () {
    test('the euro sign and the dollar arrows become a price tag', () {
      newLookEnabled = true;
      expect(appIconData(Icons.euro_outlined).$1, Symbols.sell);
      expect(appIconData(Icons.price_change_outlined).$1, Symbols.sell);
      newLookEnabled = false;
      expect(appIconData(Icons.euro_outlined).$1, Icons.euro_outlined);
    });

    test('no currency glyph is left in the new look', () {
      final currencyGlyphs = {
        Symbols.euro, Symbols.euro_symbol, Symbols.attach_money,
        Symbols.currency_pound, Symbols.currency_franc,
        Symbols.price_change, Symbols.price_check,
      };
      for (final (icon, _) in symbolFor.values) {
        expect(currencyGlyphs.contains(icon), isFalse, reason: '$icon');
      }
    });
  });

  group('no panels, one price: what one can do', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('the ways open for a home with one price', () {
      expect(onePriceWaysFor(_onePrice()), [
        OnePriceWay.compare,
        OnePriceWay.tips,
        OnePriceWay.balcony,
      ]);
      // Hourly prices: the comparison is of another kind; not here.
      final hourly = _onePrice()
        ..contract = Contract(kind: ContractKind.dynamic);
      expect(onePriceWaysFor(hourly), isNot(contains(OnePriceWay.compare)));
      // Off grid: no comparison, no balcony.
      final offGrid = _onePrice()..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
      expect(onePriceWaysFor(offGrid),
          isNot(anyOf(contains(OnePriceWay.compare),
              contains(OnePriceWay.balcony))));
      // No appliances with tips: no tips row.
      final none = _onePrice()..applianceIds = {};
      expect(onePriceWaysFor(none), isNot(contains(OnePriceWay.tips)));
    });

    testWidgets('three rows; the comparison opens with a tap',
        (tester) async {
      await tester.pumpWidget(_app(OnePriceWays(settings: _onePrice())));
      expect(find.text(S.eenPrijsWelTitel), findsOneWidget);
      expect(find.byKey(const ValueKey('een_prijs_vergelijk')), findsOneWidget);
      expect(find.byKey(const ValueKey('een_prijs_tips')), findsOneWidget);
      expect(find.byKey(const ValueKey('een_prijs_balkon')), findsOneWidget);
      // The title is a heading for screen readers.
      final semantics = tester.ensureSemantics();
      expect(tester.getSemantics(find.text(S.eenPrijsWelTitel)),
          matchesSemantics(label: S.eenPrijsWelTitel, isHeader: true));
      semantics.dispose();
      await tester.tap(find.byKey(const ValueKey('een_prijs_vergelijk')));
      await tester.pumpAndSettle();
      expect(find.byType(ContractCompareScreen), findsOneWidget);
    });

    testWidgets('fits at 200 % text, also right to left', (tester) async {
      for (final l in [AppLanguage.nl, AppLanguage.ar, AppLanguage.de]) {
        useLanguage(l);
        await tester.pumpWidget(Directionality(
          textDirection: l == AppLanguage.ar
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: _app(OnePriceWays(settings: _onePrice()), textScale: 2),
        ));
        expect(tester.takeException(), isNull, reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });

    test('the new lines in all 23 languages: no amount, no promise', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final t in [
          s.eenPrijsWelTitel,
          s.eenPrijsVergelijkUitleg,
          s.eenPrijsTipsUitleg,
          s.eenPrijsBalkonUitleg,
        ]) {
          expect(t.trim(), isNotEmpty, reason: l.name);
          expect(t, isNot(contains(RegExp(r'[\d€$£¥%!]'))),
              reason: '${l.name}: $t');
        }
      }
      // Not a copy of English where the language has its own.
      for (final l in AppLanguage.values.where((l) => l != AppLanguage.en)) {
        expect(Strings.of(l).eenPrijsVergelijkUitleg,
            isNot(Strings.of(AppLanguage.en).eenPrijsVergelijkUitleg),
            reason: l.name);
      }
    });
  });

  group('one order for yes and no (review 6, §12.13)', () {
    List<double> xs(WidgetTester tester) => [
          for (final k in ['ja', 'nee', 'weet_niet'])
            tester.getCenter(find.byKey(ValueKey('warmtepomp_$k'))).dx,
        ];

    testWidgets('"Ja · Nee · Weet ik niet" only with the new look',
        (tester) async {
      Widget field() => HeatPumpFields(kw: null, onChanged: (_, {none = false}) {});
      await tester.pumpWidget(_app(field()));
      var x = xs(tester);
      // Before: "Weet ik niet · Nee · Ja".
      expect(x[2] < x[1] && x[1] < x[0], isTrue);

      newLookEnabled = true;
      await tester.pumpWidget(_app(field()));
      x = xs(tester);
      expect(x[0] < x[1] && x[1] < x[2], isTrue);
    });
  });

  group('a light tap felt (review 6, §17.5)', () {
    late List<String> calls;
    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      });
    });
    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    Widget stepper() => ValueStepper(
        text: '3',
        minusTip: 'min',
        plusTip: 'plus',
        onMinus: () {},
        onPlus: () {});

    testWidgets('a stepper clicks only with the new look', (tester) async {
      await tester.pumpWidget(_app(stepper()));
      await tester.tap(find.byTooltip('plus'));
      await tester.pump();
      expect(calls, isEmpty);

      newLookEnabled = true;
      await tester.tap(find.byTooltip('plus'));
      await tester.pump();
      expect(calls, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('"Timer gezet" and "Ongedaan maken" tap lightly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      newLookEnabled = true;
      var logged = false;
      Widget button() => AangezetButton(
            day: DateTime(2026, 5, 12),
            applianceId: 'wasmachine',
            logged: logged,
            timer: true,
            shownStartUtc: DateTime.utc(2026, 5, 12, 10),
            onLogged: () => logged = true,
            onUnlogged: () => logged = false,
            kwhOf: (_) => 1,
          );
      await tester.pumpWidget(_app(button()));
      await tester.tap(find.byType(AangezetButton));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(calls, ['HapticFeedbackType.lightImpact']);

      await tester.pumpWidget(_app(button()));
      expect(logged, isTrue);
      await tester.tap(find.text(S.ongedaanMaken));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(calls, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.lightImpact',
      ]);
    });
  });
}
