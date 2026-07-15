import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final app   = context.watch<AppProvider>();
    final c     = theme.colors;
    final cats  = AppProvider.allCategories;

    return Scaffold(
      backgroundColor: c.background,
      drawer: _drawer(context),
      body: Builder(builder: (ctx) => SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
              decoration: BoxDecoration(
                color: c.background,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.menu_rounded, color: c.foreground),
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                  Expanded(
                    child: Text('Tools',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${cats.length} Categories',
                        style: TextStyle(fontSize: 12, color: c.primary, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            // Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.05,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: cats.length,
                itemBuilder: (_, i) {
                  final cat = cats[i];
                  return _CategoryCard(
                    name: cat.name,
                    icon: cat.icon,
                    gradient: cat.gradient,
                    count: cat.count,
                    onTap: () => Navigator.pushNamed(context, cat.route),
                  );
                },
              ),
            ),
          ],
        ),
      )),
    );
  }

  Widget _drawer(BuildContext context) {
    // Import dynamically to avoid circular
    return Builder(builder: (_) {
      // Use standard Drawer; AppDrawer is imported in main screens that need it
      return const _SideDrawer();
    });
  }
}

class _SideDrawer extends StatelessWidget {
  const _SideDrawer();
  @override
  Widget build(BuildContext context) {
    // Re-use AppDrawer
    final import = Builder(builder: (_) {
      // Since we can't circular-import, we create a minimal drawer here
      return const _MinimalDrawer();
    });
    return import;
  }
}

class _MinimalDrawer extends StatelessWidget {
  const _MinimalDrawer();
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Drawer(
      backgroundColor: c.card,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.build_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('CSC Smart Toolkit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
                Text('Complete Offline Toolkit', style: TextStyle(fontSize: 11, color: c.mutedFg)),
              ]),
            ]),
          ),
          Divider(color: c.border),
          for (final item in [
            ('Dashboard',    Icons.dashboard_outlined,      '/dashboard'),
            ('Tools',        Icons.build_outlined,          '/tools'),
            ('Recent Files', Icons.history,                 '/recent'),
            ('Favorites',    Icons.favorite_border_rounded, '/favorites'),
            ('Settings',     Icons.settings_outlined,       '/settings'),
          ])
            ListTile(
              leading: Icon(item.$2, color: c.mutedFg, size: 22),
              title: Text(item.$1, style: TextStyle(color: c.foreground)),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, item.$3);
              },
            ),
          const Spacer(),
          Divider(color: c.border),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('v1.0.0 • 100% Offline',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: c.mutedFg)),
          ),
        ]),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final List<Color> gradient;
  final int count;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.name,
    required this.icon,
    required this.gradient,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: gradient[0].withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 34, color: Colors.white.withOpacity(0.95)),
              const Spacer(),
              Text(name,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.build_outlined, size: 11, color: Colors.white.withOpacity(0.75)),
                const SizedBox(width: 4),
                Text('$count tools',
                    style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.75))),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
