import 'dart:async' show unawaited;
import 'dart:math' show max, min;

import 'package:flutter/material.dart';

import '../config.dart'
    show
        backupReadBackEnabled,
        backupSecretsOn,
        evKwhFreeInputEnabled,
        evReadyQuarterEnabled,
        housesEnabled;
import '../core/ev_charge.dart' show evKwhChoices, evKwhFromKm, evKwhFromText, evKmNumber;
import '../core/place_clock.dart';
import '../data/auto_backup.dart' show AutoBackup, AutoBackupProblem, backupDayText;
import '../data/phone_move.dart';
import '../devices/smart_plug.dart' show SmartPlugs, smartPlugAvailable;
import '../data/profiles.dart' show Houses;
import '../data/settings.dart';
import '../data/sun_log.dart' show SunLog;
import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/household.dart' show Household;
import 'icon_scale.dart';
import 'latin_digits.dart' show latinDigitsFormatter;
import 'place_picker.dart' show menuArrow;
import 'setup_fields.dart';
import '../feedback/error_log.dart';
import 'adaptive.dart';
import 'announce.dart';
import 'app_icon.dart';
import 'choice_mark.dart';
import 'modal_motion.dart';
import 'settings/backup_secrets_tile.dart' show afterMoveDeviceKeys;
import 'whole_words.dart';

// Top 10 (internal notes §4.5, §4.7, §4.8): the move
// to a new phone, shade on the roof, and the car's questions for charging
// in the cheap hours.

/// "Bestand maken en delen": the file with this phone's settings and log
/// to the share sheet. A message when there is no share sheet.
Future<void> sharePhoneMoveFile(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final String text;
    var housesMissing = false, keysMissing = false;
    // Review 17.3.2: a file built while the house was switched mixes two
    // houses: it is thrown away, and the user tries again.
    final house = await Houses.steadyActiveId();
    try {
      text = await buildPhoneMoveFile(
          note: S.verhuisNotitie,
          onHousesMissing: () => housesMissing = true,
          onKeysMissing: () => keysMissing = true);
    } catch (e) {
      // P045-4: making the file failed, not the share sheet: in the log
      // (the type only), so "Help verbeteren" names the real cause.
      await logError('move.build', e, typeOnly: true);
      rethrow;
    }
    if (house == null || await Houses.steadyActiveId() != house) {
      showSaidBar(messenger, S.huisInstellingenFout);
      return;
    }
    final ok = await SystemChannel.shareFile(
        name: phoneMoveFileName(utcNow()),
        text: text,
        subject: S.verhuisOnderwerp);
    if (!ok) {
      showSaidBar(messenger, S.verhuisGeenDeelscherm);
    } else if (housesMissing) {
      // 17.17.2: the other houses could not be put in the file.
      showSaidBar(messenger, S.verhuisHuizenOntbreken,
          duration: const Duration(seconds: 10));
    } else if (keysMissing) {
      // Back-up koppelsleutels: on, but the phone's secure storage could
      // not be read now; the file went without them.
      showSaidBar(messenger, S.backupSleutelsNietMee,
          duration: const Duration(seconds: 10));
    }
  } catch (_) {
    showSaidBar(messenger, S.verhuisGeenDeelscherm);
  }
}

/// "Logboek als spreadsheet (CSV)" (r4-m5, review 4 #50d): this phone's
/// runs ([runsCsv]) to the share sheet, as the move file goes.
Future<void> shareRunsCsv(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final settings = await Settings.load();
    if (settings == null) return;
    final csv = await buildRunsCsv(settings, nameOf: S.applianceName);
    // Group V: an empty log gave a file with column names only.
    if (csv.trimRight().split('\r\n').length < 2) {
      showSaidBar(messenger, S.vCsvLeeg);
      return;
    }
    final ok = await SystemChannel.shareFile(
        name: runsCsvFileName(utcNow()),
        text: csv,
        subject: S.csvKnop,
        mime: 'text/csv');
    if (!ok) showSaidBar(messenger, S.verhuisGeenDeelscherm);
  } catch (e) {
    // P045-4: in the log too (the type only).
    await logError('move.csv', e, typeOnly: true);
    showSaidBar(messenger, S.verhuisGeenDeelscherm);
  }
}

