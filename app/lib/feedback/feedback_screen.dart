import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../ui/theme.dart';
import '../core/place_clock.dart';
import '../ui/whole_words.dart';
import 'error_log.dart' show recentErrors;
import 'diagnostics.dart';
import 'feedback_kind.dart';
import 'help_improve.dart';
import 'morning_why.dart';
import 'screen_trail.dart';
import 'copy_instead.dart';
import 'system.dart';
import '../ui/content_width.dart';
import '../ui/choice_mark.dart';
import '../ui/icon_scale.dart';
import '../ui/setup_fields.dart' show ChipText;
import '../ui/app_icon.dart';
import '../ui/open_link.dart';
import '../ui/section_heading.dart';
import '../ui/announce.dart';

/// "Feedback & hulp": no account and no server. The message is composed
/// here and handed to the user's own mail or messaging app.
/// How long the feedback screen waits for the technical block.
const diagnosticsTimeout = Duration(seconds: 10);

class FeedbackScreen extends StatefulWidget {
  final FeedbackKind initialKind;

  /// The screens opened before this one, newest last ([ScreenTrail]);
  /// sent along with "Deze zin klopt niet". Null: the app's own trail.
  final List<String>? screens;

  /// Masterplan R3: a message to start with ("Regel plug-at klopt niet."),
  /// from "Klopt dit niet?" on the rules screen. The user can change it.
  final String? initialMessage;
  const FeedbackScreen(
      {super.key,
      this.initialKind = FeedbackKind.fout,
      this.screens,
      this.initialMessage});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  late FeedbackKind _kind = widget.initialKind;
  final _message = TextEditingController();
  /// Review 1000 (privacy by default, art. 25 GDPR): the technical block
  /// starts on only for a problem report, where it helps to fix it; for an
  /// idea, a sentence or something else it starts off. Once the user flips
  /// the switch, picking another kind no longer changes it.
  late bool _withTech = _techByDefault(widget.initialKind);
  bool _techTouched = false;

  static bool _techByDefault(FeedbackKind k) =>
      k == FeedbackKind.fout || k == FeedbackKind.melding;
  late Future<Diagnostics> _diagnostics = _collect();

  /// A platform channel that never answers must not keep Send and Copy
  /// off for good: after [diagnosticsTimeout] the block counts as not
  /// read, and the app's last errors take its place (as on any failure).
  static Future<Diagnostics> _collect() =>
      collectDiagnostics().timeout(diagnosticsTimeout);

  /// Where "Deze zin klopt niet" came from: the screens before this one.
  late final List<String> _screens = widget.screens ??
      ScreenTrail.app.recent(except: '$FeedbackScreen');

  @override
  void initState() {
    super.initState();
    if (_kind == FeedbackKind.zin) _message.text = S.feedbackZinSjabloon;
    if (_kind == FeedbackKind.idee) _message.text = S.feedbackIdeeSjabloon;
    if (widget.initialMessage case final m?) _message.text = m;
    _message.addListener(_onMessage);
    unawaited(_loadErrors());
  }

  /// "Deze zin klopt niet": the language and the screens, in plain
  /// technical words (as the diagnostics), sent with the technical block.
  String get _sentenceContext =>
      'language: ${appLanguage.value.name}'
      '${_screens.isEmpty ? '' : ' · screens: ${_screens.join(' > ')}'}';

  /// Review: an empty message, or a template left as it was, says
  /// nothing; Send and Copy wait until the user wrote something.
  bool get _hasMessage {
    final text = _message.text.trim();
    return text.isNotEmpty &&
        text != S.feedbackZinSjabloon.trim() &&
        text != S.feedbackIdeeSjabloon.trim();
  }

  bool _hadMessage = false;

  void _onMessage() {
    if (_hasMessage != _hadMessage && mounted) {
      setState(() => _hadMessage = _hasMessage);
    }
  }

  void _pick(FeedbackKind k) {
    setState(() {
      _kind = k;
      if (!_techTouched) _withTech = _techByDefault(k);
      // An empty message gets the two questions to fill in; a message
      // the user wrote is never touched.
      // Review 6, §22.9 (R3-F): an idea starts with four lines to tick,
      // so the owner can count what is asked for most. The same rule: only
      // in an empty message, and taken away again when left untouched.
      final text = _message.text.trim();
      final untouched = text.isEmpty ||
          text == S.feedbackZinSjabloon.trim() ||
          text == S.feedbackIdeeSjabloon.trim();
      if (!untouched) return;
      if (k == FeedbackKind.zin) {
        _message.text = S.feedbackZinSjabloon;
      } else if (k == FeedbackKind.idee) {
        _message.text = S.feedbackIdeeSjabloon;
      } else {
        _message.clear();
      }
    });
  }

