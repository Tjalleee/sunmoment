import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../config.dart'
    show
        kNlUurWens,
        meterOnGmtEnabled,
        nlUurWensEnabled,
        seasonBlocksEnabled,
        weekendBlocksEnabled;
import '../core/place_clock.dart';
import '../core/price_advice.dart'
    show AllInFormula, allInExampleExchange, kAllInMaxPerKwh;
import '../core/tariff.dart';
import '../data/places.dart';
import '../data/savings.dart';
import '../data/settings.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../l10n/strings.dart';
import 'calm_column.dart';
import 'content_width.dart';
import 'icon_scale.dart';
import 'place_picker.dart' show menuArrow;
import 'setup_fields.dart'
    show LabelAbove, QuestionText, UnitSuffix, priceUnitOf, unitLtr, yearlyKwhNumber;
import 'theme.dart';
import 'whole_words.dart';
import 'why_text.dart' show perKwhDigits;
import 'latin_digits.dart';
import 'app_icon.dart';
import 'save_or_say.dart';
import 'choice_mark.dart';
import 'while_typing.dart';

/// c5pkg4 (concurrentie p1 step 1a): whether "Laat weten dat je dit
/// wilt" shows for a place with country code [iso] that has no hourly
/// prices: everywhere, and in the Netherlands only with [kNlUurWens].
bool showsUurWilIk(String? iso) => iso != 'NL' || nlUurWensEnabled;

/// c5pkg4 (concurrentie p1 step 1b): whether the notice about hourly
/// prices gets [S.uurZonWintNl]: the [netherlands] only (the research
/// behind it, internal notes, counted
/// Dutch days), with [kNlUurWens].
bool showsUurZonWintNl({required bool netherlands}) =>
    netherlands && nlUurWensEnabled;

/// One big answer to a question: the whole width, a round mark that
/// shows which is chosen (not only a colour), large enough to hit.
class BigChoice extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  /// One of a list of short answers (review 6, §16.6): 48 dp instead of
  /// 56, closer together.
  final bool compact;

  /// What a screen reader says instead of [label] (a label with quote
  /// marks and "…").
  final String? spoken;
  const BigChoice(
      {super.key,
      required this.label,
      this.subtitle,
      required this.selected,
      required this.onTap,
      this.compact = false,
      this.spoken});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Animation round (implementer 4): the fill, the edge and the mark
    // change on one clock (the edge faded for 200 ms while the fill and
    // the mark switched at once); instant when the phone asks for no
    // animations.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final time = still ? Duration.zero : const Duration(milliseconds: 150);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 8),
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        inMutuallyExclusiveGroup: true,
        label: spoken,
        excludeSemantics: spoken != null,
        onTap: spoken == null ? null : onTap,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(
              end: selected ? chosenFill(scheme) : scheme.surfaceContainerLow),
          duration: time,
          curve: Curves.easeOutCubic,
          builder: (context, fill, child) => Material(
          animationDuration: time,
          // Review 6, §16.3 (R3-E): chosen looks the same on a tile and
          // on a chip ([chosenFill], a 2 dp edge, a mark). Owner's list
          // 27 Nov, item 3: the edge is 2 dp chosen or not, as on a chip;
          // only its colour changes at a tap.
          // Refinement 2026-11: not chosen, on the cards' own surface
          // (white in the light): a tile that reads as something to tap,
          // not a hole in the card (it was the paper's beige).
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: 2),
          ),
          child: child,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 48 : 56),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 12, vertical: compact ? 8 : 12),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: AnimatedSwitcher(
                        duration: time,
                        switchInCurve: Curves.easeOutCubic,
                        child: AppIcon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          key: ValueKey(selected),
                          // §14.3: the mark grows with large text.
                          size: 24 * ScaledControl.scaleOf(context),
                          color: selected ? scheme.primary : scheme.outline),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // §16.5: an answer is lighter than its
                          // question, firmer once chosen. Owner's list
                          // 27 Nov, item 3: in the room of the firmer
                          // words, so a tap never moves a line.
                          SteadyChoiceText(label,
                              chosenStyle: theme.textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? chosenText(scheme)
                                      : scheme.onSurface)),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(subtitle!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Heb je zonnepanelen?": yes, no, or no grid connection (off-grid).
enum PanelAnswer { yes, no, offGrid }

class PanelsQuestion extends StatefulWidget {
  /// Null: nothing chosen yet (the welcome step; batch UI, P001-1).
  final PanelAnswer? value;
  final ValueChanged<PanelAnswer> onChanged;

  /// Settings has off-grid in a group of its own.
  final bool withOffGrid;

  /// The question in heading size (the welcome step; review 6, §2.8).
  /// Kernflow B3 (§2): there [Ja] and [Nee], "Ook een balkonset telt.",
  /// and off-grid behind the small link "Iets anders?".
  final bool large;

  /// Round 6 (AD8): where the rules have no word for a balcony set
  /// (Australia), the line under the answers says "plug-in panels", as
  /// the setup's own chip does.
  final bool plugInPanels;
  const PanelsQuestion(
      {super.key,
      required this.value,
      required this.onChanged,
      this.withOffGrid = true,
      this.large = false,
      this.plugInPanels = false});

  @override
  State<PanelsQuestion> createState() => _PanelsQuestionState();
}

class _PanelsQuestionState extends State<PanelsQuestion> {
  late bool _other = widget.value == PanelAnswer.offGrid;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final offGridShown = w.withOffGrid && (!w.large || _other);
    return CalmColumn(
      children: [
        if (w.large)
          Semantics(
            header: true,
            child: WholeWords(child: Text(S.panelenVraag,
                style: Theme.of(context).textTheme.headlineSmall)),
          )
        else
          QuestionText(S.panelenVraag),
        const SizedBox(height: 8),
        BigChoice(
            key: const ValueKey('panelen_ja'),
            label: S.ja,
            selected: w.value == PanelAnswer.yes,
            onTap: () => w.onChanged(PanelAnswer.yes)),
        BigChoice(
            key: const ValueKey('panelen_nee'),
            label: S.nee,
            selected: w.value == PanelAnswer.no,
            onTap: () => w.onChanged(PanelAnswer.no)),
        if (w.large)
          // Owner's list 27 Nov, item 5: room under the line too, so the
          // next answer does not sit on it (12 above it with the tile's
          // own 8, 12 under it).
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(w.plugInPanels ? S.adStekkerTelt : S.balkonsetTelt,
                key: const ValueKey('balkonset_telt'),
                style: Theme.of(context).textTheme.bodyMedium),
          ),
        if (offGridShown)
          BigChoice(
              key: const ValueKey('panelen_offgrid'),
              label: S.ogVraag,
              selected: w.value == PanelAnswer.offGrid,
              onTap: () => w.onChanged(PanelAnswer.offGrid))
        else if (w.withOffGrid)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('iets_anders'),
              // Alignment round (30 Nov 2026): the label starts at the
              // text edge, as "Ook een balkonset telt." above it.
              style: startEdgeLink(),
              onPressed: () => setState(() => _other = true),
              child: Text(S.ietsAnders),
            ),
          ),
      ],
    );
  }
}

