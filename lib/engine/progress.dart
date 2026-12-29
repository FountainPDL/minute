import 'dates.dart';

/// Level n starts at 50·n·(n-1) XP: 0, 100, 300, 600, 1000 …
int levelFor(int xp) {
  var level = 1;
  while (xp >= xpForLevel(level + 1)) {
    level++;
  }
  return level;
}

int xpForLevel(int level) => 50 * level * (level - 1);

/// Consecutive active days ending today or yesterday.
int streakFor(Set<String> activeDays, DateTime today) {
  var d = DateTime.utc(today.year, today.month, today.day);
  if (!activeDays.contains(isoDate(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (activeDays.contains(isoDate(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}