  @override
  void dispose() {
    _message.removeListener(_onMessage);
    _message.dispose();
    super.dispose();
  }

  /// a25fix7 (privacy-1): the technical block exactly as the screen shows
  /// it, or null when none is shown. When it could not be read ([failed]),
  /// the app's last errors (C40), once they are loaded and shown in its
  /// place; nothing goes along that the user did not see.
  String? _techText(Diagnostics? d, {required bool failed}) {
    if (!_withTech) return null;
    // Privacy review: the language and screens of "Deze zin klopt niet"
    // go with the technical block, so the switch covers them and the
    // user sees them before sending.
    final ctx = _kind == FeedbackKind.zin ? '$_sentenceContext\n' : '';
    if (d != null) return '$ctx${diagnosticsText(d)}';
    final errors = _errors;
    if (failed && errors != null && errors.isNotEmpty) {
      return '$ctx${errors.join('\n')}';
    }
    return ctx.isEmpty ? null : ctx.trim();
  }

  String _compose(Diagnostics? d, {required bool failed}) {
    final parts = [
      _message.text.trim(),
      ?_techText(d, failed: failed),
    ].where((p) => p.isNotEmpty);
    return parts.join('\n\n');
  }

  String get _subject => 'SunMoment – ${S.feedbackSoort(_kind)}';

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  /// C40 (update 1, u1house): the app's last errors, for when the
  /// technical block could not be read. a25fix7 (privacy-1): loaded once
  /// and shown on the screen before they can be sent ([_techText]).
  List<String>? _errors;

  Future<void> _loadErrors() async {
    List<String> errors;
    try {
      errors = await recentErrors();
    } catch (_) {
      errors = const [];
    }
    if (mounted) setState(() => _errors = errors);
  }

  Future<void> _send(String text) async {
    final shared = await SystemChannel.share(
      subject: _subject,
      text: text,
      email: supportEmail.isEmpty ? null : supportEmail,
    );
    if (shared || !mounted) return;
    await offerCopyInstead(context, '$_subject\n\n$text');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.feedbackTitel))),
      body: ContentWidth(child: FutureBuilder<Diagnostics>(
        future: _diagnostics,
        builder: (context, snap) {
          final d = snap.data;
          final failed = snap.hasError;
          // a25fix7 (privacy-1): also not before the errors that take the
          // block's place are loaded and on the screen.
          final waiting = _withTech &&
              (snap.connectionState != ConnectionState.done ||
                  (failed && _errors == null));
          final tech = _techText(d, failed: failed);
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              Text(S.feedbackUitleg),
              // Visible, so it can also be copied into any mail app.
              if (supportEmail.isNotEmpty) ...[
                const SizedBox(height: 4),
                // Group Y (round 5): a long press selects it; one line
                // of text was a 20 dp tap target (48 asked).
                ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: SelectableText(S.feedbackNaar(supportEmail))),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in FeedbackKind.values)
                    ChoiceChip(
                      // The check mark too: the choice does not hang on
                      // the colour alone, as in every other row of chips.
                      label: ChipText(S.feedbackSoort(k)),
                      avatar: ChoiceMark(selected: _kind == k),
                      selected: _kind == k,
                      onSelected: (_) => _pick(k),
                    ),
                ],
              ),
              if (_kind == FeedbackKind.zin) ...[
                const SizedBox(height: 12),
                Text(S.feedbackZinUitleg),
                const SizedBox(height: 4),
                // What goes along, visible before it is sent.
                // Group Y (round 5): at least 48 dp to long-press, as
                // every tap target (one line was 20 dp).
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: SelectableText(_sentenceContext,
                      key: const ValueKey('zin_context'),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFamily: 'monospace',
                          fontFamilyFallback: monospaceFallback)),
                ),
              ],
              if (_kind == FeedbackKind.melding) ...[
                const SizedBox(height: 12),
                NotificationCheckCard(
                  diagnostics: d,
                  failed: snap.hasError,
                  onRecheck: () => setState(() {
                    _diagnostics = _collect();
                  }),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _message,
                minLines: 3,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: S.feedbackBericht,
                ),
              ),
              SunSwitchTile(
                contentPadding: EdgeInsets.zero,
                title: WholeWords(child: Text(S.feedbackTechInfo)),
                subtitle: WholeWords(child: Text(S.feedbackTechUitleg)),
                value: _withTech,
                onChanged: (v) => setState(() {
                  _withTech = v;
                  _techTouched = true;
                }),
              ),
              if (tech != null)
                Container(
                  key: const ValueKey('feedback_tech'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(SunRadii.m),
                  ),
                  child: SelectableText(
                    tech,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      fontFamilyFallback: monospaceFallback,
                    ),
                  ),
                ),
              // Review: when the phone's facts could not be read and no
              // errors take their place, the block is empty; say so
              // instead of leaving the switch on with nothing under it.
              if (tech == null && _withTech && failed && !waiting)
                Text(S.checkGetallenFout,
                    key: const ValueKey('feedback_tech_mislukt')),
              const SizedBox(height: 20),
              // Sending is the one main action: wide. Copying is the way
              // out when no app can send it.
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                icon: const AppIcon(Icons.send),
                label: Text(S.feedbackVersturen),
                // C40: not before the technical block it promises is read.
                onPressed: waiting || !_hasMessage
                    ? null
                    : () => _send(_compose(d, failed: failed)),
              ),
              // 14 Dec 2026: why the button is grey, as "Vul eerst een
              // naam in" under "Opslaan" for an own appliance.
              if (!waiting && !_hasMessage)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(S.feedbackEerstBericht,
                      key: const ValueKey('feedback_eerst_bericht'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              const SizedBox(height: 4),
              // Alignment round (30 Nov 2026): at the text edge, not
              // centred under the wide button.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: startEdgeLink(),
                  icon: const AppIcon(Icons.copy),
                  label: Text(S.feedbackKopieer),
                  onPressed: waiting || !_hasMessage
                      ? null
                      : () async {
                    await _copy(
                        '$_subject\n\n${_compose(d, failed: failed)}');
                    // Group J (v2): said on an iPhone too.
                    if (context.mounted) {
                      showSaidBar(ScaffoldMessenger.of(context),
                          S.feedbackGekopieerd);
                    }
                  },
                ),
              ),
              const Divider(height: 32),
              // A few numbers the user reads first, then sends from their
              // own mail app; nothing automatic (review-4 #19).
              ListTile(
                key: const ValueKey('help_verbeteren'),
                contentPadding: EdgeInsets.zero,
                // R3-D (review 6, §3.16): not the overview's icon.
                leading: const AppIcon(Icons.fact_check_outlined),
                title: Text(S.helpVerbeterenTitel),
                subtitle: Text(S.helpVerbeterenKort),
                trailing: const AppIcon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const HelpImproveScreen())),
              ),
              // R13B (review 13 #4): not on iOS. There it can only ask
              // StoreKit, which often shows nothing (at most 3 times a
              // year, never in TestFlight); back with the App Store link
              // once the app's Apple ID is known.
              if (defaultTargetPlatform != TargetPlatform.iOS)
                // Group Z (round 5): it leaves the app (the store), and a
                // phone without the store app gets the store's web page,
                // or its address copied, instead of a tap that does
                // nothing.
                ListTile(
                  key: const ValueKey('beoordeel'),
                  contentPadding: EdgeInsets.zero,
                  leading: const AppIcon(Icons.star_outline),
                  title: Text(S.beoordeel),
                  trailing: const AppIcon(Icons.open_in_new),
                  onTap: () => rateInStore(context),
                ),
            ],
          );
        },
      )),
    );
  }
}

