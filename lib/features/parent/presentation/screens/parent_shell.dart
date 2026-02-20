import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import 'family_management_screen.dart';
import '../screens/parent_dashboard_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/reminders_screen.dart';
import '../screens/daily_checklist_settings_screen.dart';
import '../../../privacy/presentation/screens/privacy_settings_screen.dart';
import '../../../journal/presentation/screens/journal_screen.dart';

class ParentShell extends StatelessWidget {
  final Widget child;
  final String currentPath;

  const ParentShell({
    super.key,
    required this.child,
    required this.currentPath,
  });

  static const _destinations = <_ParentDestination>[
    _ParentDestination(label: 'Dashboard', icon: Icons.dashboard, path: '/parent'),
    _ParentDestination(label: 'Family', icon: Icons.family_restroom, path: '/parent/family'),
    _ParentDestination(label: 'Checklist', icon: Icons.checklist, path: '/parent/checklist'),
    _ParentDestination(label: 'Insights', icon: Icons.insights, path: '/parent/insights'),
    _ParentDestination(label: 'Privacy', icon: Icons.privacy_tip, path: '/parent/privacy'),
    _ParentDestination(label: 'Journal', icon: Icons.book, path: '/parent/journal'),
  ];

  int _selectedIndexForPath(String path) {
    for (var i = 0; i < _destinations.length; i++) {
      if (path == _destinations[i].path) return i;
      if (path.startsWith(_destinations[i].path + '/')) return i;
    }
    return 0;
  }

  void _goToIndex(BuildContext context, int index) {
    final target = _destinations[index].path;
    if (GoRouterState.of(context).uri.path == target) return;
    context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = kIsWeb && width >= 1000;
    final selectedIndex = _selectedIndexForPath(currentPath);

    if (!isWide) {
      return Scaffold(
        body: child,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (i) => _goToIndex(context, i),
          items: _destinations
              .map(
                (d) => BottomNavigationBarItem(
                  icon: Icon(d.icon),
                  label: d.label,
                ),
              )
              .toList(),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: (i) => _goToIndex(context, i),
            labelType: NavigationRailLabelType.all,
            destinations: _destinations
                .map(
                  (d) => NavigationRailDestination(
                    icon: Icon(d.icon),
                    label: Text(d.label),
                  ),
                )
                .toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: child,
          ),
        ],
      ),
    );
  }
}

class _ParentDestination {
  final String label;
  final IconData icon;
  final String path;

  const _ParentDestination({
    required this.label,
    required this.icon,
    required this.path,
  });
}
