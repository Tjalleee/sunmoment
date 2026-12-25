import 'dart:async' show unawaited;

import 'package:flutter/material.dart';

import '../config.dart' show rekenregelsScopedEnabled, rekenregelsUrl;
import '../data/settings.dart' show Settings;
import '../l10n/strings.dart';
import 'icon_scale.dart';
import 'info_screens.dart' show PrivacyScreen;
import 'app_icon.dart';
import 'modal_motion.dart';
import 'open_link.dart';
import 'settings_screen.dart' show SettingsSpot, openSettingsAt;

// "Waarom dit moment?" and "Zo rekenen we" (internal notes
// iedereen-besparen.md §0b): behind one tap, so Today stays calm. The
// lines come from the screen that shows the figure (the same numbers);
// this file only lays them out: plain sentences, sums left to right also
// in Arabic and Hebrew, and the sources with the way to all of them.

/// [s] without direction marks (isolates, LRM/RLM, ALM): a sum is shown
/// left to right as a whole, and marks around its amounts (Arabic, Hebrew)
/// would only reorder its brackets.
String plainLtr(String s) =>
    s.replaceAll(RegExp('[\u2066-\u2069\u200E\u200F\u061C\u202A-\u202E]'), '');

/// One line of an explanation: a sentence, or a sum ([sum]: kept left to
/// right, in tabular figures, so "0,65 kWh × €0,31 = €0,20" reads the same
/// in every language).
class WhyLine {
  final String text;
  final bool sum;
  final bool strong;

  /// P052-4 (open findings, 30 Nov 2026): a small section title inside
  /// the sheet ("Zo rekenen we", "Het hele plan"), a header for a screen
  /// reader, as "Bronnen".
  final bool heading;

  /// For a line a test looks up (the plan's figure, 'plan_kwh').
  final Key? key;

  /// The line tells an assumption of the app: "Aanpassen" under it opens
  /// the place in Settings where it can be put right.
  final ({Settings settings, SettingsSpot spot})? fix;
  const WhyLine(this.text,
      {this.sum = false, this.strong = false, this.key, this.fix})
      : heading = false;
  const WhyLine.sum(this.text, {this.strong = false})
      : sum = true,
        heading = false,
        fix = null,
        key = null;
  const WhyLine.heading(this.text, {this.key})
      : sum = false,
        strong = false,
        fix = null,
        heading = true;
}

/// What an explanation sheet shows: its lines, then (small) what is
/// uncertain, then where the figures come from.
class Why {
  final String title;
  final List<WhyLine> lines;

  /// "Schatting …": how sure the figures are.
  final List<String> uncertain;

  /// Where the figures come from, in plain words.
  final List<String> sources;

  /// A-23 (cluster epsilon, [rekenregelsScopedEnabled]): the sheet's maths
  /// is in the public package (app/tool/export_rekenregels.sh: the sun
  /// model and the planner's own sun). Only then, with the switch on, the
  /// sheet ends with "De rekenregels zijn openbaar"; prices, money and
  /// the battery are not in the package.
  final bool inPackage;
  const Why(
      {required this.title,
      required this.lines,
      this.uncertain = const [],
      this.sources = const [],
      this.inPackage = false});
}

/// Opens [why] as a bottom sheet.
Future<void> showWhy(BuildContext context, Why why) =>
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      isScrollControlled: true,
      // Edge to edge: a tall sheet stops below the status bar.
      useSafeArea: true,
      builder: (context) => WhySheet(why: why),
    );

