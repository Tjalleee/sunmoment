// The app earns itself back (internal notes §7b,
// brainstorm-2026-11.md §20): one explanation in the first week, and one
// calm card once the measured saving reaches the price paid.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart' show playStoreUrl;
import '../../core/day_plan.dart' show TimerKind;
import '../../core/day_sentence.dart' show smallAfterColon;
import '../../core/place_clock.dart';
import '../../core/shift_share.dart' show shiftShareOf;
import '../../billing/shop.dart';
import '../../data/access.dart';
import '../../data/earn_back.dart';
import '../../data/settings.dart';
import '../../data/shift_log.dart';
import '../../data/sun_log.dart';
import '../../feedback/error_log.dart';
import '../../feedback/review_ask.dart' show markReviewAfterEarnedBack;
import '../../feedback/system.dart';
import '../../l10n/strings.dart';
import '../icon_scale.dart' show scaledIconSize, shareIcon;
import '../month_share.dart' show storeLine;
import '../savings_screen.dart';
import '../theme.dart';
import '../why_sheet.dart';
import '../why_text.dart';
import '../tip_jar_row.dart';
import '../../billing/tip_jar.dart' show kTipJar;
import '../app_icon.dart';
import '../section_heading.dart';

/// Closed for good ("Begrepen").
const _firstWeekClosedKey = 'first_week_card_closed_v1';

/// The first week of the trial: one short "zo werkt het", until closed.
class FirstWeekCard extends StatefulWidget {
  final Settings settings;
  final Access access;

  /// Group P (round 4): whether the plan on the screen has the button
  /// the hint names ("Timer gezet" / "Aangezet"); false on the plan for
  /// tomorrow or once every run is over: the hint leaves it out.
  final bool button;
  const FirstWeekCard(
      {super.key,
      required this.settings,
      required this.access,
      this.button = true});

  /// The trial's first seven days. u2a11y (D90): calendar days on the
  /// town's clock, as dayOfUse and the trial counter: the card no longer
  /// goes at the hour the trial started, mid-evening.
  static bool inFirstWeek(Access a, DateTime nowUtc) {
    final start = a.trialStartUtc;
    if (start == null || !a.inTrial(nowUtc)) return false;
    if (nowUtc.isBefore(start)) return false;
    return daysBetween(placeFields(start), placeFields(nowUtc)) < 7;
  }

  /// Whether the card has something to say now (r5-g, card_budget.dart):
  /// the first week, not closed. Reads only.
  static Future<bool> due(Access a) async {
    if (!inFirstWeek(a, utcNow())) return false;
    try {
      return !(await SharedPreferencesAsync().getBool(_firstWeekClosedKey) ??
          false);
    } catch (_) {
      return false;
    }
  }

  @override
  State<FirstWeekCard> createState() => _FirstWeekCardState();
}

class _FirstWeekCardState extends State<FirstWeekCard> {
  bool _show = false;

  /// "Ongeveer € 10–70 per jaar" for a home with panels on the grid where
  /// the country has an amount ([Strings.besparingDelen]); else null.
  static String? _amount(Settings s) => firstWeekAmountParts(s)?.kop;

  static String? _basis(Settings s) => firstWeekAmountParts(s)?.uitleg;

