import 'package:material_ui/material_ui.dart';

import '../domain/habit.dart';

/// Values entered in the habit editor.
class HabitDraft {
  const HabitDraft({
    required this.name,
    required this.frequency,
    required this.colorValue,
  });

  final String name;
  final Frequency frequency;
  final int colorValue;
}

const habitColors = [
  0xFF00897B,
  0xFF5E35B1,
  0xFFE53935,
  0xFFF9A825,
  0xFF1E88E5,
  0xFF43A047,
  0xFFD81B60,
  0xFF6D4C41,
];

/// Opens the editor; returns `null` when cancelled.
Future<HabitDraft?> showHabitEditor(BuildContext context, {Habit? initial}) =>
    showDialog<HabitDraft>(
      context: context,
      builder: (context) => HabitEditorDialog(initial: initial),
    );

class HabitEditorDialog extends StatefulWidget {
  const HabitEditorDialog({super.key, this.initial});

  final Habit? initial;

  @override
  State<HabitEditorDialog> createState() => _HabitEditorDialogState();
}

class _HabitEditorDialogState extends State<HabitEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late bool _daily;
  late int _timesPerWeek;
  late int _color;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _name = TextEditingController(text: initial?.name ?? '');
    _daily = initial?.frequency.isDaily ?? true;
    _timesPerWeek = (initial == null || initial.frequency.isDaily)
        ? 3
        : initial.frequency.timesPerWeek;
    _color = initial?.colorValue ?? habitColors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      HabitDraft(
        name: _name.text.trim(),
        frequency: _daily
            ? const Frequency.daily()
            : Frequency.weekly(_timesPerWeek),
        colorValue: _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.initial == null ? 'Nový návyk' : 'Upravit návyk'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const ValueKey('habit-name'),
                  controller: _name,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Název',
                    hintText: 'Např. Ranní procházka',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Zadejte název návyku'
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                Text('Jak často', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Denně')),
                    ButtonSegment(
                      value: false,
                      label: Text('Několikrát týdně'),
                    ),
                  ],
                  selected: {_daily},
                  onSelectionChanged: (selection) =>
                      setState(() => _daily = selection.first),
                ),
                if (!_daily) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var times = 1; times <= 6; times++)
                        ChoiceChip(
                          label: Text('$times×'),
                          selected: _timesPerWeek == times,
                          onSelected: (_) =>
                              setState(() => _timesPerWeek = times),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_timesPerWeek× týdně, libovolné dny',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                Text('Barva', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final color in habitColors)
                      _ColorDot(
                        color: Color(color),
                        selected: color == _color,
                        onTap: () => setState(() => _color = color),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zrušit'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Uložit')),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Barva',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}
