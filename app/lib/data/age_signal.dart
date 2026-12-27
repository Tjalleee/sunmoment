import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../config.dart' show ageSignalEnabled;

/// The store's age signal ([kAgeSignal], off): asked only where Google Play
/// or the App Store says that sharing is mandatory for this user. The law
/// in California also forbids asking where it is not (Civil Code
/// 1798.501(e), as amended by AB 1856).
///
/// Two calls on one channel, "app.sunmoment/age" (AgeSignalChannel.kt,
/// AgeSignal.swift):
/// - `required`: true when sharing is mandatory. Shows nothing.
/// - `signal`: `{state, lower, upper}`, only after a true.
///
/// All this app needs of the answer is [underThirteen], in memory. The
/// range itself is dropped at once; nothing is stored, logged or sent.
/// Nothing waits for it: without an answer (no network, an old phone, a
/// store that does not know) the app works as everywhere.
class AgeSignal {
  AgeSignal._();

  static const _channel = MethodChannel('app.sunmoment/age');

  /// How often one start of the app tries again after a failure that may
  /// pass. Each next try waits until the user comes back to the app.
  @visibleForTesting
  static const maxTries = 3;

  /// `required` shows nothing; `signal` can wait for the user (a sheet of
  /// the system).
  @visibleForTesting
  static const requiredTimeout = Duration(seconds: 15);
  @visibleForTesting
  static const signalTimeout = Duration(minutes: 3);

  /// The store says: under 13. False while unknown.
  static ValueListenable<bool> get underThirteen => _underThirteen;
  static final _underThirteen = ValueNotifier(false);

  static var _tries = 0;
  static var _done = false;
  static var _busy = false;
  static AppLifecycleListener? _lifecycle;

  /// From main(), after the first frame. Does nothing with the switch off.
  static void start() {
    if (!ageSignalEnabled || _lifecycle != null) return;
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(check()));
    unawaited(check());
  }

  /// One try. Never throws. Done after an answer, whatever it is.
  @visibleForTesting
  static Future<void> check() async {
    if (!ageSignalEnabled || _done || _busy || _tries >= maxTries) return;
    _busy = true;
    _tries++;
    try {
      final needed = await _channel
          .invokeMethod<bool>('required')
          .timeout(requiredTimeout);
      if (needed != true) {
        _done = true;
        return;
      }
      final m = await _channel
          .invokeMapMethod<String, Object?>('signal')
          .timeout(signalTimeout);
      _done = true;
      _underThirteen.value = m != null &&
          m['state'] == 'shared' &&
          rangeUnderThirteen(m['lower'], m['upper']);
    } on MissingPluginException {
      // No native side: another platform, or a build without the module.
      _done = true;
    } on PlatformException catch (e) {
      // 'unsupported': this phone will not give an answer. Else a passing
      // failure (no network, a store that is updating): the next resume.
      _done = e.code == 'unsupported';
    } catch (_) {
      // A timeout, or an answer of another shape: as a passing failure.
    } finally {
      _busy = false;
    }
  }

  /// Back to the start of the app; for tests.
  @visibleForTesting
  static void debugReset() {
    _lifecycle?.dispose();
    _lifecycle = null;
    _tries = 0;
    _done = false;
    _busy = false;
    _underThirteen.value = false;
  }

  /// For tests of the screens.
  @visibleForTesting
  static set debugUnderThirteen(bool on) => _underThirteen.value = on;
}

/// Whether a range says "under 13". Google Play gives 0 and 12, the App
/// Store no lower bound and 13 as the upper one (the first age that is no
/// longer in the range). No upper bound is the oldest group. A range that
/// starts below 13 and ends above it (the owner can set other ages in Play
/// Console) counts too: the user can be under 13.
@visibleForTesting
bool rangeUnderThirteen(Object? lower, Object? upper) =>
    upper is int && (lower is int ? lower : 0) < 13;

/// [child], but not for someone the store calls under 13: linking
/// housemates and mail to us, the two places where the makers of the app
/// could get something personal from a child.
class NotUnderThirteen extends StatelessWidget {
  final Widget child;

  /// What stands there instead; nothing by default.
  final Widget instead;
  const NotUnderThirteen(
      {super.key, required this.child, this.instead = const SizedBox.shrink()});

  @override
  Widget build(BuildContext context) => !ageSignalEnabled
      ? child
      : ValueListenableBuilder<bool>(
          valueListenable: AgeSignal.underThirteen,
          builder: (context, under, _) => under ? instead : child);
}
