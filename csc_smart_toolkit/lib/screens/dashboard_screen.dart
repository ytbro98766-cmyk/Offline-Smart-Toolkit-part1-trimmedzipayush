import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';
import '../utils/app_constants.dart';
import '../utils/app_colors.dart';
import '../widgets/app_drawer.dart';
import '../widgets/stat_card.dart';
import '../widgets/quick_access_card.dart';
import '../widgets/section_title.dart';
import '../widgets/search_modal.dart';

// Quick access items for the dashboard
const _quickAccess = [
  _QAItem('Background Remove', Icons.auto_fix_high,        kGreen,  AppConstants.routeBgRemove),
  _QAItem('Passport Photo',    Icons.portrait,             kBlue,   AppConstants.routePassport),
  _QAItem('PDF Tools',         Icons.picture_as_pdf,       kRed,    '/pdf'),
  _QAItem('Aadhaar Tools',     Icons.credit_card,          kOrange, '/aadhaar'),
  _QAItem('PAN Tools',         Icons.payment,              kCyan,   '/pan'),
  _QAItem('QR Generator',      Icons.qr_code,              kPurple, '/qr/generate'),
];

const _mostUsed = [
  _QAItem('Background Remove', Icons.auto_fix_high,        kGreen,  AppConstants.routeBgRemove),
  _QAItem('Passport Photo',    Icons.portrait,             kBlue,   AppConstants.routePassport),
  _QAItem('PDF Merge',         Icons.merge_type,           kRed,    '/pdf/merge'),
  _QAItem('PDF Compress',      Icons.compress,             kAmber,  '/pdf/compress'),
  _QAItem('QR Generator',      Icons.qr_code,              kPurple, '/qr/generate'),
  _QAItem('Signature Tool',    Icons.draw,                 kPink,   '/signature'),
];

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final app   = context.watch<AppProvider>();
    final c     = theme.colors;
    final stats = app.stats;

    return Scaffold(
      backgroundColor: c.background,
      drawer: const AppDrawer(),
      body: Builder(
        builder: (ctx) => SafeArea(
          child: Column(
            children: [
              // ── Header ────────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(4, 8, 8, 12),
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
                    Container(
                      width: 26, height: 26,
                      decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(7)),
                      child: const Icon(Icons.build_rounded, size: 14, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(AppConstants.appName,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.foreground)),
                    ),
                    IconButton(
                      icon: Icon(Icons.search_rounded, color: c.foreground, size: 22),
                      onPressed: () => SearchModal.show(context),
                    ),
                    IconButton(
                      icon: Icon(
                        theme.isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
                        color: c.foreground, size: 22,
                      ),
                      onPressed: theme.toggle,
                    ),
                  ],
                ),
              ),
              // ── Body ──────────────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Welcome Banner
                      _WelcomeBanner(c: c),

                      // Stats
                      const SectionTitle(title: 'Overview'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          children: [
                            Row(children: [
                              StatCard(icon: Icons.build_rounded,   title: 'Total Tools',  value: '${stats['totalTools']}', gradientColors: [kBlue, kBlueDk]),
                              const SizedBox(width: 8),
                              StatCard(icon: Icons.history_rounded, title: 'Recent Files', value: '${stats['recentFiles']}', gradientColors: [kGreen, kGreenDk]),
                            ]),
                            const SizedBox(height: 8),
                            Row(children: [
                              StatCard(icon: Icons.favorite_rounded, title: 'Favorites',    value: '${stats['favorites']}',   gradientColors: [kPink, kPinkDk]),
                              const SizedBox(width: 8),
                              StatCard(icon: Icons.storage_rounded,  title: 'Storage Used', value: '12.4 MB',                gradientColors: [kAmber, kAmberDk]),
                            ]),
                          ],
                        ),
                      ),

                      // Quick Access
                      SectionTitle(
                        title: 'Quick Access',
                        actionLabel: 'All Tools',
                        onAction: () => Navigator.pushNamed(context, AppConstants.routeTools),
                      ),
                      _gridRow(context, _quickAccess.take(3).toList()),
                      _gridRow(context, _quickAccess.skip(3).toList()),

                      // Most Used
                      const SectionTitle(title: 'Most Used Tools'),
                      _gridRow(context, _mostUsed.take(3).toList()),
                      _gridRow(context, _mostUsed.skip(3).toList()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gridRow(BuildContext context, List<_QAItem> items) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
    child: Row(
      children: items
          .map((item) => QuickAccessCard(
                name: item.name,
                icon: item.icon,
                color: item.color,
                onPress: () => Navigator.pushNamed(context, item.route),
              ))
          .toList(),
    ),
  );
}

class _QAItem {
  final String name;
  final IconData icon;
  final Color color;
  final String route;
  const _QAItem(this.name, this.icon, this.color, this.route);
}

class _WelcomeBanner extends StatelessWidget {
  final dynamic c;
  const _WelcomeBanner({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (c.primary as Color).withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (c.primary as Color).withOpacity(0.16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome to CSC Smart Toolkit',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.foreground as Color)),
                const SizedBox(height: 5),
                Text(
                  'Your complete offline toolkit for CSC, Cyber Cafe, Photo Studio and document services.',
                  style: TextStyle(fontSize: 12, color: c.mutedFg as Color, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(Icons.rocket_launch_outlined, size: 44, color: c.primary as Color),
        ],
      ),
    );
  }
}
