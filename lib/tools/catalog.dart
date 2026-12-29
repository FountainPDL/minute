import 'dart:convert';
import 'dart:math' as math;

import '../engine/dates.dart';
import '../engine/expression.dart';
import '../engine/finance.dart';
import '../engine/format.dart';
import '../engine/math.dart' as nt;
import '../engine/text.dart';
import '../engine/units.dart';
import '../screens/games.dart';
import '../screens/lists.dart';
import '../screens/timers.dart';
import '../screens/calculator.dart';
import 'model.dart';

const categories = [
  'Maths', 'Money', 'Time', 'Convert', 'Text', 'Daily life',
  'Health', 'Travel', 'Developer', 'Games',
];

const _estimate = 'An estimate, not financial advice. Real terms, fees and returns differ.';
const _health = 'Information only, not a diagnosis. Nothing here is uploaded or saved unless you save it.';

String _signed(double v) => '${v > 0 ? '+' : ''}${fmt(v, 2)}';

Results _textOut(String s) => [('Result', s)];

final List<Tool> tools = [
  // ---- Maths
  Tool(id: 'calculator', name: 'Calculator', category: 'Maths', about: 'Basic and scientific calculations.', keywords: 'add subtract multiply divide scientific sin cos log root power', screen: (_) => const CalculatorScreen()),
  Tool(id: 'percentage', name: 'Percentage', category: 'Maths', about: 'Percent of a number, and one number as a percent of another.', fields: const [Field('p', 'Percent'), Field('n', 'Of number')], compute: (i) {
    final p = i.num('p'), n = i.num('n');
    return [
      ('${fmt(p)}% of ${fmt(n)}', fmt(p * n / 100)),
      ('${fmt(n)} plus ${fmt(p)}%', fmt(n * (1 + p / 100))),
      ('${fmt(n)} minus ${fmt(p)}%', fmt(n * (1 - p / 100))),
      if (n != 0) ('${fmt(p)} is what % of ${fmt(n)}', '${fmt(p / n * 100)}%'),
    ];
  }),
  Tool(id: 'percent-change', name: 'Percentage change', category: 'Maths', about: 'Increase, decrease and difference between two values.', keywords: 'increase decrease difference', fields: const [Field('a', 'From'), Field('b', 'To')], compute: (i) {
    final a = i.num('a'), b = i.num('b');
    if (a == 0) throw const FormatException('Change from zero is undefined');
    return [
      ('Change', '${_signed((b - a) / a.abs() * 100)}%'),
      ('Percentage difference', '${fmt((a - b).abs() / ((a.abs() + b.abs()) / 2) * 100, 2)}%'),
    ];
  }),
  Tool(id: 'discount', name: 'Discount', category: 'Maths', about: 'Final price and amount saved, with optional tax.', keywords: 'sale save price', fields: const [Field('price', 'Original price'), Field('off', 'Discount %'), Field('tax', 'Tax %', initial: '0')], compute: (i) {
    final price = i.num('price', min: 0), off = i.num('off', min: 0), tax = i.num('tax', min: 0);
    if (off > 100) throw const FormatException('Discount cannot exceed 100%');
    final net = price * (1 - off / 100);
    return [('You save', money(price - net)), ('Price after discount', money(net)), ('Total with tax', money(net * (1 + tax / 100)))];
  }),
  Tool(id: 'tip', name: 'Tip and bill splitter', category: 'Money', about: 'Add a tip and split the bill.', keywords: 'split expense share restaurant', fields: const [Field('bill', 'Bill amount'), Field('tip', 'Tip %', initial: '10'), Field('people', 'People', initial: '2')], compute: (i) {
    final bill = i.num('bill', min: 0), tip = bill * i.num('tip', min: 0) / 100, n = i.whole('people', min: 1, max: 1000);
    return [('Tip', money(tip)), ('Total', money(bill + tip)), ('Each person', money((bill + tip) / n))];
  }, note: 'Shares are rounded to 2 decimals and may differ from the total by a few cents.'),
  Tool(id: 'tax', name: 'Tax', category: 'Money', about: 'Add tax to a price, or extract it from one.', keywords: 'vat gst sales', fields: const [Field('amount', 'Amount'), Field('rate', 'Tax rate %')], compute: (i) {
    final a = i.num('amount', min: 0), r = i.num('rate', min: 0) / 100;
    return [('Tax added', money(a * r)), ('Including tax', money(a * (1 + r))), ('If amount already includes tax: net', money(a / (1 + r))), ('Tax inside it', money(a - a / (1 + r)))];
  }, note: 'You choose the rate. Rules and exemptions vary by place; check your tax authority.'),
  Tool(id: 'fraction', name: 'Fractions', category: 'Maths', about: 'Add, subtract, multiply or divide two fractions.', fields: const [Field('a', 'First top'), Field('b', 'First bottom'), Field.pick('op', 'Operation', ['+', '−', '×', '÷']), Field('c', 'Second top'), Field('d', 'Second bottom')], compute: (i) {
    int read(String k) => i.whole(k, min: -1000000, max: 1000000);
    final a = read('a'), b = read('b'), c = read('c'), d = read('d');
    if (b == 0 || d == 0) throw const FormatException('A bottom number cannot be zero');
    var (n, m) = switch (i.str('op')) {
      '−' => (a * d - c * b, b * d),
      '×' => (a * c, b * d),
      '÷' => (a * d, b * c),
      _ => (a * d + c * b, b * d),
    };
    if (m == 0) throw const FormatException('Cannot divide by zero');
    final g = nt.gcd(n, m) * (m < 0 ? -1 : 1);
    n ~/= g;
    m ~/= g;
    return [('Fraction', m == 1 ? '$n' : '$n/$m'), ('Decimal', fmt(n / m, 8))];
  }),
  Tool(id: 'ratio', name: 'Ratio and proportion', category: 'Maths', about: 'Simplify A:B and solve A:B = C:x.', fields: const [Field('a', 'A'), Field('b', 'B'), Field('c', 'C')], compute: (i) {
    final a = i.positive('a'), b = i.positive('b'), c = i.num('c');
    var simple = '1 : ${fmt(b / a)}';
    if (a == a.roundToDouble() && b == b.roundToDouble() && a < 1e12 && b < 1e12) {
      final g = nt.gcd(a.toInt(), b.toInt());
      simple = '${a ~/ g} : ${b ~/ g}';
    }
    return [('Simplified', simple), ('x', fmt(b * c / a))];
  }),
  Tool(id: 'average', name: 'Averages and deviation', category: 'Maths', about: 'Mean, median, mode and standard deviation.', keywords: 'statistics', fields: const [Field.area('list', 'Numbers, separated by spaces or commas')], compute: (i) {
    final x = parseNumberList(i.str('list'));
    final m = nt.modes(x);
    return [('Count', '${x.length}'), ('Sum', fmt(x.fold(0.0, (a, b) => a + b))), ('Mean', fmt(nt.mean(x))), ('Median', fmt(nt.median(x))), ('Mode', m.isEmpty ? 'none' : m.map(fmt).join(', ')), ('Standard deviation (population)', fmt(nt.stdDev(x)))];
  }),
  Tool(id: 'margin', name: 'Profit, margin and markup', category: 'Money', about: 'From cost and selling price.', fields: const [Field('cost', 'Cost'), Field('price', 'Selling price')], compute: (i) {
    final c = i.positive('cost'), p = i.positive('price');
    return [('Profit', money(p - c)), ('Margin', '${fmt((p - c) / p * 100, 2)}%'), ('Markup', '${fmt((p - c) / c * 100, 2)}%')];
  }),
  Tool(id: 'interest', name: 'Simple and compound interest', category: 'Money', about: 'Compare both kinds of interest.', fields: const [Field('p', 'Principal'), Field('r', 'Yearly rate %'), Field('t', 'Years'), Field.pick('n', 'Compounded', ['Monthly', 'Yearly', 'Daily', 'Quarterly'])], compute: (i) {
    final p = i.num('p', min: 0), r = i.num('r', min: 0), t = i.num('t', min: 0);
    final n = switch (i.str('n')) { 'Yearly' => 1, 'Daily' => 365, 'Quarterly' => 4, _ => 12 };
    return [('Simple total', money(p * (1 + r / 100 * t))), ('Compound total', money(compound(p, r, t, n)))];
  }, note: _estimate),
  Tool(id: 'loan', name: 'Loan repayment', category: 'Money', about: 'Monthly payment and total interest.', keywords: 'mortgage', fields: const [Field('p', 'Amount borrowed'), Field('r', 'Yearly rate %'), Field('m', 'Months', initial: '12')], compute: (i) {
    final p = i.positive('p'), m = i.whole('m', min: 1, max: 1200);
    final pay = monthlyPayment(p, i.num('r', min: 0), m);
    return [('Monthly payment', money(pay)), ('Total repaid', money(pay * m)), ('Total interest', money(pay * m - p))];
  }, note: _estimate),
  Tool(id: 'gpa', name: 'GPA', category: 'Maths', about: 'Weighted grade point average.', keywords: 'cgpa school grade', fields: const [Field.pick('scale', 'Scale', ['5.0', '4.0']), Field.area('list', 'One course per line: grade units (e.g. A 3)')], compute: (i) {
    final five = i.str('scale') == '5.0';
    final points = five ? {'A': 5, 'B': 4, 'C': 3, 'D': 2, 'E': 1, 'F': 0} : {'A': 4, 'B': 3, 'C': 2, 'D': 1, 'F': 0};
    var total = 0.0, units = 0.0;
    for (final line in i.str('list').split('\n').where((l) => l.trim().isNotEmpty)) {
      final p = line.trim().split(RegExp(r'\s+'));
      final g = points[p.first.toUpperCase()];
      if (p.length != 2 || g == null) throw FormatException('Cannot read "$line"');
      final u = parseNumber(p[1]);
      if (u <= 0) throw const FormatException('Units must be above zero');
      total += g * u;
      units += u;
    }
    if (units == 0) throw const FormatException('Add at least one course');
    return [('GPA', fmt(total / units, 2)), ('Total units', fmt(units))];
  }, note: 'Letter points: 5.0 scale A=5…E=1, F=0; 4.0 scale A=4…D=1, F=0. Schools differ.'),
  Tool(id: 'random', name: 'Random number', category: 'Maths', about: 'A random whole number in a range.', action: 'Generate', fields: const [Field('a', 'From', initial: '1'), Field('b', 'To', initial: '100')], compute: (i) {
    final a = i.whole('a', min: -1000000000), b = i.whole('b', min: -1000000000);
    if (b < a || b - a >= 2147483647) throw const FormatException('Choose a valid range');
    return [('Number', '${a + math.Random.secure().nextInt(b - a + 1)}')];
  }),
  Tool(id: 'unit-price', name: 'Unit price comparison', category: 'Money', about: 'Which pack is the better deal?', keywords: 'shopping compare', fields: const [Field('pa', 'Price A'), Field('qa', 'Quantity A'), Field('pb', 'Price B'), Field('qb', 'Quantity B')], compute: (i) {
    final a = i.num('pa', min: 0) / i.positive('qa'), b = i.num('pb', min: 0) / i.positive('qb');
    return [('A per unit', fmt(a, 4)), ('B per unit', fmt(b, 4)), ('Better deal', a == b ? 'Same' : (a < b ? 'A' : 'B'))];
  }),
  Tool(id: 'number-facts', name: 'Prime, LCM and GCD', category: 'Maths', about: 'Check primes and find common factors and multiples.', fields: const [Field('a', 'First number'), Field('b', 'Second number')], compute: (i) {
    final a = i.whole('a', min: 1, max: 1000000), b = i.whole('b', min: 1, max: 1000000);
    return [('$a is prime', nt.isPrime(a) ? 'Yes' : 'No'), ('$b is prime', nt.isPrime(b) ? 'Yes' : 'No'), ('GCD', fmt(nt.gcd(a, b))), ('LCM', fmt(nt.lcm(a, b)))];
  }),
  Tool(id: 'powers', name: 'Powers, roots and notation', category: 'Maths', about: 'Exponents, roots, scientific notation and rounding.', keywords: 'exponent scientific round', fields: const [Field('x', 'Number'), Field('n', 'Power or root', initial: '2'), Field('d', 'Round to decimals', initial: '2')], compute: (i) {
    final x = i.num('x'), n = i.num('n'), d = i.whole('d', max: 10);
    return [('x to the n', fmt(math.pow(x, n))), ('nth root', n == 0 || x < 0 ? 'undefined' : fmt(math.pow(x, 1 / n))), ('Scientific', x.toStringAsExponential(6)), ('Rounded', x.toStringAsFixed(d))];
  }),
  Tool(id: 'equation', name: 'Equation solver', category: 'Maths', about: 'Solve ax² + bx + c = 0 (set a to 0 for linear).', keywords: 'quadratic linear algebra', action: 'Solve', fields: const [Field('a', 'a', initial: '1'), Field('b', 'b'), Field('c', 'c')], compute: (i) {
    final a = i.num('a'), b = i.num('b'), c = i.num('c');
    if (a == 0) {
      if (b == 0) throw const FormatException('a and b cannot both be zero');
      return [('x', fmt(-c / b))];
    }
    final d = b * b - 4 * a * c;
    if (d < 0) {
      final re = fmt(-b / (2 * a)), im = fmt(math.sqrt(-d) / (2 * a).abs());
      return [('x₁', '$re + ${im}i'), ('x₂', '$re − ${im}i')];
    }
    return d == 0 ? [('x', fmt(-b / (2 * a)))] : [('x₁', fmt((-b + math.sqrt(d)) / (2 * a))), ('x₂', fmt((-b - math.sqrt(d)) / (2 * a)))];
  }),

  // ---- Money
  Tool(id: 'savings', name: 'Savings and investment growth', category: 'Money', about: 'Growth from a start amount plus monthly deposits.', keywords: 'goal compound invest', fields: const [Field('start', 'Starting amount', initial: '0'), Field('monthly', 'Monthly deposit'), Field('rate', 'Yearly return %', initial: '0'), Field('months', 'Months', initial: '12'), Field('goal', 'Goal (optional)', initial: '0')], compute: (i) {
    final start = i.num('start', min: 0), m = i.num('monthly', min: 0), rate = i.num('rate', min: 0), months = i.whole('months', min: 1, max: 1200), goal = i.num('goal', min: 0);
    final total = savingsGrowth(start, m, rate, months);
    return [('Balance', money(total)), ('You put in', money(start + m * months)), ('Growth', money(total - start - m * months)), if (goal > 0) ('Goal', total >= goal ? 'Reached' : '${money(goal - total)} short')];
  }, note: _estimate),
  Tool(id: 'debt', name: 'Debt payoff', category: 'Money', about: 'How long to clear a balance.', fields: const [Field('b', 'Balance'), Field('r', 'Yearly rate %'), Field('p', 'Monthly payment')], compute: (i) {
    final n = payoffMonths(i.positive('b'), i.num('r', min: 0), i.positive('p'));
    return [('Months to pay off', '$n'), ('About', '${n ~/ 12} years ${n % 12} months')];
  }, note: _estimate),
  Tool(id: 'net-worth', name: 'Net worth', category: 'Money', about: 'Assets minus debts.', fields: const [Field.area('a', 'Asset values, one per line'), Field.area('d', 'Debt values, one per line', initial: '0')], compute: (i) {
    double sum(String k) => parseNumberList(i.str(k).replaceAll(',', '')).fold(0.0, (a, b) => a + b);
    final a = sum('a'), d = sum('d');
    return [('Assets', money(a)), ('Debts', money(d)), ('Net worth', money(a - d))];
  }),
  Tool(id: 'wage', name: 'Salary, wage and overtime', category: 'Money', about: 'Convert hourly pay and add overtime.', keywords: 'hourly income', fields: const [Field('rate', 'Hourly rate'), Field('hours', 'Regular hours per week', initial: '40'), Field('ot', 'Overtime hours per week', initial: '0'), Field('x', 'Overtime multiplier', initial: '1.5')], compute: (i) {
    final w = i.num('rate', min: 0) * (i.num('hours', min: 0) + i.num('ot', min: 0) * i.num('x', min: 0));
    return [('Weekly', money(w)), ('Monthly', money(w * 52 / 12)), ('Yearly', money(w * 52))];
  }, note: 'Before tax and deductions, using 52 weeks a year.'),
  Tool(id: 'inflation', name: 'Inflation', category: 'Money', about: 'What a price becomes at a steady inflation rate.', fields: const [Field('a', 'Amount today'), Field('r', 'Yearly inflation %'), Field('t', 'Years')], compute: (i) {
    final a = i.num('a', min: 0), f = math.pow(1 + i.num('r', min: 0) / 100, i.num('t', min: 0));
    return [('Same goods will cost', money(a * f)), ("Today's amount will buy", money(a / f))];
  }, note: _estimate),
  Tool(id: 'budget', name: 'Budget planner', category: 'Money', about: 'Income against spending.', keywords: 'shopping subscription recurring expense', fields: const [Field('income', 'Monthly income'), Field.area('costs', 'One per line: name amount')], compute: (i) {
    final income = i.num('income', min: 0);
    var total = 0.0;
    for (final line in i.str('costs').split('\n').where((l) => l.trim().isNotEmpty)) {
      total += parseNumber(line.trim().split(RegExp(r'\s+')).last);
    }
    return [('Spending per month', money(total)), ('Spending per year', money(total * 12)), ('Left this month', money(income - total))];
  }),

  // ---- Time
  Tool(id: 'date-diff', name: 'Date difference', category: 'Time', about: 'Time between two dates.', fields: const [Field.text('a', 'Start (YYYY-MM-DD)'), Field.text('b', 'End (blank = today)')], compute: (i) {
    final a = parseDate(i.str('a')), b = i.date('b');
    final d = calendarDiff(a, b);
    return [('Days', fmt(daysBetween(a, b))), ('Calendar', '${d.years}y ${d.months}m ${d.days}d'), ('Weeks', fmt(daysBetween(a, b) / 7, 2)), ('Business days', fmt(businessDays(a, b)))];
  }, note: 'Business days are Monday to Friday; public holidays are not removed.'),
  Tool(id: 'date-add', name: 'Add or subtract days', category: 'Time', about: 'Find the date a number of days away.', keywords: 'calendar week number', fields: const [Field.text('a', 'Start (blank = today)'), Field('n', 'Days (negative to go back)')], compute: (i) {
    final d = i.date('a').add(Duration(days: i.whole('n', min: -100000, max: 100000)));
    const w = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return [('Date', isoDate(d)), ('Weekday', w[d.weekday - 1]), ('ISO week', '${isoWeek(d)}')];
  }),
  Tool(id: 'age', name: 'Age', category: 'Time', about: 'Exact age and next birthday.', fields: const [Field.text('dob', 'Date of birth (YYYY-MM-DD)')], compute: (i) {
    final dob = parseDate(i.str('dob')), today = i.date('today');
    final a = calendarDiff(dob, today);
    return [('Age', '${a.years} years ${a.months} months ${a.days} days'), ('Days lived', fmt(daysBetween(dob, today))), ('Days to birthday', fmt(daysBetween(today, nextAnniversary(dob, today))))];
  }, saveable: false),
  Tool(id: 'countdown-date', name: 'Event countdown', category: 'Time', about: 'Days until a birthday, anniversary or event.', keywords: 'trip christmas anniversary birthday', fields: const [Field.text('d', 'Event date (YYYY-MM-DD)'), Field.pick('r', 'Repeats', ['Once', 'Yearly'])], compute: (i) {
    final today = i.date('today');
    var d = parseDate(i.str('d'));
    if (i.str('r') == 'Yearly') d = nextAnniversary(d, today);
    final n = daysBetween(today, d);
    return [('Date', isoDate(d)), (n < 0 ? 'Days ago' : 'Days left', fmt(n.abs()))];
  }),
  Tool(id: 'hours', name: 'Work hours and sleep', category: 'Time', about: 'Duration between two clock times.', keywords: 'sleep duration shift flight', fields: const [Field.text('a', 'Start (24h HH:MM)', initial: '09:00'), Field.text('b', 'End', initial: '17:00'), Field('break', 'Break in minutes', initial: '0')], compute: (i) {
    final total = clockMinutes(i.str('a'), i.str('b')) - i.whole('break', max: 1440);
    if (total < 0) throw const FormatException('Break is longer than the period');
    return [('Duration', hm(total)), ('Decimal hours', fmt(total / 60, 2))];
  }),
  Tool(id: 'time-zone', name: 'Time offset converter', category: 'Time', about: 'Convert a clock time between UTC offsets.', keywords: 'world clock meeting planner zone', action: 'Convert', fields: const [Field.text('t', 'Time (HH:MM)', initial: '12:00'), Field('from', 'From UTC offset (hours)', initial: '1'), Field('to', 'To UTC offset (hours)', initial: '0')], compute: (i) {
    final from = i.num('from'), to = i.num('to');
    if (from.abs() > 14 || to.abs() > 14) throw const FormatException('Offsets run from -12 to +14');
    final total = clockMinutes('00:00', i.str('t')) + ((to - from) * 60).round();
    final m = total % 1440;
    return [('Time there', '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}'), ('Day', total < 0 ? 'Previous day' : total >= 1440 ? 'Next day' : 'Same day')];
  }, note: 'You enter the offsets. Daylight saving is not applied automatically.'),
  Tool(id: 'stopwatch', name: 'Stopwatch', category: 'Time', about: 'Stopwatch with laps.', screen: (_) => const StopwatchScreen()),
  Tool(id: 'timer', name: 'Countdown timer', category: 'Time', about: 'Count down from any number of minutes.', screen: (_) => const TimerScreen()),
  Tool(id: 'pomodoro', name: 'Focus and interval timer', category: 'Time', about: 'Alternate work and rest periods.', keywords: 'pomodoro study workout', screen: (_) => const TimerScreen(intervals: true)),

  // ---- Convert
  for (final set in unitSets)
    Tool(id: 'convert-${set.id}', name: '${set.name} converter', category: 'Convert', about: 'Convert between ${set.name.toLowerCase()} units.', keywords: 'convert ${set.units.keys.join(' ')}', action: 'Convert', fields: [Field('v', 'Value', initial: '1'), Field.pick('from', 'From', set.units.keys.toList()), Field.pick('to', 'To', set.units.keys.toList(), initial: set.units.keys.elementAt(1))], compute: (i) {
      return [(i.str('to'), fmt(convert(set, i.num('v'), i.str('from'), i.str('to')), 8))];
    }),
  Tool(id: 'convert-temperature', name: 'Temperature converter', category: 'Convert', about: 'Celsius, Fahrenheit and Kelvin.', action: 'Convert', fields: const [Field('v', 'Value', initial: '25'), Field.pick('from', 'From', temperatureUnits), Field.pick('to', 'To', temperatureUnits, initial: 'Fahrenheit')], compute: (i) => [(i.str('to'), fmt(convertTemperature(i.num('v'), i.str('from'), i.str('to')), 2))]),

  // ---- Text
  Tool(id: 'text-stats', name: 'Word and character counter', category: 'Text', about: 'Words, characters, sentences and reading time.', action: 'Count', fields: const [Field.area('t', 'Text')], saveable: false, compute: (i) {
    final s = textStats(i.str('t'));
    return [('Words', '${s.words}'), ('Characters', '${s.characters}'), ('Without spaces', '${s.noSpaces}'), ('Sentences', '${s.sentences}'), ('Lines', '${s.lines}'), ('Reading time', '${(s.readingSeconds / 60).ceil()} min')];
  }),
  Tool(id: 'text-case', name: 'Text case converter', category: 'Text', about: 'UPPER, lower, Title and Sentence case.', keywords: 'uppercase lowercase capital', action: 'Convert', fields: const [Field.area('t', 'Text')], saveable: false, compute: (i) {
    final t = i.str('t');
    return [('UPPERCASE', t.toUpperCase()), ('lowercase', t.toLowerCase()), ('Title Case', titleCase(t)), ('Sentence case', sentenceCase(t))];
  }),
  Tool(id: 'text-clean', name: 'Text cleaner', category: 'Text', about: 'Remove extra spaces, empty lines and duplicates.', keywords: 'duplicate lines', action: 'Clean', fields: const [Field.area('t', 'Text')], saveable: false, compute: (i) => [('Cleaned', cleanText(i.str('t'))), ('Duplicates removed', removeDuplicateLines(i.str('t')))]),
  Tool(id: 'find-replace', name: 'Find and replace', category: 'Text', about: 'Replace every match.', action: 'Replace', fields: const [Field.area('t', 'Text'), Field.text('f', 'Find'), Field.text('r', 'Replace with')], saveable: false, compute: (i) {
    if (i.str('f').isEmpty) throw const FormatException('Enter what to find');
    return [('Matches', '${i.str('f').allMatches(i.str('t')).length}'), ('Result', i.str('t').replaceAll(i.str('f'), i.str('r')))];
  }),
  Tool(id: 'text-diff', name: 'Text compare', category: 'Text', about: 'Lines that appear in only one of two texts.', keywords: 'diff', action: 'Compare', fields: const [Field.area('a', 'First text'), Field.area('b', 'Second text')], saveable: false, compute: (i) {
    final a = i.str('a').split('\n'), b = i.str('b').split('\n');
    final onlyA = a.where((l) => !b.contains(l)).join('\n'), onlyB = b.where((l) => !a.contains(l)).join('\n');
    return [('Identical', i.str('a') == i.str('b') ? 'Yes' : 'No'), ('Only in first', onlyA), ('Only in second', onlyB)];
  }, note: 'Compares whole lines; it does not track moved lines.'),
  Tool(id: 'morse', name: 'Morse converter', category: 'Text', about: 'Text to Morse and back.', action: 'Convert', fields: const [Field.area('t', 'Text or Morse'), Field.pick('m', 'Direction', ['To Morse', 'From Morse'])], compute: (i) => _textOut(i.str('m') == 'To Morse' ? toMorse(i.str('t')) : fromMorse(i.str('t')))),
  Tool(id: 'password', name: 'Password generator', category: 'Text', about: 'Strong random passwords made on your device.', action: 'Generate', fields: const [Field('n', 'Length', initial: '16'), Field.pick('s', 'Symbols', ['Yes', 'No'])], saveable: false, compute: (i) => [('Password', password(i.whole('n', min: 8, max: 128), symbols: i.str('s') == 'Yes'))]),

  // ---- Daily life
  Tool(id: 'todo', name: 'To-do list', category: 'Daily life', about: 'Tasks saved on your device.', keywords: 'reminder planner habit', screen: (_) => const ChecklistScreen(id: 'todo', title: 'To-do list')),
  Tool(id: 'shopping', name: 'Shopping list', category: 'Daily life', about: 'Tick items off as you shop.', screen: (_) => const ChecklistScreen(id: 'shopping', title: 'Shopping list')),
  Tool(id: 'packing', name: 'Packing list', category: 'Travel', about: 'Start from a template or build your own.', screen: (_) => const ChecklistScreen(id: 'packing', title: 'Packing list', template: ['Passport / ID', 'Phone charger', 'Toothbrush', 'Medication', 'Clothes', 'Cash and cards'])),
  Tool(id: 'cleaning', name: 'Cleaning schedule', category: 'Daily life', about: 'A reusable cleaning checklist.', screen: (_) => const ChecklistScreen(id: 'cleaning', title: 'Cleaning schedule', template: ['Sweep floors', 'Wash dishes', 'Laundry', 'Clean bathroom', 'Take out rubbish'])),
  Tool(id: 'notes', name: 'Quick notes', category: 'Daily life', about: 'A scratchpad that saves as you type.', screen: (_) => const NotesScreen()),
  Tool(id: 'decide', name: 'Decision picker', category: 'Daily life', about: 'Let chance choose, or get a yes/no.', keywords: 'random yes no choose', action: 'Pick', fields: const [Field.area('o', 'Options, one per line', initial: 'Yes\nNo')], compute: (i) {
    final o = i.str('o').split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (o.length < 2) throw const FormatException('Enter at least two options');
    return [('Picked', o[math.Random.secure().nextInt(o.length)])];
  }),
  Tool(id: 'recipe', name: 'Recipe scaling', category: 'Daily life', about: 'Scale an ingredient to a new number of servings.', keywords: 'meal portion', fields: const [Field('q', 'Quantity'), Field('from', 'Recipe serves', initial: '4'), Field('to', 'You need', initial: '6')], compute: (i) => [('Use', fmt(i.num('q', min: 0) * i.positive('to') / i.positive('from'), 2))]),

  // ---- Health
  Tool(id: 'bmi', name: 'BMI', category: 'Health', about: 'Body mass index for adults.', fields: const [Field('kg', 'Weight (kg)'), Field('cm', 'Height (cm)')], saveable: false, compute: (i) {
    final m = i.positive('cm') / 100, v = i.positive('kg') / (m * m);
    final band = v < 18.5 ? 'Underweight' : v < 25 ? 'Healthy range' : v < 30 ? 'Overweight' : 'Obesity';
    return [('BMI', fmt(v, 1)), ('WHO adult band', band)];
  }, note: '$_health BMI does not measure body fat and is not meant for children or pregnancy.'),
  Tool(id: 'bmr', name: 'BMR and daily energy', category: 'Health', about: 'Mifflin–St Jeor estimate for adults.', keywords: 'calorie', fields: const [Field.pick('sex', 'Sex used by the formula', ['Female', 'Male']), Field('age', 'Age'), Field('kg', 'Weight (kg)'), Field('cm', 'Height (cm)'), Field.pick('act', 'Activity', ['Sedentary', 'Light', 'Moderate', 'Active'])], saveable: false, compute: (i) {
    final bmr = 10 * i.positive('kg') + 6.25 * i.positive('cm') - 5 * i.whole('age', min: 18, max: 120) + (i.str('sex') == 'Male' ? 5 : -161);
    final f = switch (i.str('act')) { 'Light' => 1.375, 'Moderate' => 1.55, 'Active' => 1.725, _ => 1.2 };
    return [('Resting energy', '${fmt(bmr, 0)} kcal/day'), ('With activity', '${fmt(bmr * f, 0)} kcal/day')];
  }, note: _health),
  Tool(id: 'pace', name: 'Pace and speed', category: 'Health', about: 'Running or walking pace.', keywords: 'distance run', fields: const [Field('km', 'Distance (km)'), Field('min', 'Time (minutes)')], compute: (i) {
    final km = i.positive('km'), min = i.positive('min');
    final sec = (min * 60 / km).round();
    return [('Pace', '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')} per km'), ('Speed', '${fmt(km / min * 60, 2)} km/h')];
  }),
  Tool(id: 'water', name: 'Water intake', category: 'Health', about: 'A rough daily fluid guide.', fields: const [Field('kg', 'Weight (kg)')], saveable: false, compute: (i) => [('Rough guide', '${fmt(i.positive('kg') * 0.033, 1)} litres a day')], note: '$_health Needs vary with heat, activity and medical conditions; follow your clinician if advised otherwise.'),

  // ---- Travel
  Tool(id: 'fuel', name: 'Fuel cost', category: 'Travel', about: 'Fuel used and trip cost.', keywords: 'consumption travel budget', fields: const [Field('km', 'Distance (km)'), Field('l', 'Litres per 100 km'), Field('price', 'Price per litre')], compute: (i) {
    final used = i.num('km', min: 0) * i.num('l', min: 0) / 100;
    return [('Fuel needed', '${fmt(used, 2)} L'), ('Cost', money(used * i.num('price', min: 0)))];
  }),
  Tool(id: 'trip-budget', name: 'Travel budget', category: 'Travel', about: 'Total cost of a trip.', fields: const [Field('days', 'Days'), Field('daily', 'Spend per day'), Field('fixed', 'Tickets and fixed costs', initial: '0'), Field('people', 'People', initial: '1')], compute: (i) {
    final each = i.num('days', min: 0) * i.num('daily', min: 0) + i.num('fixed', min: 0);
    return [('Per person', money(each)), ('Group total', money(each * i.whole('people', min: 1, max: 1000)))];
  }),

  // ---- Developer
  Tool(id: 'json', name: 'JSON formatter', category: 'Developer', about: 'Validate and pretty-print JSON.', action: 'Format', fields: const [Field.area('t', 'JSON')], saveable: false, compute: (i) => _textOut(prettyJson(i.str('t')))),
  Tool(id: 'base64', name: 'Base64', category: 'Developer', about: 'Encode or decode Base64 (UTF-8).', action: 'Convert', fields: const [Field.area('t', 'Input'), Field.pick('m', 'Direction', ['Encode', 'Decode'])], saveable: false, compute: (i) => _textOut(i.str('m') == 'Encode' ? base64Encode(utf8.encode(i.str('t'))) : utf8.decode(base64Decode(base64.normalize(i.str('t').trim()))))),
  Tool(id: 'url', name: 'URL encoder', category: 'Developer', about: 'Encode or decode URL components.', action: 'Convert', fields: const [Field.area('t', 'Input'), Field.pick('m', 'Direction', ['Encode', 'Decode'])], saveable: false, compute: (i) {
    if (i.str('m') == 'Encode') return _textOut(Uri.encodeComponent(i.str('t')));
    try {
      return _textOut(Uri.decodeComponent(i.str('t')));
    } on ArgumentError {
      throw const FormatException('Not valid URL encoding');
    }
  }),
  Tool(id: 'uuid', name: 'UUID generator', category: 'Developer', about: 'Random version 4 UUIDs.', action: 'Generate', compute: (i) => [('UUID', uuidV4()), ('Another', uuidV4())]),
  Tool(id: 'regex', name: 'Regex tester', category: 'Developer', about: 'List the matches of a pattern.', action: 'Test', fields: const [Field.text('p', 'Pattern'), Field.area('t', 'Text')], saveable: false, compute: (i) {
    final m = RegExp(i.str('p'), multiLine: true).allMatches(i.str('t')).take(100).map((m) => m[0]).toList();
    return [('Matches', '${m.length}'), ('Found', m.join('\n'))];
  }),
  Tool(id: 'color', name: 'Colour converter', category: 'Developer', about: 'HEX to RGB and matching shades.', keywords: 'color palette hex rgb', action: 'Convert', fields: const [Field.text('h', 'HEX colour', initial: '#7138C8')], compute: (i) {
    final s = i.str('h').trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(s)) throw const FormatException('Use 6 hex digits');
    final c = [for (var k = 0; k < 6; k += 2) int.parse(s.substring(k, k + 2), radix: 16)];
    String hex(List<int> v) => '#${v.map((e) => e.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
    return [('RGB', c.join(', ')), ('Lighter', hex([for (final v in c) v + (255 - v) ~/ 3])), ('Darker', hex([for (final v in c) v * 2 ~/ 3])), ('Complement', hex([for (final v in c) 255 - v]))];
  }),
  Tool(id: 'timestamp', name: 'Timestamp converter', category: 'Developer', about: 'Unix seconds to date and back.', keywords: 'epoch unix', action: 'Convert', fields: const [Field.text('t', 'Unix seconds or ISO date (blank = now)')], compute: (i) {
    final t = i.str('t').trim();
    final n = int.tryParse(t);
    if (n != null && n.abs() > 253402300799) throw const FormatException('Use seconds, not milliseconds');
    final d = t.isEmpty ? DateTime.now() : n != null ? DateTime.fromMillisecondsSinceEpoch(n * 1000, isUtc: true) : DateTime.parse(t);
    return [('Unix seconds', '${d.millisecondsSinceEpoch ~/ 1000}'), ('UTC', d.toUtc().toIso8601String()), ('Local', d.toLocal().toString())];
  }),
  Tool(id: 'expression', name: 'Expression check', category: 'Developer', about: 'Evaluate a one-line expression.', fields: const [Field.text('e', 'Expression', initial: '(2+3)*4')], compute: (i) => [('Value', fmt(Expression.evaluate(i.str('e'))))]),

  // ---- Games
  Tool(id: 'quick-maths', name: 'Quick maths', category: 'Games', about: 'As many sums as you can in 60 seconds.', keywords: 'multiplication practice mental', screen: (_) => const QuickMathsScreen()),
  Tool(id: 'memory', name: 'Memory match', category: 'Games', about: 'Find all the pairs.', screen: (_) => const MemoryScreen()),
  Tool(id: 'reaction', name: 'Reaction test', category: 'Games', about: 'Tap the moment the colour changes.', screen: (_) => const ReactionScreen()),
];

Tool? toolById(String id) {
  for (final t in tools) {
    if (t.id == id) return t;
  }
  return null;
}
