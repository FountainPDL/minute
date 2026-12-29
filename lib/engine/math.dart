import 'dart:math' as math;

int gcd(int a, int b) {
  a = a.abs();
  b = b.abs();
  while (b != 0) {
    final t = a % b;
    a = b;
    b = t;
  }
  return a;
}

int lcm(int a, int b) => (a == 0 || b == 0) ? 0 : (a ~/ gcd(a, b) * b).abs();

bool isPrime(int n) {
  if (n < 2) return false;
  if (n < 4) return true;
  if (n % 2 == 0) return false;
  for (var i = 3; i * i <= n; i += 2) {
    if (n % i == 0) return false;
  }
  return true;
}

double mean(List<double> x) => x.reduce((a, b) => a + b) / x.length;

double median(List<double> x) {
  final s = [...x]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

/// All most frequent values; empty when every value appears once.
List<double> modes(List<double> x) {
  final counts = <double, int>{};
  for (final v in x) {
    counts[v] = (counts[v] ?? 0) + 1;
  }
  final top = counts.values.reduce(math.max);
  if (top < 2) return [];
  return [
    for (final e in counts.entries)
      if (e.value == top) e.key,
  ];
}

/// Population standard deviation.
double stdDev(List<double> x) {
  final m = mean(x);
  return math.sqrt(mean([for (final v in x) (v - m) * (v - m)]));
}
