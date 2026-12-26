/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../announce.dart' show barTime;
import '../../background/scheduler.dart'
    show
        cheapNowOn,
        dailyMessagesSilent,
        offGridWarns,
        priceAlertLimits,
        priceLimitText,
        quietKeepsNightFree;
import '../../config.dart' show priceAlertEnabled, weekMessageEnabled;
import '../../core/nudge_budget.dart';
import '../../core/price_advice.dart' show allInCurrencies;
import '../../core/place_clock.dart';
import '../../core/price_plan.dart' show priceTimeMatters;
import '../../core/usual_start.dart';
import '../../data/day_prices.dart';
import '../../data/settings.dart';
import '../../data/sun_log.dart' show SunLog;
import '../../data/tibber_prices.dart' show tibberActive;
import '../../l10n/strings.dart';
import '../info_screens.dart';
import '../safe_start_card.dart' show settingsPath;
import '../setup_fields.dart';
import '../test_message.dart';
import '../today/messages_off_line.dart'
    show phoneBlocksMessages, unblockMessages;
import '../today/ask_cards.dart' show notifyAnswered;
import 'settings_group.dart';
import '../whole_words.dart';
import '../theme.dart' show startEdgeLink;
import '../icon_scale.dart';
import '../app_icon.dart';
import '../choice_mark.dart';
import '../modal_motion.dart';

class NotificationsGroup extends SettingsGroup {
  const NotificationsGroup(super.host);

