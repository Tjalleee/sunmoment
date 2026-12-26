import 'dart:async';

import 'package:flutter/material.dart';

import '../background/scheduler.dart' show runMorningPipeline;
import '../billing/shop.dart';
import 'calm_column.dart';
import '../config.dart' show freeOnRequestEnabled;
import '../core/flex_load.dart' show BoilerKind;
import '../core/place_clock.dart';
import '../core/price_advice.dart' show PriceHour, PriceRank;
import '../core/season.dart' show sunBackMonthFor;
import '../core/tariff.dart' show ContractKind, TariffSchedule;
import '../data/access.dart';
import '../data/earn_back.dart';
import '../data/savings.dart' show worthOf;
import '../data/settings.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../l10n/strings.dart';
import '../sync/household.dart';
import 'icon_scale.dart';
import 'savings_screen.dart' show kwhText, moneyText;
import 'sky_art.dart';
import 'theme.dart';
import 'today/tariff_day.dart' show trivialMoney;
import 'why_sheet.dart';
import 'why_text.dart';
import '../feedback/error_log.dart';
import 'app_icon.dart';
import 'section_heading.dart';
import 'announce.dart';
import 'modal_motion.dart';
import 'today/day_cards.dart' show keepNumberWithUnit;
import 'whole_words.dart';
import 'open_link.dart';

/// The purchase card shown where paid parts would be, after the trial.
/// Owner, 13 November 2026: the right of withdrawal stays. One line on
/// the purchase card: money back within 14 days, and how on this phone
/// (Android: a message to us, the owner refunds in Play Console; iPhone:
/// through Apple).
/// Review 15 A9: on iPhone the app promises nothing on Apple's behalf.
/// 18.7.1: so no term there either. Apple's 14 days hold for UK/EU
/// accounts only, and the app cannot see the App Store account's country.
/// [S.geldTerugIos] only names where to ask Apple.
String moneyBackLine() => usesAppleTrial
    ? S.geldTerugIos
    : '${S.koopGeldTerug}${S.zinTussen}${S.geldTerugAndroid}';

/// 18.4.1: the clock time the trial ends, when that is later today
/// ([S.proefEindigtOm]) or tomorrow early, within 24 hours
/// ([S.proefEindigtMorgenOm]), on the town's clock. Null otherwise, or
/// when the trial is not running.
String? trialEndText(Access access, DateTime nowUtc) {
  final end = access.trialEndUtc;
  if (end == null || !access.inTrial(nowUtc) || !nowUtc.isBefore(end)) {
    return null;
  }
  if (end.difference(nowUtc) > const Duration(hours: 24)) return null;
  final now = placeTime(nowUtc), at = placeTime(end);
  final today = DateTime.utc(now.year, now.month, now.day);
  final endDay = DateTime.utc(at.year, at.month, at.day);
  final days = endDay.difference(today).inDays;
  if (days == 0) return S.proefEindigtOm(clockAt(end));
  if (days == 1) return S.proefEindigtMorgenOm(clockAt(end));
  return null;
}

/// Apple's refund page, named in [S.geldTerugIos].
const appleRefundUrl = 'https://reportaproblem.apple.com';

/// [moneyBackLine] in the small grey text. On iPhone and iPad the line
/// names Apple's refund page: there it is a link (review: plain text
/// could not be tapped).
Widget moneyBackText(ThemeData theme, {Key? key}) {
  final text = WholeWords(child: Text(moneyBackLine(),
      key: key,
      textAlign: TextAlign.start,
      style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          decoration: usesAppleTrial ? TextDecoration.underline : null)));
  if (!usesAppleTrial) return text;
  return Semantics(
    link: true,
    child: Builder(
      builder: (context) => InkWell(
        onTap: () => openOrCopy(context, appleRefundUrl),
        child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(
                alignment: AlignmentDirectional.centerStart, child: text)),
      ),
    ),
  );
}

/// Fixer 50 (r127): after "Gratis gebruiken" the messages, the widget
/// and the morning run open up at once, as after a purchase (main.dart
/// runs the pipeline on [ShopEvent.bought]). Tests replace it.
@visibleForTesting
Future<void> Function() replanAfterFree = () => runMorningPipeline()
    .catchError((Object e) => logError('fg.pipeline', e));

/// Review 15 A5: a purchase belongs to the account of this platform.
String purchaseAccountLine() =>
    usesAppleTrial ? S.koopAccountApple : S.koopAccountGoogle;

/// What stays free after the trial, in one line; null when nothing does
/// (no panels and no cheap hours to keep: [freeHourlyCheapHours] and
/// [freeCheapSchedule] both find none). With panels or off-grid: the sunniest
/// moment of today; without panels, fixed cheap hours (review 6, §25.1).
/// Group I (angle 85): also said a few days before the trial ends
/// (TrialSoonCard), not only on the purchase card.
String? freeAfterTrialLine(Settings s) {
  if (sunStaysFree(s)) return S.koopGratis;
  // Fixer 5 (review r13): hourly prices keep tomorrow's cheap hours free
  // too ([FreeCheapLine] on the Morgen tab), so the line says so.
  if (freeHourlyCheapHours(s)) return S.koopGratisDalUur;
  return freeCheapSchedule(s) != null ? S.koopGratisDal : null;
}

/// Today's sunniest moment stays free after the trial here. 18.12.1: not
/// when the plan follows the price only, or when the timing advice is
/// switched off (timingQuiet).
bool sunStaysFree(Settings s) =>
    (s.hasPanels || s.offGrid != null) &&
    !s.planOnPriceOnly &&
    !s.timingQuiet;

/// 18.13.1: whether a trial that counted nothing must not blame the sun:
/// a home without panels, or more than half of the trial's days [span]
/// were away or netted without feed-in costs (those days do not count).
bool sunNotTheCause(Settings s, ({String from, String to}) span) {
  if (!s.hasPanels && s.offGrid == null) return true;
  final from = DateTime.tryParse(span.from);
  final to = DateTime.tryParse(span.to);
  if (from == null || to == null) return false;
  var all = 0, notCounted = 0;
  for (var d = DateTime(from.year, from.month, from.day);
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)) {
    all++;
    if (s.awayOn(d) || s.nettingFreeOn(d)) notCounted++;
  }
  return all > 0 && notCounted * 2 > all;
}

/// u2a11y (D65): the trial banner puts its buy button under the text from
/// 1.3x text (the hero's own threshold, kHeroClockFirstScale): beside the
/// text, a label with the price ("Acheter pour 4,99 €") at 200 % pushed
/// the row 50 px past a 320 dp card.
bool bannerStacked(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) / 10 >= 1.3;

class PaywallCard extends StatefulWidget {
  /// Called after a purchase (or a restored one), so the screen can open up.
  final VoidCallback onUnlocked;
  final bool showTitle;

  /// A one-line banner with this text and a buy button (the last days of
  /// the trial), instead of the full card.
  final String? banner;