/// How the contract is called on the bill, where an opened source names
/// it (research §6).
String? billTermFor(TariffPlace p) => switch (p.iso) {
      'PT' => 'simples, bi-horária, tri-horária',
      'IT' => 'F1/F23, F1/F2/F3',
      // u2price (low, dims 55, 56, 59): the French, British and Spanish
      // terms (research §2, §4: the bill names them). Core batch
      // (P022-0): not Tempo, whose day colour the app does not know yet
      // (S.frTempoNoot under the hours says so).
      'FR' => 'Base, Heures Creuses',
      'GB' => 'Economy 7, Economy 10',
      // Fixer 71: not Spain. Every Spanish home up to 15 kW is on 2.0TD
      // and every bill lists P1/P2/P3, also with one price all day
      // (research, table row Spanje), so the term does not tell the
      // contracts apart.
      'BE' when p.region == Region.wallonia => 'monohoraire, bihoraire',
      // fixer 36 (r92): the Dutch and Flemish terms (research
      // contracten-zonder-panelen-2026-11.md §NL; landenregels 002 VL-8).
      'NL' => 'enkeltarief, dubbeltarief (normaal en dal), dynamisch',
      'BE' when p.region == Region.flanders =>
        'enkelvoudig, tweevoudig (dag en nacht)',
      'CA' when p.adm == 'CA-ON' => 'TOU, ULO, Tiered',
      'US' when p.adm == 'US-CA' => 'E-TOU-C',
      // The CRU's Standard Smart Tariff (Day, Night, Peak), the same
      // hours at every Irish supplier (CRU231201; rule ie_smart).
      'IE' => 'Standard Smart (Day, Night, Peak)',
      // Fixer 74: the Polish and Czech bill codes (research
      // internal notes §6). The
      // Polish hours differ per grid operator (rules pl_*); the Czech ones
      // are switched remotely, no preset hours. Fixer 86: the
      // 20-hour heating tariffs too (ČEZ, cez.cz "Přehled distribučních
      // sazeb elektřiny": D57d open, D45d/D56d closed since 1-4-2017 but
      // still on existing bills).
      // The Greek bill codes: Γ1 (one price) and Γ1Ν, the night tariff
      // with a cheaper "Night" rate (ΔΕΗ, "Οικιακό Νυχτερινό Τιμολόγιο
      // Γ1Ν", dei.gr/media/222hlxir/timok-xt-aug2021-g1n_nd.pdf, opened
      // 5 Dec 2026). Its hours, one set for the country: rule gr_g1n.
      'GR' => 'Γ1, Γ1Ν',
      'PL' => 'G11, G12, G12w',
      'CZ' => 'D01d/D02d, D25d/D26d (HDO), D45d/D56d/D57d',
      _ => null,
    };

/// Update 4 (u4onboard): the code of [b] on the bill for a preset whose
/// bill names its bands (ARERA, Italy: F1 dear, F2 middle, F3 cheap;
/// F23 is F2 and F3 together), else null. Not translated.
String? billBandCode(String? presetId, Band b) => switch ((presetId, b)) {
      ('it_f123', Band.peak) => 'F1',
      ('it_f123', Band.mid) => 'F2',
      ('it_f123', Band.offPeak) => 'F3',
      ('it_f1f23', Band.peak) => 'F1',
      ('it_f1f23', Band.offPeak) => 'F23',
      // fixer 36 (r94): Spain's 2.0TD periods (BOE, Circular 3/2020:
      // P1 dear, P2 middle, P3 cheap), Portugal's vazio and fora de vazio
      // (ERSE) and Ontario's OEB names, as on the bill (tariffs.json).
      ('es_20td' || 'es_20td_ceuta', Band.peak) => 'P1',
      ('es_20td' || 'es_20td_ceuta', Band.mid) => 'P2',
      ('es_20td' || 'es_20td_ceuta', Band.offPeak) => 'P3',
      ('pt_bi' || 'pt_bi_madeira' || 'pt_bi_acores' || 'pt_bi_semanal',
          Band.offPeak) =>
        'vazio',
      ('pt_bi' || 'pt_bi_madeira' || 'pt_bi_acores' || 'pt_bi_semanal',
          Band.peak) =>
        'fora de vazio',
      ('on_tou' || 'on_ulo', Band.peak) => 'On-peak',
      ('on_tou' || 'on_ulo', Band.mid) => 'Mid-peak',
      ('on_tou', Band.offPeak) => 'Off-peak',
      ('on_ulo', Band.offPeak) => 'Weekend off-peak',
      ('on_ulo', Band.low) => 'Ultra-low overnight',
      _ => null,
    };

/// "Goedkoper op vaste uren" without the hours yet (no preset, no own
/// block, no cheap weekend): the plan then counts with one price, so the
/// app asks for the hours. Not in Denmark, where the grid tariff fills in
/// (17–21 dear).
bool cheapHoursMissing(Contract? c, TariffPlace place) =>
    c != null &&
    c.kind == ContractKind.timeOfUse &&
    place.iso != 'DK' &&
    !presetsFor(place).any((p) => p.id == c.preset) &&
    c.blocks.isEmpty &&
    !c.weekendCheap &&
    !(weekendBlocksEnabled && c.weekendBlocks.isNotEmpty) &&
    !(seasonBlocksEnabled && c.seasonBlocks.isNotEmpty);

/// Why the plan counts with one price while [cheapHoursMissing]: the hours
/// were never chosen, or the chosen tariff no longer holds (its dates are
/// over, or this version of the app is too old to stand for it).
String cheapHoursMissingText(Contract? c, TariffPlace place) {
  final gone = tariffPresets
      .where((p) => p.id == c?.preset && !p.shownOn(placeNow()))
      .firstOrNull;
  return gone == null
      ? S.urenOntbreken
      : S.urenVerlopen(S.tariefNaam(gone.id, gone.name));
}

/// "22:00" for minutes after midnight.
String _hm(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60 % 24, m % 60));

/// The summary under a preset ("Goedkoop: 22:00–08:00, het hele weekend").
/// u1price (C42): the hours as they hold on [now] ([TouPreset.cheapHoursOn]).
/// Whether another of [all] has the same name as [p] in the app's language.
bool _sameName(List<TouPreset> all, TouPreset p) => all.any((o) =>
    o.id != p.id && S.tariefNaam(o.id, o.name) == S.tariefNaam(p.id, p.name));

String presetSummary(TouPreset p, {DateTime? now}) {
  final hours = p.cheapHoursOn(now);
  // A plan that is cheap in some months only: nothing to say in the rest.
  if (hours.isEmpty) return '';
  final weekend = _weekendCheapOn(p, hours, now ?? placeNow());
  // R12 #13: cheap the whole day reads "12:00 AM–12:00 AM" on a 12-hour
  // clock: said in words.
  return S.urenSamenvatting(
      hours == '00:00–24:00' ? S.heleDagUren : clockTexts(hours),
      weekend: weekend,
      feestdagen: p.holidaysCheap,
      zondag: !weekend && _sundayCheap(p, hours));
}

/// The weekend is cheap all day in the week of [now], read from the
/// rule's own bands on the next weekend days of its country
/// ([weekendDaysFor]): Israel's TAOZ has no peak on Friday and Saturday
/// from March to November, but does in winter, so no fixed flag.
bool _weekendCheapOn(TouPreset p, String hours, DateTime now) {
  if (p.weekendCheap) return true;
  final r = p.rule;
  if (r == null || r.where.isEmpty || hours == '00:00–24:00') return false;
  final day = DateTime(now.year, now.month, now.day);
  for (final wd in weekendDaysFor(r.where.first.cc)) {
    // Fix 24.2.1: by date fields, not 24-hour steps (DST).
    final d = DateTime(day.year, day.month, day.day + (wd - day.weekday) % 7);
    for (var h = 0; h < 24; h++) {
      if (p.bandAt(DateTime(d.year, d.month, d.day, h), false) !=
          Band.offPeak) {
        return false;
      }
    }
  }
  return true;
}

/// Update 4 (u4onboard): cheap all of Sunday while Saturday is not (Italy's
/// F1/F2/F3: Sunday is F3), read from the rule's own bands on a plain
/// Sunday and Saturday (22 and 21 November 2026, no holiday).
bool _sundayCheap(TouPreset p, String hours) {
  if (p.weekendCheap || hours == '00:00–24:00') return false;
  bool cheap(int day, int h) =>
      p.bandAt(DateTime(2026, 11, day, h), false) == Band.offPeak;
  return cheap(22, 12) && cheap(22, 19) && !(cheap(21, 12) && cheap(21, 19));
}

/// "Hoe betaal je je stroom?" with its four answers, the hint from the
/// bill, the hours (a preset or own hours) and, in Settings, the prices
/// per period. The same in the setup and in Settings.
class ContractFields extends StatefulWidget {
  final Contract? value;
  final TariffPlace place;
  final String? currency;

  /// The app has hourly prices here (data/day_prices.dart).
  final bool offersDynamic;

  /// The app had hourly prices here until 24 December 2026 and no longer
  /// may use them ([energinetPricesStopped]): "Elk uur een andere prijs"
  /// then says so ([S.contractUurGestopt]).
  final bool pricesStopped;

  /// Settings: the optional prices too.
  final bool showPrices;

  /// The one price per kWh all day ([Settings.ownPrice]), asked here for
  /// one price or "Weet ik niet" only when [onOnePrice] is set: with
  /// panels it is in "Je stroomprijs" (one place, one meaning).
  final double? onePrice;
  final ValueChanged<double?>? onOnePrice;
  final ValueChanged<Contract?> onChanged;

