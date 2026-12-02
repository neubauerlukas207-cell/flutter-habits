import 'day.dart';
import 'streaks.dart';

/// Czech plural: 1 den, 2–4 dny, 0 / 5+ dní.
String plural(int count, String one, String few, String many) {
  final word = count == 1
      ? one
      : (count >= 2 && count <= 4)
      ? few
      : many;
  return '$count $word';
}

String streakLabel(Streak streak, {bool longest = false}) {
  final value = longest ? streak.longest : streak.current;
  return switch (streak.unit) {
    StreakUnit.days => plural(value, 'den', 'dny', 'dní'),
    StreakUnit.weeks => plural(value, 'týden', 'týdny', 'týdnů'),
  };
}

const monthsGenitive = [
  'ledna',
  'února',
  'března',
  'dubna',
  'května',
  'června',
  'července',
  'srpna',
  'září',
  'října',
  'listopadu',
  'prosince',
];

const monthsShort = [
  'led',
  'úno',
  'bře',
  'dub',
  'kvě',
  'čvn',
  'čvc',
  'srp',
  'zář',
  'říj',
  'lis',
  'pro',
];

const weekdaysShort = ['Po', 'Út', 'St', 'Čt', 'Pá', 'So', 'Ne'];

/// `2. prosince 2026`
String formatDay(Day day) =>
    '${day.day}. ${monthsGenitive[day.month - 1]} ${day.year}';

String formatPercent(double share) => '${(share * 100).round()} %';
