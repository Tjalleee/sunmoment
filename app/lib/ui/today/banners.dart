// Small notes above and around the plan, and the error view.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/age_signal.dart';
import '../../config.dart';
import '../../core/place_clock.dart';
import '../../data/brightsky.dart'
    show kPhoneClockNote, kPhoneClockOff, phoneClockSkew;
import '../../data/countries.dart';
import '../../data/settings.dart';
import '../../feedback/feedback_kind.dart';
import '../../feedback/feedback_screen.dart';
import '../../l10n/strings.dart';
import '../whole_words.dart';
import 'note_box.dart';
import '../info_screens.dart' show WeetjesScreen;
import '../sky_art.dart';
import '../theme.dart';
import '../icon_scale.dart';
import '../app_icon.dart';
import '../retry_button.dart';
import '../section_heading.dart';

/// "07:00" for today, "gisteren 07:00" for yesterday, else the weekday
/// within a week (a usable world pack can be up to 72 h old (maxPackAge),
/// so it can be several days back), else the date.
String sinceLabel(DateTime local) {
  final now = placeNow();
  if (sameDate(local, now)) return hhmm(local);
  if (sameDate(local, DateTime(now.year, now.month, now.day - 1))) {
    return S.gisterenOm(hhmm(local));
  }
  // Logic cycle 2, round 4: a week or more back, the weekday alone would
  // read as this week ("laatst gezien maandag" of a month ago). Logic
  // cycle 2, round 5: a later day (the phone's clock was set back after
  // the moment) read as a day of the past week: the date then too.
  // update7 (tz): by the date fields ([daysBetween]), not as moments: a
  // town's wall time ([placeFields]) against the phone's midnight was
  // off by the zones' difference (Kiritimati phone, Dutch roof: last
  // Monday read "maandag").
  // Batch 22.16.1: another year's moment shows its year.
  if (local.year != now.year) {
    return '${S.datumMetJaar(local)} ${hhmm(local)}';
  }
  final age = daysBetween(local, now);
  if (age >= 7 || age < 1) {
    return '${S.datumMetDag(local)} ${hhmm(local)}';
  }
  return '${S.weekdagLang(local.weekday)} ${hhmm(local)}';
}

/// "laatst gezien 14:02" of a linked device ([LiveService.lastSeen], a
/// UTC moment): with "gisteren", the weekday or the date when it is not
/// today on the town's clock ([sinceLabel]). Logic cycle 2, round 4: the
/// time alone read as today when the app had been open for days.
String seenLabel(DateTime utc) => sinceLabel(placeFields(utc));

/// Only for the store screenshots
/// (test_screenshots/store_screenshots_test.dart): true leaves the line
/// out. A store image stays for months; a line about a date ("Vanaf
/// 1 januari …", before: "nog 49 dagen") would be wrong by then.
bool salderingLineHidden = false;

/// "Salderen stopt op 1 januari (nog 67 dagen)": a plain line; a tap
/// opens the facts (Weetjes), where the end of net metering is explained.
class SalderingLine extends StatelessWidget {
  /// The local day net metering ends ([Country.nettingEnds]).
  final DateTime end;
  final Settings settings;

  /// At the foot of the screen, months ahead: a small centred text button
  /// with the info icon, as the app's other links.
  final bool quiet;
  const SalderingLine(
      {super.key, required this.end, required this.settings, this.quiet = false});

