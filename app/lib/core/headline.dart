// Review 10 #12/#13 (R10B): the head of a grey day decided once. Today's
// day card, the widget and the morning messages (Android and the iOS
// messages planned ahead) each word it their own way (long, short), but
// WHAT they say comes from this one pure function, so they cannot drift
// apart again (review 8 found one such drift; review 10 bug A was another).
// Pure: no Flutter, no storage, no clock of its own.
library;

import 'off_grid.dart';
import 'week_ahead.dart';

/// What a grey day's head says, in order of precedence.
enum HeadKind {
  /// Off-grid: the battery gets tight before the day worth waiting for
  /// ([batteryBeforeWaiting]): the battery's advice leads.
  batteryTight,

  /// The panels give too little today and no later day helps
  /// ([DayPlan.tooLittleSun]).
  tooLittle,

  /// A later day is worth waiting for ("Wacht tot dinsdag").
  waitFor,

  /// No better day comes: today's best two hours.
  bestChance,

  /// Nothing to point at.
  generic,
}

/// The decision behind a grey day's head for day [index] (0 = today).
class HeadlineModel {
  final HeadKind kind;

  /// The day the head names ([HeadKind.waitFor], [HeadKind.bestChance]).
  final DayOutlook? day;

  /// [HeadKind.batteryTight]: the day the battery gets tight.
  final DateTime? tight;

  /// The day the head is about (0 = today).
  final int index;

  const HeadlineModel(
      {required this.kind, required this.index, this.day, this.tight});

  /// Whether the named day is "morgen" for someone reading on day
  /// [readIndex] (0 = today). Today's screen is read today, whatever tab
  /// is open (review 10 #1: on the tab Morgen, a wait until the day after
  /// is "Wacht tot maandag", not "Wacht tot morgen"); a morning message
  /// is read on the day it is about.
  bool isTomorrowFor(int readIndex) =>
      day != null && day!.index == readIndex + 1;

  @override
  String toString() =>
      'HeadlineModel($kind, index $index, day ${day?.index}, tight $tight)';
}

/// The head of grey day [index] at [nowUtc]; [tooLittle] the plan's
/// [DayPlan.tooLittleSun]; [offGrid] off-grid's outlook (null: on the
/// grid).
HeadlineModel greyHeadline(WeekOutlook week, int index, DateTime nowUtc,
    {bool tooLittle = false, OffGridOutlook? offGrid}) {
  final advice = week.lowSunAdvice(index, nowUtc);
  final tight = batteryBeforeWaiting(offGrid, advice, tab: index);
  if (tight != null) {
    return HeadlineModel(
        kind: HeadKind.batteryTight, index: index, tight: tight);
  }
  if (tooLittle && advice.kind != LowSun.waitFor) {
    return HeadlineModel(kind: HeadKind.tooLittle, index: index);
  }
  return switch (advice.kind) {
    LowSun.waitFor =>
      HeadlineModel(kind: HeadKind.waitFor, index: index, day: advice.day),
    LowSun.bestChance =>
      HeadlineModel(kind: HeadKind.bestChance, index: index, day: advice.day),
    LowSun.generic => HeadlineModel(kind: HeadKind.generic, index: index),
  };
}
