// A robot user: starts the real app for a random home (willekeurig_huis
// .dart) and taps, scrolls, types, goes back, waits and restarts, with a
// fixed seed. After every step it looks at the screen as a user would and
// writes down what is wrong ([Robot.finds]), with the steps that led to it.
// Used by groep_cc_robot_test.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';

import 'nep_meldingen.dart';
import 'willekeurig_huis.dart';

/// Real Roboto and the icons, so words are as wide as on a phone.
Future<void> loadRobotFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (!file.existsSync()) return;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Roboto',
      ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// A store that sells, and counts what it is asked.
class RobotShop implements Shop, TrialShop {
  int buys = 0;
  @override
  Future<String?> price() async => '€ 3';
  @override
  Future<StorePrice?> priceInfo() async => const StorePrice('€ 3', 3, 'EUR');
  @override
  Future<bool> buy() async {
    buys++;
    return true;
  }

  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
  @override
  Future<bool> trialAvailable() async => false;
  @override
  Future<bool> startTrial() async => false;
}

class _NoWeather implements WeatherSource {
  @override
  String get attribution => 'Test';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude, required double longitude, int days = 2}) =>
      Future.error(const SocketException('Failed host lookup'));
}

/// The texts of every language without placeholders, to tell a sentence of
/// another language than the chosen one.
final Map<String, Set<String>> _words = () {
  final out = <String, Set<String>>{};
  for (final f in Directory('l10n_arb').listSync().whereType<File>()) {
    final m = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    out[m['@@locale'] as String] = {
      for (final e in m.entries)
        if (!e.key.startsWith('@') && e.value is String) e.value as String
    };
  }
  return out;
}();

class Target {
  final String label;
  final Rect rect;
  final bool field, toggle, choice, selected;
  Target(this.label, this.rect,
      {this.field = false, this.toggle = false, this.choice = false,
      this.selected = false});
}

class Robot {
  final WidgetTester t;
  final int seed;
  final Random r;
  final Spec home;
  late DateTime now;
  final trail = <String>[];
  final finds = <String>{};
  final screens = <String>{};
  final tapped = <String, int>{};
  final shopFake = RobotShop();
  final store = FakeNotificationStore();
  final launched = <String>[];
  bool online = true;

  /// Always online: only then a restart shows the same Today.
  bool steady = true;
  int steps = 0;

  /// The screen broke: nothing after it says anything.
  bool get broken => finds.any((f) => f.startsWith('exception'));
  String _doing = 'start';
  final _history = <Map<String, Object?>>[];

  Robot(this.t, this.seed, this.home) : r = Random(seed * 7919 + 1);

  void note(String kind, String what) => finds.add('$kind | $what');

  // ------------------------------------------------------------- the phone

