// BACKLOG-UI (16 November 2026, esthetiek §1.1): Today for a home without
// panels and with one price all day was two sentences and "Meer". Behind
// kNewLook (on at launch) it gets the brand's horizon, small and without
// words, and "Wat je wel kunt doen": the ways on that the app already
// has, each honest about what it is. No amount appears here: the
// comparison uses only prices the user types, the tips quote their
// source, the balcony trial changes no settings.
library;

import 'package:flutter/material.dart';

import '../../core/contract_check.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../balcony_trial.dart';
import '../icon_scale.dart';
import '../more_menu.dart' show TipsScreen, tipsFor;
import '../savings_screen.dart' show ContractCompareScreen;
import '../sky_art.dart';

/// The app icon's horizon as a still band: decoration, no words.
class OnePriceHorizon extends StatelessWidget {
  const OnePriceHorizon({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 72,
            width: double.infinity,
            child: CustomPaint(painter: _StillHorizon(dark: dark)),
          ),
        ),
      ),
    );
  }
}

class _StillHorizon extends CustomPainter {
  final bool dark;
  const _StillHorizon({required this.dark});

  @override
  void paint(Canvas canvas, Size size) =>
      HorizonPainter.draw(canvas, size, 1, dark: dark, horizonY: 0.7);

  @override
  bool shouldRepaint(_StillHorizon old) => old.dark != dark;
}

/// The ways that are open, in the order of use: the contract comparison
/// (one price), the tips for the appliances chosen, the balcony trial.
enum OnePriceWay { compare, tips, balcony }

/// Which ways [s] has; empty: the section is not shown.
List<OnePriceWay> onePriceWaysFor(Settings s) => [
      if (compareKindFor(s) == CompareKind.onePrice && s.currency != null)
        OnePriceWay.compare,
      if (tipsFor(s).isNotEmpty) OnePriceWay.tips,
      if (s.offGrid == null && s.plugInByPlug) OnePriceWay.balcony,
    ];

/// "Wat je wel kunt doen", under the one-price sentence.
class OnePriceWays extends StatelessWidget {
  final Settings settings;
  const OnePriceWays({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final ways = onePriceWaysFor(settings);
    if (ways.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    Widget row(OnePriceWay w) {
      final (key, icon, title, sub, page) = switch (w) {
        OnePriceWay.compare => (
            'een_prijs_vergelijk',
            Icons.compare_arrows,
            S.contractCheckTitel,
            S.eenPrijsVergelijkUitleg,
            () => ContractCompareScreen(settings: settings),
          ),
        OnePriceWay.tips => (
            'een_prijs_tips',
            Icons.lightbulb_outline,
            S.tipsTitel,
            S.eenPrijsTipsUitleg,
            () => TipsScreen(settings: settings),
          ),
        OnePriceWay.balcony => (
            'een_prijs_balkon',
            Icons.solar_power_outlined,
            S.balkonTitel(balconyStartWatts(settings)),
            S.eenPrijsBalkonUitleg,
            () => BalconyTrialScreen(settings: settings),
          ),
      };
      return ListTile(
        key: ValueKey(key),
        contentPadding: EdgeInsets.zero,
        // Icons grow with large text (esthetiek §3.2), at most 1.5×.
        // P015-5: above 130% the sentence gets the icon's room instead.
        leading: MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? null
            : AppIcon(icon,
                size: scaledIconSize(context, 24),
                color: theme.colorScheme.primary),
        title: Text(title),
        subtitle: Text(sub),
        trailing:
            AppIcon(Icons.chevron_right, size: scaledIconSize(context, 24)),
        onTap: () => Navigator.of(context)
            .push<void>(MaterialPageRoute(builder: (_) => page())),
      );
    }

    return Padding(
      key: const ValueKey('een_prijs_wel'),
      // Spacing standard (21 Nov 2026): 12 between blocks.
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(S.eenPrijsWelTitel,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          for (final w in ways) row(w),
        ],
      ),
    );
  }
}
