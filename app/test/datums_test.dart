// Masterplan P1 (internal notes, batch 0): texts and
// rules with a date. The app hides them by itself once the date is past;
// this test fails on the real calendar day, so the text or rule is taken
// out of the code instead of lying there unused (or a store text that
// says "stops on 1 January 2027" stays live).
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/dated_texts.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';

/// Today on the wall calendar (not the tests' fixed clock).
String _today() => ruleDay(DateTime.now());

void main() {
  final today = _today();

  test('no weetje is past its end date', () {
    final over = [
      for (final c in Country.values)
        for (final (i, w) in weetjesInfo(c).indexed)
          // Not shown yet (a weetje with a start day) is not "over".
          if (!w.pending &&
              w.until != null &&
              today.compareTo(w.until!) >= 0)
            '${c.name} #$i (tot ${w.until})',
    ];
    expect(over, isEmpty,
        reason: 'Haal deze weetjes weg (in alle 23 talen en in '
            'weetjes_bronnen.dart): $over');
  });

  test('no rule is past its last day or its shelf life', () {
    final over = [
      for (final m in allRuleMetas)
        // A rule that had ended already when it was checked is kept on
        // purpose (history); one that ended since must be looked at.
        if (m.validUntil != null &&
            today.compareTo(m.validUntil!) > 0 &&
            m.checked.compareTo(m.validUntil!) <= 0)
          '${m.id}: geldig tot ${m.validUntil}'
        else if (m.hideAfter != null && today.compareTo(m.hideAfter!) > 0)
          '${m.id}: bedrag verborgen sinds ${m.hideAfter} (nakijken)',
    ];
    expect(over, isEmpty,
        reason: 'Werk deze regels bij in app/regels/*.json: $over');
  });

  // Cluster kappa (29 November 2026, R11): the register of date-bound
  // texts (data/dated_texts.dart) replaces the one store check that was
  // here; that check is its first entry.
  group('the register of date-bound texts', () {
    test('a text changed by hand no longer has its old words', () {
      final stale = [
        for (final t in datedTexts)
          if (t.phrase != null && today.compareTo(t.until) >= 0)
            for (final f in t.files)
              if (File('../$f').existsSync() &&
                  File('../$f').readAsStringSync().contains(t.phrase!))
                '${t.id}: $f',
      ];
      expect(stale, isEmpty,
          reason: 'Pas deze teksten aan (zie data/dated_texts.dart, "after"): '
              '$stale');
    });

    test('every entry is complete: files, the text for after, the date', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('the register of dated texts lists files in the internal notes');
        return;
      }
      final ids = <String>{};
      for (final t in datedTexts) {
        expect(ids.add(t.id), isTrue, reason: 'twice: ${t.id}');
        expect(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(t.until), isTrue,
            reason: t.id);
        expect(t.phrase != null || t.automatic, isTrue,
            reason: '${t.id}: by hand (phrase) or by itself (automatic)');
        for (final f in [...t.files, ?t.after]) {
          expect(File('../$f').existsSync(), isTrue, reason: '${t.id}: $f');
        }
        if (t.phrase != null && today.compareTo(t.until) < 0) {
          // Before the day the old words are still there: else the entry
          // is done and can go.
          expect(
              t.files.any((f) =>
                  File('../$f').readAsStringSync().contains(t.phrase!)),
              isTrue,
              reason: '${t.id}: "${t.phrase}" staat nergens meer');
        }
        final on = t.swapsOn;
        if (on != null) {
          expect(File('../${on.file}').readAsStringSync(), contains(on.text),
              reason: '${t.id}: the code swaps on another day');
          expect(on.text, contains(t.until), reason: t.id);
        }
      }
    });

    test('the Dutch entries follow the end of net metering', () {
      final ends = Country.nl.nettingEnds!;
      for (final t in datedTexts) {
        if (t.id.contains('-nl-')) {
          expect(t.until, ruleDay(ends), reason: t.id);
        }
      }
    });

    test('all end days together: weetjes and rules too', () {
      final days = datedTextDays();
      expect(days['register store-nl-salderen'], '2027-01-01');
      // The day after the last day of a rule (Georgia: until 31 Dec 2026).
      expect(days['regel everyone-nets-ge'], '2027-01-01');
      expect(days.keys.any((k) => k.startsWith('weetje ')), isTrue);
    });
  });

  test('the check itself: a weetje with a past date counts as over', () {
    const w = WeetjeInfo([], null, false, '2026-10-01');
    expect(w.shownOn('2026-09-30'), isTrue);
    expect(w.shownOn('2026-10-01'), isFalse);
  });
}
