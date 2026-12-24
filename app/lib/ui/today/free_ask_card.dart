// Owner, 19 Dec 2026 ("Ik volg je adviezen"): whoever chose "Gratis
// gebruiken" (Access.freeOnRequest) is asked again, calmly, at most once a
// month, and only while they really use the app. No pop-up: one card in
// Today's box with "Toch kopen" (the purchase card behind one tap, as in
// Settings), "Gratis doorgaan" (the next question a month later) and
// "Niet meer vragen" (never again on this phone). Nothing changes for
// someone who carries on for free.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart' show isoDay, placeNow;
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../data/sun_log.dart';
import '../../l10n/strings.dart';
import '../paywall.dart' show PaywallCard;

/// Where the card keeps its state: JSON {start, last, shown, never}. Per phone,
/// as free_on_request_v1 (data/phone_move.dart, phoneMoveLeftOut).
const freeAskKey = 'free_ask_v1';

/// Days between two questions.
const kFreeAskEveryDays = 30;

/// Days with an own run in the last [kFreeAskEveryDays] days before the
/// card counts as "using the app".
const kFreeAskMinDays = 4;

/// The card's state.
class FreeAskState {
  final String? start;
  final String? last;

  /// Verbeteringen E (E6): the last day the card was on screen. A
  /// question left unanswered counts as asked: the next one comes
  /// [kFreeAskEveryDays] days after it, not again the next day.
  final String? shown;
  final bool never;
  const FreeAskState({this.start, this.last, this.shown, this.never = false});

  static FreeAskState parse(String? raw) {
    if (raw == null || raw.isEmpty) return const FreeAskState();
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return const FreeAskState();
      String? day(Object? v) =>
          v is String && DateTime.tryParse(v) != null ? v : null;
      return FreeAskState(
          start: day(m['start']),
          last: day(m['last']),
          shown: day(m['shown']),
          never: m['never'] == true);
    } catch (_) {
      return const FreeAskState();
    }
  }

  String encode() => jsonEncode({
        'start': ?start,
        'last': ?last,
        'shown': ?shown,
        if (never) 'never': true,
      });

  FreeAskState copyWith(
          {String? start, String? last, String? shown, bool? never}) =>
      FreeAskState(
          start: start ?? this.start,
          last: last ?? this.last,
          shown: shown ?? this.shown,
          never: never ?? this.never);
}

/// Days on which [own] (SunLog.own, 'yyyy-mm-dd|id') has a run within the
/// [kFreeAskEveryDays] days up to and including [today].
int freeAskActiveDays(Iterable<String> own, DateTime today) {
  final t = DateTime(today.year, today.month, today.day);
  final from = DateTime(t.year, t.month, t.day - kFreeAskEveryDays + 1);
  final days = <String>{};
  for (final e in own) {
    final d = DateTime.tryParse(e.split('|').first);
    if (d == null) continue;
    final day = DateTime(d.year, d.month, d.day);
    if (!day.isBefore(from) && !day.isAfter(t)) days.add(isoDay(day));
  }
  return days.length;
}

/// Whether the card is due for [state] on [today] with [activeDays]
/// (pure; [freeAskDue] reads and writes).
bool freeAskDueFor(FreeAskState state, DateTime today, int activeDays) {
  if (state.never) return false;
  var ref = DateTime.tryParse(state.last ?? state.start ?? '');
  if (ref == null) return false;
  // UTC days: a local difference loses an hour across a clock change
  // (30 days from 1 March to 31 March read as 29 in Europe).
  DateTime utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final t = utcDay(today);
  // Verbeteringen E (E6): shown after the last answer and not answered:
  // it keeps its place on the day it was shown, then waits a month from
  // that day (no daily fallback in the box).
  final shown = DateTime.tryParse(state.shown ?? '');
  if (shown != null && utcDay(shown).isAfter(utcDay(ref))) {
    if (utcDay(shown) == t) return true;
    ref = shown;
  }
  return t.difference(utcDay(ref)).inDays >= kFreeAskEveryDays &&
      activeDays >= kFreeAskMinDays;
}

/// Whether the card is due for [a] on [today]. Only for "Gratis
/// gebruiken" without a purchase; the first time it sees that choice it
/// writes the start day (no card that day).
///
/// Verbeteringen E (E7): never where buying is not possible here
/// ([Access.storeCannotSell]) or there is nothing to lock
/// ([Access.nothingToLock]): "Toch kopen" would open a card that cannot
/// sell anything.
Future<bool> freeAskDue(Access a, DateTime today, {SunLog? log}) async {
  if (!a.freeOnRequest ||
      a.purchased ||
      a.storeCannotSell ||
      a.nothingToLock) {
    return false;
  }
  try {
    final prefs = SharedPreferencesAsync();
    final state = FreeAskState.parse(await prefs.getString(freeAskKey));
    if (state.start == null && state.last == null) {
      await prefs.setString(
          freeAskKey, state.copyWith(start: isoDay(today)).encode());
      return false;
    }
    if (state.never) return false;
    final l = log ?? await SunLog.load();
    return freeAskDueFor(state, today, freeAskActiveDays(l.own, today));
  } catch (_) {
    return false;
  }
}

/// The monthly question.
class FreeAskCard extends StatefulWidget {
  final VoidCallback onUnlocked;
  final Settings? settings;
  const FreeAskCard({super.key, required this.onUnlocked, this.settings});

  @override
  State<FreeAskCard> createState() => _FreeAskCardState();
}

class _FreeAskCardState extends State<FreeAskCard> {
  bool _closed = false;
  bool _buy = false;

  @override
  void initState() {
    super.initState();
    // Verbeteringen E (E6): on screen today counts as asked today.
    final today = isoDay(placeNow());
    _save((s) => s.shown == today ? s : s.copyWith(shown: today));
  }

  Future<void> _save(FreeAskState Function(FreeAskState) change) async {
    try {
      final prefs = SharedPreferencesAsync();
      final state = FreeAskState.parse(await prefs.getString(freeAskKey));
      await prefs.setString(freeAskKey, change(state).encode());
    } catch (_) {}
  }

  void _later() {
    setState(() => _closed = true);
    final today = isoDay(placeNow());
    _save((s) => s.copyWith(last: today, start: s.start ?? today));
  }

  void _never() {
    setState(() => _closed = true);
    _save((s) => s.copyWith(never: true));
  }

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('gratis_vraag_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              // Verbeteringen E (E9): a heading, as the other box cards.
              child: Semantics(
                  container: true,
                  header: true,
                  child: Text(S.gratisVraagKop,
                      style: theme.textTheme.bodyLarge)),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child:
                  Text(S.gratisVraagTekst, style: theme.textTheme.bodyMedium),
            ),
            if (_buy) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: PaywallCard(
                    showTitle: false,
                    supportOnly: true,
                    onUnlocked: widget.onUnlocked,
                    settings: widget.settings),
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (!_buy)
                  TextButton(
                    key: const ValueKey('gratis_vraag_kopen'),
                    onPressed: () => setState(() => _buy = true),
                    child: Text(S.tochKopen),
                  ),
                TextButton(
                  key: const ValueKey('gratis_vraag_door'),
                  onPressed: _later,
                  child: Text(S.gratisDoorgaan),
                ),
                TextButton(
                  key: const ValueKey('gratis_vraag_nooit'),
                  onPressed: _never,
                  child: Text(S.nietMeerVragen),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