  /// With the settings, the full card starts with what the trial
  /// measured (internal notes §7b).
  final Settings? settings;

  /// Opens the power price fields: offered when the trial counted runs
  /// but the app knows no amount for them.
  final VoidCallback? onOpenTariff;

  /// Fixer 51 (r128): "Toch kopen" after "gratis gebruiken": that person
  /// already has everything, so no trial result, no "Gratis blijft" and
  /// no list of what buying opens; price, button and money back stay.
  final bool supportOnly;
  const PaywallCard(
      {super.key,
      required this.onUnlocked,
      this.showTitle = true,
      this.banner,
      this.settings,
      this.onOpenTariff,
      this.supportOnly = false});

  @override
  State<PaywallCard> createState() => _PaywallCardState();
}

class _PaywallCardState extends State<PaywallCard> {
  /// A home without panels (and not off-grid): the plan on the price.
  bool get _noPanels {
    final s = widget.settings;
    return s != null && !s.hasPanels && s.offGrid == null;
  }

  /// What the full version opens, as points. Without panels car and
  /// boiler follow no sun; update 4 (u4money, a50 #24): the car's charge
  /// in the cheap hours does close after the trial (today.dart
  /// _flexShown), so with a car it stays a point.
  /// Fixer 51 (r134): off-grid homes never get the car and boiler card,
  /// and with [Settings.timingQuiet] only the car's line on the price
  /// (today.dart _flexShown): the list promises no more than that.
  /// 11 December 2026: the balcony or small-devices line on Today
  /// (today.dart _balconyLine) also closes after the trial; a home that
  /// gets it sees it as a point.
  List<String> get _points => [
        ..._basePoints,
        if (_smallLine) S.koopPuntKlein,
      ];

  /// Today's sunniest moment stays free here ([sunStaysFree]).
  bool get _sunFree {
    final s = widget.settings;
    return s == null || sunStaysFree(s);
  }

  bool get _smallLine {
    final s = widget.settings;
    if (s == null || s.offGrid != null) return false;
    if (s.timingQuiet || s.planOnPriceOnly) return false;
    return s.plugInSolar || (s.smallDevices.isNotEmpty && s.hasPanels);
  }

  List<String> get _basePoints => widget.settings?.offGrid != null
      ? S.koopPunten.take(S.koopPunten.length - 1).toList()
      : _noPanels || (widget.settings?.timingQuiet ?? false)
      ? [
          ...S.koopPunten.take(S.koopPunten.length - 1),
          if ((widget.settings?.evPhases ?? 0) > 0) S.koopPuntAuto,
          // The boiler in the cheap hours also without panels
          // ([Settings.boilerOnPriceNoPanels], today.dart _flexShown).
          if ((widget.settings?.boilerOnPriceNoPanels ?? false) &&
              widget.settings!.boiler != BoilerKind.none)
            S.autoBoilerTitel(car: false, boiler: true),
        ]
      : widget.settings == null
      ? S.koopPunten
      : [
          ...S.koopPunten.take(S.koopPunten.length - 1),
          // 6.19.1: car and boiler only when the home has one.
          if (widget.settings!.evPhases > 0 ||
              widget.settings!.boiler != BoilerKind.none)
            S.autoBoilerTitel(
                car: widget.settings!.evPhases > 0,
                boiler: widget.settings!.boiler != BoilerKind.none),
        ];

  /// No panels and one price all day: nothing to lock, everything stays
  /// free and there is no trial (data/access.dart, review-4 #2). The card
  /// then says so instead of asking money.
  bool get _nothingToLock {
    final s = widget.settings;
    return s != null && Access.nothingToLockFor(s);
  }

  /// What stays free after the trial ([freeAfterTrialLine]).
  String? get _freeLine {
    final s = widget.settings;
    return s == null ? S.koopGratis : freeAfterTrialLine(s);
  }

  /// Review 6, §11.5: the days of the trial on which the app had a plan
  /// ([Access.usableDays]; Google Play's trial only), said when no run or
  /// tip was ticked.
  int _planDays = 0;

  /// 18.13.1: "there was little sun" is not the cause: no panels, or most
  /// trial days did not count (away, or netting without feed-in costs).
  bool _sunNotTheCause = false;

  /// Review 6, §11.6: this phone is linked to housemates; the card then
  /// says that a purchase is for one phone.
  bool _linked = false;

  /// Review 6, §11.10 (iOS): whether the App Store gives the trial
  /// product; null until it answered. [_storeAsked]: the first question
  /// is answered (no "not reachable" while still asking).
  bool? _trialReady;
  bool _storeAsked = false;

  /// The trial is over and counted no run or tip (review-4 #30): say so,
  /// the same on Android and iOS since 28 November 2026 (both trials are
  /// calendar days).
  bool _measuredNothing = false;

  String? _price;
  bool _busy = false;

  /// Fixer 51 (r133): which button started the store's work ('buy',
  /// 'trial', 'restore'); that one shows a small circle while [_busy].
  String _tapped = '';