/// "Bestand openen": picks a file, checks it, asks once, and writes it.
/// [onDone] gets the new settings (the caller starts the app over with
/// them). Nothing is written when the file is not right or the user says
/// no.
///
/// Review 17.5.2: one at a time; a second "yes" while one runs does
/// nothing, so two moves never replace the data at once.
Future<void> openPhoneMoveFile(BuildContext context,
    {required void Function(Settings settings) onDone,
    VoidCallback? onStart,
    VoidCallback? onFail}) async {
  final messenger = ScaffoldMessenger.of(context);
  final String? text;
  try {
    text = await SystemChannel.pickTextFile(maxBytes: phoneMoveMaxBytes);
  } on PickedFileUnreadable catch (e) {
    // Open points 16 Nov: picked, but too big, unreadable or not text.
    // A-11 H4 (cluster delta, 29 Nov 2026): which of the two.
    showSaidBar(
        messenger, e.tooBig ? S.verhuisFoutTeGroot : S.verhuisFoutOnleesbaar);
    return;
  }
  // Nothing picked: nothing to say.
  if (text == null || !context.mounted) return;
  PhoneMoveData data;
  try {
    data = readPhoneMoveFile(text);
  } on PhoneMoveException catch (e) {
    showSaidBar(
        messenger,
        switch (e.error) {
          PhoneMoveError.newer => S.verhuisFoutNieuwer,
          PhoneMoveError.damaged => S.verhuisFoutKapot,
          PhoneMoveError.tooBig => S.verhuisFoutTeGroot,
          _ => S.verhuisFoutGeenBestand,
        });
    return;
  }
  final created = data.createdUtc;
  // Fixer 55 (review 137): with the automatic backup on, say that a copy
  // of now is kept first, and by which name, instead of "cannot be undone".
  final backup = AutoBackup.available ? await AutoBackup.load() : null;
  final copyFirst = backup != null &&
      backup.on &&
      backup.folder != null &&
      backup.problem != AutoBackupProblem.access &&
      !AutoBackup.settingsUnreadable();
  // 17.1.1, 17.17.1: what happens with the houses, before the user says
  // yes. On a phone with more houses only the house in use is replaced
  // and the file's other houses do not come along (applyPhoneMove).
  final houseLines = <String>[];
  if (housesEnabled) {
    final rtl = appLanguage.value.isRtl;
    String own(String n) => isolateOwnName(n, rtl: rtl);
    final others = S.joinNames(data.houses.map((h) => own(h.name)));
    final hs = await Houses.load();
    if (hs.several) {
      final active = hs.active?.name;
      if (active != null) houseLines.add(S.verhuisAlleenHuis(own(active)));
      if (data.houses.isNotEmpty) {
        houseLines.add(S.verhuisHuizenNietMee(others));
      }
    } else if (data.houses.isNotEmpty && data.houseName != null) {
      houseLines.add(S.verhuisHuizenErbij(others));
    }
  }
  // Ronde 8 (AI23): on a linked phone the housemates notice it.
  final linked = await phoneMoveOnLinkedPhone();
  if (!context.mounted) return;
  final ok = await askConfirm(context,
      title: S.verhuisVervangVraag,
      // P045-0: as "Alles wissen" says it: this cannot be undone, so
      // first a file of what is here now.
      body: [
        S.verhuisVervangUitleg(
            created == null
                ? null
                : backupDayText(placeTime(created), placeNow())),
        // vertrouwen1 N5 (kBackupReadBack): what the checked file holds,
        // so the user sees it is the right one before it replaces this.
        if (backupReadBackEnabled)
          S.verhuisInhoud(data.sunLog?.own.length ?? 0),
        // Group V: and whose home it is: two files of one day differ in
        // the place and the panels, not in the number of runs.
        if (backupReadBackEnabled) ...[
          if (data.settings.placeName.trim().isNotEmpty)
            '${S.veld(S.grpPlaats, '\u2068${data.settings.placeName.trim()}\u2069')}${S.zinPunt}',
          if (data.settings.hasPanels)
            '${S.veld(S.aantalPanelen, '${data.settings.totalPanels}')}${S.zinPunt}',
        ],
        ...houseLines,
        if (linked) S.verhuisHuisgenoten,
        // Back-up koppelsleutels: the passphrase is asked right after;
        // said before, so it does not come as a surprise.
        if (backupSecretsOn && data.deviceSecrets != null)
          S.verhuisSleutelsInBestand,
        copyFirst
            ? S.verhuisKopieEerst
            : S.allesWissenBewaar(S.verhuisBewaren),
      ].join(S.zinTussen),
      no: S.annuleren,
      yes: S.verhuisOverzetten,
      yesKey: const ValueKey('verhuis_ja'),
      destructive: true);
  if (!ok || !context.mounted || _moveApplying) return;
  _moveApplying = true;
  // From here the phone's data is being replaced: the caller's buttons
  // wait ([onStart]) until it is done or failed ([onFail]).
  onStart?.call();
  try {
    await _applyMove(context, data, copyFirst, messenger, onDone, onFail);
  } finally {
    _moveApplying = false;
  }
}

