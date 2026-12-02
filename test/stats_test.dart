import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_habits/src/domain/stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = Day(2024, 3, 6); // Wednesday

  Habit habit({
    Frequency frequency = const Frequency.daily(),
    Day? createdOn,
    List<Day> done = const [],
  }) => Habit(
    id: 'h',
    name: 'Návyk',
    frequency: frequency,
    createdOn: createdOn ?? Day(2023, 1, 1),
    completions: done,
  );

  group('success rate', () {
    test('daily habit over the last 30 days', () {
      // every other day in the window, plus old completions outside of it
      final done = [
        for (var i = 0; i < 30; i += 2) today.addDays(-i),
        Day(2023, 6, 1),
        Day(2023, 6, 2),
      ];
      expect(successRate(habit(done: done), today), closeTo(15 / 30, 1e-9));
    });

    test('the window starts when the habit was created', () {
      final created = today.addDays(-9); // 10 days including today
      final done = [for (var i = 0; i < 5; i++) today.addDays(-i)];
      expect(
        successRate(habit(createdOn: created, done: done), today),
        closeTo(0.5, 1e-9),
      );
      expect(successRate(habit(createdOn: today), today), 0);
    });

    test('window crossing the leap day has the right length', () {
      // 1. 2. – 1. 3. 2024 is 30 days because of 29 February
      final day = Day(2024, 3, 1);
      final done = [
        for (var d = Day(2024, 2, 1); !d.isAfter(day); d = d.addDays(1)) d,
      ];
      expect(done.length, 30);
      expect(successRate(habit(done: done), day), 1.0);
      expect(
        successRate(habit(done: done.sublist(1)), day),
        closeTo(29 / 30, 1e-9),
      );
    });

    test('weekly habit is measured against times per week', () {
      final threeTimes = habit(
        frequency: const Frequency.weekly(3),
        done: [
          for (var week = 0; week < 4; week++) ...[
            today.addDays(-7 * week),
            today.addDays(-7 * week - 2),
          ],
        ],
      );
      // 8 completions in 28 days, 12 expected
      expect(successRate(threeTimes, today, window: 28), closeTo(8 / 12, 1e-9));
    });

    test('is capped at 100 %', () {
      final everyDay = [for (var i = 0; i < 28; i++) today.addDays(-i)];
      final twice = habit(frequency: const Frequency.weekly(2), done: everyDay);
      expect(successRate(twice, today, window: 28), 1.0);
    });
  });

  test('done in the current week counts Monday up to today only', () {
    final done = [
      Day(2024, 3, 3), // Sunday of the previous week
      Day(2024, 3, 4),
      Day(2024, 3, 6),
      Day(2024, 3, 7), // tomorrow
    ];
    expect(doneInWeek(habit(done: done), today), 2);
  });

  test('stats summary', () {
    final done = [
      Day(2024, 3, 4),
      Day(2024, 3, 5),
      Day(2024, 3, 6),
      Day(2024, 2, 26),
    ];
    final stats = statsOf(habit(done: done), today);
    expect(stats.totalCompletions, 4);
    expect(stats.streak.current, 3);
    expect(stats.doneThisWeek, 3);
    expect(stats.byWeekday, [2, 1, 1, 0, 0, 0, 0]); // two Mondays
  });

  test('day score counts only habits that already existed', () {
    final day = Day(2024, 3, 1);
    final habits = [
      habit(done: [day]),
      habit(),
      habit(createdOn: Day(2024, 3, 2)), // created later, ignored
    ];
    expect(dayScore(habits, day), 0.5);
    expect(dayScore([], day), 0);
  });
}
