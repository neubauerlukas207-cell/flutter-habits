import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/czech.dart';
import '../domain/day.dart';
import '../domain/habit.dart';
import '../domain/stats.dart';
import '../domain/streaks.dart';
import '../state/providers.dart';
import 'habit_detail_page.dart';

class TodayView extends ConsumerWidget {
  const TodayView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider);
    final today = ref.watch(todayProvider);
    final theme = Theme.of(context);

    if (habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.eco_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Zatím žádné návyky', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Přidejte první tlačítkem „Nový návyk“.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final doneToday = habits.where((habit) => habit.isDoneOn(today)).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Text(formatDay(today), style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Dnes splněno $doneToday z ${habits.length}',
          key: const ValueKey('today-summary'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: doneToday / habits.length,
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 12),
        for (final habit in habits) HabitCard(habit: habit, today: today),
      ],
    );
  }
}

class HabitCard extends ConsumerWidget {
  const HabitCard({super.key, required this.habit, required this.today});

  final Habit habit;
  final Day today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = Color(habit.colorValue);
    final streak = streakOf(habit, today);
    final done = habit.isDoneOn(today);
    final controller = ref.read(habitsProvider.notifier);

    final progress = habit.frequency.isDaily
        ? 'Denně'
        : '${doneInWeek(habit, today)}/${habit.frequency.timesPerWeek} tento týden';

    return Card(
      key: ValueKey('habit-${habit.id}'),
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HabitDetailPage(habitId: habit.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    child: Text(
                      habit.name.isEmpty
                          ? '?'
                          : habit.name.characters.first.toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(habit.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          '$progress · série ${streakLabel(streak)}',
                          key: ValueKey('streak-${habit.id}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    key: ValueKey('toggle-${habit.id}'),
                    tooltip: done ? 'Zrušit dnešní splnění' : 'Splněno dnes',
                    isSelected: done,
                    iconSize: 28,
                    icon: const Icon(Icons.check_circle_outline),
                    selectedIcon: Icon(Icons.check_circle, color: color),
                    onPressed: () => controller.toggle(habit.id, today),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _LastDays(habit: habit, today: today, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last seven days as small toggles, so a forgotten day can be filled in.
class _LastDays extends ConsumerWidget {
  const _LastDays({
    required this.habit,
    required this.today,
    required this.color,
  });

  final Habit habit;
  final Day today;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var offset = 6; offset >= 0; offset--)
          Expanded(
            child: _dayToggle(context, ref, today.addDays(-offset), theme),
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _dayToggle(
    BuildContext context,
    WidgetRef ref,
    Day day,
    ThemeData theme,
  ) {
    final done = habit.isDoneOn(day);
    return InkWell(
      key: ValueKey('day-${habit.id}-$day'),
      borderRadius: BorderRadius.circular(8),
      onTap: () => ref.read(habitsProvider.notifier).toggle(habit.id, day),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(
              weekdaysShort[day.weekday - 1],
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: day == today ? FontWeight.bold : null,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? color : theme.colorScheme.surfaceContainerHighest,
              ),
              child: done
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