bool _moveApplying = false;

/// Ronde 8 (AI23): whether this phone is linked to a household for the
/// house in use: a move file replaces its runs, which the housemates see
/// replaced too ([S.verhuisHuisgenoten] in the question before it).
Future<bool> phoneMoveOnLinkedPhone() async {
  try {
    final h = await Household.load();
    if (h == null) return false;
    final active = (await Houses.load()).activeId;
    return h.activeIn(active);
  } catch (e) {
    await logError('move.linked', e, typeOnly: true);
    return false;
  }
}

/// [openPhoneMoveFile] after "yes": a wait that cannot be tapped away
/// (review 17.5.2), from "yes" until done or failed.
Future<void> _applyMove(
    BuildContext context,
    PhoneMoveData data,
    bool copyFirst,
    ScaffoldMessengerState messenger,
    void Function(Settings settings) onDone,
    VoidCallback? onFail) async {
  final nav = Navigator.of(context);
  unawaited(showDialog<void>(
      context: context,
      animationStyle: stillDialogStyle(context),
      barrierDismissible: false,
      builder: (_) => PopScope(
          canPop: false,
          child: Center(
              key: const ValueKey('verhuis_bezig'),
              child: CircularProgressIndicator(
                  semanticsLabel: S.winkelBezig)))));
  void done() {
    if (nav.mounted) nav.pop();
  }
  // P045-0: with the automatic backup on, the data of now is kept in its
  // folder under a name the rotation never deletes.
  final copied = await AutoBackup.copyBeforeImport();
  // Fixer 55: the copy was promised but did not work: nothing changes.
  if (copyFirst && !copied) {
    done();
    showSaidBar(messenger, S.verhuisKopieMislukt,
        duration: const Duration(seconds: 10));
    onFail?.call();
    return;
  }
  try {
    await applyPhoneMove(data);
  } catch (e) {
    done();
    // Update 1 (u1house): the file was fine, the phone could not store it.
    // Batch UI (P050-1): ten seconds for the two sentences.
    showSaidBar(
        messenger, e is PhoneMoveWriteError ? S.bewarenMislukt : S.verhuisFoutKapot,
        duration: const Duration(seconds: 10));
    onFail?.call();
    return;
  }
  done();
  // Back-up koppelsleutels (kBackupSecrets): the file's encrypted device
  // keys, with the passphrase ("Overslaan" leaves them out); then the
  // links whose key did not come back are named.
  if (backupSecretsOn && context.mounted) {
    await afterMoveDeviceKeys(context, data, messenger);
  }
  // The smart plugs came along in the file (data/phone_move.dart).
  if (smartPlugAvailable) unawaited(SmartPlugs.load());
  // Group J (v2): said on iPhone too (VoiceOver skips the bar).
  showSaidBar(messenger, S.verhuisKlaar);
  onDone(data.settings);
}

