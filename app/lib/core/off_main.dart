import 'dart:io' show Platform;
import 'dart:isolate';

/// r4-m2 (review 4, #40): [work] on another core ([Isolate.run]), so the
/// screen never waits for it; on this one when that cannot be (what it
/// needs cannot go to another isolate) or under `flutter test`, whose
/// widget tests run on a fake clock that an isolate never answers.
/// [force]: on another core in a test too. Errors [work] throws come back
/// as they are; [onThisCore] decides which ones are worth a second try
/// here (default: none).
Future<T> runOffMain<T>(T Function() work,
    {bool? force, bool Function(Object error)? onThisCore}) async {
  if (!(force ?? !_inFlutterTest)) return work();
  try {
    return await Isolate.run(work);
  } catch (e) {
    if (onThisCore != null && onThisCore(e)) return work();
    rethrow;
  }
}

final bool _inFlutterTest = () {
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}();
