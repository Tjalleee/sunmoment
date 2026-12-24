// openOrCopy (ui/open_link.dart) hands only a web page to the system:
// https with a host, no user name or password. Anything else is copied.
//
//   cd app && flutter test test/open_link_test.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/open_link.dart';

void main() {
  test('only https pages with a host count as web links', () {
    for (final ok in [
      'https://sunmoment.earth/en/',
      'https://www.example.org/a?b=1#c',
      'https://[fd00::1]/x',
    ]) {
      expect(isWebLink(ok), isTrue, reason: ok);
    }
    for (final no in [
      '',
      'http://example.org/',
      'HTTPS://example.org/',
      'https:/example.org',
      'https://',
      'https://user:pass@example.org/',
      'intent://scan/#Intent;scheme=zxing;end',
      'javascript:alert(1)',
      'file:///etc/hosts',
      'content://app.sunmoment/x',
      'market://details?id=app.sunmoment',
      ' https://example.org/',
    ]) {
      expect(isWebLink(no), isFalse, reason: no);
    }
  });

  testWidgets('another address is copied, never handed to the system', (
    t,
  ) async {
    useLanguage(AppLanguage.nl);
    final copied = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final opened = <String>[];
    final before = openLinkForTest;
    openLinkForTest = (u) async {
      opened.add(u);
      return true;
    };
    addTearDown(() => openLinkForTest = before);
    var url = 'intent://x#Intent;end';
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openOrCopy(context, url),
              child: const Text('bron'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('bron'));
    await t.pump();
    expect(opened, isEmpty);
    expect(copied, ['intent://x#Intent;end']);
    expect(find.text(S.linkNietOpen), findsOneWidget);

    url = 'https://sunmoment.earth/';
    await t.tap(find.text('bron'));
    await t.pump();
    expect(opened, ['https://sunmoment.earth/']);
    expect(copied, hasLength(1));
  });
}
