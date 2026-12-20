import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const double _mobileBreakpoint = 700;
  static const double _wideBreakpoint = 1100;
  static final GlobalKey<ScaffoldState> drawerScaffoldKey =
      GlobalKey<ScaffoldState>();
  static final ValueNotifier<bool> readerChromeVisible = ValueNotifier(true);
  static void openDrawer() => drawerScaffoldKey.currentState?.openDrawer();

  static const List<_NavigationItem> _destinations = [
    _NavigationItem(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      route: '/home',
    ),
    _NavigationItem(
      label: 'Bible',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book_rounded,
      route: '/bible',
    ),
    _NavigationItem(
      label: 'Search',
      icon: Icons.search_rounded,
      selectedIcon: Icons.search_rounded,
      route: '/search',
    ),
    _NavigationItem(
      label: 'Saved',
      icon: Icons.bookmark_border_rounded,
      selectedIcon: Icons.bookmark_rounded,
      route: '/saved',
    ),
    _NavigationItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      route: '/settings',
    ),
  ];

  void _onDestinationSelected(int index) {
    if (index == 1) {
      readerChromeVisible.value = true;
    }
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _mobileBreakpoint) {
          return _buildMobileLayout(context);
        }

        if (constraints.maxWidth < _wideBreakpoint) {
          return _buildTabletLayout(context);
        }

        return _buildDesktopLayout(context);
      },
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      key: drawerScaffoldKey,
      drawer: _buildDrawer(context),
      body: navigationShell,
      bottomNavigationBar: _buildMobileNavigationBar(context),
    );
  }

  Widget _buildMobileNavigationBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedIndex = navigationShell.currentIndex;

    return ValueListenableBuilder<bool>(
      valueListenable: readerChromeVisible,
      builder: (context, visible, _) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignment: Alignment.bottomCenter,
        child: visible || selectedIndex != 1
            ? SafeArea(
                top: false,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.10),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.07),
                        blurRadius: 20,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: NavigationBar(
                    height: 72,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    indicatorColor: AppTheme.tertiary.withValues(alpha: 0.65),
                    selectedIndex: selectedIndex,
                    onDestinationSelected: _onDestinationSelected,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    destinations: _destinations
                        .map(
                          (destination) => NavigationDestination(
                            icon: Icon(destination.icon),
                            selectedIcon: Icon(destination.selectedIcon),
                            label: destination.label,
                            tooltip: destination.label,
                          ),
                        )
                        .toList(),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildTabletLayout(BuildContext context) {
    return Scaffold(
      key: drawerScaffoldKey,
      drawer: _buildDrawer(context),
      body: Row(
        children: [
          _buildNavigationRail(context),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) => _AppDrawer(
    onNavigate: (route) {
      Navigator.of(context).pop();
      context.go(route);
    },
  );

  Widget _buildDesktopLayout(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          SizedBox(width: 264, child: _buildDesktopSidebar(context)),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }

  Widget _buildNavigationRail(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return NavigationRail(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: _onDestinationSelected,
      labelType: NavigationRailLabelType.all,
      backgroundColor: colorScheme.surface,
      indicatorColor: AppTheme.tertiary.withValues(alpha: 0.65),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: _BrandMark(compact: true),
      ),
      destinations: _destinations
          .map(
            (destination) => NavigationRailDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: Text(destination.label),
            ),
          )
          .toList(),
    );
  }

  Widget _buildDesktopSidebar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: _BrandMark(),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'LIBRARY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var index = 0; index < _destinations.length; index++)
                    _buildSidebarDestination(
                      context,
                      index,
                      _destinations[index],
                    ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 20, 12, 8),
                    child: Text(
                      'STUDY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildSecondaryDestination(
                    context,
                    icon: Icons.event_note_outlined,
                    label: 'Reading Plans',
                    onTap: () => _showComingSoon(context, 'Reading Plans'),
                  ),
                  _buildSecondaryDestination(
                    context,
                    icon: Icons.history_rounded,
                    label: 'Reading History',
                    onTap: () => context.go('/reading-history'),
                  ),
                  _buildSecondaryDestination(
                    context,
                    icon: Icons.info_outline_rounded,
                    label: '28 Fundamental Beliefs',
                    onTap: () => context.go('/beliefs'),
                  ),
                  _buildSecondaryDestination(
                    context,
                    icon: Icons.auto_awesome_outlined,
                    label: 'Bible Facts',
                    onTap: () => context.go('/facts'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Read. Study. Grow.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarDestination(
    BuildContext context,
    int index,
    _NavigationItem destination,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = navigationShell.currentIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        leading: Icon(
          selected ? destination.selectedIcon : destination.icon,
          color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
        ),
        title: Text(destination.label),
        selected: selected,
        selectedTileColor: AppTheme.tertiary.withValues(alpha: 0.35),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => _onDestinationSelected(index),
      ),
    );
  }

  Widget _buildSecondaryDestination(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be connected in a later step.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.onNavigate});
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) => Drawer(
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsets.all(20), child: _BrandMark()),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            onTap: () => onNavigate('/home'),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Read the Bible'),
            onTap: () => onNavigate('/bible'),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Reading history'),
            onTap: () => onNavigate('/reading-history'),
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Bible Facts'),
            onTap: () => onNavigate('/facts'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('SDA 28 Fundamental Beliefs'),
            onTap: () => onNavigate('/beliefs'),
          ),
        ],
      ),
    ),
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.menu_book_rounded,
            color: Colors.white,
            size: 25,
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bible',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  'KJV & Swahili',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}