  /// [label] as is, or while the store works for [what] a 20 dp circle in
  /// its place: the label keeps its room (no jump) and is still read out.
  Widget _orWait(String what, Widget label) => !_busy || _tapped != what
      ? label
      : Stack(alignment: Alignment.center, children: [
          // Accessibility review: the label is still read out, and the
          // screen reader also hears that the store is working.
          Semantics(
              hint: S.winkelBezig,
              child: Opacity(
                  opacity: 0, alwaysIncludeSemantics: true, child: label)),
          const ExcludeSemantics(
            child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ]);
  StreamSubscription<ShopEvent>? _sub;

  /// What the trial measured, and the store's price as a number.
  Measured? _trial;
  StorePrice? _storePrice;

  /// iOS, before the App Store's free trial was started: the card offers
  /// it, with its length, what closes after it and the price, before the
  /// tap (App Review Guidelines 3.1.1; internal notes, 2b).
  /// TRIAL-IOS: null on iOS until the stored access is read: never "the
  /// trial has ended" before it is known that it started.
  bool? _offerTrial = usesAppleTrial && shop is TrialShop ? null : false;

  /// Review 9 #7 (R9B): the store said the purchase waits for the payment
  /// ([Access.buyPending]): no buy button until it says more.
  bool _buyPending = false;

  /// free1 (owner, 23 November 2026; [freeOnRequestEnabled]): the trial is
  /// over here, so the card also offers "Gebruik SunMoment gratis".
  bool _offerFree = false;

  /// Fixer 50 (r131): a trial of this app already started here (kept,
  /// never moved: [Access]); the "free for you" card then promises no
  /// new one.
  bool _trialStarted = false;

  @override
  void initState() {
    super.initState();
    _askStore();
    _readBuyPending();
    _sub = shop.changes.listen(_onEvent);
    if (widget.settings != null && widget.banner == null) _readTrial();
    _readOffer();
    if (widget.banner == null) _readLinked();
  }

  /// The price, and on iOS whether the trial product is there. Asked
  /// again by "Opnieuw proberen" ([retry]): the answer then also says
  /// when it failed again.
  Future<void> _askStore({bool retry = false}) async {
    if (retry && mounted) {
      setState(() {
        _busy = true;
        _tapped = '';
      });
    }
    String? price;
    bool? ready;
    try {
      price = await shop.price();
      final store = shop;
      if (store is TrialShop) {
        ready = await (store as TrialShop).trialAvailable();
      }
    } catch (e) {
      await logError('shop.price', e, typeOnly: true);
    } finally {
      // 18.5.1: the buttons always come back, whatever the store did.
      if (mounted) {
        setState(() {
          _price = price ?? _price;
          _trialReady = ready;
          _storeAsked = true;
          if (retry) _busy = false;
        });
      }
    }
    if (!mounted) return;
    if (retry && (price == null || ready == false)) _say(S.winkelWegHier);
  }

  Future<void> _readBuyPending() async {
    final pending = await Access.buyPending();
    if (mounted && pending != _buyPending) {
      setState(() => _buyPending = pending);
    }
  }

  /// Review 9 #7 (R9B): "Je betaling wordt nog verwerkt", with only
  /// "Opnieuw kijken" (the store's restore), instead of the buy button.
  Widget _pendingBox(ThemeData theme) => Column(
        key: const ValueKey('koop_wacht_blok'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Alignment round (30 Nov 2026): at the card's text edge.
          Text('${S.betalingNogVerwerkt}${S.zinTussen}${S.betalingNogVerwerktVervolg}',
              textAlign: TextAlign.start, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const ValueKey('koop_opnieuw_kijken'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48)),
            onPressed: _busy ? null : _restore,
            child: _orWait(
                'restore', Text(S.opnieuwKijken, textAlign: TextAlign.center)),
          ),
        ],
      );

  Future<void> _readLinked() async {
    try {
      final linked = await Household.load() != null;
      if (mounted && linked != _linked) setState(() => _linked = linked);
    } catch (e) {
      await logError('paywall.read', e, typeOnly: true);
    }
  }

  Future<void> _readOffer() async {
    try {
      final a = await Access.load();
      final offer = a.trialNotStarted && shop is TrialShop;
      if (mounted && offer != _offerTrial) {
        setState(() => _offerTrial = offer);
      }
      // free1: only once the trial is over (the full version closed), not
      // during it and not on the banner of its last days.
      final free = freeOnRequestEnabled &&
          !a.trialNotStarted &&
          !a.unlocked(utcNow());
      if (mounted && free != _offerFree) setState(() => _offerFree = free);
      final started = a.trialStartUtc != null;
      if (mounted && started != _trialStarted) {
        setState(() => _trialStarted = started);
      }
    } catch (e) {
      // Not known: the offer, never "the trial has ended" (TRIAL-IOS).
      if (mounted && _offerTrial == null) setState(() => _offerTrial = true);
      await logError('paywall.read', e, typeOnly: true);
    }
  }

  /// The trial's own result: measured runs and tips only (never an
  /// expectation), from the trial's first day to its last.
  Future<void> _readTrial() async {
    try {
      final s = widget.settings!;
      final access = await Access.load();
      final now = utcNow();
      final span = trialSpan(access, now);
      if (span == null) return;
      final sun = await SunLog.load();
      final shift = await ShiftLog.load();
      // Update 2 (u2money, D76): once over, the result as it was kept
      // (the logs forget runs older than 70 days).
      final m = await keptTrialResult(
          measuredBetween(
              settings: s,
              sun: sun,
              shift: shift,
              fromDay: span.from,
              toDay: span.to),
          span,
          over: !access.inTrial(now));
      StorePrice? price;
      try {
        price = await shop.priceInfo();
      } catch (e) {
        await logError('shop.price', e, typeOnly: true);
      }
      if (mounted) {
        setState(() {
          _trial = m;
          _storePrice = price;
          // Review 5, §4.5 (r5-e): on iOS too (the App Store's trial
          // counts calendar days, so a grey month can measure nothing).
          _measuredNothing = m.isEmpty &&
              !access.inTrial(now) &&
              (access.appleTrial
                  ? access.trialStartUtc != null
                  : access.usableSince != null);
          _planDays = access.usableDays.length;
          _sunNotTheCause = sunNotTheCause(s, span);
        });
      }
    } catch (e) {
      await logError('paywall.read', e, typeOnly: true);
    }
  }

