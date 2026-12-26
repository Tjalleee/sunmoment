import 'package:flutter/material.dart';

import '../core/dk_grid.dart';
import '../core/tariff.dart' show dkGridShown;
import '../data/dk_grid_store.dart';
import '../data/places.dart' show foldForSearch;
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'theme.dart';

/// Denmark: "Je netbedrijf". A list from the DataHub mirror
/// (prijs/v1/net/index.json), with a search field; "Weet ik niet" on top
/// keeps the common rule (17–21 dear). Pops the picked company, or
/// [GridCompanyScreen.unknown] for "Weet ik niet"; null when left with the
/// back button.
class GridCompanyScreen extends StatefulWidget {
  /// The id picked now, if any (marked in the list).
  final String? current;

  /// Fixer 66 (review 169): opened by itself after a move. The screen
  /// says why, and "Weet ik niet" is not marked as picked.
  final bool moved;
  const GridCompanyScreen({super.key, this.current, this.moved = false});

  /// The answer "Weet ik niet".
  static const unknown = GridCompany('', '');

  @override
  State<GridCompanyScreen> createState() => _GridCompanyScreenState();
}

class _GridCompanyScreenState extends State<GridCompanyScreen> {
  late Future<List<GridCompany>?> _list = DkGridStore.fetchIndex();
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// A name containing the typed text, without regard to case or
  /// accents (Verbeteringen I: "tars" finds "Tårs", "sonderborg"
  /// "Sønderborg", as the town search does).
  bool _match(GridCompany c) {
    final q = foldForSearch(_query.text.trim());
    return q.isEmpty || foldForSearch(c.name).contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      // u2a11y (dim 91): in the content column on a tablet, as Settings.
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.netbedrijfVraag))),
      body: ContentWidth(child: FutureBuilder<List<GridCompany>?>(
        future: _list,
        builder: (context, snap) {
          final list = snap.data;
          final loading = snap.connectionState != ConnectionState.done;
          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              Text(
                  widget.moved
                      ? '${S.netbedrijfVerhuisd}${S.zinTussen}${S.netbedrijfHint}'
                      : S.netbedrijfHint,
                  key: const ValueKey('netbedrijf_hint'),
                  style: note),
              const SizedBox(height: 8),
              ListTile(
                key: const ValueKey('netbedrijf_weet_niet'),
                contentPadding: EdgeInsets.zero,
                title: Text(S.tariefWeetNiet),
                // update 3 (u3bron): the 17–21 wording only while the
                // app uses the common Danish grid tariff ([dkGridShown]).
                subtitle: dkGridShown() ? Text(S.contractDk) : null,
                trailing: widget.current == null && !widget.moved
                    ? const AppIcon(Icons.check)
                    : null,
                // fixer 76: a screen reader hears the current choice.
                // Verbeteringen I: after a move not chosen, as the check
                // above: the highlight and "selected" said otherwise.
                selected: widget.current == null && !widget.moved,
                onTap: () =>
                    Navigator.of(context).pop(GridCompanyScreen.unknown),
              ),
              const Divider(),
              if (loading)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                      child: CircularProgressIndicator(
                          semanticsLabel: S.winkelBezig)),
                )
              else if (list == null || list.isEmpty) ...[
                // Said as it appears, as "geen plaats" is.
                Semantics(
                  liveRegion: true,
                  child: Text(S.netbedrijfNietGeladen,
                      key: const ValueKey('netbedrijf_fout')),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: startEdgeLink(),
                    onPressed: () =>
                        setState(() {
                          _list = DkGridStore.fetchIndex();
                        }),
                    child: Text(S.opnieuw),
                  ),
                ),
              ] else ...[
                TextField(
                  key: const ValueKey('netbedrijf_zoek'),
                  controller: _query,
                  // GROUP-Y (angle 243): a search field: the key says so.
                  textInputAction: TextInputAction.search,
                  // A company name: no autocorrect, capitals per word.
                  autocorrect: false,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: S.netbedrijfZoek,
                    prefixIcon: const AppIcon(Icons.search),
                    // A typed search can be cleared in one tap.
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('netbedrijf_wis'),
                            tooltip: S.tariefWissen,
                            icon: const AppIcon(Icons.close),
                            onPressed: () => setState(_query.clear),
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 4),
                // A search that finds nothing says so ("Weet ik niet"
                // stays on top).
                if (!list.any(_match))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(S.netbedrijfGeen,
                        key: const ValueKey('netbedrijf_geen')),
                  ),
                for (final c in list.where(_match))
                  ListTile(
                    key: ValueKey('netbedrijf_${c.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                    trailing: c.id == widget.current
                        ? const AppIcon(Icons.check)
                        : null,
                    selected: c.id == widget.current,
                    onTap: () => Navigator.of(context).pop(c),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(S.bron('Energinet (www.energidataservice.dk), CC BY 4.0'), style: note),
                ),
              ],
            ],
          );
        },
      )),
    );
  }
}
