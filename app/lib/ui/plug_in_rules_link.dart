// Owner (24 December 2026): the balcony advice stays, with a pointer to
// the rules. Under every balcony-set advice: what the rule of the place
// says where one is known, that the limit and plugging in yourself differ
// per country, and a button to the rules of the user's place
// (RulesScreen, app/regels/plug_in.json).
library;

import 'package:flutter/material.dart';

import '../config.dart' show rulesScreenEnabled;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'rules_screen.dart';

/// The watts the line names for [s]: the rule's limit, only where a rule
/// is known, a set may use a plug and the limit is no registration step
/// (Flanders); else null and the line only says that it differs.
int? plugInRuleWatts(Settings s) =>
    s.plugInLimitKnown && s.plugInByPlug && !s.plugInRegister
        ? s.plugInMaxWatts
        : null;

/// The line and the button. [line] false: the text above already says
/// that the rules differ per country ([S.stekkerRegelsOnbekend]).
class PlugInRulesLink extends StatelessWidget {
  final Settings settings;
  final bool line;
  const PlugInRulesLink({super.key, required this.settings, this.line = true});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (line)
          Text(
              S.stekkerRegelsPerLand(
                  watts: plugInRuleWatts(settings),
                  below: settings.plugInLimitBelow),
              key: const ValueKey('stekker_regels_regel'),
              style: theme.textTheme.bodyMedium),
        if (rulesScreenEnabled)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('stekker_regels_knop'),
              icon: const AppIcon(Icons.gavel_outlined),
              label: Text(S.stekkerRegelsKnop),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RulesScreen(settings: settings))),
            ),
          ),
      ],
    );
  }
}
