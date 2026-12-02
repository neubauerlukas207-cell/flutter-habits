import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/czech.dart';
import '../domain/habit.dart';
import '../domain/stats.dart';
import '../state/providers.dart';
import 'habit_editor.dart';
import 'heatmap.dart';
import 'stat_tile.dart';

class HabitDetailPage extends ConsumerWidget {
  const HabitDetailPage({super.key, required this.habitId});

  final String habitId;

  Future<void> _edit(BuildContext context, WidgetRef ref, Habit habit) async {
    final draft = await showHabitEditor(context, initial: habit);
    if (draft == null) return;
    await ref
        .read(habitsProvider.notifier)
        .edit(
          habit.id,
          name: draft.name,
          frequency: draft.frequency,
          colorValue: draft.colorValue,
        );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Smazat návyk?'),
        content: Text('„${habit.name}“ i celá jeho historie budou odstraněny.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Zrušit'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Smazat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final controller = ref.read(habitsProvider.notifier);
    final index = ref.read(habitsProvider).indexWhere((h) => h.id == habit.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await controller.remove(habit.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Návyk „${habit.name}“ byl smazán'),
        action: SnackBarAction(
          label: 'Vrátit',
          onPressed: () => controller.restore(habit, index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider);
    final today = ref.watch(todayProvider);
    final habit = habits.where((h) => h.id == habitId).firstOrNull;
    if (habit == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Návyk neexistuje')),
      );
    }

    final stats = statsOf(habit, today);
    final color = Color(habit.colorValue);
    final theme = Theme.of(context);
    final maxWeekday = stats.byWeekday.fold(0, (a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: Text(habit.name),
        actions: [
          IconButton(
            tooltip: 'Upravit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, ref, habit),
          ),
          IconButton(
            tooltip: 'Smazat',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref, habit),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${habit.frequency.label} · od ${formatDay(habit.createdOn)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  StatTile(
                    key: const ValueKey('stat-current'),
                    label: 'Aktuální série',
                    value: streakLabel(stats.streak),
                    icon: Icons.local_fire_department_outlined,
                  ),
                  StatTile(
                    key: const ValueKey('stat-longest'),
                    label: 'Nejdelší série',
                    value: streakLabel(stats.streak, longest: true),
                    icon: Icons.emoji_events_outlined,
                  ),
                  StatTile(
                    key: const ValueKey('stat-rate'),
                    label: 'Úspěšnost za 30 dní',
                    value: formatPercent(stats.successRate),
                    icon: Icons.percent,
                  ),
                  StatTile(
                    key: const ValueKey('stat-total'),
                    label: 'Splněno celkem',
                    value: '${stats.totalCompletions}×',
                    icon: Icons.check_circle_outline,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Kalendář', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Klepnutím na den změníte, zda byl splněn.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              CalendarHeatmap(
                today: today,
                weeks: 26,
                color: color,
                valueOf: (day) => habit.isDoneOn(day) ? 1 : 0,
                onTap: (day) =>
                    ref.read(habitsProvider.notifier).toggle(habit.id, day),
              ),
              const SizedBox(height: 24),
              Text('Podle dnů v týdnu', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(width: 32, child: Text(weekdaysShort[i])),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: maxWeekday == 0
                              ? 0
                              : stats.byWeekday[i] / maxWeekday,
                          minHeight: 10,
                          color: color,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${stats.byWeekday[i]}',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