/// The sheet's content (also for tests and screenshots).
class WhySheet extends StatelessWidget {
  final Why why;
  const WhySheet({super.key, required this.why});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final body = theme.textTheme.bodyLarge;
    Widget line(WhyLine l) {
      if (l.heading) {
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(l.text,
                key: l.key, style: theme.textTheme.titleSmall),
          ),
        );
      }
      final style = l.strong
          ? body?.copyWith(fontWeight: FontWeight.w600)
          : body;
      if (l.fix case final fix?) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.text, key: l.key, style: style),
              TextButton.icon(
                key: ValueKey('waarom_aanpassen_${fix.spot.name}'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: AppIcon(Icons.settings_outlined,
                    size: scaledIconSize(context, 18)),
                label: Text(S.voorstelAanpassen),
                onPressed: () {
                  // The sheet's figures are of before the change: it goes.
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  unawaited(openSettingsAt(
                      navigator.context, fix.settings, fix.spot));
                },
              ),
            ],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: l.sum
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(plainLtr(l.text),
                    textDirection: TextDirection.ltr,
                    style: style?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
              )
            : Text(l.text, key: l.key, style: style),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('waarom_blad'),
        padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Improvement round of 24 December 2026 (group A): a visible
            // way to close the sheet beside its title. Before, only the
            // drag handle, a swipe down or a tap above the sheet closed
            // it, which not everyone finds; the words are Flutter's own
            // in every language ("Sluiten").
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      header: true,
                      child:
                          Text(why.title, style: theme.textTheme.titleLarge),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('sluit_waarom_blad'),
                  tooltip:
                      MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const AppIcon(Icons.close),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final l in why.lines) line(l),
            for (final u in why.uncertain)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(u,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
              ),
            if (why.sources.isNotEmpty) ...[
              // Spacing standard (21 Nov 2026): a section title, 24 above
              // (12 + the line's 12).
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(S.bronnenKop, style: theme.textTheme.titleSmall),
              ),
              const SizedBox(height: 8),
              for (final src in why.sources)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(src,
                      style:
                          theme.textTheme.bodyMedium?.copyWith(color: muted)),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('alle_bronnen'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: AppIcon(Icons.menu_book_outlined, size: scaledIconSize(context, 18)),
                  label: Text(S.alleBronnen),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => PrivacyScreen(
                              languageCode:
                                  appLanguage.value.languageCode,
                              siteCode: appLanguage.value.siteCode))),
                ),
              ),
            ],
            // r4-pub: every sheet ends with the way to the maths itself;
            // A-23 (kRekenregelsScoped): only where that maths is public.
            if (!rekenregelsScopedEnabled || why.inPackage)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('rekenregels_openbaar'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: AppIcon(Icons.open_in_new, size: scaledIconSize(context, 18)),
                label: Text(S.rekenregelsOpenbaar),
                onPressed: () => openOrCopy(context, rekenregelsUrl),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Waarom?": a small text button under a run (one per advice). [label]
/// is what a screen reader says ("Wasmachine: waarom dit moment?").
class WhyButton extends StatelessWidget {
  final String label;
  final Why Function() why;
  const WhyButton({super.key, required this.label, required this.why});

  @override
  Widget build(BuildContext context) => Semantics(
        // Owner items 17 Nov (emulator, uiautomator): without container a
        // lone button merged into its card ("Weinig zon … Waarom? …" as
        // one node); a button is its own node.
        container: true,
        label: label,
        button: true,
        // Cycle 2, round 6: excludeSemantics drops the button's own tap
        // action; without onTap a screen reader cannot press it.
        onTap: () => showWhy(context, why()),
        excludeSemantics: true,
        child: TextButton.icon(
          style: TextButton.styleFrom(
              // R3-D (review 6, §3.26): starts where the text starts.
              padding: const EdgeInsetsDirectional.only(end: 8),
              // Cycle 2, round 6: narrow, but 48 dp high to tap (compact
              // made the tap area 40 dp).
              visualDensity: const VisualDensity(horizontal: -2)),
          icon: AppIcon(Icons.help_outline, size: scaledIconSize(context, 18)),
          label: Text(S.waarom),
          onPressed: () => showWhy(context, why()),
        ),
      );
}

/// A small (i) after a figure: "Zo rekenen we".
class SumInfoButton extends StatelessWidget {
  final Why Function() why;
  const SumInfoButton({super.key, required this.why});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: S.zoRekenenWe,
        icon: AppIcon(Icons.info_outline,
            size: scaledIconSize(context, 20),
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        onPressed: () => showWhy(context, why()),
      );
}
