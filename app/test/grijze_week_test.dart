// Masterplan P2: after a week of little sun, one calm line on Today, once
// per run of grey days (lib/ui/today/grey_run.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/grey_run.dart';

String _d(int day) => '2026-12-${day.toString().padLeft(2, '0')}';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('seven grey days in a row: the line, once per run', () async {
    for (var d = 1; d <= 6; d++) {
      expect(await GreyRun.note(_d(d), grey: true), isFalse, reason: _d(d));
    }
    expect(await GreyRun.note(_d(7), grey: true), isTrue);
    // Not shown (another card had the box): still due the next day.
    expect(await GreyRun.note(_d(8), grey: true), isTrue);
    await GreyRun.markTold(_d(8));
    // The whole day it was shown.
    expect(await GreyRun.note(_d(8), grey: true), isTrue);
    // Not again in the same run.
    expect(await GreyRun.note(_d(9), grey: true), isFalse);
    // A sunny day ends the run; another week of grey soon after says
    // nothing new.
    expect(await GreyRun.note(_d(10), grey: false), isFalse);
    for (var d = 11; d <= 31; d++) {
      expect(await GreyRun.note(_d(d), grey: true), isFalse, reason: _d(d));
    }
    // Two months later a new run brings it back.
    for (var d = 1; d <= 6; d++) {
      expect(await GreyRun.note('2027-02-0$d', grey: true), isFalse);
    }
    expect(await GreyRun.note('2027-02-07', grey: true), isTrue);
  });

  // Batch UI (P037-2): up to four days between two looks keep the run.
  test('a few days without a look keep the run; a longer gap not', () {
    var r = const GreyRun().seen(_d(1), grey: true);
    r = r.seen(_d(3), grey: true).seen(_d(9), grey: true);
    expect(r.start, _d(9), reason: 'six days apart: a new run');
    r = const GreyRun()
        .seen(_d(1), grey: true)
        .seen(_d(3), grey: true)
        .seen(_d(5), grey: true)
        .seen(_d(7), grey: true);
    expect(r.start, _d(1));
    expect(r.due(_d(7)), isTrue);
  });

  test('the card is in the one box, group "said once"', () {
    expect(BoxCard.greyRun.group, BoxGroup.once);
  });

  test('the line in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.grijzeWeek, isNotEmpty);
      expect(S.stekkerMinderDan(800), contains('800'));
    }
    useLanguage(AppLanguage.nl);
  });
}
