/// "Veelgestelde vragen": the questions and answers of the site's help
/// page (internal notes, through tool/faq_gen.py), in the app under
/// Instellingen → Hulp en info (R5-B, user test, finding 8). A-43 T5
/// (29 Nov 2026): every app language has its own list ([faqByLanguage]),
/// with the app's own screen and button names as that language shows
/// them. A language without one would read the English list, with one
/// line that says so and the app's names in its language
/// ([faqLocalNames]).
library;

import 'package:flutter/material.dart';

import '../config.dart' show explainCardsEnabled, sitePage;
import '../core/place_clock.dart';
import '../data/countries.dart';
import '../data/places.dart' show foldForSearch;
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'faq_data.dart';
import 'app_icon.dart';
import 'open_link.dart';
import 'whole_words.dart';
import 'modal_motion.dart' show FoldInView;

/// The list for [language]: its own, or else the English one.
/// Review 15 A2: the question about net metering ("zolang ik saldeer")
/// only while it lasts ([Country.nettingEnds] of the Netherlands after
/// [today], the town's clock). Batch UI (P019-3): and only for a home in
/// the Netherlands when [country] is given (a German home read "solange
/// ich in den Niederlanden noch saldiere").
List<FaqItem> faqFor(AppLanguage language,
    {DateTime? today, Country? country}) {
  final all = switch (language) {
    // P024-0: Swiss German writes "ss" for every "ß".
    AppLanguage.de when swissRegion => [
        for (final (q, answers) in faqDe)
          (
            q.replaceAll('ß', 'ss'),
            [for (final a in answers) a.replaceAll('ß', 'ss')]
          )
      ],
    _ => faqByLanguage[language] ?? faqEn,
  };
  final ends = Country.nl.nettingEnds;
  final now = today ?? placeNow();
  final nlHome = country == null || country == Country.nl;
  final netting = nlHome && (ends == null || now.isBefore(ends));
  // taal E6 ([kExplainCards]): off, the three explanation cards stay out.
  final cards = explainCardsEnabled;
  // Review 21 (21.5.1): the answer about Dutch hourly prices only for a
  // home in the Netherlands, where it is an answer of its own.
  final dropNlDynamic =
      !nlHome && !faqNlDynamicMixed.contains(language);
  if (netting && cards && !dropNlDynamic) return all;
  return [
    for (final (i, item) in all.indexed)
      if ((netting || i != faqNettingIndex) &&
          (cards || !faqExplainQuestions.contains(item.$1)))
        dropNlDynamic && i == faqNlDynamicIndex.$1
            ? (
                item.$1,
                [
                  for (final (k, a) in item.$2.indexed)
                    if (k != faqNlDynamicIndex.$2) a
                ]
              )
            : item,
  ];
}

/// Review 21 (21.5.1): the question "My energy app shows other hours or
/// prices" and, in it, the answer about a dynamic contract in the
/// Netherlands (the same place in every list).
const faqNlDynamicIndex = (12, 0);

/// The lists whose answer at [faqNlDynamicIndex] also holds the
/// country's own tariff hours: kept whole.
const faqNlDynamicMixed = {AppLanguage.ja, AppLanguage.pl, AppLanguage.pt};

/// taal E6 (internal notes, E6;
/// [kExplainCards]): the explanation cards of the help pages in plain
/// words (internal notes: the inverter or battery app, the meter, a power cut),
/// by their question in every language: the English ones below, and in
/// the other lists the question at the same place (every help page keeps
/// the questions in the same order; test/faq_talen_test.dart).
final faqExplainQuestions = {
  for (final list in [faqEn, ...faqByLanguage.values])
    for (final (i, (q, _)) in faqEn.indexed)
      if (_explainEn.contains(q) && i < list.length) list[i].$1,
};

const _explainEn = {
  'How to read your inverter or battery app',
  'How to read your meter',
  'There is a power cut',
};

/// Where the question about net metering stands in each list (the same
/// place in every language; test/review15_test.dart checks the wording;
/// update 4: was test/faq_test, which does not exist).
const faqNettingIndex = 4;

/// Where "My panels yield too little" stands in each list (the same place
/// in every language): the yield watchdog opens it when the panels lag.
const faqLowYieldIndex = 19;

/// The question about panels that lag, as the app shows it.
String faqLowYieldQuestion() =>
    (faqByLanguage[appLanguage.value] ?? faqEn)[faqLowYieldIndex].$1;

/// Whether [language] reads the English list (no own help page).
bool faqInEnglish(AppLanguage language) =>
    !faqByLanguage.containsKey(language);

