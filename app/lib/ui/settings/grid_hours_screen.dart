import 'package:flutter/material.dart';

import '../../core/grid_areas.dart';
import '../../core/place_clock.dart' show hhmm, placeNow, rangeText;
import '../../core/regelboek.dart' show TariffPeriod;
import '../../core/tariff.dart' show Band, HourBlock, TariffPlace, TouPreset, gridFeePresets, gridFeeVariesFrom, gridFeesFor;
import '../../data/countries.dart' show Country;
import '../../data/places.dart' show Place, foldForSearch, loadVillages;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../content_width.dart';
import '../contract_fields.dart' show kOwnBlockStepMinutes;
import '../announce.dart' show showSaidBar;
import '../modal_motion.dart';
import '../place_picker.dart' show areaName, searchCountryPlaces;

/// Persona audit F3 (6 December 2026; § 14a EnWG Modul 3, facts.json
/// de-14a-time-variable-grid): Germany, the grid operator's cheap hours
/// for a heat pump, wallbox or home battery, typed next to a fixed price
/// ([Settings.gridCheapBlocks]), or the hours of the grid company the user
/// picks ([Settings.gridFeeId]). No default hours: they differ per company.
/// With a picked grid company ([Settings.gridFee]): its name.
String gridHoursSummary(Settings s) => s.gridFee != null
    ? s.gridFee!.source
    : s.gridCheapBlocks.isEmpty
    ? gridFeeGone(s) ?? S.netUrenGeen
    : s.gridCheapBlocks
        .map((b) => rangeText(_hm(b.fromMin), _hm(b.toMin)))
        .join(S.listSeparator);

/// The picked grid company's hours no longer hold (they are set per year)
/// and nothing took their place: says so, or null.
String? gridFeeGone(Settings s) {
  if (s.gridFeeId == null ||
      !s.gridHoursOffered ||
      s.gridFee != null ||
      s.gridCheapBlocks.isNotEmpty) {
    return null;
  }
  final was = gridFeePresets.where((t) => t.id == s.gridFeeId).firstOrNull;
  return was == null || was.shownOn(placeNow())
      ? null
      : S.urenVerlopen(was.source);
}

String _hm(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60 % 24, m % 60));

/// Review 3-5: the block typed from [from] to [to] (minutes of the day),
/// rounded inward to the app's planning quarter: the plan reads each
/// quarter at its start, so a quarter partly outside the grid's cheap
/// hours never counts as cheap. Null when nothing is left.
HourBlock? gridBlockFrom(int from, int to) {
  const q = kOwnBlockStepMinutes;
  final f = (from + q - 1) ~/ q * q % 1440;
  final t = to ~/ q * q;
  if (f == t || from == to) return null;
  // A block shorter than a quarter can turn around when rounded.
  final before = (to - from) % 1440, after = (t - f) % 1440;
  if (after > before) return null;
  return HourBlock(f, t);
}

/// Group AL (round 7): whether [gridBlockFrom] moved the typed [from] or
/// [to] (minutes of the day) to keep [kept].
bool gridBlockRounded(int from, int to, HourBlock kept) =>
    kept.fromMin != from % 1440 || kept.toMin % 1440 != to % 1440;

/// The hours of [fee] as lines: per stretch of dates with other hours the
/// cheap and the expensive ones ("1 jan. – 31 mrt.: Goedkope uren …").
/// Stretches with one fee all day are left out.
List<String> gridFeeLines(TouPreset fee) {
  String at(TariffPeriod p, Band b) {
    final hours = [
      for (final h in p.rows.first.hours)
        if (h.band == b) h
    ];
    // Midnight: "22:00–24:00" and "00:00–06:00" are one night.
    final late = hours.where((h) => h.toMin == 1440 && h.fromMin > 0);
    final early = hours.where((h) => h.fromMin == 0 && h.toMin < 1440);
    final night = late.isNotEmpty && early.isNotEmpty;
    return [
      for (final h in hours)
        if (!night || h != early.first)
          rangeText(_hm(h.fromMin),
              _hm(night && h == late.first ? early.first.toMin : h.toMin)),
    ].join(S.listSeparator);
  }

  // Picked before its first day: also an all-year fee names its dates.
  final meta = fee.rule!.meta;
  final soon = fee.startsAfter(placeNow());
  return [
    for (final p in fee.rule!.periods)
      if (p.rows.first.hours.isNotEmpty) ...[
        if ((p.from ?? (soon ? meta.validFrom : null)) case final from?)
          if ((p.until ?? meta.validUntil) case final until?)
            rangeText(S.datumKort(DateTime.parse(from)),
                S.datumKort(DateTime.parse(until))),
        S.veld(S.bandDal, at(p, Band.offPeak)),
        S.veld(S.bandPiek, at(p, Band.peak)),
      ],
  ];
}