  /// Grote controle 1: the home has panels. Without, the line on what the
  /// app does with panels ([S.uurGeenZon]) is left out.
  final bool hasPanels;
  const ContractFields(
      {super.key,
      required this.value,
      required this.place,
      required this.currency,
      required this.offersDynamic,
      required this.onChanged,
      this.pricesStopped = false,
      this.showPrices = false,
      this.onePrice,
      this.onOnePrice,
      this.hasPanels = true});

  @override
  State<ContractFields> createState() => _ContractFieldsState();
}

class _ContractFieldsState extends State<ContractFields> {
  final _price = TextEditingController();
  final _onePrice = TextEditingController();
  final _bandPrices = {
    for (final b in Band.values) b: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    final c = widget.value;
    final cur = widget.currency;
    if (widget.onePrice != null && cur != null) {
      _onePrice.text = S.perKwhInput(widget.onePrice!, cur);
    }
    if (c != null && cur != null && c.currency == cur) {
      if (c.price != null) _price.text = S.perKwhInput(c.price!, cur);
      for (final e in c.prices.entries) {
        _bandPrices[e.key]!.text = S.perKwhInput(e.value, cur);
      }
    }
  }

  /// The contract this form last handed on ([_set]).
  Contract? _sent;

  /// A contract changed elsewhere ("Ongedaan maken") or of another kind:
  /// the fields say what is stored. The old amounts stayed in view, and
  /// the next key press stored them again.
  @override
  void didUpdateWidget(ContractFields old) {
    super.didUpdateWidget(old);
    final c = widget.value;
    if (!identical(c, old.value) &&
        (!identical(c, _sent) || c?.kind != old.value?.kind)) {
      _follow(_price, c?.price);
      for (final e in _bandPrices.entries) {
        _follow(e.value, c?.prices[e.key]);
      }
      if (!identical(c, _sent)) {
        for (final p in _pending.values) {
          p.clear();
        }
        _opened.clear();
        _extraBlock.clear();
      }
    }
    if (widget.onePrice != old.onePrice) _follow(_onePrice, widget.onePrice);
  }

  /// [field] shows [v]; what the user typed for the same amount stays.
  void _follow(TextEditingController field, double? v) {
    final cur = widget.currency;
    if (cur == null || _perKwhOrPence(field.text, cur) == v) return;
    field.text = v == null ? '' : S.perKwhInput(v, cur);
  }

  @override
  void dispose() {
    _price.dispose();
    _onePrice.dispose();
    for (final c in _bandPrices.values) {
      c.dispose();
    }
    super.dispose();
  }

  Contract get _c =>
      widget.value ?? Contract(kind: ContractKind.unknown, currency: widget.currency);

  void _set(Contract c) =>
      widget.onChanged(_sent = c.copyWith(currency: widget.currency));

  void _kind(ContractKind k) {
    if (k == _c.kind) return;
    var c = _c.copyWith(kind: k);
    // The contract's own price is the comparison price of fixed hours:
    // with one price (or "Weet ik niet") the price is the one in
    // [Settings.ownPrice] (Settings._mergeOnePrice).
    if (k == ContractKind.single || k == ContractKind.unknown) {
      // Review 3-5: the field says what is stored: a price shown after
      // switching back would not count. It is emptied once the change
      // holds ([didUpdateWidget]): "Doorgaan?" may still be a no.
      c = c.copyWith(clearPrice: true);
    }
    // The one preset there is (Spain, Portugal, Wallonia …) at once.
    if (k == ContractKind.timeOfUse && c.preset == null && c.blocks.isEmpty) {
      final d = defaultPresetFor(widget.place);
      if (d != null) c = c.copyWith(preset: d.id);
    }
    _set(c);
  }

  /// The prices typed; empty or wrong fields are left out.
  void _prices() {
    final cur = widget.currency;
    if (cur == null) return;
    // Only the periods shown now: a price left from another preset
    // would still count ([Settings.otherwiseBandPrice]).
    final shown = contractBands(_c, widget.place);
    final prices = <Band, double>{
      for (final e in _bandPrices.entries)
        if (shown.contains(e.key))
          if (_perKwhOrPence(e.value.text, cur) case final double v) e.key: v,
    };
    final one = _perKwhOrPence(_price.text, cur);
    // The weekend's and the season's own hours stay ([Contract.copyWith]).
    _set(_c.copyWith(
        prices: prices, price: one, clearPrice: one == null, currency: cur));
  }

  /// [c] (other hours chosen) with the prices its fields show: only the
  /// periods it uses ([contractBands]), and also a price typed for
  /// another choice before. Looking at a second tariff and back left the
  /// first one's prices in view, but no longer counted.
  Contract _bandsOnly(Contract c) {
    final cur = widget.currency;
    final shown = contractBands(c, widget.place);
    return c.copyWith(prices: {
      for (final b in shown)
        if ((cur == null
                ? null
                : _perKwhOrPence(_bandPrices[b]!.text, cur)) ??
            c.prices[b]
            case final double v)
          b: v,
    });
  }

  /// fixer 18 (kritisch-270 r54): every period of [bands] has a typed
  /// price and they are all the same (to 0.0001). Not for Australia (its
  /// middle period uses [_price]) or Denmark (the grid tariff still
  /// differs by the hour).
  bool _samePrices(List<Band> bands, TouPreset? preset) {
    final cur = widget.currency;
    if (cur == null || bands.length < 2) return false;
    if (widget.place.iso == 'DK') return false;
    if (preset?.id.startsWith('au_') ?? false) return false;
    final typed = <int>{};
    for (final b in bands) {
      final v = _perKwhOrPence(_bandPrices[b]!.text, cur);
      if (v == null) return false;
      typed.add((v * 10000).round());
    }
    return typed.length == 1;
  }

  /// 9.17: at least one period of [bands] has a typed price and another
  /// has none, so the savings stay in kWh ([TariffSchedule.priceAt]).
  /// Not for Australia or Denmark; periods without a field are left out.
  bool _somePrices(List<Band> bands, TouPreset? preset) {
    final cur = widget.currency;
    if (cur == null || bands.length < 2) return false;
    if (widget.place.iso == 'DK') return false;
    if (preset?.id.startsWith('au_') ?? false) return false;
    var typed = 0, empty = 0;
    for (final b in bands) {
      if (b == Band.low &&
          preset?.priceOf != null &&
          preset!.priceCurrency == null) {
        continue;
      }
      _perKwhOrPence(_bandPrices[b]!.text, cur) == null ? empty++ : typed++;
    }
    return typed > 0 && empty > 0;
  }

  /// 9.11: a cheap period ([Band.cheap]) typed dearer than a dear one.
  /// The planner ranks the periods, not the typed prices, so it would
  /// call the dear hours cheap; say so. The same exceptions as
  /// [_samePrices]; a period without a valid price is left out.
  bool _cheapAbove(List<Band> bands, TouPreset? preset) {
    final cur = widget.currency;
    if (cur == null || bands.length < 2) return false;
    if (widget.place.iso == 'DK') return false;
    if (preset?.id.startsWith('au_') ?? false) return false;
    double? maxCheap, minDear;
    for (final b in bands) {
      final v = _perKwhOrPence(_bandPrices[b]!.text, cur);
      if (v == null) continue;
      if (b.cheap) {
        if (maxCheap == null || v > maxCheap) maxCheap = v;
      } else if (minDear == null || v < minDear) {
        minDear = v;
      }
    }
    return maxCheap != null && minDear != null && maxCheap > minDear;
  }