/// Group Z (round 5): "Beoordeel SunMoment". The store app's page; when
/// that does not open (no Play Store on the phone, a work profile), the
/// web page of the listing ([playStoreUrl]) through [openOrCopy], which
/// copies the address when no browser opens it either.
Future<void> rateInStore(BuildContext context,
    {Future<bool> Function() open = SystemChannel.openStoreListing}) async {
  if (await open()) return;
  if (context.mounted) await openOrCopy(context, playStoreUrl);
}

/// The notification self-check ("Melding komt niet?"): the one thing that
/// stops the morning notification now, with one button that fixes it where
/// Android allows, and below it one reason per day.
class NotificationCheckCard extends StatelessWidget {
  final Diagnostics? diagnostics;
  final VoidCallback? onRecheck;

  /// "Weer aan" for "Even geen meldingen". Only a screen that holds the
  /// live settings can do that; without it the pause has no button.
  final VoidCallback? onResume;

  /// Opens Settings at the messages, or at "SunMoment volledig". As
  /// [onResume]: only a screen with the live settings can.
  final VoidCallback? onOpenMessages;
  final VoidCallback? onOpenFull;

  /// GROUP-Y (angle 242): the check itself failed (the phone's facts
  /// could not be read): one calm sentence instead of a bar that runs
  /// for ever; "Opnieuw proberen" stands next to the title.
  final bool failed;

  /// vertrouwen1 N4 (kNotificationChecklist): one fold-out under the
  /// problem with every check ([notificationChecklist]). Only "Melding
  /// komt niet?" sets it.
  final bool showAllChecks;
  const NotificationCheckCard(
      {super.key,
      this.diagnostics,
      this.onRecheck,
      this.onResume,
      this.onOpenMessages,
      this.onOpenFull,
      this.failed = false,
      this.showAllChecks = false});

