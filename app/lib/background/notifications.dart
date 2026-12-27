import 'dart:convert';
import 'dart:ui' show PluginUtilities;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel, MissingPluginException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../config.dart';
import '../core/day_inputs.dart';
import '../core/day_plan.dart';
import '../core/place_clock.dart';
import '../data/brightsky.dart';
import '../data/day_skips.dart';
import '../data/hour_prices.dart';
import '../data/forecast_cache.dart';
import '../data/plan_anchor_store.dart';
import '../data/profiles.dart';
import '../data/settings.dart';
import '../data/sun_log.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'messages.dart';
import 'notification_actions.dart';
import 'nudge_log.dart';

// The texts of the messages, pure and testable; still importable from
// here.
export 'messages.dart';
// A tap on a message asks for a tab (Today screen).
export 'notification_actions.dart' show notificationTab;

/// All (local) notifications. Delivery times and the times in their texts
/// are on the roof's clock: the zone of the chosen town (a world town has
/// its own, e.g. Australia/Sydney) or of its country (productplan: reken in
/// UTC, toon in dak-tijdzone). The rest of the app uses that same clock
/// (core/place_clock.dart). Only a phone whose own clock is in another zone
/// sees a difference; then nothing is scheduled (see phoneInPlaceZone in
/// core/place_clock.dart).
class Notifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _morningId = 1;
  static const _eveningId = 2;
  static const _weekId = 3;

  /// Review 6, §5.6 (R3-A): the message at the start moment of an
  /// appliance without a timer. (4: "Nu goedkoop", 5: the test message.)
  static const _startNudgeId = 6;

  /// Ronde 6, groep AE (AE2): the ids of the start message, "Nu goedkoop"
  /// and the low-price message, for [plannedButGone]'s day records.
  static const startNudgeId = _startNudgeId;
  static const cheapNowId = 4;
  static const priceAlertId = 8;

  /// The place on the phone of the message [payload] belongs to.
  /// Update 2 (u2msg, D4): a message set ahead carries its own id
  /// ([MessagePayload.id]): a tap on its button shows "Genoteerd" in its
  /// own place, not on the morning message's.
  static int _idOf(MessagePayload payload) =>
      payload.id ??
      switch (payload.kind) {
        MessagePayload.startNudge => _startNudgeId,
        MessagePayload.reminder => _reminderId,
        MessagePayload.evening => _eveningId,
        _ => _morningId,
      };

  /// Review 6, §3.6 (R4-A): "Herinner me om 13:00", the message the user
  /// asked for when a timer could not be set yet. F10 (verbeteringen
  /// ronde 2): one per appliance. The first one asked for keeps this id
  /// (as before), the others take one of [reminderMoreIds].
  static const _reminderId = 7;

  /// F10: the ids of the further reminders: after the ones
  /// [ongoingIdOf] gives, so they never meet an ongoing "klaar rond"
  /// line, the fixed ids 1–9 or the ahead ids. Given out free, not by a
  /// hash: two appliances never share one.
  static final reminderMoreIds = [
    for (var i = 0; i < _reminderMax; i++) ongoingIdEnd + i
  ];

  /// M8 (verbeteringen ronde 3): how long a reminder whose own end has
  /// already come at its moment stays: "Zet hem nu aan" at the start of a
  /// run without a timer. As the start message ([startNudgeStays] in
  /// scheduler/message_policy.dart).
  static const reminderMinStay = Duration(hours: 1);

  /// More reminders than appliances a household has.
  static const _reminderMax = 32;

  /// Every id a reminder may have.
  static final reminderIds = [_reminderId, ...reminderMoreIds];

  /// The reminders asked for, one line per appliance: 'id|iso|notification
  /// id', so Today can show "Je krijgt om 13:00 een melding". A line
  /// without its notification id ('id|iso', the one reminder before F10)
  /// has [_reminderId].
  static const reminderKey = 'timer_reminder_v1';

  /// update 4 (a50 #48): counts every change of a reminder (set or taken
  /// away), so each "Herinner me" row on Today reads it again: a new
  /// moment for the same appliance replaces its earlier one, and that row
  /// then shows its button again instead of "Je krijgt om 13:00 een
  /// melding".
  static final reminderChanged = ValueNotifier<int>(0);

  /// F10: the stored reminders ([reminderKey]), also the ones whose moment
  /// has passed (their message may still be shown).
  static List<({String run, DateTime atUtc, int id})> _reminderLines(
      String? raw) {
    if (raw == null) return const [];
    final out = <({String run, DateTime atUtc, int id})>[];
    for (final line in raw.split('\n')) {
      final parts = line.split('|');
      if (parts.length < 2 || parts.length > 3 || parts[0].isEmpty) continue;
      // A moment it cannot read: as one that has passed (it can still be
      // taken away).
      final at = DateTime.tryParse(parts[1])?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final id = parts.length == 3 ? int.tryParse(parts[2]) : _reminderId;
      if (id == null || !reminderIds.contains(id)) continue;
      // One per appliance and per id: the later line wins.
      out.removeWhere((e) => e.run == parts[0] || e.id == id);
      out.add((run: parts[0], atUtc: at, id: id));
    }
    return out;
  }

  static Future<void> _writeReminders(
      List<({String run, DateTime atUtc, int id})> list) async {
    final prefs = SharedPreferencesAsync();
    if (list.isEmpty) {
      await prefs.remove(reminderKey);
    } else {
      await prefs.setString(reminderKey, [
        for (final e in list)
          '${e.run}|${e.atUtc.toUtc().toIso8601String()}|${e.id}'
      ].join('\n'));
    }
  }
  static bool _inited = false;
  static String _zone = 'Europe/Amsterdam';

  /// Sets the roof time zone (an IANA name such as Europe/Berlin). An
  /// unknown name keeps the zone in use (the town's clock then falls back
  /// to the phone's, see usePlaceZone).
  static Future<void> useTimeZone(String name) async {
    await init();
    usePlaceZone(name);
    if (name == _zone) return;
    try {
      tz.setLocalLocation(tz.getLocation(name));
      _zone = name;
    } catch (e) {
      await logError('notifications.zone', e);
    }
  }

  /// Update 1 (u1msg, C26): the notifications' zone follows the town's
  /// clock in use in this isolate ([placeLocation], set by main() and by
  /// Settings), as [useTimeZone] does in the background.
  static Future<void> _followPlaceZone() async {
    await init();
    final loc = placeLocation;
    if (loc == null || loc.name == _zone) return;
    tz.setLocalLocation(loc);
    _zone = loc.name;
  }

  /// One initialisation, also when the app start and the startup pipeline
  /// ask at the same time.
  static Future<void>? _initing;

  static Future<void> init() {
    if (_inited) return Future.value();
    return _initing ??= _init().whenComplete(() => _initing = null);
  }

  static Future<void> _init() async {
    // Shared with the town's clock: parsed once per isolate.
    ensureTzLoaded();
    // The town's zone when it is already known in this isolate, so nothing
    // scheduled before useTimeZone runs lands at Amsterdam's hour.
    final loc = placeLocation;
    if (loc != null) _zone = loc.name;
    tz.setLocalLocation(loc ?? tz.getLocation(_zone));
    await _initialize(_ios ? await _storedCategories() : const []);
    _inited = true;
  }

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  /// The plugin's own initialisation. On iOS also the button sets
  /// ([categories], [darwinCategoryId]) of the messages that wait: iOS
  /// forgets them when the app stops, and a message whose set is unknown
  /// shows no buttons. No permission question here: the setup asks, as on
  /// Android (internal notes, 2c).
  /// Update 2 (u2settings, D8): the button words the iOS sets were last
  /// declared with ([darwinCategoryWords]); null before.
  static String? _declaredWords;

  static Future<void> _initialize(List<String> categories) async {
    _declaredWords = darwinCategoryWords(categories);
    // A white-on-transparent sun: Android draws small icons from the alpha
    // channel only, so the full-colour launcher icon would be a white blob.
    // Aesthetic round (kNewLook, off for 1.0): the icon's horizon.
    final android = AndroidInitializationSettings(newLookEnabled
        ? 'ic_stat_sunmoment_horizon'
        : 'ic_stat_sunmoment');
    final ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        for (final c in categories) ?darwinCategory(c),
      ],
    );
    await _plugin.initialize(
      settings: InitializationSettings(android: android, iOS: ios),
      // A tap on the text while the app runs: the right day.
      onDidReceiveNotificationResponse: notificationTapped,
      // "Wasmachine aangezet": logged in the background, app closed. Only
      // when the handler can be found by handle (not in unit tests).
      onDidReceiveBackgroundNotificationResponse:
          PluginUtilities.getCallbackHandle(notificationActionTapped) == null
              ? null
              : notificationActionTapped,
    );
  }

  /// iOS: the button sets in use ([darwinCategoryId]), newest last.
  static const _categoriesKey = 'ios_categories_v1';

  /// At most this many sets are kept (a set per run combination and
  /// "Timer gezet"/"aangezet"; the messages of about a week).
  static const _maxCategories = 24;

  static Future<List<String>> _storedCategories() async {
    try {
      return await SharedPreferencesAsync().getStringList(_categoriesKey) ??
          const [];
    } catch (_) {
      return const [];
    }
  }

  /// iOS: makes sure the button set [id] is known before a message with
  /// it is set (Apple: categories are declared by the app, "Declaring your
  /// actionable notification types"). The plugin only takes them at its
  /// initialisation, so it is initialised again with the new set added.
  static Future<void> _useCategory(String? id) async {
    if (!_ios || id == null) return;
    final list = [...await _storedCategories()];
    // Update 2 (u2settings, D8): a known set is declared again when its
    // words changed since (the language switched in a running app):
    // else the buttons kept the old language until the app restarted.
    if (list.contains(id)) {
      if (_declaredWords == darwinCategoryWords(list)) return;
    } else {
      list.add(id);
      while (list.length > _maxCategories) {
        list.removeAt(0);
      }
      await SharedPreferencesAsync().setStringList(_categoriesKey, list);
    }
    await _initialize(list);
  }

  /// When the app was opened by a tap on a message: the tab it asks for
  /// ([notificationTab]). Call once, at start.
  static Future<void> readLaunchTap() async {
    try {
      await init();
      final details = await _plugin.getNotificationAppLaunchDetails();
      final response = details?.notificationResponse;
      if (details?.didNotificationLaunchApp == true && response != null) {
        notificationTapped(response);
      }
    } catch (_) {
      // No plugin answer (tests, an isolate without it): not opened by a
      // message then.
    }
  }

  /// Creates both channels, or renames them after a language switch.
  /// Done explicitly: the plugin's own "update" action would never create a
  /// missing channel, and Android drops notifications for unknown channels.
  static Future<void> _ensureChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    // Group AG (round 6): once per isolate for the same words. Every
    // message planned asked Android twice (two binder calls and a read of
    // the stored flag below), several times in each run. Only the app
    // deletes a channel, so one made here stays; a new language makes
    // them again (renamed).
    final words = channelWords;
    final made = _channelsMadeFor;
    if (made != null && identical(made.$1, android) && made.$2 == words) {
      return;
    }
    // Kernflow B4 (§4): one kind of message, one channel. The morning's
    // id stays (whoever silenced it keeps it silenced); the evening
    // message comes on it too.
    await android.createNotificationChannel(AndroidNotificationChannel(
      'ochtend',
      S.kanaalDag,
      description: S.kanaalDagUitleg,
      importance: Importance.defaultImportance,
    ));
    // P046-4 (honderd perspectieven): no message uses the old evening
    // channel any more. Shown in Android's settings it only misled:
    // switching "Avondmelding" off or on changed nothing. Removed once.
    await _removeOldEveningChannel(android);
    await android.createNotificationChannel(AndroidNotificationChannel(
      'week',
      _weekChannelName,
      description: _weekChannelDescription,
      importance: Importance.low,
    ));
    _channelsMadeFor = (android, words);
  }

  /// The plugin and the words the channels were last made with in this
  /// isolate ([_ensureChannels]); null before.
  static (Object, String)? _channelsMadeFor;

  /// Tests: the channels count as not made yet in this isolate.
  @visibleForTesting
  static void debugForgetChannels() => _channelsMadeFor = null;

  /// The names and descriptions [_ensureChannels] gives the channels.
  @visibleForTesting
  static String get channelWords => [
        S.kanaalDag,
        S.kanaalDagUitleg,
        _weekChannelName,
        _weekChannelDescription
      ].join('\u0000');

  static const _eveningChannelGoneKey = 'avond_channel_removed_v1';

  static Future<void> _removeOldEveningChannel(
      AndroidFlutterLocalNotificationsPlugin android) async {
    final prefs = SharedPreferencesAsync();
    try {
      if (await prefs.getBool(_eveningChannelGoneKey) == true) return;
      await android.deleteNotificationChannel(channelId: 'avond');
      await prefs.setBool(_eveningChannelGoneKey, true);
    } catch (_) {
      // Tried again at the next start.
    }
  }

  /// FLAGS agent (backlog M1, M3): with the Sunday message a choice all
  /// year, or the month message on, the 'week' channel is the overviews
  /// ("Overzichten"); else the winter Sunday message's name, as in 1.0.
  static bool get _overviews => weekMessageEnabled || monthMessageEnabled;
  static String get _weekChannelName =>
      _overviews ? S.kanaalOverzicht : S.kanaalWeek;
  static String get _weekChannelDescription =>
      _overviews ? S.kanaalOverzichtUitleg : S.kanaalWeekUitleg;

  /// Whether Android lets SunMoment show notifications; null when unknown.
  static Future<bool?> areEnabled() async {
    try {
      await init();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return (await ios.checkPermissions())?.isEnabled;
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled();
    } catch (_) {
      return null;
    }
  }

  /// Whether the morning channel is switched on in Android's settings: the
  /// app can be allowed while the user muted just that category. Null when
  /// unknown (channel not created yet, or no Android).
  static Future<bool?> isMorningChannelOn() async {
    try {
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final channels = await android?.getNotificationChannels();
      final morning = channels?.where((c) => c.id == 'ochtend').firstOrNull;
      if (morning == null) return null;
      return morning.importance != Importance.none;
    } catch (_) {
      return null;
    }
  }

  /// Whether a morning notification is currently waiting to be delivered.
  static Future<bool> isMorningScheduled() async {
    try {
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == _morningId);
    } catch (_) {
      return false;
    }
  }

  /// Whether any daily message waits: morning, evening, at the start, "Nu
  /// goedkoop", or one set days ahead. For "Melding komt niet?" where the
  /// morning message is not the (only) one.
  static Future<bool> isDailyScheduled() async {
    try {
      await init();
      final ids = {
        _morningId,
        _eveningId,
        _startNudgeId,
        _cheapNowId,
        ...aheadIds,
      };
      return (await _plugin.pendingNotificationRequests())
          .any((p) => ids.contains(p.id));
    } catch (_) {
      return false;
    }
  }

  /// Whether a message still waits that is about [today]'s runs: the
  /// morning message (also one set ahead), "Nu goedkoop", and with [price]
  /// tonight's message about a cheap night (the evening message about the
  /// sun is about tomorrow). Unknown: false.
  static Future<bool> awaitsToday(DateTime today,
      {required bool price}) async {
    try {
      await init();
      return (await _plugin.pendingNotificationRequests()).any((p) {
        if (p.id == _cheapNowId) return true;
        if (p.id == _eveningId) return price;
        if (p.id != _morningId && !aheadIds.contains(p.id)) return false;
        final m = MessagePayload.decode(p.payload);
        return m?.kind == MessagePayload.morning && m?.day == dayKey(today);
      });
    } catch (_) {
      return false;
    }
  }

  /// M9 (verbeteringen ronde 3): whether a morning or evening message is
  /// on record as still to come while the phone no longer holds it:
  /// Android takes away every alarm of an app that was stopped by force
  /// (in its settings, or by a maker's "clean up" that does the same).
  /// Then an app start must plan again, also within the hour. Unknown
  /// (the list cannot be read): false.
  ///
  /// Ronde 6, groep AE (AE2): also the messages kept as 'yyyy-mm-dd|UTC'
  /// under the keys in [dayRecords] (key → id): the start message, "Nu
  /// goedkoop" and the low-price message. With "Op het moment zelf" the
  /// start message (or "Nu goedkoop") is the day's only one; it was lost
  /// when the app opened within the hour after a forced stop.
  static Future<bool> plannedButGone(
      {Map<String, int> dayRecords = const {}}) async {
    try {
      final now = utcNow();
      final prefs = SharedPreferencesAsync();
      DateTime? dayRecordAt(String? v) {
        final parts = v?.split('|');
        return parts != null && parts.length == 2
            ? DateTime.tryParse(parts[1])
            : null;
      }

      final ids = [
        for (final (key, id) in const [
          (_morningAtKey, _morningId),
          (_eveningAtKey, _eveningId),
        ])
          if ((await _readAt(key))?.isAfter(now) ?? false) id,
        for (final e in dayRecords.entries)
          if (dayRecordAt(await prefs.getString(e.key))?.isAfter(now) ??
              false)
            e.value,
      ];
      if (ids.isEmpty) return false;
      await init();
      final pending = {
        for (final p in await _plugin.pendingNotificationRequests()) p.id
      };
      if (ids.any((id) => !pending.contains(id))) return true;
      // Android: the list above is the plugin's own, which a forced stop
      // leaves as it was; the phone knows whether the alarm is there.
      final held = await SystemChannel.heldMessages(ids);
      return held != null && ids.any((id) => !held.contains(id));
    } catch (_) {
      return false;
    }
  }

  /// The day ('yyyy-mm-dd') of the morning message Android still holds,
  /// or null when none is waiting.
  static Future<String?> pendingMorningDay() async {
    try {
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      final p = pending.where((p) => p.id == _morningId).firstOrNull;
      return p == null ? null : MessagePayload.decode(p.payload)?.day;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> requestPermission() async {
    await init();
    // iOS: Apple's own question, asked here (in the setup, or when a
    // message is switched on in Settings), never at start.
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Schedules (or replaces) the morning notification at the next occurrence
  /// of [hour]:[minute] local time. Inexact: usually near the time, but Doze can delay it much
  /// longer (see waitingGrace); needs no
  /// exact-alarm permission (Play policy).
  ///
  /// The message is relative ("klaar over 4,5 uur"), so it disappears at
  /// [expiresUtc] (the end of the sunny window) instead of misleading later.
  ///
  /// With [day] (a local date) it goes out on that day, so the message and
  /// its delivery day always match.
  ///
  /// [runs]: the appliances that get a button "… aangezet" or "Timer
  /// gezet" ([morningActionRuns], notification_actions.dart), in the order
  /// of the plan.
  ///
  /// [springAfter]: see [lastBeforeQuietLine].
  ///
  /// True when it is scheduled; false when the time on [day] has passed
  /// (nothing then goes out).
  static Future<bool> scheduleMorning({
    required String title,
    required String body,
    required int hour,
    required int minute,
    DateTime? expiresUtc,
    DateTime? day,
    List<MorningAction> runs = const [],
    DateTime? lockAtUtc,
    bool springAfter = false,
  }) async {
    await init();
    // As scheduleReminder: the hour is the roof's, not the default zone's.
    await _followPlaceZone();
    // Review 5, §4.6 (r5-c): with several houses, which one.
    title = await withHouseName(title);
    await _ensureChannels();
    final now = tz.TZDateTime.from(utcNow(), tz.local);
    var at = day == null
        ? placeMoment(tz.local, now.year, now.month, now.day, hour, minute)
        : placeMoment(tz.local, day.year, day.month, day.day, hour, minute);
    // Construct by fields: adding Duration(days: 1) is 24 absolute hours and
    // lands an hour off across a DST night.
    if (!at.isAfter(now)) {
      if (day != null) return false;
      at = placeMoment(tz.local, now.year, now.month, now.day + 1, hour, minute);
    }
    // P028-1: abroad on the home clock, not in the phone's night.
    if (phoneNightAbroad(at)) {
      await withdrawMorning();
      return false;
    }
    // GROUP-F (persona 51): the last one before the app goes quiet.
    body = await withClosingLine(body, at, lockAtUtc,
        springAfter: springAfter);
    // Before the next time overwrites the record, keep one that already went
    // out: opening the app after today's message must not erase it.
    final prefs = SharedPreferencesAsync();
    final old = await prefs.getString(_morningAtKey);
    final oldAt = await _readAt(_morningAtKey);
    await onRecord(() async {
      if (old != null && oldAt != null && !oldAt.isAfter(utcNow())) {
        await prefs.setString(_morningSentKey, old);
      }
      await prefs.setString(_morningAtKey, at.toUtc().toIso8601String());
    });
    // Without an end of its own ("Vandaag misschien zon"): over at the
    // town's midnight. Group BL: on Android too; it stayed into the next
    // day, until the next background run.
    final timeout =
        _timeoutMs(at, expiresUtc) ?? _untilMidnight(at).inMilliseconds;
    final payload = MessagePayload(
      kind: MessagePayload.morning,
      day: dayKey(at),
      runs: [for (final r in runs) r.id],
      timers: [
        for (final r in runs)
          if (r.timer) r.id,
        // R8 #15: "Geregeld" for a clock-time head ([runActionLabelIn]).
        for (final r in runs)
          if (r.clock) '$clockMark${r.id}'
      ],
      title: title,
      body: body,
      // iOS has no timeoutAfter: [clearExpired] takes it away.
      untilMs: at.millisecondsSinceEpoch + timeout,
      // Review 6, §5.4: a last button "Vandaag niet" next to the run
      // buttons (at most two, so three in all: what Android shows).
      skip: runs.isNotEmpty && runs.length <= maxMorningActions,
    );
    await _noteUntil(_morningId, at, payload.untilMs!,
        payload: payload.encode());
    // iOS: the buttons come from a set the app declares first.
    final category = payload.runs.isEmpty
        ? null
        : darwinCategoryId(payload.runs, payload.timers!.toSet(),
            skip: payload.skip);
    await _useCategory(category);
    await _plugin.zonedSchedule(
      id: _morningId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, timeout, payload.runs,
            timers: payload.timers!.toSet(), skip: payload.skip),
        iOS: DarwinNotificationDetails(categoryIdentifier: category),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  /// The morning message's Android look, with a button "… aangezet" per
  /// run in [runs]. A tap on one logs that run in the background
  /// (notification_actions.dart); the message stays until it is shown
  /// again with one button less, or with "Genoteerd".
  /// Review 7, fix 18: the day's messages (morning, evening, the moment
  /// itself, the cheap hours, the week) say the plan's head and its clock
  /// time, nothing private: shown in full on the lock screen, also where
  /// the phone hides the contents of other messages. With more than one
  /// house the title also carries the label the user gave the house
  /// ([withHouseName]).
  /// With [kLockScreenPrivate] they follow the system's choice instead.
  static NotificationVisibility get lockScreenVisibility =>
      lockScreenPrivateEnabled
          ? NotificationVisibility.private
          : NotificationVisibility.public;

  /// The morning message's Android look, for tests.
  @visibleForTesting
  static AndroidNotificationDetails morningDetailsForTest(String body,
          {bool quiet = false}) =>
      _morningDetails(body, null, const [], quiet: quiet);

  static AndroidNotificationDetails _morningDetails(
          String body, int? timeoutMs, List<String> runs,
          {bool quiet = false,
          Set<String> timers = const {},
          bool skip = false,
          String? undo}) =>
      AndroidNotificationDetails(
        'ochtend',
        S.kanaalDag,
        channelDescription: S.kanaalDagUitleg,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(body),
        timeoutAfter: timeoutMs,
        // Review 7, fix 18: the title is the plan's head ("Wasmachine:
        // zet de timer op 7 uur"), nothing private: readable on a locked
        // screen that hides contents.
        visibility: lockScreenVisibility,
        // Shown again after a tap: no second sound.
        onlyAlertOnce: quiet,
        // Put back after a cancel, it is a new post on Android, where
        // onlyAlertOnce does not hold: no sound, no vibration then.
        silent: quiet,
        actions: [
          for (final id in runs)
            AndroidNotificationAction(
              actionIdFor(id),
              runActionLabelIn(id, timers),
              cancelNotification: false,
            ),
          // Review 6, §5.4: "Vandaag niet" for what is still open.
          if (skip && runs.isNotEmpty)
            AndroidNotificationAction(skipActionId,
                runs.length > 1 ? S.vandaagNietAlle : S.vandaagNiet,
                cancelNotification: false),
          // Review 6, §5.3: take the last tap back.
          if (undo != null)
            AndroidNotificationAction(
                widgetUndoActionId(undo), S.ongedaanMaken,
                cancelNotification: false),
        ],
      );

  /// After a tap on "… aangezet": the same message with the buttons in
  /// [payload] that are left and "Wasmachine aangezet. Genoteerd." on
  /// top; with none left, only that line, which goes away by itself.
  ///
  /// With [undo] (review 6, §5.3, R3-A: the tap really noted the run) the
  /// message also gets one button "Ongedaan maken" while it shows
  /// ([handleMessageUndo]); the line alone then stays a minute, as the
  /// widget's "Ongedaan maken", instead of eight seconds.
  static Future<void> confirmMorningAction(
      MessagePayload payload, String doneId,
      {bool undo = false}) async {
    await init();
    await _ensureChannels();
    final id = _idOf(payload);
    // "Timer gezet" was the button: then the line says so too, never
    // "aangezet" (review 6, §1.19).
    final timer = payload.timers?.contains(doneId) ??
        (await timerRunIds()).contains(doneId);
    final noted =
        S.meldingGenoteerd(S.applianceName(doneId), timer: timer);
    final next = payload.withUndo(undo ? doneId : null);
    // iOS takes a message away after a tap on its button, and cannot let
    // one go away by itself: only when buttons are left, the message comes
    // back with those, silently. No "Genoteerd" that would stay.
    if (_ios) {
      await _confirmOnIos(next, noted, doneId);
      return;
    }
    // Update 2 (u2msg, D4): what shows is no longer the planned message.
    await _forgetShown(id);
    if (payload.runs.isEmpty) {
      // Fixer 25 (r61): nothing left to do, so the done line is the
      // title, not the instruction that was just carried out.
      await _plugin.show(
        id: id,
        title: await withHouseName(noted),
        body: '',
        payload: undo ? next.encode() : null,
        notificationDetails: NotificationDetails(
          android: _morningDetails(
              '', undo ? _undoMs : _notedMs, const [],
              quiet: true, undo: next.undo),
        ),
      );
      return;
    }
    final until = payload.untilMs;
    final left = until == null
        ? null
        : until - utcNow().millisecondsSinceEpoch;
    if (left != null && left <= 0) {
      await _plugin.cancel(id: id);
      return;
    }
    // Review 11.12.1: "Genoteerd" on top, the plan's own title below it,
    // so the lock screen does not lead with a task that is done.
    final body = await _leftOver(payload, doneId);
    await _plugin.show(
      id: id,
      title: await withHouseName(noted),
      body: body,
      payload: next.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, left, payload.runs,
            quiet: true,
            timers: payload.timers?.toSet() ?? await timerRunIds(),
            skip: payload.skip,
            undo: next.undo),
      ),
    );
  }

  static Future<void> _confirmOnIos(
      MessagePayload payload, String noted, String doneId) async {
    final until = payload.untilMs;
    if (payload.runs.isEmpty ||
        (until != null && until <= utcNow().millisecondsSinceEpoch)) {
      return;
    }
    final timers = payload.timers?.toSet() ?? await timerRunIds();
    final category = darwinCategoryId(payload.runs, timers,
        skip: payload.skip, undo: payload.undo);
    await _useCategory(category);
    await _plugin.show(
      id: _idOf(payload),
      // Ronde 6, groep AE (AE3): with several houses, which one, as on
      // Android.
      title: await withHouseName(noted),
      body: await _leftOver(payload, doneId),
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        iOS: DarwinNotificationDetails(
          categoryIdentifier: category,
          presentSound: false,
          interruptionLevel: InterruptionLevel.passive,
        ),
      ),
    );
  }

  /// Review 6, §5.3 (R3-A): after "Ongedaan maken": the message as it
  /// was, with the buttons of [payload] (its own text, no "Genoteerd"),
  /// silently, until its own end. Over already: taken away.
  static Future<void> restoreMessage(MessagePayload payload) async {
    await init();
    await _ensureChannels();
    final id = _idOf(payload);
    final until = payload.untilMs;
    final left =
        until == null ? null : until - utcNow().millisecondsSinceEpoch;
    if (payload.runs.isEmpty ||
        payload.body.isEmpty ||
        (left != null && left <= 0)) {
      await _plugin.cancel(id: id);
      return;
    }
    final timers = payload.timers?.toSet() ?? await timerRunIds();
    final category = _ios
        ? darwinCategoryId(payload.runs, timers, skip: payload.skip)
        : null;
    await _useCategory(category);
    // Fixer 24: a button was tapped, which keeps the messages coming.
    final body = _withoutQuietLine(payload.body);
    await _plugin.show(
      id: id,
      title: payload.title,
      body: body,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, left, payload.runs,
            quiet: true, timers: timers, skip: payload.skip),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: category,
          presentSound: false,
          interruptionLevel: InterruptionLevel.passive,
        ),
      ),
    );
  }

  /// Review 6, §5.4 (R3-A): after "Vandaag niet" for the runs in
  /// [payload]: one line ("Blijft vandaag uit je plan en je meldingen.")
  /// with "Ongedaan maken", for a minute. iOS cannot let a message go
  /// away by itself: there the message is only taken away. Nothing was
  /// left alone: taken away too.
  static Future<void> confirmSkip(MessagePayload payload) async {
    await init();
    final id = _idOf(payload);
    if (_ios || payload.runs.isEmpty) {
      await _plugin.cancel(id: id);
      return;
    }
    await _ensureChannels();
    // Update 2 (u2msg, D4): what shows is no longer the planned message.
    await _forgetShown(id);
    final next = payload.withUndo(MessagePayload.undoSkip);
    // Fixer 24: name what was left alone ("Wasmachine, Vaatwasser:
    // Vandaag niet", as Today writes it): the tap takes every run in the
    // message, not only the button next to it.
    final names = S.joinNames(payload.runs.map(S.applianceName));
    final body = '$names: ${S.vandaagNiet}\n${S.vandaagNietUitleg}';
    await _plugin.show(
      id: id,
      // Fixer 25 (r61): what was chosen, not the instruction it skips.
      title: await withHouseName(S.vandaagNiet),
      body: body,
      payload: next.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, _undoMs, const [],
            quiet: true, undo: next.undo),
      ),
    );
  }

  /// The text under "Genoteerd" after a tap for [doneId]: the message
  /// without the runs that need nothing more ([messageWithoutDone]).
  static Future<String> _leftOver(MessagePayload payload, String doneId) async {
    final offered = {
      for (final t in payload.timers ?? const <String>[])
        t.startsWith(clockMark) ? t.substring(clockMark.length) : t,
    };
    Iterable<String> chosen = const [];
    try {
      chosen = (await Settings.load())?.applianceIds ?? const [];
    } catch (_) {
      // Only to see where another appliance's line begins.
    }
    return messageWithoutDone(payload.title, _withoutQuietLine(payload.body),
        done: {doneId, ...offered}.difference(payload.runs.toSet()),
        open: payload.runs,
        ids: {doneId, ...offered, ...payload.runs, ...chosen});
  }

  /// Fixer 24: [body] without the line [S.laatsteVoorStil]
  /// ([withLastBeforeQuiet]): shown again after a tap on a button, which
  /// already keeps the messages coming (NudgeLog.opened).
  static String _withoutQuietLine(String body) {
    for (final spring in const [true, false]) {
      final line = '\n${lastBeforeQuietLine(spring: spring)}';
      if (body.endsWith(line)) {
        return body.substring(0, body.length - line.length);
      }
    }
    return body;
  }

  /// How long "Genoteerd" stays.
  static const _notedMs = 20000;

  /// How long a line with "Ongedaan maken" stays: a minute, as on the
  /// widget (review 4, #31).
  static const _undoMs = 60000;

  /// Takes the morning message out of the shade (a tap that logs nothing).
  static Future<void> dismissMorning() async {
    await init();
    await _plugin.cancel(id: _morningId);
  }

  /// As [dismissMorning], for the message [payload] belongs to.
  static Future<void> dismissMessage(MessagePayload payload) async {
    await init();
    await _plugin.cancel(id: _idOf(payload));
  }

  /// Review 11.19.1: a tap on "… aangezet" after the trial: in place of the
  /// message, quietly, one line that says why nothing was noted, without
  /// buttons. A tap opens the app (kind [MessagePayload.test]).
  static Future<void> showLockedNotice(MessagePayload payload) =>
      _showNotice(payload, S.widgetProefVoorbij);

  /// A tap on a button that the phone could not store (storage full): said
  /// in place of the message, as the app says it on the screen.
  static Future<void> showNotSavedNotice(MessagePayload payload) =>
      _showNotice(payload, S.nietBewaard);

  static Future<void> _showNotice(MessagePayload payload, String text) async {
    await init();
    await _ensureChannels();
    final id = _idOf(payload);
    await _forgetShown(id);
    final title = await withHouseName(text);
    // Over when the message it replaces is (else at midnight): before, it
    // had no end and stayed until it was swiped away.
    final nowMs = utcNow().millisecondsSinceEpoch;
    final until = payload.untilMs != null && payload.untilMs! > nowMs
        ? payload.untilMs!
        : nowMs +
            _untilMidnight(tz.TZDateTime.from(utcNow(), tz.local))
                .inMilliseconds;
    await _plugin.show(
      id: id,
      title: title,
      body: '',
      // Kind test: a tap only opens the app; iOS reads the end from it
      // ([clearExpired]).
      payload: MessagePayload(
        kind: MessagePayload.test,
        day: payload.day,
        runs: const [],
        title: title,
        body: '',
        untilMs: until,
      ).encode(),
      notificationDetails: NotificationDetails(
        android: _ios
            ? null
            : _morningDetails('', until - nowMs, const [], quiet: true),
        iOS: _ios
            ? const DarwinNotificationDetails(
                presentSound: false,
                interruptionLevel: InterruptionLevel.passive,
              )
            : null,
      ),
    );
  }

  /// Review 6, §5.6 (R3-A): "Wasdroger: Zet nu aan" at [atUtc], the start
  /// moment of an appliance without a timer ([run]), with its button
  /// "Wasdroger aangezet". Inexact, as every message here. Gone at
  /// [expiresUtc]. On the morning message's channel, quietly placed: its
  /// own id, so it never replaces the morning message.
  /// M10 (verbeteringen ronde 3): true when it was planned; false when
  /// its moment has passed or falls in the phone's night abroad, so the
  /// caller keeps no record of a message that never comes.
  static Future<bool> scheduleStartNudge({
    required String title,
    required String body,
    required DateTime atUtc,
    required String run,
    DateTime? expiresUtc,
  }) async {
    await init();
    // a25fix4 (widget-2): what was planned, so "Ongedaan maken" after
    // "Vandaag niet" can plan it again ([restoreStartNudge]).
    final args = jsonEncode({
      'title': title,
      'body': body,
      'at': atUtc.millisecondsSinceEpoch,
      'run': run,
      if (expiresUtc != null) 'exp': expiresUtc.millisecondsSinceEpoch,
    });
    title = await withHouseName(title);
    await _ensureChannels();
    final at = tz.TZDateTime.from(atUtc, tz.local);
    // P028-1: abroad on the home clock, not in the phone's night.
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local)) ||
        phoneNightAbroad(at)) {
      return false;
    }
    await onRecord(() =>
        SharedPreferencesAsync().setString(_startNudgeArgsKey, args));
    final timeout = _timeoutMs(at, expiresUtc);
    final payload = MessagePayload(
      kind: MessagePayload.startNudge,
      day: dayKey(at),
      runs: [run],
      timers: const [],
      title: title,
      body: body,
      untilMs: at.millisecondsSinceEpoch +
          (timeout ?? _untilMidnight(at).inMilliseconds),
      // Cycle 3, group G (angle 62): "Vandaag niet" next to "… aangezet"
      // ([kStartNudgeSkip]).
      skip: startNudgeSkipEnabled,
    );
    // Fixer 23: its end on record, so a late delivery (a phone that was
    // off) goes when it is over ([clearExpired]).
    await _noteUntil(_startNudgeId, at, payload.untilMs!);
    final category =
        darwinCategoryId(payload.runs, const {}, skip: payload.skip);
    await _useCategory(category);
    await _plugin.zonedSchedule(
      id: _startNudgeId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, timeout, payload.runs,
            skip: payload.skip),
        iOS: DarwinNotificationDetails(categoryIdentifier: category),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  /// Takes the start-moment message away, waiting or shown. With
  /// [forRun]: only when it is about that appliance.
  static Future<void> cancelStartNudge({String? forRun}) async {
    await init();
    if (forRun != null) {
      String? raw;
      final pending = await _plugin.pendingNotificationRequests();
      raw = pending.where((p) => p.id == _startNudgeId).firstOrNull?.payload;
      if (raw == null) {
        try {
          final active = await _plugin.getActiveNotifications();
          raw = active.where((a) => a.id == _startNudgeId).firstOrNull?.payload;
        } catch (_) {
          // Not every system lists the shown messages; the planned one was
          // looked at.
        }
      }
      final p = MessagePayload.decode(raw);
      if (p == null || !p.runs.contains(forRun)) return;
    }
    await _plugin.cancel(id: _startNudgeId);
    // One that still waited never comes: without this its record read as
    // "came" later that day, and a next run got no start message.
    await forgetFutureRecord(startNudgeAtKey);
  }

  static const _startNudgeArgsKey = 'start_nudge_args_v1';

  /// a25fix4 (widget-2): plans the start-moment message for one of [runs]
  /// again, as it was last planned ([scheduleStartNudge]), when its moment
  /// is still to come and no other start message waits: "Ongedaan maken"
  /// after "Vandaag niet" in the morning message. True when planned.
  static Future<bool> restoreStartNudge(List<String> runs) async {
    await init();
    Map<String, dynamic>? a;
    try {
      final raw = await SharedPreferencesAsync().getString(_startNudgeArgsKey);
      a = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      a = null;
    }
    if (a == null || !runs.contains(a['run'])) return false;
    final at = DateTime.fromMillisecondsSinceEpoch(a['at'] as int, isUtc: true);
    if (!at.isAfter(utcNow())) return false;
    final pending = await _plugin.pendingNotificationRequests();
    if (pending.any((p) => p.id == _startNudgeId)) return false;
    final planned = await scheduleStartNudge(
        title: a['title'] as String,
        body: a['body'] as String,
        atUtc: at,
        run: a['run'] as String,
        expiresUtc: a['exp'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(a['exp'] as int,
                isUtc: true));
    // On record again too, as when it was first planned.
    if (planned) {
      await SharedPreferencesAsync().setString(startNudgeAtKey,
          '${dayKey(placeTime(at))}|${at.toIso8601String()}');
    }
    return planned;
  }

  /// The waiting start-moment message's appliance, or null.
  static Future<String?> pendingStartNudgeRun() async {
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    final p = MessagePayload.decode(
        pending.where((p) => p.id == _startNudgeId).firstOrNull?.payload);
    return p?.runs.firstOrNull;
  }

  /// Update 1 (u1msg, C3): the ids among [ids] that still wait to be
  /// delivered are taken away; one the phone already shows stays until its
  /// own end (its doneBy / timeout). cancel(id) also removes a shown
  /// message, so a later plan with nothing for the NEXT morning or evening
  /// wiped today's valid one. When the list of waiting messages cannot be
  /// read, every id is cancelled (as before).
  ///
  /// Update 2 (u2msg, D4): a cancel also takes away a message the phone
  /// shows under the same id (today's 07:30 message while tomorrow's
  /// waits on id 1). Such a shown message that is still valid (its end
  /// has not come) is put back right after, silently, as it was.
  static Future<void> _cancelWaiting(Iterable<int> ids) async {
    await init();
    Set<int>? waiting;
    try {
      waiting = {
        for (final p in await _plugin.pendingNotificationRequests()) p.id
      };
    } catch (_) {
      waiting = null;
    }
    List<ActiveNotification> active;
    try {
      active = await _plugin.getActiveNotifications();
    } catch (_) {
      active = const [];
    }
    for (final id in ids) {
      if (waiting == null || waiting.contains(id)) {
        final shown = active.where((a) => a.id == id).firstOrNull;
        final keep = shown == null ? null : await _shownPayload(id, shown);
        await _plugin.cancel(id: id);
        await _forgetFutureNotes(id);
        if (keep != null) await _reshow(id, keep);
      }
    }
  }

  /// Update 2 (u2msg, D4): what the phone shows under [id] ([shown]),
  /// when it is still valid: iOS tells its payload; Android does not, so
  /// the last one planned under [id] whose time has come ([_noteUntil]).
  /// Null when it is over or unknown (then it simply goes, as before).
  static Future<MessagePayload?> _shownPayload(
      int id, ActiveNotification shown) async {
    final nowMs = utcNow().millisecondsSinceEpoch;
    MessagePayload? p;
    if (_ios) {
      p = MessagePayload.decode(shown.payload);
    } else {
      final due = [
        for (final e in _untilRecord(
                await SharedPreferencesAsync().getString(_untilKey))[id] ??
            const <_Note>[])
          if (e.at <= nowMs) e
      ];
      if (due.isEmpty || due.last.until <= nowMs) return null;
      p = MessagePayload.decode(due.last.payload);
    }
    if (p == null) return null;
    final until = p.untilMs;
    if (until != null && until <= nowMs) return null;
    if (p.kind == MessagePayload.morning &&
        p.day.compareTo(dayKey(placeNow())) < 0) {
      return null;
    }
    return p;
  }

  /// Update 2 (u2msg, D4): shows [p] again under [id], silently, until its
  /// own end, with its buttons.
  static Future<void> _reshow(int id, MessagePayload p) async {
    try {
      await _ensureChannels();
      final until = p.untilMs;
      final left =
          until == null ? null : until - utcNow().millisecondsSinceEpoch;
      final timers = p.timers?.toSet() ?? const <String>{};
      final category = _ios && p.runs.isNotEmpty
          ? darwinCategoryId(p.runs, timers, skip: p.skip)
          : null;
      await _useCategory(category);
      await _plugin.show(
        id: id,
        title: p.title,
        body: p.body,
        payload: p.encode(),
        notificationDetails: NotificationDetails(
          android: _morningDetails(p.body, left, p.runs,
              quiet: true, timers: timers, skip: p.skip),
          iOS: DarwinNotificationDetails(
            categoryIdentifier: category,
            presentSound: false,
            interruptionLevel: InterruptionLevel.passive,
          ),
        ),
      );
    } catch (e) {
      await logError('notif.reshow', e, typeOnly: true);
    }
  }

  /// Update 1 (u1msg, C3): the policy's "no morning message (any more)":
  /// as [cancelMorning], but only a waiting one (and only waiting ones set
  /// ahead). A message already in the shade stays.
  static Future<void> withdrawMorning() async {
    await _cancelWaiting([_morningId, ...aheadIds]);
    await _forgetMorningAt();
    // a25fix4 (background-1): the ones set ahead that never come.
    await AheadLog.dropFuture();
  }

  /// Update 1 (u1msg, C3): as [withdrawMorning], for the evening message.
  static Future<void> withdrawEvening() async {
    await _cancelWaiting([_eveningId]);
    await _forgetEveningAt();
  }

  /// Update 1 (u1msg, C3): as [withdrawMorning], for "Nu goedkoop". True
  /// when one was waiting (and is gone now).
  static Future<bool> withdrawCheapNow() async {
    await init();
    bool waits;
    try {
      waits = (await _plugin.pendingNotificationRequests())
          .any((p) => p.id == _cheapNowId);
    } catch (_) {
      waits = true;
    }
    if (waits) await _plugin.cancel(id: _cheapNowId);
    return waits;
  }

  /// Update 1 (u1msg): every message the app plans, waiting or shown, and
  /// the reminder asked for: on purpose, when they are about something
  /// that no longer holds (another place, the trial over, "Alles wissen").
  /// One list, so no place forgets one (before, the start message, id 6,
  /// "Nu goedkoop", id 4, and the reminder, id 7, were left in some).
  static Future<void> cancelAllMessages() async {
    for (final cancel in <Future<void> Function()>[
      cancelMorning,
      cancelEvening,
      cancelWeekly,
      cancelCheapNow,
      cancelStartNudge,
      cancelTimerReminder,
      cancelFlagMessages,
      cancelAhead,
      cancelTest,
    ]) {
      try {
        await cancel();
      } catch (e) {
        await logError('notif.cancel', e, typeOnly: true);
      }
    }
  }

  /// Update 2 (u2house, audit 100 dim. 79): every notification of the
  /// app, planned or shown, also the ongoing "Wasmachine klaar rond …"
  /// ones and the test message: for "Alles wissen" (the appliances they
  /// name are gone).
  static Future<void> cancelEverything() async {
    await cancelAllMessages();
    try {
      await init();
      await _plugin.cancelAll();
    } catch (e) {
      await logError('notif.cancel', e, typeOnly: true);
    }
  }

  static Future<void> cancelMorning() async {
    await init();
    await _plugin.cancel(id: _morningId);
    // iOS: the messages set days ahead are about the same mornings.
    await cancelAhead();
    await _forgetMorningAt();
  }

  static Future<void> _forgetMorningAt() async {
    // A message that already went out cannot be taken back: its record
    // stays, so a later time that day does not send a second one.
    final prefs = SharedPreferencesAsync();
    final at = await _readAt(_morningAtKey);
    if (at != null && at.isAfter(utcNow())) {
      await onRecord(() => prefs.remove(_morningAtKey));
    }
  }

  static const _morningAtKey = 'morning_at_v1';
  static const _morningSentKey = 'morning_sent_v1';

  /// The moment kept under [key] (when a message goes or went out), or
  /// null when there is none. A value that cannot be read is wiped
  /// (review 6, §1.40): one broken date must never stop every later run
  /// at the same place, and so the messages for good.
  static Future<DateTime?> _readAt(String key) async {
    final prefs = SharedPreferencesAsync();
    final s = await prefs.getString(key);
    if (s == null) return null;
    final at = DateTime.tryParse(s);
    if (at == null) {
      try {
        await prefs.remove(key);
      } catch (e) {
        await logError('keep.notif', e, typeOnly: true);
      }
    }
    return at;
  }

  /// True when today's morning message has already gone out (or was due).
  ///
  /// a25fix4 (background-3): a morning message set ahead for today that
  /// came counts too ([AheadLog]).
  static Future<bool> morningSentToday(DateTime nowLocal) async =>
      await _sentToday(nowLocal, const [_morningAtKey, _morningSentKey]) ||
      await AheadLog.cameToday(nowLocal, aheadMorning);

  /// True when a morning message ever went out (or was due) by [nowUtc].
  /// Only the last two are on record, but one in the past is enough.
  static Future<bool> morningEverSent(DateTime nowUtc) async {
    for (final key in const [_morningAtKey, _morningSentKey]) {
      final at = await _readAt(key);
      if (at != null && !at.isAfter(nowUtc)) return true;
    }
    // a25fix4 (background-3): also one set ahead that came.
    return AheadLog.morningEverCame(nowUtc);
  }

  /// How long after its time a message that Android has not shown yet is
  /// left alone. An inexact alarm can come late while the phone sleeps
  /// (Doze); after this, the message is stale anyway and may be replaced.
  static const waitingGrace = Duration(hours: 3);

  /// True when today's morning message was due at or before [nowLocal]
  /// (within [waitingGrace]) but Android has not shown it yet. Then a new
  /// plan must leave it alone: same id, so rescheduling would replace it
  /// and today's message would be lost.
  static Future<bool> morningWaiting(DateTime nowLocal) =>
      _waiting(nowLocal, _morningAtKey, _morningId);

  /// True when today's morning message is still to come later today and
  /// Android holds it: a message without panels may wait until the timer
  /// can be set ([priceMorningAt]). Then a new plan for tomorrow must leave
  /// it alone (same id).
  static Future<bool> morningLaterToday(DateTime nowLocal) async {
    try {
      final utc = await _readAt(_morningAtKey);
      if (utc == null) return false;
      final at = placeTime(utc);
      if (dayKey(at) != dayKey(nowLocal) || !at.isAfter(nowLocal)) {
        return false;
      }
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == _morningId) &&
          await _alarmHeld(_morningId);
    } catch (_) {
      return false;
    }
  }

  /// As [morningWaiting], for tonight's evening message.
  static Future<bool> eveningWaiting(DateTime nowLocal) =>
      _waiting(nowLocal, _eveningAtKey, _eveningId);

  static Future<bool> _waiting(DateTime nowLocal, String key, int id) async {
    try {
      final utc = await _readAt(key);
      if (utc == null) return false;
      final at = placeTime(utc);
      if (dayKey(at) != dayKey(nowLocal) ||
          at.isAfter(nowLocal) ||
          nowLocal.difference(at) > waitingGrace) {
        return false;
      }
      await init();
      // The plugin keeps a one-off scheduled message in this list until it
      // is shown (Android: ScheduledNotificationReceiver removes it then).
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == id) && await _alarmHeld(id);
    } catch (_) {
      return false;
    }
  }

  /// Whether the phone still has the alarm of message [id], which the
  /// plugin says is waiting; unknown counts as yes. After a forced stop it
  /// is gone and the message never comes, so nothing waits for it.
  static Future<bool> _alarmHeld(int id) async =>
      (await SystemChannel.heldMessages([id]))?.contains(id) ?? true;

  static Future<bool> _sentToday(DateTime nowLocal, List<String> keys) async {
    for (final key in keys) {
      final utc = await _readAt(key);
      if (utc == null) continue;
      final at = placeTime(utc);
      if (dayKey(at) == dayKey(nowLocal) && !at.isAfter(nowLocal)) return true;
    }
    return false;
  }

  /// Evening heads-up at the next [hour]:[minute] local, about tomorrow.
  /// With [day] (a local date) it goes out on that day only, as the morning
  /// message does. Returns whether a message was planned (review 64: not
  /// when [day]'s time has passed, nor in the phone's night abroad).
  /// With [aboutTonight] it is about the night that follows ("Vannacht
  /// goedkoop"), which is in the plan of the day it goes out on.
  static Future<bool> scheduleEvening({
    required String title,
    required String body,
    int hour = 21,
    int minute = 0,
    DateTime? day,
    bool aboutTonight = false,
    DateTime? lockAtUtc,
    bool springAfter = false,
  }) async {
    await init();
    // Review 5, §4.6 (r5-c): with several houses, which one.
    title = await withHouseName(title);
    await _ensureChannels();
    final now = tz.TZDateTime.from(utcNow(), tz.local);
    var at = day == null
        ? placeMoment(tz.local, now.year, now.month, now.day, hour, minute)
        : placeMoment(tz.local, day.year, day.month, day.day, hour, minute);
    if (!at.isAfter(now)) {
      if (day != null) return false;
      at = placeMoment(
          tz.local, now.year, now.month, now.day + 1, hour, minute);
    }
    // P028-1: abroad on the home clock, not in the phone's night.
    if (phoneNightAbroad(at)) {
      await withdrawEvening();
      return false;
    }
    // GROUP-F (persona 51): the last one before the app goes quiet.
    body = await withClosingLine(body, at, lockAtUtc,
        springAfter: springAfter);
    // As for the morning: keep the record of one that already went out.
    final prefs = SharedPreferencesAsync();
    final old = await prefs.getString(_eveningAtKey);
    final oldAt = await _readAt(_eveningAtKey);
    await onRecord(() async {
      if (old != null && oldAt != null && !oldAt.isAfter(utcNow())) {
        await prefs.setString(_eveningSentKey, old);
      }
      await prefs.setString(_eveningAtKey, at.toUtc().toIso8601String());
    });
    final untilMs =
        at.millisecondsSinceEpoch + _untilMidnight(at).inMilliseconds;
    // A tap opens the app on the day it is about: tomorrow, or today for
    // the coming night ([aboutTonight]).
    final payload = MessagePayload(
            kind: MessagePayload.evening,
            day: dayKey(DateTime(
                at.year, at.month, at.day + (aboutTonight ? 0 : 1))),
            // Gone at the town's midnight; iOS: [clearExpired]. Update 2
            // (u2msg, D4): title and text kept, so a cancel of tomorrow's
            // can put tonight's back ([_cancelWaiting]).
            title: title,
            body: body,
            untilMs: untilMs)
        .encode();
    await _noteUntil(_eveningId, at, untilMs, payload: payload);
    await _plugin.zonedSchedule(
      id: _eveningId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'ochtend',
          S.kanaalDag,
          channelDescription: S.kanaalDagUitleg,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(body),
          visibility: lockScreenVisibility,
          // "Vanavond op klaar over 15 uur" is wrong by morning: gone at
          // the town's midnight, whatever the evening time.
          timeoutAfter: _untilMidnight(at).inMilliseconds,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  /// iOS (review 6, §1.5): takes delivered messages out of the
  /// notification centre once their time is over. Android does that by
  /// itself (timeoutAfter); iOS has no such thing, so an iPhone would still
  /// say "zet nu aan" in the evening. Called at every start, return to the
  /// app and background run. A message is over when its payload's
  /// [MessagePayload.untilMs] has passed, or, without one (set by an older
  /// version), when it is a morning message about a day before today.
  ///
  /// iOS takes a message away by its id, and with it one that still waits
  /// under the same id (tomorrow's morning message next to today's
  /// delivered one). Such an id is left alone, unless [replanFollows]: the
  /// caller plans the messages again right after (the pipeline, just
  /// before [planMessages]). Even then a morning message that still comes
  /// today stays (it is not planned again once the next one is for
  /// tomorrow). Returns how many were taken away. Never fails.
  static Future<int> clearExpired({bool replanFollows = false}) async {
    if (!_ios) return _clearExpiredAndroid(replanFollows: replanFollows);
    var n = 0;
    try {
      await init();
      final nowMs = utcNow().millisecondsSinceEpoch;
      final today = dayKey(placeNow());
      final active = await _plugin.getActiveNotifications();
      if (active.isEmpty) return 0;
      final pending = await _plugin.pendingNotificationRequests();
      for (final a in active) {
        final id = a.id;
        final p = MessagePayload.decode(a.payload);
        if (id == null || p == null) continue;
        final until = p.untilMs;
        final over = until != null
            ? until <= nowMs
            : p.kind == MessagePayload.morning && p.day.compareTo(today) < 0;
        if (!over) continue;
        final waits = pending.where((r) => r.id == id).firstOrNull;
        if (waits != null) {
          final w = MessagePayload.decode(waits.payload);
          final comesToday = w == null ||
              (w.kind == MessagePayload.morning && w.day.compareTo(today) <= 0);
          if (!replanFollows || comesToday) continue;
        }
        await _plugin.cancel(id: id);
        n++;
      }
    } catch (e) {
      await logError('notifications.clear', e);
    }
    return n;
  }

  /// Cycle 3, group G (angle 64, the day after a power cut): when each
  /// morning and evening message was planned and when its time is over
  /// ([MessagePayload.untilMs]), 'id' → [[atMs, untilMs], …], the last
  /// few per id. Android tells no payload of a shown message, so
  /// [clearExpired] reads its end here.
  static const _untilKey = 'message_until_v1';

  /// Notes that the message [id] goes out at [at] and is over at
  /// [untilMs]. A planned one that did not go out yet is replaced (one
  /// waits per id). Never fails.
  /// Update 2 (u2msg, D4, D10): also its [payload] (so a shown one can
  /// be put back after a cancel of the one that waits under its id), and
  /// for the messages set ahead too.
  static Future<void> _noteUntil(int id, DateTime at, int untilMs,
      {String? payload}) async {
    try {
      final prefs = SharedPreferencesAsync();
      final all = _untilRecord(await prefs.getString(_untilKey));
      final nowMs = utcNow().millisecondsSinceEpoch;
      final atMs = at.millisecondsSinceEpoch;
      final list = [
        for (final e in all[id] ?? const <_Note>[])
          if (e.at <= nowMs && e.at != atMs) e,
        (at: atMs, until: untilMs, payload: payload),
      ]..sort((a, b) => a.at.compareTo(b.at));
      all[id] = list.length > 3 ? list.sublist(list.length - 3) : list;
      await _writeNotes(all);
    } catch (e) {
      await logError('keep.notif', e, typeOnly: true);
    }
  }

  static Future<void> _writeNotes(Map<int, List<_Note>> all) =>
      SharedPreferencesAsync().setString(
          _untilKey,
          jsonEncode({
            for (final e in all.entries)
              if (e.value.isNotEmpty)
                '${e.key}': [
                  for (final v in e.value)
                    [v.at, v.until, if (v.payload != null) v.payload]
                ]
          }));

  /// Update 2 (u2msg, D4): the notes of [id] whose time has not come: the
  /// message that waited is gone. Never fails.
  static Future<void> _forgetFutureNotes(int id) async {
    try {
      final all = _untilRecord(
          await SharedPreferencesAsync().getString(_untilKey));
      final list = all[id];
      if (list == null) return;
      final nowMs = utcNow().millisecondsSinceEpoch;
      final kept = [
        for (final e in list)
          if (e.at <= nowMs) e
      ];
      if (kept.length == list.length) return;
      all[id] = kept;
      await _writeNotes(all);
    } catch (e) {
      await logError('keep.notif', e, typeOnly: true);
    }
  }

  /// Update 2 (u2msg, D4): after a button changed what [id] shows
  /// ("Genoteerd", "Vandaag niet"): the planned message is no longer the
  /// shown one, so it is never put back ([_shownPayload]). Never fails.
  static Future<void> _forgetShown(int id) async {
    try {
      final all = _untilRecord(
          await SharedPreferencesAsync().getString(_untilKey));
      final list = all[id];
      if (list == null) return;
      final nowMs = utcNow().millisecondsSinceEpoch;
      all[id] = [
        for (final e in list)
          e.at <= nowMs ? (at: e.at, until: e.until, payload: null) : e
      ];
      await _writeNotes(all);
    } catch (e) {
      await logError('keep.notif', e, typeOnly: true);
    }
  }

  static Map<int, List<_Note>> _untilRecord(String? raw) {
    final out = <int, List<_Note>>{};
    if (raw == null) return out;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      for (final e in j.entries) {
        final id = int.tryParse(e.key);
        if (id == null || e.value is! List) continue;
        out[id] = [
          for (final v in e.value as List)
            if (v is List &&
                (v.length == 2 || v.length == 3) &&
                v[0] is int &&
                v[1] is int)
              (
                at: v[0] as int,
                until: v[1] as int,
                payload: v.length == 3 && v[2] is String ? v[2] as String : null
              )
        ];
      }
    } catch (_) {
      // Unreadable: as if nothing was noted (nothing is taken away).
    }
    return out;
  }

  /// Android ([clearExpired]): a morning or evening message is normally
  /// taken away by its own timeoutAfter, counted from when it is shown.
  /// A phone that was off at its time shows it at the restart (the
  /// plugin's boot receiver posts a missed message at once), and then
  /// "Zon 10:00–17:00" stays for hours after the sun, or a morning
  /// message about yesterday says "vandaag" on the next day. The shown
  /// one is the last planned whose time has come ([_noteUntil]); once
  /// that one is over, it goes, with the same care for one that waits
  /// under the same id as on iOS.
  static Future<int> _clearExpiredAndroid({bool replanFollows = false}) async {
    var n = 0;
    try {
      final record = _untilRecord(
          await SharedPreferencesAsync().getString(_untilKey));
      final nowMs = utcNow().millisecondsSinceEpoch;
      // Nothing planned whose time is over: nothing to look at.
      if (!record.values.any((l) => l.any((e) => e.until <= nowMs))) return 0;
      await init();
      final active = await _plugin.getActiveNotifications();
      if (active.isEmpty) return 0;
      final today = dayKey(placeNow());
      List<PendingNotificationRequest>? pending;
      // Update 2 (u2msg, D10): the messages set ahead too: delivered late
      // (a phone that was off) they said "vandaag" for hours.
      // Fixer 23: "Zet nu aan" and "Nu goedkoop" too.
      for (final id in {
        _morningId,
        _eveningId,
        ...aheadIds,
        _startNudgeId,
        _cheapNowId,
        // F10: every reminder, one per appliance.
        ...reminderIds,
        _priceAlertId,
        // M1 (verbeteringen ronde 3): the Sunday and the month message.
        _weekId,
        _monthId,
        // M2: every other id with an end on record, such as the planned
        // "klaar rond" line of a run ([showRunOngoing]).
        ...record.keys,
      }) {
        if (!active.any((a) => a.id == id)) continue;
        final due = [
          for (final e in record[id] ?? const <_Note>[])
            if (e.at <= nowMs) e
        ];
        if (due.isEmpty || due.last.until > nowMs) continue;
        pending ??= await _plugin.pendingNotificationRequests();
        final waits = pending.where((r) => r.id == id).firstOrNull;
        if (waits != null) {
          final w = MessagePayload.decode(waits.payload);
          final comesToday = w == null ||
              (w.kind == MessagePayload.morning && w.day.compareTo(today) <= 0);
          if (!replanFollows || comesToday) continue;
        }
        await _plugin.cancel(id: id);
        n++;
      }
    } catch (e) {
      await logError('notifications.clear', e);
    }
    return n;
  }

  /// A test message, now (review 6, §5.1): shows what a morning message
  /// looks like and whether this phone lets it through. On the morning
  /// message's channel, with an id of its own (never replaces a real one).
  /// Goes away by itself after ten minutes (Android), or at the next
  /// [clearExpired] (iOS).
  static const _testId = 5;
  static const _testFor = Duration(minutes: 10);

  /// Review-087: the test message goes with the others (another house, a
  /// new place): its buttons act on the house in use.
  static Future<void> cancelTest() async {
    await init();
    await _plugin.cancel(id: _testId);
  }

  /// Sends the test message for [s]: today's own morning message when
  /// the last forecast for this place has a plan in the sun with something
  /// left to do, else a sample ([buildTestMessage]). Reads no network.
  static Future<void> sendTest(Settings s) async {
    DayPlan? plan;
    try {
      final cache = await ForecastCache.load();
      if ((s.hasPanels || s.offGrid != null) &&
          cache != null &&
          cache.isUsable &&
          cache.lat == s.lat &&
          cache.lon == s.lon) {
        final now = placeNow();
        // Ronde 6, groep AC: the advice as Today keeps it.
        await PlanAnchorStore.load();
        await loadKnownHourPrices(s);
        final today = DateTime(now.year, now.month, now.day);
        final d = planDay(s, groupByLocalDay(cache.steps), today);
        if (d.hasForecast) {
          // Ronde 6, groep AE (AE4): as the real morning message about
          // today, without the runs left alone or already started today:
          // else the test said "zet de timer" for a run that is done.
          final sun = await SunLog.load();
          plan = d.plan.withoutAppliances({
            ...(await DaySkips.load(today)).keys,
            for (final a in s.toAppliances())
              if (sun.isLogged(today, a.id)) a.id,
          });
        }
      }
    } catch (_) {
      // No plan: the sample.
    }
    // update 4 (a50 #9): the timer words and the title of the real
    // message for these settings.
    final msg = buildTestMessage(plan, utcNow(),
        unknownIds: s.timerUnknownIds,
        unknownAll: timerUnknown(s),
        noPanels: !s.hasPanels && s.offGrid == null);
    // Ronde 6, groep AE (AE5): with several houses the house, as the
    // real messages carry it ([withHouseName]).
    await showTest(title: await withHouseName(msg.title), body: msg.body);
  }

  static Future<void> showTest(
      {required String title, required String body}) async {
    await init();
    await _ensureChannels();
    final now = utcNow();
    await _plugin.show(
      id: _testId,
      title: title,
      body: body,
      payload: MessagePayload(
              kind: MessagePayload.test,
              day: dayKey(placeNow()),
              untilMs: now.add(_testFor).millisecondsSinceEpoch)
          .encode(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'ochtend',
          S.kanaalDag,
          channelDescription: S.kanaalDagUitleg,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(body),
          timeoutAfter: _testFor.inMilliseconds,
          // As the real morning message, so the test shows how it looks
          // on the lock screen.
          visibility: lockScreenVisibility,
        ),
        // Also while the app is in front: the user just pressed the button.
        iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true),
      ),
    );
  }

  /// Takes away the messages set ahead (see [scheduleAheadMessages]).
  static Future<void> cancelAhead() async {
    await init();
    for (final id in aheadIds) {
      await _plugin.cancel(id: id);
    }
    // a25fix4 (background-1): what never comes leaves no record.
    await AheadLog.dropFuture();
  }

  /// Update 1 (u1msg, C3): as [cancelAhead], only the ones still waiting:
  /// a message set ahead that the phone shows today stays.
  static Future<void> withdrawAhead() async {
    await _cancelWaiting(aheadIds);
    // a25fix4 (background-1): what never comes leaves no record.
    await AheadLog.dropFuture();
  }

  /// Update 2 (u2msg, D4): the ids among [aheadIds] the phone shows now
  /// (a message set ahead whose day has come): no new one goes there, or
  /// the next withdraw would take the shown one with it. Unknown: none.
  static Future<Set<int>> _shownAheadIds() async {
    try {
      await init();
      return {
        for (final a in await _plugin.getActiveNotifications())
          if (a.id != null && aheadIds.contains(a.id)) a.id!
      };
    } catch (_) {
      return const {};
    }
  }

  /// False when nothing was planned (the phone's night abroad).
  static Future<bool> _scheduleAhead(int id, String title, String body,
      tz.TZDateTime at, MessagePayload payload) async {
    // P028-1: abroad on the home clock, not in the phone's night.
    // Fixer 23: false then, so the caller neither takes the id nor
    // records it as came ([AheadLog]).
    if (phoneNightAbroad(at)) return false;
    await init();
    // Review 5, §4.6 (r5-c): with several houses, which one.
    title = await withHouseName(title);
    // The payload too, as scheduleMorning does: after a tap or a reshow
    // the title still says which house.
    payload = payload.withTitle(title);
    // Update 2 (u2msg, D10): its end on record, as the regular ones, so a
    // late delivery goes when it is over ([clearExpired]).
    if (payload.untilMs != null) {
      await _noteUntil(id, at, payload.untilMs!, payload: payload.encode());
    }
    final category = payload.runs.isEmpty
        ? null
        : darwinCategoryId(payload.runs, payload.timers?.toSet() ?? const {},
            skip: payload.skip);
    await _useCategory(category);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        // R11B (review 11, #3): Android too, as the regular morning one.
        android: _morningDetails(
            body,
            payload.untilMs == null
                ? null
                : payload.untilMs! - at.millisecondsSinceEpoch,
            payload.runs,
            timers: payload.timers?.toSet() ?? const {}, skip: payload.skip),
        iOS: DarwinNotificationDetails(categoryIdentifier: category),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  static Future<void> cancelEvening() async {
    await init();
    await _plugin.cancel(id: _eveningId);
    await _forgetEveningAt();
  }

  static Future<void> _forgetEveningAt() async {
    // One that already went out stays on record (see [cancelMorning]).
    final prefs = SharedPreferencesAsync();
    final at = await _readAt(_eveningAtKey);
    if (at != null && at.isAfter(utcNow())) {
      await onRecord(() => prefs.remove(_eveningAtKey));
    }
  }

  static const _eveningAtKey = 'evening_at_v1';
  static const _eveningSentKey = 'evening_sent_v1';

  /// True when tonight's evening message has already gone out (or was
  /// due): a later evening time that day must not send a second one.
  ///
  /// a25fix4 (background-3): an evening message set ahead for tonight
  /// that came counts too ([AheadLog]).
  static Future<bool> eveningSentToday(DateTime nowLocal) async =>
      await _sentToday(nowLocal, const [_eveningAtKey, _eveningSentKey]) ||
      await AheadLog.cameToday(nowLocal, aheadEvening);

  /// Group BL: whether an evening message goes, or went, out on [day] (a
  /// local date).
  static Future<bool> eveningOn(DateTime day) async {
    for (final key in const [_eveningAtKey, _eveningSentKey]) {
      final at = await _readAt(key);
      if (at != null && dayKey(placeTime(at)) == dayKey(day)) return true;
    }
    return false;
  }

  static const _weeklyForKey = 'weekly_for_v1';

  /// The day ('yyyy-mm-dd') a weekly message was scheduled for, if any.
  static Future<String?> weeklyScheduledFor() =>
      SharedPreferencesAsync().getString(_weeklyForKey);

  /// 'yyyy-mm-dd' of a wall date ([isoDay]).
  static String dayKey(DateTime d) => isoDay(d);

  /// The winter "beste wasdag" message at [atLocal] (Sunday 19:00). Never
  /// rolled over to a later day: if that moment has passed, nothing. It
  /// disappears at [expiresUtc] (the end of the day it names).
  /// M10 (verbeteringen ronde 3): true when it was planned.
  static Future<bool> scheduleWeekly({
    required String title,
    required String body,
    required DateTime atLocal,
    DateTime? expiresUtc,
  }) async {
    await init();
    // Review 5, §4.6 (r5-c): with several houses, which one.
    title = await withHouseName(title);
    await _ensureChannels();
    final at = placeMoment(tz.local, atLocal.year, atLocal.month,
        atLocal.day, atLocal.hour, atLocal.minute);
    // P028-1: abroad on the home clock, not in the phone's night.
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local)) ||
        phoneNightAbroad(at)) {
      return false;
    }
    await onRecord(() =>
        SharedPreferencesAsync().setString(_weeklyForKey, dayKey(atLocal)));
    // Fixer 25 (r63): iOS has no timeoutAfter; with its end in a
    // payload [clearExpired] takes it away there too. Kind [test]: a tap
    // only opens the app, as it did without a payload.
    final timeout = _timeoutMs(at, expiresUtc);
    // M1 (verbeteringen ronde 3): its end on record too, so a late
    // delivery on Android (a phone that was off on Sunday evening: the
    // plugin's boot receiver posts it at once, with its full timeout)
    // goes when the day it names is over ([clearExpired]).
    if (timeout != null) {
      await _noteUntil(_weekId, at, at.millisecondsSinceEpoch + timeout);
    }
    await _plugin.zonedSchedule(
      id: _weekId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: MessagePayload(
              kind: MessagePayload.test,
              day: dayKey(at),
              untilMs: timeout == null
                  ? null
                  : at.millisecondsSinceEpoch + timeout)
          .encode(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'week',
          _weekChannelName,
          channelDescription: _weekChannelDescription,
          importance: Importance.low,
          priority: Priority.low,
          styleInformation: BigTextStyleInformation(body),
          visibility: lockScreenVisibility,
          timeoutAfter: timeout,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  /// Takes a delivered weekly message out of the shade (e.g. after a place
  /// change) but keeps the record that one went out today.
  static Future<void> dismissWeekly() async {
    await init();
    await _plugin.cancel(id: _weekId);
  }

  static Future<void> cancelWeekly() async {
    await init();
    await _plugin.cancel(id: _weekId);
    await SharedPreferencesAsync().remove(_weeklyForKey);
  }

  /// As [withdrawMorning], for the Sunday message: only a waiting one,
  /// and then its record too.
  static Future<void> withdrawWeekly() async {
    if (!await _waits(_weekId)) return;
    await _cancelWaiting([_weekId]);
    await SharedPreferencesAsync().remove(_weeklyForKey);
  }

  /// As [withdrawWeekly], for the month message; true when one waited.
  static Future<bool> withdrawMonth() async {
    if (!await _waits(_monthId)) return false;
    await _cancelWaiting([_monthId]);
    return true;
  }

  /// As [withdrawWeekly], for the low-price message.
  static Future<void> withdrawPriceAlert() async {
    if (!await _waits(_priceAlertId)) return;
    await _cancelWaiting([_priceAlertId]);
    await forgetFutureRecord(priceAlertKey);
  }

  /// Whether a message waits under [id]; unknown counts as yes.
  static Future<bool> _waits(int id) async {
    await init();
    try {
      return (await _plugin.pendingNotificationRequests())
          .any((p) => p.id == id);
    } catch (_) {
      return true;
    }
  }

  /// Review 6, §3.6 (R4-A): one message at [atUtc], the moment from
  /// which the timer of [run] reaches its start ("Stel hem in vanaf
  /// 13:00" made the user remember it). Only after a tap on "Herinner me
  /// om 13:00": never by itself. With the button "Timer gezet", which
  /// logs as the morning message's. Inexact, as every message here; gone
  /// at [expiresUtc] (the run's start). F10 (verbeteringen ronde 2): one
  /// per appliance, each under its own id: a new one for [run] replaces
  /// that appliance's earlier one, not another appliance's. True when it
  /// was set.
  static Future<bool> scheduleTimerReminder({
    required String title,
    required String body,
    required DateTime atUtc,
    required String run,
    DateTime? expiresUtc,
    // update 4 (a50 #48): false for a run without a timer ("zet hem om
    // 15:00 aan"): its button is "Aangezet", not "timer gezet".
    bool timer = true,
  }) async {
    await init();
    // Update 1 (u1msg, C26): set from the app's own isolate, where no
    // pipeline may have set the roof's zone yet (tz.local then stays at
    // the default, Amsterdam): the day in the payload and its midnight
    // must be the roof's, or the button logs nothing ("another day").
    await _followPlaceZone();
    title = await withHouseName(title);
    await _ensureChannels();
    final at = tz.TZDateTime.from(atUtc, tz.local);
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local))) return false;
    // M8 (verbeteringen ronde 3): a run without a timer is reminded at
    // its start itself ("Zet hem nu aan"), so [expiresUtc] (the start) is
    // no end at all: the message then had no timeout on Android and stayed
    // until midnight. It stays as long as the start message does.
    final timeout = _timeoutMs(at, expiresUtc) ??
        (expiresUtc == null ? null : reminderMinStay.inMilliseconds);
    // F10: this appliance's id, or a free one.
    final prefs = SharedPreferencesAsync();
    final list = [..._reminderLines(await prefs.getString(reminderKey))];
    final own = list.where((e) => e.run == run).firstOrNull;
    final nowUtc = utcNow();
    final id = own?.id ??
        reminderIds.where((i) => !list.any((e) => e.id == i)).firstOrNull ??
        // All taken (more appliances than [_reminderMax]): the one whose
        // moment is over longest, else the first one asked for.
        (list.where((e) => !e.atUtc.isAfter(nowUtc)).toList()
                  ..sort((a, b) => a.atUtc.compareTo(b.atUtc)))
                .firstOrNull
                ?.id ??
        list.first.id;
    list.removeWhere((e) => e.run == run || e.id == id);
    final payload = MessagePayload(
      id: id,
      kind: MessagePayload.reminder,
      day: dayKey(at),
      runs: [run],
      timers: [if (timer) run],
      title: title,
      body: body,
      untilMs: at.millisecondsSinceEpoch +
          (timeout ?? _untilMidnight(at).inMilliseconds),
    );
    // Its end on record, as "Zet nu aan": a late delivery on Android goes
    // when it is over ([clearExpired]).
    await _noteUntil(id, at, payload.untilMs!);
    final category = darwinCategoryId(payload.runs, {if (timer) run});
    await _useCategory(category);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: _morningDetails(body, timeout, payload.runs,
            timers: {if (timer) run}),
        iOS: DarwinNotificationDetails(categoryIdentifier: category),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    await _writeReminders([...list, (run: run, atUtc: atUtc.toUtc(), id: id)]);
    reminderChanged.value++;
    return true;
  }

  /// The reminders asked for that still wait, one per appliance: its
  /// appliance, moment and notification id (F10).
  static Future<List<({String run, DateTime atUtc, int id})>>
      timerReminders() async {
    try {
      final now = utcNow();
      return [
        for (final e in _reminderLines(
            await SharedPreferencesAsync().getString(reminderKey)))
          if (e.atUtc.isAfter(now)) e
      ];
    } catch (_) {
      return const [];
    }
  }

  /// The reminder asked for that still waits: for appliance [run], or
  /// (null) the first one; null when none (or its moment has passed).
  static Future<({String run, DateTime atUtc})?> timerReminder(
      {String? run}) async {
    for (final e in await timerReminders()) {
      if (run == null || e.run == run) return (run: e.run, atUtc: e.atUtc);
    }
    return null;
  }

  /// Takes a reminder away, waiting or shown: the run was done or left
  /// alone, or the user changed their mind. With [forRun]: only that
  /// appliance's (F10: the others stay); without: all of them. Nothing
  /// asked for: nothing happens (the plugin is not touched).
  static Future<void> cancelTimerReminder({String? forRun}) async {
    final prefs = SharedPreferencesAsync();
    final list = _reminderLines(await prefs.getString(reminderKey));
    final gone = [
      for (final e in list)
        if (forRun == null || e.run == forRun) e
    ];
    if (gone.isEmpty) return;
    await _writeReminders([
      for (final e in list)
        if (!gone.contains(e)) e
    ]);
    reminderChanged.value++;
    await init();
    for (final e in gone) {
      await _plugin.cancel(id: e.id);
    }
  }

  /// M4 (verbeteringen ronde 3): takes away the reminders of appliances
  /// that are no longer among [appliances] (removed in Settings, another
  /// house's): else "Wasdroger: zet de timer" still came, with a button
  /// that logs nothing. Nothing asked for, or all still known: the plugin
  /// is not touched. Never fails.
  static Future<void> dropRemindersExcept(Iterable<String> appliances) async {
    try {
      final keep = appliances.toSet();
      final runs = {
        for (final e in _reminderLines(
            await SharedPreferencesAsync().getString(reminderKey)))
          if (!keep.contains(e.run)) e.run
      };
      for (final run in runs) {
        await cancelTimerReminder(forRun: run);
      }
    } catch (e) {
      await logError('notif.cancel', e, typeOnly: true);
    }
  }

  /// "Nu goedkoop" (Settings, off by default): one message at [atUtc],
  /// when the cheap moment for a planned appliance begins. Inexact, as
  /// every message here (no exact alarm): Android may deliver it a little
  /// later; it goes away at [expiresUtc] (the end of the cheap stretch).
  /// On the morning message's channel: it is the same kind of advice.
  static const _cheapNowId = cheapNowId;

  /// M10 (verbeteringen ronde 3): true when it was planned (see
  /// [scheduleStartNudge]).
  static Future<bool> scheduleCheapNow({
    required String title,
    required String body,
    required DateTime atUtc,
    DateTime? expiresUtc,
  }) async {
    await init();
    // Review 5, §4.6 (r5-c): with several houses, which one.
    title = await withHouseName(title);
    await _ensureChannels();
    final at = tz.TZDateTime.from(atUtc, tz.local);
    // P028-1: abroad on the home clock, not in the phone's night.
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local)) ||
        phoneNightAbroad(at)) {
      return false;
    }
    // Without an end of its own: over at the end of the day, as the others.
    final timeout =
        _timeoutMs(at, expiresUtc) ?? _untilMidnight(at).inMilliseconds;
    final payload = MessagePayload(
      kind: MessagePayload.morning,
      day: dayKey(at),
      runs: const [],
      title: title,
      body: body,
      untilMs: at.millisecondsSinceEpoch + timeout,
    );
    // Fixer 23: as the start message ([clearExpired]).
    await _noteUntil(_cheapNowId, at, payload.untilMs!);
    await _plugin.zonedSchedule(
      id: _cheapNowId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'ochtend',
          S.kanaalDag,
          channelDescription: S.kanaalDagUitleg,
          styleInformation: BigTextStyleInformation(body),
          visibility: lockScreenVisibility,
          timeoutAfter: timeout,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  static Future<void> cancelCheapNow() async {
    await init();
    await _plugin.cancel(id: _cheapNowId);
    // As [cancelStartNudge]: a waiting one never comes.
    await forgetFutureRecord(cheapNowAtKey);
    // Today's, when it was set ahead (ahead.dart).
    final now = utcNow();
    final today = isoDay(placeTime(now));
    final ahead = (await AheadLog.load()).any((e) =>
        e.kind == aheadCheapNow && e.day == today && e.atUtc.isAfter(now));
    if (!ahead) return;
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (aheadIds.contains(p.id) &&
          MessagePayload.decode(p.payload)?.day == today) {
        await _plugin.cancel(id: p.id);
      }
    }
    await AheadLog.drop(today);
  }

  /// "Nu goedkoop" that still waits and is about [appliance] alone goes:
  /// that run is done. One that names more stays right for the others.
  static Future<void> cancelCheapNowFor(String appliance) async {
    await init();
    final about = S.nuGoedkoopTekst(appliance, '\n').split('\n').first;
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id == _cheapNowId && (p.body ?? '').startsWith(about)) {
        await cancelCheapNow();
      }
    }
  }

  // FLAGS agent (16 November 2026): two messages behind their own switches
  // (config.dart, both on in 1.0; P046-7, honderd perspectieven): the
  // low-price message (backlog M8) and the month on the own sun (M3). Ids
  // of their own; with both switches off nothing here touches the plugin.

  /// "Melding bij een lage prijs" ([priceAlertEnabled]).
  static const _priceAlertId = priceAlertId;

  /// The month on the own sun on the 1st ([monthMessageEnabled]).
  static const _monthId = 9;

  /// The low-price message at [atUtc], on the morning message's channel
  /// (the same kind of advice as "Nu goedkoop"), gone at [expiresUtc]
  /// (the end of the low stretch). Inexact, as every message here.
  /// M10 (verbeteringen ronde 3): true when it was planned (see
  /// [scheduleStartNudge]).
  static Future<bool> schedulePriceAlert({
    required String title,
    required String body,
    required DateTime atUtc,
    DateTime? expiresUtc,
  }) async {
    await init();
    title = await withHouseName(title);
    await _ensureChannels();
    final at = tz.TZDateTime.from(atUtc, tz.local);
    // P028-1: abroad on the home clock, not in the phone's night.
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local)) ||
        phoneNightAbroad(at)) {
      return false;
    }
    // Without an end of its own: over at the end of the day, as the others.
    final timeout =
        _timeoutMs(at, expiresUtc) ?? _untilMidnight(at).inMilliseconds;
    final payload = MessagePayload(
      kind: MessagePayload.morning,
      day: dayKey(at),
      runs: const [],
      title: title,
      body: body,
      untilMs: at.millisecondsSinceEpoch + timeout,
    );
    await _noteUntil(_priceAlertId, at, payload.untilMs!);
    await _plugin.zonedSchedule(
      id: _priceAlertId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: payload.encode(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'ochtend',
          S.kanaalDag,
          channelDescription: S.kanaalDagUitleg,
          styleInformation: BigTextStyleInformation(body),
          visibility: lockScreenVisibility,
          timeoutAfter: timeout,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  static Future<void> cancelPriceAlert() async {
    await init();
    await _plugin.cancel(id: _priceAlertId);
    await forgetFutureRecord(priceAlertKey);
  }

  // BACKLOG-DEVICES (M7, kRunOngoing): "Wasmachine klaar rond 15:00" while
  // a run that was started (or whose timer was set) is under way.

  /// Android: the quiet channel of these notifications.
  static const _ongoingChannel = 'lopend';

  /// iOS: the Live Activity's channel (ios.md plan; no native side in
  /// 1.0, so the call fails quietly there).
  static const _liveActivity = MethodChannel('app.sunmoment/live_activity');

  /// iOS without a Live Activity ([kIosRunOngoingFallback]): the "klaar
  /// rond" line as a quiet notification (no sound, no banner).
  static const iosRunOngoingDetails = DarwinNotificationDetails(
    presentSound: false,
    presentBanner: false,
    presentList: true,
    interruptionLevel: InterruptionLevel.passive,
  );

  /// The ongoing notification of [applianceId] until [readyUtc], seen at
  /// [nowUtc]: Android shows it quietly (no sound, not dismissed by
  /// "Alles wissen") and takes it away by itself a minute after
  /// [readyUtc]. Nothing for a ready time that passed or is more than a
  /// day away ([ongoingTimeout]). Never throws.
  ///
  /// N6 (kStartCountdown): with a [startUtc] at least
  /// [startCountdownMin] ahead, Android first counts down to the start
  /// ([runStartingText]); see [startCountdownTimeout].
  static Future<void> showRunOngoing(String applianceId, DateTime readyUtc,
      {DateTime? nowUtc, DateTime? startUtc}) async {
    final now = nowUtc ?? utcNow();
    final timeout = ongoingTimeout(readyUtc, now);
    if (timeout == null) return;
    // Tester kHouses, round 2 (30 Nov 2026): with more than one house,
    // which house's machine ("Wasmachine klaar rond 14:30 · Thuis").
    final text = await withHouseName(runOngoingText(applianceId, readyUtc));
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // LAUNCH-FLAGS: 1.0 has no native side on iOS: that is expected,
        // not an error for the error log (it would be in every feedback).
        try {
          await _liveActivity.invokeMethod<void>('start', {
            'id': applianceId,
            'text': text,
            'readyMs': readyUtc.millisecondsSinceEpoch,
          });
        } on MissingPluginException {
          // Nothing on iOS yet. Review r3 (kIosRunOngoingFallback): a
          // quiet ordinary notification instead, on the same id as on
          // Android, taken away by [cancelRunOngoing].
          if (iosRunOngoingFallbackEnabled) {
            await init();
            await _plugin.show(
              id: ongoingIdOf(applianceId),
              title: text,
              // M3 (verbeteringen ronde 3): iOS lets no message go away by
              // itself; with its end in the payload [clearExpired] takes
              // it away once the run is ready (before, "klaar rond 14:30"
              // stayed in the notification centre for good). Kind [test]:
              // a tap only opens the app.
              payload: MessagePayload(
                      kind: MessagePayload.test,
                      day: dayKey(placeTime(readyUtc)),
                      untilMs: readyUtc.millisecondsSinceEpoch +
                          const Duration(minutes: 1).inMilliseconds)
                  .encode(),
              notificationDetails:
                  const NotificationDetails(iOS: iosRunOngoingDetails),
            );
          }
        }
        return;
      }
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return;
      await android.createNotificationChannel(AndroidNotificationChannel(
        _ongoingChannel,
        S.kanaalLopend,
        description: S.kanaalLopendUitleg,
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ));
      final id = ongoingIdOf(applianceId);
      // N6 startcount1 (kStartCountdown): a timer set for later first
      // counts down to the start; at the start the same id becomes the
      // "klaar rond" line below, planned once (no work in the background).
      final toStart = startCountdownEnabled && startUtc != null
          ? startCountdownTimeout(startUtc, readyUtc, now)
          : null;
      // P046-6 (open findings, 30 Nov 2026): a timer set for much later
      // (in the evening for tomorrow) does not sit in the status bar all
      // night: the "klaar rond" line is planned for the start, as the
      // countdown's line below is. Not counted down before that.
      if (toStart == null &&
          startUtc != null &&
          startUtc.difference(now) > startCountdownMax &&
          ongoingTimeout(readyUtc, startUtc) != null) {
        await _noteOngoing(id, startUtc, readyUtc);
        await _plugin.zonedSchedule(
          id: id,
          title: text,
          scheduledDate: tz.TZDateTime.from(startUtc, tz.local),
          notificationDetails: _ongoingDetails(
              countTo: readyUtc,
              timeout: ongoingTimeout(readyUtc, startUtc)!),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        return;
      }
      if (toStart != null) {
        // Fixer 96 (review 253): the start line stays until the run is
        // ready, not just until the start. The "klaar rond" line below is
        // an inexact alarm and can come minutes late (Doze); the same id
        // replaces this one when it comes, so the status bar is never
        // empty while the machine runs. Its text names the ready time.
        await _noteOngoing(id, now, readyUtc);
        await _plugin.show(
          id: id,
          title: await withHouseName(
              runStartingText(applianceId, startUtc!, readyUtc)),
          notificationDetails: _ongoingDetails(
              countTo: startUtc, timeout: timeout),
        );
        await _noteOngoing(id, startUtc, readyUtc);
        await _plugin.zonedSchedule(
          id: id,
          title: text,
          scheduledDate: tz.TZDateTime.from(startUtc, tz.local),
          notificationDetails: _ongoingDetails(
              countTo: readyUtc,
              timeout: ongoingTimeout(readyUtc, startUtc)!),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        return;
      }
      // M2: shown now, on record too: an older planned line of this
      // appliance must not read as what shows ([clearExpired]).
      await _noteOngoing(id, now, readyUtc);
      await _plugin.show(
        id: id,
        title: text,
        notificationDetails:
            _ongoingDetails(countTo: readyUtc, timeout: timeout),
      );
    } catch (e) {
      // No plugin, no permission, no Live Activity: the run is logged
      // all the same; this line is a courtesy.
      await logError('notify.ongoing', e, typeOnly: true)
          .catchError((Object _) {});
    }
  }

  /// M2 (verbeteringen ronde 3): the "klaar rond" line shown or planned
  /// at [startUtc] under [id] is over a minute after [readyUtc]. An inexact
  /// alarm can come late, and a phone that was off posts it at the restart
  /// with its full timeout: an ongoing line (not to be swiped away) about
  /// a run that is long ready. With its end on record [clearExpired] takes
  /// it away (the pipeline runs after a restart, ClockChangeReceiver.kt).
  static Future<void> _noteOngoing(
          int id, DateTime startUtc, DateTime readyUtc) =>
      _noteUntil(
          id,
          startUtc,
          readyUtc.millisecondsSinceEpoch +
              const Duration(minutes: 1).inMilliseconds);

  /// M7: the quiet ongoing line on Android, counting down to [countTo]
  /// (Notification.Builder.setUsesChronometer and setChronometerCountDown,
  /// https://developer.android.com/reference/android/app/Notification.Builder#setChronometerCountDown(boolean)),
  /// gone by itself after [timeout].
  static NotificationDetails _ongoingDetails(
          {required DateTime countTo, required Duration timeout}) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _ongoingChannel,
          S.kanaalLopend,
          channelDescription: S.kanaalLopendUitleg,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          silent: true,
          when: countTo.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          timeoutAfter: timeout.inMilliseconds,
          category: AndroidNotificationCategory.status,
        ),
      );

  /// Takes the ongoing notification of [applianceId] away ("Ongedaan
  /// maken"), and N6's planned "klaar rond" line with it (the plugin's
  /// cancel takes a pending one too). Never throws.
  static Future<void> cancelRunOngoing(String applianceId) async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        if (iosRunOngoingFallbackEnabled) {
          await init();
          await _plugin.cancel(id: ongoingIdOf(applianceId));
        }
        await _liveActivity.invokeMethod<void>('end', {'id': applianceId});
        return;
      }
      await init();
      await _plugin.cancel(id: ongoingIdOf(applianceId));
    } catch (_) {
      // Nothing to take away.
    }
  }

  /// The month message at [atLocal] (the 1st, 19:00) on the quiet
  /// overviews channel, as the Sunday message; gone at [expiresUtc].
  /// M10 (verbeteringen ronde 3): true when it was planned.
  static Future<bool> scheduleMonth({
    required String title,
    required String body,
    required DateTime atLocal,
    DateTime? expiresUtc,
  }) async {
    await init();
    title = await withHouseName(title);
    await _ensureChannels();
    final at = placeMoment(tz.local, atLocal.year, atLocal.month,
        atLocal.day, atLocal.hour, atLocal.minute);
    // P028-1: abroad on the home clock, not in the phone's night.
    if (!at.isAfter(tz.TZDateTime.from(utcNow(), tz.local)) ||
        phoneNightAbroad(at)) {
      return false;
    }
    // Fixer 25 (r63): iOS has no timeoutAfter; with its end in a
    // payload [clearExpired] takes it away there too. Kind [test]: a tap
    // only opens the app, as it did without a payload.
    final timeout = _timeoutMs(at, expiresUtc);
    // M1 (verbeteringen ronde 3): as the Sunday message, its end on
    // record for a late delivery on Android ([clearExpired]).
    if (timeout != null) {
      await _noteUntil(_monthId, at, at.millisecondsSinceEpoch + timeout);
    }
    await _plugin.zonedSchedule(
      id: _monthId,
      title: title,
      body: body,
      scheduledDate: at,
      payload: MessagePayload(
              kind: MessagePayload.test,
              day: dayKey(at),
              untilMs: timeout == null
                  ? null
                  : at.millisecondsSinceEpoch + timeout)
          .encode(),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'week',
          _weekChannelName,
          channelDescription: _weekChannelDescription,
          importance: Importance.low,
          priority: Priority.low,
          styleInformation: BigTextStyleInformation(body),
          visibility: lockScreenVisibility,
          timeoutAfter: timeout,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  static Future<void> cancelMonth() async {
    await init();
    await _plugin.cancel(id: _monthId);
  }

  /// Takes both away (no messages any more: the trial ended, quiet, a
  /// phone abroad, another place, starting over). Only for a switch that
  /// is on: with both off the plugin is not touched.
  static Future<void> cancelFlagMessages() async {
    if (priceAlertEnabled) await cancelPriceAlert();
    if (monthMessageEnabled) await cancelMonth();
  }
}

/// A morning message set days ahead on iOS (scheduler.dart,
/// [aheadMessages]): [runs] get buttons, as in the regular one.
class AheadMessage {
  final DateTime day;
  final String title;
  final String body;
  final List<MorningAction> runs;

  /// When the message is over (the end of the plan it is about), as the
  /// regular morning message's; null: at the town's midnight.
  final DateTime? expiresUtc;

  /// Update 1 (u1msg, C9): the moment of a start message set ahead ("Op
  /// het moment zelf"); null: at the morning time.
  final DateTime? atUtc;

  /// Update 2 (u2msg, D10): an evening message about [day], set ahead for
  /// "De avond ervoor" ([atUtc]: the evening before, at the evening time).
  final bool evening;

  /// a25fix4 (background-2): the steady-sun streak this day's message
  /// starts ('yyyy-mm-dd|from|to', [NudgeLog.steadyStreak]); kept once
  /// the message came ([AheadLog.countCame]).
  final String? steady;

  /// "Nu goedkoop" on fixed cheap hours ([atUtc]: the cheap moment).
  final bool cheapNow;
  const AheadMessage(
      {required this.day,
      required this.title,
      required this.body,
      this.runs = const [],
      this.expiresUtc,
      this.atUtc,
      this.evening = false,
      this.steady,
      this.cheapNow = false});

  AheadMessage withBody(String b) => AheadMessage(
      day: day,
      title: title,
      body: b,
      runs: runs,
      expiresUtc: expiresUtc,
      atUtc: atUtc,
      evening: evening,
      steady: steady,
      cheapNow: cheapNow);
}

/// The morning messages for the days after the next one. iOS gives an
/// app no exact background moment (internal notes, 2c); on Android a strict
/// maker's battery saver can break the chain of background tasks (R11B,
/// review 11, #3; a forced stop also wipes these, see background/ahead.dart). So the app sets them when it
/// runs, and sets them anew at every run. Their ids are
/// [aheadFirstId] … [aheadFirstId] + [aheadMaxDays] − 1.
const aheadFirstId = 10;

/// Days set ahead at most. With the morning, evening and weekly message
/// far below the 64 waiting messages iOS keeps.
const aheadMaxDays = 7;

/// Update 2 (u2msg, D4): the ids the messages set ahead may use: two more
/// than [aheadMaxDays], so a new one never goes on the id of one the phone
/// shows ([scheduleAheadMessages]). Before, the ids were given out from
/// [aheadFirstId] at every run, and the next run's withdraw took the shown
/// message (Tuesday's, with its buttons) with the waiting one.
final aheadIds = [for (var i = 0; i < aheadMaxDays + 2; i++) aheadFirstId + i];

/// Update 2 (u2msg, D4): one planned message under an id ([Notifications]
/// keeps a few): when it goes out and ends (ms since epoch), and its
/// payload when known.
typedef _Note = ({int at, int until, String? payload});

/// Replaces the messages set ahead by [messages] (iOS and Android). At [Settings.notifyHour]:[Settings.notifyMinute] of each day,
/// on the roof's clock.
///
/// a25fix4 (background-1): returns the messages it set, each with its
/// moment ([AheadMessage.atUtc]), for the record of what was set ahead
/// ([AheadLog]).
Future<List<AheadMessage>> scheduleAheadMessages(List<AheadMessage> messages,
    {required int hour, required int minute}) async {
  final set = <AheadMessage>[];
  // Update 1 (u1msg, C3): only the waiting ones; one shown today stays.
  await Notifications.withdrawAhead();
  final now = tz.TZDateTime.from(utcNow(), tz.local);
  // Update 2 (u2msg, D4): never on the id of a message the phone shows.
  final shown = await Notifications._shownAheadIds();
  final free = [
    for (final id in aheadIds)
      if (!shown.contains(id)) id
  ];
  var i = 0;
  for (final m in messages.take(aheadMaxDays)) {
    if (i >= free.length) break;
    // Update 1 (u1msg, C9): a start message set ahead ("Op het moment
    // zelf") has its own moment.
    final at = m.atUtc != null
        ? tz.TZDateTime.from(m.atUtc!, tz.local)
        : placeMoment(
            tz.local, m.day.year, m.day.month, m.day.day, hour, minute);
    if (!at.isAfter(now)) continue;
    final id = free[i];
    final payload = MessagePayload(
      kind: m.evening ? MessagePayload.evening : MessagePayload.morning,
      // The day it is about (the evening one: the day after its evening).
      day: m.evening ? Notifications.dayKey(m.day) : Notifications.dayKey(at),
      id: id,
      runs: [for (final r in m.runs) r.id],
      timers: [
        for (final r in m.runs)
          if (r.timer) r.id,
        for (final r in m.runs)
          if (r.clock) '$clockMark${r.id}'
      ],
      title: m.title,
      body: m.body,
      // Review 6, §1.5: so iOS can clear it ([Notifications.clearExpired]).
      untilMs: at.millisecondsSinceEpoch +
          (_timeoutMs(at, m.expiresUtc) ??
              _untilMidnight(at).inMilliseconds),
      // Review 6, §5.4: "Vandaag niet", as the regular morning message.
      skip: m.runs.isNotEmpty && m.runs.length <= maxMorningActions,
    );
    // Fixer 23: one that never goes out (the phone's night abroad) keeps
    // its id free and never counts as came.
    if (!await Notifications._scheduleAhead(
        id, m.title, m.body, at, payload)) {
      continue;
    }
    i++;
    set.add(AheadMessage(
        day: m.day,
        title: m.title,
        body: m.body,
        runs: m.runs,
        expiresUtc: m.expiresUtc,
        atUtc: at.toUtc(),
        evening: m.evening,
        steady: m.steady,
        cheapNow: m.cheapNow));
  }
  return set;
}
int? _timeoutMs(tz.TZDateTime at, DateTime? expiresUtc) {
  if (expiresUtc == null) return null;
  final ms = expiresUtc.difference(at.toUtc()).inMilliseconds;
  return ms > 0 ? ms : null;
}

/// From [at] to the next midnight in its zone (at least a minute).
Duration _untilMidnight(tz.TZDateTime at) {
  final midnight = placeMoment(at.location, at.year, at.month, at.day + 1);
  final d = midnight.difference(at);
  return d > const Duration(minutes: 1) ? d : const Duration(minutes: 1);
}

/// [title] with the house in use after it ("Zonnige ochtend · Thuis"),
/// only when there is more than one house and the houses are on
/// ([Houses.labelName], review 5 §4.6); otherwise [title] as it is.
Future<String> withHouseName(String title) async {
  if (!housesEnabled) return title;
  try {
    final name = (await Houses.load()).labelName;
    return name == null ? title : S.titelMetHuis(title, name);
  } catch (_) {
    return title;
  }
}

/// GROUP-F (persona 51): [body] with the line "Wil je meldingen blijven
/// krijgen? Tik hierop of open de app. Anders stoppen de meldingen
/// vanzelf." under it when this message
/// is the last before the messages go quiet by themselves
/// ([NudgeLog.lastBeforeQuiet]); a tap on it opens the app, and that keeps
/// them coming. Worded so it stays true when a start message of the same
/// day still follows.
///
/// [springAfter]: see [lastBeforeQuietLine].
Future<String> withLastBeforeQuiet(String body,
        {bool springAfter = false}) async =>
    await NudgeLog.lastBeforeQuiet(placeNow())
        ? '$body\n${lastBeforeQuietLine(spring: springAfter)}'
        : body;

/// The line that the messages stop by themselves. With [spring] also that
/// at most one more comes, when the sun is back in spring: only for a home
/// that can get it (springMessagePossible, scheduler/message_policy.dart).
String lastBeforeQuietLine({required bool spring}) => spring
    ? '${S.laatsteVoorStil}${S.zinTussen}${S.laatsteVoorStilLente}'
    : S.laatsteVoorStil;

/// Group BR: "Proefperiode: eindigt morgen om 10:12. Daarna stoppen de
/// meldingen." for a message at [at] in the last 24 hours before
/// [lockAtUtc], the end of the trial; null otherwise. Before, the messages
/// simply stopped, and whoever only reads the messages took the silence
/// for "no sun". One neutral line: no price, nothing to tap.
String? trialEndLine(DateTime at, DateTime? lockAtUtc) {
  if (lockAtUtc == null || !at.isBefore(lockAtUtc)) return null;
  if (lockAtUtc.difference(at) > const Duration(hours: 24)) return null;
  final from = placeTime(at.toUtc()), end = placeTime(lockAtUtc);
  final time = clockAt(lockAtUtc);
  final line = from.day == end.day
      ? S.proefEindigtOm(time)
      : S.proefEindigtMorgenOm(time);
  // "10:12 a.m." brings its own full stop.
  return S.proefDaarnaStil(
      line.endsWith('.') ? line.substring(0, line.length - 1) : line);
}

/// [body] with its closing line: the end of the trial ([trialEndLine]), or
/// else the last one before the messages go quiet ([withLastBeforeQuiet]);
/// never both.
Future<String> withClosingLine(
    String body, DateTime at, DateTime? lockAtUtc,
    {bool springAfter = false}) async {
  final line = trialEndLine(at, lockAtUtc);
  return line == null
      ? await withLastBeforeQuiet(body, springAfter: springAfter)
      : '$body\n$line';
}
