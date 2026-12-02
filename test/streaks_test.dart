import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_habits/src/domain/streaks.dart';
import 'package:flutter_test/flutter_test.dart';

Habit daily(List<Day> done) => Habit(
  id: 'd',
  name: 'Denní',
  frequency: const Frequency.daily(),
  createdOn: Day(2023, 1, 1),
  completions: done,
);

Habit weekly(int times, List<Day> done) => Habit(
  id: 'w',
  name: 'Týdenní',
  frequency: Frequency.weekly(times),
  createdOn: Day(2023, 1, 1),
  completions: done,
);

/// [count] consecutive days ending with [last].
List<Day> run(Day last, int count) => [
  for (var i = 0; i < count; i++) last.addDays(-i),
];

void main() {
  group('daily streak', () {
    final today = Day(2024, 3, 2); // Saturday

    test('no completions', () {
      expect(
        streakOf(daily([]), today),
        const Streak(current: 0, longest: 0, unit: StreakUnit.days),
      );
    });

    test('counts consecutive days up to today', () {
      final streak = streakOf(daily(run(today, 3)), today);
      expect(streak.current, 3);
      expect(streak.longest, 3);
    });

    test('an unchecked today does not break the streak yet', () {
      final streak = streakOf(daily(run(today.addDays(-1), 4)), today);
      expect(streak.current, 4);
    });

    test('a missed yesterday breaks it', () {
      final streak = streakOf(daily(run(today.addDays(-2), 5)), today);
      expect(streak.current, 0);
      expect(streak.longest, 5);
    });

    test('runs over the end of February in a leap year', () {
      // 27. 2. – 2. 3. 2024 including the leap day
      final done = [
        Day(2024, 2, 27),
        Day(2024, 2, 28),
        Day(2024, 2, 29),
        Day(2024, 3, 1),
        Day(2024, 3, 2),
      ];
      expect(streakOf(daily(done), today).current, 5);
      // without the leap day the streak is broken
      expect(streakOf(daily(done..remove(Day(2024, 2, 29))), today).current, 2);
    });

    test('runs from 28 February straight to 1 March in a common year', () {
      final done = [Day(2023, 2, 27), Day(2023, 2, 28), Day(2023, 3, 1)];
      expect(streakOf(daily(done), Day(2023, 3, 1)).current, 3);
    });

    test('runs over a month end and a year end', () {
      expect(
        streakOf(daily(run(Day(2024, 5, 2), 4)), Day(2024, 5, 2)).current,
        4,
      );
      final newYear = [Day(2024, 12, 30), Day(2024, 12, 31), Day(2025, 1, 1)];
      expect(streakOf(daily(newYear), Day(2025, 1, 1)).current, 3);
    });

    test('is not affected by daylight saving time changes', () {
      // Days recorded from local times late and early around the DST switches.
      final spring = [
        Day.fromDateTime(DateTime(2024, 3, 30, 23, 30)),
        Day.fromDateTime(DateTime(2024, 3, 31, 0, 30)),
        Day.fromDateTime(DateTime(2024, 4, 1, 7)),
      ];
      expect(streakOf(daily(spring), Day(2024, 4, 1)).current, 3);
      final autumn = run(Day(2024, 10, 28), 3);
      expect(streakOf(daily(autumn), Day(2024, 10, 28)).current, 3);
    });

    test('longest streak is the longest of several runs', () {
      final done = [
        ...run(Day(2024, 1, 10), 2),
        ...run(Day(2024, 1, 20), 6),
        ...run(Day(2024, 2, 27), 3),
        today,
      ];
      final streak = streakOf(daily(done), today);
      expect(streak.longest, 6);
      expect(streak.current, 1);
    });

    test('completions in the future are ignored', () {
      final done = [...run(today, 2), today.addDays(1), today.addDays(2)];
      final streak = streakOf(daily(done), today);
      expect(streak.current, 2);
      expect(streak.longest, 2);
    });
  });

  group('weekly streak (3× a week)', () {
    final today = Day(2024, 3, 6); // Wednesday, week starts on 4 March

    test('a fulfilled previous week counts while this week is in progress', () {
      // week 26. 2. – 3. 3. 2024 includes the leap day
      final done = [
        Day(2024, 2, 26),
        Day(2024, 2, 29),
        Day(2024, 3, 3),
        Day(2024, 3, 4),
      ];
      final streak = streakOf(weekly(3, done), today);
      expect(streak.unit, StreakUnit.weeks);
      expect(streak.current, 1);
    });

    test(
      'consecutive fulfilled weeks add up and this week joins once fulfilled',
      () {
        final done = [
          Day(2024, 2, 19),
          Day(2024, 2, 21),
          Day(2024, 2, 25), // week of 19. 2.
          Day(2024, 2, 26), Day(2024, 2, 27), Day(2024, 3, 1), // week of 26. 2.
          Day(2024, 3, 4), Day(2024, 3, 5), // this week: 2 of 3
        ];
        expect(streakOf(weekly(3, done), today).current, 2);
        expect(streakOf(weekly(3, [...done, today]), today).current, 3);
      },
    );

    test('a week below the target breaks the streak', () {
      final done = [
        Day(2024, 2, 19), Day(2024, 2, 20), Day(2024, 2, 21), // fulfilled
        Day(2024, 2, 26), Day(2024, 2, 27), // only 2
      ];
      final streak = streakOf(weekly(3, done), today);
      expect(streak.current, 0);
      expect(streak.longest, 1);
    });

    test('more completions than needed still count as one week', () {
      final done = run(Day(2024, 3, 3), 7);
      final streak = streakOf(weekly(3, done), today);
      expect(streak.current, 1);
      expect(streak.longest, 1);
    });

    test('a week spanning the new year is one week', () {
      // Monday 30. 12. 2024 – Sunday 5. 1. 2025
      final done = [Day(2024, 12, 30), Day(2024, 12, 31), Day(2025, 1, 2)];
      expect(streakOf(weekly(3, done), Day(2025, 1, 8)).current, 1);
      expect(streakOf(weekly(3, done), Day(2025, 1, 15)).current, 0);
    });

    test('longest run of weeks', () {
      List<Day> week(Day monday) => [
        monday,
        monday.addDays(2),
        monday.addDays(4),
      ];
      final done = [
        ...week(Day(2024, 1, 1)),
        ...week(Day(2024, 1, 8)),
        ...week(Day(2024, 1, 15)),
        // 22. 1. missed
        ...week(Day(2024, 1, 29)),
      ];
      final streak = streakOf(weekly(3, done), Day(2024, 2, 7));
      expect(streak.longest, 3);
      expect(streak.current, 1);
    });

    test('1× a week', () {
      final done = [Day(2024, 2, 18), Day(2024, 2, 25), Day(2024, 3, 3)];
      expect(streakOf(weekly(1, done), today).current, 3);
    });
  });
}
