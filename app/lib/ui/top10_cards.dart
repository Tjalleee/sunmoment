import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'theme.dart' show growSmooth, tonalButtonStyle;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show batteryAdviceCardEnabled, solsticeLineEnabled;
import '../core/grid_peak.dart';
import '../core/place_clock.dart';
import '../core/season.dart';
import '../data/access.dart';
import '../data/countries.dart';
import '../data/day_prices.dart' show energinetPricesStopped;
import '../data/places.dart' show Region;
import '../data/earn_back.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../data/phone_move.dart' show phoneMoveTodoDue;
import '../data/price_notices.dart';
import '../data/prices_reminder.dart';
import '../data/settings.dart';
import '../data/whats_new.dart';
import '../background/notifications.dart' show Notifications;
import '../billing/shop.dart' show shop;
import '../feedback/crash_report.dart';
import '../feedback/morning_why.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/shared_settings.dart' show SharedSettingsStore;
import '../sync/household.dart' show Household;
import '../sync/phone_name.dart' show MovedNotice;
import 'contract_fields.dart' show showsUurZonWintNl; // c5pkg4
import 'household_screen.dart' show HousemateChangedCard, HouseholdMovedCard;
import 'content_width.dart' show EndButtons;
import 'icon_scale.dart';
import 'new_phone_todo.dart';
import 'info_screens.dart' show MeldingHulpScreen;
import 'safe_start_card.dart';
import 'paywall.dart'
    show freeAfterTrialLine, keepSignsTogether, trialMoneyText;
import 'savings_screen.dart' show PricesChangedCard, kwhText;
import 'settings_screen.dart' show SettingsScreen, SettingsSpot;
import 'today/card_budget.dart';
import 'today/contract_end_card.dart' show ContractEndCard;
import 'today/hints.dart' show noticeShowing;
import 'today/price_notices.dart';
import '../feedback/error_log.dart';
import 'app_icon.dart';
import 'open_link.dart';
import 'announce.dart' show showSaidBar;

// Cards of the top 10 (brainstorm-2-2026-11.md §4.1-4.3) on Today.

/// The month (1..12) the winter card names for [s] now, or null when no
/// card belongs here: no panels, not a low month, or every month low
/// (core/season.dart). The card says "Winter", so only in the town's
/// low-sun half year ([lowSunHalfYear]): panels upright on a railing give
/// least in June or, near the equator, whenever the sun stands high, and a
/// roof away from the sun is still low in September.
int? winterCardMonth(Settings s, {DateTime? placeNowOverride}) {
  final now = placeNowOverride ?? placeNow();
  if (!lowSunHalfYear(now, s.lat)) return null;
  // r5-a (review 5, §2.6): the week schedule's usual answer. Update 2
  // (u2money, D19): one helper with the paywall's low-sun line.
  return sunBackMonthFor(s, now);
}

/// Where the winter card's "Begrepen" is kept: the season it was for.
const winterCardKey = 'winter_card_seen_v1';

/// "Je dak geeft tot ongeveer februari weinig zon": once per season, only
/// with panels, the month from the app's own model. "Begrepen" hides it
/// until the next low season.
/// Whether the winter card has something to say now for [s] (as
/// [WinterCard] reads it; review 6, §3.2, R6-D2).
Future<bool> winterCardDue(Settings s) async {
  final now = placeNow();
  final back = winterCardMonth(s, placeNowOverride: now);
  if (back == null) return false;
  final season = '${back > now.month ? now.year : now.year + 1}-$back';
  try {
    return winterCardShows(
        await SharedPreferencesAsync().getString(winterCardKey), season,
        longer: _longer(s));
  } catch (_) {
    return true;
  }
}

/// Whether the days grow longer now and the card says so.
bool _longer(Settings s) =>
    solsticeLineEnabled && daysGrowLonger(placeNow(), s.lat);

/// P037-3: whether the winter card of [season] shows, with [stored] the
/// value its "Begrepen" kept. Once per season; a card closed before the
/// shortest day comes back once after it ([longer]), for the one hopeful
/// line ("De dagen worden alweer langer"). "Begrepen" then keeps
/// "$season|L".
@visibleForTesting
bool winterCardShows(String? stored, String season, {required bool longer}) =>
    (stored != season && stored != '$season|L') ||
    (stored == season && longer);

/// What "Begrepen" keeps for [season] ([winterCardShows]).
@visibleForTesting
String winterCardSeen(String season, {required bool longer}) =>
    longer ? '$season|L' : season;

class WinterCard extends StatefulWidget {
  final Settings settings;
  const WinterCard({super.key, required this.settings});

  @override
  State<WinterCard> createState() => _WinterCardState();
}

