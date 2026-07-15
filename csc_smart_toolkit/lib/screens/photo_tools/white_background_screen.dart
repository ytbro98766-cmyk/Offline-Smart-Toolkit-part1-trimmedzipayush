import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class WhiteBackgroundScreen extends StatefulWidget {
  const WhiteBackgroundScreen({super.key});
  @override
  State<WhiteBackgroundScreen> createState() => _State();
}

class _State extends State<WhiteBackgroundScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.replaceBackground(
          _input!.path, 255, 255, 255);
      if (out != null) {
        setState(() { _result = out; _success = 'White background applied! Passport-ready.'; });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() { _input = null; _result = null; _error = null; _success = null; });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'White Background',
      processLabel: 'Add White Background',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        _BgPreviewCard(color: Colors.white, label: 'Pure White Background', borderColor: Colors.grey.shade300),
        const SizedBox(height: 16),
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
        ),
        const SizedBox(height: 16),
        _InfoCard(text: 'Replaces the background with pure white (#FFFFFF). Works best on photos with a plain background.', c: c),
        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _BgPreviewCard extends StatelessWidget {
  final Color color, borderColor;
  final String label;
  const _BgPreviewCard({required this.color, required this.label, required this.borderColor});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: borderColor),
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.check_circle_rounded, color: Colors.grey.shade500, size: 20),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black54)),
    ]),
  );
}

class _InfoCard extends StatelessWidget {
  final String text;
  final dynamic c;
  const _InfoCard({required this.text, required this.c});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.muted as Color, borderRadius: BorderRadius.circular(10)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline_rounded, size: 16, color: c.mutedFg as Color),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: c.mutedFg as Color))),
    ]),
  );
}
