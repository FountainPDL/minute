import 'dart:math' as math;

/// Small recursive-descent evaluator: + - * / % ^ ! ( ) pi e and functions.
class Expression {
  Expression._(this._s, this.degrees);
  final String _s;
  final bool degrees;
  int _i = 0;

  static double evaluate(String input, {bool degrees = true}) {
    final s = input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', 'pi')
        .replaceAll('√', 'sqrt')
        .replaceAll(' ', '')
        .toLowerCase();
    if (s.isEmpty) throw const FormatException('Enter an expression');
    if (s.length > 200) throw const FormatException('Expression is too long');
    final p = Expression._(s, degrees);
    final v = p._sum();
    if (p._i != s.length) throw const FormatException('Invalid expression');
    if (v.isNaN || v.isInfinite) {
      throw const FormatException('Result is undefined');
    }
    return v;
  }

  bool _eat(String t) {
    if (_s.startsWith(t, _i)) {
      _i += t.length;
      return true;
    }
    return false;
  }

  double _sum() {
    var v = _product();
    while (true) {
      if (_eat('+')) {
        v += _product();
      } else if (_eat('-')) {
        v -= _product();
      } else {
        return v;
      }
    }
  }

  double _product() {
    var v = _unary();
    while (true) {
      if (_eat('*')) {
        v *= _unary();
      } else if (_eat('/')) {
        final d = _unary();
        if (d == 0) throw const FormatException('Cannot divide by zero');
        v /= d;
      } else if (_i < _s.length && RegExp(r'[(a-z]').hasMatch(_s[_i])) {
        v *= _unary(); // implicit multiplication, e.g. 2pi or 3(4)
      } else {
        return v;
      }
    }
  }

  double _unary() {
    if (_eat('-')) return -_unary();
    if (_eat('+')) return _unary();
    return _power();
  }

  double _power() {
    final base = _postfix();
    if (_eat('^')) return math.pow(base, _unary()).toDouble();
    return base;
  }

  double _postfix() {
    var v = _atom();
    while (true) {
      if (_eat('%')) {
        v /= 100;
      } else if (_eat('!')) {
        v = _factorial(v);
      } else {
        return v;
      }
    }
  }

  double _factorial(double n) {
    if (n < 0 || n != n.roundToDouble() || n > 170) {
      throw const FormatException('Factorial needs a whole number 0 to 170');
    }
    var r = 1.0;
    for (var i = 2; i <= n; i++) {
      r *= i;
    }
    return r;
  }

  double _atom() {
    if (_eat('(')) {
      final v = _sum();
      if (!_eat(')')) throw const FormatException('Missing )');
      return v;
    }
    if (_eat('pi')) return math.pi;
    const names = ['sqrt', 'sin', 'cos', 'tan', 'log', 'ln', 'abs'];
    for (final name in names) {
      // Bracketed arguments bind first, so sin(30)^2 means (sin 30)².
      if (_eat(name)) {
        return _apply(name, _s.startsWith('(', _i) ? _atom() : _unary());
      }
    }
    if (_eat('e')) return math.e;
    final m = RegExp(r'\d+(\.\d*)?|\.\d+').matchAsPrefix(_s, _i);
    if (m == null) throw const FormatException('Invalid expression');
    _i = m.end;
    return double.parse(m[0]!);
  }

  double _apply(String name, double x) {
    final a = degrees ? x * math.pi / 180 : x;
    return switch (name) {
      'sqrt' => math.sqrt(x),
      'sin' => _clean(math.sin(a)),
      'cos' => _clean(math.cos(a)),
      'tan' => _clean(math.tan(a)),
      'log' => math.log(x) / math.ln10,
      'ln' => math.log(x),
      _ => x.abs(),
    };
  }

  double _clean(double v) => v.abs() < 1e-12 ? 0 : v;
}
