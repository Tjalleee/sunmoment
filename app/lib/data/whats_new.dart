import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../l10n/strings.dart';
import 'day_prices.dart' show hasHourlyPriceSource, jepxZoneFor;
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
const kWhatsNewVersion = '1.0.33';

/// The version whose card was seen (or skipped by a new installation).
const whatsNewSeenKey = 'whats_new_seen_v1';

/// The build name of this app (`flutter build --build-name`); empty in
/// tests unless [debugWhatsNewBuildName] is set.
const _buildName = String.fromEnvironment('FLUTTER_BUILD_NAME');

@visibleForTesting
String? debugWhatsNewBuildName;

String get _thisBuild => debugWhatsNewBuildName ?? _buildName;

/// Whether the card is due: this build carries news and this phone has
/// not seen it. Never throws (false when storage cannot be read).
Future<bool> whatsNewDue() async {
  if (_thisBuild != kWhatsNewVersion) return false;
  try {
    return await SharedPreferencesAsync().getString(whatsNewSeenKey) !=
        kWhatsNewVersion;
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
enum WhatsNewGo { none, devices, household, appData, contract }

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
List<WhatsNewItem> whatsNewItems(Settings s) => [
      if (legalChangeNoticeEnabled)
        (text: S.nieuwJuridisch, go: WhatsNewGo.none),
      ..._newsItems(s),
    ];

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
