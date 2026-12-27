import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../config.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'place_picker.dart' show foldForSearch;
import 'app_icon.dart';
import 'theme.dart' show SunRadii;
import 'modal_motion.dart';

/// The languages in the order of the list: the phone's own language first,
/// then the languages a native speaker checked ([reviewedLanguages]), then
/// the others (owner's list 27 Nov, item 4); within each part by native
/// name (Latin letters before Greek and Japanese).
List<AppLanguage> languagesInListOrder(String? deviceLanguageCode,
    [String? deviceCountryCode]) {
  final device = deviceLanguageCode == null
      ? null
      : AppLanguage.fromCode(deviceLanguageCode, deviceCountryCode);
  List<AppLanguage> part(bool reviewed) => [
        for (final l in AppLanguage.values)
          if (l != device && reviewedLanguages.contains(l) == reviewed) l
      ]..sort((a, b) =>
          foldForSearch(a.nativeName).compareTo(foldForSearch(b.nativeName)));
  return [?device, ...part(true), ...part(false)];
}

/// Review 6, §15.1 (r6-f): the languages whose texts a native speaker has
/// checked (the same five as "store_reviewed" in app/languages.json; a
/// test keeps the two in step). The others say so, calmly: one line under
/// the field and a small label in the list.
const reviewedLanguages = {
  AppLanguage.nl,
  AppLanguage.de,
  AppLanguage.en,
  AppLanguage.fr,
  AppLanguage.da,
};

/// translate1 (V5, "Betere vertaling?"): the start of the message on
/// "Deze zin klopt niet": the language code and the app version on one
/// line, in the plain technical words of the diagnostics, then the two
/// questions of that screen. The user sees it all and can change it.
String betterTranslationMessage(AppLanguage language, SystemInfo app) {
  final version = app.versionName == '?'
      ? '?'
      : '${app.versionName} (${app.versionCode})';
  return 'language: ${language.siteCode} · app: $version'
      '\n\n${S.feedbackZinSjabloon}';
}

/// One compact field for the app's language: the language sign and the current
/// language's own name. A tap opens the list of all languages, each in its
/// own language, so anyone finds theirs whatever language is on.
class LanguagePicker extends StatelessWidget {
  final AppLanguage value;
  final ValueChanged<AppLanguage> onChanged;

  /// Whether the line "Deze vertaling is nog niet nagekeken…" opens the
  /// feedback screen on a tap (not in the first-start questions: there
  /// the line is text only).
  final bool reviewNoteOpensFeedback;
  const LanguagePicker(
      {super.key,
      required this.value,
      required this.onChanged,
      this.reviewNoteOpensFeedback = true});

  Future<void> _open(BuildContext context) async {
    // GROUP-AA (angle 266): the first of the phone's languages we have
    // (Swahili, then French: French on top).
    final device = deviceLanguage(WidgetsBinding.instance.platformDispatcher);
    final picked = await showModalBottomSheet<AppLanguage>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      isScrollControlled: true,
      // Edge to edge: a tall sheet stops below the status bar.
      useSafeArea: true,
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      builder: (context) => _LanguageList(
          languages:
              languagesInListOrder(device.languageCode, device.countryCode),
          selected: value),
    );
    if (picked != null && picked != value) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (reviewedLanguages.contains(value)) {
      // translate1: the checked languages get the small link instead.
      if (!reviewNoteOpensFeedback || !betterTranslationLinkEnabled) {
        return _field(context, theme);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _field(context, theme),
          NotUnderThirteen(
              child: _feedbackTap(
            context,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(S.betereVertalingLink,
                  key: const ValueKey('betere_vertaling'),
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      decoration: TextDecoration.underline,
                      decorationColor: theme.colorScheme.primary)),
            ),
          )),
        ],
      );
    }
    // Review 6, §15.1: one calm line, no card and no colour.
    final note = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(S.vertalingNietNagekeken,
          key: const ValueKey('taal_niet_nagekeken'),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _field(context, theme),
        if (reviewNoteOpensFeedback)
          NotUnderThirteen(instead: note, child: _feedbackTap(context, note))
        else
          note,
      ],
    );
  }

  /// A line that opens "Deze zin klopt niet", at least 48 dp high.
  Widget _feedbackTap(BuildContext context, Widget line) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => _openFeedback(context),
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: line)),
        ),
      );

  /// translate1: with the switch on, the message starts with the language
  /// and the app version ([betterTranslationMessage]); nothing is sent
  /// until the user sends it on the feedback screen.
  Future<void> _openFeedback(BuildContext context) async {
    final navigator = Navigator.of(context);
    String? message;
    if (betterTranslationLinkEnabled) {
      message = betterTranslationMessage(value, await SystemChannel.appInfo());
      if (!navigator.mounted) return;
    }
    await navigator.push(MaterialPageRoute<void>(
        builder: (_) => FeedbackScreen(
            initialKind: FeedbackKind.zin, initialMessage: message)));
  }

  Widget _field(BuildContext context, ThemeData theme) {
    return Semantics(
      button: true,
      label: S.taalMeertalig,
      value: value.nativeName,
      // Cycle 2, round 6: the field's own tap action is excluded below.
      onTap: () => _open(context),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          // The corners of the country field under it and of every other
          // field (this one had 4 dp).
          borderRadius: BorderRadius.circular(SunRadii.m),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('taalkeuze'),
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  // GROUP-Y (angle 246): the sign of "Taal" everywhere
                  // (Settings, the first step); the globe is the world
                  // in the place picker.
                  AppIcon(Icons.translate,
                      color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(value.nativeName,
                        style: theme.textTheme.bodyLarge),
                  ),
                  AppIcon(Icons.arrow_drop_down,
                      color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageList extends StatelessWidget {
  final List<AppLanguage> languages;
  final AppLanguage selected;
  const _LanguageList({required this.languages, required this.selected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      // Cycle 3, group B (16/17): above the navigation bar, which lies
      // over the app on Android 15+ (edge to edge) and iPhone's home bar.
      padding: EdgeInsets.only(
          bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      children: [
        for (final l in languages)
          ListTile(
            key: ValueKey(('taal', l)),
            // Each name in its own language: the letters ([Text.locale])
            // and a screen reader's voice ([TextSpan.locale]).
            title: Text.rich(
                TextSpan(
                    text: l.nativeName,
                    locale: Locale(l.languageCode, l.countryCode)),
                locale: Locale(l.languageCode, l.countryCode)),
            // Review 6, §15.1: small, in the language that is on now.
            subtitle: reviewedLanguages.contains(l)
                ? null
                : Text(S.nogNietNagekeken,
                    key: ValueKey(('taal_niet_nagekeken', l))),
            selected: l == selected,
            trailing: l == selected
                ? AppIcon(Icons.check, color: theme.colorScheme.primary)
                : null,
            onTap: () => Navigator.of(context).pop(l),
          ),
      ],
    );
  }
}