  @override
  Widget build(BuildContext context) {
    final now = placeNow();
    if (!now.isBefore(end) || salderingLineHidden) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    void open() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => WeetjesScreen(
            country: settings.country,
            region: settings.region,
            offGrid: settings.offGrid != null)));
    // R3-C (review 6, §7.3, Z-17, UI-13): one shape (the row with the
    // arrow) and calm words, without the countdown: "Vanaf 1 januari
    // krijg je minder voor stroom die je teruglevert. Dan helpt deze app
    // je het meest." Before: a blue link months ahead, a row in the last
    // 30 days, and "(nog 50 dagen)" that read as an alarm.
    // A tappable row is read as a button, as elsewhere (extras.dart).
    return Semantics(
      button: factsEnabled,
      child: InkWell(
      key: const ValueKey('saldering_link'),
      borderRadius: BorderRadius.circular(SunRadii.s),
      // Kernflow §7.1: the facts are out of sight for 1.0 ([kFacts]):
      // then a plain line.
      onTap: factsEnabled ? open : null,
      child: ConstrainedBox(
        // A tap target of at least 48 dp.
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            // P015-5: with large text the sentence gets the icon's room.
            if (MediaQuery.textScalerOf(context).scale(1) <= 1.3) ...[
              AppIcon(Icons.info_outline,
                  size: scaledIconSize(context, 20),
                  color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
            ],
            Expanded(
              // As much room above several lines as in every other card.
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(S.salderingStraks(end),
                    style: theme.textTheme.bodyMedium),
              ),
            ),
            if (factsEnabled)
              AppIcon(Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
      ),
    );
  }
}

/// Where "Begrepen" on [NettingSoonCard] is kept: the end date it was
/// for.
const nettingSoonKey = 'netting_soon_seen_v1';

/// Kernflow round A, A3 (§3.6, §7.1): the end of net metering was a line
/// on Today every day; it is one message in the one box, in the last
/// thirty days, closed with "Begrepen".
class NettingSoonCard extends StatefulWidget {
  final DateTime end;
  final Settings settings;
  const NettingSoonCard({super.key, required this.end, required this.settings});

  /// Not closed yet for this [end]; reads only.
  static Future<bool> due(DateTime end) async {
    if (salderingLineHidden) return false;
    try {
      return await SharedPreferencesAsync().getString(nettingSoonKey) !=
          isoDay(end);
    } catch (_) {
      return true;
    }
  }

  @override
  State<NettingSoonCard> createState() => _NettingSoonCardState();
}

class _NettingSoonCardState extends State<NettingSoonCard> {
  bool _closed = false;

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('saldering_bericht'),
      // Spacing standard (21 Nov 2026): 12 below, as every card.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SalderingLine(end: widget.end, settings: widget.settings),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const ValueKey('saldering_begrepen'),
                onPressed: () {
                  setState(() => _closed = true);
                  SharedPreferencesAsync()
                      .setString(nettingSoonKey, isoDay(widget.end))
                      .catchError((Object _) {});
                },
                child: Text(S.begrepen),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// update 3 (u3today): the phone's clock is clearly off: more than
/// [kPhoneClockNote] (from there on it counts as wrong) from the clock of
/// the weather server that answered last ([phoneClockSkew]). Then the
/// times the app shows ("Start rond 13:00", a timer in hours) do not
/// match the real time, and a skew of a day or more also costs the
/// forecast. [skew]: for tests; null reads [phoneClockSkew].
bool phoneClockWrong([Duration? skew]) {
  final off = skew ?? phoneClockSkew;
  return off != null && off.abs() > kPhoneClockNote;
}

/// Group AB (round 5): the phone's clock is so far off ([kPhoneClockOff])
/// that the weather servers' forecast is refused (data/brightsky.dart,
/// data/world_weather.dart): no new forecast comes by itself then.
bool phoneClockRefuses(Duration? skew) =>
    skew != null && skew.abs() > kPhoneClockOff;

/// update 3 (u3today): "De klok van je telefoon staat niet goed …", one
/// calm note in the form of the other bars, while [phoneClockWrong].
class PhoneClockBanner extends StatelessWidget {
  const PhoneClockBanner({super.key});

  @override
  // Review (Dec 2026): announced by a screen reader when it appears.
  Widget build(BuildContext context) => Semantics(
      liveRegion: true,
      container: true,
      child: InfoBanner(
          key: const ValueKey('klok_balk'),
          icon: Icons.schedule,
          text: S.telefoonKlokFout));
}

class StaleBanner extends StatelessWidget {
  final DateTime since;
  final bool online;

  /// Review (Dec 2026): offline, a "Opnieuw proberen" button next to the
  /// pull-down hint, for TalkBack/VoiceOver and switch access.
  final FutureOr<void> Function()? onRetry;

