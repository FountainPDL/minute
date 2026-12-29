import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import '../engine/expression.dart';
import '../engine/format.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _input = TextEditingController();
  String _result = '';
  bool _degrees = true;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _press(String k) {
    if (k == 'C') {
      _input.clear();
      setState(() => _result = '');
    } else if (k == '⌫') {
      final t = _input.text;
      if (t.isNotEmpty) _input.text = t.substring(0, t.length - 1);
    } else if (k == '=') {
      _equals();
    } else {
      _input.text += const ['sin', 'cos', 'tan', 'log', 'ln', '√'].contains(k) ? '$k(' : k;
    }
  }

  void _equals() {
    final expression = _input.text;
    try {
      final r = fmt(Expression.evaluate(expression, degrees: _degrees), 10);
      setState(() => _result = r);
      final store = StoreScope.of(context);
      store.useful();
      store.award('first-action', 10, 'First useful action');
    } on FormatException catch (e) {
      setState(() => _result = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      'sin', 'cos', 'tan', 'log', 'ln',
      '√', '^', '!', 'π', 'e',
      'C', '(', ')', '%', '⌫',
      '7', '8', '9', '÷', 'x²',
      '4', '5', '6', '×', '00',
      '1', '2', '3', '−', '.',
      '0', '+', '=',
    ];
    final theme = Theme.of(context);
    return Page(children: [
      TextField(
        controller: _input,
        onSubmitted: (_) => _equals(),
        textAlign: TextAlign.end,
        style: theme.textTheme.headlineSmall,
        decoration: const InputDecoration(labelText: 'Expression'),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SelectableText(_result, textAlign: TextAlign.end, style: theme.textTheme.displaySmall),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        ChoiceChip(
          label: Text(_degrees ? 'Degrees' : 'Radians'),
          selected: _degrees,
          onSelected: (_) => setState(() => _degrees = !_degrees),
        ),
        IconButton(tooltip: 'Copy result', icon: const Icon(Icons.copy), onPressed: () => copyText(context, _result)),
      ]),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 5,
        childAspectRatio: 1.35,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (final k in keys)
            FilledButton.tonal(
              style: FilledButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => _press(k == 'x²' ? '^2' : k),
              child: Text(k, style: theme.textTheme.titleLarge),
            ),
        ],
      ),
    ]);
  }
}
