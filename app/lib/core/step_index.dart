import 'pv_system.dart';

/// r4-m2 (review 4, #40): which weather step holds a moment, in O(1).
/// Forecast steps are of one length one after the other (hourly, or a
/// quarter), so the index is the time since the first step divided by
/// the step's length. Steps that are not (a gap, mixed lengths) are
/// searched by halving, as before: the answer is the same either way.
class StepIndex {
  final List<WeatherStep> steps;
  final int _firstUs;
  final int _stepUs;
  final bool _even;

  StepIndex._(this.steps, this._firstUs, this._stepUs, this._even);

  factory StepIndex(List<WeatherStep> steps) {
    if (steps.isEmpty) return StepIndex._(steps, 0, 0, false);
    final first = steps.first.startUtc.microsecondsSinceEpoch;
    final len = steps.first.duration.inMicroseconds;
    var even = len > 0;
    for (var i = 1; even && i < steps.length; i++) {
      final s = steps[i];
      even = s.duration.inMicroseconds == len &&
          s.startUtc.microsecondsSinceEpoch == first + i * len;
    }
    return StepIndex._(steps, first, len, even);
  }

  /// The index of the step that holds [t] (its start up to its end), or
  /// -1 when no step does.
  int indexOf(DateTime t) {
    if (steps.isEmpty) return -1;
    final us = t.microsecondsSinceEpoch;
    if (_even) {
      if (us < _firstUs) return -1;
      final i = (us - _firstUs) ~/ _stepUs;
      return i < steps.length ? i : -1;
    }
    var lo = 0, hi = steps.length - 1, idx = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (steps[mid].startUtc.microsecondsSinceEpoch <= us) {
        idx = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (idx < 0) return -1;
    final s = steps[idx];
    final end = s.startUtc.microsecondsSinceEpoch + s.duration.inMicroseconds;
    return us < end ? idx : -1;
  }
}
