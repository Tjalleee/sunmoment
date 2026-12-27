import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/age_signal.dart';

/// The store's age signal (lib/data/age_signal.dart) with a fake native
/// side: every answer, every kind of failure, and nothing with the switch
/// off.
void main() {
  const channel = MethodChannel('app.sunmoment/age');
  final calls = <String>[];

  /// [required] and [signal]: a value, or a function that gives or throws.
  void native({Object? required = true, Object? signal}) {
    Future<Object?> give(Object? v) async => v is Function ? await v() : v;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
      calls.add(call.method);
      return give(call.method == 'required' ? required : signal);
    });
  }

  void lifecycle(AppLifecycleState s) =>
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(s);

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    calls.clear();
    AgeSignal.debugReset();
    ageSignalEnabled = true;
  });
  tearDown(() {
    AgeSignal.debugReset();
    ageSignalEnabled = kAgeSignal;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('the switch is off in the code that ships', () {
    expect(kAgeSignal, isFalse);
  });

  testWidgets('switch off: the store is never called', (tester) async {
    ageSignalEnabled = false;
    native(signal: {'state': 'shared', 'lower': 0, 'upper': 12});
    AgeSignal.start();
    await AgeSignal.check();
    await tester.pump();
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, isEmpty);
    expect(AgeSignal.underThirteen.value, isFalse);
  });

  test('not mandatory here: no age is asked, and not again', () async {
    native(
        required: false, signal: {'state': 'shared', 'lower': 0, 'upper': 12});
    await AgeSignal.check();
    await AgeSignal.check();
    expect(calls, ['required']);
    expect(AgeSignal.underThirteen.value, isFalse);
  });

  test('no answer about mandatory counts as not mandatory', () async {
    native(required: null);
    await AgeSignal.check();
    expect(calls, ['required']);
  });

  for (final (name, reply, under) in <(String, Map<String, Object?>?, bool)>[
    ('Google Play 0-12', {'state': 'shared', 'lower': 0, 'upper': 12}, true),
    ('App Store under 13', {'state': 'shared', 'upper': 13}, true),
    ('own ages, 0-14', {'state': 'shared', 'lower': 0, 'upper': 14}, true),
    ('Google Play 13-15', {'state': 'shared', 'lower': 13, 'upper': 15}, false),
    ('App Store 13-16', {'state': 'shared', 'lower': 13, 'upper': 16}, false),
    ('16-17', {'state': 'shared', 'lower': 16, 'upper': 17}, false),
    ('18+', {'state': 'shared', 'lower': 18, 'upper': null}, false),
    ('shared without a range', {'state': 'shared'}, false),
    ('not shared', {'state': 'notShared'}, false),
    ('age not checked yet', {'state': 'verificationRequired'}, false),
    ('a state of a later version', {'state': 'new', 'upper': 12}, false),
    ('empty', null, false),
  ]) {
    test('answer: $name', () async {
      native(signal: reply);
      await AgeSignal.check();
      expect(calls, ['required', 'signal']);
      expect(AgeSignal.underThirteen.value, under);
      // One answer per start of the app.
      await AgeSignal.check();
      expect(calls, hasLength(2));
    });
  }

  test('no native side: quiet, and not again', () async {
    await AgeSignal.check();
    native(signal: {'state': 'shared', 'upper': 12});
    await AgeSignal.check();
    expect(calls, isEmpty);
    expect(AgeSignal.underThirteen.value, isFalse);
  });

  test('an old phone or no Google Play: not again', () async {
    native(required: () => throw PlatformException(code: 'unsupported'));
    await AgeSignal.check();
    await AgeSignal.check();
    expect(calls, ['required']);
  });

  test('a passing failure: again later, three times at most', () async {
    native(required: () => throw PlatformException(code: 'retry'));
    for (var i = 0; i < 6; i++) {
      await AgeSignal.check();
    }
    expect(calls, List.filled(AgeSignal.maxTries, 'required'));
  });

  test('a failure of the second call: the next try can succeed', () async {
    native(signal: () => throw PlatformException(code: 'retry'));
    await AgeSignal.check();
    expect(AgeSignal.underThirteen.value, isFalse);
    native(signal: {'state': 'shared', 'lower': 0, 'upper': 12});
    await AgeSignal.check();
    expect(AgeSignal.underThirteen.value, isTrue);
  });

  test('an answer of another shape: as unknown', () async {
    native(required: 'yes');
    await AgeSignal.check();
    expect(AgeSignal.underThirteen.value, isFalse);
    native(signal: [1, 2]);
    await AgeSignal.check();
    expect(AgeSignal.underThirteen.value, isFalse);
  });

  testWidgets('a store that never answers: given up, tried on coming back',
      (tester) async {
    native(required: () => Completer<bool>().future);
    AgeSignal.start();
    await tester.pump();
    // Coming back while the first try still runs: no second one next to it.
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, ['required']);
    await tester.pump(AgeSignal.requiredTimeout);
    native(signal: () => Completer<Object?>().future);
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, ['required', 'required', 'signal']);
    await tester.pump(AgeSignal.signalTimeout);
    expect(AgeSignal.underThirteen.value, isFalse);
  });

  testWidgets('NotUnderThirteen follows the signal, only with the switch on',
      (tester) async {
    await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.ltr,
        child:
            NotUnderThirteen(instead: Text('instead'), child: Text('child'))));
    expect(find.text('child'), findsOneWidget);
    AgeSignal.debugUnderThirteen = true;
    await tester.pump();
    expect(find.text('child'), findsNothing);
    expect(find.text('instead'), findsOneWidget);
    ageSignalEnabled = false;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.ltr,
        child: NotUnderThirteen(child: Text('child'))));
    expect(find.text('child'), findsOneWidget);
  });
}
