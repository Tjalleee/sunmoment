/// Review 6, §21.10: how long this start took until the first frame, for
/// the technical info of a feedback message ("start: … ms to first
/// frame"). Kept in memory only: it is about this start of the app, is
/// never stored and never sent by itself.
library;

final _watch = Stopwatch();

/// The time from [markAppStart] to the first frame of this start, in
/// milliseconds; null until that frame was drawn.
int? startToFirstFrameMs;

/// Called first thing in main().
void markAppStart() {
  startToFirstFrameMs = null;
  _watch
    ..reset()
    ..start();
}

/// Called after the first frame; later calls change nothing.
void markFirstFrame() {
  if (!_watch.isRunning) return;
  _watch.stop();
  startToFirstFrameMs = _watch.elapsedMilliseconds;
}
