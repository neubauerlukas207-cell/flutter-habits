import 'package:flutter/foundation.dart';

import 'day.dart';
import 'habit.dart';

enum StreakUnit { days, weeks }

@immutable
class Streak {
  const Streak({
    required this.current,
    required this.longest,
    required this.unit,
  });

  /// Length of the running streak. It is not broken yet while today (or the current week)
  /// is still in progress.
  final int current;
  final int longest;
  final StreakUnit unit;

  @override
  bool operator ==(Object other) =>
      other is Streak &&
      other.current == current &&
      other.longest == longest &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(current, longest, unit);

  @override
  String toString() => 'Streak($current, longest $longest ${unit.name})';
}

/// Streak of a habit as of [today]. Completions after [today] are ignored.
///
/// * Daily habits count consecutive days. An unchecked today does not break the streak
///   yet; it is counted up to yesterday.
/// * "X times a week" habits count consecutive weeks (Monday–Sunday) with at least X
///   completions; the current week only adds to the streak once it is fulfilled.
Streak streakOf(Habit habit, Day today) {
  final done = habit.completions.where((day) => !day.isAfter(today)).toSet();
  if (habit.frequency.isDaily) {
    return Streak(
      current: _currentDailyStreak(done, today),
      longest: _longestDailyStreak(done),
      unit: StreakUnit.days,
    );
  }
  final weeks = <Day, int>{};
  for (final day in done) {
    weeks.update(day.startOfWeek, (count) => count + 1, ifAbsent: () => 1);
  }
  final target = habit.frequency.timesPerWeek;
  bool fulfilled(Day monday) => (weeks[monday] ?? 0) >= target;
  return Streak(
    current: _currentWeeklyStreak(fulfilled, today.startOfWeek),
    longest: _longestWeeklyStreak(weeks.keys, fulfilled),
    unit: StreakUnit.weeks,
  );
}

int _currentDailyStreak(Set<Day> done, Day today) {
  var day = done.contains(today) ? today : today.addDays(-1);
  var streak = 0;
  while (done.contains(day)) {
    streak++;
    day = day.addDays(-1);
  }
  return streak;
}

int _longestDailyStreak(Set<Day> done) {
  final sorted = done.toList()..sort();
  var longest = 0;
  var run = 0;
  Day? previous;
  for (final day in sorted) {
    run = previous != null && day.differenceInDays(previous) == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
    previous = day;
  }
  return longest;
}

int _currentWeeklyStreak(bool Function(Day) fulfilled, Day thisWeek) {
  var week = fulfilled(thisWeek) ? thisWeek : thisWeek.addDays(-7);
  var streak = 0;
  while (fulfilled(week)) {
    streak++;
    week = week.addDays(-7);
  }
  return streak;
}

int _longestWeeklyStreak(Iterable<Day> weeks, bool Function(Day) fulfilled) {
  final sorted = weeks.where(fulfilled).toList()..sort();
  var longest = 0;
  var run = 0;
  Day? previous;
  for (final week in sorted) {
    run = previous != null && week.differenceInDays(previous) == 7
        ? run + 1
        : 1;
    if (run > longest) longest = run;
    previous = week;
  }
  return longest;
}