  /// For tests: the phone's clock skew; null reads [phoneClockSkew].
  final Duration? clockSkew;
  const StaleBanner(
      {super.key,
      required this.since,
      this.online = false,
      this.onRetry,
      this.clockSkew});

  @override
  // Review 975 (weather freshness): it appears when a refresh fails, so
  // a screen reader announces it, as it does the loading view.
  Widget build(BuildContext context) => Semantics(
      liveRegion: true,
      container: true,
      child: InfoBanner(
      icon: online ? Icons.history : Icons.cloud_off,
      text: online
          // Review (Dec 2026, ronde 3): online, what it means and that
          // refreshing is not needed, so no one keeps pulling.
          // Group AB (round 5): not "nothing to do, it comes by itself"
          // while the weather servers refuse the forecast for the phone's
          // clock ([phoneClockRefuses]): it does not come until the clock
          // is set right, as the clock note above says.
          ? (phoneClockRefuses(clockSkew ?? phoneClockSkew)
              ? S.verouderdeVerwachting(sinceLabel(placeFields(since)))
              : S.zinnen(
                  S.verouderdeVerwachting(sinceLabel(placeFields(since))),
                  S.verouderdOnlineVervolg))
          // Batch UI (P035-0): offline, the way on, as on the typical
          // day's note.
          : S.zinnen(S.verouderdeData(sinceLabel(placeFields(since))),
              S.trekOmlaag),
      action: online || onRetry == null ? null : S.opnieuw,
      onAction: online ? null : onRetry));
}

/// A quiet one-line note above the plan.
class InfoBanner extends StatelessWidget {
  final IconData icon;
  final String text;

  /// R8 #9: one optional button under the text.
  final String? action;
  /// One that gives a future back (trying again) shows it is busy.
  final FutureOr<void> Function()? onAction;

  /// P028-3 (open findings, 30 Nov 2026): a second button under the first
  /// ([kAwayFromZone]: "Ik ben een paar dagen weg…").
  final String? action2;
  final VoidCallback? onAction2;
  const InfoBanner(
      {super.key,
      required this.icon,
      required this.text,
      this.action,
      this.onAction,
      this.action2,
      this.onAction2});

  @override
  Widget build(BuildContext context) {
    // R3-D (review 6, §3.24): the note form (flat, a thin edge), not a
    // card: nothing to do here.
    return Padding(
      // Spacing standard (21 Nov 2026): no air of its own; Today puts 12
      // under each note.
      padding: EdgeInsets.zero,
      child: DecoratedBox(
        decoration: noteBox(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          // The icon on the first line, not halfway down the text and its
          // buttons.
          child: IconLine(
                size: 18,
                fill: true,
                style: Theme.of(context).textTheme.bodySmall,
                icon: (size) => AppIcon(icon, size: size),
                child: action == null
                    ? Text(text,
                        style: Theme.of(context).textTheme.bodySmall)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WholeWords(child: Text(text,
                              style: Theme.of(context).textTheme.bodySmall)),
                          RetryButton(
                              buttonKey: const ValueKey('meld_toch_thuistijd'),
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(48, 48)),
                              onPressed: onAction,
                              label: action!),
                          if (action2 != null)
                            TextButton(
                                key: const ValueKey('banner_actie_2'),
                                style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(48, 48)),
                                onPressed: onAction2,
                                child: Text(action2!,
                                    textAlign: TextAlign.start)),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}

/// Review 6, §3.7 (R6-D2): "Meldingen stil t/m do 19 nov." with "Weer
/// aan", on top as the other banners: who gets no message sees why, in
/// normal letters, with the way back.
class PauseBanner extends StatelessWidget {
  final String text;
  final VoidCallback onResume;
  const PauseBanner({super.key, required this.text, required this.onResume});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('pauze_balk'),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        // Alignment round (30 Nov 2026): 16 at the start, as the other
        // cards; "Weer aan" on a line of its own starts under the icon.
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineIcon(
                      AppIcon(Icons.notifications_paused_outlined,
                          size: scaledIconSize(context, 20)),
                      theme.textTheme.bodyLarge),
                  const SizedBox(width: 8),
                  Flexible(
                    child: WholeWords(child: Text(text,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w600))),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const ValueKey('pauze_weer_aan'),
              style: startEdgeLink(),
              onPressed: onResume,
              child: Text(S.pauzeWeerAan),
            ),
          ],
        ),
      ),
    );
  }
}

