import 'dart:async';

/// One job at a time, and never a lost request: a call while the job runs
/// does not start a second one next to it, but one more run after it (a
/// change made meanwhile is then planned too). Calls during that wait
/// share it. For the morning pipeline (background/scheduler.dart), which
/// app start, Today, Settings and the setup can all ask for at once.
class SingleFlight {
  Future<void>? _running;
  Future<void>? _queued;
  Future<void> Function()? _queuedJob;

  /// Whether a job runs now.
  bool get busy => _running != null;

  /// Ends when the job that runs now (and the one queued after it, if
  /// any) has ended, whatever its outcome. At once when nothing runs.
  Future<void> get idle {
    final last = _queued ?? _running;
    if (last == null) return Future<void>.value();
    return last.then<void>((_) {}, onError: (Object _) {});
  }

  /// Runs [job] now, or once more after the job that runs now. The future
  /// ends when the run that covers this call ends (with its error). The
  /// queued run does the job of the last call that joined it, so no
  /// caller's job is lost when they pass different ones.
  Future<void> run(Future<void> Function() job) {
    final running = _running;
    if (running == null) return _start(job);
    _queuedJob = job;
    return _queued ??= running.then<void>((_) {}, onError: (Object _) {}).then(
        (_) {
      final next = _queuedJob!;
      _queued = null;
      _queuedJob = null;
      return _start(next);
    });
  }

  Future<void> _start(Future<void> Function() job) {
    final f = Future<void>.sync(job);
    _running = f;
    return f.whenComplete(() {
      // Audit a25 robust-2: with a run queued, this one still counts as
      // running until the queued one starts, so a call in that gap joins
      // the queued run instead of starting a third next to it.
      if (identical(_running, f) && _queued == null) _running = null;
    });
  }
}
