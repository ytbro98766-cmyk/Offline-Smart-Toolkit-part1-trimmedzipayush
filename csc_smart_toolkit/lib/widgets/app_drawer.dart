import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_constants.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const _navItems = [
    _NavItem(label: 'Dashboard',   icon: Icons.dashboard_outlined,      route: AppConstants.routeDashboard),
    _NavItem(label: 'Tools',       icon: Icons.build_outlined,          route: AppConstants.routeTools),
    _NavItem(label: 'Recent Files',icon: Icons.history,                 route: AppConstants.routeRecent),
    _NavItem(label: 'Favorites',   icon: Icons.favorite_border_rounded, route: AppConstants.routeFavorites),
    _NavItem(label: 'Settings',    icon: Icons.settings_outlined,       route: AppConstants.routeSettings),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final c = theme.colors;
    final currentRoute = ModalRoute.of(context)?.settings.name ?? '';

    return Drawer(
      width: AppConstants.drawerWidth,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(0),
          bottomRight: Radius.circular(0),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ─────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Row(
                children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.build_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppConstants.appName,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
                      Text('Complete Offline Toolkit',
                          style: TextStyle(fontSize: 11, color: c.mutedFg)),
                    ],
                  ),
                ],
              ),
            ),
            Divider(color: c.border, height: 1),
            const SizedBox(height: 6),

            // ── Navigation ─────────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                children: _navItems.map((item) {
                  final isActive = currentRoute == item.route ||
                      (item.route == AppConstants.routeDashboard && currentRoute.isEmpty);
                  return _DrawerItem(item: item, isActive: isActive, colors: c);
                }).toList(),
              ),
            ),

            Divider(color: c.border, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'v${AppConstants.appVersion} • 100% Offline',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: c.mutedFg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  const _NavItem({required this.label, required this.icon, required this.route});
}

class _DrawerItem extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final dynamic colors;

  const _DrawerItem({required this.item, required this.isActive, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: isActive
          ? BoxDecoration(
              color: colors.accent,
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: colors.primary, width: 3)),
            )
          : null,
      child: ListTile(
        leading: Icon(item.icon,
            color: isActive ? colors.primary : colors.mutedFg, size: 22),
        title: Text(item.label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              color: isActive ? colors.primary : colors.foreground,
            )),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        dense: true,
        onTap: () {
          Navigator.pop(context);
          if (ModalRoute.of(context)?.settings.name != item.route) {
            Navigator.pushReplacementNamed(context, item.route);
          }
        },
      ),
    );
  }
}