  Future<void> setUpPhone({required bool installed}) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    store.install();
    shop = shopFake;
    resetForecastFetch();
    debugForecastSource =
        (_) => online ? SpecWeather(home) : _NoWeather();
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((q) async => online
        ? priceFileOf(home, q.url)
        : throw http.ClientException('Failed host lookup'));
    final m = t.binding.defaultBinaryMessenger;
    for (final c in [
      'app.sunmoment/backup', 'app.sunmoment/bonjour', 'app.sunmoment/clock',
      'app.sunmoment/crypto', 'app.sunmoment/homewizard',
      'app.sunmoment/http', 'app.sunmoment/keychain',
      'app.sunmoment/live_activity', 'app.sunmoment/system',
      'app.sunmoment/widget', 'plugins.flutter.io/url_launcher',
      'dev.fluttercommunity.plus/share', 'dev.fluttercommunity.plus/package_info',
      'plugins.it_nomads.com/flutter_secure_storage',
      'be.tramckrijte.workmanager/foreground_channel_work_manager',
      'dev.fluttercommunity.workmanager/foreground_channel_work_manager',
    ]) {
      m.setMockMethodCallHandler(MethodChannel(c), (call) async {
        launched.add('${call.method} ${call.arguments}');
        return null;
      });
    }
    m.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': 'abc 123'};
      launched.add('${call.method} ${call.arguments}');
      return null;
    });
    now = momentOf(home, home['atMin'] as int);
    if (installed) {
      await t.runAsync(() async {
        await firstUse(home, now);
        // Read and stored once: the values as the app itself keeps them.
        final s = await withClock(Clock.fixed(now), Settings.load);
        await withClock(Clock.fixed(now), s!.save);
      });
    }
  }

  /// A year of use: runs, cheap hours, meter readings and measured days.
  Future<void> live() async {
    await t.runAsync(() => withClock(Clock.fixed(now), () async {
          final today = placeNow();
          DateTime day(int back) =>
              DateTime(today.year, today.month, today.day - back);
          final ids = (home['apps'] as List).cast<String>();
          final money = places[home['place']]!.$6;
          final sun = await SunLog.load();
          final shift = await ShiftLog.load();
          final days = <String, MeasureDay>{};
          for (var back = 380; back > 0; back -= back > 40 ? 9 : 1) {
            final d = day(back);
            for (final (i, id) in ids.indexed) {
              if ((back + i) % 3 == 0) continue;
              final start = placeDateUtc(d.year, d.month, d.day, 11 + i, 0);
              if ((back + i).isEven) {
                await sun.logDone(d, id,
                    shownStartUtc: start, kwhOf: (_) => 0.9, savedKwh: 0.6);
              } else {
                await shift.add(ShiftEntry(SunLog.dayKey(d), id, 0.8,
                    money: 0.12, currency: money, startUtc: start,
                    minutes: 90));
              }
            }
            days[SunLog.dayKey(d)] = MeasureDay(
                sun: 3.0 + back % 7, gridIn: 5, gridOut: 2,
                seen: {'sun', 'grid'});
          }
          await YieldLog.change((l) {
            for (final e in days.entries) {
              l.actual[e.key] = e.value.sun;
              l.expected[e.key] = 6;
              l.shown[e.key] = 6;
            }
          });
          MeasureLog.debugReset();
          await MeasureLog.load();
          MeasureLog.history.value.days.addAll(days);
          for (var m = 240; m > 0; m -= 5) {
            final at = utcNow().subtract(Duration(minutes: m));
            await MeasureLog.record(
                LiveReading(at: at, source: 'Test', gridW: 300, pvW: 900),
                atUtc: at);
          }
          await MeasureLog.flush();
        }));
  }

  Future<Settings?> _load() async => await t.runAsync<Settings?>(() => Settings.load());

  Future<void> start() async {
    // As main() does before the first frame.
    final s = await _load();
    usePlaceZone(s?.tzName);
    await Notifications.useTimeZone(s?.tzName ?? 'Europe/Amsterdam');
    if (s != null) {
      await t.runAsync(() => Access.startTrialIfNeeded(settings: s));
    }
    useLanguage(s?.language ?? AppLanguage.values.byName(home['lang'] as String));
    useTheme(s?.appTheme ?? AppTheme.system);
    await t.pumpWidget(
        SunMomentApp(key: UniqueKey(), settings: s, settingsLoaded: true));
    await settle(10);
  }

  Future<void> settle([int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> close() async {
    await t.pumpWidget(const SizedBox());
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(seconds: 5));
    }
  }

  // ------------------------------------------------------------ the screen

  List<SemanticsNode> nodes() {
    final out = <SemanticsNode>[];
    void visit(SemanticsNode n) {
      if (n.isInvisible || n.flagsCollection.isHidden) return;
      if (!n.isMergedIntoParent) out.add(n);
      for (final c in n.debugListChildrenInOrder(
          DebugSemanticsDumpOrder.traversalOrder)) {
        visit(c);
      }
    }

    for (final v in t.binding.renderViews) {
      final root = v.owner?.semanticsOwner?.rootSemanticsNode;
      if (root != null) visit(root);
    }
    return out;
  }

  Rect _rect(SemanticsNode n) {
    var q = n.rect;
    SemanticsNode? p = n;
    while (p != null) {
      if (p.transform != null) q = MatrixUtils.transformRect(p.transform!, q);
      p = p.parent;
    }
    final d = t.view.devicePixelRatio;
    return Rect.fromLTRB(q.left / d, q.top / d, q.right / d, q.bottom / d);
  }

  static Offset _point(Rect r) =>
      r.height > 200 ? Offset(r.center.dx, r.top + 24) : r.center;

  /// Whether a touch at [at] lands on the semantics node [id].
  bool _reaches(int id, Offset at) {
    final hit = t.hitTestOnBinding(at);
    for (final e in hit.path) {
      final o = e.target;
      if (o is! RenderObject) continue;
      for (SemanticsNode? n = o.debugSemantics; n != null; n = n.parent) {
        if (n.id == id) return true;
      }
    }
    return false;
  }

  Size get size => t.view.physicalSize / t.view.devicePixelRatio;

  List<Target> targets() {
    final screen = Offset.zero & size;
    final out = <Target>[];
    for (final n in nodes()) {
      final d = n.getSemanticsData();
      if (!d.hasAction(SemanticsAction.tap)) continue;
      // The barrier behind a dialog; [back] closes those.
      if (d.hasAction(SemanticsAction.dismiss) || _rect(n).height >= size.height) {
        continue;
      }
      final f = d.flagsCollection;
      if (f.isEnabled == ui.Tristate.isFalse) continue;
      final rect = _rect(n).intersect(screen);
      if (rect.width < 4 || rect.height < 4) continue;
      // Under a bar, a sheet or a snack bar: a finger cannot reach it.
      if (!f.isTextField && !_reaches(n.id, _point(rect))) continue;
      out.add(Target(
          clean([d.label, d.value, d.tooltip, d.hint]
              .where((s) => s.isNotEmpty)
              .join(' ')
              .replaceAll('\n', ' ')),
          rect,
          field: f.isTextField,
          toggle: f.isToggled != ui.Tristate.none ||
              (f.isChecked != ui.CheckedState.none &&
                  !f.isInMutuallyExclusiveGroup),
          choice: f.isInMutuallyExclusiveGroup ||
              f.isSelected != ui.Tristate.none,
          selected: f.isChecked == ui.CheckedState.isTrue ||
              f.isToggled == ui.Tristate.isTrue ||
              f.isSelected == ui.Tristate.isTrue));
    }
    return out;
  }

  /// The widget that shows each text of the last [texts].
  final _made = <String, Element>{};

  /// Every text built, also below the fold.
  List<String> texts() {
    final out = <String>[];
    void walk(Element e) {
      final w = e.widget;
      if (w is Offstage && w.offstage) return;
      if (w is RichText) {
        final x = w.text
            .toPlainText(includeSemanticsLabels: false, includePlaceholders: false);
        if (!_icon.hasMatch(x)) {
          out.add(clean(x));
          _made[clean(x)] = e;
        }
        return;
      }
      e.visitChildren(walk);
    }

    walk(t.binding.rootElement!);
    return out;
  }

  static final _icon =
      RegExp(r'^[\uE000-\uF8FF\u{F0000}-\u{FFFFD}]+$', unicode: true);

  String title() {
    for (final n in nodes().reversed) {
      final d = n.getSemanticsData();
      if (d.flagsCollection.scopesRoute && d.label.isNotEmpty) {
        return clean(d.label).split('\n').first;
      }
    }
    final bars = find.byType(AppBar).evaluate();
    if (bars.isEmpty) return '?';
    var x = '?';
    void walk(Element e) {
      if (x != '?') return;
      if (e.widget is RichText) {
        final s = (e.widget as RichText).text.toPlainText();
        if (!_icon.hasMatch(s)) x = clean(s);
        return;
      }
      e.visitChildren(walk);
    }

    walk(bars.last);
    return x;
  }

  int routes() {
    var n = 0;
    void walk(Element e) {
      if ('${e.widget.runtimeType}'.startsWith('_ModalScope<')) n++;
      e.visitChildren(walk);
    }

    walk(t.binding.rootElement!);
    return n;
  }

  String signature() {
    final b = StringBuffer('${routes()}');
    for (final n in nodes()) {
      final d = n.getSemanticsData();
      final c = _rect(n);
      b.write('|${d.label}${d.value}${d.flagsCollection}${c.top.round()}');
    }
    return '$b';
  }

  Future<Map<String, Object?>> stored() async => (await t.runAsync(() async {
        final out = <String, Object?>{};
        final p = await SharedPreferences.getInstance();
        await p.reload();
        for (final k in p.getKeys()) {
          out[k] = p.get(k);
        }
        final a = await SharedPreferencesAsyncPlatform.instance!.getPreferences(
            const GetPreferencesParameters(filter: PreferencesFilters()),
            const SharedPreferencesOptions());
        return {...out, ...a};
      }))!;

  Map<String, Object?> _flat(Map<String, Object?> m) {
    final out = <String, Object?>{};
    void put(String k, Object? v, int depth) {
      if (v is String && (v.startsWith('{') || v.startsWith('['))) {
        try {
          v = jsonDecode(v);
        } catch (_) {}
      }
      if (v is Map && depth < 3) {
        for (final e in v.entries) {
          put('$k.${e.key}', e.value, depth + 1);
        }
      } else {
        if (v is List && v.every((x) => x is String)) v = [...v]..sort();
        if (v is List && v.isEmpty || k.endsWith('.v')) return;
        out[k] = v is String ? v : jsonEncode(v);
      }
    }

    for (final e in m.entries) {
      if (_noise.any(e.key.contains)) continue;
      put(e.key, e.value, 0);
    }
    return out;
  }

  static const _noise = [
    'error_log', 'zn_', 'pipeline', 'forecast', 'net_log', 'nudge_log',
    'widget', 'error_counts', 'day_prices', 'price_', 'plan_anchor', 'opened_at', 'advice_shift',
  ];

  Map<String, String> diff(Map<String, Object?> a, Map<String, Object?> b) {
    final x = _flat(a), y = _flat(b);
    return {
      for (final k in {...x.keys, ...y.keys})
        if ('${x[k]}' != '${y[k]}' && !k.endsWith('.lat') && !k.endsWith('.lon'))
          k: '${x[k]} -> ${y[k]}'
    };
  }

  // ------------------------------------------------------------- the checks

  static final _broken = [
    RegExp(r'\bnull\b|\bNaN\b|Infinity|Instance of|\{[a-zA-Z]*\}|\$\{|\bundefined\b'),
    RegExp(r'(?<!\.)\.\.(?!\.)'),
    RegExp(r'\S  +\S'),
    RegExp(r' [,.](?!\d)|,,|\( | \)|\(\)|::|,\.'),
    RegExp(r'[–-]\s*$|^\s*[–:,]'),
  ];

  /// "null" is zero in Norwegian; "– kWh" is a value not known yet.
  static bool _fine(AppLanguage l, String x) =>
      x == 'מ-' || // the label "from"
      (l == AppLanguage.nb && x.contains('null')) ||
      x == ':' || // Flutter's own time picker
      // A figure of the charts and its name: two styles, two spaces.
      RegExp(r'^\W*\d\S*\s\S+  \S').hasMatch(x) ||
      RegExp(r'^–\s\S+$').hasMatch(x.trim());

  void look() {
    final lang = appLanguage.value;
    final code = lang.countryCode == null
        ? lang.languageCode
        : '${lang.languageCode}_${lang.countryCode}';
    final own = _words[code] ?? _words[lang.languageCode]!;
    final where = title();
    screens.add('${routes()} $where');
    for (final x in texts()) {
      final s = x.trim();
      if (s.isEmpty) continue;
      for (final (i, b) in _broken.indexed) {
        if (b.hasMatch(x) && !_fine(lang, x)) {
          note('text$i ${lang.name}',
              '"$x" on $where [${_made[x]?.debugGetCreatorChain(14)}]');
        }
      }
      if (s.contains('CC BY 4.0')) continue;
      if (s.length > 7 && s.contains(' ') && !own.contains(s)) {
        for (final e in _words.entries) {
          if (e.key != code &&
              e.key.split('_').first != lang.languageCode &&
              e.value.contains(s)) {
            note('language ${lang.name}', '"$s" is ${e.key}, on $where');
            break;
          }
        }
        if (lang != AppLanguage.nl &&
            RegExp(r' (het|een|niet|wordt|jouw|zonnepanelen) ').hasMatch(' $s ')) {
          note('language ${lang.name}', '"$s" looks Dutch, on $where');
        }
        if (lang != AppLanguage.en &&
            RegExp(r' (the|your|you|with|when) ').hasMatch(' $s ')) {
          note('language ${lang.name}', '"$s" looks English, on $where');
        }
      }
      const dot = {'en', 'ja', 'he', 'ar'};
      const dotted = {'da', 'fi', 'nb'}; // 10.00 is a time
      if (!dot.contains(lang.languageCode) &&
          !dotted.contains(lang.languageCode) &&
          RegExp(r'(?<![\d.])\d+\.\d{1,2}(?![\d.])(?!:)').hasMatch(s)) {
        note('number ${lang.name}', '"$s" on $where');
      }
      if (dot.contains(lang.languageCode) &&
          RegExp(r'\d,\d{1,2}(?!\d)').hasMatch(s)) {
        note('number ${lang.name}', '"$s" on $where');
      }
    }
    if (find.byType(ErrorWidget).evaluate().isNotEmpty) {
      note('error widget', 'on $where');
    }
  }

  // -------------------------------------------------------------- the steps

  Future<bool> tapTarget(Target x, {bool twice = false}) async {
    final at = _point(x.rect);
    await t.tapAt(at);
    if (twice) {
      await t.pump(const Duration(milliseconds: 40));
      await t.tapAt(at);
    }
    await settle();
    return true;
  }

  Target? again(Target x) => targets()
      .where((y) => y.label == x.label && (y.rect.top - x.rect.top).abs() < 90)
      .firstOrNull;

  Future<void> step() async {
    steps++;
    now = now.add(Duration(seconds: 5 + r.nextInt(40)));
    final k = r.nextInt(100);
    final where = title();
    if (k < 66) {
      await _tapSomething(where);
    } else if (k < 82) {
      final up = r.nextInt(4) == 0;
      _doing = 'scroll ${up ? 'up' : 'down'} on $where';
      final list = find.byType(Scrollable).evaluate();
      if (list.isNotEmpty) {
        final h = size.height * (.3 + .4 * r.nextDouble());
        await t.dragFrom(size.center(Offset.zero), Offset(0, up ? h : -h));
        await settle(4);
      }
    } else if (k < 90) {
      await back();
    } else if (k < 93) {
      await restart();
    } else if (k < 97) {
      _doing = 'pause and resume';
      now = now.add(Duration(minutes: [1, 45, 400, 1500][r.nextInt(4)]));
      _doing += ' at $now';
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await settle();
    } else {
      if (steady) return;
      online = !online;
      _doing = online ? 'online' : 'offline';
    }
    done();
  }

  void done() {
    trail.add(_doing);
    look();
  }

  Future<void> back({String? why}) async {
    final where = title();
    final before = signature();
    final n = routes();
    _doing = 'back from $where';
    if (n <= 1) return;
    await t.binding.handlePopRoute();
    await settle();
    if (signature() == before) note('back does nothing', where);
  }

  /// Back until Today; every step must do something.
  Future<void> home_() async {
    for (var i = 0; i < 12 && routes() > 1; i++) {
      await back();
      done();
      final leave = targets()
          .where((x) => [S.weggooien].contains(x.label))
          .firstOrNull;
      if (leave != null) await tapTarget(leave);
    }
    if (routes() > 1) note('dead end', title());
  }

  Future<void> restart() async {
    final atHome = routes() <= 1 && find.byType(TodayScreen).evaluate().isNotEmpty;
    final shown = atHome && steady ? await wholeToday() : null;
    await close();
    await start();
    _doing = 'restart';
    if (shown == null) return;
    if (find.byType(TodayScreen).evaluate().isEmpty) {
      note('restart', 'not on Today');
      return;
    }
    final again = await wholeToday();
    for (final (i, day) in ['today', 'tomorrow'].indexed) {
      final gone = [for (final x in shown[i]) if (!again[i].contains(x)) x];
      final came = [for (final x in again[i]) if (!shown[i].contains(x)) x];
      if (gone.isNotEmpty || came.isNotEmpty) {
        note('restart changes $day', 'gone $gone came $came');
      }
    }
  }

  /// Everything Today says, for both days, on a screen without a fold.
  Future<List<List<String>>> wholeToday() async {
    final old = t.view.physicalSize;
    for (final m in t.stateList<ScaffoldMessengerState>(
        find.byType(ScaffoldMessenger))) {
      m.clearSnackBars();
    }
    t.view.physicalSize = Size(old.width, 24000);
    await settle(3);
    final out = <List<String>>[];
    for (final day in [0, 1]) {
      final tab = find.byType(SegmentedButton<int>);
      if (tab.evaluate().isNotEmpty) {
        t.widget<SegmentedButton<int>>(tab.first).onSelectionChanged!({day});
        await settle(4);
      }
      out.add([
        for (final x in texts())
          if (x.trim().isNotEmpty) x.trim()
      ]);
    }
    t.view.physicalSize = old;
    await settle(3);
    return out;
  }

  /// What the space around a dialog says to a screen reader.
  String get _barrier {
    final e = find.byType(Scaffold).evaluate();
    return e.isEmpty
        ? ''
        : MaterialLocalizations.of(e.first).modalBarrierDismissLabel;
  }

  static const typed = [
    '', '0', '1', '12', '3,5', '0.28', '0,31', '400', '99999', '-4', 'abc',
    '12:30', '1.500', '   ', 'Utrecht', '٣٥', 'Oude droger 😀',
    'Een heel lange naam voor een apparaat dat niet past op het scherm',
  ];

  Future<void> _tapSomething(String where) async {
    final all = targets();
    if (all.isEmpty) {
      _doing = 'nothing to tap on $where';
      if (routes() > 1) await back();
      return;
    }
    // What was tapped least comes first.
    var best = 1 << 30;
    final pool = <Target>[];
    for (final x in all..shuffle(r)) {
      final c = tapped['$where/${x.label}'] ?? 0;
      if (c < best) {
        best = c;
        pool.clear();
      }
      if (c == best) pool.add(x);
    }
    final x = r.nextInt(5) == 0 ? all.first : pool.first;
    tapped.update('$where/${x.label}', (v) => v + 1, ifAbsent: () => 1);
    if (x.field) {
      final what = typed[r.nextInt(typed.length)];
      _doing = 'type "$what" in "${x.label}" on $where';
      await t.tapAt(x.rect.center);
      await t.pump(const Duration(milliseconds: 100));
      final f = find.byWidgetPredicate(
          (w) => w is EditableText && w.focusNode.hasFocus);
      if (f.evaluate().isEmpty) {
        await settle();
        return;
      }
      await t.enterText(f.first, what);
      await settle(3);
      if (r.nextBool()) {
        await t.testTextInput.receiveAction(TextInputAction.done);
        await settle(4);
      }
      return;
    }
    final before = signature();
    final n = routes();
    final calls = launched.length;
    final disk = await stored();
    _history.add(disk);
    if (_history.length > 8) _history.removeAt(0);
    final undoBefore = targets().any((y) => y.label == S.ongedaanMaken);
    final twice = !x.toggle && r.nextInt(6) == 0;
    final buys = shopFake.buys;
    _doing = '${twice ? 'tap twice' : 'tap'} "${x.label}" on $where';
    await tapTarget(x, twice: twice);
    if (routes() > n + 1) {
      // The second tap can land on something in the new page; the same page
      // twice is the fault.
      final top = title();
      await t.binding.handlePopRoute();
      await settle();
      if (title() == top) note('opened twice', _doing);
    }
    if (shopFake.buys > buys + 1) note('bought twice', _doing);
    if (!twice &&
        !x.selected &&
        x.label != _barrier &&
        launched.length == calls &&
        signature() == before) {
      note('does nothing', '"${x.label}" on $where');
    }
    final undo = targets().where((y) => y.label == S.ongedaanMaken).firstOrNull;
    if (undo != null && !undoBefore && r.nextInt(3) != 0) {
      trail.add(_doing);
      look();
      _doing = 'undo of $_doing';
      await tapTarget(undo);
      await settle();
      final after = await stored();
      Map<String, String>? least;
      for (final old in [..._history, disk]) {
        final d = diff(old, after);
        if (least == null || d.length < least.length) least = d;
      }
      if (least!.isNotEmpty) note('undo leaves', '$_doing: $least');
      return;
    }
    if (x.toggle && r.nextBool() && routes() == n) {
      final back = again(x) ??
          targets().where((y) => y.toggle && (y.rect.top - x.rect.top).abs() < 30).firstOrNull;
      if (back != null && back.selected != x.selected) {
        trail.add(_doing);
        look();
        _doing = 'and back: "${x.label}" on $where';
        await tapTarget(back);
        final d = diff(disk, await stored());
        if (d.isNotEmpty) note('on and off leaves', '$_doing: $d');
      }
    } else if (x.choice && !x.selected && r.nextBool() && routes() == n) {
      // Which one was chosen before is not known by position; the row of
      // the same height is tried.
      return;
    }
  }

  /// What the app holds and what is stored are the same.
  Future<void> compareStored() async {
    final e = find.byType(TodayScreen).evaluate();
    if (e.isEmpty) return;
    final held = (e.first.widget as TodayScreen).settings.toJson();
    final s = await _load();
    if (s == null) {
      note('stored', 'no settings');
      return;
    }
    final d = <String>[
      for (final k in {...held.keys, ...s.toJson().keys})
        if (jsonEncode(held[k]) != jsonEncode(s.toJson()[k]))
          '$k: held ${held[k]} stored ${s.toJson()[k]}'
    ];
    if (d.isNotEmpty) note('stored differs', '$d');
  }
}

