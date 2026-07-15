import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';
import '../widgets/tool_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c    = context.watch<ThemeProvider>().colors;
    final app  = context.watch<AppProvider>();
    final favs = app.favoriteTools;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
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
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
                    onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
                  ),
                  Expanded(
                    child: Text('Favorites',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEC4899).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${favs.length} tools',
                        style: const TextStyle(fontSize: 12, color: Color(0xFFEC4899), fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: favs.isEmpty
                  ? _EmptyFavorites(c: c)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: favs.length,
                      itemBuilder: (_, i) => ToolCard(tool: favs[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  final dynamic c;
  const _EmptyFavorites({required this.c});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border_rounded, size: 64, color: c.mutedFg as Color),
          const SizedBox(height: 16),
          Text('No Favorites Yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: c.foreground as Color)),
          const SizedBox(height: 8),
          Text(
            'Tap the ♥ on any tool to add it here',
            style: TextStyle(fontSize: 14, color: c.mutedFg as Color),
          ),
        ],
      ),
    );
  }
}
