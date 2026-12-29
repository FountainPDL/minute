/// Deterministic Daily Drop generator. The same date and difficulty give the
/// same set on every platform. Bump [dropVersion] when the rules change.
const dropVersion = 1;

/// Park-Miller generator: products stay below 2^53, so web matches native.
class Seeded {
  Seeded(int seed) : _s = seed % 2147483646 + 1;
  int _s;
  int next(int max) {
    _s = (_s * 48271) % 2147483647;
    return _s % max;
  }

  int range(int lo, int hi) => lo + next(hi - lo + 1);

  List<T> shuffled<T>(List<T> items) {
    final out = [...items];
    for (var i = out.length - 1; i > 0; i--) {
      final j = next(i + 1);
      final t = out[i];
      out[i] = out[j];
      out[j] = t;
    }
    return out;
  }
}

class Challenge {
  const Challenge(this.id, this.kind, this.prompt, this.answer, {this.options = const [], this.explain = ''});
  final String id;
  final String kind;
  final String prompt;
  final String answer;
  final List<String> options;
  final String explain;

  bool check(String input) =>
      input.trim().toLowerCase().replaceAll(',', '') == answer.toLowerCase();
}

const _facts = [
  ('A leap year divisible by 100 is skipped unless it is also divisible by 400. Was 2000 a leap year?', 'Yes', '2000 is divisible by 400.'),
  ('One kilometre is longer than one mile. True?', 'No', 'A mile is about 1.609 km.'),
  ('Water is densest at about 4 °C. True?', 'Yes', 'That is why ice floats and lakes freeze from the top.'),
  ('Sound travels faster in water than in air. True?', 'Yes', 'Roughly four times faster.'),
  ('Is 1 a prime number?', 'No', 'A prime has exactly two positive divisors.'),
  ('Does light from the Sun take about eight minutes to reach Earth?', 'Yes', 'About 8 minutes 20 seconds.'),
  ('Is a byte made of 10 bits?', 'No', 'A byte is 8 bits.'),
  ('Is -40 the same temperature in Celsius and Fahrenheit?', 'Yes', 'The two scales cross at -40.'),
  ('Is the Pacific the largest ocean?', 'Yes', 'It is larger than all land combined.'),
  ('Do all months have at least 28 days?', 'Yes', 'February is the shortest.'),
];

const _words = [
  'planet', 'bridge', 'candle', 'garden', 'rocket', 'silver', 'window',
  'market', 'island', 'orange', 'pencil', 'thunder', 'kitchen', 'journey',
  'blanket', 'diamond', 'library', 'harvest', 'compass', 'lantern',
];

/// [level] is 0 (Beginner) to 4 (Expert).
List<Challenge> dailyDrop(DateTime day, {int level = 1}) {
  final key = day.year * 10000 + day.month * 100 + day.day;
  final r = Seeded(key * 10 + level + dropVersion * 7919);
  final id = 'v$dropVersion-$key-$level';

  // Quick: percentages that always give a whole number.
  final pct = [10, 20, 25, 50, 5, 15, 30, 40, 75][r.next(3 + level + 2)];
  final base = r.range(1, 5 + level * 10) * 20;
  final quick = Challenge('$id-quick', 'Quick Challenge', 'What is $pct% of $base?',
      '${pct * base ~/ 100}', explain: '$base × $pct ÷ 100');

  // Brain: arithmetic sequence, growing gaps at higher levels.
  var value = r.range(1, 9);
  var step = r.range(2, 3 + level * 2);
  final grow = level >= 2 ? r.range(1, level) : 0;
  final seq = <int>[];
  for (var i = 0; i < 6; i++) {
    seq.add(value);
    value += step;
    step += grow;
  }
  final brain = Challenge('$id-brain', 'Brain Challenge',
      'What comes next? ${seq.take(5).join(', ')}, …', '${seq[5]}',
      explain: grow == 0 ? 'Add the same amount each time.' : 'The gap grows by $grow each time.');

  // Everyday: which pack is cheaper per item?
  final unitA = r.range(20, 60);
  var unitB = r.range(20, 60);
  if (unitB == unitA) unitB++;
  final na = r.range(2, 4 + level);
  final nb = na + r.range(1, 4);
  final everyday = Challenge(
      '$id-everyday',
      'Everyday Challenge',
      'Pack A: $na items for ${na * unitA}. Pack B: $nb items for ${nb * unitB}. Which costs less per item?',
      unitA < unitB ? 'Pack A' : 'Pack B',
      options: const ['Pack A', 'Pack B'],
      explain: 'A is $unitA each, B is $unitB each.');

  final f = _facts[r.next(_facts.length)];
  final knowledge = Challenge('$id-know', 'Knowledge Drop', f.$1, f.$2,
      options: const ['Yes', 'No'], explain: f.$3);

  final word = _words[r.next(_words.length)];
  var letters = r.shuffled(word.split('')).join();
  if (letters == word) letters = word.split('').reversed.join();
  final creative = Challenge('$id-word', 'Creative Challenge',
      'Unscramble this word: ${letters.toUpperCase()} (starts with ${word[0].toUpperCase()})', word);

  return [quick, brain, everyday, knowledge, creative];
}