  @override
  Widget build(BuildContext context) {
    final d = diagnostics;
    final theme = Theme.of(context);
    final sun = SunColors.of(context);
    final problem =
        d == null ? null : notificationProblem(d, nowUtc: utcNow());
    final fix = problem?.fix;
    final (String, VoidCallback)? button = switch (fix) {
      NotificationFix.resume =>
        onResume == null ? null : (S.pauzeWeerAan, onResume!),
      NotificationFix.notifications => (
          S.fixMeldingen,
          () => SystemChannel.openNotificationSettings()
        ),
      NotificationFix.morningChannel => (
          S.fixMeldingen,
          () => SystemChannel.openNotificationSettings(channel: 'ochtend')
        ),
      NotificationFix.battery => (
          S.fixBatterij,
          () => SystemChannel.openBatterySettings()
        ),
      NotificationFix.messages =>
        onOpenMessages == null ? null : (S.instellingen, onOpenMessages!),
      NotificationFix.full =>
        onOpenFull == null ? null : (S.volledigTitel, onOpenFull!),
      null => null,
    };
    final makerUrl = problem?.battery == true && d != null
        ? dontKillMyAppUrl(d.app.device)
        : null;
    final lines = d == null
        ? const <DayLine>[]
        : dayLines(d.morningDays, placeNow(),
            pendingDay: d.morningPendingDay, quietOn: d.settings?.quietOn);
    final checks = d == null || !showAllChecks
        ? const <CheckItem>[]
        : notificationChecklist(d, nowUtc: utcNow());
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: SectionHeading(child: WholeWords(child: Text(S.checkTitel, style: theme.textTheme.titleMedium)))),
                if (onRecheck != null)
                  IconButton(
                    tooltip: S.opnieuw,
                    icon: const AppIcon(Icons.refresh),
                    onPressed: onRecheck,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            // Batch UI (P050-0): its own sentence; the refresh button is
            // in the title row.
            if (d == null && failed)
              Text(S.checkGetallenFout,
                  key: const ValueKey('check_mislukt'))
            else if (d == null)
              LinearProgressIndicator(semanticsLabel: S.winkelBezig)
            else ...[
              IconLine(
                key: const ValueKey('check_reden'),
                icon: (size) => AppIcon(
                  problem == null ? Icons.check_circle : Icons.warning_amber,
                  size: size,
                  color: problem == null ? sun.good : sun.warn,
                ),
                child: Text(problem?.text ?? S.checkAllesGoed),
              ),
              if (button != null || makerUrl != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (button != null)
                      FilledButton.tonal(
                        key: const ValueKey('check_fix'),
                        style: tonalButtonStyle(context),
                        onPressed: button.$2,
                        child: Text(button.$1),
                      ),
                    if (makerUrl != null)
                      // Group Z (round 5): the maker's page leaves the app.
                      Semantics(
                        onTapHint: S.opentInBrowser,
                        child: TextButton.icon(
                          key: const ValueKey('check_merk'),
                          icon: const AppIcon(Icons.open_in_new, size: 18),
                          label: Text(S.fixUitleg(makerName(d.app.device))),
                          onPressed: () => openOrCopy(context, makerUrl),
                        ),
                      ),
                  ],
                ),
              ],
              if (checks.isNotEmpty) ...[
                const SizedBox(height: 4),
                ExpansionTile(
                  key: const ValueKey('check_alles'),
                  tilePadding: EdgeInsets.zero,
                  // Spacing standard (21 Nov 2026): a 48 dp row.
                  minTileHeight: 48,
                  childrenPadding: const EdgeInsets.only(bottom: 4),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(S.checkAllesKop,
                      style: theme.textTheme.titleSmall),
                  children: [
                    for (final c in checks)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Fixer 98 (review r255): while the top
                            // line says all is well, a line that is not
                            // ok is a normal state (a grey day, the
                            // phone's default battery saving), shown
                            // with a calm info mark, not a warning.
                            LineIcon(AppIcon(
                              c.ok
                                  ? Icons.check_circle_outline
                                  : problem == null
                                      ? Icons.info_outline
                                      : Icons.warning_amber,
                              size: scaledIconSize(context, 20),
                              color: c.ok
                                  ? sun.good
                                  : problem == null
                                      ? theme.colorScheme.onSurfaceVariant
                                      : sun.warn,
                            ), null),
                            const SizedBox(width: 8),
                            Expanded(child: Text(c.text)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (lines.isNotEmpty) ...[
                const SizedBox(height: 12),
                SectionHeading(child: Text(S.meldingPerDag, style: theme.textTheme.titleSmall)),
                const SizedBox(height: 4),
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: '${S.datumMetDag(l.day)}  ',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      TextSpan(
                          text: S.meldingDagHier(
                              l.note, l.at == null ? '' : hhmm(l.at!))),
                    ])),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
