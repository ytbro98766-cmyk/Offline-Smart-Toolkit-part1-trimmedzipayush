import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';

class _PrintTool {
  final String name, description, route;
  final IconData icon;
  final Color color;
  const _PrintTool(this.name, this.description, this.icon, this.color, this.route);
}

const _printTools = [
  _PrintTool(
    'Print Layout',
    'Arrange image on A4 / Letter / Legal with margins',
    Icons.photo_size_select_large_rounded, kIndigo,
    AppConstants.routePrintLayout,
  ),
  _PrintTool(
    'Passport Sheet',
    'Print 2 / 4 / 6 / 8 passport photos on one A4 sheet',
    Icons.portrait_rounded, kBlue,
    AppConstants.routePassportSheet,
  ),
  _PrintTool(
    'Multiple Copies',
    'Tile any image multiple times on a single page',
    Icons.copy_all_rounded, kGreen,
    AppConstants.routeMultipleCopy,
  ),
];

class PrintScreen extends StatelessWidget {
  const PrintScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
          decoration: BoxDecoration(color: c.background, border: Border(bottom: BorderSide(color: c.border))),
          child: Row(children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Print Tools', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
              Text('Layout & print documents offline', style: TextStyle(fontSize: 12, color: c.mutedFg)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: kIndigo.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: const Text('3 tools', style: TextStyle(fontSize: 12, color: kIndigo, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

        Expanded(child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: _printTools.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final t = _printTools[i];
            return GestureDetector(
              onTap: () => Navigator.pushNamed(context, t.route),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.card, borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                  boxShadow: [BoxShadow(color: t.color.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Row(children: [
                  Container(
                    width: 54, height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [t.color, t.color.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(t.icon, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.foreground)),
                    const SizedBox(height: 3),
                    Text(t.description, style: TextStyle(fontSize: 12, color: c.mutedFg)),
                  ])),
                  Icon(Icons.arrow_forward_ios_rounded, size: 16, color: c.mutedFg),
                ]),
              ),
            );
          },
        )),
      ])),
    );
  }
}
