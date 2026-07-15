import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';
import '../models/recent_file_model.dart';

class RecentScreen extends StatelessWidget {
  const RecentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c      = context.watch<ThemeProvider>().colors;
    final app    = context.watch<AppProvider>();
    final recent = app.recentFiles;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 8, 12),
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
                    child: Text('Recent Files',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                  ),
                  if (recent.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _confirmClear(context, app),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFEF4444)),
                      label: const Text('Clear', style: TextStyle(color: Color(0xFFEF4444))),
                    ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: recent.isEmpty
                  ? _Empty(c: c)
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: recent.length,
                      separatorBuilder: (_, __) => Divider(color: c.border, height: 1, indent: 72),
                      itemBuilder: (_, i) => _RecentItem(file: recent[i], c: c),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, AppProvider app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear History'),
        content: const Text('Remove all recent file entries?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
    if (ok == true) await app.clearRecent();
  }
}

class _RecentItem extends StatelessWidget {
  final RecentFileModel file;
  final dynamic c;
  const _RecentItem({required this.file, required this.c});

  Color get _statusColor {
    switch (file.status) {
      case 'Completed': return const Color(0xFF10B981);
      case 'Processing': return const Color(0xFFF59E0B);
      default: return const Color(0xFFEF4444);
    }
  }

  IconData get _fileIcon {
    final ext = file.fileName.split('.').last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'webp', 'bmp'].contains(ext)) return Icons.image_outlined;
    if (ext == 'pdf') return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: (c.primary as Color).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(_fileIcon, color: c.primary as Color, size: 22),
      ),
      title: Text(file.fileName,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.foreground as Color)),
      subtitle: Text('${file.toolUsed} • ${file.date}',
          style: TextStyle(fontSize: 12, color: c.mutedFg as Color)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: _statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(file.status,
            style: TextStyle(fontSize: 11, color: _statusColor, fontWeight: FontWeight.w500)),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final dynamic c;
  const _Empty({required this.c});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.history_rounded, size: 64, color: c.mutedFg as Color),
      const SizedBox(height: 16),
      Text('No Recent Files', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: c.foreground as Color)),
      const SizedBox(height: 8),
      Text('Process a file to see it here', style: TextStyle(fontSize: 14, color: c.mutedFg as Color)),
    ]),
  );
}
