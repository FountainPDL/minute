import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';

class QuickMathsScreen extends StatefulWidget {
  const QuickMathsScreen({super.key});

  @override
  State<QuickMathsScreen> createState() => _QuickMathsScreenState();
}

class _QuickMathsScreenState extends State<QuickMathsScreen> {
  final _r = Random();
  final _input = TextEditingController();
  Timer? _timer;
  int _left = 0, _score = 0, _a = 0, _b = 0;
  String _op = '+';

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    super.dispose();
  }

  int get _answer => switch (_op) { '+' => _a + _b, '−' => _a - _b, _ => _a * _b };

  void _next() {
    _op = ['+', '−', '×'][_r.nextInt(3)];
    final max = _op == '×' ? 12 : 60;
    _a = 2 + _r.nextInt(max);
    _b = 2 + _r.nextInt(max);
    if (_op == '−' && _b > _a) {
      final t = _a;
      _a = _b;
      _b = t;
    }
    _input.clear();
  }

  void _start() {
    setState(() {
      _left = 60;
      _score = 0;
      _next();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left > 0) return;
      t.cancel();
      final store = StoreScope.of(context);
      store.useful();
      if (_score > 0) {
        store.award('quick-maths-${store.today}', 10, 'Quick maths');
        if (store.submitRecord('quick-maths', _score)) toast(context, 'New best: $_score');
      }
    });
  }

  void _check(String v) {
    if (_left > 0 && int.tryParse(v) == _answer) {
      setState(() {
        _score++;
        _next();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displayMedium;
    final best = StoreScope.of(context).record('quick-maths');
    return Page(children: [
      Text('Score $_score · ${_left}s left · best ${best ?? '—'}', textAlign: TextAlign.center),
      const SizedBox(height: 24),
      if (_left > 0) ...[
        Text('$_a $_op $_b', textAlign: TextAlign.center, style: style),
        const SizedBox(height: 16),
        TextField(
          controller: _input,
          autofocus: true,
          onChanged: _check,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: style,
          decoration: const InputDecoration(labelText: 'Answer'),
        ),
      ] else
        FilledButton(onPressed: _start, child: const Text('Start 60-second round')),
    ]);
  }
}

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  static const _icons = [
    Icons.star, Icons.favorite, Icons.bolt, Icons.water_drop,
    Icons.eco, Icons.pets, Icons.music_note, Icons.anchor,
  ];
  late List<int> _cards;
  final _open = <int>[];
  final _found = <int>{};
  int _moves = 0;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _deal() {
    _hide?.cancel();
    _cards = [for (var i = 0; i < 16; i++) i ~/ 2]..shuffle();
    _open.clear();
    _found.clear();
    _moves = 0;
  }

  void _tap(int i) {
    if (_open.length == 2 || _open.contains(i) || _found.contains(i)) return;
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    _moves++;
    if (_cards[_open[0]] == _cards[_open[1]]) {
      setState(() {
        _found.addAll(_open);
        _open.clear();
      });
      if (_found.length == _cards.length) {
        final store = StoreScope.of(context);
        store.useful();
        store.award('memory-${store.today}', 10, 'Memory match');
        store.submitRecord('memory', _moves, lowerIsBetter: true);
        toast(context, 'Solved in $_moves moves');
      }
    } else {
      _hide = Timer(const Duration(milliseconds: 800), () => setState(_open.clear));
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = StoreScope.of(context).record('memory');
    return Page(children: [
      Text('Moves $_moves · best ${best ?? '—'}', textAlign: TextAlign.center),
      const SizedBox(height: 12),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (var i = 0; i < _cards.length; i++)
            FilledButton.tonal(
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () => _tap(i),
              child: _open.contains(i) || _found.contains(i)
                  ? Icon(_icons[_cards[i]], size: 32, semanticLabel: 'Symbol ${_cards[i] + 1}')
                  : const Text('?', style: TextStyle(fontSize: 24)),
            ),
        ],
      ),
      TextButton(onPressed: () => setState(_deal), child: const Text('New game')),
    ]);
  }
}

class ReactionScreen extends StatefulWidget {
  const ReactionScreen({super.key});

  @override
  State<ReactionScreen> createState() => _ReactionScreenState();
}

class _ReactionScreenState extends State<ReactionScreen> {
  final _watch = Stopwatch();
  Timer? _wait;
  bool _waiting = false, _go = false;
  String _message = 'Tap to start';

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _tap() {
    if (_go) {
      final ms = _watch.elapsedMilliseconds;
      final store = StoreScope.of(context);
      store.useful();
      final best = store.submitRecord('reaction', ms, lowerIsBetter: true);
      setState(() {
        _go = false;
        _message = '$ms ms${best ? ' · new best' : ''}\nTap to try again';
      });
    } else if (_waiting) {
      _wait?.cancel();
      setState(() {
        _waiting = false;
        _message = 'Too soon. Tap to try again';
      });
    } else {
      setState(() {
        _waiting = true;
        _message = 'Wait for “NOW”…';
      });
      _wait = Timer(Duration(milliseconds: 1200 + Random().nextInt(2800)), () {
        _watch
          ..reset()
          ..start();
        setState(() {
          _waiting = false;
          _go = true;
          _message = 'NOW';
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox.expand(
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _go ? scheme.tertiary : scheme.primaryContainer,
            foregroundColor: _go ? scheme.onTertiary : scheme.onPrimaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: _tap,
          child: Text(_message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28)),
        ),
      ),
    );
  }
}
