import 'package:flutter_habits/src/domain/czech.dart';
import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_habits/src/domain/streaks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final habit = Habit(
    id: 'a1',
    name: 'Čtení',
    frequency: const Frequency.weekly(4),
    createdOn: Day(2024, 2, 1),
    colorValue: 0xFF5E35B1,
    completions: [Day(2024, 2, 29), Day(2024, 2, 3)],
  );

  group('Habit', () {
    test('survives a JSON round trip', () {
      final copy = Habit.fromJson(habit.toJson());
      expect(copy.id, habit.id);
      expect(copy.name, 'Čtení');
      expect(copy.frequency, const Frequency.weekly(4));
      expect(copy.createdOn, Day(2024, 2, 1));
      expect(copy.colorValue, 0xFF5E35B1);
      expect(copy.completions, {Day(2024, 2, 3), Day(2024, 2, 29)});
    });

    test('stores completions sorted as ISO dates', () {
      expect(habit.toJson()['completions'], ['2024-02-03', '2024-02-29']);
      expect(habit.toJson()['frequency'], 4);
      expect(
        Habit.fromJson({...habit.toJson(), 'frequency': 'daily'})
            .frequency
            .isDaily,
        isTrue,
      );
    });

    test('rejects broken data', () {
      expect(
        () => Habit.fromJson({...habit.toJson(), 'frequency': 9}),
        throwsFormatException,
      );
      expect(
        () => Habit.fromJson({
          ...habit.toJson(),
          'completions': ['2023-02-29'],
        }),
        throwsFormatException,
      );
    });

    test('toggle marks and unmarks a day without mutating the original', () {
      final marked = habit.toggle(Day(2024, 3, 1));
      expect(marked.isDoneOn(Day(2024, 3, 1)), isTrue);
      expect(habit.isDoneOn(Day(2024, 3, 1)), isFalse);
      expect(marked.toggle(Day(2024, 3, 1)).isDoneOn(Day(2024, 3, 1)), isFalse);
      expect(
        () => habit.completions.add(Day(2024, 1, 1)),
        throwsUnsupportedError,
      );
    });

    test('a completion before the start moves the start back', () {
      final earlier = habit.toggle(Day(2024, 1, 15));
      expect(earlier.createdOn, Day(2024, 1, 15));
      expect(habit.toggle(Day(2024, 2, 10)).createdOn, Day(2024, 2, 1));
    });
  });

  group('Frequency', () {
    test('labels', () {
      expect(const Frequency.daily().label, 'Denně');
      expect(const Frequency.weekly(3).label, '3× týdně');
      expect(const Frequency.weekly(7).isDaily, isTrue);
    });
  });

  group('Czech texts', () {
    test('plural forms', () {
      expect(plural(1, 'den', 'dny', 'dní'), '1 den');
      expect(plural(2, 'den', 'dny', 'dní'), '2 dny');
      expect(plural(4, 'den', 'dny', 'dní'), '4 dny');
      expect(plural(5, 'den', 'dny', 'dní'), '5 dní');
      expect(plural(0, 'den', 'dny', 'dní'), '0 dní');
      expect(plural(22, 'den', 'dny', 'dní'), '22 dní');
    });

    test('streak labels', () {
      expect(
        streakLabel(
          const Streak(current: 1, longest: 9, unit: StreakUnit.days),
        ),
        '1 den',
      );
      expect(
        streakLabel(
          const Streak(current: 1, longest: 9, unit: StreakUnit.days),
          longest: true,
        ),
        '9 dní',
      );
      expect(
        streakLabel(
          const Streak(current: 3, longest: 3, unit: StreakUnit.weeks),
        ),
        '3 týdny',
      );
      expect(
        streakLabel(
          const Streak(current: 5, longest: 5, unit: StreakUnit.weeks),
        ),
        '5 týdnů',
      );
    });

    test('dates and percentages', () {
      expect(formatDay(Day(2026, 12, 2)), '2. prosince 2026');
      expect(formatDay(Day(2024, 2, 29)), '29. února 2024');
      expect(formatPercent(0.666), '67 %');
    });
  });
}
