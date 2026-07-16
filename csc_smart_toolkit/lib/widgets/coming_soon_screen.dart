import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_constants.dart';

/// Generic Coming Soon screen for categories that are not yet implemented.
/// Shows the planned tools with a roadmap badge.
class ComingSoonScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<PlannedTool> tools;
  final String? releaseNote;

  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.tools,
    this.releaseNote,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: c.card,
        foregroundColor: c.foreground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Column(children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.foreground)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.35)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.schedule, size: 13, color: Color(0xFFF59E0B)),
                  SizedBox(width: 5),
                  Text('Coming in Next Release',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: Color(0xFFF59E0B))),
                ]),
              ),
              if (releaseNote != null) ...[
                const SizedBox(height: 8),
                Text(releaseNote!,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: c.mutedFg)),
              ],
            ]),
          ),
          const SizedBox(height: 24),

          Text('Planned Tools',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 12),

          ...tools.map((t) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(AppConstants.borderRadius),
              border: Border.all(color: c.border),
            ),
            child: Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: t.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(t.icon, size: 20, color: t.color),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.name,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: c.foreground)),
                  const SizedBox(height: 2),
                  Text(t.description,
                      style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ],
              )),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color.withOpacity(0.2)),
                ),
                child: Text('Soon',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
              ),
            ]),
          )),

          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(AppConstants.borderRadius),
              border: Border.all(color: c.border),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline_rounded, size: 18, color: c.mutedFg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'All ${tools.length} tools in this module will process data 100% offline — no internet required.',
                  style: TextStyle(fontSize: 12, color: c.mutedFg, height: 1.5),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A planned (not-yet-implemented) tool entry shown on coming-soon screens.
class PlannedTool {
  final String name, description;
  final IconData icon;
  final Color color;
  const PlannedTool(this.name, this.description, this.icon, this.color);
}