  /// The trial's result: runs, kWh and money (only when known), then how
  /// far it is from the price; without money the way to the power price.
  List<Widget> _trialPart(ThemeData theme) {
    final m = _trial;
    if (_measuredNothing) {
      return [
        Text(
            // What the app did do, when nothing was ticked (§11.5).
            _planDays > 0
                ? S.proefGeenTik(_planDays)
                : _sunNotTheCause
                    ? S.proefNietsGeteld(Access.trialDays)
                    : S.proefNietsGemeten(Access.trialDays),
            key: const ValueKey('proef_niets_gemeten'),
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
      ];
    }
    if (m == null || m.isEmpty) return const [];
    final cur = m.currency;
    final money = trialMoneyText(cur, m.money);
    final price = _storePrice;
    // fixer 45 (r125): no "Nog ± N beurten" while a kWh of the own sun is
    // worth more from a later year (SavingsGap.fromYear, the end of net
    // metering): the trial's money per run would make N too high.
    final gapFrom = widget.settings?.savings.gap?.fromYear;
    final toGo = money != null &&
            price != null &&
            !(gapFrom != null && placeNow().year < gapFrom)
        ? runsToEarnBack(m, price.amount, price.currency)
        : null;
    // Review 9 #9 (R9B): the price in the app's own way of writing money,
    // as the amount above it; the store's own text only on the button.
    final priceText = price == null
        ? null
        : S.moneyEstimate(price.currency, price.amount, digits: 2);
    // Review 6, §11.4: a household that still nets sees no money now, but
    // the overview already says what these kWh are worth once netting
    // ends ("Als je niet meer saldeert (vanaf 2027) …"): the same
    // sentence here, with the same "Zo rekenen we". Never "earned back".
    final s = widget.settings;
    // Update 2 (u2money, D32): on the sun's own gate, not on the amount:
    // the cheap hours' money no longer hides it (C22 counts that money
    // while the sun's is closed).
    final w = s != null &&
            m.sunSavedKwh > 0 &&
            !moneyAllowed(s, placeNow())
        ? worthOf(s.savings, m.sunSavedKwh)
        : null;
    final later =
        w != null && w.fromYear != null && placeNow().year < w.fromYear!
            ? w
            : null;
    final laterMoney =
        later == null ? null : moneyText(later.currency, later.amount);
    // Group M (125): a few cents are not shown, but they are an amount:
    // no invitation to enter prices then.
    final invite = m.money == null &&
        laterMoney == null &&
        widget.onOpenTariff != null &&
        (widget.settings?.savings.invite ?? false) &&
        cur != null;
    return [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Flexible(
          child: WholeWords(child: Text(
              // A count with its word: "12" stood alone at a line's end.
              keepNumberWithUnit(keepSignsTogether(
                  S.proefResultaat(m.runs, m.tips, kwhText(m.kwh), money))),
              key: const ValueKey('proef_resultaat'),
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600))),
        ),
        // How the amount is counted (design §0b).
        if (money != null && cur != null && widget.settings != null)
          SumInfoButton(
              key: const ValueKey('som_proef'),
              why: () => totalSavingWhy(
                  settings: widget.settings!,
                  currency: cur,
                  sunSavedKwh: m.sunSavedKwh,
                  cheapMoney: m.cheapMoney,
                  sunByYear:
                      m.sunSavedByYear.isEmpty ? null : m.sunSavedByYear,
                  total: S.proefResultaat(
                      m.runs, m.tips, kwhText(m.kwh), money))),
      ]),
      // R6-B/R6-E (review 6, §1.3): no sentence about the home battery
      // here any more. With its size known, the kWh counted already leave
      // out what the battery would have kept ([BatteryGain]); without its
      // size there is no amount at all (NoMoney.battery, [moneyAllowed]).
      if (later != null && laterMoney != null) ...[
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Flexible(
            child: Text(
                keepSignsTogether(() {
                  final line = S.waardVanaf(laterMoney, later.fromYear!);
                  return later.own ? S.eigenTarief(line) : line;
                }()),
                key: const ValueKey('proef_waard_later'),
                style: theme.textTheme.bodyMedium),
          ),
          SumInfoButton(
              key: const ValueKey('som_proef_later'),
              why: () => sunSavingWhy(
                  settings: s!, savedKwh: m.sunSavedKwh, logged: true)),
        ]),
      ],
      if (toGo != null) ...[
        const SizedBox(height: 4),
        Text(
            keepSignsTogether(toGo == 0
                ? S.proefAlTerug(priceText!)
                : S.terugverdienNog(toGo, priceText!)),
            key: const ValueKey('proef_terug'),
            style: theme.textTheme.bodyMedium),
      ],
      if (invite) ...[
        const SizedBox(height: 4),
        Text(S.tariefUitnodiging, style: theme.textTheme.bodyMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('proef_tarief'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const AppIcon(Icons.savings_outlined),
            label: Text(S.tariefInvullen),
            onPressed: widget.onOpenTariff,
          ),
        ),
      ],
      const SizedBox(height: 12),
    ];
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    // u2a11y (audit 100, dim 89): VoiceOver does not read a SnackBar by
    // itself; every purchase result is said too ([announce]).
    announce(context, text, alsoShown: true);
    // Fixer 50 (r129): many results are instructions (geenAankoopHier,
    // herstelNogNiets, winkelWegHier): 10 seconds to read them (P011-1).
    // lux-2: the newest result replaces the one shown, not after it.
    ScaffoldMessenger.maybeOf(context)
      ?..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 10), content: Text(text)));
  }

  void _onEvent(ShopEvent e) {
    if (!mounted) return;
    setState(() {
      // lux-2: after a purchase or a started trial the buttons stay
      // grey until the parent replaces the card (no second tap).
      if (e != ShopEvent.bought && e != ShopEvent.trialStarted) {
        _busy = false;
      }
      // Update 4 (u4money, a50 #24): the trial's own events say nothing
      // about a purchase that waits for its payment.
      if (e != ShopEvent.trialStarted && e != ShopEvent.trialPending) {
        _buyPending = e == ShopEvent.pending;
      }
    });
    switch (e) {
      case ShopEvent.bought:
        _say(S.gekocht);
        widget.onUnlocked();
      case ShopEvent.trialStarted:
        _say(S.proefGestart(Access.trialDays));
        // lux-2: the card keeps its offer until the parent replaces it;
        // no flash of the card after the trial on a happy moment.
        widget.onUnlocked();
      case ShopEvent.pending:
        _say(S.koopWacht);
      // iOS: the free trial waits for approval (Ask to Buy): no payment.
      case ShopEvent.trialPending:
        _say(S.proefWachtGoedkeuring);
      case ShopEvent.failed:
        _say(S.koopMislukt);
      // 18.11.1: the purchase itself went fine; storing it did not.
      case ShopEvent.storageFailed:
        _say(S.bewarenMislukt);
      case ShopEvent.cancelled:
        break;
      case ShopEvent.refunded:
        // The full version closed again: the screen reads it anew.
        widget.onUnlocked();
    }
  }

  Future<void> _buy() async {
    // Group J (96): one purchase at a time; a store that throws (StoreKit
    // for a purchase of the same product still pending, a lost billing
    // connection) gives the button back instead of keeping it grey.
    if (_busy) return;
    setState(() {
      _busy = true;
      _tapped = 'buy';
    });
    var started = false;
    try {
      started = await shop.buy();
    } catch (e) {
      await logError('shop.buy', e, typeOnly: true);
    }
    if (!started) {
      if (mounted) setState(() => _busy = false);
      _say(S.winkelWegHier);
    }
  }

  /// iOS: the free "21-day Trial" product in Apple's own sheet.
  Future<void> _startTrial() async {
    final store = shop;
    if (store is! TrialShop || _busy) return;
    setState(() {
      _busy = true;
      _tapped = 'trial';
    });
    var started = false;
    try {
      started = await (store as TrialShop).startTrial();
    } catch (e) {
      await logError('shop.trial', e, typeOnly: true);
    }
    if (!started) {
      // The App Store did not give the trial product: the card says so,
      // with "Opnieuw proberen" (§11.10).
      if (mounted) {
        setState(() {
          _busy = false;
          _trialReady = false;
        });
      }
      _say(S.winkelWegHier);
    }
  }

  /// The banner's purchase sheet (review 4, nr. 18): money back within
  /// 14 days, said before the tap, here and not on Today.
  Future<void> _buySheet(ButtonStyle buyButton) async {
    final buy = await showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      // At large text or in landscape the buy button must stay reachable.
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_price != null)
                  Text(_price!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                // Alignment round (30 Nov 2026): the price and its word
                // "eenmalig" stand in the middle (one big number); the
                // sentence under them starts at the text edge, as on the
                // purchase card.
                Text(S.eenmalig,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 12),
                // Review 6, §11.9: not the smallest text.
                moneyBackText(theme,
                    key: const ValueKey('koop_herroeping_kort')),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('koop_sheet_knop'),
                  style: buyButton.copyWith(
                      minimumSize:
                          const WidgetStatePropertyAll(Size.fromHeight(52))),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(S.koopKnop(_price)),
                ),
                // Fixer 51 (r129): a way back that is not the buy button,
                // as in the "gratis gebruiken" sheet.
                const SizedBox(height: 4),
                TextButton(
                  key: const ValueKey('koop_sheet_terug'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(S.terug),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
    if (buy == true && mounted) await _buy();
  }

  /// free1 (owner, 23 November 2026): "SunMoment gratis gebruiken", on
  /// trust. A short sheet; "Gratis gebruiken" opens the full version on
  /// this phone for good ([Access.chooseFreeOnRequest]). Nothing is sent.
  Future<void> _askFree() async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      // Two paragraphs: at large text the sheet may need the full height.
      isScrollControlled: true,
      // Edge to edge: a tall sheet stops below the status bar.
      useSafeArea: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
            key: const ValueKey('gratis_sheet'),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeading(
                  child: Text(S.gratisVragenTitel,
                      style: theme.textTheme.titleLarge),
                ),
                const SizedBox(height: 12),
                Text(S.gratisVragenUitleg, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(S.gratisVragenUitleg2, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('gratis_ja'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(S.gratisVragenJa),
                ),
                const SizedBox(height: 4),
                TextButton(
                  key: const ValueKey('gratis_terug'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(S.terug),
                ),
              ],
            ),
            ),
          ),
        );
      },
    );
    if (yes != true || !mounted) return;
    try {
      await Access.chooseFreeOnRequest();
    } catch (e) {
      await logError('paywall.free', e, typeOnly: true);
      // 18.11.2: never silent.
      _say(S.bewarenMislukt);
      return;
    }
    unawaited(replanAfterFree());
    if (!mounted) return;
    setState(() => _offerFree = false);
    _say(S.gratisGekozenKort);
    widget.onUnlocked();
  }

  Future<void> _restore() async {
    setState(() {
      _busy = true;
      _tapped = 'restore';
    });
    bool? found;
    var pending = _buyPending;
    try {
      found = await shop.restore();
      // Logic cycle 2, round 2: the store may have said that the purchase
      // no longer waits (cancelled or declined): then the buy button is
      // back.
      pending = await Access.buyPending();
    } catch (e) {
      await logError('shop.restore', e, typeOnly: true);
    } finally {
      // 18.5.1: the buttons always come back.
      if (mounted) {
        setState(() {
          _busy = false;
          _buyPending = pending;
        });
      }
    }
    if (!mounted) return;
    // Found: the bought event says so. Otherwise say what happened.
    // iOS: the App Store's answer may still come (§1.7): "not yet".
    if (found == false) {
      _say(_buyPending
          ? S.koopWacht
          : usesAppleTrial
              ? S.herstelNogNiets
              : S.geenAankoopHier);
    }
    if (found == null) _say(S.winkelWegHier);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = SunColors.of(context);
    final banner = widget.banner;
    // A warm tint of the sun: the purchase belongs to the app, it is not
    // a warning.
    final warm = Color.alphaBlend(
        colors.sun.withValues(
            alpha: theme.brightness == Brightness.dark ? 0.12 : 0.14),
        theme.colorScheme.surfaceContainerLow);
    // Batch UI (P075-2): the theme's own main button (navy, white text):
    // amber means "sun now" only (internal notes
    // §5.3; theme.dart "Primary blue is for buttons and links only"). The
    // warm tint stays on the banner around it.
    const buyButton = ButtonStyle();
    if (banner != null) {
      final bannerText = Text(_buyPending ? S.betalingNogVerwerkt : banner,
          style: theme.textTheme.bodyMedium);
      final Widget bannerButton = _buyPending
          ? TextButton(
              key: const ValueKey('koop_banner_opnieuw_kijken'),
              onPressed: _busy ? null : _restore,
              child: _orWait('restore', Text(S.opnieuwKijken)),
            )
          : FilledButton(
              key: const ValueKey('koop_banner_knop'),
              style: buyButton,
              // Update 4 (u4money, a50 #24): no sheet without a price
              // (§11.15): the store gave none, so ask it again first; it
              // says so when it still cannot.
              onPressed: _busy
                  ? null
                  : () async {
                      // 18.19.1: also while the first question still runs.
                      if (_price == null) {
                        await _askStore(retry: true);
                        if (!mounted || _price == null) return;
                      }
                      await _buySheet(buyButton);
                    },
              child: _orWait('buy',
                  Text(S.koopKnop(_price), textAlign: TextAlign.center)),
            );
      return Card(
        color: warm,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // u2a11y (D65): with large text the button has its own line
              // under the text, where its label ("Kopen voor 4,99 €") can
              // wrap; beside the text it pushed the row past the card.
              if (bannerStacked(context)) ...[
                IconLine(
                  gap: 12,
                  icon: (size) => SkyArt(mood: SkyMood.sunny, size: size),
                  child: bannerText,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: bannerButton,
                ),
              ] else
                Row(
                  children: [
                    const SkyArt(mood: SkyMood.sunny, size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: bannerText),
                    const SizedBox(width: 8),
                    bannerButton,
                  ],
                ),
              // Review 6, §11.8: what happens when you do nothing.
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
                child: Text(
                    [
                      S.nooitVanzelf,
                      if (widget.settings != null) ?_freeLine,
                    ].join(S.zinTussen),
                    key: const ValueKey('proef_niets_doen'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ),
            ],
          ),
        ),
      );
    }
    final tones = SkyTones.of(SkyMood.sunny, theme.brightness);
    final free = _nothingToLock;
    final body = free
        ? _freeHere(theme)
        : _offerTrial == null
        ? const SizedBox(height: 48)
        : _offerTrial!
        ? _trialOffer(theme, colors, buyButton)
        : Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: CalmColumn(
        children: [
          if (!widget.supportOnly) ..._trialPart(theme),
          // Without panels only fixed cheap hours stay free after the
          // trial (§25.1; with hourly prices nothing), and car and boiler
          // follow the sun.
          if (!widget.supportOnly) ...[
            if (_freeLine case final free?) ...[
              WholeWords(child: Text(free,
                  key: const ValueKey('koop_gratis'),
                  style: theme.textTheme.bodyLarge)),
              const SizedBox(height: 12),
            ],
            Text(_freeLine == null ? S.koopGeeftJe : S.koopOok,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
          ],
          for (final point in widget.supportOnly ? const <String>[] : _points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Precision round (13 Dec 2026): the 20 dp icon centred
                  // on the first 24 dp line of the text, not on its top.
                  LineIcon(
                      AppIcon(Icons.check_circle,
                          size: scaledIconSize(context, 20),
                          color: colors.good),
                      theme.textTheme.bodyLarge),
                  const SizedBox(width: 12),
                  Expanded(
                      // 30 Nov 2026: whole words with large letters
                      // ("Benachrichtigungen" at 200%).
                      child: WholeWordsText(point,
                          style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          const SizedBox(height: 16),
          // The price as the store gives it. Review 6, §11.15: its line
          // keeps its room (36 dp) from the start, with a soft grey block
          // until the store answered, so the card does not jump.
          ConstrainedBox(
            key: const ValueKey('koop_prijs_plek'),
            // Spacing standard (21 Nov 2026): once the store answered
            // without a price the empty 36 dp went away (it left a hole).
            constraints: BoxConstraints(
                // lux-2: the room grows with large text too.
                minHeight: _price == null && _storeAsked
                    ? 0
                    : MediaQuery.textScalerOf(context).scale(36)),
            child: Center(
              child: _price != null
                  ? Text(_price!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700))
                  : _storeAsked
                      ? const SizedBox.shrink()
                      // Accessibility review: the grey block says the
                      // store is still being asked, not nothing (once it
                      // answered without a price, [S.winkelWegHier] is
                      // read below).
                      : Semantics(
                          label: S.winkelBezig,
                          excludeSemantics: true,
                          child: Container(
                            key: const ValueKey('koop_prijs_wacht'),
                            // Grown with the text, like the price it
                            // stands in for, so the page does not jump.
                            width: MediaQuery.textScalerOf(context)
                                .scale(96),
                            height: MediaQuery.textScalerOf(context)
                                .scale(24),
                            decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
            ),
          ),
          // Review 6, §11.9: how one pays, and that nothing goes on.
          // SCEN #9: that line alone ("Niets loopt door" says what "Eén
          // keer betalen, geen abonnement" said), so at large text the
          // button stays on one screen with the price.
          // Start-aligned like the money-back line under it (owner, 30
          // Nov 2026: sentences on one card start at the same edge).
          Text(S.koopVia(S.winkelNaam),
              key: const ValueKey('koop_via'),
              // 30 Nov 2026 (owner): starts at the card's text edge, as
              // "Niet tevreden?" under it.
              textAlign: TextAlign.start,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          // Before the tap: money back within 14 days, and how (owner, 13
          // November 2026; the waiver of the right of withdrawal is no
          // longer used, internal notes, 44).
          // Review 6, §11.9: not the smallest text.
          moneyBackText(theme, key: const ValueKey('koop_herroeping')),
          const SizedBox(height: 12),
          // Review 6, §11.15: the store gave no price (slow or out of
          // reach): no buying without a price in sight. The card says
          // so, with "Opnieuw proberen".
          if (_storeAsked && _price == null) ...[
            Text(S.winkelWegHier,
                key: const ValueKey('koop_winkel_weg'),
                style: theme.textTheme.bodyMedium),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: startEdgeLink(),
                key: const ValueKey('koop_opnieuw'),
                icon: const AppIcon(Icons.refresh),
                label: Text(S.opnieuw),
                onPressed: _busy ? null : () => _askStore(retry: true),
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (_buyPending)
            _pendingBox(theme)
          else
          FilledButton(
            key: const ValueKey('koop_knop'),
            style: buyButton.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52))),
            onPressed: _busy || (_storeAsked && _price == null) ? null : _buy,
            child: _orWait('buy', Text(S.koopKnop(_price))),
          ),
          // free1: the quiet way to use it for free, under the buy button.
          // Alignment round (30 Nov 2026): the quiet links under the buy
          // button start at the card's text edge, as the lines above.
          if (_offerFree) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('gratis_vragen'),
                style: startEdgeLink(),
                onPressed: _busy ? null : _askFree,
                child: Text(S.gratisVragenKnop, textAlign: TextAlign.start),
              ),
            ),
          ],
          // SCEN #4: "Niets loopt door" already stands under the price;
          // no second "Je hoeft niets te doen" here.
          // lux-2: while a payment waits, "Opnieuw kijken" does this.
          if (!_buyPending) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: startEdgeLink(),
                onPressed: _busy ? null : _restore,
                child: _orWait('restore', Text(S.herstelKnop)),
              ),
            ),
          ],
          // SCEN #5: what the money pays for and "één telefoon" behind
          // one tap; price, points, button and money back stay in sight.
          _moreAboutBuying(theme),
        ],
      ),
    );
    return Card(
      color: widget.showTitle ? theme.colorScheme.surfaceContainerLow : warm,
      clipBehavior: Clip.antiAlias,
      child: CalmColumn(
        children: [
          if (widget.showTitle)
            // The morning sky of a sunny day, with the title in it.
            DecoratedBox(
              decoration: BoxDecoration(gradient: tones.gradient),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 12, 16),
                child: Row(
                  children: [
                    Expanded(
                      // u2a11y: the card's title is a heading, so heading
                      // navigation finds the purchase card.
                      // Whole words only: at 200% text "SunMoment" broke
                      // inside the word (alignment round, 30 Nov 2026).
                      child: SectionHeading(
                        child: WholeWordsText(
                            free
                                ? S.gratisVoorJouTitel
                                : _offerTrial == null
                                    ? S.volledigTitel
                                    : _offerTrial!
                                    ? S.proefStartTitel(Access.trialDays)
                                    : S.proefVoorbijTitel,
                            style: theme.textTheme.titleLarge),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const SkyArt(mood: SkyMood.sunny, size: 56),
                  ],
                ),
              ),
            ),
          // Fixer 51 (r133): the body fills in as the store, the trial
          // and the offer answer; its height follows softly instead of
          // jumping ([CalmColumn]; at once when the phone asks for less motion).
          // A row of its own per kind of body: "Meer over kopen" inside it
          // opens in one movement, not in two on top of each other.
          KeyedSubtree(
              key: ValueKey(('koop_inhoud', free, _offerTrial)), child: body),
        ],
      ),
    );
  }

  /// "Meer over kopen": what the money pays for and whose purchase it is,
  /// behind one tap (SCEN #5; review 15 A4: on the iPhone's trial card
  /// too).
  Widget _moreAboutBuying(ThemeData theme) => Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
          key: const ValueKey('koop_meer'),
          // Animation implementer 5: with "less movement" on the phone, at
          // once, as in Settings (on Today nothing else stills it).
          expansionAnimationStyle:
              MediaQuery.maybeDisableAnimationsOf(context) ?? false
                  ? AnimationStyle.noAnimation
                  : null,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(S.meerOverKopen, style: theme.textTheme.titleMedium),
          children: [
            // What the money pays for (review-4 #30). Review 6, §11.16:
            // read from the start edge.
            Text(S.koopMens,
                key: const ValueKey('koop_mens'),
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium),
            ..._perPhone(theme),
          ],
        )),
      );

  /// Review 6, §11.6: linked to housemates: a purchase is for one phone
  /// (owner, 12 and 13 November 2026: one purchase per phone).
  /// R5-B (user test, 7): said to everyone, linked or not: the question
  /// "must my housemate pay too?" comes before linking.
  List<Widget> _perPhone(ThemeData theme) => [
        const SizedBox(height: 12),
        // Review 15 A5: the account of this platform, not "one phone".
        Text(purchaseAccountLine(),
            key: const ValueKey('koop_per_telefoon'),
            textAlign: TextAlign.start,
            style: theme.textTheme.bodyMedium),
      ];

  /// Nothing to lock: everything is free here, and when the trial would
  /// start (review-4 #2). No price, no buy button: there is nothing to buy
  /// for this home.
  Widget _freeHere(ThemeData theme) => Padding(
        key: const ValueKey('gratis_voor_jou'),
        padding: const EdgeInsets.all(16),
        // Update 4 (u4money, a50 #24): on iPhone the trial never starts
        // by itself; the person starts it here.
        child: Text(
            // "Elk uur een andere prijs" where the app has no prices.
            widget.settings?.contract?.kind == ContractKind.dynamic &&
                    !(widget.settings?.hasPanels ?? false)
                ? S.gratisVoorJouUurGeen
                : _trialStarted
                ? S.gratisVoorJouProefAl
                : S.gratisVoorJou(Access.trialDays, zelf: usesAppleTrial),
            style: theme.textTheme.bodyLarge),
      );

  /// A month with little sun on this roof now (core/season.dart, as the
  /// winter card): only with panels.
  bool get _lowSunNow {
    final s = widget.settings;
    if (s == null || !s.hasPanels) return false;
    try {
      // Update 2 (u2money, D19): the winter card's own answer.
      return sunBackMonthFor(s, placeNow()) != null;
    } catch (_) {
      return false;
    }
  }

  /// iOS before the trial: how long it lasts, what closes after it, the
  /// full version's price (the App Store's), then the buttons: start the
  /// trial (only with the price known: the price must be said first),
  /// buy now, restore.
  Widget _trialOffer(
      ThemeData theme, SunColors colors, ButtonStyle buyButton) {
    final price = _price;
    // Review 6, §11.10: the App Store gives no price or no trial product
    // (no network, not signed in, product not approved yet). The card
    // says so, with "Opnieuw proberen"; the app is NOT opened for free
    // (owner, 12 November 2026).
    final storeAway = _storeAsked && (price == null || _trialReady == false);
    return Padding(
      key: const ValueKey('proef_aanbod'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: CalmColumn(
        children: [
          // What stays free is the same as on the card after the trial
          // ([freeAfterTrialLine]): the sunniest moment, the cheap hours
          // (§25.1; also with panels and the plan on the price alone), or
          // nothing.
          Text(
              _sunFree
                  ? S.proefStartUitleg(Access.trialDays)
                  : S.proefStartKort(Access.trialDays),
              style: theme.textTheme.bodyLarge),
          if (!_sunFree)
            if (_freeLine case final free?) ...[
              const SizedBox(height: 8),
              Text(free,
                  key: const ValueKey('proef_gratis_blijft'),
                  style: theme.textTheme.bodyLarge),
            ],
          // Review 5, §4.5 (r5-e): in the months with little sun on this
          // roof, starting later is fine (the trial counts calendar days
          // on iOS). Length, what closes and the price stay as they are
          // (App Review Guidelines 3.1.1).
          if (_lowSunNow) ...[
            const SizedBox(height: 8),
            Text(S.proefLaterStarten(zon: _sunFree),
                key: const ValueKey('proef_later'),
                style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          Text(S.proefStartDicht,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final point in _points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineIcon(
                      AppIcon(Icons.lock_outline,
                          size: scaledIconSize(context, 20),
                          color: theme.colorScheme.onSurfaceVariant),
                      theme.textTheme.bodyLarge),
                  const SizedBox(width: 12),
                  Expanded(
                      // 30 Nov 2026: whole words with large letters
                      // ("Benachrichtigungen" at 200%).
                      child: WholeWordsText(point,
                          style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(price == null ? S.eenmalig : S.proefStartPrijs(price),
              key: const ValueKey('proef_prijs'),
              style: theme.textTheme.bodyLarge),
          // Fixer 50 (r128): what Apple asks after the tap, as on the
          // start screen (onboarding, R5-B): a purchase sheet for a
          // free trial must not scare anyone off.
          const SizedBox(height: 8),
          Text(S.proefAppleVraagt,
              key: const ValueKey('proef_apple_vraagt'),
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          if (storeAway) ...[
            DecoratedBox(
              key: const ValueKey('proef_winkel_weg'),
              decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(S.proefWinkelWeg, style: theme.textTheme.bodyLarge),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        style: startEdgeLink(),
                        key: const ValueKey('proef_opnieuw'),
                        icon: const AppIcon(Icons.refresh),
                        label: Text(S.opnieuw),
                        onPressed:
                            _busy ? null : () => _askStore(retry: true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton(
            key: const ValueKey('proef_start'),
            style: buyButton.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52))),
            onPressed: _busy || price == null || _trialReady == false
                ? null
                : _startTrial,
            child: _orWait(
                'trial',
                Text(S.proefStartKnop(Access.trialDays),
                    textAlign: TextAlign.center)),
          ),
          const SizedBox(height: 8),
          if (_buyPending)
            _pendingBox(theme)
          else
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48)),
            // Update 4 (u4money, a50 #24): not without a price (§11.15);
            // the box above offers "Opnieuw proberen".
            onPressed: _busy || (_storeAsked && price == null) ? null : _buy,
            child: _orWait(
                'buy', Text(S.koopKnop(price), textAlign: TextAlign.center)),
          ),
          const SizedBox(height: 8),
          // Alignment round (30 Nov 2026): the lines under the buttons
          // start at the card's text edge, as the text above them.
          moneyBackText(theme),
          const SizedBox(height: 8),
          Text(S.nooitVanzelf,
              textAlign: TextAlign.start,
              style: theme.textTheme.bodyMedium),
          // lux-2: while a payment waits, "Opnieuw kijken" does this.
          if (!_buyPending) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: startEdgeLink(),
                onPressed: _busy ? null : _restore,
                child: _orWait('restore', Text(S.herstelKnop)),
              ),
            ),
          ],
          _moreAboutBuying(theme),
        ],
      ),
    );
  }
}