/// T5 (u1taal): the app's own names that the English list uses: screens
/// and groups in a path ("Settings → Notifications") and buttons in
/// quotes ("Started"). Each is read from [Strings], so the English list
/// says them as the app shows them ([faqLocalNames]).
final faqNames = <String Function(Strings)>[
  (s) => s.instellingen,
  (s) => s.meldingen,
  (s) => s.grpHulp,
  (s) => s.feedbackTitel,
  (s) => s.feedbackSoort(FeedbackKind.melding),
  (s) => s.timerHulpTitel,
  (s) => s.privacyBronnen,
  (s) => s.huisTitel,
  (s) => s.stroomEnPrijs,
  (s) => s.grpApparaten,
  (s) => s.grpPlaatsPanelen,
  (s) => s.grpDak,
  (s) => s.volledigTitel,
  (s) => s.gedaan,
  (s) => s.tijdAanpassen,
  (s) => s.waarom,
  (s) => s.zoRekenenWe,
  (s) => s.andersMenu,
  (s) => s.inAgenda,
  (s) => s.inAgendaBestand,
  (s) => s.kloptGisteren,
  (s) => s.teZonnig,
  (s) => s.klopte,
  (s) => s.teSomber,
  // allInTitel left on 24 December 2026: the FAQ no longer names that
  // field (no hourly prices in euros or Danish kroner in the app now).
  (s) => s.anderDakVraag,
  (s) => s.anderDakJa,
  (s) => s.panelenVraag,
  (s) => s.tariefWeetNiet,
  // u2data (audit, Settings paths): the groups the paths now name.
  (s) => s.grpMeldingenThuis,
  (s) => s.grpApp,
  (s) => s.jeGegevens,
  // u2a11y (audit 100, dims 42/95): the T5 leftovers still in English.
  (s) => s.meerKnop,
  (s) => s.overzichtTitel,
  (s) => s.meerDetails,
  (s) => s.opbrengstLink,
  (s) => s.herstelKnop,
  (s) => s.anderMoment,
  (s) => s.statusVoorbij,
  (s) => _bare(s.momentVoorbij),
  (s) => _bare(s.jaarOpbrengstKort),
  (s) => _bare(s.prijsGoedkoopTitel(_slot, isToday: true)),
  (s) => _bare(s.prijsGoedkoopTitel(_slot, isToday: false)),
  // Group AL (round 7): the names the new answers quote.
  (s) => s.hulpMelding,
  (s) => s.testMeldingKnop,
  (s) => s.backupTitel,
  (s) => s.stilleUren2Titel,
  (s) => s.wanneerMoment,
  (s) => s.timerMerkKop,
];

/// A place holder for a value in a title ("Cheap today: 10:00–14:00").
const _slot = '\u0001';

/// [label] as the FAQ quotes it: without a value slot, a closing full
/// stop or a closing remark in brackets ("… last year (optional)").
String _bare(String label) => label
    .replaceAll(_slot, '')
    .replaceAll(RegExp(r'\s*[(（][^()（）]*[)）]\s*$'), '')
    .replaceAll(RegExp(r'^[\s:：،]+|[\s:：،.。]+$'), '');

/// [text] of the English list with the app's names ([faqNames]) as
/// [local] writes them: only where the text names them as the app does,
/// in a path (next to "→") or in quotes, so a word in a sentence stays.
String faqLocalNames(String text, Strings local) {
  final en = Strings.of(AppLanguage.en);
  if (identical(local, en)) return text;
  final pairs = [
    for (final name in faqNames) (name(en), name(local)),
  ]..sort((a, b) => b.$1.length.compareTo(a.$1.length));
  var out = text;
  for (final (from, to) in pairs) {
    if (from.isEmpty || from == to) continue;
    final f = RegExp.escape(from);
    out = out.replaceAllMapped(
        RegExp('(?<=→ )$f(?=[ .,:;)\']|\$)|$f(?= →)|(?<=")$f(?=")'),
        (_) => to);
  }
  return out;
}

/// Where a link of the help page opens: a web address as it is, a page of
/// the privacy site (delete.html) on that site; empty without one.
String faqLinkUrl(String target) =>
    target.startsWith('https://') ? target : sitePage(target);

class FaqScreen extends StatefulWidget {
  /// The home's country (batch UI, P019-3), null when not known.
  final Country? country;

  /// What is searched when the page opens: a question's own words open
  /// its answer at once.
  final String query;
  const FaqScreen({super.key, this.country, this.query = ''});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

/// Whether [text] holds every word of [query], case and accents of the
/// letters as typed aside (14 Dec 2026: the list has dozens of questions).
/// Verbeteringen I: accents too, as the town search ([foldForSearch]):
/// "electricite" finds "électricité", "warmepumpe" "Wärmepumpe".
bool faqMatches(String text, String query) =>
    faqMatchesWords(text, faqQueryWords(query));

/// Group AG (round 6): the folded words of [query], made once per key
/// press for the whole list ([faqMatchesWords]); each question folded
/// the same query again (and built a new pattern for it).
List<String> faqQueryWords(String query) => foldForSearch(query)
    .split(_spaces)
    .where((w) => w.isNotEmpty)
    .toList(growable: false);

final _spaces = RegExp(r'\s+');

/// Whether [text] holds every one of [words] ([faqQueryWords]).
bool faqMatchesWords(String text, List<String> words) {
  // Folded once per question, not on every key press.
  final hay = _faqFolded.putIfAbsent(text, () => foldForSearch(text));
  return words.every(hay.contains);
}

/// The folded text of each question with its answers, as searched (a
/// few hundred entries at most: the lists of the languages used).
final _faqFolded = <String, String>{};

class _FaqScreenState extends State<FaqScreen> {
  late final _query = TextEditingController(text: widget.query);

