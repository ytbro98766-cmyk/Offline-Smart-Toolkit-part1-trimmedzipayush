/// Shared UI widgets for all PDF tool screens.
library;

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

// ── PDF File Upload Widget ────────────────────────────────────────────────

class PdfUploadWidget extends StatelessWidget {
  final String? pdfPath;
  final String label;
  final bool allowMultiple;
  final ValueChanged<String> onSingle;
  final void Function(List<String>)? onMultiple;

  const PdfUploadWidget({
    super.key,
    required this.pdfPath,
    required this.label,
    required this.onSingle,
    this.allowMultiple = false,
    this.onMultiple,
  });

  Future<void> _pick(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: allowMultiple,
    );
    if (result == null) return;
    if (allowMultiple && onMultiple != null) {
      final paths = result.paths.whereType<String>().toList();
      if (paths.isNotEmpty) onMultiple!(paths);
    } else {
      final path = result.files.single.path;
      if (path != null) onSingle(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: () => _pick(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: pdfPath != null ? kRed.withValues(alpha: 0.4) : c.border,
            width: pdfPath != null ? 1.5 : 1,
          ),
        ),
        child: pdfPath != null
            ? Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: kRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.picture_as_pdf, color: kRed, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    File(pdfPath!).uri.pathSegments.last,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                  FutureBuilder<int>(
                    future: File(pdfPath!).length(),
                    builder: (_, snap) => Text(
                      snap.hasData ? _fmtBytes(snap.data!) : 'Loading…',
                      style: TextStyle(fontSize: 11, color: c.mutedFg),
                    ),
                  ),
                ])),
                TextButton(
                  onPressed: () => _pick(context),
                  child: const Text('Change', style: TextStyle(color: kRed, fontSize: 12)),
                ),
              ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: kRed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.picture_as_pdf_outlined, color: kRed, size: 28),
                ),
                const SizedBox(height: 10),
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
                const SizedBox(height: 4),
                Text('Tap to browse PDF files', style: TextStyle(fontSize: 11, color: c.mutedFg)),
              ]),
      ),
    );
  }

  static String _fmtBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }
}

// ── Multi-PDF List Widget ─────────────────────────────────────────────────

class MultiPdfList extends StatelessWidget {
  final List<String> paths;
  final void Function(int) onRemove;
  final VoidCallback onAdd;
  final Color color;

  const MultiPdfList({
    super.key,
    required this.paths,
    required this.onRemove,
    required this.onAdd,
    this.color = kRed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Column(children: [
      ...paths.asMap().entries.map((e) => _PdfListTile(
        idx: e.key,
        path: e.value,
        onRemove: () => onRemove(e.key),
        color: color,
      )),
      const SizedBox(height: 8),
      GestureDetector(
        onTap: onAdd,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2), style: BorderStyle.solid),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add_circle_outline_rounded, color: color, size: 20),
            const SizedBox(width: 8),
            Text('Add PDF file', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ]);
  }
}

class _PdfListTile extends StatelessWidget {
  final int idx;
  final String path;
  final VoidCallback onRemove;
  final Color color;
  const _PdfListTile({required this.idx, required this.path, required this.onRemove, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final name = File(path).uri.pathSegments.last;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text('${idx + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(name,
            style: TextStyle(fontSize: 12, color: c.foreground), maxLines: 1, overflow: TextOverflow.ellipsis)),
        IconButton(
          icon: Icon(Icons.close_rounded, size: 18, color: c.mutedFg),
          onPressed: onRemove,
          visualDensity: VisualDensity.compact,
        ),
      ]),
    );
  }
}

// ── PDF Section Title ─────────────────────────────────────────────────────

class PdfSectionTitle extends StatelessWidget {
  final String text;
  const PdfSectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground));
  }
}

// ── PDF Mode Chip ─────────────────────────────────────────────────────────

class PdfModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const PdfModeChip({super.key, required this.label, required this.selected,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? color : c.border, width: selected ? 2 : 1),
        ),
        child: Center(child: Text(label,
            style: TextStyle(fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? color : c.mutedFg))),
      ),
    );
  }
}

// ── PDF Info Card ─────────────────────────────────────────────────────────

class PdfInfoCard extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const PdfInfoCard(this.text, this.icon, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: c.foreground, height: 1.5))),
      ]),
    );
  }
}

// ── Progress Row ──────────────────────────────────────────────────────────

class PdfProgressRow extends StatelessWidget {
  final String message;
  final double progress;
  final Color color;
  const PdfProgressRow({super.key, required this.message, required this.progress, this.color = kRed});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(message, style: TextStyle(fontSize: 12, color: c.mutedFg)),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: progress.clamp(0.0, 1.0),
          backgroundColor: color.withValues(alpha: 0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 6,
        ),
      ),
    ]);
  }
}
