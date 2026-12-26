/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs (the
/// settings and [SettingsEdit]), no longer built through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'package:flutter/material.dart';

import '../../config.dart' show ownHighContrastEnabled, simpleViewEnabled;
import '../../data/high_contrast.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../language_picker.dart';
import '../setup_fields.dart';
import '../theme.dart';
import '../today/simple_view.dart';
import '../whole_words.dart';
import 'settings_group.dart';
import 'widget_pin_row.dart';
import '../choice_mark.dart';

class LanguageGroup extends StatelessWidget {
  const LanguageGroup(
      {super.key, required this.s, required this.edit, this.openFull});

  /// The settings shown and changed.
  final Settings s;

  /// Applies a change on the screen and saves it.
  final SettingsEdit edit;

  /// Group BR: while the full version is closed, the way to it for the
  /// widget's row; null when it is open.
  final VoidCallback? openFull;

  /// Language and look. The translate icon makes it findable in a language
  /// you cannot read.
  @override
  Widget build(BuildContext context) => SettingsGroupCard(
      key: const ValueKey('groep0'),
      icon: Icons.translate,
      title: S.taalEnWeergave,
      // The card's title already names the language; the summary shows
      // what is chosen: the language and the look.
      summary: languageSummary(s),
      children: [
        LanguagePicker(
          value: s.language,
          onChanged: (l) {
            edit(() {
              s.language = l;
              useLanguage(l);
            });
          },
        ),
        settingsGap,
        QuestionText(S.weergave),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (t, label) in [
              (AppTheme.system, S.themaSysteem),
              (AppTheme.light, S.themaLicht),
              (AppTheme.dark, S.themaDonker),
            ])
              ChoiceChip(
                label: ChipText(label),
                avatar: ChoiceMark(selected: s.appTheme == t),
                selected: s.appTheme == t,
                onSelected: (_) {
                  edit(() => s.appTheme = t);
                  useTheme(t);
                },
              ),
          ],
        ),
        // V7 simple1 (config.dart, kSimpleView): Today in large letters.
        if (simpleViewEnabled) ...[
          settingsGap,
          const SimpleViewSwitch(),
        ],
        // contrast1 (config.dart, kOwnHighContrast): more contrast here.
        if (ownHighContrastEnabled) ...[
          settingsGap,
          ValueListenableBuilder<bool>(
            valueListenable: highContrastChosen,
            builder: (context, on, _) => SwitchListTile.adaptive(
              key: const ValueKey('contrast_schakelaar'),
              contentPadding: EdgeInsets.zero,
              title: WholeWords(child: Text(S.meerContrast)),
              subtitle: WholeWords(child: Text(S.meerContrastUitleg)),
              value: on,
              onChanged: setHighContrast,
            ),
          ),
        ],
        // P047-2: the home-screen widget, also after its card is gone.
        WidgetPinRow(openFull: openFull),
      ],
    );
}

/// The language and the look as chosen ("Nederlands · Systeem"): the
/// summary of this part and (lux-4) of the group "App" that holds it.
String languageSummary(Settings s) =>
    '${s.language.nativeName} · ${switch (s.appTheme) {
      AppTheme.system => S.themaSysteem,
      AppTheme.light => S.themaLicht,
      AppTheme.dark => S.themaDonker,
    }}';
