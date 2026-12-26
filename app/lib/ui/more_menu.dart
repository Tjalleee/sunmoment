// Kernflow round A, A6 (internal notes §3 and §6, 13
// November 2026): "Meer", top right on Today. What left Today's foot and
// its cards is one tap away here: your saving and the tips.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/day_plan.dart' show Appliance;
import '../core/tips.dart';
import '../core/place_clock.dart';
import '../data/savings.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'setup_fields.dart' show TariffFields, tariffFromFields;
import 'whole_words.dart';
import 'why_text.dart' show perKwhText, typedPerKwh;
import 'today/tariff_day.dart' show TipCard, hasEco4060, loadTipState, sourceForReader;
import 'app_icon.dart';
import 'menu_node.dart';
import 'modal_motion.dart';
import 'save_or_say.dart';

/// The tips that fit the appliances of [s] (core/tips.dart), without the
/// ones in [never] ("Niet voor mij").
List<Tip> tipsFor(Settings s, {Set<TipId> never = const {}}) => [
      for (final t in allTips(
          dryerKwh: s.planContext().runKwh(Appliance.dryer.id),
          eco4060: hasEco4060(s),
          heatPumpDryer: s.hasHeatPumpDryer))
        if (s.applianceIds.contains(t.appliance) && !never.contains(t.id)) t,
    ];

/// "Meer" in Today's bar: a word, not an icon (review 6, §3.16). Opens a
/// small menu: "Je besparing" ([onSavings], under [savingsLabel]),
/// "Tips" ([onTips]; null: no tips for these appliances) and the
/// calculator "Wat is je eigen stroom waard?" ([onCalc]; kernflow B12).
class MoreButton extends StatelessWidget {
  final String savingsLabel;
  final VoidCallback onSavings;
  final VoidCallback? onTips;
  final VoidCallback? onCalc;

  /// Grafieken (21 Dec 2026, [kCharts]): the charts screen; null when
  /// there is nothing to chart (no prices, nothing measured).
  final VoidCallback? onCharts;

  /// P016-0 (open findings, 30 Nov 2026; [kSettingsInMore]): Settings as
  /// the last item, so a thumb need not reach the gear at the top.
  final VoidCallback? onSettings;
  const MoreButton(
      {super.key,
      required this.savingsLabel,
      required this.onSavings,
      this.onTips,
      this.onCalc,
      this.onCharts,
      this.onSettings});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // u2a11y: a button with one label ("Meer"), not "Meer, Meer" without
    // a button role ([MenuNode]).
    return MenuNode(menu: PopupMenuButton<int>(
      tooltip: S.meerKnop,
      popUpAnimationStyle: stillMenuStyle(context),
      onSelected: (v) => switch (v) {
        0 => onSavings(),
        1 => onTips?.call(),
        3 => onSettings?.call(),
        4 => onCharts?.call(),
        _ => onCalc?.call(),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
            key: const ValueKey('meer_besparing'),
            value: 0,
            child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(Icons.insights_outlined),
                title: Text(savingsLabel))),
        if (onTips != null)
          PopupMenuItem(
              key: const ValueKey('meer_tips'),
              value: 1,
              child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const AppIcon(Icons.lightbulb_outline),
                  title: Text(S.tipsTitel))),
        if (onCalc != null)
          PopupMenuItem(
              key: const ValueKey('meer_rekenhulp'),
              value: 2,
              child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const AppIcon(Icons.calculate_outlined),
                  title: Text(S.rekenhulpTitel))),
        if (onCharts != null)
          PopupMenuItem(
              key: const ValueKey('meer_grafieken'),
              value: 4,
              child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const AppIcon(Icons.show_chart),
                  title: Text(S.grafiekTitel))),
        if (onSettings != null) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
              key: const ValueKey('meer_instellingen'),
              value: 3,
              child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const AppIcon(Icons.settings_outlined),
                  title: Text(S.instellingen))),
        ],
      ],
      // A touch area of at least 48 dp.
      child: Semantics(
        label: S.meerKnop,
        button: true,
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(S.meerKnop,
                  style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    ));
  }
}

