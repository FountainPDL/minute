import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import '../engine/progress.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final answers = store.answers.values;
    final achievements = [
      ('First step', 'Complete one useful action', store.actions >= 1),
      ('Regular', 'Complete 50 useful actions', store.actions >= 50),
      ('Getting going', 'Earn 100 XP', store.xp >= 100),
      ('Three in a row', 'Keep a 3-day streak', store.streak >= 3),
      ('Full week', 'Keep a 7-day streak', store.streak >= 7),
      ('Collector', 'Favourite 5 tools', store.favorites.length >= 5),
      ('Sharp', 'Answer 25 challenges correctly', answers.where((v) => v == true).length >= 25),
    ];
    return Page(children: [
      Text('Level ${store.level}', style: Theme.of(context).textTheme.displaySmall),
      Text('${store.xp} XP · ${xpForLevel(store.level + 1) - store.xp} to level ${store.level + 1}'),
      const Heading('Statistics'),
      for (final s in [
        ('Current streak', '${store.streak} days'),
        ('Active days', '${store.activeDays.length}'),
        ('Useful actions', '${store.actions}'),
        ('Challenges answered', '${answers.length}'),
        ('Quick maths best', '${store.record('quick-maths') ?? '—'}'),
        ('Reaction best (ms)', '${store.record('reaction') ?? '—'}'),
        ('Memory best (moves)', '${store.record('memory') ?? '—'}'),
      ])
        ListTile(dense: true, title: Text(s.$1), trailing: Text(s.$2)),
      const Heading('Achievements'),
      for (final a in achievements)
        ListTile(
          leading: Icon(a.$3 ? Icons.emoji_events : Icons.lock_outline),
          title: Text(a.$1),
          subtitle: Text(a.$2),
          trailing: Text(a.$3 ? 'Unlocked' : 'Locked'),
        ),
      if (store.history.isNotEmpty) ...[
        const Heading('Saved results'),
        for (final h in store.history)
          Card(
            child: ListTile(
              title: Text('${h['tool']} · ${h['at']}'),
              subtitle: Text(h['text'] as String),
              trailing: IconButton(tooltip: 'Copy', icon: const Icon(Icons.copy), onPressed: () => copyText(context, h['text'] as String)),
            ),
          ),
        TextButton(onPressed: store.clearHistory, child: const Text('Clear saved results')),
      ],
    ]);
  }
}
