// Update 2, u2a11y agent (logica-audit-100-2026-11-21.md): D55, D65, D90
// and the accessibility, copy and tablet lows of dims 41/42/43/44/64/89/91/95.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/section_heading.dart';
import 'package:sunmoment/ui/setup_fields.dart' show InfoButton;
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/ask_cards.dart' show dayOfUse, firstWeekOfUse;
import 'package:sunmoment/ui/today/off_grid_card.dart' show askGenerator;
import 'package:sunmoment/ui/today/plan_timeline.dart' show SkipMenu;
import 'package:sunmoment/ui/whole_words.dart' show dialogTitleWidth;

const _lri = '\u2066', _pdi = '\u2069';

class _PriceShop implements Shop {
  final _events = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async => '4,99 €';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('4,99 €', 4.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => _events.stream;
}

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget child, {double scale = 1}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: w!,
      ),
      home: Scaffold(body: child),
    );

void _width(WidgetTester t, double w) {
  t.view.physicalSize = Size(w, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  tearDown(() {
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
    usePlaceZone(null);
  });

  group('D55: a window isolated as a whole in RTL', () {
    test('Hebrew 24 h: windowText isolates the window, Dutch does not', () {
      usePlaceZone('Europe/Amsterdam');
      final from = DateTime.utc(2026, 11, 20, 9), to = DateTime.utc(2026, 11, 20, 14);
      useLanguage(AppLanguage.nl);
      expect(windowText(from, to), '10:00–15:00');
      useLanguage(AppLanguage.he);
      expect(windowText(from, to), '${_lri}10:00–15:00$_pdi');
    });

    test('a range of two isolated times is wrapped as a whole (T3)', () {
      const t3 = '${_lri}10:00 م$_pdi–${_lri}8:00 ص$_pdi';
      expect(ltrIsolate(t3), '$_lri$t3$_pdi');
      // One isolate already: unchanged; no digits: unchanged.
      expect(ltrIsolate('${_lri}10:00$_pdi'), '${_lri}10:00$_pdi');
      expect(ltrIsolate('abc'), 'abc');
      expect(ltrIsolate('5 kWh'), '${_lri}5 kWh$_pdi');
    });

    test('Arabic 12 h: the tariff question keeps its range whole', () {
      useLanguage(AppLanguage.ar);
      useClockStyle(const ClockStyle.h12(am: 'ص', pm: 'م'));
      final hours = clockTexts('22:00–08:00');
      final q = S.landVraagTarief('x', hours);
      // The whole range in one outer isolate: start stays left.
      expect(q, contains('$_lri$hours$_pdi'));
    });
  });

  group('D65: large text', () {
    testWidgets('the trial banner with a price fits at 200 % on 320 dp',
        (t) async {
      _prefs();
      useLanguage(AppLanguage.fr);
      final before = shop;
      shop = _PriceShop();
      addTearDown(() => shop = before);
      _width(t, 320);
      await t.pumpWidget(_app(
          ListView(children: [
            PaywallCard(onUnlocked: () {}, banner: S.proefBijnaOm(2)),
          ]),
          scale: 2));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(S.koopKnop('4,99 €')), findsOneWidget);
      expect(t.takeException(), isNull);
      final button = t.getRect(find.byKey(const ValueKey('koop_banner_knop')));
      expect(button.right, lessThanOrEqualTo(320));
    });

    testWidgets('a section title is a heading node of its own', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(Card(
          child: Column(children: [
        const Text('BODY'),
        const SectionHeading(child: Text('TITLE')),
      ]))));
      final node = t.getSemantics(find.text('TITLE'));
      expect(node.label, 'TITLE');
      expect(node.flagsCollection.isHeader, isTrue);
      h.dispose();
    });

    test('the plan and coming-days titles use SectionHeading', () {
      String src(String p) => File(p).readAsStringSync();
      expect(src('lib/ui/today.dart'),
          contains('SectionHeading(\n            child: Text(S.planVoor'));
      expect(src('lib/ui/today/tariff_day.dart'),
          contains('SectionHeading(\n            child: Text(S.planVoor'));
      expect(RegExp(r'SectionHeading\(\s*child: Text\(S\.komendeDagen')
          .allMatches(src('lib/ui/today/week_strip.dart'))
          .length, 2);
    });

    testWidgets('an off-grid slider speaks its own value', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () => askGenerator(context), child: const Text('GO')))));
      await t.tap(find.text('GO'));
      await t.pumpAndSettle();
      // The slider's node: the one that can be increased.
      final values = <String>[];
      void walk(SemanticsNode n) {
        if (n.getSemanticsData().hasAction(SemanticsAction.increase)) {
          values.add(n.value);
        }
        n.visitChildren((c) {
          walk(c);
          return true;
        });
      }
      walk(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
      // Hours (2 h), then kW (1,5 kW): never a percentage of the range.
      expect(values, [S.duurKort(120), '${S.decimal(1.5)} kW']);
      h.dispose();
    });
  });

  group('D90: day counts by the town\'s calendar', () {
    test('firstRunDays counts calendar days on the town\'s clock', () {
      usePlaceZone('Europe/Amsterdam');
      // 00:30 on 20 March in Amsterdam; the first run on 2 April, across
      // the summer-time start: 13 days.
      final start = DateTime.utc(2027, 3, 19, 23, 30);
      final r = firstRunDays(start, SunLog(['2027-04-02|wasmachine']),
          ShiftLog(const []), DateTime(2027, 4, 2));
      expect(r, (days: 13, none: false));
    });

    test('dayOfUse and the first week change at the town\'s midnight', () {
      usePlaceZone('Europe/Amsterdam');
      // Trial started Monday 23 Nov 2026 at 21:00 Amsterdam.
      final start = DateTime.utc(2026, 11, 23, 20);
      final a = Access(trialStartUtc: start, purchased: false);
      // Thursday 08:00: calendar day 3 (59 hours: 2 before).
      expect(dayOfUse(a, DateTime.utc(2026, 11, 26, 7)), 3);
      // Monday 30 Nov 08:00: day 7, no longer the first week.
      expect(firstWeekOfUse(a, DateTime.utc(2026, 11, 30, 7)), isFalse);
      expect(firstWeekOfUse(a, DateTime.utc(2026, 11, 29, 22)), isTrue);
    });

    test('Settings spacing is on the SunSpace scale', () {
      for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        final s = f.readAsStringSync();
        expect(s.contains('Divider(height: 40)'), isFalse, reason: f.path);
      }
      expect(File('lib/ui/settings/appliances_group.dart').readAsStringSync(),
          isNot(contains('gap: 28')));
    });
  });

  group('accessibility lows (dim 89)', () {
    testWidgets('SkipMenu is a button node of its own, said once', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(Card(
          child: Row(children: [
        const Text('ROW'),
        SkipMenu(applianceId: 'wasmachine', onPick: (_) {}),
      ]))));
      final node = t.getSemantics(find.byType(SkipMenu));
      expect(node.label, S.runKeuzes(S.applianceName('wasmachine')));
      expect(node.tooltip, isEmpty);
      expect(node.flagsCollection.isButton, isTrue);
      h.dispose();
    });

    testWidgets('MoreButton has a button role and one label', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(Center(
          child: MoreButton(savingsLabel: 'X', onSavings: () {}))));
      final node = t.getSemantics(find.byType(MoreButton));
      expect(node.label, S.meerKnop);
      expect(node.tooltip, isEmpty);
      expect(node.flagsCollection.isButton, isTrue);
      h.dispose();
    });

    testWidgets('InfoButton says it explains the field', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(const Center(
          child: InfoButton(title: 'Stroomprijs', body: 'B'))));
      final node = t.getSemantics(find.byType(IconButton));
      expect(node.label, S.infoOver('Stroomprijs'));
      expect(node.tooltip, isEmpty);
      h.dispose();
    });
  });

  group('copy lows', () {
    test('English approxPrefix ends in a no-break space', () {
      expect(Strings.of(AppLanguage.en).approxPrefix, 'about ');
    });

    test('Arabic and Hebrew isolate hand-built units', () {
      useLanguage(AppLanguage.he);
      expect(unitText('0.65 kWh'), '${_lri}0.65 kWh$_pdi');
      useLanguage(AppLanguage.nl);
      expect(unitText('0.65 kWh'), '0.65 kWh');
    });

    test('the week starts as the date pickers have it (he/ar)', () {
      final sunday = DateTime(2026, 11, 22);
      useLanguage(AppLanguage.nl);
      expect(weekdaysInOrder().first, DateTime.monday);
      expect(weekStartOf(sunday), DateTime(2026, 11, 16));
      useLanguage(AppLanguage.he);
      expect(weekdaysInOrder().first, DateTime.sunday);
      expect(weekStartOf(sunday), sunday);
      useLanguage(AppLanguage.ar);
      expect(weekdaysInOrder(), [6, 7, 1, 2, 3, 4, 5]);
      expect(weekStartOf(sunday), DateTime(2026, 11, 21));
    });

    test('FAQ: the T5 leftovers are said as the app says them', () {
      final fr = Strings.of(AppLanguage.fr);
      final en = Strings.of(AppLanguage.en);
      final out = faqLocalNames(
          'Choose More → Your savings → "Bought before? Restore your purchase." '
          'It says "Passed" or "Too late for a full run on the sun".',
          fr);
      expect(out, contains(fr.overzichtTitel));
      expect(out, contains('"${fr.herstelKnop}"'));
      expect(out, contains('"${fr.statusVoorbij}"'));
      expect(out, isNot(contains(en.overzichtTitel)));
      expect(out, isNot(contains('Too late for a full run')));
    });
  });

  group('tablet polish (dim 91)', () {
    testWidgets('a dialog is at most 560 dp wide', (t) async {
      _width(t, 1280);
      late BuildContext ctx;
      await t.pumpWidget(_app(Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      })));
      expect(dialogTitleWidth(ctx), 560 - 48);
      unawaited(showDialog<void>(
          context: ctx,
          builder: (_) => AlertDialog(content: Text('x ' * 400))));
      await t.pumpAndSettle();
      final w = t
          .getSize(find
              .descendant(of: find.byType(Dialog), matching: find.byType(Material))
              .first)
          .width;
      expect(w, lessThanOrEqualTo(560));
    });

    test('onboarding and the grid-company screen use ContentAppBar', () {
      expect(File('lib/ui/onboarding.dart').readAsStringSync(),
          contains('appBar: ContentAppBar(AppBar('));
      final g = File('lib/ui/grid_company_screen.dart').readAsStringSync();
      expect(g, contains('appBar: ContentAppBar('));
      expect(g, contains('body: ContentWidth('));
    });
  });
}