/// The two buttons with their explanation (Settings).
class PhoneMoveFields extends StatelessWidget {
  final void Function(Settings settings) onImported;
  const PhoneMoveFields({super.key, required this.onImported});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.verhuisUitleg),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('verhuis_delen'),
                icon: AppIcon(shareIcon),
                label: Text(S.verhuisBewaren),
                onPressed: () => sharePhoneMoveFile(context),
              ),
              OutlinedButton.icon(
                key: const ValueKey('verhuis_openen'),
                icon: const AppIcon(Icons.file_open_outlined),
                label: Text(S.verhuisOpenen),
                onPressed: () =>
                    openPhoneMoveFile(context, onDone: onImported),
              ),
              OutlinedButton.icon(
                key: const ValueKey('runs_csv'),
                icon: const AppIcon(Icons.table_chart_outlined),
                label: Text(S.csvKnop),
                onPressed: () => shareRunsCsv(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The log keeps no older runs one by one: said before, not found
          // out in the file.
          Text(S.csvBereik(SunLog.keepDays),
              key: const ValueKey('runs_csv_bereik'),
              style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

/// update 4 (a50 #35): the half hours [from] … [to] of a shade menu, with
/// [value] (a time stored before) kept when it falls outside them.
@visibleForTesting
List<int> shadeChoices(int from, int to, int? value) => [
      for (var m = from; m <= to; m += 30) m,
      if (value != null && (value < from || value > to || (value - from) % 30 != 0))
        value,
    ]..sort();

/// "Schaduw op je dak?": until about and from about, in half hours, or
/// none ([Settings.shadeUntilMin], [Settings.shadeFromMin]).
/// The shade question is about a balcony panel: plug-in panels and no
/// roof part next to them (pv_model puts the shade on the set then).
bool shadeOnBalcony(Settings s) =>
    s.plugInSolar && !(s.roofParts ?? const []).any((p) => !p.plugIn);

class ShadeFields extends StatelessWidget {
  final int? untilMin;
  final int? fromMin;
  final void Function(int? untilMin, int? fromMin) onChanged;

  /// schaduw (MG, `kSeasonalShade`): the times follow the sun's place on
  /// the day they were filled in; the explanation says so instead.
  final bool seasonal;
  const ShadeFields(
      {super.key,
      required this.untilMin,
      required this.fromMin,
      required this.onChanged,
      this.seasonal = false,
      this.balkon = false});

  /// Only a balcony set, no roof: the question names the balcony panel.
  final bool balkon;

  /// "Geen" in the menus.
  static const _none = -1;

  String _hm(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60));

  Widget _menu(BuildContext context, String key, String label, int? value,
          int from, int to, ValueChanged<int?> onSelected) =>
      sizedMenu(
        width: scaledMenuWidth(context, 200),
        menu: DropdownMenu<int>(
        key: ValueKey(key),
        expandedInsets: EdgeInsets.zero,
        menuHeight: scaledMenuHeight(context),
        label: Text(label),
        initialSelection: value ?? _none,
        trailingIcon: menuArrow(context),
        selectedTrailingIcon: menuArrow(context, open: true),
        dropdownMenuEntries: [
          DropdownMenuEntry(value: _none, label: S.schaduwGeen),
          for (final m in shadeChoices(from, to, value))
            DropdownMenuEntry(value: m, label: _hm(m)),
        ],
        onSelected: (m) =>
            onSelected(m == null || m == _none ? null : m),
      ));

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuestionText(S.schaduwVraag(balkon: balkon)),
          const SizedBox(height: 4),
          Text(seasonal ? S.schaduwUitlegSeizoen : S.schaduwUitleg,
              key: const ValueKey('schaduw_uitleg'),
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              // Mornings: until 05:00 … 14:00; evenings: from 11:00 … 21:00.
              // update 4 (a50 #35): "tot" before "vanaf": a pair that
              // overlaps shaded the whole day without a word.
              _menu(
                  context,
                  'schaduw_tot',
                  S.schaduwTot,
                  untilMin,
                  5 * 60,
                  fromMin == null ? 14 * 60 : min(14 * 60, fromMin! - 30),
                  (m) => onChanged(m, fromMin)),
              _menu(
                  context,
                  'schaduw_vanaf',
                  S.schaduwVanaf,
                  fromMin,
                  untilMin == null ? 11 * 60 : max(11 * 60, untilMin! + 30),
                  21 * 60,
                  (m) => onChanged(untilMin, m)),
            ],
          ),
        ],
      );
}

/// The car's questions for the cheap hours: when it must be full, and how
/// much it usually charges ([Settings.evReadyHour], [Settings.evKwh]).
class EvChargeFields extends StatelessWidget {
  final int readyHour;