/// Group M (angle 125): the trial's money as text, or null when there is
/// none or when it is only a few cents (below 0,10, or below 10 of a
/// currency without cents; [trivialMoney], as Today's plan line). Then the
/// kWh say it: "± € 0,04" and "nog 222 beurten" read as a joke about the
/// price, not as a result.
String? trialMoneyText(String? currency, double? money) =>
    currency == null || trivialMoney(currency, money)
        ? null
        : moneyText(currency, money!);

/// "± 8,6 kWh, ± €2,31" and "€ 2,99" with a no-break space after the sign,
/// so a line never ends in a lone "±" or "€" (seen on the purchase card).
/// A sign after the amount stays with it too ("2,31\u00A0kr.", "5\u00A0zł").
String keepSignsTogether(String s) => s
    .replaceAllMapped(
        RegExp(r'([±€$£¥]) (?=[0-9€$£¥])'), (m) => '${m[1]}\u00A0')
    .replaceAllMapped(
        RegExp(r'(\d) (?=(?:€|kr\.?|zł|Kč|Ft|lei|TL|₺|₪)(?!\p{L}))',
            unicode: true),
        (m) => '${m[1]}\u00A0');

/// The fixed cheap hours a home without panels keeps for free after the
/// trial (review 6, §25.1): its contract's schedule, or null (panels,
/// off-grid, one price, hourly prices).
TariffSchedule? freeCheapSchedule(Settings s) =>
    _priceOnlyHome(s) && !s.dynamicContract
        ? s.tariffSchedule
        : null;

