import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../core/day_plan.dart' show isLongLoad;
import '../core/tariff.dart' show ContractKind;
import '../l10n/strings.dart';
import 'day_prices.dart'
    show energinetPricesStopped, hasHourlyPriceSource, jepxZoneFor;
import 'settings.dart';
import '../feedback/error_log.dart';

/// "Wat is er nieuw" (brainstorm-2-2026-11.md §4.3): a short card, once,
/// after an update. Keyed by version: the card shows only in the build
/// whose `--build-name` is [kWhatsNewVersion], once per phone. A new
/// release with news: set [kWhatsNewVersion] to its build name and write
/// the new `nieuwTekst` in all languages (internal notes, "Wat is er
/// nieuw"). A release without new text shows nothing (no old news).
///
/// 1.0.3 (review 5, §4.1, r5-e): per kind of household the two or three
/// new things that apply to it ([whatsNewItems]), each with a button to
/// it where there is a place to go.
///
/// 1.0.33: what came after the store version 1.0.32 of 20 December 2026
/// (build 90) and is new to a household that updates now (the second car,
/// the battery check and the sample day were already in that 1.0.32, so
/// they are not here): linking a meter, inverter or home battery in the own
/// wifi for everyone ([kDeviceLinkForAll]), the charts under "Meer"
/// ([kCharts]), housemates linked with an invite of 10 minutes that also
/// shares the linked devices and what they measured ([kSafePairForAll]),
/// the device keys in the backup ([kBackupSecretsForAll]) and, in Japan,
/// the JEPX hourly prices ([kJepxPrices]). Before them, behind
/// [kLegalChangeNotice], the line that the terms and the privacy statement
/// changed.
///
/// 1.0.34: the hourly prices that stopped on 24 December 2026 in Germany,
/// Luxembourg, Denmark and the places in Sweden and Norway
/// ([energinetPricesStopped]): a household that chose "Elk uur een andere
/// prijs" there reads it on the card, with the way to "Stroom en prijs".
/// The terms and the privacy statement changed with it, so the line behind
/// [kLegalChangeNotice] stays. The news of 1.0.33 follows for a phone that
/// did not see that card ([kWhatsNewPrevious]: half of the Android phones
/// never got 1.0.33); a phone that saw it gets only what is new now.
///
/// 1.0.35: the start times are chosen more precisely (on the sun and the
/// price together, on the steps of the timer, on what a home without
/// anyone in the daytime can still do), so they can differ from what the
/// household is used to. The card says so first, then up to two things
/// that apply to it ([_plannerItems]).
const kWhatsNewVersion = '1.0.35';

/// The version before [kWhatsNewVersion] whose news the card repeats for a
/// phone that has not seen it.
const kWhatsNewPrevious = '1.0.34';

/// The version whose card brought linking, the charts and housemates
/// ([_newsItems]): a phone that saw it, or a later one, knows them.
const _kLinkingNews = '1.0.33';

/// The most lines on the card, so an old phone does not get a page of news.
const _kMostLines = 5;

/// The version whose card was seen (or skipped by a new installation).
const whatsNewSeenKey = 'whats_new_seen_v1';

/// The build name of this app (`flutter build --build-name`); empty in
/// tests unless [debugWhatsNewBuildName] is set.
const _buildName = String.fromEnvironment('FLUTTER_BUILD_NAME');

@visibleForTesting
String? debugWhatsNewBuildName;

String get _thisBuild => debugWhatsNewBuildName ?? _buildName;

/// The card this phone had seen before the one of [kWhatsNewVersion], as
/// [whatsNewDue] last read it; null: none, or not read yet. Kept when the
/// new card is marked as seen, so an open card does not change its lines.
String? _seenBefore;

/// Tests: the card this phone saw before this version's.
@visibleForTesting
set debugWhatsNewSeenBefore(String? v) => _seenBefore = v;