  /// Minutes past [readyHour]; with [onReadyMinute] (and
  /// [kEvReadyQuarter] on) the menu offers every quarter.
  final int readyMinute;
  final int? kwh;
  final ValueChanged<int> onReadyHour;
  final ValueChanged<int>? onReadyMinute;
  final ValueChanged<int?> onKwh;
  const EvChargeFields(
      {super.key,
      required this.readyHour,
      this.readyMinute = 0,
      required this.kwh,
      required this.onReadyHour,
      this.onReadyMinute,
      required this.onKwh});

  bool get quarters => evReadyQuarterEnabled && onReadyMinute != null;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuestionText(S.autoKlaarVraag),
          const SizedBox(height: 8),
          // The question above is plain text: a screen reader on the menu
          // itself hears only the hour, so the question goes on it too.
          Semantics(
            label: S.autoKlaarVraag,
            child: sizedMenu(
              width: scaledMenuWidth(context, 150),
              menu: DropdownMenu<int>(
              key: const ValueKey('auto_klaar'),
              expandedInsets: EdgeInsets.zero,
              menuHeight: scaledMenuHeight(context),
              initialSelection: readyHour * 60 + (quarters ? readyMinute : 0),
              trailingIcon: menuArrow(context),
              selectedTrailingIcon: menuArrow(context, open: true),
              dropdownMenuEntries: [
                for (var m = 0; m < 24 * 60; m += quarters ? 15 : 60)
                  DropdownMenuEntry(
                      value: m,
                      label: hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60))),
              ],
              onSelected: (m) {
                if (m == null) return;
                onReadyHour(m ~/ 60);
                if (quarters) onReadyMinute!(m % 60);
              },
            )),
          ),
          const SizedBox(height: 24),
          QuestionText(S.autoKwhVraag),
          const SizedBox(height: 4),
          Text('${S.autoKwhUitleg}${S.zinTussen}${S.autoTweeAutos}',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: ChipText(S.autoKwhWeetNiet),
                avatar: ChoiceMark(selected: kwh == null),
                selected: kwh == null,
                onSelected: (_) => onKwh(null),
              ),
              for (final k in evKwhChoices)
                ChoiceChip(
                  // Group AF (round 6): left to right in Arabic and
                  // Hebrew, as the chip of an own amount beside it
                  // ([unitText]).
                  label: Text(unitText('$k\u00a0kWh'),
                      semanticsLabel: S.kwhSpoken(k)),
                  avatar: ChoiceMark(selected: kwh == k),
                  selected: kwh == k,
                  onSelected: (_) => onKwh(k),
                ),
              // [kEvKwhFreeInput]: any amount Settings keeps (1 to 200).
              if (evKwhFreeInputEnabled)
                ChoiceChip(
                  key: const ValueKey('auto_kwh_anders'),
                  label: Text(
                      _ownKwh ? unitText('$kwh\u00a0kWh') : S.autoKwhAnders,
                      semanticsLabel: _ownKwh ? S.kwhSpoken(kwh!) : null),
                  avatar: ChoiceMark(selected: _ownKwh),
                  selected: _ownKwh,
                  onSelected: (_) => _askKwh(context),
                ),
              // Afgewezen 1352: worked out from km and the car's own use.
              ActionChip(
                key: const ValueKey('auto_kwh_km'),
                avatar: const AppIcon(Icons.route_outlined, size: 18),
                label: Text(S.autoKmKnop),
                onPressed: () => _askKm(context),
              ),
            ],
          ),
        ],
      );

  /// A kWh the user typed that is none of [evKwhChoices].
  bool get _ownKwh => kwh != null && !evKwhChoices.contains(kwh);

  /// [kEvKwhFreeInput]: a number field for the kWh, kept from 1 to 200.
  /// Group S (round 4): what is no number says so and the dialog stays
  /// open (it closed as if saved, and nothing changed); the keyboard's
  /// key saves, as the button does.
  Future<void> _askKwh(BuildContext context) async {
    final v = await showDialog<int>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => _EvKwhDialog(initial: kwh),
    );
    if (v != null) onKwh(v);
  }

  /// Afgewezen 1352: kilometres between two charges and the car's own
  /// kWh per 100 km; the kWh go into [onKwh].
  Future<void> _askKm(BuildContext context) async {
    final v = await showDialog<int>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => const _EvKmDialog(),
    );
    if (v != null) onKwh(v);
  }
}

