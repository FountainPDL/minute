import 'package:flutter_test/flutter_test.dart';
import 'package:minute/engine/daily.dart';
import 'package:minute/engine/dates.dart';
import 'package:minute/engine/expression.dart';
import 'package:minute/engine/finance.dart';
import 'package:minute/engine/format.dart';
import 'package:minute/engine/intent.dart';
import 'package:minute/engine/math.dart';
import 'package:minute/engine/progress.dart';
import 'package:minute/engine/text.dart';
import 'package:minute/engine/units.dart';

void main() {
  test('expression precedence and functions', () {
    expect(Expression.evaluate('2+3×4'), 14);
    expect(Expression.evaluate('-2^2'), -4);
    expect(Expression.evaluate('2^3^2'), 512);
    expect(Expression.evaluate('sqrt(16)+5!'), 124);
    expect(Expression.evaluate('sin(30)'), closeTo(0.5, 1e-12));
    expect(Expression.evaluate('2(3+4)'), 14);
    expect(Expression.evaluate('sin(30)^2'), closeTo(0.25, 1e-12));
    expect(Expression.evaluate('sqrt(16)!'), 24);
    expect(() => Expression.evaluate('1/0'), throwsFormatException);
    expect(() => Expression.evaluate('2+'), throwsFormatException);
  });

  test('formatting', () {
    expect(fmt(1234567.5), '1,234,567.5');
    expect(fmt(0.1 + 0.2), '0.3');
    expect(fmt(-1000), '-1,000');
  });

  test('number theory and statistics', () {
    expect(gcd(48, 18), 6);
    expect(lcm(4, 6), 12);
    expect(isPrime(97), isTrue);
    expect(isPrime(1), isFalse);
    expect(median([3, 1, 4, 2]), 2.5);
    expect(modes([1, 2, 2, 3]), [2]);
    expect(stdDev([2, 4, 4, 4, 5, 5, 7, 9]), 2);
  });

  test('finance', () {
    expect(monthlyPayment(100000, 6, 360), closeTo(599.55, 0.01));
    expect(monthlyPayment(1200, 0, 12), 100);
    expect(compound(1000, 10, 2, 1), closeTo(1210, 1e-9));
    expect(payoffMonths(1000, 0, 100), 10);
    expect(() => payoffMonths(1000, 24, 10), throwsFormatException);
  });

  test('dates', () {
    expect(daysBetween(parseDate('2028-02-28'), parseDate('2028-03-01')), 2);
    final d = calendarDiff(parseDate('2000-01-31'), parseDate('2000-03-01'));
    expect([d.years, d.months, d.days], [0, 1, 1]);
    expect(businessDays(parseDate('2026-12-28'), parseDate('2027-01-04')), 5);
    expect(isoWeek(parseDate('2026-12-31')), 53);
    expect(isoWeek(parseDate('2027-01-04')), 1);
    expect(clockMinutes('23:00', '07:30'), 510);
    expect(() => parseDate('2026-02-30'), throwsFormatException);
  });

  test('units', () {
    final length = unitSets.first;
    expect(convert(length, 5, 'foot', 'centimetre'), closeTo(152.4, 1e-9));
    expect(convertTemperature(100, 'Celsius', 'Fahrenheit'), 212);
  });

  test('text', () {
    expect(textStats('Hi there. Bye!').sentences, 2);
    expect(fromMorse(toMorse('sos now')), 'sos now');
    expect(password(16).length, 16);
    expect(uuidV4(), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4')));
  });

  test('daily drop is deterministic and answerable at every level', () {
    final day = DateTime(2026, 12, 29);
    for (var level = 0; level < 5; level++) {
      for (var i = 0; i < 60; i++) {
        final a = dailyDrop(day.add(Duration(days: i)), level: level);
        final b = dailyDrop(day.add(Duration(days: i)), level: level);
        expect(a.map((c) => c.prompt), b.map((c) => c.prompt));
        for (final c in a) {
          expect(c.check(c.answer), isTrue);
          if (c.options.isNotEmpty) expect(c.options, contains(c.answer));
        }
      }
    }
  });

  test('levels and streaks', () {
    expect(levelFor(0), 1);
    expect(levelFor(99), 1);
    expect(levelFor(100), 2);
    expect(levelFor(300), 3);
    final today = DateTime(2026, 12, 29);
    expect(streakFor({'2026-12-27', '2026-12-28'}, today), 2);
    expect(streakFor({'2026-12-26'}, today), 0);
  });

  test('search intent', () {
    final now = DateTime(2026, 12, 20);
    expect(understand("What's 20 percent of 500?", now)!.answer, '100');
    expect(understand('Split 120 dollars between 4', now)!.answer, '30 each');
    expect(understand('Convert 5 feet to centimeters', now)!.toolId, 'convert-length');
    expect(understand('How many days until Christmas?', now)!.answer, '5 days');
    expect(understand('hello', now), isNull);
  });
}
