/// Calendar arithmetic. All dates are treated as UTC so that daylight-saving
/// changes can never shift a day count.
DateTime parseDate(String s) {
  final m = RegExp(r'^\s*(\d{4})-(\d{1,2})-(\d{1,2})\s*$').firstMatch(s);
  if (m == null) throw const FormatException('Use the date format YYYY-MM-DD');
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  final date = DateTime.utc(y, mo, d);
  if (date.year != y || date.month != mo || date.day != d) {
    throw const FormatException('That date does not exist');
  }
  return date;
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int daysBetween(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day)
    .difference(DateTime.utc(a.year, a.month, a.day))
    .inDays;

int _daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

DateTime _addMonths(DateTime d, int months) {
  final first = DateTime.utc(d.year, d.month + months, 1);
  final max = _daysInMonth(first.year, first.month);
  return DateTime.utc(first.year, first.month, d.day > max ? max : d.day);
}

({int years, int months, int days}) calendarDiff(DateTime from, DateTime to) {
  if (to.isBefore(from)) throw const FormatException('End date is before start');
  var total = (to.year - from.year) * 12 + to.month - from.month;
  if (_addMonths(from, total).isAfter(to)) total--;
  final days = daysBetween(_addMonths(from, total), to);
  return (years: total ~/ 12, months: total % 12, days: days);
}

/// Monday to Friday days after [from] up to and including [to].
int businessDays(DateTime from, DateTime to) {
  final total = daysBetween(from, to);
  if (total < 0) throw const FormatException('End date is before start');
  var count = (total ~/ 7) * 5;
  for (var i = 1; i <= total % 7; i++) {
    final w = from.add(Duration(days: i)).weekday;
    if (w != DateTime.saturday && w != DateTime.sunday) count++;
  }
  return count;
}

/// ISO-8601 week number.
int isoWeek(DateTime d) {
  final thursday = DateTime.utc(d.year, d.month, d.day + 4 - d.weekday);
  return daysBetween(DateTime.utc(thursday.year, 1, 1), thursday) ~/ 7 + 1;
}

DateTime nextAnniversary(DateTime event, DateTime today) {
  DateTime on(int y) {
    final max = _daysInMonth(y, event.month);
    return DateTime.utc(y, event.month, event.day > max ? max : event.day);
  }

  final t = DateTime.utc(today.year, today.month, today.day);
  final thisYear = on(t.year);
  return thisYear.isBefore(t) ? on(t.year + 1) : thisYear;
}

/// Minutes from one HH:MM clock time to the next, wrapping past midnight.
int clockMinutes(String start, String end) {
  int parse(String s) {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*$').firstMatch(s);
    if (m == null) throw const FormatException('Use 24-hour time HH:MM');
    final h = int.parse(m[1]!), min = int.parse(m[2]!);
    if (h > 23 || min > 59) throw const FormatException('That time does not exist');
    return h * 60 + min;
  }

  return (parse(end) - parse(start) + 1440) % 1440;
}

String hm(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';
