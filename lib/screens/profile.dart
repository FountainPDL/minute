import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import 'daily.dart';
import 'home.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  Future<void> _erase(Store store) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text('This removes favourites, notes, lists, history and progress from this device. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await store.erase();
      _name?.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final name = _name ??= TextEditingController(text: store.name);
    return Page(children: [
      TextField(controller: name, onChanged: (v) => store.name = v, decoration: const InputDecoration(labelText: 'Display name (optional)')),
      const Heading('Appearance'),
      SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: ThemeMode.system, label: Text('System')),
          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
        ],
        selected: {store.theme},
        onSelectionChanged: (s) => store.theme = s.first,
      ),
      const Heading('Daily Drop difficulty'),
      Wrap(spacing: 8, children: [
        for (var i = 0; i < difficultyNames.length; i++)
          ChoiceChip(label: Text(difficultyNames[i]), selected: store.difficulty == i, onSelected: (_) => store.difficulty = i),
      ]),
      const Heading('Home sections'),
      for (final e in homeSections.entries)
        SwitchListTile(title: Text(e.value), value: !store.hidden.contains(e.key), onChanged: (_) => store.toggleHidden(e.key)),
      const Heading('Your data'),
      const Text('Everything stays on this device. MINUTE has no account, ads or analytics in this version.'),
      ListTile(
        leading: const Icon(Icons.download),
        title: const Text('Export my data'),
        subtitle: const Text('Copies it to the clipboard as JSON'),
        onTap: () => copyText(context, store.export()),
      ),
      ListTile(leading: const Icon(Icons.delete_forever), title: const Text('Delete all data'), onTap: () => _erase(store)),
      const Heading('About'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Image.asset('assets/brand/icon.png', width: 96, semanticLabel: 'MINUTE icon'),
            const SizedBox(height: 8),
            Text('MINUTE 0.1.0', style: Theme.of(context).textTheme.titleLarge),
            const Text('Small problems. Instant solutions.'),
            const Divider(height: 32),
            Image.asset('assets/brand/ministry.png', width: 72, semanticLabel: "FountainPDL's Ministry emblem"),
            const Text("A FountainPDL's Ministry product"),
            const Text('One Source. Infinite Possibilities.'),
          ]),
        ),
      ),
    ]);
  }
}
