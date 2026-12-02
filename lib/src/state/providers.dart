import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_data.dart';
import '../data/habit_repository.dart';
import '../domain/day.dart';
import '../domain/habit.dart';

/// Overridden in `main()` (shared_preferences) and in tests (in memory).
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => throw UnimplementedError('habitRepositoryProvider must be overridden'),
);

/// Source of the current time; tests replace it with a fixed date.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's calendar day in the device's time zone.
final todayProvider = Provider<Day>((ref) => Day.fromDateTime(ref.watch(clockProvider)()));

final habitsProvider = NotifierProvider<HabitsController, List<Habit>>(HabitsController.new);

class HabitsController extends Notifier<List<Habit>> {
  HabitRepository get _repository => ref.read(habitRepositoryProvider);

  @override
  List<Habit> build() {
    final saved = _repository.loadHabits();
    if (saved != null) return saved;
    // First start: show sample data so the demo is not empty.
    final demo = demoHabits(ref.read(todayProvider));
    unawaited(_repository.saveHabits(demo));
    return demo;
  }

  Habit? byId(String id) {
    for (final habit in state) {
      if (habit.id == id) return habit;
    }
    return null;
  }

  Future<void> add({
    required String name,
    required Frequency frequency,
    required int colorValue,
  }) {
    final habit = Habit(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      frequency: frequency,
      createdOn: ref.read(todayProvider),
      colorValue: colorValue,
    );
    return _update([...state, habit]);
  }

  Future<void> edit(
    String id, {
    required String name,
    required Frequency frequency,
    required int colorValue,
  }) => _update([
    for (final habit in state)
      if (habit.id == id)
        habit.copyWith(name: name.trim(), frequency: frequency, colorValue: colorValue)
      else
        habit,
  ]);

  Future<void> toggle(String id, Day day) {
    if (day.isAfter(ref.read(todayProvider))) {
      // The future cannot be checked off.
      return Future.value();
    }
    return _update([
      for (final habit in state) habit.id == id ? habit.toggle(day) : habit,
    ]);
  }

  Future<void> remove(String id) =>
      _update([for (final habit in state) if (habit.id != id) habit]);

  /// Puts a removed habit back (undo).
  Future<void> restore(Habit habit, int index) {
    final habits = [...state]..insert(index.clamp(0, state.length), habit);
    return _update(habits);
  }

  Future<void> _update(List<Habit> habits) {
    state = habits;
    return _repository.saveHabits(habits);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(habitRepositoryProvider).loadThemeMode();

  Future<void> set(ThemeMode mode) {
    state = mode;
    return ref.read(habitRepositoryProvider).saveThemeMode(mode);
  }
}
