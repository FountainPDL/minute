import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import '../engine/daily.dart';
import '../engine/intent.dart';
import '../engine/progress.dart';
import '../tools/catalog.dart';
import '../tools/model.dart';
import 'tool_screen.dart';

class ToolTile extends StatelessWidget {
  const ToolTile(this.tool, {super.key});
  final Tool tool;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(tool.name),
          subtitle: Text(tool.about),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openTool(context, tool),
        ),
      );
}

/// Search box plus results, shared by Home and Tools.
class SearchResults extends StatelessWidget {
  const SearchResults(this.query, {super.key});
  final String query;

  @override
  Widget build(BuildContext context) {
    final intent = understand(query, DateTime.now());
    final direct = intent == null ? null : toolById(intent.toolId);
    final found = tools.where((t) => t.matches(query)).toList();
    return Column(children: [
      if (intent != null && direct != null)
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: ListTile(
            title: Text(intent.answer, style: Theme.of(context).textTheme.headlineSmall),
            subtitle: Text(direct.name),
            onTap: () => openTool(context, direct),
          ),
        ),
      for (final t in found) ToolTile(t),
      if (found.isEmpty && direct == null) const Padding(padding: EdgeInsets.all(24), child: Text('No matching tool. Try a shorter word.')),
    ]);
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onDaily});
  final VoidCallback onDaily;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const homeSections = {
  'daily': 'Daily Drop',
  'favorites': 'Favourites',
  'recents': 'Recently used',
  'suggested': 'Try these',
};

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';

  List<Widget> _toolSection(String title, Iterable<String> ids) {
    final list = ids.map(toolById).whereType<Tool>().toList();
    if (list.isEmpty) return const [];
    return [Heading(title), for (final t in list) ToolTile(t)];
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hour = DateTime.now().hour;
    final hello = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final drop = dailyDrop(DateTime.now(), level: store.difficulty);
    final done = drop.where((c) => store.answers.containsKey(c.id)).length;
    bool show(String id) => !store.hidden.contains(id);
    // A different suggestion set each day.
    final suggested = [for (var i = 0; i < 4; i++) tools[(DateTime.now().day * 7 + i * 13) % tools.length].id];
    return Page(children: [
      Text(store.name.isEmpty ? hello : '$hello, ${store.name}', style: Theme.of(context).textTheme.headlineMedium),
      Text('Level ${store.level} · ${store.xp} XP · ${store.streak}-day streak'),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        semanticsLabel: 'Progress to next level',
        value: (store.xp - xpForLevel(store.level)) / (xpForLevel(store.level + 1) - xpForLevel(store.level)),
      ),
      const SizedBox(height: 16),
      TextField(
        onChanged: (v) => setState(() => _query = v.trim()),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search, or ask: 25% of 800'),
      ),
      if (_query.isNotEmpty)
        SearchResults(_query)
      else ...[
        if (show('daily')) ...[
          const Heading('Daily Drop'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bolt),
              title: Text(done == drop.length ? 'Done for today' : '$done of ${drop.length} completed'),
              subtitle: const Text('Five short challenges'),
              trailing: const Icon(Icons.chevron_right),
              onTap: widget.onDaily,
            ),
          ),
        ],
        if (show('favorites')) ..._toolSection('Favourites', store.favorites),
        if (show('recents')) ..._toolSection('Recently used', store.recents.take(4)),
        if (show('suggested')) ..._toolSection('Try these', suggested),
      ],
    ]);
  }
}

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) => Page(children: [
        TextField(
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: 'Search ${tools.length} tools (all work offline)'),
        ),
        const SizedBox(height: 8),
        if (_query.isNotEmpty)
          SearchResults(_query)
        else ...[
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final c in categories)
              FilterChip(
                label: Text(c),
                selected: _category == c,
                onSelected: (on) => setState(() => _category = on ? c : null),
              ),
          ]),
          for (final c in categories)
            if (_category == null || _category == c) ...[
              Heading(c),
              for (final t in tools.where((t) => t.category == c)) ToolTile(t),
            ],
        ],
      ]);
}