class _WinterCardState extends State<WinterCard> {
  int? _month;
  String? _season;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final now = placeNow();
    final back = winterCardMonth(widget.settings, placeNowOverride: now);
    if (back == null) return;
    // The season is named by the month the sun comes back.
    final season = '${back > now.month ? now.year : now.year + 1}-$back';
    try {
      if (!winterCardShows(
          await SharedPreferencesAsync().getString(winterCardKey), season,
          longer: _longer(widget.settings))) {
        return;
      }
    } catch (_) {
      // Unreadable: the card may show.
    }
    if (mounted) {
      setState(() {
        _month = back;
        _season = season;
      });
    }
  }

  Future<void> _dismiss() async {
    final season = _season;
    setState(() => _month = null);
    if (season == null) return;
    try {
      await SharedPreferencesAsync().setString(winterCardKey,
          winterCardSeen(season, longer: _longer(widget.settings)));
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final month = _month;
    if (month == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('winterkaart'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineIcon(
                      AppIcon(Icons.ac_unit,
                          size: scaledIconSize(context, 24)),
                      theme.textTheme.titleSmall),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.winterTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                  // Group C, angle 30: a balcony kit is no roof.
                  S.winterTekst(month,
                      balkon: widget.settings.plugInSolar),
                  style: theme.textTheme.bodyMedium),
              // GROUP-O (angle 141, [kSolsticeLine]): after the shortest
              // day one calm fact, in the card that is there anyway.
              if (solsticeLineEnabled &&
                  daysGrowLonger(placeNow(), widget.settings.lat))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(S.dagenWeerLanger,
                      key: const ValueKey('winter_dagen_langer'),
                      style: theme.textTheme.bodyMedium),
                ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    onPressed: _dismiss, child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Wat is er nieuw": once after an update (data/whats_new.dart). With
/// [settings] (review 5, §4.1, r5-e): the new things for this kind of
/// household ([whatsNewItems]), each with a button to it where there is a
/// place to go; without, the one general line.
class WhatsNewCard extends StatefulWidget {
  final Settings? settings;
  const WhatsNewCard({super.key, this.settings});

  @override
  State<WhatsNewCard> createState() => _WhatsNewCardState();
}

class _WhatsNewCardState extends State<WhatsNewCard> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    whatsNewDue().then((due) {
      if (due && mounted) setState(() => _show = true);
    });
  }

  Future<void> _dismiss() async {
    setState(() => _show = false);
    await markWhatsNewSeen();
  }

  /// One new thing: a dot, the line, and its button.
  Widget _item(BuildContext context, Settings s, int i, WhatsNewItem item) {
    final theme = Theme.of(context);
    final (String, Widget Function())? go = switch (item.go) {
      WhatsNewGo.none => null,
      // 1.0.19, 1.0.33: Settings with the group of the news open.
      WhatsNewGo.devices => (
          S.instellingen,
          () => SettingsScreen(settings: s, openDevices: true)
        ),
      WhatsNewGo.household => (
          S.instellingen,
          () => SettingsScreen(settings: s, openHousehold: true)
        ),
      WhatsNewGo.appData => (
          S.instellingen,
          () => SettingsScreen(settings: s, openData: true)
        ),
      WhatsNewGo.contract => (
          S.instellingen,
          () => SettingsScreen(settings: s, openContract: true)
        ),
      WhatsNewGo.appliances => (
          S.instellingen,
          () => SettingsScreen(settings: s, openAt: SettingsSpot.appliances)
        ),
    };
    return Padding(
      key: ValueKey('nieuw_$i'),
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AppIcon(Icons.check_circle_outline,
                    size: scaledIconSize(context, 18),
                    color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(item.text, style: theme.textTheme.bodyMedium)),
            ],
          ),
          if (go != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 24),
              child: TextButton(
                key: ValueKey('nieuw_${i}_knop'),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4)),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => go.$2())),
                child: Text(go.$1),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('wat_is_nieuw'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.auto_awesome_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.nieuwTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (widget.settings case final s?)
                for (final (i, item) in whatsNewItems(s).indexed)
                  _item(context, s, i, item)
              else
                Text(S.nieuwTekst, style: theme.textTheme.bodyMedium),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    onPressed: _dismiss, child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many of the last days (three days ago up to today) the morning
/// message did not come: the app did not run to plan it
/// ([DayNote.notRun]), or Android still holds it long after its time
/// ([DayNote.heldBack]). From the record "Melding komt niet?" reads
/// (feedback/morning_why.dart). r4-d: a paused or away day
/// ([Settings.quietOn], given as [quietOn]) is never missed.
int missedMorningDays(Map<String, MorningRecord> records, DateTime now,
    {String? pendingDay, bool Function(DateTime day)? quietOn}) {
  final today = DateTime(now.year, now.month, now.day);
  return dayLines(records, now, pendingDay: pendingDay, quietOn: quietOn)
      .where((l) =>
          !l.day.isAfter(today) &&
          !(quietOn?.call(l.day) ?? false) &&
          (l.note == DayNote.notRun || l.note == DayNote.heldBack))
      .length;
}

/// From how many missed mornings Today says so (review 4, nr. 6).
const kMissedMorningsShown = 2;

/// Where "Niet nu" on that card is kept: the day it was closed. It stays
/// away for a week after.
const missedCardKey = 'morning_missed_closed_v1';

/// Update 3 (u3msg, D10 rest): whether the card speaks of the evening
/// message: only the evening message is on ("De avond ervoor"). Its day
/// gets its record from the run the evening before (the morning target
/// is then tomorrow) or from the messages set ahead, so a day without any
/// record is a day the app did not run to plan its evening message.
bool missedIsEvening(Settings s) =>
    !s.morningNotification && s.eveningNotification;

/// Whether the card about missed morning messages belongs on Today now:
/// the morning message is on, it did not come on [kMissedMorningsShown]
/// days, and the card was not closed in the last seven days. Update 3
/// (u3msg): also with only the evening message on ([missedIsEvening]);
/// then only days the app did not run count (Android's held-back check
/// knows the morning message only).
Future<int?> missedMorningsDue(Settings s) async {
  final evening = missedIsEvening(s);
  if (!s.morningNotification && !evening) return null;
  final now = placeNow();
  final records = await MorningWhyLog.load();
  final n = missedMorningDays(records, now,
      pendingDay: evening ? null : await Notifications.pendingMorningDay(),
      quietOn: s.quietOn);
  if (n < kMissedMorningsShown) return null;
  try {
    final closed = await SharedPreferencesAsync().getString(missedCardKey);
    if (closed != null) {
      final weekAgo = isoDay(DateTime(now.year, now.month, now.day - 7));
      if (closed.compareTo(weekAgo) > 0) return null;
    }
  } catch (_) {
    // Unreadable: as never closed.
  }
  return n;
}

/// Where the battery card's answer is kept ([BatteryAdviceCard]): once
/// closed or used, it stays away for good.
const batteryAdviceKey = 'battery_advice_closed_v1';

/// Battery review (2026-12, [batteryAdviceCardEnabled]): whether the card
/// "Je telefoon beperkt het batterijgebruik" belongs on Today: Android,
/// a daily message on, the phone limits the app's battery use, and the
/// card was not closed before. [unrestricted]: the phone's answer (tests).
Future<bool> batteryAdviceDue(Settings s,
    {Future<bool?> Function()? unrestricted}) async {
  if (!batteryAdviceCardEnabled) return false;
  if (unrestricted == null &&
      defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }
  if (!s.morningNotification && !s.eveningNotification) return false;
  try {
    if (await SharedPreferencesAsync().getString(batteryAdviceKey) != null) {
      return false;
    }
  } catch (_) {
    // Unreadable: as never closed.
  }
  final free =
      await (unrestricted ?? SystemChannel.batteryUnrestricted)();
  return free == false;
}

/// Notes that the battery card was answered; it does not come back.
Future<void> closeBatteryAdvice() async {
  try {
    await SharedPreferencesAsync()
        .setString(batteryAdviceKey, isoDay(placeNow()));
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}

/// The battery card ([batteryAdviceDue]): what the limit does, "Niet nu"
/// and "Oplossen" (the phone's battery page for the app). Both close it.
class BatteryAdviceCard extends StatelessWidget {
  final VoidCallback onClose;
  const BatteryAdviceCard({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('batterij_vooraf'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(Icons.battery_alert_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(S.batterijVooraf,
                        style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
              EndButtons(
                spacing: 8,
                children: [
                  TextButton(
                      key: const ValueKey('batterij_vooraf_later'),
                      onPressed: onClose,
                      child: Text(S.nietNu)),
                  FilledButton.tonal(
                    key: const ValueKey('batterij_vooraf_oplossen'),
                    style: (tonalButtonStyle(context) ?? const ButtonStyle()).merge(
                        FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12))),
                    onPressed: () {
                      onClose();
                      SystemChannel.openBatterySettings();
                    },
                    child: Text(S.meldingOplossen),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Je ochtendmelding kwam de afgelopen dagen 2 keer niet", with one
/// button to "Melding komt niet?" (the battery settings and the maker's
/// steps) and "Niet nu" (review 4, nr. 6).
///
/// Review 5, §4.4 (r5-e): on Android, when battery optimisation is on for
/// the app, a third button "Oplossen" opens that setting at once (the app
/// already knows what is wrong; NotificationFix.battery).
class MissedMorningCard extends StatefulWidget {
  final Settings settings;
  final int missed;
  final VoidCallback onClose;
  const MissedMorningCard(
      {super.key,
      required this.settings,
      required this.missed,
      required this.onClose});

  @override
  State<MissedMorningCard> createState() => _MissedMorningCardState();
}

class _MissedMorningCardState extends State<MissedMorningCard> {
  /// Battery optimisation is on for the app (Android; false elsewhere or
  /// when unknown).
  bool _batteryFix = false;

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform == TargetPlatform.android) {
      SystemChannel.batteryUnrestricted().then((free) {
        if (mounted && free == false) setState(() => _batteryFix = true);
      }, onError: (Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final missed = widget.missed;
    final onClose = widget.onClose;
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('melding_gemist'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(Icons.notifications_off_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        missedIsEvening(settings)
                            ? S.meldingAvondGemist(missed)
                            : S.meldingGemist(missed),
                        style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
              EndButtons(
                spacing: 8,
                children: [
                  TextButton(
                      key: const ValueKey('melding_gemist_later'),
                      onPressed: onClose,
                      child: Text(S.nietNu)),
                  TextButton.icon(
                    key: const ValueKey('melding_gemist_hulp'),
                    icon: const AppIcon(Icons.battery_alert_outlined),
                    label: Text(S.hulpMelding),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) =>
                                MeldingHulpScreen(settings: settings))),
                  ),
                  if (_batteryFix)
                    FilledButton.tonal(
                      key: const ValueKey('melding_gemist_oplossen'),
                      style: (tonalButtonStyle(context) ?? const ButtonStyle()).merge(
                        FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12))),
                      onPressed: () => SystemChannel.openBatterySettings(),
                      child: Text(S.meldingOplossen),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Review 5, §2.3 (r5-a): "Je proef is begonnen", once, on the day the
/// trial started on its first usable day after "free forever"
/// ([Access.trialStartedNoticeDue]). "Begrepen" closes it for good.
class TrialStartedCard extends StatelessWidget {
  final VoidCallback onClose;

  /// The settings, for where the change that started the trial is: the
  /// panels, or the price.
  final Settings? settings;
  const TrialStartedCard({super.key, required this.onClose, this.settings});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('proef_begonnen'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.hourglass_top_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.proefBegonnenTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                  S.proefBegonnenTekst(
                      Access.trialDays,
                      Access.tryOutDays,
                      switch (settings) {
                        null => S.instellingen,
                        final s when s.hasPanels || s.offGrid != null =>
                          settingsPath(S.instellingen, S.grpPlaatsPanelen),
                        _ => settingsPath(S.instellingen, S.stroomEnPrijs),
                      }),
                  style: theme.textTheme.bodyMedium),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    key: const ValueKey('proef_begonnen_ok'),
                    onPressed: onClose,
                    child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Review 9 #8 (R9B): "De volledige versie staat weer uit: de winkel meldt
/// een terugbetaling." Once, with "Begrepen".
class RefundedCard extends StatelessWidget {
  final VoidCallback onClose;
  const RefundedCard({super.key, required this.onClose});

  Future<void> _retry(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Group J (v2): said on iPhone too (VoiceOver skips the bar).
    void say(String text) {
      if (messenger == null) return;
      messenger.removeCurrentSnackBar();
      showSaidBar(messenger, text);
    }
    bool? found;
    try {
      found = await shop.restore();
    } catch (e) {
      await logError('shop.restore', e, typeOnly: true);
    }
    if (found == false) {
      say(usesAppleTrial ? S.herstelNogNiets : S.geenAankoopHier);
    } else if (found == null) {
      say(S.winkelWegHier);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('terugbetaald'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Group I (angle 86): and what is not lost.
              Text('${S.terugbetaaldTekst}${S.zinTussen}${S.terugbetaaldBewaard}',
                  style: theme.textTheme.bodyMedium),
              // Fix 24.7.1: the store may only miss the purchase (another
              // store account); "Opnieuw kijken" is the same restore as
              // "Aankoop herstellen". Found: ShopEvent.bought opens up.
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                      key: const ValueKey('terugbetaald_opnieuw'),
                      onPressed: () => _retry(context),
                      child: Text(S.opnieuwKijken)),
                  TextButton(
                      key: const ValueKey('terugbetaald_ok'),
                      onPressed: onClose,
                      child: Text(S.begrepen)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Review 6, §11.12 (R4-A): the trial said that it ends only two days
/// before the end. Now once, with three to five days left, one notice in
/// Today's queue: how many days are left, what the trial brought (the
/// same count as on the purchase card: measured runs and tips only,
/// never an expectation) and "Bekijk de volledige versie", which opens
/// Settings at "SunMoment volledig". Shown once per phone
/// ([trialSoonKey]).
const trialSoonKey = 'trial_soon_notice_v1';

/// Whether that notice is due at [nowUtc]: in the trial, three to five
/// days left, and not shown before.
Future<bool> trialSoonDue(Access access, DateTime nowUtc) async {
  if (!access.inTrial(nowUtc)) return false;
  final left = access.trialDaysLeft(nowUtc);
  if (left < 3 || left > 5) return false;
  try {
    return await SharedPreferencesAsync().getString(trialSoonKey) == null;
  } catch (_) {
    return false;
  }
}

class TrialSoonCard extends StatefulWidget {
  final Access access;
  final Settings? settings;
  final VoidCallback onOpenFull;
  final VoidCallback onClose;
  const TrialSoonCard(
      {super.key,
      required this.access,
      required this.settings,
      required this.onOpenFull,
      required this.onClose});

  @override
  State<TrialSoonCard> createState() => _TrialSoonCardState();
}

class _TrialSoonCardState extends State<TrialSoonCard> {
  Measured? _result;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final s = widget.settings;
      final span = trialSpan(widget.access, utcNow());
      if (s == null || span == null) return;
      final m = measuredBetween(
          settings: s,
          sun: await SunLog.load(),
          shift: await ShiftLog.load(),
          fromDay: span.from,
          toDay: span.to);
      if (mounted && !m.isEmpty) setState(() => _result = m);
    } catch (e) {
      await logError('card.read', e, typeOnly: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = _result;
    final cur = m?.currency;
    return Padding(
      key: const ValueKey('proef_bijna'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.hourglass_bottom_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                          // P041-1: an extended trial says how many days
                          // were counted and until when, not a day count.
                          S.proefNog(widget.access.trialDaysLeft(utcNow())),
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              if (m != null) ...[
                const SizedBox(height: 8),
                Text(
                    keepSignsTogether(S.proefResultaat(
                        m.runs,
                        m.tips,
                        kwhText(m.kwh),
                        // Group M (125): no "± € 0,04".
                        trialMoneyText(cur, m.money))),
                    key: const ValueKey('proef_bijna_resultaat'),
                    style: theme.textTheme.bodyMedium),
              ],
              // Group I (angle 85): the first word about the end of the
              // trial also says what happens when you do nothing, as the
              // banner of the last days does (review 6, §11.8).
              const SizedBox(height: 8),
              Text(
                  [
                    S.nooitVanzelf,
                    if (widget.settings case final s?) ?freeAfterTrialLine(s),
                  ].join(S.zinTussen),
                  key: const ValueKey('proef_bijna_niets_doen'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
              EndButtons(
                children: [
                  TextButton(
                      key: const ValueKey('proef_bijna_ok'),
                      onPressed: widget.onClose,
                      child: Text(S.begrepen)),
                  TextButton(
                      key: const ValueKey('proef_bijna_bekijk'),
                      onPressed: () {
                        widget.onClose();
                        widget.onOpenFull();
                      },
                      child: Text(S.bekijkVolledig)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One notice at a time on Today (UX review of the top 10: on a grey
/// winter day several cards, with the tip and the yield question, made
/// Today a stack of cards).
///
/// Kernflow round A, A4 (§3.2, 13 November 2026): "het ene vak", the one
/// box below the plan for everything Today asks or tells. One card a day
/// by priority ([pickBox], today/card_budget.dart): recovery (the safe
/// start, a crash, missed messages, a housemate's change, the new phone),
/// Today's question ([ask]; not the timer, which stands above the plan),
/// money (the end of net metering, hourly prices the app does not have,
/// "Zijn je prijzen veranderd?", the price invitation), the trial, what
/// is said once (winter, the widget) and looking back (the week or the
/// month, earned back, what is new; at most one a week). Answered or
/// closed: empty until tomorrow; only recovery comes in between.
/// [winterFor]: the settings when the winter card may show (panels,
/// unlocked). [missedFor]: the settings when the missed-messages card may
/// show (unlocked). [pricesFor]: the settings whose own prices the yearly
/// "Zijn je prijzen veranderd?" asks about (review-4 #27).
class OneNoticeCard extends StatefulWidget {
  final Settings? winterFor;
  final Settings? missedFor;
  final Settings? pricesFor;

  /// r5-g: Today's open question (ask_cards.dart), in its place in the
  /// queue; null when none. [askId]: which question it is (one question
  /// a day: after an answer the next one waits for tomorrow).
  final Widget? ask;
  final String? askId;

  /// Ronde 8 (AD18): [ask] is the notification question right after the
  /// timer answer on the first day of use: it may follow that answer the
  /// same day ([pickBox]).
  final bool askAfterTimers;

  /// R6-C (review 6, §7.1, §7.2): the settings for the two price notices
  /// that come once (data/price_notices.dart): the end of net metering,
  /// and hourly prices the app does not have. [onOpenPrices]: to the
  /// prices in Settings.
  final Settings? priceNoticesFor;
  final VoidCallback? onOpenPrices;

  /// R4-A (review 6, §11.12): the access for "Proefperiode: nog 5
  /// dagen", once; [onOpenFull]: to "SunMoment volledig" in Settings.
  final Access? trialSoonFor;
  final VoidCallback? onOpenFull;

  /// Kernflow A4: the cards Today itself offers the box (the first week,
  /// the week or the month, the widget, earned back, the price
  /// invitation, the end of net metering). [day]: today, 'yyyy-mm-dd';
  /// null: the place's day. [revision]: when it changes (new data on the
  /// screen) what is due is read again, as when [changes] fires.
  final List<BoxCandidate> candidates;
  final String? day;
  final Object? revision;
  final Listenable? changes;
  const OneNoticeCard(
      {super.key,
      this.trialSoonFor,
      this.onOpenFull,
      this.winterFor,
      this.missedFor,
      this.pricesFor,
      this.ask,
      this.askId,
      this.askAfterTimers = false,
      this.priceNoticesFor,
      this.onOpenPrices,
      this.candidates = const [],
      this.day,
      this.revision,
      this.changes});

  @override
  State<OneNoticeCard> createState() => _OneNoticeCardState();
}

class _OneNoticeCardState extends State<OneNoticeCard> {
  /// Read once: nothing shows before.
  bool _read = false;

  /// What is due now, without Today's question (it comes with the
  /// widget); the missed mornings and the field that was put back.
  Set<BoxCard> _due = const {};
  String? _reset;
  String? _movedBy;
  int? _missed;

  /// What the box remembers, and the card that shows.
  BoxState _state = const BoxState();
  BoxCard? _shown;

  /// A card of group 1 closed on this screen: nothing else this time,
  /// Today stays calm.
  final _closed = <BoxCard>{};

  /// Read again for every revision; an older read never wins.
  int _reads = 0;

  /// The cards of this kind on screen (one; two for a moment when the
  /// day changes).
  static int _live = 0;

  @override
  void initState() {
    super.initState();
    _live++;
    widget.changes?.addListener(_check);
    // Review 6, §3.2 (R6-D2): the hints on Today wait while this card
    // speaks ([noticeShowing]); still reading until [_check] is done.
    // In a microtask: a notifier must not fire while the tree is built.
    scheduleMicrotask(() {
      if (mounted && !_read) noticeShowing.value = null;
    });
    _check().whenComplete(() {
      // Never left "reading" when the read failed.
      if (mounted && !_read) noticeShowing.value = false;
    });
  }

  @override
  void didUpdateWidget(OneNoticeCard old) {
    super.didUpdateWidget(old);
    if (old.changes != widget.changes) {
      old.changes?.removeListener(_check);
      widget.changes?.addListener(_check);
    }
    if (!identical(old.revision, widget.revision) || old.day != widget.day) {
      _check();
    } else if ((old.askId != widget.askId ||
            old.askAfterTimers != widget.askAfterTimers) &&
        _read) {
      // The question was answered (or another one is due): decided
      // again with what was read.
      final picked = _pick();
      _shown = picked.shown;
      _keep(picked.state);
      scheduleMicrotask(() {
        if (mounted) noticeShowing.value = _shown != null;
      });
    }
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_check);
    // In a microtask: a notifier must not fire while the tree is torn
    // down.
    _live--;
    scheduleMicrotask(() {
      if (_live == 0) noticeShowing.value = false;
    });
    super.dispose();
  }

  String get _day => widget.day ?? isoDay(placeNow());

  ({BoxCard? shown, BoxState state}) _pick() => pickBox(
      {..._due, if (widget.ask != null) BoxCard.ask}, _state,
      today: _day,
      askVariant: widget.askId,
      askAfterTimers: widget.askAfterTimers && widget.ask != null,
      // ignore: invalid_use_of_visible_for_testing_member
      first: debugBoxTurn);

  void _keep(BoxState next) {
    if (identical(next, _state)) return;
    _state = next;
    unawaited(next.save());
  }

  Future<void> _check() async {
    final read = ++_reads;
    final due = <BoxCard>{};
    Future<void> check(BoxCard kind, FutureOr<bool> Function() isDue) async {
      try {
        if (await isDue()) due.add(kind);
      } catch (e) {
        await logError('card.read', e, typeOnly: true);
      }
    }

    final s = widget.missedFor;
    int? missed;
    String? reset;
    String? movedBy;
    final p = widget.pricesFor;
    final ts = widget.onOpenFull == null ? null : widget.trialSoonFor;
    final w = widget.winterFor;
    final pn = widget.onOpenPrices == null ? null : widget.priceNoticesFor;
    final state = BoxState.load();
    await Future.wait([
      check(BoxCard.safeStart,
          () async => (reset = await Settings.resetField()) != null),
      check(BoxCard.crash, crashReportDue),
      if (s != null)
        check(BoxCard.missed,
            () async => (missed = await missedMorningsDue(s)) != null),
      if (s != null)
        check(BoxCard.batteryAdvice, () => batteryAdviceDue(s)),
      check(BoxCard.housemate,
          () async => await SharedSettingsStore.changedDevice() != null),
      check(BoxCard.housemateMoved, () async {
        if ((await Household.load())?.moved != true) return false;
        return (movedBy = await MovedNotice.due()) != null;
      }),
      check(BoxCard.newPhone, phoneMoveTodoDue),
      check(BoxCard.refunded, Access.refundNoticeDue),
      if (pn != null) check(BoxCard.nettingEnded, () => nettingEndedDue(pn)),
      if (pn != null)
        check(BoxCard.hourlyNoPrices, () => hourlyNoPricesDue(pn)),
      if (p != null) check(
            BoxCard.prices,
            () => pricesCardDueNow(p,
                contractCard: () => ContractEndCard.due(p, placeNow()))),
      check(BoxCard.trialStarted,
          () async => await Access.trialStartedNoticeDue() != null),
      if (ts != null)
        check(BoxCard.trialSoon, () => trialSoonDue(ts, utcNow())),
      if (w != null) check(BoxCard.winter, () => winterCardDue(w)),
      check(BoxCard.whatsNew, whatsNewDue),
      for (final c in widget.candidates) check(c.kind, c.due),
      state,
    ]);
    if (!mounted || read != _reads) return;
    final loaded = await state;
    if (!mounted || read != _reads) return;
    // What this screen already gave a place is not read back older.
    if (!_read || loaded.day == _day) _state = loaded;
    _due = due;
    _reset = reset;
    _movedBy = movedBy;
    _missed = missed;
    final picked = _pick();
    setState(() {
      _read = true;
      _shown = picked.shown;
    });
    _keep(picked.state);
    noticeShowing.value = _shown != null;
  }

  Future<void> _closeMissed() async {
    setState(() => _closed.add(BoxCard.missed));
    try {
      await SharedPreferencesAsync()
          .setString(missedCardKey, isoDay(placeNow()));
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
  }

  /// The card opens once it is known, and closes when it is answered.
  @override
  Widget build(BuildContext context) => growSmooth(
      context,
      SizedBox(
          key: const ValueKey('een_kaart'),
          width: double.infinity,
          child: _card(context)));

  Widget _card(BuildContext context) {
    final shown = _shown;
    if (!_read || shown == null) return const SizedBox.shrink();
    // Closed: nothing else this time, Today stays calm.
    if (_closed.contains(shown)) return const SizedBox.shrink();
    switch (shown) {
      case BoxCard.safeStart:
        final field = _reset;
        if (field == null) return const SizedBox.shrink();
        return SafeStartCard(
            field: field,
            settings: widget.priceNoticesFor ?? widget.missedFor,
            onClose: () {
              setState(() => _closed.add(BoxCard.safeStart));
              closeSafeStart();
            });
      case BoxCard.crash:
        return CrashReportCard(
            onClose: () => setState(() => _closed.add(BoxCard.crash)));
      case BoxCard.missed:
        final missed = _missed;
        if (missed == null || widget.missedFor == null) {
          return const SizedBox.shrink();
        }
        return MissedMorningCard(
            settings: widget.missedFor!,
            missed: missed,
            onClose: _closeMissed);
      case BoxCard.housemate:
        return const HousemateChangedCard();
      case BoxCard.housemateMoved:
        return HouseholdMovedCard(
            by: _movedBy ?? '',
            onClose: () =>
                setState(() => _closed.add(BoxCard.housemateMoved)));
      // R3-F (review 6, §13.7): what the move file did not bring along.
      case BoxCard.newPhone:
        return const NewPhoneTodoCard();
      // Review 9 #8 (R9B): once, after a refund.
      case BoxCard.refunded:
        return RefundedCard(onClose: () {
          setState(() => _closed.add(BoxCard.refunded));
          Access.closeRefundNotice();
        });
      // r5-g (review 5, §5.1): the question, below the plan.
      case BoxCard.ask:
        final ask = widget.ask;
        if (ask == null) return const SizedBox.shrink();
        return Padding(
            key: const ValueKey('vraag_in_rij'),
            padding: const EdgeInsets.only(bottom: 12),
            child: ask);
      // R6-C (review 6, §7.2, §7.1): once each.
      case BoxCard.nettingEnded:
        return NettingEndedCard(
            settings: widget.priceNoticesFor!,
            onOpenPrices: widget.onOpenPrices!);
      case BoxCard.hourlyNoPrices:
        // c5pkg4 (concurrentie p1 step 1b): one sentence more in NL.
        final pn = widget.priceNoticesFor;
        return HourlyNoPricesCard(
            onOpenPrices: widget.onOpenPrices!,
            stopped: pn != null && energinetPricesStopped(pn),
            nlLine: showsUurZonWintNl(
                netherlands: widget.priceNoticesFor?.country == Country.nl));
      case BoxCard.prices:
        return PricesChangedCard(settings: widget.pricesFor!);
      // r5-a (review 5, §2.3): why the trial started now.
      case BoxCard.trialStarted:
        return TrialStartedCard(
            settings: widget.missedFor ??
                widget.priceNoticesFor ??
                widget.winterFor ??
                widget.pricesFor,
            onClose: () {
          setState(() => _closed.add(BoxCard.trialStarted));
          Access.closeTrialStartedNotice();
        });
      // R4-A (review 6, §11.12): once, five days before the end.
      case BoxCard.trialSoon:
        return TrialSoonCard(
            access: widget.trialSoonFor!,
            settings: widget.missedFor ?? widget.priceNoticesFor,
            onOpenFull: widget.onOpenFull!,
            onClose: () {
              setState(() => _closed.add(BoxCard.trialSoon));
              SharedPreferencesAsync()
                  .setString(trialSoonKey, isoDay(placeNow()))
                  .catchError((Object _) {});
            });
      case BoxCard.winter:
        final s = widget.winterFor;
        return s == null ? const SizedBox.shrink() : WinterCard(settings: s);
      case BoxCard.batteryAdvice:
        return BatteryAdviceCard(onClose: () {
          setState(() => _closed.add(BoxCard.batteryAdvice));
          unawaited(closeBatteryAdvice());
        });
      case BoxCard.whatsNew:
        return WhatsNewCard(
            settings:
                widget.missedFor ?? widget.winterFor ?? widget.pricesFor);
      case BoxCard.night ||
            BoxCard.nettingSoon ||
            BoxCard.contractEnd ||
            BoxCard.germanNegative ||
            BoxCard.tariffInvite ||
            BoxCard.firstWeek ||
            BoxCard.freeAsk ||
            BoxCard.pinWidget ||
            BoxCard.household ||
            BoxCard.wasQuiet ||
            BoxCard.greyRun ||
            BoxCard.tip ||
            BoxCard.week ||
            BoxCard.earnedBack ||
            BoxCard.yesterday:
        for (final c in widget.candidates) {
          if (c.kind == shown) {
            return KeyedSubtree(
                key: ValueKey('dagkaart_${shown.name}'),
                child: c.build(context));
          }
        }
        return const SizedBox.shrink();
    }
  }
}

/// Whether the grid hint belongs on this screen: a country with an
/// official source ([gridPeakFor]) and a connection to the grid.
bool showsGridPeak(Settings s, {DateTime? now}) =>
    s.offGrid == null &&
    gridPeakFor(s.country, region: s.region, now: now) != null;

/// "Fijn voor het net: gebruik tussen 16:00 en 21:00 zo weinig stroom
/// als het kan." with its source, only where [gridPeakFor] has one. Nothing
/// otherwise.
class GridPeakLine extends StatelessWidget {
  final Country country;
  final Region? region;
  const GridPeakLine({super.key, required this.country, this.region});

  @override
  Widget build(BuildContext context) {
    final peak = gridPeakFor(country, region: region);
    if (peak == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final icon = scaledIconSize(context, 18);
    return Padding(
      key: const ValueKey('net_tip'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AppIcon(Icons.electrical_services, size: icon),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    S.netTip(clockHour(peak.fromHour), clockHour(peak.toHour)),
                    style: theme.textTheme.bodyMedium),
              ),
            ],
          ),
          // Under the text, not under the icon (a text button has 12 of
          // its own on each side).
          Padding(
            padding: EdgeInsetsDirectional.only(start: icon + 8 - 12),
            child: Align(
            alignment: AlignmentDirectional.centerStart,
            // The link leaves the app: a screen reader says so.
            child: Semantics(
              onTapHint: S.opentInBrowser,
              child: TextButton(
                key: const ValueKey('net_tip_bron'),
                onPressed: () => openOrCopy(context, peak.sourceUrl),
                // The Dutch label only for the Dutch rule; another
                // country's rule names its own page (review 2026-12).
                child: Text(peak.where == 'NL'
                    ? S.netTipBron
                    : S.bron(Uri.tryParse(peak.sourceUrl)?.host ??
                        peak.sourceUrl)),
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}
