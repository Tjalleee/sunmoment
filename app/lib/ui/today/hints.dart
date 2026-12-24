// Review 5, §4.3 (r5-e): hints at the moment they count, each one once
// and closed with one tap ("Een uitnodiging komt hooguit één keer").
// Not menus that move: one line where the feature helps.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import '../theme.dart' show startEdgeLink, tonalButtonStyle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart';
import '../../data/countries.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import 'note_box.dart';
import '../icon_scale.dart';
import '../save_or_say.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';
import '../announce.dart' show announce, keepBar;
import '../bar_action.dart';

/// The hints closed (an id) or first shown on one day only ('id@day'),
/// app-wide, on this phone.
const hintsKey = 'hints_v1';

/// The ids of the hints.
abstract final class HintId {
  /// "Liever niet 's nachts?" for a price plan that runs at night; since
  /// review 7, fix 10 a card of the one box ([nightRunToday]).
  static const night = 'nacht';

  /// "Wat zou een balkonset hier opleveren?" once on a sunny day without
  /// panels.
  static const balcony = 'balkon';

  /// "Vul je prijzen in" under the plan on the price (tariff_day.dart);
  /// not a [OnceHint], but it waits in the same queue ([pickHintOfDay]).
  static const prices = 'prijzen';
}

// Review 6, §3.2 (R6-D2, "regel van één"): without panels four
// interruptions stood on Today at once (the prices, the night hint, the
// tip, the balcony hint). The hints and the invitation to fill in the
// prices now share one place a day, and stay away while the one notice
// below the plan ([noticeShowing], OneNoticeCard) has something to say.

/// Whether the one notice of Today (ui/top10_cards.dart, OneNoticeCard)
/// has something to say now. Null: it is still reading; false also when
/// no such card is on screen.
final ValueNotifier<bool?> noticeShowing = ValueNotifier(false);

/// Review 7, fix 10 (R7C): today's price plan has a run in the real
/// night (23:00–06:00, or over midnight). Set by the price card after
/// its build; the one box (card_budget.dart, [BoxCard.night]) asks
/// "Liever niet 's nachts?" from it.
final ValueNotifier<bool> nightRunToday = ValueNotifier(false);

/// Which hint got today's place: 'yyyy-mm-dd|id'.
const hintOfDayKey = 'hint_of_day_v1';

/// The hint that had today's place already, or null.
Future<String?> hintOfDay(String day) async {
  try {
    final raw = await SharedPreferencesAsync().getString(hintOfDayKey);
    if (raw == null || !raw.startsWith('$day|')) return null;
    return raw.substring(day.length + 1);
  } catch (_) {
    return null;
  }
}

Future<void> keepHintOfDay(String day, String id) async {
  try {
    await SharedPreferencesAsync().setString(hintOfDayKey, '$day|$id');
  } catch (e) {
    await logError('keep.hint', e, typeOnly: true);
  }
}

/// The stored list of closed hints ([hintsKey]).
Future<List<String>> storedHints() => _stored();

/// The one hint of the day: [open] are the hints that could show now, in
/// their order (the prices, then the night, then the balcony); [kept] had
/// today's place already. A kept hint that is no longer open (closed)
/// keeps its place empty: the next one waits for another day. Nothing
/// while the one notice speaks ([notice] true) or is still reading (null).
String? pickHintOfDay(List<String> open, String? kept, {bool? notice = false}) {
  if (notice != false) return null;
  if (kept != null) return open.contains(kept) ? kept : null;
  return open.firstOrNull;
}

/// Whether the hint [id] may show on [day] ('yyyy-mm-dd'), given the
/// stored list [stored]: not closed, and with [oneDay] not first shown on
/// another day.
bool hintOpen(List<String> stored, String id, String day,
    {bool oneDay = false}) {
  if (stored.contains(id)) return false;
  if (!oneDay) return true;
  for (final e in stored) {
    if (e.startsWith('$id@') && e != '$id@$day') return false;
  }
  return true;
}

Future<List<String>> _stored() async {
  try {
    return await SharedPreferencesAsync().getStringList(hintsKey) ?? const [];
  } catch (_) {
    return const [];
  }
}

Future<void> _store(List<String> list) async {
  try {
    await SharedPreferencesAsync().setStringList(hintsKey, list);
  } catch (e) {
    await logError('keep.hint', e, typeOnly: true);
  }
}

/// One hint: an icon, a line and "Begrepen" (or an action that also
/// closes it). Nothing until it knows it may show.
class OnceHint extends StatefulWidget {
  final String id;
  final IconData icon;
  final String text;

  /// Shown on the first day it shows only (closed or not).
  final bool oneDay;

  /// A button that does what the hint says; it closes the hint too.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The words on the button that only closes it; null: "Begrepen".
  final String? closeLabel;

  /// R3-D (review 6, §3.21): the hint asks a question: its action is the
  /// main button (filled, first), the other one says no.
  final bool question;
  const OnceHint(
      {super.key,
      required this.id,
      required this.icon,
      required this.text,
      this.oneDay = false,
      this.actionLabel,
      this.onAction,
      this.closeLabel,
      this.question = false});

