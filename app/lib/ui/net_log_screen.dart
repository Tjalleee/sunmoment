import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../data/net_log.dart';
import '../data/rule_revocations.dart'
    show ruleRevocationsExpiredSince, ruleRevocationsReady;
import '../config.dart' show ruleRevocationsEnabled;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'app_icon.dart';
import 'why_text.dart' show ltrPart;
import '../devices/cloud_http.dart' show deviceProtocolCloud;

/// "Wat deed de app online?" (brainstorm-2-2026-11.md §4.4): the last
/// requests of this phone (data/net_log.dart), newest first. Read only on
/// the phone; nothing here is sent anywhere.
class NetLogScreen extends StatefulWidget {
  /// 7.10.1: whether a device is linked that is read in the home network
  /// (not in the list); null: read from the stored settings.
  final bool? hasDevice;

  /// KOPPEL-CLOUD: whether a device is linked via its maker's server (in
  /// the list); null: read from the stored settings (false when a test
  /// passes only [hasDevice]).
  final bool? hasCloudDevice;
  const NetLogScreen({super.key, this.hasDevice, this.hasCloudDevice});

  @override
  State<NetLogScreen> createState() => _NetLogScreenState();
}

class _NetLogScreenState extends State<NetLogScreen> {
  late Future<List<NetLogEntry>> _entries = recentNetLog();

  /// Verbeteringen E (E11): both flags from one load. A cloud-only device
  /// does go over the internet: then no "niet via internet" line.
  late final Future<({bool lan, bool cloud})> _devices = () {
    final lan = widget.hasDevice, cloud = widget.hasCloudDevice;
    if (lan != null || cloud != null) {
      return Future.value((lan: lan ?? false, cloud: cloud ?? false));
    }
    return Settings.load().then((s) {
      final usable = s?.devices.usable ?? const [];
      return (
        lan: usable.any((d) => !deviceProtocolCloud(d.protocol)),
        cloud: usable.any((d) => deviceProtocolCloud(d.protocol)),
      );
    }).catchError((Object _) => (lan: false, cloud: false));
  }();

  /// E13 (owner): "Lijst wissen".
  Future<void> _clear() async {
    await clearNetLog();
    if (!mounted) return;
    setState(() {
      _entries = recentNetLog();
    });
  }

  static String serviceName(NetService s) => switch (s) {
        NetService.weatherFiles => S.onlineWeerBestanden,
        NetService.brightSky => S.onlineWeerBrightSky,
        NetService.prices => S.onlinePrijzen,
        NetService.gridTariff => S.onlineNettarief,
        NetService.household => S.onlineHuis,
        NetService.ruleList => S.onlineIngetrokkenRegels,
        NetService.deviceCloud => S.onlineApparaatCloud,
        NetService.homeConnect => S.onlineHomeConnect,
        NetService.ownPrice => S.onlineEigenPrijs,
        NetService.brandList => S.onlineMerkenUit,
      };

  static String sentText(NetSent s) => switch (s) {
        NetSent.bigArea => S.onlineStuurtGebied,
        NetSent.roundedPlace => S.onlineStuurtPlaats,
        NetSent.priceZone => S.onlineStuurtZone,
        NetSent.gridCompany => S.onlineStuurtNetbedrijf,
        NetSent.nothing => S.onlineStuurtNiets,
        NetSent.household => S.onlineStuurtHuis,
        NetSent.deviceKey => S.onlineStuurtSleutel,
        NetSent.homeConnect => S.onlineStuurtHomeConnect,
        NetSent.ownAccount => S.onlineStuurtEigenAccount,
      };

  static String resultText(NetLogEntry e) => NetLogScreenTexts.result(e);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.onlineTitel), actions: [
        // Verbeteringen G (G16): nothing to clear in an empty list: the
        // button is off (a screen reader says so) instead of doing nothing.
        FutureBuilder<List<NetLogEntry>>(
          future: _entries,
          builder: (context, snap) => IconButton(
            key: const ValueKey('online_wissen'),
            tooltip: S.onlineWissen,
            icon: const AppIcon(Icons.delete_outline),
            onPressed: (snap.data?.isNotEmpty ?? false) ? _clear : null,
          ),
        ),
      ])),
      body: ContentWidth(
        child: FutureBuilder<List<NetLogEntry>>(
          future: _entries,
          builder: (context, snap) {
            final list = snap.data ?? const <NetLogEntry>[];
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                Text(S.onlineUitleg),
                // Review 23 Dec 2026 (§3.1): the list of withdrawn rules
                // in use is past its expiry; it still counts, said here.
                if (ruleRevocationsEnabled)
                  FutureBuilder<void>(
                    future: ruleRevocationsReady(),
                    builder: (context, _) {
                      final since = ruleRevocationsExpiredSince();
                      if (since == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                            S.onlineRegelsVerlopen(
                                loc.formatFullDate(placeTime(since))),
                            key: const ValueKey('online_regels_verlopen')),
                      );
                    },
                  ),
                // Verbeteringen E (E10): read every minute, only the last
                // [netLogFrequentMax] of those lines are kept.
                if (list.any((e) => netLogFrequent.contains(e.service)))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.onlineVaakGelezen,
                        key: const ValueKey('online_vaak_gelezen')),
                  ),
                FutureBuilder<({bool lan, bool cloud})>(
                  future: _devices,
                  builder: (context, has) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (has.data?.lan ?? false)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(S.onlineThuisnetwerk,
                              key: const ValueKey('online_thuisnetwerk')),
                        ),
                      if (has.data?.cloud ?? false)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(S.onlineViaInternet,
                              key: const ValueKey('online_via_internet')),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (snap.connectionState == ConnectionState.done &&
                    list.isEmpty)
                  Text(S.onlineLeeg, key: const ValueKey('online_leeg')),
                for (final e in list)
                  () {
                    final when = placeFields(e.timeUtc);
                    final day = DateTime(when.year, when.month, when.day);
                    // A line from another year shows its year: the log
                    // keeps 50 lines, however old.
                    final date = when.year == placeNow().year
                        ? loc.formatShortMonthDay(day)
                        : loc.formatShortDate(day);
                    final time = '$date, '
                        '${ltrPart(clockAt(e.timeUtc))}';
                    final result = resultText(e);
                    return MergeSemantics(
                      child: ListTile(
                        key: const ValueKey('online_regel'),
                        contentPadding: EdgeInsets.zero,
                        // P050-6: a failed request (normal offline) is
                        // calm: a cloud, not an alarm in red.
                        leading: AppIcon(
                            e.ok ? Icons.check_circle_outline : Icons.cloud_off,
                            color: e.ok
                                ? null
                                : theme.colorScheme.onSurfaceVariant),
                        title: Text(serviceName(e.service)),
                        subtitle: Text('$time · $result\n${sentText(e.sent)}'),
                        isThreeLine: true,
                      ),
                    );
                  }(),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The texts of one line of [NetLogScreen].
abstract final class NetLogScreenTexts {
  /// "Gelukt", "Gelukt, niets nieuws" (304) or "Niet gelukt". No HTTP
  /// code: it does not help a reader (the status stays in the entry).
  static String result(NetLogEntry e) {
    if (e.status == 304) return S.onlineNietNieuw;
    return e.ok ? S.onlineGelukt : S.onlineMislukt;
  }
}
