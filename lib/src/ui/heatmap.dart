import 'package:material_ui/material_ui.dart';

import '../domain/czech.dart';
import '../domain/day.dart';

/// GitHub-style calendar: one column per week (Monday on top), the newest week on the right.
class CalendarHeatmap extends StatelessWidget {
  const CalendarHeatmap({
    super.key,
    required this.today,
    required this.valueOf,
    required this.color,
    this.weeks = 20,
    this.onTap,
  });

  final Day today;

  /// Intensity of a day, 0 (nothing) to 1 (everything done).
  final double Function(Day day) valueOf;
  final Color color;
  final int weeks;
  final void Function(Day day)? onTap;

  static const _gap = 3.0;
  static const _labelWidth = 24.0;

  /// Mondays of the displayed weeks, oldest first.
  List<Day> get mondays {
    final last = today.startOfWeek;
    return [for (var i = weeks - 1; i >= 0; i--) last.addDays(-7 * i)];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    return LayoutBuilder(
      builder: (context, constraints) {
        final fitted = (constraints.maxWidth - _labelWidth) / weeks - _gap;
        final size = fitted.clamp(12.0, 22.0);
        final grid = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _labelWidth,
              child: Column(
                children: [
                  SizedBox(height: size),
                  for (var row = 0; row < 7; row++)
                    SizedBox(
                      height: size + _gap,
                      child: Text(
                        row.isEven ? weekdaysShort[row] : '',
                        style: labelStyle,
                      ),
                    ),
                ],
              ),
            ),
            for (final monday in mondays)
              Column(
                children: [
                  SizedBox(
                    height: size,
                    width: size + _gap,
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      maxWidth: 40,
                      child: Text(_monthLabel(monday), style: labelStyle),
                    ),
                  ),
                  for (var row = 0; row < 7; row++)
                    _cell(monday.addDays(row), size, scheme),
                ],
              ),
            // room for the month label of the newest week
            const SizedBox(width: 16),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: grid,
            ),
            const SizedBox(height: 8),
            _Legend(color: color, empty: scheme.surfaceContainerHighest),
          ],
        );
      },
    );
  }

  /// Month name above the first week that contains the 1st of a month.
  String _monthLabel(Day monday) {
    final sunday = monday.addDays(6);
    if (monday.day == 1 || sunday.month != monday.month) {
      return monthsShort[sunday.month - 1];
    }
    return monday == mondays.first ? monthsShort[monday.month - 1] : '';
  }

  Widget _cell(Day day, double size, ColorScheme scheme) {
    final future = day.isAfter(today);
    final value = future ? 0.0 : valueOf(day).clamp(0.0, 1.0);
    final fill = future
        ? Colors.transparent
        : value == 0
        ? scheme.surfaceContainerHighest
        : Color.lerp(color.withValues(alpha: 0.3), color, value)!;
    final cell = Container(
      key: ValueKey('heat-$day'),
      width: size,
      height: size,
      margin: const EdgeInsets.only(right: _gap, bottom: _gap),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(3),
        border: day == today
            ? Border.all(color: scheme.onSurface, width: 1.5)
            : null,
      ),
    );
    if (future) return cell;
    return Tooltip(
      message: '${formatDay(day)} – ${formatPercent(value)}',
      waitDuration: const Duration(milliseconds: 400),
      child: onTap == null
          ? cell
          : GestureDetector(onTap: () => onTap!(day), child: cell),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.empty});

  final Color color;
  final Color empty;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Méně', style: style),
        const SizedBox(width: 6),
        for (final value in [0.0, 0.25, 0.5, 0.75, 1.0])
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: value == 0
                  ? empty
                  : Color.lerp(color.withValues(alpha: 0.3), color, value),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 3),
        Text('Více', style: style),
      ],
    );
  }
}