  @override
  State<OnceHint> createState() => _OnceHintState();
}

class _OnceHintState extends State<OnceHint> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  Future<void> _check() async {
    final stored = await _stored();
    final day = isoDay(placeNow());
    if (!hintOpen(stored, widget.id, day, oneDay: widget.oneDay)) return;
    if (widget.oneDay && !stored.contains('${widget.id}@$day')) {
      await _store([...stored, '${widget.id}@$day']);
    }
    if (mounted) setState(() => _show = true);
  }

  Future<void> _close() async {
    setState(() => _show = false);
    final stored = await _stored();
    if (!stored.contains(widget.id)) await _store([...stored, widget.id]);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey('hint_${widget.id}'),
      // Spacing standard (21 Nov 2026): 12 below, as every card of the
      // one box.
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        // R3-D (review 6, §3.24): the note form.
        decoration: noteBox(context),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(widget.icon,
                      size: scaledIconSize(context, 20),
                      color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(widget.text,
                          style: theme.textTheme.bodyMedium)),
                ],
              ),
              Builder(builder: (context) {
                final hasAction =
                    widget.actionLabel != null && widget.onAction != null;
                // Alignment round (30 Nov 2026): the buttons stand under
                // the note (the Wrap is as wide as they are); the first
                // one starts at the note's edge, under the icon.
                final closeFirst = !(widget.question && hasAction);
                final close = TextButton(
                  key: ValueKey('hint_${widget.id}_dicht'),
                  style: closeFirst ? startEdgeLink() : null,
                  onPressed: _close,
                  child: Text(widget.closeLabel ?? S.begrepen),
                );
                void act() {
                  unawaited(_close());
                  widget.onAction!();
                }

                return Padding(
                  // Button spacing (13 Dec 2026): a filled action 16 dp
                  // from the card's edges; text buttons keep their 8.
                  padding: EdgeInsetsDirectional.only(
                      end: widget.question && hasAction ? 16 : 8,
                      top: widget.question ? 12 : 0,
                      bottom: widget.question && hasAction ? 16 : 8),
                  // 14 Dec 2026: start, not end: when the two buttons do
                  // not fit on one line (French, Greek) the first stood
                  // alone at the right and the second at the left.
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      if (widget.question && hasAction) ...[
                        FilledButton.tonal(
                          key: ValueKey('hint_${widget.id}_actie'),
                          style: FilledButton.styleFrom(
                                  minimumSize: const Size(64, 48))
                              .merge(tonalButtonStyle(context)),
                          onPressed: act,
                          child: Text(widget.actionLabel!),
                        ),
                        close,
                      ] else ...[
                        close,
                        if (hasAction)
                          TextButton(
                            key: ValueKey('hint_${widget.id}_actie'),
                            onPressed: act,
                            child: Text(widget.actionLabel!),
                          ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Liever niet 's nachts?" under a price plan with a run at night, while
/// the quiet hours are off. Review 6, §3.3 (R6-D2): the hint pointed to
/// Settings without a button; now "Niet 's nachts plannen" turns the quiet
/// hours on at once (their standard hours), with "Ongedaan maken", and
/// "Mag 's nachts" (was "Niet nodig", 14 Dec 2026) closes it.
class NightHint extends StatelessWidget {
  final Settings settings;

  /// After the quiet hours changed (and were kept): plan again.
  final VoidCallback? onChanged;
  const NightHint({super.key, required this.settings, this.onChanged});

  Future<void> _set(BuildContext context, bool on) async {
    settings.quietHours = on;
    // Group AK (round 7): not kept: said, with "Opnieuw".
    if (!await saveOrSay(context, settings,
        where: 'night.save', retry: () => _set(context, on))) {
      return;
    }
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) => OnceHint(
        id: HintId.night,
        icon: Icons.bedtime_outlined,
        // Core batch (P023-0): in the United Kingdom with the reason:
        // fire services there advise against appliances running at night
        // (Cornwall Fire and Rescue; nidirect; the same as the UK tip).
        text: settings.country == Country.gb ? S.hintNachtGb : S.hintNacht,
        closeLabel: S.nachtMagWel,
        actionLabel: S.stilleUrenTitel,
        onAction: () {
          final messenger = ScaffoldMessenger.maybeOf(context);
          unawaited(_set(context, true));
          // Group J (v2): said on iPhone too (VoiceOver skips the bar).
          announce(
              context,
              '${S.stilleUrenTitel}. ${S.stilleUrenTijden(clockHour(settings.quietFromHour), clockHour(settings.quietToHour))} '
              '${S.ongedaanMaken}.',
              alsoShown: true);
          messenger?.showSnackBar(SnackBar(
            key: const ValueKey('nacht_aan_melding'),
            // Review r3: an undo stays long enough to read and reach.
            persist: keepBar(context),
            duration: const Duration(seconds: 10),
            content: Text('${S.stilleUrenTitel}\n'
                '${S.stilleUrenTijden(clockHour(settings.quietFromHour), clockHour(settings.quietToHour))}'),
            action: BarAction(
                label: S.ongedaanMaken, onPressed: () => unawaited(_set(context, false))),
          ));
        },
      );
}

