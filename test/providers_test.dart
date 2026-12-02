import 'package:flutter_habits/src/data/habit_repository.dart';
import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_habits/src/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  ProviderContainer container(InMemoryHabitRepository repository) {
    final container = ProviderContainer(
      overrides: [
        habitRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => DateTime(2024, 3, 6, 21, 30)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('first start fills in and saves demo habits', () {
    final repository = InMemoryHabitRepository();
    final habits = container(repository).read(habitsProvider);
    expect(habits, isNotEmpty);
    expect(repository.habits, hasLength(habits.length));
    // demo history never reaches into the future
    for (final habit in habits) {
      expect(
        habit.completions.every((day) => !day.isAfter(Day(2024, 3, 6))),
        isTrue,
      );
    }
  });

  test('saved empty list stays empty', () {
    final c = container(InMemoryHabitRepository(habits: []));
    expect(c.read(habitsProvider), isEmpty);
  });

  test('add, toggle, edit, remove and restore are saved', () async {
    final repository = InMemoryHabitRepository(habits: []);
    final c = container(repository);
    final controller = c.read(habitsProvider.notifier);

    await controller.add(
      name: '  Jóga ',
      frequency: const Frequency.weekly(2),
      colorValue: 1,
    );
    final habit = c.read(habitsProvider).single;
    expect(habit.name, 'Jóga');
    expect(habit.createdOn, Day(2024, 3, 6));

    await controller.toggle(habit.id, Day(2024, 3, 6));
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 6)), isTrue);

    // the future cannot be checked off
    await controller.toggle(habit.id, Day(2024, 3, 7));
    expect(c.read(habitsProvider).single.isDoneOn(Day(2024, 3, 7)), isFalse);

    await controller.edit(
      habit.id,
      name: 'Jóga ráno',
      frequency: const Frequency.daily(),
      colorValue: 2,
    );
    final edited = c.read(habitsProvider).single;
    expect(edited.name, 'Jóga ráno');
    expect(edited.frequency.isDaily, isTrue);
    expect(edited.isDoneOn(Day(2024, 3, 6)), isTrue); // history kept

    await controller.remove(habit.id);
    expect(repository.habits, isEmpty);
    await controller.restore(edited, 0);
    expect(repository.habits!.single.name, 'Jóga ráno');
  });

  test('theme mode is loaded and saved', () async {
    final repository = InMemoryHabitRepository(habits: []);
    final c = container(repository);
    await c.read(themeModeProvider.notifier).set(ThemeMode.dark);
    expect(repository.themeMode, ThemeMode.dark);
  });
}
