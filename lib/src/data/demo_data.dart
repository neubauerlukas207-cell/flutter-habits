import 'dart:math';

import '../domain/day.dart';
import '../domain/habit.dart';

/// Sample habits with a few months of history, shown on the first start so the demo is
/// not empty. The history is pseudo-random but the same for every visitor on a given day.
List<Habit> demoHabits(Day today) {
  final random = Random(today.year * 1000 + today.month * 50 + today.day);
  final start = today.addDays(-150);

  List<Day> daily(double probability) => [
    for (var day = start; !day.isAfter(today); day = day.addDays(1))
      if (random.nextDouble() < probability) day,
  ];

  List<Day> weekly(int times) {
    final days = <Day>[];
    for (
      var monday = start.startOfWeek;
      !monday.isAfter(today);
      monday = monday.addDays(7)
    ) {
      final week = [for (var i = 0; i < 7; i++) monday.addDays(i)]
        ..shuffle(random);
      // most weeks are fulfilled, some fall one short
      final count = random.nextDouble() < 0.8 ? times : times - 1;
      days.addAll(
        week
            .take(count)
            .where((day) => !day.isBefore(start) && day.isBefore(today)),
      );
    }
    return days;
  }

  return [
    Habit(
      id: 'demo-walk',
      name: 'Ranní procházka',
      frequency: const Frequency.daily(),
      createdOn: start,
      colorValue: 0xFF00897B,
      completions: [
        ...daily(0.85),
        today.addDays(-1),
        today.addDays(-2),
        today.addDays(-3),
      ],
    ),
    Habit(
      id: 'demo-read',
      name: 'Čtení 20 minut',
      frequency: const Frequency.daily(),
      createdOn: start,
      colorValue: 0xFF5E35B1,
      completions: daily(0.6),
    ),
    Habit(
      id: 'demo-gym',
      name: 'Posilovna',
      frequency: const Frequency.weekly(3),
      createdOn: start,
      colorValue: 0xFFE53935,
      completions: weekly(3),
    ),
    Habit(
      id: 'demo-language',
      name: 'Angličtina',
      frequency: const Frequency.weekly(5),
      createdOn: today.addDays(-40),
      colorValue: 0xFFF9A825,
      completions: weekly(5).where((day) => !day.isBefore(today.addDays(-40))),
    ),
  ];
}
