// A run marked done while a message about today still has to come: that
// message must not ask for it again.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

import 'nep_meldingen.dart';

void main() {
  late FakeNotificationStore phone;
  late int runs;
  final was = registerAfterTap;

  setUp(() async {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    runs = 0;
    registerAfterTap = () async => runs++;
  });
  tearDown(() => registerAfterTap = was);

  Settings home({bool panels = true}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels,
      applianceIds: const {'wasmachine'},
      timersConfirmed: true,
      contract: panels
          ? null
          : const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));

  // Tuesday 15 June 2027, 06:30 in Utrecht.
  final early = DateTime.utc(2027, 6, 15, 4, 30);

  Future<void> tapOnWidget() => notificationActionTapped(NotificationResponse(
      notificationResponseType:
          NotificationResponseType.selectedNotificationAction,
      actionId: actionIdFor('wasmachine'),
      payload: const MessagePayload(
              kind: MessagePayload.widget,
              day: '2027-06-15',
              runs: ['wasmachine'])
          .encode()));

  Future<void> waiting(int id, String kind, String day) async =>
      phone.pending[id] = {
        'id': id,
        'payload': MessagePayload(kind: kind, day: day).encode()
      };

  test('a tap on the widget at 06:30 plans the 07:30 message again', () =>
      withClock(Clock.fixed(early), () async {
        await home().save();
        await Access.startTrialIfNeeded();
        await waiting(1, MessagePayload.morning, '2027-06-15');
        await tapOnWidget();
        expect(runs, 1);
      }));

  test('no run is started when only later days have a message', () =>
      withClock(Clock.fixed(early), () async {
        await home().save();
        await Access.startTrialIfNeeded();
        await waiting(1, MessagePayload.morning, '2027-06-16');
        await waiting(2, MessagePayload.evening, '2027-06-16');
        await tapOnWidget();
        expect(runs, 0);
      }));

  test('without panels: a tap while "Nu goedkoop" waits plans again, so the '
      'other appliances are still told', () =>
      withClock(Clock.fixed(early), () async {
        await home(panels: false).save();
        await Access.startTrialIfNeeded();
        await waiting(Notifications.cheapNowId, MessagePayload.morning,
            '2027-06-15');
        await tapOnWidget();
        expect(phone.pending.containsKey(Notifications.cheapNowId), isFalse);
        expect(runs, 1);
      }));

  test('"Ongedaan maken" after it plans again too: the run is back in '
      'today\'s messages', () => withClock(Clock.fixed(early), () async {
        await home(panels: false).save();
        await Access.startTrialIfNeeded();
        await tapOnWidget();
        expect(runs, 0);
        await notificationActionTapped(NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: widgetUndoActionId('wasmachine'),
            payload: const MessagePayload(
                    kind: MessagePayload.widget,
                    day: '2027-06-15',
                    runs: ['wasmachine'])
                .encode()));
        expect(runs, 1);
      }));

  testWidgets('"Gedaan" on the price card tells the messages, and so does '
      'taking it back', (t) async {
    t.view.physicalSize = const Size(1200, 4000);
    addTearDown(t.view.reset);
    var told = 0;
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 18, 22, 30)), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.light),
        home: Scaffold(
            body: SingleChildScrollView(
                child: TariffDayCard(
                    settings: home(panels: false),
                    day: DateTime(2026, 11, 18),
                    isToday: true,
                    onRunsChanged: () => told++,
                    onOpenPrices: () {}))),
      ));
      await t.pump(const Duration(milliseconds: 200));
      Future<void> tap(List<String> texts) async {
        await t.runAsync(() async {
          await t.tap(find
              .byWidgetPredicate((w) => w is Text && texts.contains(w.data))
              .first);
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await t.pump();
      }

      await tap([S.gedaan, S.timerGezet]);
      expect(told, 1);
      await tap([S.ongedaanMaken]);
      expect(told, 2);
    });
  });
}