/// One robot session. Returns the robot with what it found.
Future<Robot> robotSession(WidgetTester t, int seed, {int steps = 40,
    AppLanguage? language, bool? installed, bool? aYear, void Function(Spec)? change,
    Future<void> Function(Robot b)? script}) async {
  final r = Random(seed);
  final spec = randomSpec(r);
  spec['lang'] = (language ?? AppLanguage.values[r.nextInt(AppLanguage.values.length)]).name;
  change?.call(spec);
  final bot = Robot(t, seed, spec);
  final size = const [
    Size(320, 568), Size(360, 640), Size(393, 852), Size(412, 915),
    Size(800, 1280), Size(1280, 800), Size(568, 320), Size(740, 360),
  ][r.nextInt(8)];
  final scale = const [1.0, 1.0, 1.15, 1.3, 1.6, 2.0][r.nextInt(6)];
  final dark = r.nextBool();
  bot.steady = r.nextInt(3) != 0;
  final start = installed ?? r.nextInt(4) != 0;
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = size * 2;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  t.platformDispatcher.platformBrightnessTestValue =
      dark ? Brightness.dark : Brightness.light;
  final lived = start && (aYear ?? r.nextBool());
  bot.trail.add('home $seed: ${spec['place']} ${spec['lang']} '
      '${size.width.round()}x${size.height.round()} text $scale '
      '${dark ? 'dark' : 'light'} ${spec['access']} '
      '${lived ? 'a year' : start ? 'installed' : 'new'} ${spec['day']}');
  final semantics = t.ensureSemantics();
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    final where = '${d.context} ${d.library}';
    final at = RegExp(r'The relevant error-causing widget was:\s*\n\s*(.*)')
        .firstMatch(d.toString())?.group(1);
    bot.note('exception',
        '${d.exceptionAsString().split('\n').first} [$at] $where during ${bot._doing}');
  };
  try {
    await withClock(Clock(() => bot.now), () async {
      await bot.setUpPhone(installed: start);
      if (lived) await bot.live();
      await bot.start();
      bot.look();
      await script?.call(bot);
      for (var i = 0; i < steps && !bot.broken; i++) {
        await bot.step();
      }
      await bot.home_();
      await bot.settle();
      await bot.compareStored();
      final log = await t.runAsync(recentErrors) ?? const [];
      for (final e in log) {
        // The robot itself takes the network away.
        if (e.contains('fetch SocketException')) continue;
        bot.note('error log', e.substring(min(18, e.length)));
      }
      await bot.close();
    });
  } finally {
    FlutterError.onError = old;
    semantics.dispose();
    t.view.reset();
    t.platformDispatcher.clearAllTestValues();
    debugForecastSource = null;
  }
  return bot;
}
