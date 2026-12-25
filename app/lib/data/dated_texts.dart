/// Cluster kappa (29 November 2026, backlog R11, masterplan P1): one
/// register of the texts that stop being true on a date ("geldigTot").
///
/// A text here either swaps by itself on [DatedText.until] (the app, or
/// the website build) or must be changed by hand by then (a store
/// text). test/datums_test.dart reads this register: it fails on the real
/// calendar day when a hand-changed text still has its old words, and at
/// any time when the text for after the date is missing or the date here
/// differs from the one the code swaps on.
///
/// Not repeated here, but date-bound in the same way and checked by the
/// same test: a weetje with an end day ([WeetjeInfo.until],
/// data/weetjes_bronnen.dart) and a rule with an end day
/// ([RuleMeta.validUntil], app/regels/*.json). [datedTextDays] lists them
/// all together.
///
/// Nothing in the app reads this file: it changes no text.
library;

import '../core/regelboek.dart' show allRuleMetas, ruleDay;
import 'countries.dart';
import 'weetjes_bronnen.dart';

/// One date-bound text.
class DatedText {
  final String id;

  /// The first day the text no longer holds ('yyyy-mm-dd', on the clock
  /// of the place it is about).
  final String until;

  /// Where the text is, from the repository root.
  final List<String> files;

  /// Words that must be gone from [files] from [until] on: for a text
  /// that is changed by hand. Null for one that swaps by itself.
  final String? phrase;

  /// Where the text for after [until] waits (from the repository root),
  /// or null.
  final String? after;

  /// Whether the app or the build swaps the text by itself on [until].
  final bool automatic;

  /// For a text that swaps by itself: the file and the constant whose date
  /// must be [until] (`SALDEREN_GESTOPT = "2027-01-01"`), or null.
  final ({String file, String text})? swapsOn;

  /// What the text is, in a few words.
  final String what;

  const DatedText({
    required this.id,
    required this.until,
    required this.files,
    required this.what,
    this.phrase,
    this.after,
    this.automatic = false,
    this.swapsOn,
  });
}

/// The register. The day after Dutch net metering ([Country.nettingEnds])
/// is the first entry's date for all of them today.
const datedTexts = <DatedText>[
  DatedText(
    id: 'store-nl-salderen',
    until: '2027-01-01',
    files: ['internal notes', 'internal notes'],
    phrase: 'kun je vanaf 1 januari 2027 niet meer salderen',
    after: 'internal notes',
    what: 'Store text (Google Play, App Store), Dutch: "In Nederland kun '
        'je vanaf 1 januari 2027 niet meer salderen." By hand in both stores.',
  ),
  DatedText(
    id: 'website-nl-salderen',
    until: '2027-01-01',
    files: [
      'website/content/pages/nl/salderen-stopt.md',
      'website/content/pages/nl/persbericht.md',
      'website/content/nl.json',
    ],
    after: 'website/content/pages/nl/na-salderen/salderen-stopt.md',
    automatic: true,
    swapsOn: (
      file: 'app/tool/website_build.py',
      text: 'SALDEREN_GESTOPT = "2027-01-01"',
    ),
    what: 'Website, Dutch: the explainer, the press release and the texts '
        'of nl.json about the end of net metering; the build takes the '
        'past-tense versions (na-salderen, "na_salderen") from that day. '
        'The site must be built again on 1 January 2027.',
  ),
  DatedText(
    id: 'help-nl-zolang-saldeer',
    until: '2027-01-01',
    files: ['internal notes'],
    automatic: true,
    swapsOn: (
      file: 'app/tool/website_build.py',
      text: 'SALDEREN_GESTOPT = "2027-01-01"',
    ),
    what: 'Help page, Dutch: the question "Wat levert het op zolang ik '
        'saldeer?" goes from the website on that day (website_build.py, '
        'help) and from the app\'s FAQ once netting has ended (faqFor, '
        'faqNettingIndex, Country.nettingEnds).',
  ),
];

/// Every first day a date-bound text no longer holds, by where it comes
/// from: this register, the weetjes with an end day and the rules with
/// one (the day after [RuleMeta.validUntil]): "register
/// store-nl-salderen" → "2027-01-01".
Map<String, String> datedTextDays() => {
      for (final t in datedTexts) 'register ${t.id}': t.until,
      for (final c in Country.values)
        for (final (i, w) in weetjesInfo(c).indexed)
          if (w.until != null) 'weetje ${c.name} #$i': w.until!,
      for (final m in allRuleMetas)
        if (m.endsOn case final e?) 'regel ${m.id}': ruleDay(e),
    };
