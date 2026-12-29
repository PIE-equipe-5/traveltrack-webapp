// path: lib/src/navigation/root_tabs_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traveltrack/src/constants/app_strings.dart';

class RootTabsScreen extends StatefulWidget {
  const RootTabsScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<RootTabsScreen> createState() => _RootTabsScreenState();
}

class _RootTabsScreenState extends State<RootTabsScreen> {
  late int _selectedIndex = widget.navigationShell.currentIndex;

  static List<NavigationDestination> get _destinations => [
    NavigationDestination(
      icon: const Icon(Icons.list_alt_outlined),
      selectedIcon: const Icon(Icons.list_alt),
      label: AppStrings.questsTab,
    ),
    NavigationDestination(
      icon: const Icon(Icons.map_outlined),
      selectedIcon: const Icon(Icons.map),
      label: AppStrings.mapTab,
    ),
    NavigationDestination(
      icon: const Icon(Icons.person_outline),
      selectedIcon: const Icon(Icons.person),
      label: AppStrings.profileTab,
    ),
  ];

  void _onDestinationSelected(int index) {
    setState(() => _selectedIndex = index);
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  void didUpdateWidget(RootTabsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selectedIndex = widget.navigationShell.currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: _destinations,
      ),
    );
  }
}
