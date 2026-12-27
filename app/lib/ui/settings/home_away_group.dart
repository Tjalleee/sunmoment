/// One group of Settings (lib/ui/settings_screen.dart): "Thuis en weg"
/// (review 5, §7, r5-f). Whether someone is home in the daytime, per
/// weekday, the pause (from Meldingen) and the quiet hours (from
/// Apparaten, only where they do something): what the people do, apart
/// from what the appliances are. Built by the screen's state through
/// [SettingsHost].
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../background/scheduler.dart' show messagesOn;
import '../../config.dart'
    show
        outageWindowsEnabled,
        ownAwakeHoursEnabled,
        quietHalfHoursEnabled,
        secondQuietBlockEnabled,
        weekendHintEnabled;
import '../../core/appliance_spec.dart' show ApplianceId;
import '../../core/place_clock.dart';
import '../../core/price_plan.dart' show priceTimeMatters;
import '../../core/quiet_hours.dart' show kAwakeFromHour, kAwakeUntilHour;
import '../../data/day_prices.dart' show offersDynamicPrices;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../icon_scale.dart';
import '../leave_time.dart';
import '../place_picker.dart';
import '../setup_fields.dart';
import '../today/ask_cards.dart' show eveningHelpsWhenAway;
import '../whole_words.dart';
import 'outage_hours_screen.dart';
import 'settings_group.dart';
import '../app_icon.dart';
import '../theme.dart' show SunMotion, kExpandCurve, kExpandDuration;
import '../choice_mark.dart';
import '../modal_motion.dart';
import '../section_heading.dart';

/// Whether "Niet 's nachts plannen" can do anything for [s]: only where a
/// run is planned on the price (not off-grid), and only where the price
/// says something about the time (cheap hours, hourly prices; r5-a,
/// review 5, §3.6). Elsewhere the switch is not shown.
///
/// Logic cycle 2, round 5: also with panels and a home battery of known
/// size: since cycle 2, round 4 the runs "uit je batterij" keep out of
/// these hours too. With one price all day the switch was hidden there,
/// while one set earlier (on cheap hours) still held for the battery.
///
/// Cycle 3, group G (coordinator, persona 54: a night-shift worker who
/// sleeps by day): the sun plan keeps out of these hours too
/// (core/day_plan.dart), so with panels the switch is always there.
bool quietHoursApply(Settings s) =>
    s.offGrid == null &&
    (s.hasPanels ||
        priceTimeMatters(s,
            hourly: s.dynamicContract && offersDynamicPrices(s)));

/// Whether the hours without power on a schedule can do anything for [s]:
/// where the app plans something around a clock time, or where some are
/// filled in already. Off-grid there is no grid to fail.
bool outageHoursApply(Settings s) =>
    outageWindowsEnabled &&
    s.offGrid == null &&
    (quietHoursApply(s) || s.outages.isNotEmpty);

/// c5pkg6: per Settings screen ([SettingsHost]), the controller and key
/// of "Thuis per weekdag" ([HomeAwayGroup._openWeekSchedule]).
final _weekControllers = Expando<ExpansibleController>();
final _weekTileKeys = Expando<GlobalKey>();

class HomeAwayGroup extends SettingsGroup {
  const HomeAwayGroup(super.host);

