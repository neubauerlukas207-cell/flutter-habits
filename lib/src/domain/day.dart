import 'package:flutter/foundation.dart';

/// A calendar day without time and time zone.
///
/// Habits are tracked per day, so storing a [DateTime] would be a trap: midnight in one
/// time zone is a different day in another and a local day is not always 24 hours long
/// (daylight saving time). All arithmetic is therefore done on UTC dates, which have no
/// DST, and a [Day] is created from local wall-clock fields only at the edge of the app.
@immutable
class Day implements Comparable<Day> {
  const Day._(this.year, this.month, this.day);

  /// Creates a day; out-of-range values roll over like [DateTime] (e.g. 32 January).
  factory Day(int year, int month, int day) {
    final normalized = DateTime.utc(year, month, day);
    return Day._(normalized.year, normalized.month, normalized.day);
  }

  /// The day shown on the calendar of [dateTime] (its own wall-clock fields, local or UTC).
  factory Day.fromDateTime(DateTime dateTime) =>
      Day._(dateTime.year, dateTime.month, dateTime.day);

  /// The calendar day of an [instant] for a person living at [utcOffset].
  factory Day.fromInstant(DateTime instant, Duration utcOffset) =>
      Day.fromDateTime(instant.toUtc().add(utcOffset));

  /// Parses `yyyy-mm-dd`.
  factory Day.parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) {
      throw FormatException('Neplatné datum', text);
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final result = Day(year, month, day);
    if (result.month != month || result.day != day) {
      throw FormatException('Neexistující datum', text);
    }
    return result;
  }

  static Day today() => Day.fromDateTime(DateTime.now());

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  Day addDays(int days) => Day(year, month, day + days);

  /// Whole days from [other] to this day (positive when this day is later).
  int differenceInDays(Day other) => _utc.difference(other._utc).inDays;

  /// 1 = Monday … 7 = Sunday.
  int get weekday => _utc.weekday;

  /// Monday of the week this day belongs to (weeks start on Monday in Czechia).
  Day get startOfWeek => addDays(1 - weekday);

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  bool isBefore(Day other) => compareTo(other) < 0;
  bool isAfter(Day other) => compareTo(other) > 0;

  @override
  int compareTo(Day other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// ISO form `yyyy-mm-dd`, also used for storage.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
