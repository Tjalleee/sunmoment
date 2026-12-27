// "Leren van je omvormer" on the devices screen: the one place that says
// the app learns from a linked device, of how many days, and that turns it
// off again (data/device_yield.dart).
import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../data/device_yield.dart';
import '../data/settings.dart';
import '../data/yield_log.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'announce.dart';
import 'bar_action.dart';
import 'icon_scale.dart';

class DeviceYieldCard extends StatefulWidget {
  const DeviceYieldCard({super.key, required this.s, required this.edit});
  final Settings s;
  final void Function(VoidCallback change) edit;

  @override
  State<DeviceYieldCard> createState() => _DeviceYieldCardState();
}

class _DeviceYieldCardState extends State<DeviceYieldCard> {
  Settings get s => widget.s;
  YieldLog? _log;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (s.learnFromDevice) _load();
  }

  Future<void> _load() async {
    try {
      final log = await YieldLog.load();
      if (mounted) setState(() => _log = log);
    } catch (e) {
      await logError('yield.load', e, typeOnly: true);
    }
  }

  DateTime get _today => dateOf(placeNow());

  void _set(bool on, YieldLog log) => widget.edit(() {
        s.learnFromDevice = on;
        // What the measured days taught goes or comes back with them.
        updateYieldFactor(s, log, _today);
      });

  Future<void> _change(bool on) async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      if (on) {
        final log = await YieldLog.load();
        if (!mounted) return;
        setState(() => _log = log);
        _set(true, log);
        return;
      }
      ({
        Map<String, double> measured,
        String? since,
        String? provenFor,
        Map<String, Map<String, List<double>>> counters
      })? before;
      final log = await YieldLog.change((log) {
        before = (
          measured: {...log.measured},
          since: log.measuredSince,
          provenFor: log.measuredFor,
          counters: {...log.counters}
        );
        log.forgetMeasured();
      });
      if (!mounted) return;
      setState(() => _log = log);
      _set(false, log);
      final was = before;
      if (was == null || was.measured.isEmpty) return;
      announce(context, '${S.ilWeg} ${S.ongedaanMaken}.', alsoShown: true);
      messenger?.showSnackBar(SnackBar(
          key: const ValueKey('leer_weg'),
          persist: keepBar(context),
          duration: const Duration(seconds: 10),
          content: Text(S.ilWeg),
          action: BarAction(
              label: S.ongedaanMaken,
              onPressed: () async {
                try {
                  final back = await YieldLog.change((log) {
                    if (log.measured.isNotEmpty) return;
                    log
                      ..measured.addAll(was.measured)
                      ..measuredSince = was.since
                      ..measuredFor = was.provenFor
                      ..counters.clear()
                      ..counters.addAll(was.counters);
                  });
                  _set(true, back);
                  if (mounted) setState(() => _log = back);
                } catch (e) {
                  await logError('yield.change', e, typeOnly: true);
                }
              })));
    } catch (e) {
      await logError('yield.change', e, typeOnly: true);
      if (messenger != null && messenger.mounted) {
        announce(messenger.context, S.nietBewaard, alsoShown: true);
        messenger.showSnackBar(SnackBar(
            duration: barTime(S.nietBewaard), content: Text(S.nietBewaard)));
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Turned on, it stays in sight (to turn off), also when the device or
    // the contract that offered it is gone.
    if (!s.learnFromDevice && !deviceYieldOffered(s)) {
      return const SizedBox.shrink();
    }
    final log = _log;
    final where = !s.learnFromDevice || log == null
        ? null
        : deviceYieldStatus(log, s, _today);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SunSwitchTile(
            key: const ValueKey('leer_omvormer'),
            title: Text(S.ilTitel),
            subtitle: Text(S.ilUitleg),
            value: s.learnFromDevice,
            onChanged: _change,
          ),
          if (where != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
              child: Text(
                  switch (where.state) {
                    DeviceYieldState.waiting => S.ilWacht,
                    DeviceYieldState.proving => S.ilControle(where.days),
                    DeviceYieldState.mismatch => S.ilAnders(S.grpDak),
                    DeviceYieldState.learning => S.ilLeert(where.days),
                  },
                  key: const ValueKey('leer_stand'),
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}