  Widget _priceField(TextEditingController ctrl, String label, String key,
      {double? hint, ValueChanged<double?>? onPrice}) {
    final cur = widget.currency!;
    // P023-4 (open findings, 30 Nov 2026): a UK bill prints pence per kWh
    // ("24.50p"); typed without the "p" it is taken as pence, and the
    // field says how it was counted instead of showing an error.
    final pence = centsOnBill.contains(cur) && parsePerKwh(ctrl.text, cur) == null
        ? perKwhFromCents(ctrl.text, cur)
        : null;
    final bad = ctrl.text.trim().isNotEmpty &&
        _perKwhOrPence(ctrl.text, cur) == null;
    // u2price (D86): typed in cents ("32.5" from a bill in Rp./kWh): say
    // what is meant, as the own price's field does (setup_fields).
    final meant = bad ? perKwhFromCents(ctrl.text, cur) : null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      // The name above the box: in its border a long name is cut off at
      // large text (r4-b2, review 4, #24).
      child: LabelAbove(
        label: label,
        unit: unitLtr('${_unitOf(cur)}/kWh'),
        child: WhileTyping(builder: (context, typing) => TextField(
        textInputAction: TextInputAction.done,
        // The number pad has no return key on iOS, and Flutter does not
        // close the keyboard on a tap beside a field on phones: do so here.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        key: ValueKey(key),
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [latinDigitsFormatter],
        decoration: InputDecoration(
          hintText: hint == null ? null : S.perKwhInput(hint, cur),
          // The symbol where only this currency has it ("lei", "zł"),
          // as the own price's field (setup_fields TariffFields).
          // P061-0: left to right in Arabic and Hebrew too.
          // 9.8: as an icon, so the unit shows (and is read out) while
          // the field is still empty.
          suffixIcon: UnitSuffix(unitLtr('${_unitOf(cur)}/kWh')),
          suffixIconConstraints:
              const BoxConstraints(minWidth: 0, minHeight: 0),
          helperText:
              pence == null ? null : S.geteldAls(S.perKwhInput(pence, cur)),
          errorText: bad && !(typing && priceBegun(ctrl.text))
              ? (meant != null
                  ? S.tariefBedoelJe(S.perKwhInput(meant, cur))
                  : S.tariefFout)
              : null,
        ),
        onChanged: (_) {
          setState(() {});
          if (onPrice != null) {
            onPrice(_perKwhOrPence(ctrl.text, cur));
          } else {
            _prices();
          }
        },
      )),
      ),
    );
  }

  Widget _hourMenu(String label, int? value, ValueChanged<int> onSelected,
          String key) =>
      // 9.14: built anew when the clock style changes (DropdownMenu keeps
      // the old text in its field when only the entries change).
      KeyedSubtree(
        key: ValueKey('$key-${_hm(60)}'),
        child: sizedMenu(
        width: scaledMenuWidth(context, 150),
        menu: DropdownMenu<int>(
        key: ValueKey(key),
        expandedInsets: EdgeInsets.zero,
        // Fixer 19: the list grows with large text (the rows do), up to
        // 60 % of the screen, so more than three times stay in view.
        menuHeight: _menuHeight(context),
        label: Text(label),
        initialSelection: value,
        trailingIcon: menuArrow(context),
        selectedTrailingIcon: menuArrow(context, open: true),
        dropdownMenuEntries: [
          // u2price (D48): quarter hours (Czech HDO, 05:40 → 05:45 is
          // closer than 05:30 or 06:00; Economy 10).
          for (var m = 0; m < 1440; m += kOwnBlockStepMinutes)
            DropdownMenuEntry(value: m, label: _hm(m)),
        ],
        onSelected: (m) {
          if (m != null) onSelected(m);
        },
      )));

  static double _menuHeight(BuildContext context) {
    final grown = MediaQuery.textScalerOf(context).scale(300);
    final room = MediaQuery.sizeOf(context).height * 0.6;
    if (room <= 300) return room;
    return grown <= 300 ? 300 : (grown < room ? grown : room);
  }

  /// Fixer 19: removes own block row [i] of [w] (a stored block or the
  /// new row being filled in); the rows after it move up one place.
  void _removeBlock(int i, [_Own w = _Own.week]) {
    final blocks = w.of(_c);
    final pending = _pending[w]!;
    final moved = <int, (int?, int?)>{
      for (final e in pending.entries)
        if (e.key != i) (e.key > i ? e.key - 1 : e.key): e.value,
    };
    setState(() {
      pending
        ..clear()
        ..addAll(moved);
      final x = _extraBlock[w];
      if (x != null) _extraBlock[w] = x == i ? null : (x > i ? x - 1 : x);
    });
    if (i < blocks.length) {
      _set(w.put(_c, [...blocks]..removeAt(i)));
    }
  }

  /// Own block [i] of [w] (or a new one): from and to; stored once both
  /// are set.
  final _pending = {for (final w in _Own.values) w: <int, (int?, int?)>{}};

  /// kWeekendBlocks, kSeasonBlocks: the weekend's or the season's own
  /// hours switched on, before a block of them is stored.
  final _opened = <_Own>{};

  bool _isOpen(Contract c, _Own w) =>
      w.of(c).isNotEmpty || _opened.contains(w);

  /// The hours (and months) a switch took away, while this form is open:
  /// a tap by mistake on "Eigen uren in het weekend" wiped up to six
  /// blocks of two menus each. Switched on again, they are back.
  final _kept = <_Own, (List<HourBlock>, List<int>)>{};

  void _keep(_Own w) {
    if (w.of(_c).isNotEmpty) _kept[w] = (w.of(_c), _c.seasonMonths);
  }

  /// Switches the weekend's or the season's own hours on or off; off
  /// takes them out of the contract (and the season's months).
  void _open(_Own w, bool on) {
    setState(() {
      on ? _opened.add(w) : _opened.remove(w);
      _pending[w]!.clear();
      _extraBlock.remove(w);
    });
    if (on) {
      final kept = _kept[w];
      if (kept == null || w.of(_c).isNotEmpty) return;
      final c = w.put(_c, kept.$1);
      _set(w == _Own.season ? c.copyWith(seasonMonths: kept.$2) : c);
      return;
    }
    _keep(w);
    final c = w.put(_c, const []);
    _set(w == _Own.season ? c.copyWith(seasonMonths: const []) : c);
  }

  /// "Nog een goedkoop blok" under the rows of [w].
  Widget? _extraButton(Contract c, _Own w) {
    final blocks = w.of(c);
    if (blocks.isEmpty ||
        _shownBlocks(c, w) != blocks.length ||
        blocks.length >= kMaxOwnBlocks) {
      return null;
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: startEdgeLink(),
        key: ValueKey('${w.key}extra_blok'),
        icon: const AppIcon(Icons.add),
        label: Text(S.extraBlok),
        onPressed: () => setState(() => _extraBlock[w] = blocks.length),
      ),
    );
  }

  Widget _block(int i, [_Own w = _Own.week]) {
    final blocks = w.of(_c);
    final have = i < blocks.length ? blocks[i] : null;
    final pending = _pending[w]!;
    final p = pending[i] ?? (have?.fromMin, have?.toMin);
    final k = w.key;
    void put(int? from, int? to) {
      pending[i] = (from, to);
      if (from == null || to == null || from == to) {
        setState(() {});
        return;
      }
      final list = [...blocks];
      final b = HourBlock(from, to == 0 ? 1440 : to);
      if (i < list.length) {
        list[i] = b;
      } else {
        list.add(b);
      }
      _set(w.put(_c, list));
    }

    final theme = Theme.of(context);
    final row = Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _hourMenu(
              S.goedkoopVan, p.$1, (m) => put(m, p.$2), '${k}blok${i}_van'),
          _hourMenu(S.goedkoopTot, p.$2 == 1440 ? 0 : p.$2,
              (m) => put(p.$1, m), '${k}blok${i}_tot'),
          // Fixer 19: a block added by mistake can go again; one row
          // always stays.
          if (_shownBlocks(_c, w) > 1)
            TextButton(
              key: ValueKey('${k}blok${i}_weg'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => _removeBlock(i, w),
              child: Text(S.weghalen),
            ),
        ],
      );
    // 9.1/9.13: start and end the same is no block; it is not saved, so
    // say why instead of keeping the old block silently.
    final same = p.$1 != null && p.$2 != null && p.$1 == p.$2;
    // 9.19: only one of the two times: not saved either; say so.
    final half = (p.$1 == null) != (p.$2 == null);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: !same && !half
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row,
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(same ? S.blokGelijk : S.blokHalf,
                      key: ValueKey(
                          same ? '${k}blok${i}_gelijk' : '${k}blok${i}_half'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final c = _c;
    final dk = widget.place.iso == 'DK';
    final presets = presetsFor(widget.place);
    final preset = presets.where((p) => p.id == c.preset).firstOrNull;
    final ownHours = c.kind == ContractKind.timeOfUse && preset == null;
    final term = billTermFor(widget.place);
    final cur = widget.currency;
    final schedule = scheduleFor(c, widget.place, currency: cur);
    final bands = preset?.bands ??
        (schedule?.isDkGrid ?? false
            ? const <Band>[]
            : const [Band.offPeak, Band.peak]);
    Widget choice(ContractKind k, String label) => BigChoice(
        key: ValueKey('contract_${k.name}'),
        label: label,
        selected: c.kind == k,
        onTap: () => _kind(k));
    return CalmColumn(
      children: [
        choice(ContractKind.single, S.contractEen),
        choice(ContractKind.timeOfUse, S.contractVast),
        choice(ContractKind.dynamic, S.contractUur),
        choice(ContractKind.unknown, S.tariefWeetNiet),
        if (c.kind == ContractKind.unknown) ...[
          Text(S.contractHint, style: note),
          // Update 4 (u4onboard): the third answer too, where the app has
          // the hourly prices; else an hourly customer reads "één
          // meterstand" and picks one price for the whole day.
          if (widget.offersDynamic) ...[
            const SizedBox(height: 4),
            Text(S.contractHintUur,
                key: const ValueKey('contract_hint_uur'), style: note),
          ],
          if (term != null) ...[
            const SizedBox(height: 4),
            Text(S.contractHintLand(term), style: note),
          ],
        ],
        // update 3 (u3bron): the 17–21 wording only while the app uses
        // the Danish grid tariff ([dkGridShown]: not after its shelf
        // life or once revoked).
        if (dk && c.kind != ContractKind.dynamic &&
            c.kind != ContractKind.timeOfUse && dkGridShown()) ...[
          const SizedBox(height: 8),
          Text(S.contractDk, key: const ValueKey('contract_dk'), style: note),
        ],
        // Update 4 (u4onboard): what the app now does with the prices.
        if (c.kind == ContractKind.dynamic && widget.offersDynamic)
          Text(S.contractUurWel,
              key: const ValueKey('contract_uur_wel'), style: note),
        // fixer 18 (kritisch-270 r53): with Norgespris the energy price is
        // the same every hour (internal notes
        // 015-norway.md), though the supplier's app still shows spot prices.
        // Norgespris is offered in all of Norway (lov om Norgespris), so
        // the hint shows in every price zone, not only where the app
        // has day prices.
        if (widget.place.iso == 'NO' &&
            (c.kind == ContractKind.dynamic ||
                c.kind == ContractKind.unknown)) ...[
          const SizedBox(height: 4),
          Text(S.contractNorgespris,
              key: const ValueKey('contract_norgespris'), style: note),
        ],
        if (c.kind == ContractKind.dynamic && !widget.offersDynamic) ...[
          Text(widget.pricesStopped ? S.contractUurGestopt : S.contractUurGeen,
              key: const ValueKey('contract_uur_geen'), style: note),
          // R6-C (review 6, §7.1): what the app does then, and a way on:
          // the user's own cheap hours ("Mijn eigen uren").
          if (widget.hasPanels) ...[
            const SizedBox(height: 4),
            Text(S.uurGeenZon, style: note),
            // c5pkg4 (concurrentie p1 step 1b, [kNlUurWens]): in the
            // Netherlands one sentence on how sun and cheap hours meet
            // ([showsUurZonWintNl]).
            if (showsUurZonWintNl(netherlands: widget.place.iso == 'NL')) ...[
              const SizedBox(height: 4),
              Text(S.uurZonWintNl,
                  key: const ValueKey('uur_zon_wint_nl'), style: note),
            ],
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: startEdgeLink(),
              key: const ValueKey('uur_kies_zelf'),
              icon: const AppIcon(Icons.schedule),
              label: Text(S.uurKiesZelf),
              onPressed: () {
                setState(() => _ownChosen = true);
                _set(c.copyWith(kind: ContractKind.timeOfUse, clearPreset: true));
              },
            ),
          ),
          // R3-C (review 6, §7.6, E-15, P-33): a way to say "I want
          // this": it opens Feedback, where the user sends it; nothing
          // goes by itself. So the wish can be counted. c5pkg4
          // (concurrentie p1 step 1a): in the Netherlands too, with
          // [kNlUurWens] ([showsUurWilIk]); the hourly prices there wait
          // for a written licence, and the count of wishes helps decide.
          if (showsUurWilIk(widget.place.iso))
            NotUnderThirteen(child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: startEdgeLink(),
                key: const ValueKey('uur_wil_ik'),
                icon: const AppIcon(Icons.campaign_outlined),
                label: Text(S.uurWilIk),
                onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                        builder: (_) => const FeedbackScreen(
                            initialKind: FeedbackKind.idee))),
              ),
            )),
        ],
        if (c.kind == ContractKind.timeOfUse) ...[
          const SizedBox(height: 8),
          QuestionText(S.welkeUren),
          const SizedBox(height: 8),
          for (final p in presets)
            BigChoice(
              key: ValueKey('preset_${p.id}'),
              // T1 (u1taal): the tariff in the app's language. 14 Dec
              // 2026: two with the same name (the Dutch "Dubbeltarief" of
              // 23–7 and of 21–7) get their cheap hours in the title.
              label: _sameName(presets, p)
                  ? '${S.tariefNaam(p.id, p.name)} (${keepRanges(clockTexts(p.cheapHoursOn(null)))})'
                  : S.tariefNaam(p.id, p.name),
              subtitle: [
                if (presetSummary(p) case final t when t.isNotEmpty) t,
                // The rule book: what holds with these hours.
                if (p.remark == 'freeCap24') S.gratisTot24Kwh,
                if (p.proposal) S.nlVoorstel,
                // Fixer 59 (r152): the off-peak rate is often not lower
                // (research NL-T3).
                if (p.proposal) S.nlDalNietAltijdGoedkoper,
                S.bron(p.source),
              ].join('\n'),
              selected: c.preset == p.id,
              onTap: () => _set(_bandsOnly(c.copyWith(preset: p.id))),
            ),
          if (presets.isNotEmpty)
            BigChoice(
              key: const ValueKey('preset_eigen'),
              label: S.eigenUren,
              selected: ownHours && (c.blocks.isNotEmpty || _ownChosen),
              onTap: () => setState(() {
                _ownChosen = true;
                if (c.preset != null) {
                  _set(_bandsOnly(c.copyWith(clearPreset: true)));
                }
              }),
            ),
          if (presets.isEmpty || (ownHours && (c.blocks.isNotEmpty || _ownChosen))) ...[
            // u2price (D48): more than two blocks (Economy 10 has three,
            // Czech HDO up to six).
            for (var i = 0; i < _shownBlocks(c); i++) _block(i),
            ?_extraButton(c, _Own.week),
            SunSwitchTile(
              key: const ValueKey('weekend_goedkoop'),
              contentPadding: EdgeInsets.zero,
              title: WholeWords(child: Text(S.weekendGoedkoop)),
              // Saturday and Sunday: where the weekend is Friday and
              // Saturday, "weekend" alone would not say which days.
              // u2price (D26): the country's weekend ([weekendDaysFor]).
              subtitle: Text(weekendDaysText(widget.place.iso)),
              value: c.weekendCheap,
              onChanged: (v) {
                // A weekend cheap all day has no own hours of its own.
                if (v) {
                  _keep(_Own.weekend);
                  setState(() => _opened.remove(_Own.weekend));
                }
                _set(c.copyWith(
                    weekendCheap: v,
                    weekendBlocks:
                        v ? const [] : _kept[_Own.weekend]?.$1,
                    clearPreset: true));
              },
            ),
            // kWeekendBlocks: a weekend that is only partly cheap gets
            // its own hours, with the same rows as the week's.
            if (weekendBlocksEnabled &&
                !c.weekendCheap &&
                (c.blocks.isNotEmpty || c.weekendBlocks.isNotEmpty)) ...[
              SunSwitchTile(
                key: const ValueKey('weekend_eigen_uren'),
                contentPadding: EdgeInsets.zero,
                title: Text(S.weekendEigenUren),
                subtitle: Text(weekendDaysText(widget.place.iso)),
                value: _isOpen(c, _Own.weekend),
                onChanged: (v) => _open(_Own.weekend, v),
              ),
              if (_isOpen(c, _Own.weekend)) ...[
                for (var i = 0; i < _shownBlocks(c, _Own.weekend); i++)
                  _block(i, _Own.weekend),
                ?_extraButton(c, _Own.weekend),
              ],
            ],
            // kSeasonBlocks: other own hours in the months chosen here
            // (summer or winter); the hours above hold in the others.
            if (seasonBlocksEnabled &&
                (c.blocks.isNotEmpty || c.seasonBlocks.isNotEmpty)) ...[
              SunSwitchTile(
                key: const ValueKey('seizoen_eigen_uren'),
                contentPadding: EdgeInsets.zero,
                title: Text(S.seizoenEigenUren),
                subtitle: Text(S.seizoenUitleg),
                value: _isOpen(c, _Own.season),
                onChanged: (v) => _open(_Own.season, v),
              ),
              if (_isOpen(c, _Own.season)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(S.seizoenMaanden,
                      key: const ValueKey('seizoen_maanden_vraag')),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var m = 1; m <= 12; m++)
                      FilterChip(
                        key: ValueKey('seizoen_maand_$m'),
                        label: Text(_monthLabel(m)),
                        avatar: ChoiceMark(
                            selected: c.seasonMonths.contains(m),
                            multi: true),
                        selected: c.seasonMonths.contains(m),
                        chipAnimationStyle: chipMotion(context),
                        onSelected: (v) => _set(c.copyWith(seasonMonths: [
                          for (var x = 1; x <= 12; x++)
                            if (x == m ? v : c.seasonMonths.contains(x)) x,
                        ])),
                      ),
                  ],
                ),
                for (var i = 0; i < _shownBlocks(c, _Own.season); i++)
                  _block(i, _Own.season),
                ?_extraButton(c, _Own.season),
                // Round C1 (A6): hours without a month hold nowhere
                // ([Contract.bandAt]); on weekend days the weekend's own
                // hours (or the whole cheap weekend) come first.
                if (c.seasonBlocks.isNotEmpty && c.seasonMonths.isEmpty)
                  Padding(
                    key: const ValueKey('seizoen_geen_maand'),
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(S.seizoenGeenMaand, style: note),
                  )
                else if (c.seasonBlocks.isNotEmpty &&
                    (c.weekendCheap ||
                        (weekendBlocksEnabled && c.weekendBlocks.isNotEmpty)))
                  Padding(
                    key: const ValueKey('seizoen_weekend_voorrang'),
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(S.seizoenWeekendVoorrang, style: note),
                  ),
              ],
            ],
            // P022-2 (open findings, 30 Nov 2026): in France an HP/HC
            // meter has 8 off-peak hours a day (CRE, see
            // internal notes); typed
            // blocks that add up to less may miss one (the new afternoon
            // block). Only below 8 hours: the text says a block is
            // missing, which is wrong for too many hours. A hint only;
            // saving is never blocked.
            if (widget.place.iso == 'FR' &&
                c.blocks.isNotEmpty &&
                !c.weekendCheap &&
                ownBlockMinutes(c.blocks) < 8 * 60)
              Padding(
                key: const ValueKey('fr_acht_uren'),
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.frAchtUren(S.duurKort(ownBlockMinutes(c.blocks))),
                    style: note),
              ),
            // u2price (D52): own hours hold all year; in France the
            // off-peak hours can change with the season (Enedis).
            // Round C1 (A7): not once the season's own hours are filled
            // in ([kSeasonBlocks]): then they change by themselves.
            if (widget.place.iso == 'FR' &&
                !(seasonBlocksEnabled &&
                    c.seasonBlocks.isNotEmpty &&
                    c.seasonMonths.isNotEmpty))
              Padding(
                key: const ValueKey('fr_seizoen'),
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.frSeizoenUren, style: note),
              ),
            // Core batch (P022-0): Tempo has a colour per day and six
            // prices; the app knows neither yet.
            if (widget.place.iso == 'FR')
              Padding(
                key: const ValueKey('fr_tempo'),
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.frTempoNoot, style: note),
              ),
            // update 4 (a50 #28): Economy 7 meters that stay on GMT start
            // an hour later on the clock in summer; own hours do not move.
            if (usesBritishClock(widget.place.iso))
              Padding(
                key: const ValueKey('gb_wintertijd'),
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.gbWintertijdUren, style: note),
              ),
            // kMeterOnGmt: the user says the meter stays on GMT.
            if (usesBritishClock(widget.place.iso) && meterOnGmtEnabled)
              SunSwitchTile(
                key: const ValueKey('gb_meter_gmt'),
                contentPadding: EdgeInsets.zero,
                title: Text(S.gbMeterOpGmt),
                value: c.meterOnGmt,
                onChanged: (v) => _set(c.copyWith(meterOnGmt: v)),
              ),
          ],
          // No hours yet: say what the plan does until then.
          if (cheapHoursMissing(c, widget.place))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(cheapHoursMissingText(c, widget.place),
                  key: const ValueKey('uren_ontbreken'), style: note),
            ),
        ],
        if (widget.showPrices && cur != null) ...[
          if (c.kind == ContractKind.single ||
              (c.kind == ContractKind.unknown && !dk)) ...[
            if (widget.onOnePrice != null) ...[
              const SizedBox(height: 12),
              QuestionText(S.prijzenVraag),
              _priceField(_onePrice, S.prijsPerKwh, 'prijs_een',
                  onPrice: widget.onOnePrice),
            ],
          ] else if (c.kind == ContractKind.timeOfUse &&
              schedule != null &&
              bands.isNotEmpty) ...[
            const SizedBox(height: 12),
            QuestionText(S.prijzenVraag),
            for (final b in bands)
              // Solar Sharer's free hours need no price.
              if (!(b == Band.low && preset?.priceOf != null &&
                  preset!.priceCurrency == null))
                _priceField(
                    b == Band.mid && preset?.id.startsWith('au_') == true
                        ? _price
                        : _bandPrices[b]!,
                    // Update 4 (u4onboard): the band as the bill names
                    // it (Italy: F1, F2, F3 or F23).
                    switch (billBandCode(preset?.id, b)) {
                      final code? => '${S.bandNaam(b)} ($code)',
                      null => S.bandNaam(b),
                    },
                    'prijs_${b.name}',
                    hint: preset?.priceCurrency == cur
                        ? preset?.priceOf?.call(b, placeNow())
                        : null),
            // fixer 18 (kritisch-270 r54): the planner ranks the periods,
            // not the typed prices; the same price everywhere: say so.
            if (_samePrices(bands, preset))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.tariefPrijzenGelijk,
                    key: const ValueKey('prijzen_gelijk'), style: note),
              ),
            if (_cheapAbove(bands, preset))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.vergelijkGoedkoopHoger,
                    key: const ValueKey('prijzen_omgekeerd'), style: note),
              ),
            // 9.17: some periods priced, others not: no amount then.
            if (_somePrices(bands, preset))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.prijsAndereOok,
                    key: const ValueKey('prijs_andere_ook'), style: note),
              ),
            if (preset?.priceSource != null && preset!.priceCurrency == cur)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(S.bron(preset.priceSource!), style: note),
              ),
            // Optional: one price to compare with ("Past je contract bij
            // je?" in the overview). Solar Sharer uses this field already.
            // The long question above the field: a field's label is one
            // line and was cut off ("… (om te vergelijk…").
            if (!(preset?.id.startsWith('au_') ?? false)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: WholeWords(child: Text(S.prijsEenVergelijk,
                    key: const ValueKey('prijs_een_vergelijk_vraag'),
                    style: note)),
              ),
              _priceField(_price, S.prijsPerKwh, 'prijs_een_vergelijk'),
            ],
          ],
        ],
      ],
    );
  }

  bool _ownChosen = false;
  /// u2price (D48): the index of a new block being filled in, if any,
  /// per list of own hours.
  final _extraBlock = <_Own, int?>{};

  /// The block rows of [w] to show: every stored block, plus one being
  /// added.
  int _shownBlocks(Contract c, [_Own w = _Own.week]) {
    final blocks = w.of(c);
    final n = blocks.isEmpty ? 1 : blocks.length;
    final x = _extraBlock[w];
    return x != null && x >= n ? x + 1 : n;
  }
}