  /// The morning, evening and weekly messages.
  @override
  Widget build() {
    final morning = settingsClock(s.notifyHour, s.notifyMinute);
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final quietLast = s.quietLastDay(today);
    // The pause lives in "Thuis en weg" since review 5, §7 (r5-f); the
    // summary here still says it is on.
    // Update 2 (low of dim 68): a trip planned ahead does not stop the
    // messages yet: the summary says so only once it started.
    final trip = s.awayPeriod(today);
    final away = trip != null && !trip.from.isAfter(today) ? trip : null;
    // Without panels only the messages about the price plan are sent (the
    // morning, and a cheap night in the evening), and only when the time
    // matters for the price: no switch may claim a message that never
    // comes.
    final noPanels = !s.hasPanels && s.offGrid == null;
    // Update 2 (u2settings, D7): also where the time does not matter for
    // the bill (netting said, Kernflow B9): the scheduler sends no morning,
    // evening, start or Sunday message then ([dailyMessagesSilent]), so
    // no switch, time or summary claims one.
    final silent = dailyMessagesSilent(s);
    final morningOn = s.morningNotification && !silent;
    // r4-m2 (review 4, #43): without panels the evening message is about
    // a cheap night, where the time matters for the price.
    final eveningOn = s.eveningNotification && !silent;
    // Update 1 (u1msg, C4): "Nu goedkoop" as the scheduler sends it.
    final anyOn = morningOn || eveningOn || cheapNowOn(s);
    // "Nu goedkoop" exists here: then it is the moment itself.
    final cheapPossible =
        priceTimeMatters(s, hourly: s.dynamicContract && offersDynamicPrices(s));
    final cheapMoment = noPanels && cheapPossible;
    return SettingsGroupCard(
        key: const ValueKey('groep5'),
        icon: Icons.notifications_outlined,
        title: S.meldingen,
        // Review 9 #4 (R9B): the phone blocks them: say that, not "7:30".
        summary: anyOn && phoneBlocksMessages.value
            ? S.telefoonBlokkeertMeldingen
            : away != null && anyOn
            ? S.wegKort(S.datumKort(away.until))
            : quietLast != null && anyOn
            ? S.pauzeKort(S.datumKort(quietLast))
            : morningOn && s.notifyWhen == NotifyWhen.moment
            ? S.wanneerMoment
            // Logic cycle 2, round 3: only "Nu goedkoop" on (panels, the
            // morning and evening off) still sends messages: never "Uit".
            : !morningOn && !eveningOn && cheapNowOn(s) &&
                    cheapPossible
            ? S.nuGoedkoopSchakelaar
            : S.meldingenKort(morningOn ? morning : null,
                eveningOn ? settingsClock(s.eveningHour, s.eveningMinute) : null),
        children: [
          if (anyOn && phoneBlocksMessages.value)
            Padding(
              key: const ValueKey('telefoon_blokkeert'),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.telefoonBlokkeertMeldingen),
                  TextButton(
                    key: const ValueKey('telefoon_blokkeert_open'),
                    style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48)),
                    // Update 2 (u2settings, D9): the phone's question
                    // first (iOS "never asked"), then its settings.
                    onPressed: unblockMessages,
                    child: Text(S.openAppInstellingen),
                  ),
                ],
              ),
            ),
          // "Nu goedkoop" still goes where it is offered: then the line
          // that no messages come would not be true.
          if (silent && !(cheapPossible && !noPanels))
            Padding(
              key: const ValueKey('meldingen_geen_tijd'),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(S.meldingenGeenTijd),
            ),
          // After the trial, without buying: nothing is sent.
          if (!(access?.unlocked(utcNow()) ?? true)) ...[
            IconLine(
              icon: (size) => AppIcon(Icons.lock_outline,
                  size: size,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              child: Text(S.meldingenVolledig),
            ),
            // The way to it: the same button as Today's line after the
            // trial.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('meldingen_volledig_open'),
                style: startEdgeLink(),
                onPressed: host.openFullGroup,
                child: Text(S.volledigTitel),
              ),
            ),
            const SizedBox(height: 4),
          ],
          // Kernflow B4 (§4): with panels one switch and one question,
          // "Wanneer wil je het horen?". Without panels the morning and
          // the cheap night keep their own switches.
          // Kernflow B4 (§4): without panels too, where a cheap moment
          // exists ("Nu goedkoop" is the moment itself).
          if (!silent && (!noPanels || cheapMoment))
            ..._whenChoice(noPanels: noPanels),
          if (!silent && noPanels && !cheapMoment)
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(S.ochtendmelding),
            value: s.morningNotification,
            onChanged: (v) => v
                ? enableNotifications(() => s.morningNotification = true,
                    () => s.morningNotification = false)
                : setState(() {
                    s.morningNotification = false;
                    notifyAnswered(s); // a25fix5 (asks-1)
                    save();
                  }),
          ),
          if (!silent && noPanels && !cheapMoment)
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(noPanels ? S.avondmeldingNacht : S.avondmelding),
            // r5-a (review 5, §2.7): the text says what the quiet hours
            // do to the message about a cheap night.
            subtitle: noPanels && s.quietRange != null
                ? Text(
                    quietKeepsNightFree(s)
                        ? S.avondNachtStil(clockHour(s.quietFromHour),
                            clockHour(s.quietToHour))
                        : S.avondNachtBuitenStil(clockHour(s.quietFromHour),
                            clockHour(s.quietToHour)),
                    key: const ValueKey('avond_stille_uren'))
                : null,
            value: s.eveningNotification,
            onChanged: (v) => v
                ? enableNotifications(() => s.eveningNotification = true,
                    () => s.eveningNotification = false)
                : setState(() {
                    s.eveningNotification = false;
                    save();
                  }),
          ),
          if (morningOn && s.notifyWhen != NotifyWhen.moment)
          ListTile(
            // Each its own row: one that goes is not taken for the other.
            key: const ValueKey('rij_tijd_ochtend'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.schedule),
            title: WholeWordsText(S.tijdOchtendmelding),
            subtitle: Text(morning),
            trailing: const AppIcon(Icons.chevron_right),
            // A list of times, not a clock dial (review 4, nr. 25):
            // easier with large text and unsteady hands.
            onTap: () async {
              final t = await _pickMorningTime();
              if (t != null) {
                setState(() {
                  s.notifyHour = t.hour;
                  s.notifyMinute = t.minute;
                });
                unawaited(save());
              }
            },
          ),
          if (morningOn && s.notifyWhen != NotifyWhen.moment)
            UsualStartTip(
              key: const ValueKey('meldtijd_tip'),
              now: s.notifyHour * 60 + s.notifyMinute,
              onPick: (m) {
                setState(() {
                  s.notifyHour = m ~/ 60;
                  s.notifyMinute = m % 60;
                });
                unawaited(save());
              },
            ),
          // Review 9 #5 (R9B): "Startsein" is gone; an old setting
          // became "Op het moment zelf" (Settings.migrateOldMessageSwitches).
          // update 4 (#18, u4plan): the off-grid warning goes at this
          // time too, also with only the morning message on.
          if (eveningOn || (!silent && offGridWarns(s)))
            ListTile(
              key: const ValueKey('rij_tijd_avond'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.schedule),
              title: WholeWordsText(S.tijdAvondmelding),
              subtitle: WholeWords(child: Text('${settingsClock(s.eveningHour, s.eveningMinute)} · '
                  '${S.tijdAvondmeldingUitleg}')),
              trailing: const AppIcon(Icons.chevron_right),
              // A list, as the morning (review 5, §3.2, r5-f).
              onTap: () async {
                final t = await _pickTime(
                    S.tijdAvondmelding,
                    eveningTimeChoices(TimeOfDay(
                        hour: s.eveningHour, minute: s.eveningMinute)),
                    TimeOfDay(hour: s.eveningHour, minute: s.eveningMinute),
                    'avondtijd');
                if (t == null) return;
                // About tomorrow: never before the afternoon. Say so
                // when the chosen time moves.
                if (t.hour < Settings.eveningEarliestHour && mounted) {
                  // The screen's context, guarded by its mounted.
                  showSettingsMessage(
                      // ignore: use_build_context_synchronously
                      ScaffoldMessenger.of(context),
                      SnackBar(
            duration: barTime(S.avondVroegst(settingsClock( Settings.eveningEarliestHour, 0))),
            content: Text(S.avondVroegst(settingsClock( Settings.eveningEarliestHour, 0)))));
                }
                setState(() {
                  s.eveningHour =
                      t.hour < Settings.eveningEarliestHour
                          ? Settings.eveningEarliestHour
                          : t.hour;
                  s.eveningMinute =
                      t.hour < Settings.eveningEarliestHour ? 0 : t.minute;
                });
                unawaited(save());
              },
            ),
          // "Nu goedkoop": only where the price says something about the
          // time (fixed cheap hours, hourly prices, Denmark's grid tariff).
          // Kernflow B4 (§4): without panels it is the choice "Op het
          // moment zelf"; the switch stays for whoever had it on beside
          // another moment (§7.2).
          // Review 9 #5 (R9B): without panels only "Op het moment zelf".
          if (cheapPossible && !noPanels)
            SunSwitchTile(
              key: const ValueKey('nu_goedkoop'),
              contentPadding: EdgeInsets.zero,
              title: WholeWordsText(S.nuGoedkoopSchakelaar),
              subtitle: Text(S.nuGoedkoopUitleg),
              value: s.cheapNowNotification,
              onChanged: (v) => v
                  ? enableNotifications(() => s.cheapNowNotification = true,
                      () => s.cheapNowNotification = false)
                  : setState(() {
                      s.cheapNowNotification = false;
                      save();
                    }),
            ),
          if (morningOn || eveningOn) ...[
            const SizedBox(height: 12),
            QuestionText(S.ritmeVraag),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in NudgeRhythm.values)
                  ChoiceChip(
                    label: Text(noPanels && r == NudgeRhythm.every
                        ? S.ritmeElkeDag
                        : S.ritme(r)),
                    avatar: ChoiceMark(selected: s.nudgeRhythm == r),
                    selected: s.nudgeRhythm == r,
                    onSelected: (_) {
                      setState(() => s.nudgeRhythm = r);
                      save();
                    },
                  ),
              ],
            ),
            // About the sunniest days: not for the plan on the price.
            if (!noPanels) ...[
              const SizedBox(height: 4),
              Text(S.ritmeUitleg,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
          // FLAGS agent (backlog M1, off in 1.0): the Sunday message as a
          // choice of its own, off by default, with panels.
          // Review-100 #66: shown only where a Sunday message can come (as
          // _scheduleWeek: not for the plan on the price, not after
          // "Klopt").
          if (weekMessageEnabled &&
              !noPanels &&
              !s.planOnPriceOnly &&
              !s.timingQuiet &&
              (morningOn || eveningOn))
            SunSwitchTile(
              key: const ValueKey('week_melding'),
              contentPadding: EdgeInsets.zero,
              title: WholeWordsText(S.weekKeuze),
              subtitle: WholeWords(child: Text(S.weekKeuzeUitleg)),
              value: s.weekMessage,
              onChanged: (v) => setState(() {
                s.weekMessage = v;
                save();
              }),
            ),
          // FLAGS agent (backlog M8, off in 1.0): "Melding bij een lage
          // prijs", with hourly prices, off by default.
          if (priceAlertEnabled && anyOn && _hourly) ..._priceAlert(),
          const SizedBox(height: 8),
          // Review 6, §5.1 (R6-A): try it now, not tomorrow morning.
          ListTile(
            key: const ValueKey('proefmelding'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.notifications_active_outlined),
            title: WholeWordsText(S.testMeldingKnop),
            onTap: _sendTest,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.notifications_off_outlined),
            title: WholeWordsText(S.hulpMelding),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      MeldingHulpScreen(settings: s, replan: replanNow)));
              // "Weer aan" there changes these settings too.
              if (mounted) setState(() {});
            },
          ),
        ],
      );
  }

  /// Kernflow B4 (§4): "Meldingen" on or off, and when: in the morning,
  /// the evening before, or at the moment itself. Both morning and
  /// evening only for whoever had both on before (§7.2).
  List<Widget> _whenChoice({bool noPanels = false}) {
    final on = s.morningNotification || s.eveningNotification;
    final when = s.notifyWhen;
    // Without panels the moment itself is "Nu goedkoop".
    void apply(NotifyWhen w) {
      if (noPanels) {
        if (w == NotifyWhen.moment) {
          s.cheapNowNotification = true;
        } else if (s.notifyWhen == NotifyWhen.moment) {
          s.cheapNowNotification = false;
        }
      }
      s.notifyWhen = w;
    }

    void pick(NotifyWhen w) {
      if (on) {
        setState(() => apply(w));
        save();
      } else {
        enableNotifications(() => apply(w), () {
          s.morningNotification = false;
          s.eveningNotification = false;
          if (noPanels) s.cheapNowNotification = false;
        });
      }
    }

    return [
      SunSwitchTile(
        key: const ValueKey('meldingen_aan'),
        contentPadding: EdgeInsets.zero,
        title: WholeWordsText(S.kanaalDag),
        // Group AL (round 7): what the switch is for, in the words the
        // phone's own notification settings use for this channel; the
        // bare "Dagmelding" said nothing about what comes.
        subtitle: WholeWords(child: Text(S.kanaalDagUitleg,
            key: const ValueKey('meldingen_aan_uitleg'))),
        value: on,
        onChanged: (v) => v
            // GROUP-P (158): back on at the moment chosen before.
            ? pick(s.notifyWhenOn)
            : setState(() {
                if (noPanels && s.notifyWhen == NotifyWhen.moment) {
                  s.cheapNowNotification = false;
                }
                s.messagesOff();
                notifyAnswered(s); // a25fix5 (asks-1)
                save();
              }),
      ),
      if (on) ...[
        const SizedBox(height: 4),
        QuestionText(S.wanneerVraag),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in [
              NotifyWhen.morning,
              NotifyWhen.evening,
              NotifyWhen.moment,
              if (when == NotifyWhen.both) NotifyWhen.both,
            ])
              ChoiceChip(
                key: ValueKey('wanneer_${w.name}'),
                label: Text(switch (w) {
                  NotifyWhen.morning => S.wanneerOchtend,
                  NotifyWhen.evening => S.wanneerAvond,
                  NotifyWhen.moment => S.wanneerMoment,
                  NotifyWhen.both => S.wanneerAllebei,
                }),
                avatar: ChoiceMark(selected: when == w),
                selected: when == w,
                onSelected: (_) => pick(w),
              ),
          ],
        ),
        if (when == NotifyWhen.moment && !noPanels) ...[
          const SizedBox(height: 4),
          Text(S.wanneerMomentUitleg,
              style: Theme.of(context).textTheme.bodySmall),
        ],
        // Without panels the evening is about a cheap night: what the
        // quiet hours do to it (r5-a, review 5, §2.7).
        if (noPanels &&
            (when == NotifyWhen.evening || when == NotifyWhen.both) &&
            s.quietRange != null) ...[
          const SizedBox(height: 4),
          Text(
              quietKeepsNightFree(s)
                  ? S.avondNachtStil(
                      clockHour(s.quietFromHour), clockHour(s.quietToHour))
                  : S.avondNachtBuitenStil(
                      clockHour(s.quietFromHour), clockHour(s.quietToHour)),
              key: const ValueKey('avond_stille_uren'),
              style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 4),
      ],
    ];
  }

  /// Hourly prices are on and the app has prices for the place.
  bool get _hourly =>
      s.dynamicContract && s.offGrid == null && offersDynamicPrices(s);

  /// FLAGS agent (backlog M8): the switch, and with the own price
  /// formula the limit (a list, as the times); without it only the
  /// exchange price under 0, and how to get a limit of one's own.
  List<Widget> _priceAlert() {
    final cur = s.currency;
    final limits = s.allInHere == null || cur == null
        ? null
        : priceAlertLimits[cur];
    final limit = s.priceAlertLimit;
    // EIGEN-PRIJS: with the own Tibber price "no limit" is the own price
    // under 0 (flag_messages.dart), not the exchange price.
    final own = tibberActive(s);
    String label(double? v) => cur == null || (v == null && !own)
        ? S.prijsMeldingNegatief
        : S.prijsMeldingOnder(priceLimitText(cur, v ?? 0));
    return [
      SunSwitchTile(
        key: const ValueKey('prijs_melding'),
        contentPadding: EdgeInsets.zero,
        title: WholeWordsText(S.prijsMeldingSchakelaar),
        subtitle: Text(S.prijsMeldingUitleg),
        value: s.priceAlert,
        onChanged: (v) => setState(() {
          s.priceAlert = v;
          save();
        }),
      ),
      if (s.priceAlert && limits != null)
        ListTile(
          key: const ValueKey('prijs_melding_grens'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.payments_outlined),
          title: WholeWordsText(label(limit)),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () async {
            final picked = await showDialog<(double?,)>(
              context: context,
              animationStyle: stillDialogStyle(context),
              builder: (context) => SimpleDialog(
                title: WholeWordsText(S.prijsMeldingSchakelaar,
                    maxWidth: dialogTitleWidth(context)),
                children: [
                  for (final v in <double?>[null, ...limits])
                    ListTile(
                      key: ValueKey('prijsgrens_${v ?? 'beurs'}'),
                      title: Text(label(v)),
                      trailing: v == limit ? const AppIcon(Icons.check) : null,
                      selected: v == limit,
                      onTap: () => Navigator.pop(context, (v,)),
                    ),
                ],
              ),
            );
            if (picked == null) return;
            setState(() {
              s.priceAlertBelow = picked.$1;
              s.priceAlertCurrency = picked.$1 == null ? null : cur;
            });
            unawaited(save());
          },
        )
      else if (s.priceAlert && !own)
        Padding(
          key: const ValueKey('prijs_melding_beurs'),
          padding: const EdgeInsets.only(bottom: 8),
          // P062-1: the language's own full stop and space (Japanese:
          // 。 and none), not a Latin '. '.
          // A limit of one's own exists only where the app has the field
          // for the own price ([allInCurrencies]); there the field's name.
          child: Text(
              '${S.prijsMeldingNegatief}${S.zinPunt}'
              '${allInCurrencies.contains(cur) ? '${S.zinTussen}${S.prijsMeldingEigenPrijs} (${settingsPath(S.stroomEnPrijs, S.allInTitel)})' : ''}',
              style: Theme.of(context).textTheme.bodySmall),
        ),
    ];
  }

  /// "Stuur een proefmelding" (review 6, §5.1; ui/test_message.dart).
  Future<void> _sendTest() => sendTestMessage(context, s);

  /// The morning message's time from a list: 05:00 to 11:00 in steps of
  /// a quarter, plus the current time when it is another (review 4,
  /// nr. 25).
  Future<TimeOfDay?> _pickMorningTime() {
    final current = TimeOfDay(hour: s.notifyHour, minute: s.notifyMinute);
    return _pickTime(S.tijdOchtendmelding, morningTimeChoices(current),
        current, 'ochtendtijd');
  }

  /// A time from a list of [options], [current] ticked; each row has
  /// the key `'<keyPrefix>_<hour>_<minute>'`.
  Future<TimeOfDay?> _pickTime(String title, List<TimeOfDay> options,
      TimeOfDay current, String keyPrefix) {
    return showDialog<TimeOfDay>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) => SimpleDialog(
        // r5-b (review 5, §2.14): never broken inside a word.
        title: WholeWordsText(title, maxWidth: dialogTitleWidth(context)),
        children: [
          for (final t in options)
            _StartInView(
              when: t == current,
              child: ListTile(
              key: ValueKey('${keyPrefix}_${t.hour}_${t.minute}'),
              title: Text(settingsClock(t.hour, t.minute)),
              trailing: t == current ? const AppIcon(Icons.check) : null,
              selected: t == current,
              onTap: () => Navigator.pop(context, t),
            )),
        ],
      ),
    );
  }
}

