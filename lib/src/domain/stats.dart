import 'dart:math';

import 'package:flutter/foundation.dart';

import 'day.dart';
import 'habit.dart';
import 'streaks.dart';

@immutable
class HabitStats {
  const HabitStats({
    required this.totalCompletions,
    required this.streak,
    required this.successRate,
    required this.doneThisWeek,
    required this.byWeekday,
  });

  final int totalCompletions;
  final Streak streak;

  /// Share of the target reached in the last 30 days, 0–1.
  final double successRate;

  /// Completions from Monday up to today.
  final int doneThisWeek;

  /// Completions per weekday, index 0 = Monday.
  final List<int> byWeekday;
}

HabitStats statsOf(Habit habit, Day today) {
  final past = habit.completions.where((day) => !day.isAfter(today));
  final byWeekday = List.filled(7, 0);
  for (final day in past) {
    byWeekday[day.weekday - 1]++;
  }
  return HabitStats(
    totalCompletions: past.length,
    streak: streakOf(habit, today),
    successRate: successRate(habit, today),
    doneThisWeek: doneInWeek(habit, today),
    byWeekday: List.unmodifiable(byWeekday),
  );
}

/// How many times the habit was done from Monday of [today]'s week up to [today].
int doneInWeek(Habit habit, Day today) {
  final monday = today.startOfWeek;
  return habit.completions
      .where((day) => !day.isBefore(monday) && !day.isAfter(today))
      .length;
}

/// Share (0–1) of the target reached in the last [window] days including [today].
///
/// The window never starts before the habit was created, so a new habit is not punished
/// for days when it did not exist yet. A weekly habit is expected `timesPerWeek / 7` times
/// per day; overachieving is capped at 100 %.
double successRate(Habit habit, Day today, {int window = 30}) {
  var start = today.addDays(1 - window);
  if (start.isBefore(habit.createdOn)) start = habit.createdOn;
  if (start.isAfter(today)) return 0;
  final days = today.differenceInDays(start) + 1;
  final done = habit.completions
      .where((day) => !day.isBefore(start) && !day.isAfter(today))
      .length;
  final expected = habit.frequency.isDaily
      ? days.toDouble()
      : habit.frequency.timesPerWeek * days / 7;
  return min(1.0, done / expected);
}

/// Share of habits done on [day] among the habits that already existed then (0–1).
double dayScore(List<Habit> habits, Day day) {
  final active = habits
      .where((habit) => !habit.createdOn.isAfter(day))
      .toList();
  if (active.isEmpty) return 0;
  return active.where((habit) => habit.isDoneOn(day)).length / active.length;
}