/// "Je netbeheerder": the grid companies whose hours the rule book has,
/// with a search field for a name or a town. The companies around the home
/// ([place]) come first, also those without hours, so the user sees that
/// the app knows the company. Pops the id, or "" for "Weet ik niet".
class GridFeeCompanyScreen extends StatefulWidget {
  final List<TouPreset> fees;
  final String? current;
  final TariffPlace? place;
  const GridFeeCompanyScreen(
      {super.key, required this.fees, this.current, this.place});

  @override
  State<GridFeeCompanyScreen> createState() => _GridFeeCompanyScreenState();
}

class _GridFeeCompanyScreenState extends State<GridFeeCompanyScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The villages, for a search by town; the larger towns are there.
    loadVillages('DE').then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// The towns that fit the typed text, each with its grid companies
  /// that are not in the list of names ([shown]).
  List<(Place, List<GridAreaCompany>)> _towns(
          String typed, Set<String> shown) =>
      typed.length < 3
      ? const []
      : [
          for (final p in searchCountryPlaces(Country.de, typed, limit: 3))
            if ([
              for (final c in gridCompaniesAt('DE', p.lat, p.lon))
                // Not twice: a company found by its name is in the list.
                if (!shown.contains(c.ruleId)) c,
            ]
                case final l when l.isNotEmpty)
              (p, l),
        ];

  TouPreset? _feeOf(GridAreaCompany c) =>
      widget.fees.where((f) => f.id == c.ruleId).firstOrNull;

  Widget _fee(TouPreset f, {String key = ''}) => ListTile(
        key: ValueKey('net_modul3_$key${f.id}'),
        contentPadding: EdgeInsets.zero,
        title: Text(f.source),
        trailing:
            f.id == widget.current ? const AppIcon(Icons.check) : null,
        selected: f.id == widget.current,
        onTap: () => Navigator.of(context).pop(f.id),
      );

  /// [companies] in their order: with hours to pick, without hours as text.
  List<Widget> _near(List<GridAreaCompany> companies, String key) => [
        for (final c in companies)
          if (_feeOf(c) case final f?)
            _fee(f, key: key)
          else
            ListTile(
              key: ValueKey('net_modul3_$key${c.name}'),
              contentPadding: EdgeInsets.zero,
              title: Text(c.name),
              subtitle: Text(S.netUrenZelf),
            ),
      ];

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final typed = _query.text.trim();
    final q = foldForSearch(typed);
    final p = widget.place;
    final near = q.isNotEmpty || p == null
        ? const <GridAreaCompany>[]
        : gridCompaniesAt(p.iso, p.lat, p.lon);
    final nearIds = {for (final c in near) c.ruleId};
    final shown = [
      for (final f in widget.fees)
        if (foldForSearch(f.source).contains(q) && !nearIds.contains(f.id)) f
    ];
    final towns = _towns(typed, {for (final f in shown) f.id});
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.netbedrijfVraag))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.netUrenOpRekening),
            ListTile(
              key: const ValueKey('net_modul3_weet_niet'),
              contentPadding: EdgeInsets.zero,
              title: Text(S.tariefWeetNiet),
              trailing:
                  widget.current == null ? const AppIcon(Icons.check) : null,
              selected: widget.current == null,
              onTap: () => Navigator.of(context).pop(''),
            ),
            const Divider(),
            TextField(
              key: const ValueKey('net_modul3_zoek'),
              controller: _query,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: S.netUrenZoek,
                prefixIcon: const AppIcon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        key: const ValueKey('net_modul3_wis'),
                        tooltip: S.tariefWissen,
                        icon: const AppIcon(Icons.close),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (near.isNotEmpty) ...[
              _heading(S.netUrenOmgeving),
              ..._near(near, ''),
              _heading(S.netUrenAlle),
            ],
            if (shown.isEmpty && towns.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                    liveRegion: true, child: Text(S.netbedrijfGeen)),
              ),
            for (final f in shown) _fee(f),
            for (final (i, (town, companies)) in towns.indexed) ...[
              _heading(town.area == null
                  ? town.name
                  : '${town.name}, ${areaName(town.area!)}'),
              ..._near(companies, 'plaats${i}_'),
            ],
            const SizedBox(height: 12),
            Text(
                S.bronBewerkt(kGridAreaSources['DE']!),
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class GridHoursScreen extends StatefulWidget {
  final Settings settings;
  final Future<void> Function() save;
  const GridHoursScreen(
      {super.key, required this.settings, required this.save});

  @override
  State<GridHoursScreen> createState() => _GridHoursScreenState();
}

class _GridHoursScreenState extends State<GridHoursScreen> {
  Settings get s => widget.settings;

  Future<void> _pickCompany(List<TouPreset> fees) async {
    final id = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) =>
            GridFeeCompanyScreen(
                fees: fees,
                current: s.gridFee?.id,
                place: s.tariffPlace)));
    if (id == null || !mounted) return;
    setState(() => s.gridFeeId = id.isEmpty ? null : id);
    await widget.save();
  }

  Future<void> _add() async {
    // Review 3-5: each clock says what it asks (begin, end), the end
    // starts an hour later, and an empty block says why it is not kept.
    final from =
        await _time(S.goedkoopVan, const TimeOfDay(hour: 0, minute: 0));
    if (from == null || !mounted) return;
    final to = await _time(S.goedkoopTot,
        TimeOfDay(hour: (from.hour + 1) % 24, minute: from.minute));
    if (to == null || !mounted) return;
    final b = gridBlockFrom(
        from.hour * 60 + from.minute, to.hour * 60 + to.minute);
    if (b == null) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      showSaidBar(ScaffoldMessenger.of(context), S.blokGelijk);
      return;
    }
    // Group AL (round 7): a block already in the list is said, not
    // dropped without a word (the tap seemed to do nothing).
    if (s.gridCheapBlocks
        .any((o) => o.fromMin == b.fromMin && o.toMin == b.toMin)) {
      showSaidBar(ScaffoldMessenger.of(context), S.alNetUrenAlEr);
      return;
    }
    setState(() => s.gridCheapBlocks = [...s.gridCheapBlocks, b]
      ..sort((x, y) => x.fromMin.compareTo(y.fromMin)));
    await widget.save();
    // Group AL (round 7): times off the quarter were moved inward without
    // a word (22:10 became 22:15): say the block as it is kept.
    if (!mounted) return;
    if (gridBlockRounded(
        from.hour * 60 + from.minute, to.hour * 60 + to.minute, b)) {
      showSaidBar(ScaffoldMessenger.of(context),
          S.alNetUrenAfgerond(rangeText(_hm(b.fromMin), _hm(b.toMin))));
    }
  }

  // Two pickers in a row: each says what it asks ("Van", "Tot"), so a
  // screen reader user knows which is the start.
  Future<TimeOfDay?> _time(String help, TimeOfDay initial) => showStillTimePicker(
        context: context,
        initialTime: initial,
        // GROUP-AP: the dial, also with large text: the SDK's fields to
        // type in have a fixed height and cut off "OK" from 130 % text
        // (35-509 px over); the fields stay one tap away.
        helpText: help,
      );

  Future<void> _remove(int i) async {
    setState(() =>
        s.gridCheapBlocks = [...s.gridCheapBlocks]..removeAt(i));
    await widget.save();
  }

  @override
  Widget build(BuildContext context) {
    final fees = gridFeesFor(s.tariffPlace);
    final fee = s.gridFee;
    // The company's own hours count: no typed ones next to them, except
    // those that still hold until the fee begins.
    final blocks = fee == null || s.gridFeeAhead
        ? s.gridCheapBlocks
        : const <HourBlock>[];
    return Scaffold(
      // Group AL (round 7): as every other screen of Settings, the bar and
      // the list in the readable width on a tablet, the title never broken
      // inside a word.
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.netUrenTitel))),
      body: ContentWidth(
        child: ListView(
        // Review 3-5: edge to edge, the last button stays above the
        // navigation bar.
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(S.netUrenUitleg),
          const SizedBox(height: 12),
          if (fees.isNotEmpty)
            ListTile(
              key: const ValueKey('net_modul3'),
              contentPadding: EdgeInsets.zero,
              title: Text(S.netbedrijfVraag),
              subtitle: Text(fee?.source ?? S.tariefWeetNiet),
              trailing: const AppIcon(Icons.chevron_right),
              onTap: () => _pickCompany(fees),
            ),
          if (gridFeeGone(s) case final gone?)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(gone, key: const ValueKey('net_uren_verlopen')),
            ),
          if (fee != null) ...[
            for (final line in gridFeeLines(fee))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(line),
              ),
            if (gridFeeVariesFrom(fee, placeNow()) case final from?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(S.netUrenVanafDag(S.datumKort(from)),
                    key: const ValueKey('net_uren_vanaf')),
              ),
            const SizedBox(height: 8),
            Text(S.bron(fee.rule!.meta.sourceName),
                style: Theme.of(context).textTheme.bodySmall),
          ],
          for (var i = 0; i < blocks.length; i++)
            ListTile(
              key: ValueKey('net_uren_$i'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.schedule),
              title: Text(rangeText(
                  _hm(blocks[i].fromMin), _hm(blocks[i].toMin))),
              trailing: IconButton(
                // Which block, not three times the same "Verwijderen".
                tooltip: S.veld(S.weghalen, rangeText(
                    _hm(blocks[i].fromMin), _hm(blocks[i].toMin))),
                icon: const AppIcon(Icons.delete_outline),
                onPressed: () => _remove(i),
              ),
            ),
          if (fee == null && blocks.length < Settings.kMaxGridBlocks)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('net_uren_toevoegen'),
                icon: const AppIcon(Icons.add),
                label: Text(S.netUrenToevoegen),
                onPressed: _add,
              ),
            ),
        ],
      ),
      ),
    );
  }
}