/// Which own cheap hours a row of blocks edits: the usual ones,
/// the weekend's ([kWeekendBlocks]) or the season's ([kSeasonBlocks]).
/// [key] starts the keys of its rows ("weekend_blok0_van").
enum _Own {
  week(''),
  weekend('weekend_'),
  season('seizoen_');

  final String key;
  const _Own(this.key);

  List<HourBlock> of(Contract c) => switch (this) {
        _Own.week => c.blocks,
        _Own.weekend => c.weekendBlocks,
        _Own.season => c.seasonBlocks,
      };

  /// [c] with [blocks] as these own hours (own hours: no preset).
  Contract put(Contract c, List<HourBlock> blocks) => switch (this) {
        _Own.week => c.copyWith(blocks: blocks, clearPreset: true),
        _Own.weekend => c.copyWith(weekendBlocks: blocks, clearPreset: true),
        _Own.season => c.copyWith(seasonBlocks: blocks, clearPreset: true),
      };
}

/// A month's name as a chip's label ("Juli"; [S.maandNaam] is the name
/// inside a sentence).
String _monthLabel(int month) {
  final m = S.maandNaam(month);
  return m.isEmpty ? m : '${m[0].toUpperCase()}${m.substring(1)}';
}

/// A price per kWh as typed ([parsePerKwh]); for pounds also in pence
/// without the "p" ("24.5" is 0.245), as on every UK bill (P023-4).
double? _perKwhOrPence(String text, String cur) =>
    parsePerKwh(text, cur) ??
    (centsOnBill.contains(cur) ? perKwhFromCents(text, cur) : null);