/// Open points 16 Nov (competitor check #9): a home without panels on
/// hourly prices keeps the same free line as fixed cheap hours: the cheap
/// hours of today (still to come) and, once the prices are known, of
/// tomorrow. Free price apps give exactly this; without it the trial end
/// would leave such a home with nothing.
bool freeHourlyCheapHours(Settings s) =>
    _priceOnlyHome(s) && s.dynamicContract;

/// 18.12.1: a home whose plan is on the price alone: no panels, or panels
/// with [Settings.planOnPriceOnly] (as Today's `_priceOnly`).
bool _priceOnlyHome(Settings s) =>
    (!s.hasPanels && s.offGrid == null) || s.planOnPriceOnly;

/// Review 6, §25.1 (owner, 12 November 2026): without panels, with fixed
/// cheap hours, one line stays free after the trial: "Vandaag goedkoop:
/// 23:00–07:00". The hours only (they are on the bill too): no timer
/// setting, no run, no notification. Nothing when the day has no cheap
/// hours or the home has no such contract.
class FreeCheapLine extends StatelessWidget {
  final Settings settings;

  /// The day shown (a date on the town's clock).
  final DateTime day;
  /// With hourly prices ([freeHourlyCheapHours]): the day's hours (empty
  /// before they are known), and whether [day] is today.
  final List<PriceHour> hours;
  final bool isToday;
  const FreeCheapLine(
      {super.key,
      required this.settings,
      required this.day,
      this.hours = const [],
      this.isToday = true});

