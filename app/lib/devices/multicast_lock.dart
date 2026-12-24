// Verbeteringen B5: Android drops multicast packets unless an app holds a
// WifiManager.MulticastLock (SystemChannel.kt "multicastLock"). The mDNS
// search (discovery.dart) and the SMA Energy Meter reader both listen to
// multicast and can overlap; the native lock is not reference counted, so
// the count is kept here: on at 0 -> 1, off at 1 -> 0.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

const _system = MethodChannel('app.sunmoment/system');

/// Tests only: pretend to be (or not to be) Android.
@visibleForTesting
bool? debugMulticastIsAndroid;

int _holders = 0;

/// How many callers hold the lock now (tests).
@visibleForTesting
int get multicastLockHolders => _holders;

/// Runs [f] with Android's multicast lock held; elsewhere just runs it.
/// Never throws for the lock itself.
Future<T> withMulticastLock<T>(Future<T> Function() f) async {
  if (!(debugMulticastIsAndroid ?? Platform.isAndroid)) return f();
  if (_holders++ == 0) await _set(true);
  try {
    return await f();
  } finally {
    if (--_holders == 0) await _set(false);
  }
}

Future<void> _set(bool on) async {
  try {
    await _system.invokeMethod<bool>('multicastLock', {'on': on});
  } catch (_) {}
}
