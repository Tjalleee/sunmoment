// "Opnieuw" under a note on Today says that it is busy, and takes no
// second tap meanwhile.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';

void main() {
  final busy = find.byKey(const ValueKey('opnieuw_bezig'));

  Future<void> show(WidgetTester t, FutureOr<void> Function() retry) =>
      t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ListView(children: [
        StaleBanner(since: DateTime.utc(2026, 12, 4, 8), onRetry: retry),
      ]))));

  testWidgets('a ring while it tries, then the button again', (t) async {
    var tries = 0;
    var done = Completer<void>();
    await show(t, () {
      tries++;
      return done.future;
    });
    await t.tap(find.text(S.opnieuw));
    await t.pump();
    expect(busy, findsOneWidget);
    await t.tap(find.text(S.opnieuw));
    await t.pump();
    expect(tries, 1);
    done.complete();
    await t.pump();
    await t.pump();
    expect(busy, findsNothing);
    done = Completer<void>();
    await t.tap(find.text(S.opnieuw));
    await t.pump();
    expect(tries, 2);
    done.complete();
    await t.pumpAndSettle();
  });

  testWidgets('nothing to wait for: a plain button', (t) async {
    await show(t, () {});
    await t.tap(find.text(S.opnieuw));
    await t.pump();
    expect(busy, findsNothing);
  });
}
