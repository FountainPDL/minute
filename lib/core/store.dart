import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/dates.dart';
import '../engine/progress.dart';

/// All user data. Stored only on this device as one JSON document.
class Store extends ChangeNotifier {
  Store._(this._prefs, this._d);
  static const _key = 'minute.v1';
  final SharedPreferences _prefs;
  Map<String, dynamic> _d;

  static Future<Store> load() async {
    final prefs = await SharedPreferences.getInstance();
    var data = <String, dynamic>{};
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        data = jsonDecode(raw) as Map<String, dynamic>;
      } on FormatException {
        // Keep the unreadable copy instead of silently destroying it.
        await prefs.setString('$_key.corrupt', raw);
      }
    }
    return Store._(prefs, data);
  }

  void _save() {
    _prefs.setString(_key, jsonEncode(_d));
    notifyListeners();
  }

  String get today => isoDate(DateTime.now());

  // Settings
  ThemeMode get theme => ThemeMode.values[(_d['theme'] as int?) ?? 0];
  set theme(ThemeMode v) => _set('theme', v.index);
  String get name => (_d['name'] as String?) ?? '';
  set name(String v) => _set('name', v.trim());
  int get difficulty => (_d['difficulty'] as int?) ?? 1;
  set difficulty(int v) => _set('difficulty', v);
  bool get introSeen => _d['intro'] == true;
  set introSeen(bool v) => _set('intro', v);

  void _set(String k, Object v) {
    _d[k] = v;
    _save();
  }

  List<String> _strings(String k) => List<String>.from((_d[k] as List?) ?? const []);

  // Favourites, recents, hidden home sections
  List<String> get favorites => _strings('favorites');
  void toggleFavorite(String id) => _toggle('favorites', id);
  List<String> get hidden => _strings('hidden');
  void toggleHidden(String id) => _toggle('hidden', id);
  List<String> get recents => _strings('recents');

  void _toggle(String k, String id) {
    final l = _strings(k);
    l.contains(id) ? l.remove(id) : l.add(id);
    _set(k, l);
  }

  void opened(String id) {
    final l = _strings('recents')
      ..remove(id)
      ..insert(0, id);
    _set('recents', l.take(8).toList());
  }

  // Activity, XP and streaks
  int get actions => (_d['actions'] as int?) ?? 0;
  Set<String> get activeDays => _strings('days').toSet();
  int get streak => streakFor(activeDays, DateTime.now());

  void useful() {
    _d['actions'] = actions + 1;
    _d['days'] = (activeDays..add(today)).toList();
    _save();
  }

  Map<String, dynamic> get ledger => Map<String, dynamic>.from((_d['xp'] as Map?) ?? const {});
  int get xp => ledger.values.fold(0, (sum, e) => sum + ((e as Map)['n'] as int));
  int get level => levelFor(xp);

  /// Awards once per [id], so repeating an action cannot farm XP.
  bool award(String id, int amount, String reason) {
    final l = ledger;
    if (l.containsKey(id)) return false;
    l[id] = {'n': amount, 'why': reason, 'at': DateTime.now().toUtc().toIso8601String()};
    _set('xp', l);
    return true;
  }

  // Daily Drop: challenge id -> was the answer correct
  Map<String, dynamic> get answers => Map<String, dynamic>.from((_d['answers'] as Map?) ?? const {});

  void answer(String id, bool correct) {
    final a = answers;
    if (a.containsKey(id)) return;
    a[id] = correct;
    _d['answers'] = a;
    useful();
  }

  // Personal records
  num? record(String id) => (_d['records'] as Map?)?[id] as num?;

  /// Saves [value] if it beats the old record. Returns true when it does.
  bool submitRecord(String id, num value, {bool lowerIsBetter = false}) {
    final old = record(id);
    if (old != null && (lowerIsBetter ? value >= old : value <= old)) return false;
    final r = Map<String, dynamic>.from((_d['records'] as Map?) ?? const {});
    r[id] = value;
    _set('records', r);
    if (old != null) award('record-$id-$today', 20, 'New personal record');
    return true;
  }

  // Saved results
  List<Map<String, dynamic>> get history => [
        for (final e in (_d['history'] as List?) ?? const [])
          Map<String, dynamic>.from(e as Map),
      ];

  void addHistory(String tool, String text) {
    final h = history..insert(0, {'tool': tool, 'text': text, 'at': today});
    _set('history', h.take(100).toList());
  }

  void clearHistory() => _set('history', <Object>[]);

  // Checklists and notes
  List<Map<String, dynamic>> list(String id) => [
        for (final e in ((_d['lists'] as Map?)?[id] as List?) ?? const [])
          Map<String, dynamic>.from(e as Map),
      ];

  void setList(String id, List<Map<String, dynamic>> items) {
    final all = Map<String, dynamic>.from((_d['lists'] as Map?) ?? const {});
    all[id] = items;
    _set('lists', all);
  }

  String get notes => (_d['notes'] as String?) ?? '';
  set notes(String v) => _set('notes', v);

  String export() => const JsonEncoder.withIndent('  ').convert(_d);

  Future<void> erase() async {
    _d = {};
    await _prefs.remove(_key);
    await _prefs.remove('$_key.corrupt');
    notifyListeners();
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);

  static Store of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