  @override
  Widget build() {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final quietLast = s.quietLastDay(today);
    return SettingsGroupCard(
      key: const ValueKey('groep_thuis'),
      icon: Icons.house_outlined,
      title: S.grpThuisWeg,
      summary: _summary(today, quietLast),
      children: [
        // Whether someone is home, as the questions on Today ask it (UX
        // review 3, idea 4).
        SomeoneHomeField(
          someoneHome: s.someoneHome,
          withSun: s.hasPanels || s.offGrid != null,
          // a25fix5 (home-2): while a week schedule rules, neither Ja nor
          // Nee is the answer (as the card on Today).
          varies: s.weekHome != null,
          onChanged: (v) {
            s.openAsks.remove(Settings.askHome);
            // a25fix5 (home-2): with a week schedule a tap is an answer for
            // every day (it clears the schedule below).
            if (v == s.someoneHome && s.weekHome == null) return;
            final back = _change(() {
              s.someoneHome = v;
              // Away in the daytime: plan the washing to be done when
              // someone comes home (17:00 unless changed).
              if (!v) s.homecomingHour ??= 17;
              // r4-m1: an answer for every day replaces the week schedule.
              s.weekHome = null;
            });
            // As in the setup: away all day, so the heads-up the
            // evening before comes on too (with notifications on).
            // a25fix5 (appliances-4): with a timer that reaches that far
            // ([eveningHelpsWhenAway]), as on Today.
            if (!v &&
                s.morningNotification &&
                !s.eveningNotification &&
                eveningHelpsWhenAway(s)) {
              unawaited(eveningOnForAway(
                  what: back == null ? null : S.weekroosterTitel,
                  undo: back));
            }
          },
        ),
        if (!s.someoneHome) ...[
          settingsGap,
          QuestionText(S.thuiskomVraag),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // 20.4.1: an hour outside 15-19 (chosen with "Ander uur…")
              // shows as its own chip.
              for (final h in {
                15, 16, 17, 18, 19,
                ?s.homecomingHour,
              }.toList()
                ..sort())
                ChoiceChip(
                  label: Text(clockHour(h)),
                  avatar: ChoiceMark(selected: s.homecomingHour == h),
                  selected: s.homecomingHour == h,
                  onSelected: (_) => _change(() => s
                    ..homecomingHour = h
                    ..weekHome = null),
                ),
              ActionChip(
                key: const ValueKey('thuiskom_ander'),
                // 14 Dec 2026: an icon where the others have their mark;
                // it opens a picker, so no (empty) choice mark.
                avatar: const AppIcon(Icons.more_time, size: 18),
                label: Text(S.thuiskomAnderUur),
                onPressed: () async {
                  final h = await _pickOtherHour(
                      S.thuiskomVraag, s.homecomingHour);
                  if (h == null || !mounted) return;
                  _change(() => s
                    ..homecomingHour = h
                    ..weekHome = null);
                },
              ),
              ChoiceChip(
                label: Text(S.thuiskomWisselt),
                avatar: ChoiceMark(selected: s.homecomingHour == null),
                selected: s.homecomingHour == null,
                onSelected: (_) => _change(() => s
                  ..homecomingHour = null
                  ..weekHome = null),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(S.thuiskomUitleg,
              style: Theme.of(context).textTheme.bodySmall),
          // c5pkg6 (concurrentie p3-C1): "Nee" counts for Saturday and
          // Sunday too; one line points to the week schedule. Only while
          // there is none; the button opens it and fills in nothing.
          if (weekendHintEnabled && s.weekHome == null) ...[
            // Spacing standard (21 Nov 2026): 4 between muted lines.
            const SizedBox(height: 4),
            Text(
                S.weekendHint(S.weekroosterTitel,
                    droger: s.applianceIds.contains(ApplianceId.dryer.id)),
                key: const ValueKey('weekend_hint'),
                style: Theme.of(context).textTheme.bodySmall),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('weekend_instellen'),
                style: TextButton.styleFrom(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    minimumSize: const Size(48, 48)),
                onPressed: _openWeekSchedule,
                child: Text(S.weekendInstellen),
              ),
            ),
          ],
        ],
        if (leaveTimeMatters(s)) ...[
          const SizedBox(height: 8),
          LeaveTimeHint(
              settings: s,
              onChanged: () {
                setState(() {});
                unawaited(save());
              }),
        ],
        // r4-m1 (review 4, #34): per weekday, only here (not in the start).
        // Spacing standard (21 Nov 2026): not flush under the box above.
        const SizedBox(height: 12),
        _weekHomeFields(),
        const Divider(height: 32),
        // Review 5, §3.5 (r5-c): "Even geen meldingen" and "Ik ben weg"
        // are one pause; it lives here since §7 (r5-f).
        _pauseTile(today, quietLast),
        // "Niet 's nachts plannen" (review 4, #5; review 5, §3.6, §7).
        if (quietHoursApply(s)) ...[
          const Divider(height: 32),
          ..._quietHoursFields(),
        ],
        if (outageHoursApply(s)) _outageTile(),
      ],
    );
  }

  /// The hours without power on a schedule: one quiet row, last in the
  /// group, to a screen of its own.
  Widget _outageTile() => ListTile(
        key: const ValueKey('stroomuitval'),
        contentPadding: EdgeInsets.zero,
        title: WholeWords(child: Text(S.stroomuitvalTitel)),
        subtitle: WholeWords(child: Text(outageHoursSummary(s))),
        trailing: const AppIcon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => OutageHoursScreen(settings: s, save: save)));
          if (mounted) setState(() {});
        },
      );

  /// One answer for every day, saved. Where it wipes a week filled in day
  /// by day, "Ongedaan maken" brings that week back; returned, for a
  /// message that takes that bar's place.
  VoidCallback? _change(VoidCallback apply) {
    final week = s.weekHome;
    final home = s.someoneHome, hour = s.homecomingHour;
    setState(apply);
    // Answered here: Today does not ask it again.
    s.openAsks.remove(Settings.askHome);
    unawaited(save());
    if (week == null || s.weekHome != null) return null;
    void back() => s
      ..weekHome = week
      ..someoneHome = home
      ..homecomingHour = hour;
    settingsChanged(host, S.weekroosterTitel, back);
    return back;
  }

  /// "Overdag niemand thuis · niet 's nachts", or the pause.
  String _summary(DateTime today, DateTime? quietLast) {
    final away = s.awayPeriod(today);
    final h = s.homecomingHour;
    return [
      // Update 2 (low of dims 6, 68): a trip planned ahead is not now:
      // the home rhythm of now, then the trip's dates.
      if (away != null && !away.from.isAfter(today))
        S.wegKort(S.datumKort(away.until))
      else ...[
        s.weekHome != null
            ? S.thuisKortPerDag
            : s.someoneHome
                ? S.thuisKortIemand
                : h != null
                    ? S.thuisKortVanaf(clockHour(h))
                    : S.thuisKortWeg,
        if (quietLast != null) S.pauzeKort(S.datumKort(quietLast)),
        if (away != null)
          S.wegVanTot(S.datumKort(away.from), S.datumKort(away.until)),
      ],
      if (s.quietRange != null && quietHoursApply(s)) S.stilleUrenAanKort,
    ].join(' · ');
  }

  /// c5pkg6 (p3-C1): "Weekend instellen" opens "Thuis per weekdag" and
  /// brings it into view; nothing is filled in.
  void _openWeekSchedule() {
    _weekController.expand();
    final ctx = _weekTileKey.currentContext;
    if (ctx != null) {
      // Animation pass: the heading goes near the top, which does not
      // depend on the tile's final height, so the scroll and the opening
      // run as one motion with the fold's own curve (instant with less
      // motion), as in info_screens.dart and onboarding.dart.
      unawaited(Scrollable.ensureVisible(ctx,
          duration: SunMotion.of(ctx, kExpandDuration),
          curve: kExpandCurve,
          alignment: 0.1));
    }
  }

  /// One controller and key for "Thuis per weekdag" per Settings screen
  /// (this group is rebuilt with every change; the screen's state stays).
  ExpansibleController get _weekController =>
      _weekControllers[host] ??= ExpansibleController();
  GlobalKey get _weekTileKey => _weekTileKeys[host] ??= GlobalKey();

  /// r4-m1 (review 4, #34): "Thuis per weekdag": per weekday at home, or
  /// away and home from a time. Closed until used; without a schedule each
  /// day shows the answer above.
  Widget _weekHomeFields() {
    String label(int e) => e == Settings.homeAllDay
        ? S.weekroosterThuis
        : e == Settings.awayNoHour
            ? S.weekroosterWegWisselt
            : S.weekroosterWegTot(clockHour(e));
    String day(int d) {
      final n = S.weekdagLang(d);
      return n.isEmpty ? n : n[0].toUpperCase() + n.substring(1);
    }
    final weekAnswerStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurface);
    final bigWeekText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Theme(
      key: _weekTileKey,
      // No lines above and below the open tile.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const ValueKey('weekrooster'),
        controller: _weekController,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        leading: const AppIcon(Icons.calendar_view_week_outlined),
        title: WholeWords(child: Text(S.weekroosterTitel)),
        initiallyExpanded: s.weekHome != null,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.weekroosterUitleg,
              style: Theme.of(context).textTheme.bodySmall),
          // u2a11y (dim 64): from the week's first day in the app language.
          // fixer 76: the answer per day is what the user checks: body
          // size in the text colour (the Material default was 11 sp grey),
          // and with large text under the day instead of beside it.
          for (final d in weekdaysInOrder())
            ListTile(
              key: ValueKey('weekrooster_$d'),
              contentPadding: EdgeInsets.zero,
              title: Text(day(d)),
              subtitle: bigWeekText
                  ? Text(label(s.weekHome?[d - 1] ?? s.usualDayHome),
                      style: weekAnswerStyle)
                  : null,
              trailing: bigWeekText
                  ? null
                  : Text(label(s.weekHome?[d - 1] ?? s.usualDayHome),
                      style: weekAnswerStyle),
              onTap: () => _pickDayHome(d, day(d), label),
            ),
          if (s.weekHome != null)
            TextButton(
              key: const ValueKey('weekrooster_gelijk'),
              onPressed: () => _change(() => s.weekHome = null),
              child: Text(S.weekroosterGelijk),
            ),
        ],
      ),
    );
  }

  /// 20.4.1: "Ander uur…" in the day list (not an hour itself).
  static const _otherHour = -100;

  /// 20.4.1: every waking hour, for shift work (14:00, 22:00).
  Future<int?> _pickOtherHour(String title, int? now) =>
      showModalBottomSheet<int>(
        context: context,
        sheetAnimationStyle: stillSheetStyle(context),
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: SectionHeading(child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium)),
                ),
                for (var h = kAwakeFromHour; h <= kAwakeUntilHour; h++)
                  ListTile(
                    key: ValueKey('ander_uur_$h'),
                    title: Text(clockHour(h)),
                    trailing: h == now ? const AppIcon(Icons.check) : null,
                    selected: h == now,
                    onTap: () => Navigator.pop(context, h),
                  ),
              ],
            ),
          ),
        ),
      );

  Future<void> _pickDayHome(
      int weekday, String title, String Function(int) label) async {
    final now = s.weekHome?[weekday - 1] ?? s.usualDayHome;
    final choices = [
      Settings.homeAllDay,
      for (final h in {15, 16, 17, 18, 19, if (now >= 0) now}.toList()..sort())
        h,
      Settings.awayNoHour,
      _otherHour,
    ];
    int? picked = await showModalBottomSheet<int>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: SectionHeading(child: Text(title,
                    style: Theme.of(context).textTheme.titleMedium)),
              ),
              for (final c in choices)
                ListTile(
                  key: c == _otherHour
                      ? const ValueKey('dag_ander_uur')
                      : null,
                  title:
                      Text(c == _otherHour ? S.thuiskomAnderUur : label(c)),
                  trailing: c == now ? const AppIcon(Icons.check) : null,
                  // fixer 76: a screen reader hears the current choice.
                  selected: c == now,
                  onTap: () => Navigator.pop(context, c),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == _otherHour && mounted) {
      picked = await _pickOtherHour(title, now >= 0 ? now : null);
    }
    final choice = picked;
    if (choice == null || !mounted || choice == now) return;
    setState(() {
      final week = s.weekHome ?? List.filled(7, s.usualDayHome);
      week[weekday - 1] = choice;
      s.weekHome = week;
      s.openAsks.remove(Settings.askHome);
    });
    await save();
    // As for "nobody home": a day away gets the heads-up the evening
    // before (with notifications on).
    // a25fix5 (appliances-4): one rule with Today ([eveningHelpsWhenAway]).
    if (picked != Settings.homeAllDay &&
        s.morningNotification &&
        !s.eveningNotification &&
        eveningHelpsWhenAway(s)) {
      unawaited(eveningOnForAway());
    }
  }

  /// Quiet hours: a switch, off by default; on, 22:00–07:00 to start
  /// with, both ends to choose ([Settings.quietRange]). The title stays
  /// the same whatever the hours ("Niet plannen als je slaapt" since
  /// GROUP-F, persona 54: it was "Niet 's nachts plannen", which a
  /// day sleeper did not recognise); the hours are in the line under it
  /// (review 5, §3.2: a title that changed with the values).
  List<Widget> _quietHoursFields() {
    // Logic cycle 2, round 5: the other end's hour cannot be chosen.
    // From 07:00 to 07:00 left the switch on while nothing was kept free
    // ([Settings.quietRange] is null then).
    Widget hour(String label, int value, int other,
            ValueChanged<int> onSelected, String key) =>
        sizedMenu(
          width: scaledMenuWidth(context, 150),
          menu: DropdownMenu<int>(
          key: ValueKey(key),
          expandedInsets: EdgeInsets.zero,
          menuHeight: 300,
          label: Text(label),
          initialSelection: value,
          trailingIcon: menuArrow(context),
          selectedTrailingIcon: menuArrow(context, open: true),
          dropdownMenuEntries: [
            for (var h = 0; h < 24; h++)
              DropdownMenuEntry(
                  value: h, label: clockHour(h), enabled: h != other),
          ],
          onSelected: (h) {
            if (h == null || h == other) return;
            setState(() => onSelected(h));
            save();
          },
        ));
    // [kQuietHalfHours]: the same dropdown in half hours, the value in
    // minutes of the day.
    String clock(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60));
    Widget halfHour(String label, int value, int other,
            void Function(int h, int m) onSelected, String key) =>
        sizedMenu(
          width: scaledMenuWidth(context, 150),
          menu: DropdownMenu<int>(
          key: ValueKey(key),
          expandedInsets: EdgeInsets.zero,
          menuHeight: 300,
          label: Text(label),
          initialSelection: value,
          trailingIcon: menuArrow(context),
          selectedTrailingIcon: menuArrow(context, open: true),
          dropdownMenuEntries: [
            for (var m = 0; m < 24 * 60; m += 30)
              DropdownMenuEntry(
                  value: m, label: clock(m), enabled: m != other),
          ],
          onSelected: (m) {
            if (m == null || m == other) return;
            setState(() => onSelected(m ~/ 60, m % 60));
            save();
          },
        ));
    final half = quietHalfHoursEnabled;
    final from = s.quietFromHour * 60 + (half ? s.quietFromMinute : 0);
    final to = s.quietToHour * 60 + (half ? s.quietToMinute : 0);
    return [
      SunSwitchTile(
        key: const ValueKey('stille_uren'),
        contentPadding: EdgeInsets.zero,
        title: WholeWords(child: Text(S.stilleUrenTitel)),
        // r5-a (review 5, §3.6): the car charges at night anyway.
        subtitle: WholeWords(child: Text([
          keepRanges(S.stilleUrenTijden(clock(from), clock(to))),
          S.stilleUrenUitleg,
          if (s.evPhases > 0) S.stilleUrenAuto,
        ].join(S.zinTussen))),
        value: s.quietHours,
        onChanged: (v) {
          setState(() {
            s.quietHours = v;
            // Equal ends from an older version: the usual night instead.
            if (v && from == to) {
              s
                ..quietFromHour = Settings.defaultQuietFromHour
                ..quietToHour = Settings.defaultQuietToHour
                ..quietFromMinute = 0
                ..quietToMinute = 0;
            }
          });
          save();
        },
      ),
      if (s.quietHours) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: half
              ? [
                  halfHour(S.stilleUrenVan, from, to, (h, m) {
                    s
                      ..quietFromHour = h
                      ..quietFromMinute = m;
                  }, 'stille_uren_van'),
                  halfHour(S.stilleUrenTot, to, from, (h, m) {
                    s
                      ..quietToHour = h
                      ..quietToMinute = m;
                  }, 'stille_uren_tot'),
                ]
              : [
                  hour(S.stilleUrenVan, s.quietFromHour, s.quietToHour,
                      (h) => s.quietFromHour = h, 'stille_uren_van'),
                  hour(S.stilleUrenTot, s.quietToHour, s.quietFromHour,
                      (h) => s.quietToHour = h, 'stille_uren_tot'),
                ],
        ),
      ],
      // [kSecondQuietBlock]: a midday rest beside the night.
      if (secondQuietBlockEnabled) ...[
        SunSwitchTile(
          key: const ValueKey('stille_uren_2'),
          contentPadding: EdgeInsets.zero,
          title: Text(S.stilleUren2Titel),
          subtitle: WholeWords(
              child: Text(keepRanges(S.stilleUrenTijden(
                  clockHour(s.quiet2FromHour), clockHour(s.quiet2ToHour))))),
          value: s.quiet2,
          onChanged: (v) {
            setState(() => s.quiet2 = v);
            save();
          },
        ),
        if (s.quiet2) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              hour(S.stilleUrenVan, s.quiet2FromHour, s.quiet2ToHour,
                  (h) => s.quiet2FromHour = h, 'stille_uren_2_van'),
              hour(S.stilleUrenTot, s.quiet2ToHour, s.quiet2FromHour,
                  (h) => s.quiet2ToHour = h, 'stille_uren_2_tot'),
            ],
          ),
        ],
      ],
      // [kOwnAwakeHours]: when hand starts and the dryer may begin.
      // [setAwakeHours] takes at least 8 hours within one day; a choice
      // it does not take is not offered.
      if (ownAwakeHoursEnabled) ...[
        const SizedBox(height: 12),
        SectionHeading(child: Text(S.wakkerUrenTitel, style: Theme.of(context).textTheme.titleSmall)),
        Text(S.regelWakker(
            clockHour(s.awakeFromHour), clockHour(s.awakeUntilHour))),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            awake(S.stilleUrenVan, s.awakeFromHour, 0, 23,
                (h) => s.setAwake(h, s.awakeUntilHour), 'wakker_van'),
            awake(S.stilleUrenTot, s.awakeUntilHour, 1, 24,
                (h) => s.setAwake(s.awakeFromHour, h), 'wakker_tot'),
          ],
        ),
      ],
    ];
  }

  /// One end of the own awake hours, [lo] to [hi] (24: midnight); an
  /// hour that leaves less than 8 hours with the other end is not offered.
  Widget awake(String label, int value, int lo, int hi,
          ValueChanged<int> onSelected, String key) =>
      sizedMenu(
        width: scaledMenuWidth(context, 150),
        menu: DropdownMenu<int>(
        key: ValueKey(key),
        expandedInsets: EdgeInsets.zero,
        menuHeight: 300,
        label: Text(label),
        initialSelection: value,
        trailingIcon: menuArrow(context),
        selectedTrailingIcon: menuArrow(context, open: true),
        dropdownMenuEntries: [
          for (var h = lo; h <= hi; h++)
            DropdownMenuEntry(
                value: h,
                label: clockHour(h),
                enabled: lo == 0
                    ? s.awakeUntilHour - h >= 8
                    : h - s.awakeFromHour >= 8),
        ],
        onSelected: (h) {
          if (h == null) return;
          setState(() => onSelected(h));
          save();
        },
      ));

  /// Review 5, §3.5 (r5-c): one pause for "Even geen meldingen" (r4-a,
  /// [Settings.quietUntil]: no messages; the plan and the widget stay)
  /// and "Ik ben weg" (r4-m1, review 4 #42, [Settings.awayFrom] and
  /// [Settings.awayUntil]: also no plan, no week proposal and no widget
  /// runs). The stored fields stay as they were, so an older app reads
  /// either; the sheet picks one by the box "Ook geen plan en widget".
  /// Both are app-wide (data/profiles.dart, `appWideFields`): a pause is
  /// about the person, not about a house. "Weer aan" ends both.
  Widget _pauseTile(DateTime today, DateTime? quietLast) {
    final away = s.awayPeriod(today);
    Future<void> end() async {
      setState(() => s
        ..quietUntil = null
        ..awayFrom = null
        ..awayUntil = null);
      await save();
      // Update 2 (u2settings, D8): the messages come back now, not only
      // once Settings closes.
      await replanNow();
    }

    // Review 6, §1.24 (R6-D2): with large letters the icon and the arrow
    // left the words so little room that German broke inside a word ("Be /
    // nachrichtigungen"): then the words get the row's full width.
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (away != null) {
      return ListTile(
        key: const ValueKey('weg'),
        contentPadding: EdgeInsets.zero,
        leading: big ? null : const AppIcon(Icons.luggage_outlined),
        title: Text(S.pauzeSamenTitel),
        subtitle: Text(S.wegVanTot(
            S.datumMetDag(away.from), S.datumMetDag(away.until))),
        trailing: TextButton(
          key: const ValueKey('weg_terug'),
          onPressed: end,
          // Update 2 (low of dim 68): a trip that has not started is
          // called off, not "back".
          child: Text(away.from.isAfter(today) ? S.annuleren : S.wegTerug),
        ),
      );
    }
    if (quietLast != null) {
      return ListTile(
        key: const ValueKey('pauze'),
        contentPadding: EdgeInsets.zero,
        leading:
            big ? null : const AppIcon(Icons.notifications_paused_outlined),
        title: Text(S.pauzeSamenTitel),
        subtitle: Text(S.pauzeTot(S.datumMetDag(quietLast))),
        trailing: TextButton(
          onPressed: end,
          child: Text(S.pauzeWeerAan),
        ),
      );
    }
    return ListTile(
      key: const ValueKey('pauze'),
      contentPadding: EdgeInsets.zero,
      leading: big ? null : const AppIcon(Icons.notifications_paused_outlined),
      title: WholeWords(child: Text(S.pauzeSamenTitel)),
      subtitle: WholeWords(child: Text(S.pauzeSamenUitleg)),
      trailing: big ? null : const AppIcon(Icons.chevron_right),
      onTap: _pickPause,
    );
  }

  /// The pause: 3 days, a week, two weeks or dates of its own, and
  /// whether the plan and the widget rest too. Without the box it stores
  /// the last quiet day (the messages come back by themselves); with it,
  /// the first and last day away (from today, or a range of dates up to
  /// 90 days ahead). Without any message on, the box starts ticked: then
  /// a pause of the messages alone would change nothing.
  Future<void> _pickPause() async {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    DateTime plus(int days) =>
        DateTime(today.year, today.month, today.day + days);
    // Update 2 (low of dim 25): "on" as the scheduler reads it.
    final anyOn = messagesOn(s);
    var alsoPlan = !anyOn;
    final picked = await showModalBottomSheet<(Object, bool)>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      isScrollControlled: true,
      // Edge to edge: a tall sheet stops below the status bar.
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: SectionHeading(child: Text(S.pauzeSamenTitel,
                      style: Theme.of(context).textTheme.titleMedium)),
                ),
                CheckboxListTile(
                  key: const ValueKey('pauze_ook_plan'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  controlAffinity: ListTileControlAffinity.leading,
                  checkboxScaleFactor: ScaledControl.scaleOf(context),
                  value: alsoPlan,
                  title: Text(S.pauzeOokPlan),
                  onChanged: (v) => setSheet(() => alsoPlan = v ?? false),
                ),
                for (final (label, days) in [
                  (S.pauze3Dagen, 3),
                  (S.pauzeWeek, 7),
                  (S.pauze2Weken, 14),
                ])
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    title: Text(label),
                    subtitle: Text(alsoPlan
                        ? S.wegVanTot(S.datumMetDag(today),
                            S.datumMetDag(Settings.pauseLastDay(today, days)))
                        : S.pauzeTot(S.datumMetDag(
                            Settings.pauseLastDay(today, days)))),
                    onTap: () => Navigator.pop(context, (days, alsoPlan)),
                  ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: const AppIcon(Icons.event_outlined),
                  title: Text(S.pauzeDatum),
                  onTap: () => Navigator.pop(context, ('date', alsoPlan)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final (choice, plan) = picked;
    var from = today;
    DateTime? last;
    if (choice is int) {
      // u1plan: "3 dagen" is today and the next two (the last day counts).
      last = Settings.pauseLastDay(today, choice);
    } else if (plan) {
      final range = await showDateRangePicker(
        // The screen's context, guarded by its mounted ([SettingsHost]).
        // ignore: use_build_context_synchronously
        context: context,
        firstDate: today,
        lastDate: plus(90),
        helpText: S.pauzeSamenTitel,
      );
      if (range == null) return;
      from = range.start;
      last = range.end;
    } else {
      last = await showStillDatePicker(
        // The screen's context, guarded by its mounted ([SettingsHost]).
        // ignore: use_build_context_synchronously
        context: context,
        // Update 2 (low of dim 35): as "1 week" above (the last day
        // counts), not a day longer.
        initialDate: Settings.pauseLastDay(today, 7),
        firstDate: plus(1),
        lastDate: plus(60),
        helpText: S.pauzeSamenTitel,
      );
    }
    if (last == null || !mounted) return;
    final until = last;
    setState(() {
      if (plan) {
        s
          ..quietUntil = null
          ..awayFrom = isoDay(from)
          ..awayUntil = isoDay(until);
      } else {
        s
          ..quietUntil = isoDay(until)
          ..awayFrom = null
          ..awayUntil = null;
      }
    });
    await save();
    // Update 2 (u2settings, D8): quiet at once (tonight's message, the
    // ones set ahead), also when Home is pressed next.
    await replanNow();
  }
}
