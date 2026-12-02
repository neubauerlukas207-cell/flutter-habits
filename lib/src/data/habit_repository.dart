import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/habit.dart';

/// Stores habits and settings. The web build keeps them in the browser's localStorage
/// through shared_preferences.
abstract interface class HabitRepository {
  /// Saved habits, or `null` when the app runs for the first time.
  List<Habit>? loadHabits();
  Future<void> saveHabits(List<Habit> habits);

  ThemeMode loadThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}

class SharedPreferencesHabitRepository implements HabitRepository {
  SharedPreferencesHabitRepository(this._preferences);

  static const habitsKey = 'habits.v1';
  static const themeKey = 'themeMode';

  final SharedPreferences _preferences;

  @override
  List<Habit>? loadHabits() {
    final raw = _preferences.getString(habitsKey);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<Object?>;
      return [
        for (final item in list) Habit.fromJson(item! as Map<String, Object?>),
      ];
    } on Object catch (error) {
      // Corrupted data must not lock the user out of the app.
      debugPrint('Nelze načíst návyky: $error');
      return [];
    }
  }

  @override
  Future<void> saveHabits(List<Habit> habits) => _preferences.setString(
    habitsKey,
    jsonEncode([for (final habit in habits) habit.toJson()]),
  );

  @override
  ThemeMode loadThemeMode() => ThemeMode.values.firstWhere(
    (mode) => mode.name == _preferences.getString(themeKey),
    orElse: () => ThemeMode.system,
  );

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _preferences.setString(themeKey, mode.name);
}

/// Repository kept in memory, used by tests.
class InMemoryHabitRepository implements HabitRepository {
  InMemoryHabitRepository({
    List<Habit>? habits,
    this.themeMode = ThemeMode.light,
  }) : habits = habits == null ? null : List.of(habits);

  List<Habit>? habits;
  ThemeMode themeMode;
  int saves = 0;

  @override
  List<Habit>? loadHabits() => habits == null ? null : List.of(habits!);

  @override
  Future<void> saveHabits(List<Habit> habits) async {
    this.habits = List.of(habits);
    saves++;
  }

  @override
  ThemeMode loadThemeMode() => themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async => themeMode = mode;
}
