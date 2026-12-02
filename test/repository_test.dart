import 'package:flutter_habits/src/data/habit_repository.dart';
import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferencesHabitRepository> repository([
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferencesHabitRepository(
      await SharedPreferences.getInstance(),
    );
  }

  test('first start has no saved habits', () async {
    expect((await repository()).loadHabits(), isNull);
  });

  test('saves and loads habits', () async {
    final repo = await repository();
    final habits = [
      Habit(
        id: '1',
        name: 'Běh',
        frequency: const Frequency.weekly(2),
        createdOn: Day(2024, 1, 1),
        completions: [Day(2024, 1, 2)],
      ),
    ];
    await repo.saveHabits(habits);
    final loaded = repo.loadHabits()!;
    expect(loaded.single.name, 'Běh');
    expect(loaded.single.completions, {Day(2024, 1, 2)});

    await repo.saveHabits([]);
    expect(repo.loadHabits(), isEmpty);
  });

  test('corrupted data does not crash the app', () async {
    final repo = await repository({
      SharedPreferencesHabitRepository.habitsKey: '{nope',
    });
    expect(repo.loadHabits(), isEmpty);
  });

  test('remembers the theme mode', () async {
    final repo = await repository();
    expect(repo.loadThemeMode(), ThemeMode.system);
    await repo.saveThemeMode(ThemeMode.dark);
    expect(repo.loadThemeMode(), ThemeMode.dark);
  });
}
