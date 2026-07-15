import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class TransparentPngScreen extends StatefulWidget {
  const TransparentPngScreen({super.key});
  @override
  State<TransparentPngScreen> createState() => _State();
}

class _State extends State<TransparentPngScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.removeBackground(
          _input!.path, outputBg: 'transparent');
      if (out != null) {
        setState(() { _result = out; _success = 'Transparent PNG exported!'; });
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
      title: 'Transparent PNG',
      processLabel: 'Make Transparent',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Checkerboard preview of transparency
        Container(
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: const DecorationImage(
              image: AssetImage('assets/images/.gitkeep'),
              repeat: ImageRepeat.repeat,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.withOpacity(0.1),
              border: Border.all(color: c.border),
            ),
            child: const Center(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.image_not_supported_outlined, size: 20),
                SizedBox(width: 8),
                Text('Transparent Background Output (PNG)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),

        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select image to make transparent',
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.muted, borderRadius: BorderRadius.circular(10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: c.mutedFg),
              const SizedBox(width: 8),
              Text('How it works', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.foreground)),
            ]),
            const SizedBox(height: 6),
            Text(
              '• Detects background color from corners\n'
              '• Removes similar-colored pixels\n'
              '• Exports as PNG with alpha channel\n'
              '• Best results with solid-color backgrounds',
              style: TextStyle(fontSize: 11, color: c.mutedFg, height: 1.6),
            ),
          ]),
        ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