  /// The line for [day], or null. With hourly prices: the cheap hours of
  /// [hours] that have not ended at [nowUtc] (at most two stretches, as
  /// the grey day's line), null when none or when every hour is cheap.
  static String? textOf(Settings settings, DateTime day,
      {List<PriceHour> hours = const [],
      bool isToday = true,
      DateTime? nowUtc}) {
    if (freeHourlyCheapHours(settings)) {
      if (hours.isEmpty || hours.every((h) => h.rank == PriceRank.cheap)) {
        return null;
      }
      final now = nowUtc ?? utcNow();
      final spans = <({DateTime fromUtc, DateTime toUtc})>[];
      for (final h in hours) {
        if (h.rank != PriceRank.cheap || !h.endUtc.isAfter(now)) continue;
        if (spans.isNotEmpty && !h.startUtc.isAfter(spans.last.toUtc)) {
          spans.last = (fromUtc: spans.last.fromUtc, toUtc: h.endUtc);
        } else {
          spans.add((fromUtc: h.startUtc, toUtc: h.endUtc));
        }
      }
      if (spans.isEmpty) return null;
      return S.prijsGoedkoopTitel(
          [for (final w in spans.take(2)) windowText(w.fromUtc, w.toUtc)]
              .join(S.listSeparator),
          isToday: isToday);
    }
    final schedule = freeCheapSchedule(settings);
    if (schedule == null) return null;
    final cheap = freeCheapHours(schedule, day);
    if (cheap.allDay) return S.heleDagGoedkoop;
    // Update 1, C44 (u1today): today without the stretches that are over
    // (at 15:00 not "00:00–07:00" any more).
    final now = nowUtc ?? utcNow();
    final shownToday = isToday && sameDate(placeTime(now), day);
    final spans = [
      for (final w in cheap.spans)
        if (!shownToday || w.toUtc.isAfter(now)) w
    ];
    if (spans.isEmpty) return null;
    return S.prijsGoedkoopTitel(
        [for (final w in spans) windowText(w.fromUtc, w.toUtc)].join(S.listSeparator),
        isToday: true);
  }

