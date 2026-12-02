import 'package:flutter_habits/src/app.dart';
import 'package:flutter_habits/src/data/habit_repository.dart';
import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_habits/src/domain/habit.dart';
import 'package:flutter_habits/src/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Wednesday 6 March 2024, 10:00 local time.
DateTime fixedNow() => DateTime(2024, 3, 6, 10);

Habit walk() => Habit(
  id: 'walk',
  name: 'Procházka',
  frequency: const Frequency.daily(),
  createdOn: Day(2024, 2, 1),
  completions: [Day(2024, 3, 4), Day(2024, 3, 5)],
);

Future<InMemoryHabitRepository> pumpApp(
  WidgetTester tester, {
  List<Habit>? habits,
}) async {
  final repository = InMemoryHabitRepository(habits: habits ?? [walk()]);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        habitRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(fixedNow),
      ],
      child: const HabitsApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('empty state invites to add a habit', (tester) async {
    await pumpApp(tester, habits: []);
    expect(find.text('Zatím žádné návyky'), findsOneWidget);
    expect(find.text('Nový návyk'), findsOneWidget);
  });

  testWidgets('shows the date, today\'s progress and the streak', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('6. března 2024'), findsOneWidget);
    expect(find.text('Dnes splněno 0 z 1'), findsOneWidget);
    // not done today yet, but the streak from Monday and Tuesday is still alive
    expect(find.text('Denně · série 2 dny'), findsOneWidget);
  });

  testWidgets('checking today extends the streak and is saved', (tester) async {
    final repository = await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('toggle-walk')));
    await tester.pumpAndSettle();
    expect(find.text('Denně · série 3 dny'), findsOneWidget);
    expect(find.text('Dnes splněno 1 z 1'), findsOneWidget);
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 6)), isTrue);

    await tester.tap(find.byKey(const ValueKey('toggle-walk')));
    await tester.pumpAndSettle();
    expect(find.text('Denně · série 2 dny'), findsOneWidget);
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 6)), isFalse);
  });

  testWidgets('a forgotten day can be filled in from the last days row', (
    tester,
  ) async {
    final repository = await pumpApp(tester);
    // unchecking Tuesday breaks the streak
    await tester.tap(find.byKey(const ValueKey('day-walk-2024-03-05')));
    await tester.pumpAndSettle();
    expect(find.text('Denně · série 0 dní'), findsOneWidget);
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 5)), isFalse);
  });

  testWidgets('adds a habit done several times a week', (tester) async {
    final repository = await pumpApp(tester);

    await tester.tap(find.text('Nový návyk'));
    await tester.pumpAndSettle();
    // name is required
    await tester.tap(find.text('Uložit'));
    await tester.pumpAndSettle();
    expect(find.text('Zadejte název návyku'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('habit-name')),
      'Posilovna',
    );
    await tester.tap(find.text('Několikrát týdně'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4×'));
    await tester.pumpAndSettle();
    expect(find.text('4× týdně, libovolné dny'), findsOneWidget);
    await tester.tap(find.text('Uložit'));
    await tester.pumpAndSettle();

    expect(find.text('Posilovna'), findsOneWidget);
    expect(find.text('0/4 tento týden · série 0 týdnů'), findsOneWidget);
    expect(repository.habits, hasLength(2));
    expect(repository.habits!.last.frequency, const Frequency.weekly(4));
    expect(repository.habits!.last.createdOn, Day(2024, 3, 6));
  });

  testWidgets('cancelling the editor changes nothing', (tester) async {
    final repository = await pumpApp(tester);
    await tester.tap(find.text('Nový návyk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('habit-name')), 'Nic');
    await tester.tap(find.text('Zrušit'));
    await tester.pumpAndSettle();
    expect(find.text('Nic'), findsNothing);
    expect(repository.habits, hasLength(1));
  });

  testWidgets('detail shows stats and the heatmap toggles days', (
    tester,
  ) async {
    final repository = await pumpApp(tester);
    await tester.tap(find.text('Procházka'));
    await tester.pumpAndSettle();

    expect(find.text('Aktuální série'), findsOneWidget);
    expect(find.text('2 dny'), findsNWidgets(2)); // current and longest
    expect(find.text('2×'), findsOneWidget);
    expect(find.byKey(const ValueKey('heat-2024-03-06')), findsOneWidget);
    // future days of this week are drawn but not tappable
    expect(find.byKey(const ValueKey('heat-2024-03-10')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('heat-2024-03-06')));
    await tester.pumpAndSettle();
    expect(find.text('3 dny'), findsNWidgets(2));
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 6)), isTrue);

    await tester.tap(find.byKey(const ValueKey('heat-2024-03-10')));
    await tester.pumpAndSettle();
    expect(repository.habits!.single.isDoneOn(Day(2024, 3, 10)), isFalse);
  });

  testWidgets('editing a habit keeps its history', (tester) async {
    final repository = await pumpApp(tester);
    await tester.tap(find.text('Procházka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Upravit'));
    await tester.pumpAndSettle();
    expect(find.text('Upravit návyk'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('habit-name')),
      'Večerní procházka',
    );
    await tester.tap(find.text('Uložit'));
    await tester.pumpAndSettle();

    expect(find.text('Večerní procházka'), findsOneWidget); // app bar
    expect(repository.habits!.single.name, 'Večerní procházka');
    expect(repository.habits!.single.completions, hasLength(2));
  });

  testWidgets('deleting asks first and can be undone', (tester) async {
    final repository = await pumpApp(tester);
    await tester.tap(find.text('Procházka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Smazat'));
    await tester.pumpAndSettle();
    expect(find.text('Smazat návyk?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Smazat'));
    await tester.pumpAndSettle();

    expect(find.text('Zatím žádné návyky'), findsOneWidget);
    expect(repository.habits, isEmpty);

    await tester.tap(find.text('Vrátit'));
    await tester.pumpAndSettle();
    expect(find.text('Procházka'), findsOneWidget);
    expect(repository.habits!.single.completions, hasLength(2));
  });

  testWidgets('switches to the dark theme and remembers it', (tester) async {
    final repository = await pumpApp(tester);
    BuildContext context() => tester.element(find.text('Návyky').first);
    expect(Theme.of(context()).brightness, Brightness.light);

    await tester.tap(find.byTooltip('Motiv'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tmavý motiv'));
    await tester.pumpAndSettle();

    expect(Theme.of(context()).brightness, Brightness.dark);
    expect(repository.themeMode, ThemeMode.dark);
  });

  testWidgets('statistics tab shows overview and success rates', (
    tester,
  ) async {
    // tall window so the whole statistics list is built
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      habits: [
        walk(),
        Habit(
          id: 'gym',
          name: 'Posilovna',
          frequency: const Frequency.weekly(3),
          createdOn: Day(2024, 3, 4),
          completions: [Day(2024, 3, 4)],
        ),
      ],
    );
    await tester.tap(find.text('Statistiky'));
    await tester.pumpAndSettle();

    expect(find.text('Úspěšnost za 30 dní'), findsOneWidget);
    expect(find.text('3×'), findsOneWidget); // all completions together
    // walk: 2 of the last 30 days; gym: 1 of 3 × 3/7 expected
    expect(find.text('7 %'), findsOneWidget);
    expect(find.text('78 %'), findsOneWidget);
    expect(find.byKey(const ValueKey('heat-2024-03-04')), findsOneWidget);
  });
}
