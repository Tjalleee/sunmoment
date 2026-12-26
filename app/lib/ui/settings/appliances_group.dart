/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../config.dart';
import '../../core/appliance_spec.dart';
import '../../core/day_plan.dart' show TimerKind;
import '../../core/habits.dart';
import '../../core/place_clock.dart';
import '../../core/small_devices.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../setup_fields.dart';
import '../custom_appliance_screen.dart';
import '../whole_words.dart';
import 'settings_group.dart';
import 'epsilon_fields.dart' show MachineNotesSection;
import '../app_icon.dart';
import '../icon_scale.dart' show ScaledControl;
import '../announce.dart' show announce, keepBarOf;
import '../bar_action.dart';

class AppliancesGroup extends SettingsGroup {
  const AppliancesGroup(super.host);

  /// The appliances, their timers (the details of each under its own
  /// "Meer details"), the own appliances and how often each runs a week.
  /// Who is home and the quiet hours moved to "Thuis en weg" (review 5,
  /// §7, r5-f: home_away_group.dart).
  @override
  Widget build() => SettingsGroupCard(
      key: const ValueKey('groep3'),
      icon: Icons.local_laundry_service_outlined,
      title: S.grpApparaten,
      summary: _applianceSummary(),
      children: [
        QuestionText(s.hasPanels ? S.stap3Titel : S.apparatenVraag),
        for (final id in ApplianceSpec.builtInIds)
          ApplianceBox(
            id: id,
            value: s.applianceIds.contains(id),
            onChanged: (v) {
              s.openAsks.remove(Settings.askAppliances);
              setState(() =>
                  v ? s.applianceIds.add(id) : s.applianceIds.remove(id));
              save();
            },
          ),
        // Each appliance's timer under its own name.
        ApplianceTimerFields(
            s: s,
            set: (change) async => _setTimers(change),
            gap: 24,
            foldDetails: true,
            // c5pkg6 (p3-A): "Alleen als er iemand thuis is".
            onAttended: (id, on) {
              setState(() => id == ApplianceId.dryer.id
                  ? s.dryerMayRunAway = !on
                  : on
                      ? s.setAwayAnswer(id, false)
                      : s.attendedOnly.remove(id));
              save();
            },
            onAway: (id, yes) {
              setState(() => s.setAwayAnswer(id, yes));
              save();
            },
            // A-15 (cluster gamma, kReadyBy): "Klaar vóór …".
            onReadyBy: (id, minutes) {
              setState(() => minutes == null
                  ? s.readyBy.remove(id)
                  : s.readyBy[id] = minutes);
              save();
            }),
        // The user's own appliances.
        const Divider(height: 48),
        for (final c in s.customAppliances)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.power_outlined),
            title: Text(c.name),
            subtitle: Text(S.eigenSamenvatting(c.watt, c.minutes)),
            trailing: const AppIcon(Icons.edit_outlined),
            onTap: () async {
              final r = await editCustomAppliance(context,
                  appliance: c, isNew: false);
              if (!mounted || !context.mounted || r == null) return;
              final removed = isRemoved(r);
              final messenger = ScaffoldMessenger.of(context);
              // Fixer 16: by its id, not the index from before the edit
              // screen (an undo of an earlier removal may have moved it).
              final at =
                  s.customAppliances.indexWhere((x) => x.id == c.id);
              if (at < 0) return;
              setState(() {
                if (removed) {
                  // Its number is never given again (the sun log
                  // keeps its days).
                  s.retireCustomApplianceId(
                      s.customAppliances[at].id);
                  s.customAppliances.removeAt(at);
                } else if (r is CustomAppliance) {
                  s.customAppliances[at] = r;
                }
              });
              unawaited(save());
              // One tap removed it: one tap brings it back.
              if (removed) {
                // Gone with the screen: Today has no undo (fixer 16:
                // through showSettingsUndo, so Settings closing hides it).
                showSettingsUndo(messenger, SnackBar(
                  persist: keepBarOf(messenger),
                  // Group C, angle 25: ten seconds, not the default four.
                  duration: const Duration(seconds: 10),
                  content: Text(S.apparaatWeg),
                  action: BarAction(
                    label: S.ongedaanMaken,
                    onPressed: () {
                      if (!mounted ||
                          s.customAppliances.length >=
                              Settings.maxCustomAppliances ||
                          s.customAppliances.any((x) => x.id == c.id)) {
                        return;
                      }
                      setState(() => s.customAppliances.insert(
                          at.clamp(0, s.customAppliances.length), c));
                      save();
                    },
                  ),
                ));
              }
            },
          ),
        // Adding sits right under the own appliances.
        // Spacing standard (21 Nov 2026): none right under the line.
        if (s.customAppliances.isNotEmpty) const SizedBox(height: 4),
        if (s.customAppliances.length < Settings.maxCustomAppliances)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              icon: const AppIcon(Icons.add),
              label: Text(S.eigenApparaatToevoegen),
              onPressed: () async {
                final r = await editCustomAppliance(context,
                    appliance: CustomAppliance(
                        id: s.newCustomApplianceId(), name: ''),
                    isNew: true);
                if (!mounted || r is! CustomAppliance) return;
                setState(() => s.customAppliances.add(r));
                unawaited(save());
              },
            ),
          ),
        // 9 December 2026: "Kleine apparaten", charged on the sun. For a
        // roof and a balcony set alike; Today names the ones the panels
        // give enough for, and when. Not asked where Today leaves that
        // line out (the hour does not matter for the bill); the stored
        // choice stays.
        if (s.hasPanels &&
            s.offGrid == null &&
            !s.timingQuiet &&
            !s.planOnPriceOnly) ...[
          const Divider(height: 48),
          ..._smallDeviceFields(),
        ],
        // Cluster epsilon (N16, kMachineNotes): a note line per machine,
        // shown in "Bij de machine".
        if (machineNotesEnabled && s.toAppliances().isNotEmpty) ...[
          const Divider(height: 48),
          MachineNotesSection(
              settings: s,
              onChanged: () {
                setState(() {});
                save();
              }),
        ],
        // Review 9 #1 (R9B): the counts only feed the week proposal; with
        // it off the question does nothing, so it is not asked (the
        // stored numbers stay). The wash habit is gone (review 14 #8).
        if (s.toAppliances().isNotEmpty && weekProposalOnTodayEnabled) ...[
          const Divider(height: 48),
          ..._perWeekFields(),
        ],
      ],
    );

  /// The question "Wat laad je graag op met zonnestroom?" and a box per
  /// [SmallDevice], each with what its charger draws, about.
  List<Widget> _smallDeviceFields() => [
        QuestionText(S.kleineApparatenVraag),
        const SizedBox(height: 4),
        Text(S.kleineApparatenUitleg,
            key: const ValueKey('kleine_apparaten_uitleg'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        for (final d in SmallDevice.values)
          CheckboxListTile(
            key: ValueKey('klein_${d.id}'),
            contentPadding: EdgeInsets.zero,
            checkboxScaleFactor: ScaledControl.scaleOf(context),
            title: WholeWords(child: Text(S.kleinApparaat(d.id))),
            subtitle: WholeWords(
                child: Text(S.kleinApparaatWatt(d.lowW, d.highW))),
            value: s.smallDevices.contains(d.id),
            onChanged: (v) {
              setState(() => v == true
                  ? s.smallDevices.add(d.id)
                  : s.smallDevices.remove(d.id));
              save();
            },
          ),
      ];

  /// A timer answered here counts as answered: the question under the
  /// plan on Today does not come back.
  void _setTimers(void Function() apply) {
    // Fixer 15 (review 42): a change under "Meer details" (programme
    // length, kWh per run, dryer type) is no answer to the timer
    // question: it does not confirm the guessed timer.
    List<Object?> details() => [
          s.washerProgramMinutes, s.dishwasherProgramMinutes,
          s.dryerProgramMinutes, s.washerRunKwh, s.dishwasherRunKwh,
          s.dryerRunKwh,
          // Step and reach sit under "Meer details" too; the reach has
          // its own timerReachConfirmed.
          s.washerTimerStepMinutes, s.dishwasherTimerStepMinutes,
          s.dryerTimerStepMinutes, s.timerMaxAheadHours,
          s.dishwasherMaxAheadHours, s.dryerMaxAheadHours,
        ];
    final before = details();
    setState(() {
      apply();
      final after = details();
      if (List.generate(before.length, (i) => before[i] == after[i])
          .contains(false)) {
        return;
      }
      s.timersConfirmed = true;
      // Kernflow B2: a timer picked here replaces "Weet ik niet".
      final kinds = {for (final a in s.toAppliances()) a.id: a.timerKind};
      s.timerUnknownIds.removeWhere((id) => kinds[id] != TimerKind.none);
    });
    save();
  }

  /// "Hoe vaak per week?" for the weekly proposal on Today
  /// ([Settings.runsPerWeek]): what the user set, else what the sun log
  /// taught, else the usual number. Only a changed number is stored.
  List<Widget> _perWeekFields() {
    final now = placeNow();
    final habits = weeklyHabits(logEntries,
        DateTime(now.year, now.month, now.day),
        [for (final a in s.toAppliances()) a.id], s.runsPerWeek);
    void set(String id, int v) {
      setState(() => s.runsPerWeek[id] = v);
      save();
      // fixer 76: a tap on − or + speaks the new number (a number the
      // user set: zero is "niet"), as the ValueStepper on Today does.
      announce(context,
          S.veld(_applianceName(id), v == 0 ? S.nietPerWeek : '$v×'));
    }

    final valueStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()]);
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    List<Widget> stepper(Habit h) => [
          IconButton(
            icon: const AppIcon(Icons.remove_circle_outline),
            // Review 6, §14.7 (R3-E): a sentence, not "−1".
            tooltip: S.keerMinderPerWeek(_applianceName(h.applianceId)),
            onPressed:
                h.perWeek > 0 ? () => set(h.applianceId, h.perWeek - 1) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40),
            // R5-B (user test): "niet" only for a number the user set
            // to zero; without any number yet (the dryer, an own
            // appliance) a dash, explained under the question.
            // Spoken with the appliance's name, not a bare "–" or "3×".
            child: Text(
                h.perWeek == 0
                    ? (h.source == HabitSource.user ? S.nietPerWeek : '–')
                    : '${h.perWeek}×',
                semanticsLabel: h.perWeek == 0 && h.source != HabitSource.user
                    ? _applianceName(h.applianceId)
                    : S.veld(_applianceName(h.applianceId),
                        h.perWeek == 0 ? S.nietPerWeek : '${h.perWeek}×'),
                textAlign: TextAlign.center, style: valueStyle),
          ),
          IconButton(
            icon: const AppIcon(Icons.add_circle_outline),
            tooltip: S.keerMeerPerWeek(_applianceName(h.applianceId)),
            onPressed:
                h.perWeek < 7 ? () => set(h.applianceId, h.perWeek + 1) : null,
          ),
        ];
    return [
      QuestionText(S.hoeVaakPerWeek),
      const SizedBox(height: 4),
      // R5-B (user test): what the counts do, and what the dash means.
      Text(S.perWeekUitleg,
          key: const ValueKey('per_week_uitleg'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 4),
      // A short row per appliance: the name, then − value +.
      // Review 6, §1.24 (R6-D2): with large letters the name stands above
      // the − value +, at the full width ("Waschmaschi / ne" broke inside
      // the word next to the buttons).
      for (final h in habits.values)
        if (big)
          Padding(
            key: ValueKey('per_week_${h.applianceId}'),
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWordsText(_applianceName(h.applianceId)),
                Row(children: stepper(h)),
              ],
            ),
          )
        else
          Row(
            key: ValueKey('per_week_${h.applianceId}'),
            children: [
              Expanded(child: Text(_applianceName(h.applianceId))),
              ...stepper(h),
            ],
          ),
    ];
  }

  String _applianceName(String id) =>
      s.customAppliances.where((c) => c.id == id).firstOrNull?.name ??
      S.applianceName(id);

  String _applianceSummary() {
    final names = [
      for (final id in ApplianceSpec.builtInIds)
        if (s.applianceIds.contains(id)) S.applianceName(id),
      for (final c in s.customAppliances) c.name,
    ];
    return names.isEmpty ? S.geenApparatenKort : S.joinNames(names);
  }
}