  @override
  Widget build(BuildContext context) {
    final text = textOf(settings, day, hours: hours, isToday: isToday);
    if (text == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: const ValueKey('gratis_daluren'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              AppIcon(Icons.schedule, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                  child: WholeWords(
                      child: Text(keepRanges(text),
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600)))),
            ],
          ),
        ),
      ),
    );
  }
}

/// E7 (update 1, u1house): "Code inwisselen" in Settings > the full
/// version. iOS: Apple's offer-code sheet; Android: Google Play's redeem
/// page. Coming back from there, the store is asked once more, so a
/// redeemed promo code opens the full version without a restart.
class RedeemCodeButton extends StatefulWidget {
  const RedeemCodeButton({super.key});

  @override
  State<RedeemCodeButton> createState() => _RedeemCodeButtonState();
}

class _RedeemCodeButtonState extends State<RedeemCodeButton>
    with WidgetsBindingObserver {
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_away) return;
    _away = false;
    // The found purchase says so itself ([ShopEvent.bought]). Update 2
    // (u2money, D76): not "already bought" a second time when the store's
    // stream said it already.
    final store = shop;
    final found =
        store is PlayShop ? store.restoreAfterCode() : store.restore();
    unawaited(found.then((ok) {
      // Update 4 (u4money, a50 #24): nothing found (yet): say so, and
      // that it can take a minute; a store out of reach says that.
      if (ok == true || !mounted) return;
      final text = ok == null ? S.winkelWegHier : S.herstelNogNiets;
      announce(context, text, alsoShown: true);
      ScaffoldMessenger.maybeOf(context)
        ?..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(
            duration: const Duration(seconds: 10), content: Text(text)));
    }, onError: (Object e) async {
      await logError('shop.code', e, typeOnly: true);
    }));
  }

  Future<void> _open() async {
    final store = shop;
    if (store is! CodeShop) return;
    final ok = await (store as CodeShop).redeemCode();
    if (!mounted) return;
    if (!ok) {
      announce(context, S.winkelWegHier, alsoShown: true);
      ScaffoldMessenger.maybeOf(context)
        ?..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(
            duration: const Duration(seconds: 10),
            content: Text(S.winkelWegHier)));
      return;
    }
    // Android leaves the app for the Play Store; iOS shows a sheet over it.
    if (!usesAppleTrial) _away = true;
  }

  @override
  Widget build(BuildContext context) {
    if (shop is! CodeShop) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const ValueKey('code_inwisselen'),
        style: startEdgeLink(),
        icon: const AppIcon(Icons.redeem_outlined),
        label: Text(S.codeInwisselen),
        onPressed: _open,
      ),
    );
  }
}
