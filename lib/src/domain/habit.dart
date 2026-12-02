import 'package:flutter/foundation.dart';

import 'day.dart';

/// How often a habit should be done.
@immutable
class Frequency {
  const Frequency.daily() : timesPerWeek = 7;

  /// [times] days per week, any days the person chooses (1–6; 7 is [Frequency.daily]).
  const Frequency.weekly(int times)
    : assert(times >= 1 && times <= 7),
      timesPerWeek = times;

  factory Frequency.fromJson(Object? json) {
    if (json == 'daily') return const Frequency.daily();
    if (json is int && json >= 1 && json <= 7) return Frequency.weekly(json);
    throw FormatException('Neplatná frekvence', json);
  }

  final int timesPerWeek;

  bool get isDaily => timesPerWeek == 7;

  String get label => isDaily ? 'Denně' : '$timesPerWeek× týdně';

  Object toJson() => isDaily ? 'daily' : timesPerWeek;

  @override
  bool operator ==(Object other) =>
      other is Frequency && other.timesPerWeek == timesPerWeek;

  @override
  int get hashCode => timesPerWeek.hashCode;

  @override
  String toString() => label;
}

@immutable
class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.frequency,
    required this.createdOn,
    this.colorValue = defaultColor,
    Iterable<Day> completions = const [],
  }) : completions = Set.unmodifiable(completions);

  factory Habit.fromJson(Map<String, Object?> json) => Habit(
    id: json['id']! as String,
    name: json['name']! as String,
    frequency: Frequency.fromJson(json['frequency']),
    createdOn: Day.parse(json['createdOn']! as String),
    colorValue: (json['color'] as int?) ?? defaultColor,
    completions: (json['completions']! as List<Object?>).map(
      (day) => Day.parse(day! as String),
    ),
  );

  static const defaultColor = 0xFF00897B;

  final String id;
  final String name;
  final Frequency frequency;
  final Day createdOn;

  /// ARGB colour of the habit in the UI.
  final int colorValue;

  /// Days on which the habit was done.
  final Set<Day> completions;

  bool isDoneOn(Day day) => completions.contains(day);

  /// Marks or unmarks [day]. A day before [createdOn] moves the start back, so the statistics
  /// never count completions from before the habit existed as missing days.
  Habit toggle(Day day) {
    final updated = {...completions};
    if (!updated.remove(day)) {
      updated.add(day);
    }
    return copyWith(
      completions: updated,
      createdOn: day.isBefore(createdOn) ? day : createdOn,
    );
  }

  Habit copyWith({
    String? name,
    Frequency? frequency,
    Day? createdOn,
    int? colorValue,
    Iterable<Day>? completions,
  }) => Habit(
    id: id,
    name: name ?? this.name,
    frequency: frequency ?? this.frequency,
    createdOn: createdOn ?? this.createdOn,
    colorValue: colorValue ?? this.colorValue,
    completions: completions ?? this.completions,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'frequency': frequency.toJson(),
    'createdOn': createdOn.toString(),
    'color': colorValue,
    'completions': (completions.toList()..sort())
        .map((d) => d.toString())
        .toList(),
  };
}
