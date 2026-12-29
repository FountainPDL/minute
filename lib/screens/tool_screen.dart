import 'package:flutter/material.dart' hide Page;

import '../core/store.dart';
import '../core/ui.dart';
import '../tools/model.dart';

class ToolScreen extends StatefulWidget {
  const ToolScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<ToolScreen> createState() => _ToolScreenState();
}

class _ToolScreenState extends State<ToolScreen> {
  final _text = <String, TextEditingController>{};
  final _choice = <String, String>{};
  Results? _results;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final f in widget.tool.fields) {
      if (f.kind == Kind.choice) {
        _choice[f.key] = f.initial.isEmpty ? f.options.first : f.initial;
      } else {
        _text[f.key] = TextEditingController(text: f.initial);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _run() {
    final values = {for (final e in _text.entries) e.key: e.value.text, ..._choice};
    try {
      final r = widget.tool.compute!(Inputs(values));
      setState(() {
        _results = r;
        _error = null;
      });
      final store = StoreScope.of(context);
      store.useful();
      store.award('first-action', 10, 'First useful action');
    } on FormatException catch (e) {
      setState(() {
        _results = null;
        _error = e.message;
      });
    }
  }

  void _reset() {
    for (final f in widget.tool.fields) {
      _text[f.key]?.text = f.initial;
      if (f.kind == Kind.choice) {
        _choice[f.key] = f.initial.isEmpty ? f.options.first : f.initial;
      }
    }
    setState(() {
      _results = null;
      _error = null;
    });
  }

  Widget _field(Field f) {
    if (f.kind == Kind.choice) {
      return InputDecorator(
        decoration: InputDecoration(labelText: f.label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _choice[f.key],
            isExpanded: true,
            isDense: true,
            items: [for (final o in f.options) DropdownMenuItem(value: o, child: Text(o))],
            onChanged: (v) => setState(() {
              _choice[f.key] = v!;
              _results = null;
            }),
          ),
        ),
      );
    }
    final multi = f.kind == Kind.multiline;
    return TextField(
      controller: _text[f.key],
      minLines: multi ? 3 : 1,
      maxLines: multi ? 8 : 1,
      keyboardType: f.kind == Kind.number
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : multi
              ? TextInputType.multiline
              : TextInputType.text,
      onSubmitted: multi ? null : (_) => _run(),
      decoration: InputDecoration(labelText: f.label, alignLabelWithHint: multi),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tool;
    final theme = Theme.of(context);
    final all = _results?.map((r) => '${r.$1}: ${r.$2}').join('\n');
    return Page(children: [
      Text(t.about),
      const SizedBox(height: 16),
      for (final f in t.fields) Padding(padding: const EdgeInsets.only(bottom: 12), child: _field(f)),
      Row(children: [
        Expanded(child: FilledButton(onPressed: _run, child: Text(t.action))),
        const SizedBox(width: 8),
        TextButton(onPressed: _reset, child: const Text('Reset')),
      ]),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ),
      if (_results != null) ...[
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            for (final r in _results!)
              ListTile(
                title: Text(r.$1, style: theme.textTheme.labelLarge),
                subtitle: SelectableText(r.$2.isEmpty ? '(nothing)' : r.$2, style: theme.textTheme.titleLarge),
                trailing: IconButton(
                  tooltip: 'Copy ${r.$1}',
                  icon: const Icon(Icons.copy),
                  onPressed: () => copyText(context, r.$2),
                ),
              ),
          ]),
        ),
        Wrap(spacing: 8, children: [
          TextButton.icon(
            icon: const Icon(Icons.copy_all),
            label: const Text('Copy all'),
            onPressed: () => copyText(context, '${t.name}\n$all\n— MINUTE'),
          ),
          if (t.saveable)
            TextButton.icon(
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save'),
              onPressed: () {
                StoreScope.of(context).addHistory(t.name, all!);
                toast(context, 'Saved on this device');
              },
            ),
        ]),
      ],
      if (t.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: Text(t.note, style: theme.textTheme.bodySmall)),
    ]);
  }
}

/// Opens any tool with its app bar and favourite button.
void openTool(BuildContext context, Tool tool) {
  StoreScope.of(context).opened(tool.id);
  open(context, ToolHost(tool: tool));
}

class ToolHost extends StatelessWidget {
  const ToolHost({super.key, required this.tool});
  final Tool tool;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final fav = store.favorites.contains(tool.id);
    return Scaffold(
      appBar: AppBar(title: Text(tool.name), actions: [
        IconButton(
          tooltip: fav ? 'Remove from favourites' : 'Add to favourites',
          icon: Icon(fav ? Icons.star : Icons.star_border),
          onPressed: () => store.toggleFavorite(tool.id),
        ),
      ]),
      body: SafeArea(child: tool.screen?.call(context) ?? ToolScreen(tool: tool)),
    );
  }
}
