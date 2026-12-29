import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minute/core/store.dart';
import 'package:minute/main.dart';
import 'package:minute/screens/tool_screen.dart';
import 'package:minute/tools/catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Store> freshStore() async {
    SharedPreferences.setMockInitialValues({'minute.v1': '{"intro":true}'});
    return Store.load();
  }

  test('tool ids are unique and categories exist', () {
    expect(tools.map((t) => t.id).toSet().length, tools.length);
    for (final t in tools) {
      expect(categories, contains(t.category), reason: t.id);
      expect(t.compute != null || t.screen != null, isTrue, reason: t.id);
    }
  });

  testWidgets('every tool opens on a small phone without errors', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await freshStore();
    for (final t in tools) {
      await tester.pumpWidget(StoreScope(store: store, child: MaterialApp(home: ToolHost(key: ValueKey(t.id), tool: t))));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: t.id);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('navigation reaches every destination', (tester) async {
    await tester.pumpWidget(MinuteApp(store: await freshStore()));
    for (final label in ['Tools', 'Daily', 'Progress', 'Profile', 'Home']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  test('XP cannot be awarded twice', () async {
    final store = await freshStore();
    expect(store.award('a', 10, 'x'), isTrue);
    expect(store.award('a', 10, 'x'), isFalse);
    expect(store.xp, 10);
  });
}