/// [kEvKwhFreeInput]: the kWh of one charge, 1 to 200 ([evKwhFromText]).
class _EvKwhDialog extends StatefulWidget {
  final int? initial;
  const _EvKwhDialog({required this.initial});

  @override
  State<_EvKwhDialog> createState() => _EvKwhDialogState();
}

class _EvKwhDialogState extends State<_EvKwhDialog> {
  late final _field =
      TextEditingController(text: widget.initial?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final v = evKwhFromText(_field.text);
    if (v == null) {
      final e = S.detailBereik('1', '200', 'kWh');
      setState(() => _error = e);
      announce(context, e);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: WholeWords(child: Text(S.autoKwhVraag)),
        content: TextField(
          textInputAction: TextInputAction.done,
          // The number pad has no return key on iOS, and Flutter does not
          // close the keyboard on a tap beside a field on phones: do so here.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          key: const ValueKey('auto_kwh_veld'),
          controller: _field,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: const [latinDigitsFormatter],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
              labelText: S.autoKwhVraag,
              suffixText: 'kWh',
              errorText: _error),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.annuleren)),
          FilledButton(
              key: const ValueKey('auto_kwh_opslaan'),
              onPressed: _save,
              child: Text(S.opslaan)),
        ],
      );
}

/// Afgewezen 1352: km between two charges and the car's kWh per 100 km
/// ([evKwhFromKm]). Group S (round 4): a field that holds no usable number
/// says so and the dialog stays open; "Gereed" on the last field saves.
class _EvKmDialog extends StatefulWidget {
  const _EvKmDialog();

  @override
  State<_EvKmDialog> createState() => _EvKmDialogState();
}

class _EvKmDialogState extends State<_EvKmDialog> {
  final _km = TextEditingController();
  final _use = TextEditingController();
  String? _kmError, _useError;

  @override
  void dispose() {
    _km.dispose();
    _use.dispose();
    super.dispose();
  }

  void _save() {
    final v = evKwhFromKm(_km.text, _use.text);
    if (v != null) {
      Navigator.pop(context, v);
      return;
    }
    final km = evKmNumber(_km.text);
    final use = evKmNumber(_use.text, whole: false);
    final kmError = km == null || km <= 0 ? S.sGetalGroterDanNul : null;
    final useError = use == null || use <= 0
        ? S.sGetalGroterDanNul
        : use > 100
            ? S.detailBereik('1', '100', 'kWh/100\u00A0km')
            : null;
    setState(() {
      _kmError = kmError;
      _useError = useError;
    });
    final e = kmError ?? useError;
    if (e != null) announce(context, e);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, String unit, String? error) =>
        InputDecoration(
            labelText: label,
            suffixText: unit,
            errorText: error);
    return AlertDialog(
      scrollable: true,
      title: WholeWords(child: Text(S.autoKwhVraag)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const ValueKey('auto_km_veld'),
          controller: _km,
          autofocus: true,
          // Verbeteringen I: the keyboard's key goes on to the use, and
          // closes the keyboard there (the number pad of iOS has no
          // return key of its own).
          textInputAction: TextInputAction.next,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          keyboardType: TextInputType.number,
          inputFormatters: const [latinDigitsFormatter],
          onChanged: (_) {
            if (_kmError != null) setState(() => _kmError = null);
          },
          decoration: deco(S.autoKmVeld, 'km', _kmError),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('auto_verbruik_veld'),
          controller: _use,
          textInputAction: TextInputAction.done,
          // As every number field: Arabic or full-width digits as 0–9.
          inputFormatters: const [latinDigitsFormatter],
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) {
            if (_useError != null) setState(() => _useError = null);
          },
          onSubmitted: (_) => _save(),
          decoration: deco(S.autoVerbruikVeld, 'kWh/100 km', _useError),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.annuleren)),
        FilledButton(
            key: const ValueKey('auto_km_opslaan'),
            onPressed: _save,
            child: Text(S.opslaan)),
      ],
    );
  }
}