/// "Tips" under "Meer": today's tip as the card it was on Today ("Doe
/// ik" counts it), then every tip for the appliances chosen, with its
/// source.
class TipsScreen extends StatefulWidget {
  final Settings settings;

  /// A sunny day: the line instead of the dryer may be today's tip.
  final bool sunny;
  const TipsScreen({super.key, required this.settings, this.sunny = false});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  Set<TipId> _never = const {};

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final st = await loadTipState();
    if (mounted) setState(() => _never = st.never);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final settings = widget.settings;
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.tipsTitel))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            TipCard(
                settings: settings,
                sunny: widget.sunny,
                onNeverChanged: _read),
            for (final t in tipsFor(settings, never: _never))
              Padding(
                key: ValueKey('tip_${t.id.name}'),
                // Spacing standard (21 Nov 2026): 12 between the tips, and
                // under the card (its 12) no more.
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWords(child: Text(
                        // The list is for every day: not "Vandaag is het
                        // zonnig" on a grey one.
                        t.id == TipId.lineDry
                            ? S.tipLijnLijst
                            : S.tipTekst(t.id),
                        style: theme.textTheme.bodyLarge)),
                    if (t.source.isNotEmpty)
                      Text(S.bron(sourceForReader(t.source, settings.country)),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: muted)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kernflow B12 (§5, §6): "Wat is je eigen stroom waard?" under "Meer":
/// what a kWh costs and what one exported brings, and at once what a kWh
/// from the own roof is worth when used at home. The amounts are the own
/// tariff of Settings ("Je stroomprijs"): typed here, kept there. No
/// amount without the user's own numbers.
class OwnPowerScreen extends StatefulWidget {
  final Settings settings;
  const OwnPowerScreen({super.key, required this.settings});

  @override
  State<OwnPowerScreen> createState() => _OwnPowerScreenState();
}

class _OwnPowerScreenState extends State<OwnPowerScreen> {
  Settings get s => widget.settings;
  late final String _cur = s.currency!;
  late final OwnTariff? _own =
      s.ownTariff?.currency == _cur ? s.ownTariff : null;
  late final _price = TextEditingController(
      text: _own?.price == null ? '' : S.perKwhInput(_own!.price!, _cur));
  late final _export = TextEditingController(
      text: _own?.export == null ? '' : S.perKwhInput(_own!.export!, _cur));

  /// c5pkg4 (concurrentie p5-B): the feed-in costs, where they are asked
  /// ([asksExportCost]): the same [TariffFields] field and the same
  /// stored tariff ([Settings.ownTariff]) as Settings → "Je stroomprijs",
  /// so the contract of 2027 is typed in one go and there is no second
  /// truth. Null elsewhere: no field.
  late final TextEditingController? _cost = asksExportCost(s.country)
      ? TextEditingController(
          text: _own?.exportCost == null
              ? ''
              : S.perKwhInput(_own!.exportCost!, _cur))
      : null;

  /// A fixed amount or bands, not per kWh ([OwnTariff.exportCostFixed]).
  late bool _costFixed = _own?.exportCostFixed ?? false;

  @override
  void dispose() {
    _price.dispose();
    _export.dispose();
    _cost?.dispose();
    super.dispose();
  }

  void _changed() {
    final old = _own;
    final cost = _cost;
    if (cost != null) {
      // c5pkg4: as Settings saves it (settings/contract_group.dart
      // _saveTariff): the costs from their own field, checked against
      // the price there ([tariffFromFields]).
      s.ownTariff = tariffFromFields(_price.text, _export.text, _cur,
          netMetering: old?.netMetering ?? false,
          nettingEndsYear: old?.nettingEndsYear,
          exportCost: cost.text,
          exportCostFixed: _costFixed);
      setState(() {});
      unawaited(keepOrSay(context, s, 'savings.price'));
      return;
    }
    final t = tariffFromFields(_price.text, _export.text, _cur,
        netMetering: old?.netMetering ?? false,
        nettingEndsYear: old?.nettingEndsYear);
    // Where the feed-in costs are not asked, they stay as they were.
    s.ownTariff = t == null && old == null
        ? null
        : OwnTariff(
            price: t?.price,
            export: t?.export,
            netMetering: old?.netMetering ?? false,
            nettingEndsYear: old?.nettingEndsYear,
            // update 4 (a50 #22): checked again against the new price.
            exportCost: exportCostTooHigh(t?.price, old?.exportCost, iso: _cur)
                ? null
                : old?.exportCost,
            exportCostFixed: old?.exportCostFixed ?? false,
            currency: _cur);
    if (s.ownTariff?.isEmpty ?? false) s.ownTariff = null;
    setState(() {});
    unawaited(keepOrSay(context, s, 'savings.price'));
  }

  /// Review 9 #2 (R9B): the same answer as Je besparing: while the
  /// household nets, the time of day is worth only the feed-in costs (or
  /// nothing); the full gap counts from the year netting ends.
  ///
  /// Update 1, S4 (u1money): read from [Settings.savingsAt] itself (the
  /// fields are saved on every change), so the cheap band of a day/night
  /// contract, an hourly export or a home battery of unknown size give
  /// the same answer here as in Je besparing. Null where Je besparing
  /// shows no amount for another reason than netting or no gain.
  String? _result() {
    final choice = s.savingsAt(placeNow());
    final g = choice.gap;
    if (g == null) {
      return switch (choice.none) {
        NoMoney.netting => S.rekenhulpSaldeert(null, null, null),
        NoMoney.noGain || NoMoney.exportMore => S.zelfGebruikGeenWinst,
        _ => null,
      };
    }
    if (g.currency != _cur) return null;
    final w = g.whileNetting;
    final from = g.fromYear;
    final cost = w == null ? null : perKwhText(_cur, w);
    if (from != null) {
      return S.rekenhulpSaldeert(cost, perKwhText(_cur, g.low), from);
    }
    if (w != null && w == g.low) return S.rekenhulpSaldeert(cost, null, null);
    return S.tariefResultaat(perKwhText(_cur, g.low));
  }

  /// update 4 (a50 #22): the feed-in costs count in the result; the sum
  /// says so ("… en kost €0,12"). c5pkg4: they have a field here too.
  /// Null without costs, or while only the costs count now.
  String? _costSum() {
    final own = s.ownTariff;
    final cost = asksExportCost(s.country) ? own?.exportCost : null;
    if (own == null ||
        own.currency != _cur ||
        cost == null ||
        cost <= 0 ||
        own.price == null ||
        own.export == null) {
      return null;
    }
    final g = s.savingsAt(placeNow()).gap;
    if (g == null || g.currency != _cur) return null;
    if (g.whileNetting != null && g.fromYear == null) return null;
    return S.somEigenTariefKosten(
        typedPerKwh(_cur, s.otherwiseBandPrice ?? own.price!),
        typedPerKwh(_cur, own.export!),
        typedPerKwh(_cur, cost),
        perKwhText(_cur, g.low));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = s.ownTariff?.currency == _cur ? s.ownTariff : null;
    final gap = t?.gap;
    final result = gap == null ? null : _result();
    final costSum = result == null ? null : _costSum();
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.rekenhulpTitel))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.rekenhulpUitleg, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            TariffFields(
                price: _price,
                export: _export,
                currency: _cur,
                onChanged: _changed,
                // c5pkg4 (concurrentie p5-B): the feed-in costs too, in
                // the Netherlands (null elsewhere: no field).
                exportCost: _cost,
                costFixed: _costFixed,
                onCostFixed: _cost == null
                    ? null
                    : (v) {
                        _costFixed = v;
                        _changed();
                      }),
            if (result != null) ...[
              const SizedBox(height: 16),
              Text(result,
                  key: const ValueKey('rekenhulp_uitkomst'),
                  style: theme.textTheme.titleMedium),
              if (costSum != null) ...[
                const SizedBox(height: 8),
                Text(costSum,
                    key: const ValueKey('rekenhulp_kosten'),
                    style: theme.textTheme.bodyMedium),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
