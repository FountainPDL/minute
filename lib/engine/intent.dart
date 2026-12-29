import 'dates.dart';
import 'expression.dart';
import 'format.dart';
import 'units.dart';

class Intent {
  const Intent(this.toolId, this.answer);
  final String toolId;
  final String answer;
}

const _aliases = {
  'm': 'metre', 'meter': 'metre', 'meters': 'metre', 'metres': 'metre',
  'km': 'kilometre', 'kilometers': 'kilometre', 'cm': 'centimetre',
  'centimeters': 'centimetre', 'mm': 'millimetre', 'feet': 'foot', 'ft': 'foot',
  'inches': 'inch', 'in': 'inch', 'miles': 'mile', 'kg': 'kilogram',
  'kilograms': 'kilogram', 'g': 'gram', 'lb': 'pound', 'lbs': 'pound',
  'pounds': 'pound', 'oz': 'ounce', 'litres': 'litre', 'liters': 'litre',
  'liter': 'litre', 'ml': 'millilitre', 'cups': 'US cup',
};

String _unit(String s) =>
    _aliases[s] ?? (s.endsWith('s') ? s.substring(0, s.length - 1) : s);

/// Turns a natural question into a direct answer and the tool that owns it.
Intent? understand(String query, DateTime now) {
  final q = query.toLowerCase().trim().replaceAll(RegExp(r'[?]+$'), '');
  if (q.isEmpty) return null;
  const n = r'(\d+(?:\.\d+)?)';

  var m = RegExp('$n\\s*(?:%|percent)\\s*of\\s*$n').firstMatch(q);
  if (m != null) {
    final v = double.parse(m[1]!) * double.parse(m[2]!) / 100;
    return Intent('percentage', fmt(v));
  }
  m = RegExp('split\\s+$n.*?(?:between|among|by)\\s+(\\d+)').firstMatch(q);
  if (m != null && int.parse(m[2]!) > 0) {
    final v = double.parse(m[1]!) / int.parse(m[2]!);
    return Intent('tip', '${money(v)} each');
  }
  m = RegExp('$n\\s*([a-z]+)\\s+(?:to|in|into)\\s+([a-z]+)').firstMatch(q);
  if (m != null) {
    final from = _unit(m[2]!), to = _unit(m[3]!);
    for (final set in unitSets) {
      if (set.units.containsKey(from) && set.units.containsKey(to)) {
        final v = convert(set, double.parse(m[1]!), from, to);
        return Intent('convert-${set.id}', '${fmt(v)} $to');
      }
    }
  }
  if (q.contains('days until christmas') || q.contains('days to christmas')) {
    final next = nextAnniversary(DateTime.utc(2000, 12, 25), now);
    return Intent('countdown-date', '${daysBetween(now, next)} days');
  }
  if (RegExp(r'^[\d\s.+\-*/^()×÷%!]+$').hasMatch(q) && RegExp(r'[+\-*/^×÷!]').hasMatch(q)) {
    try {
      return Intent('calculator', fmt(Expression.evaluate(q)));
    } on FormatException {
      return null;
    }
  }
  return null;
}
