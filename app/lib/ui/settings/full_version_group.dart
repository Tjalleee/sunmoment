/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'package:flutter/material.dart';

import '../../billing/shop.dart';
import '../../core/place_clock.dart';
import '../../feedback/error_log.dart';
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../announce.dart';
import '../paywall.dart';
import 'settings_group.dart';
import '../tip_jar_row.dart';
import '../theme.dart';

class FullVersionGroup extends SettingsGroup {
  const FullVersionGroup(super.host);

  /// The full version (trial and purchase).
  @override
  Widget build() => SettingsGroupCard(
      key: const ValueKey('groep6'),
      icon: Icons.workspace_premium_outlined,
      title: S.volledigTitel,
      summary: access?.purchased ?? false
          ? S.gekochtKort
          // free1: free on request chosen on this phone.
          : (access?.freeOnRequest ?? false)
          ? S.gratisGekozenKort
          : (access?.freeHere ?? false)
          ? S.gratisHierKort
          // No panels and one price all day: nothing is locked (r4-b1).
          : (access?.freeNothingToLock ?? false)
          ? S.gratisVoorJouTitel
          : (access?.inTrial(utcNow()) ?? false)
              ? trialEndText(access!, utcNow()) ??
                  S.proefNog(access!.trialDaysLeft(utcNow()))
              // Update 4 (u4money, a50 #24): iOS before the trial: the
              // card offers it; not "pay once" as if paying came first.
              : (access?.trialNotStarted ?? false)
              ? S.proefNietGestartKort
              : S.eenmalig,
      children: [
        // Until it is known who has what: room only, never the buy card
        // for a moment for someone who has paid.
        if (access == null)
          const SizedBox(key: ValueKey('volledig_wacht'), height: 48)
        else if (access?.purchased ?? false) ...[
          Text(S.gekocht),
          const BoughtPart(),
          // free1 (owner, 23 November 2026): the tip jar here too, for
          // whoever has the full version ([TipJarRow] hides itself while
          // kTipJar is off or the store gives no tips).
          const TipJarRow(key: ValueKey('fooi_instellingen')),
        ] else if (access?.freeOnRequest ?? false)
          FreeChosenPart(onUnlocked: loadAccess, settings: s)
        else if (access?.freeHere ?? false)
          Text(S.gratisHier)
        else ...[
          // The days left are in the group's summary just above; how long
          // the trial is, in one line.
          if (access?.inTrial(utcNow()) ?? false) ...[
            // Owner, 28 November 2026: a fixed number of calendar days on
            // Android and iOS alike (before, Android explained its
            // extension for grey days behind "Hoe telt de proef?").
            Text(S.proefUitlegVast(Access.trialDays),
                key: const ValueKey('proef_uitleg'),
                style: Theme.of(context).textTheme.bodyMedium),
            // Group BR: the day and time it ends, from the first day on.
            if (access?.trialEndUtc case final end?)
              Text(S.proefEinde(S.datumLang(placeTime(end)), clockAt(end)),
                  key: const ValueKey('proef_einde'),
                  style: Theme.of(context).textTheme.bodyMedium),
            // Spacing standard (21 Nov 2026): 12 above a card.
            const SizedBox(height: 12),
          ],
          PaywallCard(
            showTitle:
                !(access?.inTrial(utcNow()) ?? true),
            onUnlocked: loadAccess,
            settings: s,
          ),
          // E7 (update 1, u1house): a promo or offer code.
          const RedeemCodeButton(),
        ],
      ],
    );
}

/// Group BR: under "Gekocht": how to get the money back (it was only on the
/// purchase card, which is gone after buying) and whose purchase it is.
/// No money back for a purchase that cost nothing ([Access.paidFree]).
class BoughtPart extends StatefulWidget {
  const BoughtPart({super.key});

  @override
  State<BoughtPart> createState() => _BoughtPartState();
}

class _BoughtPartState extends State<BoughtPart> {
  final Future<bool> _free = Access.paidFree();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _free,
        builder: (context, free) {
          final theme = Theme.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Text(purchaseAccountLine(),
                  key: const ValueKey('gekocht_account'),
                  style: theme.textTheme.bodyMedium),
              if (free.data == false) ...[
                const SizedBox(height: 8),
                moneyBackText(theme, key: const ValueKey('gekocht_terug')),
              ],
            ],
          );
        },
      );
}

/// free1 (owner, 23 November 2026): "Je gebruikt SunMoment gratis.", then
/// "Toch kopen" (the normal purchase card behind one tap) and the tip jar.
class FreeChosenPart extends StatefulWidget {
  final VoidCallback onUnlocked;
  final Settings? settings;
  const FreeChosenPart({super.key, required this.onUnlocked, this.settings});

  @override
  State<FreeChosenPart> createState() => _FreeChosenPartState();
}

class _FreeChosenPartState extends State<FreeChosenPart> {
  bool _buy = false;
  bool _busy = false;

  /// Batch UI (P043-4): "Al eerder gekocht?" without first tapping "Toch
  /// kopen" (a buyer on a new phone may tap "gratis" first; the help
  /// page points here). The answer as the purchase card gives it.
  Future<void> _restore() async {
    final messenger = ScaffoldMessenger.of(context);
    // VoiceOver does not read a SnackBar by itself: say the result too,
    // as the purchase card does.
    void say(String text) {
      if (mounted) announce(context, text, alsoShown: true);
      messenger
      ..removeCurrentSnackBar()
      // Fixer 50 (r129): instructions get 10 seconds (P011-1).
      ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 10), content: Text(text)));
    }
    setState(() => _busy = true);
    bool? found;
    try {
      found = await shop.restore();
    } catch (e) {
      await logError('shop.restore', e, typeOnly: true);
    }
    if (mounted) setState(() => _busy = false);
    if (found == true) {
      say(S.gekocht);
      widget.onUnlocked();
    } else if (found == false) {
      say(usesAppleTrial ? S.herstelNogNiets : S.geenAankoopHier);
    } else {
      say(S.winkelWegHier);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        key: const ValueKey('gratis_gekozen'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.gratisGekozen,
              style: Theme.of(context).textTheme.bodyLarge),
          // LUX-3: "Toch kopen" lets the card grow in instead of
          // putting it down in one frame ([settingsGrow]).
          settingsGrow(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                if (_buy) ...[
                  const SizedBox(height: 12),
                  PaywallCard(
                      showTitle: false,
                      supportOnly: true,
                      onUnlocked: widget.onUnlocked,
                      settings: widget.settings),
                ] else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('toch_kopen'),
                      style: startEdgeLink(),
                      onPressed: () => setState(() => _buy = true),
                      child: Text(S.tochKopen),
                    ),
                  ),
                if (!_buy)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('gratis_herstel'),
                      style: startEdgeLink(),
                      onPressed: _busy ? null : _restore,
                      // Fixer 51 (r133): a small circle while the store looks.
                      child: _busy
                          ? Stack(alignment: Alignment.center, children: [
                              // The screen reader hears the store is working.
                              Semantics(
                                hint: S.winkelBezig,
                                child: Opacity(
                                    opacity: 0,
                                    alwaysIncludeSemantics: true,
                                    child: Text(S.herstelKnop)),
                              ),
                              const ExcludeSemantics(
                                child: SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2)),
                              ),
                            ])
                          : Text(S.herstelKnop),
                    ),
                  ),
                ],
              )),
          const TipJarRow(key: ValueKey('fooi_instellingen')),
        ],
      );
}
