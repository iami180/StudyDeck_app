import 'package:flutter/material.dart';

import '../decks/decks_list_screen.dart';
import '../scan/scan_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _todayKey = GlobalKey<TodayScreenState>();
  final _decksKey = GlobalKey<DecksListScreenState>();

  static const _tabs = [
    (icon: Icons.today_outlined, label: 'Today'),
    (icon: Icons.layers_outlined, label: 'Decks'),
    (icon: Icons.document_scanner_outlined, label: 'Scan'),
    (icon: Icons.settings_outlined, label: 'Settings'),
  ];

  void _onTabSelected(int i) {
    setState(() => _index = i);
    if (i == 0) _todayKey.currentState?.reload();
    if (i == 1) _decksKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TodayScreen(key: _todayKey),
          DecksListScreen(key: _decksKey),
          const ScanScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabSelected,
        destinations: [
          for (final t in _tabs)
            NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
      floatingActionButton: _index == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () => setState(() => _index = 2),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Scan notes'),
            ),
    );
  }
}
