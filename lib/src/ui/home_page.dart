import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import 'habit_editor.dart';
import 'stat_tile.dart';
import 'stats_view.dart';
import 'today_view.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;

  Future<void> _addHabit() async {
    final draft = await showHabitEditor(context);
    if (draft == null) return;
    await ref
        .read(habitsProvider.notifier)
        .add(
          name: draft.name,
          frequency: draft.frequency,
          colorValue: draft.colorValue,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Návyky' : 'Statistiky'),
        actions: const [ThemeModeButton(), SizedBox(width: 8)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: _tab == 0 ? const TodayView() : const StatsView(),
        ),
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _addHabit,
              icon: const Icon(Icons.add),
              label: const Text('Nový návyk'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Dnes',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Statistiky',
          ),
        ],
      ),
    );
  }
}

class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  static const _labels = {
    ThemeMode.system: 'Podle systému',
    ThemeMode.light: 'Světlý motiv',
    ThemeMode.dark: 'Tmavý motiv',
  };

  static const _icons = {
    ThemeMode.system: Icons.brightness_auto_outlined,
    ThemeMode.light: Icons.light_mode_outlined,
    ThemeMode.dark: Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Motiv',
      icon: Icon(_icons[mode]),
      initialValue: mode,
      onSelected: (mode) => ref.read(themeModeProvider.notifier).set(mode),
      itemBuilder: (context) => [
        for (final mode in ThemeMode.values)
          PopupMenuItem(
            value: mode,
            child: ListTile(
              leading: Icon(_icons[mode]),
              title: Text(_labels[mode]!),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}
