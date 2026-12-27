// Group W (improvement round of 25 December 2026): sizes and places on the
// screen that a picture showed wrong: icons over a name, an icon halfway
// down its text, words of 7 points, a title against the bar's edge.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/choice_mark.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/modal_motion.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/week_strip.dart';
import 'package:sunmoment/ui/whole_words.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_groep_w.dart';

void main() {
  late bool fonts;
  setUpAll(() async => fonts = await loadRoboto());
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  /// [body] on a screen [width] wide with the text at [scale].
  Future<void> show(WidgetTester t, Widget body,
      {double width = 320, double scale = 1, AppLanguage l = AppLanguage.nl}) {
    a11yView(t, 1600, width: width);
    addTearDown(t.view.reset);
    a11yTextScale.value = scale;
    addTearDown(() => a11yTextScale.value = 1);
    useLanguage(l);
    addTearDown(() => useLanguage(AppLanguage.nl));
    return t.pumpWidget(a11yApp(l, body));
  }

  Widget page(Widget child) => Scaffold(
      body: Align(
          alignment: AlignmentDirectional.topStart,
          child: Padding(padding: const EdgeInsets.all(16), child: child)));

  group('WholeWords', () {
    Widget box(double width) => page(SizedBox(
        width: width,
        child: const WholeWords(
            child: Text('Waschmaschine und Trockner',
                style: TextStyle(fontSize: 20)))));

    testWidgets('leaves a text alone that fits', (t) async {
      if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
      await show(t, box(250));
      final r = t.renderObject<RenderWholeWords>(find.byType(WholeWords));
      expect(r.scale, 1);
    });

    testWidgets('draws a long word smaller, in the room it has', (t) async {
      if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
      await show(t, box(90));
      final r = t.renderObject<RenderWholeWords>(find.byType(WholeWords));
      expect(r.scale, lessThan(1));
      expect(r.size.width, lessThanOrEqualTo(90));
      expect(brokenWords(t), isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('a tap lands on the smaller text', (t) async {
      if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
      var taps = 0;
      await show(
          t,
          page(SizedBox(
              width: 60,
              child: WholeWords(
                  child: GestureDetector(
                      onTap: () => taps++,
                      child: const Text('Waschmaschine',
                          style: TextStyle(fontSize: 20)))))));
      final at = t.getRect(find.byType(WholeWords));
      await t.tapAt(at.centerRight - const Offset(3, 0));
      expect(taps, 1);
    });
  });

  group('a row of the plan', () {
    Widget row(double trailingWidth) => page(PlanRow(
        status: RunStatus.later,
        time: null,
        chip: false,
        icon: Icons.local_laundry_service,
        name: 'Geschirrspüler',
        trailingWidth: trailingWidth,
        trailing: SizedBox(
            key: const ValueKey('knoppen'), width: trailingWidth, height: 48),
        body: const Text('x'),
        isLast: true));

    for (final scale in [1.0, 2.0]) {
      testWidgets('its buttons never lie over the name, text ×$scale',
          (t) async {
        if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
        await show(t, row(96), scale: scale);
        final name = t.getRect(find.text('Geschirrspüler'));
        final buttons = t.getRect(find.byKey(const ValueKey('knoppen')));
        expect(name.deflate(0.5).overlaps(buttons), isFalse,
            reason: '$name $buttons');
      });
    }
  });

  group('an icon beside a text of more lines', () {
    testWidgets('stands on the first line and grows with it', (t) async {
      for (final scale in [1.0, 2.0]) {
        await show(
            t,
            page(IconLine(
                icon: (size) => AppIcon(Icons.check, size: size),
                child: const Text('een twee drie vier vijf zes zeven acht '
                    'negen tien elf twaalf'))),
            scale: scale);
        final icon = t.getRect(find.byType(AppIcon));
        final text = t.getRect(find.byType(Text));
        expect(text.height, greaterThan(icon.height * 1.5));
        final line = text.height /
            (text.height / (14 * scale * 1.43)).round().clamp(1, 99);
        expect(icon.center.dy, closeTo(text.top + line / 2, 3 * scale));
        expect(icon.height, closeTo(scale == 1 ? 20 : 30, 0.01));
      }
    });

    testWidgets('also in the note about the phone\'s time zone', (t) async {
      await show(
          t,
          page(InfoBanner(
              icon: Icons.schedule,
              text: 'Tijden in de tijd van thuis, want je bent ergens anders.',
              action: 'Toch melden',
              onAction: () {})));
      final icon = t.getRect(find.byType(AppIcon));
      final button = t.getRect(find.byType(TextButton));
      expect(icon.bottom, lessThan(button.top));
      expect(icon.top - t.getRect(find.byType(InfoBanner)).top, lessThan(16));
    });
  });

  group('the days of the week strip', () {
    DayOutlook day(int i, DayVerdict v) => DayOutlook(
        day: DateTime(2026, 11, 18 + i),
        index: i,
        hasForecast: true,
        fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
        toUtc: DateTime.utc(2026, 11, 18 + i, 12),
        verdict: v,
        blockKwh: 2.0 + i,
        washKwh: 1,
        estimated: false);
    Widget strip() => Scaffold(
            body: ListView(padding: const EdgeInsets.all(16), children: [
          WeekStrip(
              week: WeekOutlook(days: [
                for (var i = 0; i < 7; i++)
                  day(i, i.isEven ? DayVerdict.wisselend : DayVerdict.zonnig)
              ], floorKwh: 1),
              tab: 0,
              onTomorrow: () {},
              settings: a11ySettings(),
              onHabitsChanged: () {}),
        ]));

    testWidgets('on a small phone in rows, not in words of 7 points',
        (t) async {
      if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
      await show(t, strip());
      final words = find.textContaining('isselend');
      expect(words, findsWidgets);
      for (final e in words.evaluate()) {
        final box = e.renderObject! as RenderBox;
        final f = box.getTransformTo(null).getMaxScaleOnAxis();
        expect(f * 12, greaterThanOrEqualTo(10));
      }
    });

    testWidgets('a Japanese day word is not shrunk to one line', (t) async {
      await show(t, strip(), width: 412, l: AppLanguage.ja);
      final words = find.text(S.dagKortTegel(DayVerdict.wisselend));
      expect(words, findsWidgets);
      for (final e in words.evaluate()) {
        final box = e.renderObject! as RenderBox;
        expect(box.getTransformTo(null).getMaxScaleOnAxis(),
            greaterThan(0.95));
      }
    });

    testWidgets('on a normal phone beside each other, all as high',
        (t) async {
      if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
      await show(t, strip(), width: 412);
      final skies = [
        for (final e in find.byKey(const ValueKey('zon_balk')).evaluate())
          (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy
      ];
      expect(skies.length, greaterThan(4));
      expect(skies.toSet().length, 1, reason: '$skies');
    });
  });

  testWidgets('a title of two lines keeps off the edges of the bar',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    await show(
        t,
        Scaffold(
            appBar: AppBar(
                leading: const BackButton(),
                title: appBarTitle('Koppel je meter of omvormer aan'))));
    final bar = t.getRect(find.byType(AppBar));
    final title = t.getRect(find.byType(Text));
    expect(title.top - bar.top, greaterThanOrEqualTo(4));
    expect(bar.bottom - title.bottom, greaterThanOrEqualTo(4));
  });

  testWidgets('a title of three lines stays inside the bar with large text',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    for (final scale in [1.3, 2.0]) {
      for (final (l, title) in [
        (AppLanguage.de, 'Günstige Netzstunden (§ 14a, Modul 3)'),
        (AppLanguage.fr, 'Que donneraient 800 W sur mon balcon\u00A0?'),
      ]) {
        await show(
            t,
            TextScaledIcons(
                child: Scaffold(
                    appBar: AppBar(
                        leading: const BackButton(),
                        title: appBarTitle(title)))),
            scale: scale,
            l: l);
        final bar = t.getRect(find.byType(AppBar));
        final text = t.getRect(find.text(title));
        expect(text.top, greaterThanOrEqualTo(bar.top), reason: '$scale');
        expect(text.bottom, lessThanOrEqualTo(bar.bottom), reason: '$scale');
      }
    }
  });

  testWidgets('a field label too long for a small phone stands above it',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    Widget field(String label) => page(LabelAboveWhenLarge(
        label: label,
        builder: (text) =>
            TextField(decoration: InputDecoration(labelText: text))));
    await show(t, field('Verbruik per dag zonder grote apparaten'));
    expect(find.byType(LabelAbove), findsOneWidget);
    await show(t, field('Verbruik per dag'));
    expect(find.byType(LabelAbove), findsNothing);
  });

  testWidgets('"Ontkoppel" stands under a device with large text', (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    final device = DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.20',
        label: DeviceProtocol.froniusSolarApi.brand,
        addedAt: '2026-12-22');
    final s = a11ySettings()..devices = DevicesConfig([device]);
    Widget screen() => DevicesScreen(
        key: UniqueKey(),
        s: s,
        edit: (c) => c(),
        discover: () async => const []);
    await show(t, screen(), scale: 2);
    await a11ySettle(t);
    final unlink = find.text(S.koppelOntkoppel);
    final name = find.textContaining('192.168.1.20').first;
    expect(t.getRect(unlink).top, greaterThan(t.getRect(name).bottom));
    // Never one letter per line.
    expect(t.getRect(name).width, greaterThan(120));
    await show(t, screen(), width: 412);
    await a11ySettle(t);
    expect(t.getRect(unlink).left, greaterThan(t.getRect(name).left + 100));
  });

  testWidgets('the kind of feedback is chosen with a check mark, not by '
      'colour alone', (t) async {
    await show(t, const FeedbackScreen(initialKind: FeedbackKind.zin));
    await a11ySettle(t);
    final marks = t.widgetList<ChoiceMark>(find.byType(ChoiceMark));
    expect(marks.length, FeedbackKind.values.length);
    expect(marks.where((m) => m.selected).length, 1);
  });

  testWidgets('"10 panelen" keeps its words whole between − and +',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    await show(
        t,
        page(ValueStepper(
            text: '10 panelen',
            minusTip: 'min',
            plusTip: 'plus',
            large: true,
            onMinus: () {},
            onPlus: () {})),
        scale: 2);
    expect(brokenWords(t), isEmpty);
  });

  group('a fold low on the screen', () {
    Widget list(int before) => Scaffold(
            body: ListView(children: [
          for (var i = 0; i < before; i++) const SizedBox(height: 100),
          FoldInView(
              builder: (opened) => ExpansionTile(
                    onExpansionChanged: opened,
                    title: const Text('Meer details'),
                    children: const [
                      SizedBox(height: 260, child: Text('inhoud'))
                    ],
                  )),
          const SizedBox(height: 1200),
        ]));

    for (final still in [false, true]) {
      testWidgets('shows what came out${still ? ', less movement' : ''}',
          (t) async {
        a11yStill.value = still;
        addTearDown(() => a11yStill.value = false);
        await show(t, list(5));
        t.view.physicalSize = const Size(320, 640) * 2;
        await t.pump();
        await t.tap(find.text('Meer details'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        await t.pumpAndSettle();
        expect(t.getRect(find.byType(ExpansionTile)).bottom,
            lessThanOrEqualTo(640.5));
      });
    }

    testWidgets('moves nothing when all of it is in view', (t) async {
      await show(t, list(1));
      t.view.physicalSize = const Size(320, 640) * 2;
      await t.pump();
      final before = t.getTopLeft(find.text('Meer details'));
      await t.tap(find.text('Meer details'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('Meer details')), before);
    });
  });

  test('a range keeps both its times on one line', () {
    expect(keepRanges('Moet het vandaag? 11:00–13:00.'),
        'Moet het vandaag? 11:00\u2060–\u206013:00.');
    expect(keepRanges('ma – vr, meer – of niet'), 'ma – vr, meer – of niet');
  });

  testWidgets('buttons under a card stand at its end, one or two rows',
      (t) async {
    for (final scale in [1.0, 2.0]) {
      await show(
          t,
          page(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EndButtons(children: [
                  TextButton(onPressed: () {}, child: Text(S.begrepen)),
                  TextButton(onPressed: () {}, child: Text(S.prijzenInvullen)),
                ])
              ])),
          scale: scale);
      expect(t.getRect(find.byType(TextButton).last).right, 320 - 16);
      if (scale == 2) {
        expect(t.getRect(find.byType(TextButton).first).right, 320 - 16);
      }
    }
  });

  testWidgets('the place field is as high as its place, not as its hint',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    await show(
        t,
        page(PlacePicker(
            country: Country.nl,
            selected: const Place('Utrecht', 52.09, 5.12),
            onSelected: (_) {})),
        scale: 2);
    await t.pump();
    // One line of 48 dp and the padding; the hint takes two or three.
    expect(t.getSize(find.byType(TextField)).height, lessThan(110));
  });

  testWidgets('a dialog gets the width of a small phone with large text',
      (t) async {
    for (final (scale, width) in [(1.0, 280.0), (2.0, 288.0)]) {
      await show(t, RoomyDialogs(child: a11yHost()), scale: scale);
      final ctx = t.element(find.byType(Scaffold).first);
      unawaited(showDialog<void>(
          context: ctx, builder: (_) => const AlertDialog(content: Text('a'))));
      await t.pumpAndSettle();
      final box = t.getSize(find
          .descendant(
              of: find.byType(AlertDialog), matching: find.byType(Material))
          .first);
      expect(box.width, lessThanOrEqualTo(width));
      expect(box.width, scale == 2 ? greaterThanOrEqualTo(280) : anything);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('what is wrong with a field is told in full with large text',
      (t) async {
    if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
    await show(
        t,
        page(TextField(
            decoration: InputDecoration(
                errorText: S.detailBereik('0,1', '1.000', 'kW') * 4))),
        scale: 2);
    await t.pumpAndSettle();
    expect(cutTexts(t), isEmpty);
    await show(
        t,
        page(TextField(
            decoration:
                InputDecoration(helperText: S.eigenGrensUitleg * 2))),
        scale: 2);
    await t.pumpAndSettle();
    expect(cutTexts(t), isEmpty);
  });
}