  /// The year net metering ends for this home, while it still nets (the
  /// country's known end, [Country.nettingEnds]); else null.
  /// Update 4 (u4onboard): only once the household said it nets without
  /// feed-in costs per kWh ([Settings.nettingFreeOn], as the trial reads
  /// it). Kernflow §3.6, "Keuze (Nederland)": everyone starts with the
  /// usual line; "levert weinig op" never before that was asked.
  static int? _netsUntil(Settings s) {
    final end = s.country.nettingEnds;
    final now = placeNow();
    return end != null && now.isBefore(end) && s.nettingFreeOn(now)
        ? end.year
        : null;
  }

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    if (!FirstWeekCard.inFirstWeek(widget.access, utcNow())) return;
    var closed = true;
    try {
      closed = await SharedPreferencesAsync().getBool(_firstWeekClosedKey) ??
          false;
    } catch (_) {
      // Unreadable: as closed, the card stays away.
    }
    if (!closed && mounted) setState(() => _show = true);
  }

  Future<void> _close() async {
    setState(() => _show = false);
    try {
      await SharedPreferencesAsync().setBool(_firstWeekClosedKey, true);
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('eerste_week'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                  S.eersteWeek(
                      panelen: widget.settings.hasPanels ||
                          widget.settings.offGrid != null,
                      // u2fix: the button's own word, as Today chooses
                      // it (timer not known or none: "Aangezet").
                      timer: !timerUnknown(widget.settings) &&
                          widget.settings.toAppliances().any(
                              (a) => a.timerKind != TimerKind.none),
                      knop: widget.button),
                  style: theme.textTheme.bodyMedium),
            ),
            // r5-b (review 5, §5.6): what it can save, moved here from the
            // welcome screen, once the plan has been seen.
            if (_amount(widget.settings) case final kop?)
              Padding(
                key: const ValueKey('eerste_week_bedrag'),
                padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
                // R5-B (user test, 1): while the household still nets,
                // that comes first: the time of day changes little on
                // the bill until netting ends.
                child: Text(
                    switch (_netsUntil(widget.settings)) {
                      // Update 4 (u4onboard): "Daarna: ongeveer …", a
                      // small letter after the colon.
                      final year? =>
                        S.eersteWeekSaldeert(smallAfterColon(kop), year),
                      null => S.eersteWeekBedrag(kop),
                    },
                    style: theme.textTheme.bodyMedium),
              ),
            // Fixer 2: never the amount without its conditions.
            if (_basis(widget.settings) case final basis?)
              Padding(
                key: const ValueKey('eerste_week_basis'),
                padding: const EdgeInsetsDirectional.only(top: 4, end: 8),
                child: Text(basis,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _close, child: Text(S.begrepen)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Group W (round 5): with an own tariff that counts now (not only from
/// the end of netting, not one day's hourly gap) its amounts, as every
/// other card counts them; else the country's.
@visibleForTesting
({String kop, String uitleg, String extra})? firstWeekAmountParts(
    Settings s) {
  if (!s.hasPanels || s.offGrid != null) return null;
  final c = s.savings;
  final g = c.gap;
  final share = shiftShareOf(s.toPvSystem(), s.lat, s.lon);
  if (c.own && g != null && g.fromYear == null && !s.exportHourlyHere) {
    return S.besparingDelenEigen(g, share: share);
  }
  return S.besparingDelen(s.country,
      cc: s.placeCc,
      region: s.region,
      adm: s.placeAdm,
      town: s.ruleTown,
      legacyNetting: s.legacyNetting,
      plugIn: s.plugInSolar,
      share: share);
}

/// Fixer 2: what the amount of [_amount] rests on ("Vanaf 2027, als je
/// wasmachine, vaatwasser en droger …"), as the welcome card shows it
/// under the amount; null where [_amount] is null.
/// "SunMoment heeft zich terugverdiend": once the money measured since
/// the start (a lower bound, data/earn_back.dart) reaches what was paid
/// (or, bought before that was kept, the store's price here). Bought
/// only, money only where the app knows it, never while the household
/// nets. Shown on that first day only, until closed; never again.
class EarnedBackCard extends StatefulWidget {
  final Settings settings;
  final SunLog sun;
  const EarnedBackCard(
      {super.key, required this.settings, required this.sun});

  /// Whether the card shows today (r5-g, card_budget.dart), as [_read]
  /// decides it but without keeping the first day: bought, the saving
  /// reached the price, and not shown on another day or closed.
  static Future<bool> due(Settings s, SunLog sun) async {
    try {
      if (await _reachedNow(s, sun) == null) return false;
      final shown = await SharedPreferencesAsync().getString(earnedBackKey);
      return shown == null || shown == isoDay(placeNow());
    } catch (_) {
      return false;
    }
  }

  /// The saving since the start and the price, once the saving reached
  /// the price (bought, money allowed); else null.
  static Future<({double saved, String price, ShiftLog shift})?> _reachedNow(
      Settings s, SunLog sun) async {
    final cur = s.currency;
    final access = await Access.load();
    if (!access.purchased || cur == null) return null;
    final shift = await ShiftLog.load();
    final saved = savedSinceStart(settings: s, sun: sun, shift: shift);
    final paid = await Access.paid();
    ({String text, double amount, String currency})? price = paid;
    // Update 2 (u2money, D76): a purchase known to be free (a promo code)
    // has nothing to earn back; the store's price is only for a purchase
    // whose amount is unknown (from before it was kept).
    if (price == null && await Access.paidFree()) return null;
    if (price == null) {
      final p = await shop.priceInfo();
      if (p != null) {
        price = (text: p.text, amount: p.amount, currency: p.currency);
      }
    }
    if (saved == null ||
        price == null ||
        price.currency != cur ||
        saved < price.amount) {
      return null;
    }
    return (saved: saved, price: price.text, shift: shift);
  }

  @override
  State<EarnedBackCard> createState() => _EarnedBackCardState();
}

class _EarnedBackCardState extends State<EarnedBackCard> {
  String? _saved;
  String? _price;

  /// "Zo rekenen we" behind the amount (design §0b).
  Why? _why;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final s = widget.settings;
      final cur = s.currency;
      if (cur == null) return;
      final got = await EarnedBackCard._reachedNow(s, widget.sun);
      final reached = got != null;
      if (!await earnedBackShowsToday(isoDay(placeNow()), reached: reached)) {
        return;
      }
      // Shown before (today): only with the figures still true.
      if (got == null || !mounted) return;
      final (:saved, price: priceText, :shift) = got;
      final ctx = s.planContext();
      double kwhOf(String id) => ctx.sunRunKwh(id, widget.sun.foreignKwh);
      final sunKwh = widget.sun.lifetimeSavedOr(kwhOf);
      // Each year at its value, as [savedSinceStart] counts it.
      final sunByYear = widget.sun
          .lifetimeSavedByYear(kwhOf, todayYear: placeNow().year);
      final savedText = moneyText(cur, saved);
      setState(() {
        _saved = savedText;
        _price = priceText;
        _why = savedText == null
            ? null
            : totalSavingWhy(
                settings: s,
                currency: cur,
                sunSavedKwh: sunKwh,
                cheapMoney: shift.lifeMoney[cur] ?? 0,
                sunByYear: sunByYear,
                total: S.terugverdiendTekst(savedText, priceText));
      });
    } catch (e) {
      await logError('earned.back', e);
    }
  }

  Future<void> _close() async {
    setState(() => _saved = null);
    await closeEarnedBack();
    // Review 6, §22.10: the strongest moment to ask for a rating: the
    // card that says the app earned itself back is closed, which happens
    // once. Batch UI (P071-0): not from the close button itself (Google's
    // guidance: never from a call to action), but the next time the app
    // comes to the front ([askReviewIfDue], as the 5th and 25th run).
    await markReviewAfterEarnedBack();
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved, price = _price;
    if (saved == null || price == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('terugverdiend'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(Icons.savings_outlined,
                  size: scaledIconSize(context, 20),
                  color: SunColors.of(context).sunText),
              const SizedBox(width: 8),
              Expanded(
                child: SectionHeading(child: Text(S.terugverdiendTitel,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600))),
              ),
              if (_why case final why?)
                SumInfoButton(
                    key: const ValueKey('som_terug'), why: () => why),
              // Fixer 3 (review 3): room between the info button and the X.
              if (_why != null) const SizedBox(width: 8),
              IconButton(
                icon: const AppIcon(Icons.close),
                // P013-5 (open findings, 30 Nov 2026): which card it closes.
                tooltip: S.kaartSluitenVan(S.terugverdiendTitel),
                onPressed: _close,
              ),
            ]),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Text(S.terugverdiendTekst(saved, price),
                  style: theme.textTheme.bodyMedium),
            ),
            // R11B (review 11, #15): the strongest moment to tell a
            // neighbour: the system share sheet with the store link.
            // Nothing is measured.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: startEdgeLink(),
                key: const ValueKey('buur_delen'),
                onPressed: () => SystemChannel.share(
                    subject: 'SunMoment',
                    text: neighbourShareText(defaultTargetPlatform)),
                icon: AppIcon(shareIcon, size: 18),
                label: Text(S.buurDelen),
              ),
            ),
            // The tip jar (r4-m5; on since 23 Nov 2026, also in Settings > SunMoment volledig).
            if (kTipJar)
              const Padding(
                padding: EdgeInsetsDirectional.only(end: 12),
                child: TipJarRow(),
              ),
          ],
        ),
      ),
    );
  }
}

/// R11B (review 11, #15): what goes with "Vertel het een buur met
/// panelen": one line about the app, the store line, and on Android the
/// Play link ([playStoreUrl]); on iPhone no link yet (as the month
/// picture, ui/month_share.dart).
String neighbourShareText(TargetPlatform platform) => [
      S.buurTekst,
      storeLine(platform),
      if (platform != TargetPlatform.iOS) playStoreUrl,
    ].join('\n');
