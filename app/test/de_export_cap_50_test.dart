// Germany, a system that starts in 2027 or later (EEG 2027 § 9 Abs. 2 and
// 2b, facts.json de-export-cap-50): 50 % instead of 60 %, not up to 2 kWp,
// and from 20 kWp with a smart meter too. Asked from 1 January 2027; an
// answer from before keeps 60 %, a limit the user typed stays.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart';

Settings _home({int panels = 25}) => Settings(
    placeName: 'Frankfurt am Main',
    country: Country.de,
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    panels: panels,
    wpPerPanel: 400);

T _on<T>(DateTime day, T Function() body) =>
    withClock(Clock.fixed(day), body);

final _dec = DateTime(2026, 12, 31, 12), _jan = DateTime(2027, 1, 1, 12);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('asked from 1 January 2027, and only after a yes', () {
    final s = _home();
    expect(_on(_jan, () => s.asksDeFrom2027), isFalse);
    _on(_dec, () => s.answerDeNewSystem(true));
    expect(_on(_dec, () => s.asksDeFrom2027), isFalse);
    expect(_on(_jan, () => s.asksDeFrom2027), isTrue);
  });

  test('a yes from before 2027 stays on 60 %', () {
    final json = _on(_dec, () => (_home()..answerDeNewSystem(true)).toJson());
    expect(json.containsKey('deFrom2027'), isFalse);
    _on(_jan, () {
      final s = Settings.fromJson(json);
      expect(s.deFrom2027, isFalse);
      expect(s.deCapPercent, 60);
      expect(s.exportLimitW, 6000);
      s.followDeCap(s.deCapLimitW);
      expect(s.exportLimitW, 6000);
    });
  });

  test('from 2027: 50 %, back and forth, and stored', () {
    _on(_jan, () {
      final s = _home()
        ..answerDeNewSystem(true)
        ..answerDeFrom2027(true);
      expect((s.deCapPercent, s.exportLimitW), (50, 5000));
      expect(planExportLimitKw(s), 5.0);
      final back = Settings.fromJson(s.toJson());
      expect((back.deFrom2027, back.exportLimitW), (true, 5000));
      s.answerDeFrom2027(false);
      expect((s.deCapPercent, s.exportLimitW), (60, 6000));
      s
        ..answerDeFrom2027(true)
        ..answerDeNewSystem(false);
      expect((s.deFrom2027, s.exportLimitW), (false, null));
    });
  });

  test('a value that is no answer is left out', () {
    final json = _home().toJson();
    for (final (a, b) in [(true, 'yes'), (false, true), (null, true)]) {
      final s =
          Settings.fromJson({...json, 'deNewSystem': a, 'deFrom2027': b});
      expect(s.deFrom2027, isFalse, reason: '$a $b');
    }
  });

  test('a limit the user typed is never changed', () {
    _on(_jan, () {
      final s = _home()
        ..exportLimitW = 4000
        ..answerDeNewSystem(true)
        ..answerDeFrom2027(true);
      expect(s.exportLimitW, 4000);
      final before = s.deCapLimitW;
      s
        ..panels = 30
        ..followDeCap(before)
        ..answerDeFrom2027(false)
        ..answerDeNewSystem(false);
      expect(s.exportLimitW, 4000);
      // Also with a small system, which has no limit of its own.
      final small = _home(panels: 5)
        ..exportLimitW = 700
        ..answerDeNewSystem(true)
        ..answerDeFrom2027(true);
      expect(small.exportLimitW, 700);
    });
  });

  test('no limit up to 2 kWp; it follows the panels over that line', () {
    _on(_jan, () {
      final s = _home(panels: 5)..answerDeNewSystem(true);
      expect(s.totalKwp, 2);
      expect(s.exportLimitW, 1200);
      s.answerDeFrom2027(true);
      expect((s.deCapPercent, s.exportLimitW), (null, null));
      var before = s.deCapLimitW;
      s
        ..panels = 6
        ..followDeCap(before);
      expect(s.exportLimitW, 1200);
      before = s.deCapLimitW;
      s
        ..panels = 5
        ..followDeCap(before);
      expect(s.exportLimitW, isNull);
    });
  });

  test('from 20 kWp the limit stays with a smart meter', () {
    _on(_jan, () {
      final s = _home(panels: 49)
        ..answerDeNewSystem(true)
        ..answerDeFrom2027(true);
      expect(s.deCapStays, isFalse);
      s.panels = 50;
      expect((s.deCapStays, s.deCapLimitW), (true, 10000));
      s.answerDeFrom2027(false);
      expect(s.deCapStays, isFalse, reason: 'the older rule ends with it');
    });
  });

  test('the same panels keep the answer, another roof or country not', () {
    _on(_jan, () {
      Settings yes() => _home()
        ..answerDeNewSystem(true)
        ..answerDeFrom2027(true);
      final same = yes();
      samePanelsNewPlace(same);
      expect((same.deFrom2027, same.exportLimitW), (true, 5000));
      final other = yes();
      startRoofOver(other);
      expect((other.deFrom2027, other.exportLimitW), (false, null));
      expect((yes()..forgetCountryContract()).deFrom2027, isFalse);
    });
  });

  test('the rule book: from 1 January 2027, next to the 60 %', () {
    final r = factRules.firstWhere((r) => r.meta.id == 'de-export-cap-50');
    expect((r.where, r.kind), ('DE', FactKind.exportCapHalf));
    expect(r.meta.inForce('2026-12-31'), isFalse);
    expect(r.meta.inForce('2027-01-01'), isTrue);
    expect(_on(_jan, () => factInForce('DE', FactKind.exportCap)), isTrue);
  });

  test('the sentences name the numbers in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [S.de50Voorstel('5000 W'), S.de50VoorstelGroot('5000 W')]) {
        expect(t, allOf(contains('5000 W'), contains('50'), contains('2027')),
            reason: l.name);
      }
      expect(S.de50VoorstelGroot('1 W'), contains('20'), reason: l.name);
      expect(S.deVanaf2027Vraag, contains('2027'), reason: l.name);
      expect(S.regelFeitExportHelftTitel, contains('50'), reason: l.name);
      expect(S.regelFeitExportHelft,
          allOf(contains('50'), contains('2027'), contains('20')),
          reason: l.name);
      expect(S.regelFeitExportgrens, contains('2027'), reason: l.name);
    }
  });

  test('Great Britain: the DNO is said to be the network operator', () {
    final r = factRules.firstWhere((r) => r.meta.id == 'gb-register-after');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final line =
          ruleLines(RuleEntry(RuleKind.fact, r.meta, rule: r)).single;
      expect(line, contains(S.regelNetbeheerderDno), reason: l.name);
      expect(S.regelNetbeheerderDno.length, greaterThan(10), reason: l.name);
      expect(S.regelNetbeheerderDno, contains('DNO'), reason: l.name);
    }
  });

  Future<void> open(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        home: SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await openSettingsGroups(t);
    await t.pumpAndSettle();
  }

  const tile = ValueKey('de_vanaf_2027');

  testWidgets('Settings, 31 December 2026: no second question', (t) async {
    await withClock(Clock.fixed(_dec), () async {
      await open(t, _home()..answerDeNewSystem(true));
      expect(find.byKey(const ValueKey('de_nieuwe_installatie')),
          findsOneWidget);
      expect(find.byKey(tile), findsNothing);
      expect(find.text(S.de60Voorstel(S.watt(6000))), findsOneWidget);
    });
  });

  testWidgets('Settings, 1 January 2027: the yes gives 50 %', (t) async {
    await withClock(Clock.fixed(_jan), () async {
      final s = _home()..answerDeNewSystem(true);
      await open(t, s);
      expect(t.widget<SunSwitchTile>(find.byKey(tile)).value, isFalse);
      await t.ensureVisible(find.byKey(tile));
      await t.tap(find.byKey(tile));
      await t.pumpAndSettle();
      expect((s.deFrom2027, s.exportLimitW), (true, 5000));
      expect(find.text(S.de50Voorstel(S.watt(5000))), findsOneWidget);
    });
  });
}
