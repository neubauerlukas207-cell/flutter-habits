import 'package:flutter_habits/src/domain/day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Day', () {
    test('rolls over month and year ends', () {
      expect(Day(2024, 1, 31).addDays(1), Day(2024, 2, 1));
      expect(Day(2024, 12, 31).addDays(1), Day(2025, 1, 1));
      expect(Day(2025, 1, 1).addDays(-1), Day(2024, 12, 31));
      expect(Day(2024, 1, 32), Day(2024, 2, 1));
    });

    test('knows leap years', () {
      expect(Day(2024, 2, 28).addDays(1), Day(2024, 2, 29));
      expect(Day(2023, 2, 28).addDays(1), Day(2023, 3, 1));
      expect(Day(2000, 2, 28).addDays(1), Day(2000, 2, 29)); // divisible by 400
      expect(Day(1900, 2, 28).addDays(1), Day(1900, 3, 1)); // divisible by 100
      expect(Day(2024, 2, 1).daysInMonth, 29);
      expect(Day(2023, 2, 1).daysInMonth, 28);
      expect(Day(2024, 4, 1).daysInMonth, 30);
      expect(Day(2024, 3, 1).differenceInDays(Day(2024, 2, 1)), 29);
      expect(Day(2025, 1, 1).differenceInDays(Day(2024, 1, 1)), 366);
    });

    test('a year of consecutive days has no gaps or duplicates, also over DST changes', () {
      // Central Europe switches to summer time on 31 March 2024 and back on 27 October 2024.
      final days = <Day>[];
      for (var day = Day(2024, 1, 1); day.year == 2024; day = day.addDays(1)) {
        days.add(day);
      }
      expect(days.length, 366);
      expect(days.toSet().length, 366);
      expect(days, contains(Day(2024, 3, 31)));
      expect(days, contains(Day(2024, 10, 27)));
      for (var i = 1; i < days.length; i++) {
        expect(days[i].differenceInDays(days[i - 1]), 1);
      }
    });

    test('takes the calendar fields of a DateTime, not its UTC instant', () {
      expect(Day.fromDateTime(DateTime(2024, 3, 31, 23, 59)), Day(2024, 3, 31));
      expect(Day.fromDateTime(DateTime(2024, 4, 1, 0, 1)), Day(2024, 4, 1));
      expect(
        Day.fromDateTime(DateTime.utc(2024, 12, 31, 23, 30)),
        Day(2024, 12, 31),
      );
    });

    test('one instant is a different day in different time zones', () {
      final instant = DateTime.utc(2024, 3, 31, 23, 30);
      expect(
        Day.fromInstant(instant, const Duration(hours: 2)),
        Day(2024, 4, 1),
      ); // Praha (letní čas)
      expect(
        Day.fromInstant(instant, Duration.zero),
        Day(2024, 3, 31),
      ); // Londýn (UTC)
      expect(
        Day.fromInstant(instant, const Duration(hours: -5)),
        Day(2024, 3, 31),
      ); // New York
      expect(
        Day.fromInstant(instant, const Duration(hours: 14)),
        Day(2024, 4, 1),
      ); // Kiritimati
      // a local DateTime gives the same day regardless of how it is expressed
      final local = DateTime(2024, 10, 27, 1, 30);
      expect(Day.fromInstant(local, local.timeZoneOffset), Day(2024, 10, 27));
      // the year boundary in Auckland happens while it is still 31 December in UTC
      expect(
        Day.fromInstant(
          DateTime.utc(2024, 12, 31, 11),
          const Duration(hours: 13),
        ),
        Day(2025, 1, 1),
      );
    });

    test('weeks start on Monday', () {
      expect(Day(2024, 12, 2).weekday, DateTime.monday);
      expect(Day(2024, 12, 8).weekday, DateTime.sunday);
      expect(Day(2024, 12, 8).startOfWeek, Day(2024, 12, 2));
      expect(Day(2024, 12, 2).startOfWeek, Day(2024, 12, 2));
      // a week spanning the new year
      expect(Day(2025, 1, 1).startOfWeek, Day(2024, 12, 30));
      // a week spanning the leap day
      expect(Day(2024, 3, 1).startOfWeek, Day(2024, 2, 26));
    });

    test('parses and prints ISO dates', () {
      expect(Day.parse('2024-02-29'), Day(2024, 2, 29));
      expect(Day(2024, 2, 9).toString(), '2024-02-09');
      expect(Day.parse(Day(1999, 12, 31).toString()), Day(1999, 12, 31));
      expect(() => Day.parse('2023-02-29'), throwsFormatException);
      expect(() => Day.parse('2024-13-01'), throwsFormatException);
      expect(() => Day.parse('24-1-1'), throwsFormatException);
    });

    test('compares chronologically', () {
      final days = [Day(2024, 3, 1), Day(2023, 12, 31), Day(2024, 2, 29)]
        ..sort();
      expect(days, [Day(2023, 12, 31), Day(2024, 2, 29), Day(2024, 3, 1)]);
      expect(Day(2024, 1, 1).isBefore(Day(2024, 1, 2)), isTrue);
      expect(Day(2024, 1, 2).isAfter(Day(2024, 1, 1)), isTrue);
      expect(Day(2024, 1, 1).isAfter(Day(2024, 1, 1)), isFalse);
    });
  });
}
