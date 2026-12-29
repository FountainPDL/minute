import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import '../engine/daily.dart';

const difficultyNames = ['Beginner', 'Easy', 'Intermediate', 'Advanced', 'Expert'];

class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final drop = dailyDrop(DateTime.now(), level: store.difficulty);
    final done = drop.where((c) => store.answers.containsKey(c.id)).length;
    return Page(children: [
      Text('Daily Drop · ${store.today}', style: Theme.of(context).textTheme.headlineSmall),
      Text('$done of ${drop.length} completed. Skip anything you like.'),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: done / drop.length, semanticsLabel: 'Daily Drop progress'),
      for (final c in drop) ChallengeCard(key: ValueKey(c.id), challenge: c, all: drop),
    ]);
  }
}

class ChallengeCard extends StatefulWidget {
  const ChallengeCard({super.key, required this.challenge, required this.all});
  final Challenge challenge;
  final List<Challenge> all;

  @override
  State<ChallengeCard> createState() => _ChallengeCardState();
}

class _ChallengeCardState extends State<ChallengeCard> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit(String value) {
    if (value.trim().isEmpty) return;
    final store = StoreScope.of(context);
    final c = widget.challenge;
    final day = store.today;
    // XP is keyed by day and type, so changing difficulty cannot earn it twice.
    final slot = '$day-${c.kind}';
    final correct = c.check(value);
    store.answer(c.id, correct);
    store.award('done-$slot', 10, c.kind);
    if (correct) store.award('right-$slot', 10, 'Correct answer');
    if (widget.all.every((x) => store.answers.containsKey(x.id))) {
      if (store.award('drop-$day', 25, 'Daily Drop complete')) {
        toast(context, 'Daily Drop complete! +25 XP');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.challenge;
    final result = StoreScope.of(context).answers[c.id] as bool?;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(c.kind, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(c.prompt, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (result != null)
            Row(children: [
              Icon(result ? Icons.check_circle : Icons.cancel, color: result ? Colors.green : theme.colorScheme.error),
              const SizedBox(width: 8),
              Expanded(child: Text('${result ? 'Correct' : 'Not quite. Answer: ${c.answer}'}. ${c.explain}')),
            ])
          else if (c.options.isNotEmpty)
            Wrap(spacing: 8, children: [
              for (final o in c.options) FilledButton.tonal(onPressed: () => _submit(o), child: Text(o)),
            ])
          else
            TextField(
              controller: _input,
              onSubmitted: _submit,
              decoration: InputDecoration(
                labelText: 'Your answer',
                suffixIcon: IconButton(tooltip: 'Submit', icon: const Icon(Icons.send), onPressed: () => _submit(_input.text)),
              ),
            ),
        ]),
      ),
    );
  }
}
