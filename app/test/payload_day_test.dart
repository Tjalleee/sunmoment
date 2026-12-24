import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notification_actions.dart';

void main() {
  test('a payload with a broken day is refused before any action runs', () {
    expect(MessagePayload.decode('{"k":"o","d":"not-a-day"}'), isNull);
    expect(MessagePayload.decode('{"k":"o","d":"2026-12-04"}')?.day,
        '2026-12-04');
  });

  // Review-N1973, Review-N1974 (review repo, 18 Dec 2026).
  test('broken payloads are refused, unknown fields ignored', () {
    for (final raw in [
      '',
      'x',
      '[]',
      '{"d":"2026-12-18"}',
      '{"k":"ochtend"}',
      '{"k":1,"d":"2026-12-18"}',
      '{"k":"ochtend","d":"2026-12-18","r":"wasmachine"}',
      '{"k":"ochtend","d":"2026-12-18","u":"morgen"}',
    ]) {
      expect(MessagePayload.decode(raw), isNull, reason: raw);
    }
    final p = MessagePayload.decode('{"k":"ochtend","d":"2026-12-18",'
        '"r":["wasmachine",3],"x":true,"i":"7","z":5,"n":"ja"}')!;
    expect(p.runs, ['wasmachine']);
    expect(p.id, isNull);
    expect(p.undo, isNull);
    expect(p.skip, isFalse);
    expect(p.timers, isNull);
  });
}
