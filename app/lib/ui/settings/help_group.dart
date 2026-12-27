/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs (the
/// settings and [SettingsEdit]), no longer built through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../../data/age_signal.dart';
import '../announce.dart' show barTime;
import '../../config.dart';
import '../../feedback/feedback_screen.dart';
import '../../feedback/system.dart';
import '../../l10n/strings.dart';
import '../info_screens.dart';
import '../assumptions_screen.dart';
import '../faq_screen.dart';
import '../timer_help.dart';
import '../../data/settings.dart';
import '../whole_words.dart';
import '../content_width.dart';
import 'settings_group.dart';
import '../app_icon.dart';
import '../open_link.dart';
import '../section_heading.dart';

class HelpGroup extends StatelessWidget {
  const HelpGroup({super.key, required this.s, this.replan, this.onChanged});

  /// The settings shown.
  final Settings s;

  /// Group AL (round 7): how "Melding komt niet?" plans again after its
  /// "Weer aan" (Settings' own replan); null: the morning run itself.
  final Future<void> Function()? replan;

  /// Group AL (round 7): called when "Melding komt niet?" closes: its
  /// "Weer aan" may have changed [s], which the screen then shows.
  final VoidCallback? onChanged;

  /// Help: facts, feedback, privacy.
  @override
  Widget build(BuildContext context) => SettingsGroupCard(
      key: const ValueKey('groep7'),
      icon: Icons.help_outline,
      title: S.grpHulp,
      children: [
        // Review 6, §1.24 (R6-D2): the rows' titles never break inside a
        // word with large letters ("Beveiligingsprobleem?").
        // Review 6, §4.4 (R6-D1): how to set a timer on the machine, to
        // read again at any time.
        ListTile(
          key: const ValueKey('timer_hulp_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.timer_outlined),
          title: WholeWordsText(S.timerHulpTitel),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => openTimerHelp(context),
        ),
        // R5-B (user test, 8): a real list of questions and answers
        // (the site's help page), above the message form. P051-4
        // (kernflow §6, item 6): right under the timer help, the two rows
        // most people need first.
        ListTile(
          key: const ValueKey('faq_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.quiz_outlined),
          title: WholeWordsText(S.faqTitel),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                  builder: (_) => FaqScreen(country: s.country))),
        ),
        // Group AL (round 7): "Melding komt niet?" here too, where help
        // is looked for (the help pages point to it); it stood only in
        // "Meldingen en thuis".
        ListTile(
          key: const ValueKey('hulp_melding_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.notifications_off_outlined),
          title: WholeWordsText(S.hulpMelding),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () async {
            await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    MeldingHulpScreen(settings: s, replan: replan)));
            onChanged?.call();
          },
        ),
        // Kernflow §7.1: the facts are out of sight for 1.0 ([kFacts]).
        if (factsEnabled)
        ListTile(
          key: const ValueKey('weetjes_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.lightbulb_outline),
          title: WholeWordsText(S.weetjesTitel(s.country)),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => WeetjesScreen(
                  country: s.country,
                  region: s.region,
                  offGrid: s.offGrid != null))),
        ),
        // R3-B (review 6, §10.1, E-48): every assumption in one list.
        ListTile(
          key: const ValueKey('aannames_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.calculate_outlined),
          title: WholeWordsText(S.aannamesTitel),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) =>
                  AssumptionsScreen(settings: s, onChanged: onChanged))),
        ),
        // Review 6, §15.2 (R3-E): the words of the trade, each in one
        // sentence.
        ListTile(
          key: const ValueKey('woordenlijst_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.menu_book_outlined),
          title: WholeWordsText(S.woordenlijstTitel),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const GlossaryScreen())),
        ),
        NotUnderThirteen(child: ListTile(
          key: const ValueKey('bericht_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.chat_bubble_outline),
          title: WholeWordsText(S.feedbackTitel),
          // Next to "Veelgestelde vragen" the name alone reads as a second
          // page of answers; it opens a message to us.
          subtitle: Text(S.feedbackRij),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FeedbackScreen())),
        )),
        // A security problem (Cyber Resilience Act, art. 14 and 13(17);
        // internal notes, M6): the support mail with
        // the subject the terms ask for.
        ListTile(
          key: const ValueKey('beveiliging'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.security_outlined),
          title: WholeWordsText(S.beveiligingMail),
          // update 4 (u4infra, a50 #47): the address itself, so it can be
          // found without a mail app (as on the feedback screen).
          subtitle: supportEmail.isEmpty
              ? null
              : Text(S.feedbackNaar(supportEmail),
                  key: const ValueKey('beveiliging_adres')),
          trailing: const AppIcon(Icons.open_in_new),
          onTap: () => _mailSecurity(context),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.privacy_tip_outlined),
          title: WholeWordsText(S.privacyBronnen),
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) =>
                  PrivacyScreen(
                      languageCode: s.language.languageCode,
                      siteCode: s.language.siteCode,
                      // Group Z (round 5): the country on this screen,
                      // not a second read of the stored settings.
                      country: s.country))),
        ),
        // The terms of use on the privacy site; hidden without one, like
        // the privacy statement. Dutch has its own translation, French once
        // kFrenchLegalOnline is on.
        if (privacySiteUrl.isNotEmpty)
          Semantics(
            onTapHint: S.opentInBrowser,
            child: ListTile(
              key: const ValueKey('voorwaarden'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.gavel_outlined),
              title: WholeWordsText(S.voorwaarden),
              trailing: const AppIcon(Icons.open_in_new),
              onTap: () => openOrCopy(context, 
                  termsUrl(
                      dutch: s.language == AppLanguage.nl,
                      french: s.language == AppLanguage.fr)),
            ),
          ),
        // P074-2: the accessibility statement (EN 301 549, 12.1.1), also
        // about the app, with how to report a problem.
        if (privacySiteUrl.isNotEmpty)
          Semantics(
            onTapHint: S.opentInBrowser,
            child: ListTile(
              key: const ValueKey('toegankelijkheid'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.accessibility_new),
              title: WholeWordsText(S.toegankelijkheid),
              trailing: const AppIcon(Icons.open_in_new),
              onTap: () => openOrCopy(context, 
                  accessibilityUrl(dutch: s.language == AppLanguage.nl)),
            ),
          ),
      ],
    );

  /// "Beveiligingsprobleem? Mail ons.": the mail app with the support
  /// address and the subject "Security"; without a mail app the address
  /// and the subject are copied, as for feedback.
  Future<void> _mailSecurity(BuildContext context) async {
    const subject = 'SunMoment – Security';
    final shared = await SystemChannel.share(
      subject: subject,
      text: '',
      email: supportEmail.isEmpty ? null : supportEmail,
    );
    if (shared || !context.mounted) return;
    // update 4 (u4infra, a50 #47): the address goes along with the
    // subject, so the copied text says where to send it.
    await Clipboard.setData(ClipboardData(
        text: supportEmail.isEmpty ? subject : '$supportEmail\n$subject'));
    if (context.mounted) {
      showSettingsMessage(ScaffoldMessenger.of(context),
          SnackBar(
            duration: barTime(S.feedbackGeenApp),
            content: Text(S.feedbackGeenApp)));
    }
  }
}

/// Review 6, §15.2 (R3-E): "Woordenlijst": salderen, terugleverkosten, Wp
/// and kWp, omvormer, capaciteitstarief and dynamisch contract, each with
/// one plain sentence. General meanings only: no amounts and no dates.
/// P018-6: the text can be selected and copied, so a reader can paste a
/// hard sentence into a translator.
class GlossaryScreen extends StatelessWidget {
  const GlossaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.woordenlijstTitel))),
      body: SelectionArea(
        child: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            for (final (word, meaning) in S.woordenlijst)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Group Y (round 5): each word a heading, so a
                      // screen reader jumps from word to word (it read
                      // word and meaning as one long block).
                      SectionHeading(
                          child: WholeWords(child: Text(word, style: theme.textTheme.titleMedium))),
                      const SizedBox(height: 2),
                      WholeWords(child: Text(meaning, style: theme.textTheme.bodyLarge)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}