  /// Group AL (round 7): each question's fold, by its place in the whole
  /// list, so a search with one hit can open that answer.
  final _folds = <int, ExpansibleController>{};

  /// The search that last opened its one hit: opened once, so a reader
  /// who closes it again keeps it closed while the search stays.
  String? _openedFor;

  ExpansibleController _fold(int i) =>
      _folds.putIfAbsent(i, ExpansibleController.new);

  @override
  void dispose() {
    _query.dispose();
    for (final c in _folds.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Group AL (round 7): a search with exactly one question found opens
  /// its answer (after this frame: the fold may be new in it); before, the
  /// reader still had to find and tap the one closed question.
  void _openSingleHit(String query, List<(int, String, Object)> shown) {
    if (query.isEmpty || shown.length != 1) {
      _openedFor = null;
      return;
    }
    if (_openedFor == query) return;
    _openedFor = query;
    final fold = _fold(shown.single.$1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) fold.expand();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final language = appLanguage.value;
    final english = faqInEnglish(language);
    final query = _query.text.trim();
    final words = faqQueryWords(query);
    // Each question keeps its place in the whole list as its key, so a
    // search does not renumber the questions.
    final shown = [
      for (final (i, (question, answers)) in [
        for (final (q, a) in faqFor(language, country: widget.country))
          english
              ? (
                  faqLocalNames(q, S),
                  [for (final t in a) (faqLocalNames(t, S), faqLinks[t])]
                )
              : (q, [for (final t in a) (t, faqLinks[t])]),
      ].indexed)
        if (query.isEmpty ||
            faqMatchesWords(
                [question, for (final (a, _) in answers) a].join('\n'),
                words))
          (i, question, answers),
    ];
    _openSingleHit(query, shown);
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(S.faqNietGevonden,
                key: const ValueKey('faq_niet_gevonden'),
                style: theme.textTheme.bodyLarge),
          ),
        for (final (i, question, answers) in shown)
          FoldInView(
              // A filter moves the questions: the open one stays itself.
              key: ValueKey('faq_vak_$i'),
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
            key: ValueKey('faq_$i'),
            controller: _fold(i),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            expandedAlignment: AlignmentDirectional.centerStart,
            // Group AL (round 7): each question a heading, so a screen
            // reader jumps from question to question (as the word list,
            // group Y); it read only as a button among the answers.
            title: Semantics(
                header: true,
                child: WholeWords(child: Text(question, style: theme.textTheme.titleMedium))),
            children: [
              for (final (a, links) in answers) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(a, style: theme.textTheme.bodyLarge),
                ),
                // The help page's links (privacy, deleting your data, the
                // sources), tappable here too; a page of the privacy site
                // only when the build has one.
                for (final (label, target) in links ?? const <(String, String)>[])
                  if (faqLinkUrl(target) case final url when url.isNotEmpty)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      // Group Z (round 5): a screen reader hears that the
                      // link leaves the app.
                      child: Semantics(
                        onTapHint: S.opentInBrowser,
                        child: TextButton.icon(
                          style:
                              TextButton.styleFrom(padding: EdgeInsets.zero),
                          icon: const AppIcon(Icons.open_in_new),
                          label: Text(label),
                          onPressed: () => openOrCopy(context, url),
                        ),
                      ),
                    ),
              ],
            ],
          )),
      ],
    );
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.faqTitel)),
          readable: true),
      // 14 Dec 2026: an answer can be selected and copied (a path to
      // send on, a step to keep), as on "Privacy en bronnen".
      body: SelectionArea(
        child: ContentWidth(
        readable: true,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            TextField(
              key: const ValueKey('faq_zoek'),
              controller: _query,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                labelText: S.faqZoeken,
                border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(28))),
                prefixIcon: const AppIcon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        key: const ValueKey('faq_zoek_wis'),
                        tooltip: S.tariefWissen,
                        icon: const AppIcon(Icons.close),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            if (english) ...[
              Text(S.faqAlleenEngels,
                  key: const ValueKey('faq_engels'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 8),
            ],
            // The English list reads left to right in every language.
            english
                ? Directionality(
                    textDirection: TextDirection.ltr, child: list)
                : list,
            const SizedBox(height: 12),
            Text(S.faqNietErbij, style: theme.textTheme.bodyLarge),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('faq_bericht'),
                // Flush with the text above, as every link.
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const AppIcon(Icons.chat_bubble_outline),
                label: Text(S.feedbackTitel),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        // A missing question is no fault report: start on
                        // "anders", with the technical block off.
                        builder: (_) => const FeedbackScreen(
                            initialKind: FeedbackKind.anders))),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
