import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tool_model.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';

class ToolCard extends StatelessWidget {
  final ToolModel tool;
  final VoidCallback? onTap;

  const ToolCard({super.key, required this.tool, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c     = context.watch<ThemeProvider>().colors;
    final app   = context.watch<AppProvider>();
    final isFav = app.isFavorite(tool.id);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border),
      ),
      elevation: 0,
      child: InkWell(
        onTap: onTap ?? () => Navigator.pushNamed(context, tool.route),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  color: tool.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tool.icon, color: tool.color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tool.name,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
                    const SizedBox(height: 3),
                    Text(tool.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.mutedFg)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 20,
                  color: isFav ? Colors.pink : c.mutedFg,
                ),
                onPressed: () => app.toggleFavorite(tool.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
