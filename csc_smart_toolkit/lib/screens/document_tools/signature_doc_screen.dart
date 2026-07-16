import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_provider.dart';
import '../../models/recent_file_model.dart';
import '../../services/document_image_service.dart';
import '../../utils/app_colors.dart';

class SignatureDocScreen extends StatefulWidget {
  const SignatureDocScreen({super.key});
  @override
  State<SignatureDocScreen> createState() => _State();
}

class _State extends State<SignatureDocScreen> {
  File?   _input;
  String? _result;
  bool    _processing = false;
  String? _error, _success;

  int  _threshold  = 210; // 100–250
  bool _autoLevels = true;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select a signature image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      String current = _input!.path;

      // Optional: auto-level first
      if (_autoLevels) {
        current = await DocumentImageService.instance.enhanceDocumentScan(
            current, contrast: 0.15, brightness: 0.0) ?? current;
      }

      // Remove white/light background
      current = await DocumentImageService.instance.removeWhiteBackground(
          current, threshold: _threshold) ?? current;

      setState(() {
        _result  = current;
        _success = 'Signature extracted — transparent PNG ready!';
      });
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(_input!.path),
            toolUsed: 'Signature Tools',
            date: DateTime.now().toIso8601String().split('T')[0],
            status: 'Completed', filePath: _result,
          ),
        );
      }
    } catch (e) {
      setState(() => _error = 'Processing failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Signature Tools',
      processLabel: 'Remove Background',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input, label: 'Select signature image',
        ),
        const SizedBox(height: 20),

        // ── Info banner ────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kPink.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kPink.withValues(alpha: 0.2)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.draw, size: 16, color: kPink),
              const SizedBox(width: 8),
              Text('Transparent Signature Export',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            ]),
            const SizedBox(height: 4),
            Text(
              'Removes the white/light background and keeps only the ink strokes. '
              'Output is a transparent PNG — ready for digital signatures.',
              style: TextStyle(fontSize: 12, color: c.mutedFg, height: 1.4),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Threshold slider ───────────────────────────────────────────────
        Text('Background Threshold',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 4),
        Text(
          'Higher value = removes lighter pixels. '
          'Lower value = keeps more detail.',
          style: TextStyle(fontSize: 11, color: c.mutedFg),
        ),
        const SizedBox(height: 8),
        Row(children: [
          const Text('100', style: TextStyle(fontSize: 11, color: kPink)),
          Expanded(child: Slider(
            value: _threshold.toDouble(),
            min: 100, max: 250, divisions: 30,
            activeColor: kPink,
            label: _threshold.toString(),
            onChanged: (v) => setState(() { _threshold = v.round(); _result = null; }),
          )),
          const Text('250', style: TextStyle(fontSize: 11, color: kPink)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: kPink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('Threshold: $_threshold',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kPink)),
          ),
        ]),
        const SizedBox(height: 16),

        // ── Auto-levels option ─────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
          ),
          child: Row(children: [
            Icon(Icons.tune_rounded, size: 20,
                color: _autoLevels ? kPink : c.mutedFg),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Auto Contrast',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
              Text('Enhance contrast before removing background',
                  style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ])),
            Switch(
              value: _autoLevels, activeColor: kPink,
              onChanged: (v) => setState(() { _autoLevels = v; _result = null; }),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ── Tips ───────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.muted, borderRadius: BorderRadius.circular(10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Tips for best results',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 6),
            for (final tip in [
              'Use a photo of signature on white paper',
              'Good lighting reduces shadows and smudges',
              'Scan at 300 DPI or higher if possible',
              'If strokes are faint, lower the threshold',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.check_circle_outline_rounded,
                      size: 13, color: kPink),
                  const SizedBox(width: 6),
                  Expanded(child: Text(tip,
                      style: TextStyle(fontSize: 12, color: c.mutedFg))),
                ]),
              ),
          ]),
        ),

        // ── Transparent preview ────────────────────────────────────────────
        if (_result != null) ...[
          const SizedBox(height: 16),
          Text('Result Preview',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(children: [
              // Checkerboard background (drawn programmatically)
              SizedBox(
                height: 160, width: double.infinity,
                child: CustomPaint(painter: _CheckerPainter()),
              ),
              SizedBox(
                height: 160, width: double.infinity,
                child: Image.file(File(_result!), fit: BoxFit.contain),
              ),
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kPink.withValues(alpha: 0.3)),
              ))),
            ]),
          ),
        ],
      ],
    );
  }
}

// ── Checkerboard painter (shows transparency) ──────────────────────────────

class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tileSize = 12.0;
    final p1 = Paint()..color = const Color(0xFFCCCCCC);
    final p2 = Paint()..color = const Color(0xFFFFFFFF);
    for (double y = 0; y < size.height; y += tileSize) {
      for (double x = 0; x < size.width; x += tileSize) {
        final even = ((x ~/ tileSize) + (y ~/ tileSize)) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, tileSize, tileSize),
          even ? p1 : p2,
        );
      }
    }
  }
  @override
  bool shouldRepaint(_CheckerPainter _) => false;
}