/// The minutes a day the typed cheap blocks hold together, each minute
/// once (blocks that overlap count once; a block over midnight counts to
/// the next morning, as [HourBlock.contains]). P022-2, 9.1.
int ownBlockMinutes(List<HourBlock> blocks) {
  var sum = 0;
  for (var m = 0; m < 24 * 60; m++) {
    if (blocks.any((b) => b.contains(m))) sum++;
  }
  return sum;
}

/// The contract's answer in one line (Settings summary).
String contractSummary(Contract? c, TariffPlace place) {
  switch (c?.kind ?? ContractKind.unknown) {
    case ContractKind.single:
      return S.contractEen;
    case ContractKind.dynamic:
      return S.contractUur;
    case ContractKind.unknown:
      return S.tariefWeetNiet;
    case ContractKind.timeOfUse:
      final p = presetsFor(place).where((p) => p.id == c!.preset).firstOrNull;
      if (p != null) return S.veld(S.contractVast, S.tariefNaam(p.id, p.name));
      if (c!.blocks.isNotEmpty) {
        return S.veld(S.contractVast, c.blocks.map((b) => rangeText(_hm(b.fromMin), _hm(b.toMin))).join(S.listSeparator));
      }
      return S.contractVast;
  }
}

/// Round C1 (A3): the own weekend and season hours, as a second line
/// under [contractSummary] ("Za – Zo: 11:00–17:00 · Juni – september:
/// 11:00–15:00"), so what was typed shows in Settings. Null with a
/// preset, other contracts, or none of these hours. Season hours without
/// a month hold nowhere ([Contract.bandAt]): left out.
String? contractSummaryMore(Contract? c, TariffPlace place) {
  if (c == null || c.kind != ContractKind.timeOfUse) return null;
  if (presetsFor(place).any((p) => p.id == c.preset)) return null;
  String hours(List<HourBlock> blocks) => blocks
      .map((b) => rangeText(_hm(b.fromMin), _hm(b.toMin)))
      .join(S.listSeparator);
  final parts = [
    if (c.weekendCheap)
      S.weekendGoedkoop
    else if (weekendBlocksEnabled && c.weekendBlocks.isNotEmpty)
      S.veld(weekendDaysText(place.iso), hours(c.weekendBlocks)),
    if (seasonBlocksEnabled &&
        c.seasonBlocks.isNotEmpty &&
        c.seasonMonths.isNotEmpty)
      S.veld(_monthsText(c.seasonMonths), hours(c.seasonBlocks)),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// [months] (1-12) as short as it reads: runs of following months as
/// "Juni – september" (over New Year too: "November – maart"), the rest
/// one by one.
String _monthsText(List<int> months) {
  final set = months.where((m) => m >= 1 && m <= 12).toSet();
  if (set.length == 12) {
    return rangeText(_monthLabel(1), S.maandNaam(12), noBreak: true);
  }
  // Start each run at a month whose month before is not chosen.
  final runs = <(int, int)>[];
  for (var m = 1; m <= 12; m++) {
    if (!set.contains(m) || set.contains(m == 1 ? 12 : m - 1)) continue;
    var end = m;
    while (set.contains(end == 12 ? 1 : end + 1)) {
      end = end == 12 ? 1 : end + 1;
    }
    runs.add((m, end));
  }
  return [
    for (final (i, (from, to)) in runs.indexed)
      () {
        final a = i == 0 ? _monthLabel(from) : S.maandNaam(from);
        if (from == to) return a;
        return rangeText(a, S.maandNaam(to), noBreak: true);
      }(),
  ].join(S.listSeparator);
}

// r4-m3 (review 4, #44 #41 #51): the own price formula for hourly prices,
// last year's export, and how a price per kWh is written.

/// A price per kWh in [iso] as money is written: two decimals ("€ 0,05"),
/// three only below one cent ("€ 0,004"); a currency with three decimals
/// keeps them, one without cents has none.
String perKwhMoney(String iso, double v) =>
    // P060-3: one rule with the why texts ([perKwhDigits]): a cheap
    // exchange hour of €0,045 reads the same on the strip and in "Zo
    // rekenen we".
    S.moneyEstimate(iso, v, digits: perKwhDigits(iso, v));

/// A percentage as typed ("21" or "9,5"); null when it is no number from
/// 0 to 50.
double? parseVatPercent(String text) {
  final t = text.trim().replaceAll('%', '').replaceAll(',', '.').trim();
  final v = double.tryParse(t);
  return v == null || !v.isFinite || v < 0 || v > 50 ? null : v;
}

/// "Je eigen prijs per kWh" (review-4 #44): what comes on top of the
/// exchange price, from the bill. Saved on every change; all fields empty
/// removes it. Only in EUR (the exchange prices are in EUR).
class AllInFormulaScreen extends StatefulWidget {
  final Settings settings;
  const AllInFormulaScreen({super.key, required this.settings});

  @override
  State<AllInFormulaScreen> createState() => _AllInFormulaScreenState();
}

class _AllInFormulaScreenState extends State<AllInFormulaScreen> {
  final _tax = TextEditingController();
  final _markup = TextEditingController();
  final _vat = TextEditingController();

  Settings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    final f = s.allInFormula?.currency == s.currency ? s.allInFormula : null;
    final cur = s.currency;
    if (f != null && cur != null) {
      _tax.text = S.perKwhInput(f.taxPerKwh, cur);
      _markup.text = S.perKwhInput(f.markupPerKwh, cur);
      _vat.text = S.decimalShort(f.vatPercent, digits: 2);
    }
  }

  @override
  void dispose() {
    _tax.dispose();
    _markup.dispose();
    _vat.dispose();
    super.dispose();
  }

  /// A tax or markup as typed: at most [kAllInMaxPerKwh] (core batch,
  /// P020-0), the limit [AllInFormula.fromJson] keeps.
  static double? _amount(String text, String cur) {
    final v = parsePerKwh(text, cur, zeroOk: true);
    return v == null || v > kAllInMaxPerKwh ? null : v;
  }

  /// What a too high amount probably meant: the same typed in cents or
  /// øre ("11,5" for 0,115).
  static double? _meant(String text, String cur) {
    if (currencyDecimals(cur) == 0) return null;
    final v = perKwhNumber(text, cur);
    if (v == null || v <= (_centsFrom[cur] ?? kAllInMaxPerKwh)) return null;
    return v / 100 <= kAllInMaxPerKwh ? v / 100 : null;
  }

  /// Above this a tax or markup was probably typed in cents ("1,5" for
  /// 0,015): saved as typed, with the same hint. Currencies not listed
  /// (DKK, SEK, NOK: whole units are small) only past [kAllInMaxPerKwh].
  static const _centsFrom = {'EUR': 0.5, 'GBP': 0.5, 'CHF': 0.5, 'USD': 0.5};

  /// The formula typed, or null while a field is empty or wrong.
  AllInFormula? get _typed {
    final cur = s.currency;
    if (cur == null) return null;
    final tax = _amount(_tax.text, cur);
    final markup = _amount(_markup.text, cur);
    final vat = parseVatPercent(_vat.text);
    if (tax == null || markup == null || vat == null) return null;
    return AllInFormula(
        taxPerKwh: tax, markupPerKwh: markup, vatPercent: vat, currency: cur);
  }

  Future<void> _changed() async {
    setState(() {});
    final empty = [_tax, _markup, _vat].every((c) => c.text.trim().isEmpty);
    final f = _typed;
    if (f == null && !empty) return;
    if (f == s.allInFormula) return;
    s.allInFormula = f;
    // 9.11: a phone that cannot store says so.
    Future<void> store() async {
      await saveOrSay(context, s, where: 'formula.save', retry: store);
    }

    await store();
  }

  Widget _field(TextEditingController c, String label, String key,
      {required bool percent}) {
    final cur = s.currency!;
    final bad = c.text.trim().isNotEmpty &&
        (percent
            ? parseVatPercent(c.text) == null
            : _amount(c.text, cur) == null);
    final meant = !percent && c.text.trim().isNotEmpty
        ? _meant(c.text, cur)
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: LabelAbove(
        label: label,
        unit: percent ? '%' : unitLtr('${_unitOf(cur)}/kWh'),
        child: WhileTyping(builder: (context, typing) => TextField(
          textInputAction: TextInputAction.done,
          // The number pad has no return key on iOS, and Flutter does not
          // close the keyboard on a tap beside a field on phones: do so here.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          key: ValueKey(key),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [latinDigitsFormatter],
          decoration: InputDecoration(
            // Allowed but probably cents: a hint, no error.
            helperText: !bad && meant != null
                ? S.tariefBedoelJe(S.perKwhInput(meant, cur))
                : null,
            suffixIcon:
                UnitSuffix(percent ? '%' : unitLtr('${_unitOf(cur)}/kWh')),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            errorText: !bad || typing && !percent && priceBegun(c.text)
                ? null
                : percent
                    ? S.btwFout
                    : (meant != null
                        ? S.tariefBedoelJe(S.perKwhInput(meant, cur))
                        : S.tariefFout),
          ),
          onChanged: (_) => _changed(),
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cur = s.currency;
    final f = _typed;
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.allInTitel))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.allInUitleg, style: theme.textTheme.bodyMedium),
            // Review 5, §2.18 (r5-e): in Denmark the grid tariff of the
            // hour is added by the app (the picked grid company).
            if (cur == 'DKK') ...[
              const SizedBox(height: 8),
              Text(s.dkGridFor == null ? S.allInNettariefKies : S.allInNettarief,
                  key: const ValueKey('allin_nettarief'),
                  style: theme.textTheme.bodyMedium),
              // fixer 18 (kritisch-270 r53): Energinet's own tariffs per
              // kWh are not in the grid company's tariff (tool/prijzen.py).
              const SizedBox(height: 8),
              Text(S.allInEnerginet,
                  key: const ValueKey('allin_energinet'),
                  style: theme.textTheme.bodyMedium),
            ],
            // fixer 18 (kritisch-270 r50): in EUR (Germany, Luxembourg)
            // the formula has no grid part; the grid fee per kWh goes in
            // the taxes field.
            if (cur == 'EUR') ...[
              const SizedBox(height: 8),
              Text(S.allInNetzentgelt,
                  key: const ValueKey('allin_netzentgelt'),
                  style: theme.textTheme.bodyMedium),
            ],
            if (cur != null) ...[
              _field(_tax, S.allInBelasting, 'allin_belasting',
                  percent: false),
              _field(_markup, S.allInOpslag, 'allin_opslag', percent: false),
              _field(_vat, S.allInBtw, 'allin_btw', percent: true),
              if (f != null) ...[
                const SizedBox(height: 12),
                // A check of the sum: what an exchange price of 0.10 per
                // kWh becomes (an example, not a price of today).
                Text(
                    S.allInVoorbeeld(
                        perKwhMoney(cur, allInExampleExchange(cur)),
                        perKwhMoney(
                            cur, f.perKwhLocal(allInExampleExchange(cur)))),
                    key: const ValueKey('allin_voorbeeld'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                // P020-2 (open findings, 30 Nov 2026): in Denmark the
                // grid company's tariff is not in this example, but the
                // app does count it in every real amount.
                if (cur == 'DKK')
                  Text(S.allInZonderNettarief,
                      key: const ValueKey('allin_zonder_net'),
                      style: theme.textTheme.bodyMedium),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// "kWh teruggeleverd vorig jaar (van je jaarafrekening)" (review-4 #41,
/// NL): optional, whole kWh, saved on every change.
class ExportedKwhField extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const ExportedKwhField(
      {super.key, required this.settings, required this.onChanged});

  @override
  State<ExportedKwhField> createState() => _ExportedKwhFieldState();
}

/// Whole kWh from 1 to 100 000, spaces and groups of three after a dot
/// or a comma as thousands ("3.500", "3,500"); null otherwise. Batch UI
/// (P060-0): as [parseYearlyKwh], so "3,500" is no longer refused and
/// "2.5" no longer read as 25.
int? parseExportedKwh(String text) {
  // Group S (round 4): read as the yearly yield is ([yearlyKwhNumber]),
  // so "3500 kWh", "3'500" and "3.500,0" count here too.
  final v = yearlyKwhNumber(text);
  if (v == null || v != v.roundToDouble()) return null;
  return v < 1 || v > maxExportedKwh ? null : v.round();
}

/// The most kWh a year [ExportedKwhField] takes.
const maxExportedKwh = 100000;

/// Group S (round 4): what is wrong with the exported kWh as typed; null
/// when it counts or is empty. A whole number outside 1 ..
/// [maxExportedKwh] says the range ("0" heard "Vul het hele getal in").
String? exportedKwhError(String text) {
  if (text.trim().isEmpty || parseExportedKwh(text) != null) return null;
  final v = yearlyKwhNumber(text);
  if (v == null || v != v.roundToDouble()) return S.jaarOpbrengstFout;
  return S.detailBereik(
      '1', S.groupThousands(maxExportedKwh.toString()), 'kWh');
}

class _ExportedKwhFieldState extends State<ExportedKwhField> {
  late final _c = TextEditingController(
      text: widget.settings.exportedKwhLastYear?.toString() ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _changed() async {
    final s = widget.settings;
    final v = parseExportedKwh(_c.text);
    setState(() {});
    if (v == null && _c.text.trim().isNotEmpty) return;
    if (v == s.exportedKwhLastYear) return;
    s.exportedKwhLastYear = v;
    // 9.11: a phone that cannot store says so; told on only once stored.
    Future<void> store() async {
      if (await saveOrSay(context, s, where: 'exported.save', retry: store)) {
        widget.onChanged();
      }
    }

    await store();
  }

  @override
  Widget build(BuildContext context) {
    final error = exportedKwhError(_c.text);
    return LabelAbove(
      label: S.voorproefVeld,
      unit: 'kWh',
      child: TextField(
        textInputAction: TextInputAction.done,
        // The number pad has no return key on iOS, and Flutter does not
        // close the keyboard on a tap beside a field on phones: do so here.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        key: const ValueKey('voorproef_kwh'),
        controller: _c,
        keyboardType: TextInputType.number,
        inputFormatters: const [latinDigitsFormatter],
        decoration: InputDecoration(
          suffixIcon: const UnitSuffix('kWh'),
          suffixIconConstraints:
              const BoxConstraints(minWidth: 0, minHeight: 0),
          // Said in words, not only a red line: the same rule (a whole
          // number) as the yearly kWh field, so its sentence.
          errorText: error,
        ),
        onChanged: (_) => _changed(),
      ),
    );
  }
}

/// u2price (D26): the weekend days of the country [iso], as the switch
/// and the car's chip name them ("za – zo"; Friday and Saturday in
/// Israel, [weekendDaysFor]).
String weekendDaysText(String iso) {
  final d = weekendDaysFor(iso);
  // update 3 (u3bron): one day where the weekend is one day (Iran).
  if (d.length == 1) return S.weekdagKort(d.first);
  return '${S.weekdagKort(d.first)} – ${S.weekdagKort(d.last)}';
}

/// u2price (D48): at most this many own cheap blocks a day, in steps of
/// [kOwnBlockStepMinutes] (own choice: Czech HDO schedules have up to six
/// blocks; a quarter hour is the app's planning step).
const kMaxOwnBlocks = 6;
const kOwnBlockStepMinutes = 15;

/// The currency's symbol where only it has one ("lei", "zł", "€"), else
/// its code ("\$" is also the Australian one), as [TariffFields] shows it.
String _unitOf(String cur) => priceUnitOf(cur);
