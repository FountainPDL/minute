import 'package:flutter/material.dart' hide Page;

import 'core/store.dart';
import 'core/ui.dart';
import 'screens/daily.dart';
import 'screens/home.dart';
import 'screens/intro.dart';
import 'screens/profile.dart';
import 'screens/progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MinuteApp(store: await Store.load()));
}

class MinuteApp extends StatelessWidget {
  const MinuteApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: Builder(builder: (context) {
          final s = StoreScope.of(context);
          return MaterialApp(
            title: 'MINUTE',
            debugShowCheckedModeBanner: false,
            theme: minuteTheme(Brightness.light),
            darkTheme: minuteTheme(Brightness.dark),
            themeMode: s.theme,
            home: s.introSeen ? const Shell() : Intro(onDone: () => s.introSeen = true),
          );
        }),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _tabs = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.grid_view_outlined, Icons.grid_view, 'Tools'),
    (Icons.bolt_outlined, Icons.bolt, 'Daily'),
    (Icons.insights_outlined, Icons.insights, 'Progress'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: switch (_index) {
        1 => const ToolsScreen(),
        2 => const DailyScreen(),
        3 => const ProgressScreen(),
        4 => const ProfileScreen(),
        _ => HomeScreen(onDaily: () => setState(() => _index = 2)),
      },
    );
    void select(int i) => setState(() => _index = i);
    if (MediaQuery.sizeOf(context).width >= 800) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: select,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final t in _tabs) NavigationRailDestination(icon: Icon(t.$1), selectedIcon: Icon(t.$2), label: Text(t.$3)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: select,
        destinations: [
          for (final t in _tabs) NavigationDestination(icon: Icon(t.$1), selectedIcon: Icon(t.$2), label: t.$3),
        ],
      ),
    );
  }
}
