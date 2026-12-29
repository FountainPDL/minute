import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.id, required this.title, this.template = const []});
  final String id;
  final String title;
  final List<String> template;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add(Store store) {
    final t = _input.text.trim();
    if (t.isEmpty) return;
    store.setList(widget.id, [...store.list(widget.id), {'t': t, 'done': false}]);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.list(widget.id);
    return Page(children: [
      TextField(
        controller: _input,
        onSubmitted: (_) => _add(store),
        decoration: InputDecoration(
          labelText: 'Add item',
          suffixIcon: IconButton(tooltip: 'Add', icon: const Icon(Icons.add), onPressed: () => _add(store)),
        ),
      ),
      if (items.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing here yet.', textAlign: TextAlign.center)),
      if (items.isEmpty && widget.template.isNotEmpty)
        OutlinedButton(
          onPressed: () => store.setList(widget.id, [for (final t in widget.template) {'t': t, 'done': false}]),
          child: const Text('Start from template'),
        ),
      for (var i = 0; i < items.length; i++)
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          value: items[i]['done'] == true,
          title: Text(items[i]['t'] as String),
          secondary: IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => store.setList(widget.id, [...items]..removeAt(i)),
          ),
          onChanged: (v) {
            items[i]['done'] = v;
            store.setList(widget.id, items);
            if (v == true) store.useful();
          },
        ),
      if (items.isNotEmpty)
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Copy list'),
          onPressed: () => copyText(context, '${widget.title}\n${items.map((e) => '${e['done'] == true ? '✓' : '•'} ${e['t']}').join('\n')}'),
        ),
    ]);
  }
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  TextEditingController? _input;

  @override
  void dispose() {
    _input?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final input = _input ??= TextEditingController(text: store.notes);
    return Page(children: [
      TextField(
        controller: input,
        minLines: 12,
        maxLines: null,
        onChanged: (v) => store.notes = v,
        decoration: const InputDecoration(hintText: 'Write anything. It saves as you type.'),
      ),
      TextButton.icon(icon: const Icon(Icons.copy), label: const Text('Copy'), onPressed: () => copyText(context, input.text)),
    ]);
  }
}