/// No forecast and nothing kept: a small grey day's card that says so,
/// with one way forward.
class ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = SkyTones.of(SkyMood.grey, theme.brightness);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: [
        // Review (Dec 2026): after "Vandaag wordt geladen" a screen
        // reader also hears that it failed.
        Semantics(
          key: const ValueKey('fout_kaart'),
          liveRegion: true,
          container: true,
          child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: tones.gradient,
            borderRadius: BorderRadius.circular(SunRadii.l),
            border: Border.all(color: tones.edge),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        // u2today (D43): a failed fetch never comes here
                        // (the kept forecast or a typical day instead):
                        // no "check your internet" for a fault on the
                        // phone itself.
                        child: SectionHeading(child: Text(S.crashKaartTitel,
                            style: theme.textTheme.titleLarge)),
                      ),
                    ),
                    const SkyArt(mood: SkyMood.grey, size: 56),
                  ],
                ),
                const SizedBox(height: 8),
                Text(S.planNietGemaakt,
                    key: const ValueKey('plan_niet_gemaakt'),
                    style: theme.textTheme.bodyLarge),
                // R3-D (review 6, §2.13): nothing entered is lost.
                // update 4 (u4infra, a50 #43): without "zodra er weer
                // internet is" (this card is not about the internet).
                const SizedBox(height: 8),
                Text(S.instellingenBewaard,
                    key: const ValueKey('instellingen_bewaard'),
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const AppIcon(Icons.refresh),
                  label: Text(S.opnieuw),
                ),
                // update 4 (u4infra, a50 #43): when it keeps failing, a
                // way to tell us (the report Today offers only once a plan
                // is shown), as the crash card does.
                const SizedBox(height: 4),
                NotUnderThirteen(child: TextButton.icon(
                  key: const ValueKey('fout_rapport'),
                  icon: const AppIcon(Icons.mail_outline),
                  label: Text(S.crashKaartKnop),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const FeedbackScreen(
                              initialKind: FeedbackKind.fout))),
                )),
              ],
            ),
          ),
        ),
        ),
      ],
    );
  }
}

/// The first load: the shape of the day's card, softly, instead of a bare
/// spinner.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = SkyTones.of(SkyMood.mixed, theme.brightness);
    final block = theme.colorScheme.onSurface.withValues(alpha: 0.08);
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
              color: block,
              borderRadius: BorderRadius.circular(SunRadii.xs)),
        );
    // update 4 (a50 #36): a screen reader hears that the day is loading,
    // not silence; the skeleton itself stays hidden from it.
    return Semantics(
      key: const ValueKey('vandaag_laden'),
      label: S.vandaagLaden,
      liveRegion: true,
      container: true,
      child: ExcludeSemantics(
      child: ListView(
        // Animation pass: the same padding, date line and tab size as
        // the page that replaces it (_page in today.dart), so the day's
        // card does not jump down when the forecast arrives.
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          // Where the date line will be.
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: bar(160, 16))),
          // Where Vandaag | Morgen will be: at most 360 dp, at the start,
          // as high as the real button.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: bar(
                  double.infinity,
                  (24 * MediaQuery.textScalerOf(context).scale(1) + 16)
                      .clamp(40.0, 96.0)),
            ),
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: tones.gradient,
              borderRadius: BorderRadius.circular(SunRadii.l),
              border: Border.all(color: tones.edge),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(140, 22),
                  const SizedBox(height: 16),
                  bar(110, 14),
                  const SizedBox(height: 12),
                  bar(220, 40),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 76,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final h in const [
                          .1, .25, .45, .65, .8, .9, .85, .7, .5, .3, .12
                        ])
                          Expanded(
                            child: FractionallySizedBox(
                              widthFactor: 0.62,
                              heightFactor: h,
                              alignment: Alignment.bottomCenter,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: block,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
