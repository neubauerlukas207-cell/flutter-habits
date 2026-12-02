import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/czech.dart';
import '../domain/stats.dart';
import '../domain/streaks.dart';
import '../state/providers.dart';
import 'heatmap.dart';
import 'stat_tile.dart';

class StatsView extends ConsumerWidget {
  const StatsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider);
    final today = ref.watch(todayProvider);
    final theme = Theme.of(context);

    if (habits.isEmpty) {
      return const Center(
        child: Text('Statistiky se ukážou po přidání návyku.'),
      );
    }

    final stats = {for (final habit in habits) habit.id: statsOf(habit, today)};
    final total = stats.values.fold(0, (sum, s) => sum + s.totalCompletions);
    final best = habits.reduce(
      (a, b) =>
          _streakDays(stats[a.id]!.streak) >= _streakDays(stats[b.id]!.streak)
          ? a
          : b,
    );
    final last7 = [
      for (var i = 0; i < 7; i++) dayScore(habits, today.addDays(-i)),
    ];
    final weekAverage = last7.reduce((a, b) => a + b) / last7.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            StatTile(
              key: const ValueKey('overview-total'),
              label: 'Splnění celkem',
              value: '$total×',
              icon: Icons.check_circle_outline,
            ),
            StatTile(
              key: const ValueKey('overview-week'),
              label: 'Posledních 7 dní',
              value: formatPercent(weekAverage),
              icon: Icons.date_range_outlined,
            ),
            StatTile(
              key: const ValueKey('overview-best'),
              label: 'Nejlepší série: ${best.name}',
              value: streakLabel(stats[best.id]!.streak),
              icon: Icons.local_fire_department_outlined,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Všechny návyky', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Barva dne ukazuje, jaký podíl návyků byl splněn.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        CalendarHeatmap(
          today: today,
          weeks: 26,
          color: theme.colorScheme.primary,
          valueOf: (day) => dayScore(habits, day),
        ),
        const SizedBox(height: 24),
        Text('Úspěšnost za 30 dní', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        for (final habit in habits)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(habit.name)),
                    Text(
                      formatPercent(stats[habit.id]!.successRate),
                      key: ValueKey('rate-${habit.id}'),
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: stats[habit.id]!.successRate,
                  minHeight: 8,
                  color: Color(habit.colorValue),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Weekly streaks are compared in days so daily and weekly habits are comparable.
  static int _streakDays(Streak streak) =>
      streak.unit == StreakUnit.days ? streak.current : streak.current * 7;
}