/// A row of a long list in a window: the chosen one ([when]) is in view
/// from the first frame, not somewhere under the edge.
class _StartInView extends StatefulWidget {
  final bool when;
  final Widget child;
  const _StartInView({required this.when, required this.child});

  @override
  State<_StartInView> createState() => _StartInViewState();
}

class _StartInViewState extends State<_StartInView> {
  @override
  void initState() {
    super.initState();
    if (!widget.when) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The times the morning message can be set to (review 4, nr. 25, r4-a2):
/// by the quarter, with [current] added in its place when it is another
/// time (set before), so a choice is never lost. Review 6, §5.9 (R3-A):
/// 05:00 to 11:00 (was 06:30 to 09:00): who leaves at 05:30 or works
/// shifts had no fitting time.
List<TimeOfDay> morningTimeChoices(TimeOfDay current) {
  final list = [
    for (var m = 5 * 60; m <= 11 * 60; m += 15)
      TimeOfDay(hour: m ~/ 60, minute: m % 60),
  ];
  if (!list.contains(current)) list.add(current);
  int mins(TimeOfDay t) => t.hour * 60 + t.minute;
  list.sort((a, b) => mins(a).compareTo(mins(b)));
  return list;
}

/// The times the evening message can be set to (review 5, §3.2, r5-f: a
/// list, as the morning): 18:00 to 22:00 by the half hour, with [current]
/// added in its place when it is another time.
List<TimeOfDay> eveningTimeChoices(TimeOfDay current) {
  final list = [
    // P046-5: from the earliest time the text names ("vanaf 16:00").
    for (var m = Settings.eveningEarliestHour * 60; m <= 22 * 60; m += 30)
      TimeOfDay(hour: m ~/ 60, minute: m % 60),
  ];
  if (!list.contains(current)) list.add(current);
  int mins(TimeOfDay t) => t.hour * 60 + t.minute;
  list.sort((a, b) => mins(a).compareTo(mins(b)));
  return list;
}

/// Under the time of the morning message: when the user usually starts
/// something, and one tap to put the message just before it. Only read
/// from the log on this phone, only shown here, never changed by itself.
class UsualStartTip extends StatefulWidget {
  /// The message's time now, in minutes after midnight.
  final int now;
  final ValueChanged<int> onPick;
  const UsualStartTip({super.key, required this.now, required this.onPick});

  @override
  State<UsualStartTip> createState() => _UsualStartTipState();
}

class _UsualStartTipState extends State<UsualStartTip> {
  int? _usual;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final log = await SunLog.load();
      final usual = usualStartMinutes(log.appTaps, utcNow());
      if (mounted && usual != null) setState(() => _usual = usual);
    } catch (_) {
      // Without the log there is no tip.
    }
  }

  @override
  Widget build(BuildContext context) {
    final usual = _usual;
    final better = betterMorningTime(usual, widget.now);
    if (usual == null || better == null) return const SizedBox.shrink();
    // A quarter is as exact as a habit is.
    final about = (usual / 15).round() * 15;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.meldTijdTip(settingsClock(about ~/ 60, about % 60)),
            style: Theme.of(context).textTheme.bodySmall),
        TextButton(
          key: const ValueKey('meldtijd_zet'),
          style: TextButton.styleFrom(
              padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
          onPressed: () => widget.onPick(better),
          child: Text(S.meldTijdZet(
              settingsClock(better ~/ 60, better % 60))),
        ),
      ],
    );
  }
}