/// Whether the card is due: this build carries news and this phone has
/// not seen it. Never throws (false when storage cannot be read).
Future<bool> whatsNewDue() async {
  if (_thisBuild != kWhatsNewVersion) return false;
  try {
    final seen = await SharedPreferencesAsync().getString(whatsNewSeenKey);
    if (seen != kWhatsNewVersion) _seenBefore = seen;
    return seen != kWhatsNewVersion;
  } catch (_) {
    return false;
  }
}

/// The card was seen; also called when a new installation finishes the
/// introduction (it is all new to them). Never throws.
Future<void> markWhatsNewSeen() async {
  try {
    await SharedPreferencesAsync().setString(whatsNewSeenKey, kWhatsNewVersion);
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}

/// The kinds of household the news is written for.
enum WhatsNewKind {
  /// Panels on the grid.
  panels,

  /// No panels, cheap hours or hourly prices.
  cheapHours,

  /// No panels, one price all day.
  onePrice,

  /// Off-grid.
  offGrid,
}

/// Where an item's button goes; [none]: no button (the news is on Today,
/// the line says where). The others open Settings with one group open
/// and in view: [devices] "Plaats en panelen" at the linked devices;
/// [household] "App" at the housemates; [appData] "App" at "Je gegevens"
/// (the backup); [contract] "Stroom en prijs" at how you pay.
/// [appliances]: "Apparaten".
enum WhatsNewGo { none, devices, household, appData, contract, appliances }

/// One new thing: a line and where its button goes.
typedef WhatsNewItem = ({String text, WhatsNewGo go});

WhatsNewKind whatsNewKindOf(Settings s) {
  if (s.offGrid != null) return WhatsNewKind.offGrid;
  if (s.hasPanels) return WhatsNewKind.panels;
  return s.tariffSchedule != null || s.dynamicContract
      ? WhatsNewKind.cheapHours
      : WhatsNewKind.onePrice;
}

/// The two or three new things of [kWhatsNewVersion] that apply to [s].
/// GROUP-Z (angle 259): behind [legalChangeNoticeEnabled] the list starts
/// with the line that the terms or the privacy statement changed, for
/// every kind of household (no button: the line says where they are).
///
/// Then, on a phone that did not see the card of [kWhatsNewPrevious]: that
/// the hourly prices stopped, where the household chose them
/// ([hourlyPricesStoppedFor]). Then what 1.0.35 changed for this home
/// ([_plannerItems]). The older news ([_newsItems]) follows, while there is
/// room, on a phone that did not see it; when nothing else applies it
/// follows as well, so the card is never empty.
List<WhatsNewItem> whatsNewItems(Settings s) {
  final now = <WhatsNewItem>[
    if (legalChangeNoticeEnabled)
      (text: S.nieuwJuridisch, go: WhatsNewGo.none),
    if (_seenBefore != kWhatsNewPrevious && hourlyPricesStoppedFor(s))
      (text: S.contractUurGestopt, go: WhatsNewGo.contract),
    ..._plannerItems(s),
  ];
  final knowsLinking =
      _seenBefore == kWhatsNewPrevious || _seenBefore == _kLinkingNews;
  return [
    ...now,
    if (now.isEmpty || !knowsLinking) ..._newsItems(s),
  ].take(_kMostLines).toList();
}

/// 1.0.35: with panels on the grid that the times can differ, then at most
/// two of: nobody home in the daytime, the car on the own sun, a machine
/// that runs for hours, the steps of the timer. Without panels, with cheap
/// hours: the steps of the timer.
List<WhatsNewItem> _plannerItems(Settings s) {
  final kind = whatsNewKindOf(s);
  final appliances = s.toAppliances();
  final steps = <WhatsNewItem>[
    if (appliances.any((a) => a.relativeTimer))
      (text: S.nieuwTimerStap, go: WhatsNewGo.appliances),
  ];
  return switch (kind) {
    WhatsNewKind.panels => [
        (text: S.nieuwTijden, go: WhatsNewGo.none),
        ...[
          if (!s.homeMostDays)
            (text: S.nieuwOverdagWeg, go: WhatsNewGo.none),
          if (s.evPhases > 0) (text: S.nieuwAutoZon, go: WhatsNewGo.none),
          if (appliances.any(isLongLoad))
            (text: S.nieuwLangApparaat, go: WhatsNewGo.none),
          ...steps,
        ].take(2),
      ],
    WhatsNewKind.cheapHours => steps,
    WhatsNewKind.onePrice || WhatsNewKind.offGrid => const [],
  };
}

/// Tests: the older news on its own ([_newsItems]).
@visibleForTesting
List<WhatsNewItem> whatsNewLinkingItems(Settings s) => _newsItems(s);

/// Whether this household chose hourly prices in a place where the app
/// showed them until 24 December 2026 and no longer does. Not off-grid:
/// nothing is bought there. Loading switches [Settings.dynamicContract] off
/// in these places, so the answer to the contract question counts too.
bool hourlyPricesStoppedFor(Settings s) =>
    s.offGrid == null &&
    (s.dynamicContract || s.contract?.kind == ContractKind.dynamic) &&
    energinetPricesStopped(s);

/// Tests: whether housemates can link here (else: a sync server is set,
/// as for the group "Huisgenoten" in Settings).
@visibleForTesting
bool? debugWhatsNewHousemates;

bool get _housemates =>
    kSafePair && (debugWhatsNewHousemates ?? syncUrl.isNotEmpty);

/// 1.0.33: per kind, the two or three new things that apply, the most
/// useful first.
/// - Linking first: it is the big news and works for every kind; the
///   line names what this kind would link (no panels: the meter;
///   off-grid: the inverter or battery).
/// - The charts: with hourly prices they show today's and tomorrow's
///   prices without any device, so then they come first for "goedkope
///   uren"; else they show what a linked device measured.
/// - Housemates where a sync server is set, else the device keys in the
///   backup. Off-grid: the keys.
/// - Japan (a JEPX area for the place): the hourly prices lead, with the
///   way to "Stroom en prijs"; not off-grid (nothing is bought there).
List<WhatsNewItem> _newsItems(Settings s) {
  const today = WhatsNewGo.none;
  final kind = whatsNewKindOf(s);
  final japan = jepxPricesEnabled &&
      kind != WhatsNewKind.offGrid &&
      jepxZoneFor(s) != null;
  final hourly =
      s.offGrid == null && s.dynamicContract && hasHourlyPriceSource(s);
  final WhatsNewItem? link = !deviceLinkOn
      ? null
      : (
          text: switch (kind) {
            WhatsNewKind.panels => S.nieuwKoppelenZon,
            WhatsNewKind.offGrid => S.nieuwKoppelenAccu,
            _ => S.nieuwKoppelenMeter,
          },
          go: WhatsNewGo.devices
        );
  final WhatsNewItem? charts = !chartsEnabled
      ? null
      : (text: hourly ? S.nieuwGrafiekenPrijzen : S.nieuwGrafieken, go: today);
  final WhatsNewItem? keys = backupSecretsOn
      ? (text: S.nieuwSleutels, go: WhatsNewGo.appData)
      : null;
  final WhatsNewItem? mates = _housemates
      ? (text: S.nieuwHuisgenoten, go: WhatsNewGo.household)
      : keys;
  final items = <WhatsNewItem?>[
    if (japan) (text: S.nieuwJapan, go: WhatsNewGo.contract),
    ...switch (kind) {
      WhatsNewKind.panels => [link, charts, mates],
      WhatsNewKind.offGrid => [link, charts, keys],
      WhatsNewKind.cheapHours =>
        hourly ? [charts, link, mates] : [link, charts, mates],
      WhatsNewKind.onePrice => [link, charts, mates],
    },
  ];
  return items.nonNulls.take(3).toList();
}
