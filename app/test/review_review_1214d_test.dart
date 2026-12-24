// the review's 100 points after the first review (14 December 2026), the ones built:
// #20 the boiler's own numbers back with "Ongedaan maken", #59 one name for
// the savings screen, #62 a failed test message is said.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';

import 'nep_meldingen.dart';

class _Host implements SettingsHost {
  _Host(this.state, this.s);
  final State state;
  @override
  final Settings s;
  int saved = 0;

  @override
  BuildContext get context => state.context;
  @override
  bool get mounted => state.mounted;
  @override
  void setState(VoidCallback fn) {
    fn();
    // ignore: invalid_use_of_protected_member
    state.setState(() {});
  }

  @override
  Future<void> save() async => saved++;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Box extends StatefulWidget {
  const _Box(this.s);
  final Settings s;
  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  late final host = _Host(this, widget.s);
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      child: CarBoilerGroup(
          s: widget.s, edit: (change) => setState(change), host: host));
}

/// A phone that refuses to show the message.
class _FailingPhone extends FakeNotificationStore {
  @override
  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async {
      if (call.method == 'areNotificationsEnabled') return true;
      if (call.method == 'show') throw PlatformException(code: 'error');
      return handle(call);
    });
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  group('Review-100 #20: another kind of boiler', () {
    Settings panels() =>
        Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: true)
          ..boiler = BoilerKind.electric
          ..boilerKw = 2.2
          ..boilerHours = 3;

    testWidgets('clears the own kW and hours, and one tap puts them back',
        (t) async {
      final s = panels();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: _Box(s))));
      await t.pumpAndSettle();
      await t.tap(find.text(S.boilerWarmtepomp));
      await t.pump();
      expect(s.boiler, BoilerKind.heatPump);
      expect(s.boilerKw, isNull);
      expect(s.boilerHours, isNull);
      await t.pump(const Duration(seconds: 1));
      expect(find.text(S.gewijzigd(S.boilerWarmtepomp)), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pump();
      expect(s.boiler, BoilerKind.electric);
      expect(s.boilerKw, 2.2);
      expect(s.boilerHours, 3);
    });

    testWidgets('no own numbers: nothing to put back, no message', (t) async {
      final s = panels()
        ..boilerKw = null
        ..boilerHours = null;
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: _Box(s))));
      await t.pumpAndSettle();
      await t.tap(find.text(S.boilerWarmtepomp));
      await t.pump();
      expect(s.boiler, BoilerKind.heatPump);
      expect(find.text(S.ongedaanMaken), findsNothing);
    });
  });

  test('Review-100 #59: one name for the savings screen', () {
    final s = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false);
    expect(savingsTitle(s), S.overzichtTitel, reason: 'one price all day');
    s.dynamicContract = true;
    expect(savingsTitle(s), S.goedkoopTitel, reason: 'cheap hours');
    s.hasPanels = true;
    expect(savingsTitle(s), S.overzichtTitel, reason: 'panels');
  });

  testWidgets('Review-100 #62: a test message that fails says so', (t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    _FailingPhone().install();
    await t.runAsync(() => Notifications.useTimeZone('Europe/Amsterdam'));
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: MeldingHulpScreen(
            settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1))));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('hulp_proefmelding')));
    await _settle(t);
    expect(find.text(S.testMeldingGestuurd), findsNothing);
    expect(find.text(S.testMeldingMislukt), findsOneWidget);
    expect(find.byKey(const ValueKey('proefmelding_mislukt')), findsOneWidget);
  });
}
